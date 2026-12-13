"""Einträge des Wikipedia-Portals "Current events" den Gruppen zuordnen.

Vorgehen wie bei der Gruppierung: Kandidaten sind Gruppen, deren Datum zum Tag des Eintrags passt
(enthalten bzw. ±1 Tag) und deren Beschreibung eine Embedding-Ähnlichkeit >= 0,4 zum Eintrag hat.
Jev beurteilt jedes Kandidatenpaar mit derselben Frage wie bei der Gruppierung. Je Eintrag gilt die
Gruppe mit der höchsten Wahrscheinlichkeit für "same" als Treffer.

Aufruf: wiki_match.py <weights.csv> <wikipedia.csv>
Ausgabe: runs/<datum>_wiki/pairs.csv (alle beurteilten Paare), matches.csv (je Eintrag), meta.json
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

JUDGE_META = "runs/2026-11-29_judge/meta.json"
MIN_SIM = 0.4
WORKERS = 8

WEIGHTS, WIKI = sys.argv[1], sys.argv[2]
RUN = pathlib.Path("runs") / f"{dt.date.today()}_wiki"
RUN.mkdir(parents=True, exist_ok=False)
q = json.load(open(JUDGE_META, encoding="utf-8"))["jev_question"]
question = Choice(instructions=q["instructions"], criteria=q["criteria"])
(RUN / "meta.json").write_text(json.dumps(
    {"weights": WEIGHTS, "wikipedia": WIKI, "min_sim": MIN_SIM, "embedding": "all-mpnet-base-v2",
     "date_rule": "enthalten oder ±1 Tag", "jev_model": "jev-latest", "jev_question": q}, indent=2,
    ensure_ascii=False))

groups = list(csv.DictReader(open(WEIGHTS, encoding="utf-8")))
wiki = list(csv.DictReader(open(WIKI, encoding="utf-8")))


def span(date, prec):
    d = dt.date.fromisoformat(date)
    if prec == "day":
        return d, d
    if prec == "month":
        nxt = (d.replace(day=28) + dt.timedelta(days=4)).replace(day=1)
        return d, nxt - dt.timedelta(days=1)
    return d.replace(month=1, day=1), d.replace(month=12, day=31)


def compatible(wdate, g):
    w = dt.date.fromisoformat(wdate)
    a, b = span(g["date"], g["date_precision"])
    if g["date_precision"] == "day":
        return abs((w - a).days) <= 1
    return a <= w <= b


model = SentenceTransformer("all-mpnet-base-v2")
G = model.encode([g["description"] for g in groups], normalize_embeddings=True, batch_size=64)
W = model.encode([w["text"] for w in wiki], normalize_embeddings=True, batch_size=64)
sim = W @ G.T
cand = [(i, j, float(sim[i, j])) for i in range(len(wiki)) for j in range(len(groups))
        if sim[i, j] >= MIN_SIM and compatible(wiki[i]["date"], groups[j])]
print(f"{len(wiki)} Einträge, {len(groups)} Gruppen, {len(cand)} Kandidatenpaare", file=sys.stderr, flush=True)

f = open(RUN / "pairs.csv", "w", newline="", encoding="utf-8")
out = csv.writer(f)
out.writerow(["wiki_id", "group", "sim", "jev_p_same", "jev_choice", "jev_in", "jev_out"])
lock = threading.Lock()
res = []


def judge(c):
    i, j, s = c
    a = {"description": wiki[i]["text"], "date": wiki[i]["date"], "precision": "day"}
    b = {"description": groups[j]["description"], "date": groups[j]["date"],
         "precision": groups[j]["date_precision"]}
    with TypeSafeClient(model="jev-latest") as jev:
        r = jev.system_one(state={"event_a": a, "event_b": b}, questions={"same_event": question})
    ans = r.choices["same_event"]
    p = ans.probabilities.get("same", 0)
    with lock:
        out.writerow([wiki[i]["id"], groups[j]["group"], f"{s:.4f}", f"{p:.4f}", ans.choice,
                      r.usage.input_tokens or 0, r.usage.output_tokens or 0])
        f.flush()
        res.append((i, j, s, p, ans.choice))


with ThreadPoolExecutor(WORKERS) as pool:
    for fut in [pool.submit(judge, c) for c in cand]:
        try:
            fut.result()
        except Exception as e:
            print(f"Fehler: {e!r}", file=sys.stderr, flush=True)
f.close()

best = {}
for i, j, s, p, ch in res:
    if ch == "same" and (i not in best or (p, s) > best[i][1:]):
        best[i] = (j, p, s)
with open(RUN / "matches.csv", "w", newline="", encoding="utf-8") as g:
    w = csv.writer(g)
    w.writerow(["wiki_id", "date", "category", "wiki_text", "group", "jev_p_same", "sim", "group_description"])
    for i, e in enumerate(wiki):
        j, p, s = best.get(i, (None, "", ""))
        w.writerow([e["id"], e["date"], e["category"], e["text"], groups[j]["group"] if j is not None else "",
                    f"{p:.4f}" if p != "" else "", f"{s:.4f}" if s != "" else "",
                    groups[j]["description"] if j is not None else ""])
print(f"{len(best)} von {len(wiki)} Einträgen einer Gruppe zugeordnet, "
      f"{len({b[0] for b in best.values()})} verschiedene Gruppen", file=sys.stderr)
