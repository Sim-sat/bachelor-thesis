"""Alle Kandidatenpaare (Datum passt, Ähnlichkeit >= 0,4, verschiedene Artikel) von Jev beurteilen lassen.

Gleiche Frage wie in judge.py (aus deren meta.json gelesen), damit die Bewertung auf den markierten Paaren gilt.
Ausgabe: runs/<datum>_jev_pairs/pairs.csv (event_a, event_b, sim, jev_p_same, jev_choice).
Fortsetzbar: bereits beurteilte Paare werden beim Neustart übersprungen (gleiches Verzeichnis als Argument).
"""
import csv
import datetime as dt
import json
import pathlib
import sys
import threading
from concurrent.futures import ThreadPoolExecutor

from dotenv import load_dotenv
from sentence_transformers import SentenceTransformer
from typesafe_sdk import Choice, TypeSafeClient

load_dotenv()

EVENTS = "runs/2026-11-26_haiku_medium_all/events.csv"
JUDGE_META = "runs/2026-11-29_judge/meta.json"
MIN_SIM = 0.4
WORKERS = 8

RUN = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path("runs") / f"{dt.date.today()}_jev_pairs"
RUN.mkdir(parents=True, exist_ok=True)

q = json.load(open(JUDGE_META, encoding="utf-8"))["jev_question"]
question = Choice(instructions=q["instructions"], criteria=q["criteria"])
(RUN / "meta.json").write_text(json.dumps(
    {"events": EVENTS, "min_sim": MIN_SIM, "embedding": "all-mpnet-base-v2", "date_rule": "enthalten oder ±1 Tag",
     "jev_model": "jev-latest", "jev_question": q}, indent=2, ensure_ascii=False))

ev = list(csv.DictReader(open(EVENTS, encoding="utf-8")))


def span(e):
    d = dt.date.fromisoformat(e["date"])
    if e["date_precision"] == "day":
        return d, d
    if e["date_precision"] == "month":
        nxt = (d.replace(day=28) + dt.timedelta(days=4)).replace(day=1)
        return d, nxt - dt.timedelta(days=1)
    return d.replace(month=1, day=1), d.replace(month=12, day=31)


S = [span(e) for e in ev]


def compatible(i, j):
    (a1, b1), (a2, b2) = S[i], S[j]
    if ev[i]["date_precision"] == ev[j]["date_precision"] == "day":
        return abs((a1 - a2).days) <= 1
    return (a1 <= a2 and b2 <= b1) or (a2 <= a1 and b1 <= b2)


E = SentenceTransformer("all-mpnet-base-v2").encode(
    [e["description"] for e in ev], normalize_embeddings=True, batch_size=64)
sim = E @ E.T
cand = [(i, j, float(sim[i, j])) for i in range(len(ev)) for j in range(i + 1, len(ev))
        if sim[i, j] >= MIN_SIM and ev[i]["line"] != ev[j]["line"] and compatible(i, j)]

out_path = RUN / "pairs.csv"
done = set()
if out_path.exists():
    done = {(int(r["event_a"]), int(r["event_b"])) for r in csv.DictReader(open(out_path, encoding="utf-8"))}
todo = [c for c in cand if (c[0], c[1]) not in done]
print(f"{len(cand)} Kandidaten, {len(done)} schon beurteilt, {len(todo)} offen", file=sys.stderr, flush=True)

new = not out_path.exists()
f = open(out_path, "a", newline="", encoding="utf-8")
out = csv.writer(f)
if new:
    out.writerow(["event_a", "event_b", "sim", "jev_p_same", "jev_choice", "jev_in", "jev_out"])
lock = threading.Lock()
count = [0]


def state(i):
    e = ev[i]
    return {"description": e["description"], "date": e["date"], "precision": e["date_precision"]}


def judge(c):
    i, j, s = c
    with TypeSafeClient(model="jev-latest") as jev:  # eigener Client je Aufruf, thread-sicher
        r = jev.system_one(state={"event_a": state(i), "event_b": state(j)}, questions={"same_event": question})
    a = r.choices["same_event"]
    with lock:
        out.writerow([i, j, f"{s:.4f}", f"{a.probabilities.get('same', 0):.4f}", a.choice,
                      r.usage.input_tokens or 0, r.usage.output_tokens or 0])
        f.flush()
        count[0] += 1
        if count[0] % 500 == 0:
            print(f"{count[0]}/{len(todo)}", file=sys.stderr, flush=True)


with ThreadPoolExecutor(WORKERS) as pool:
    for fut in [pool.submit(judge, c) for c in todo]:
        try:
            fut.result()
        except Exception as e:  # einzelne Fehler protokollieren; Neustart holt sie nach
            print(f"Fehler: {e!r}", file=sys.stderr, flush=True)
f.close()
print("fertig", file=sys.stderr)
