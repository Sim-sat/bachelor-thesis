"""Gewichtung Prompt v2 (nur Jev): Frage nach den konkreten Folgen statt nach der globalen Bedeutung.

Hintergrund: Mit Prompt v1 (weight.py) bewertet Jev eher das Thema (UN, Klima, KI) als das, was
tatsächlich passiert ist. v2 wurde einmalig festgelegt und nicht an den Wikipedia-Ergebnissen angepasst.

Nur die Gruppen mit Datum im September 2026 werden neu bewertet (die übrigen zählen in weight_eval.py
ohnehin nicht). Alle Spalten aus dem v1-Lauf bleiben erhalten; jev_score/jev_confidence/jev_in/jev_out
enthalten v2, die v1-Werte stehen in jev_v1_score/jev_v1_confidence. Damit läuft weight_eval.py direkt.

Aufruf: weight_jev_v2.py [runs/<datum>_weights/weights.csv] [Ausgabeverzeichnis]
Fortsetzbar: fertige Gruppen werden übersprungen.
"""
import csv
import datetime as dt
import json
import pathlib
import sys
import threading
from concurrent.futures import ThreadPoolExecutor

from dotenv import load_dotenv
from typesafe_sdk import Score, TypeSafeClient

load_dotenv()

WORKERS = 8
INSTRUCTIONS = ("How far-reaching are the concrete consequences of this news event? "
                "Judge what actually happened or was decided, not how important the topic sounds. "
                "Meetings, statements and anniversaries only count by what they changed.")
CRITERIA = [
    "Local: consequences only for a city or region",
    "National: consequences for one country",
    "Regional: consequences for several neighbouring countries",
    "International: consequences for many countries or major powers",
    "Global: worldwide consequences for a large part of the world's population",
]

SRC = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "runs/2026-12-10_weights/weights.csv")
RUN = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path("runs") / f"{dt.date.today()}_weights_jev_v2"
RUN.mkdir(parents=True, exist_ok=True)
(RUN / "meta.json").write_text(json.dumps(
    {"source": str(SRC), "jev_model": "jev-latest", "filter": "date startswith 2026-09",
     "jev_question": {"instructions": INSTRUCTIONS, "criteria": CRITERIA}}, indent=2, ensure_ascii=False))

src = [g for g in csv.DictReader(open(SRC, encoding="utf-8")) if g["date"].startswith("2026-09")]
fields = list(src[0].keys()) + ["jev_v1_score", "jev_v1_confidence"]
out_path = RUN / "weights.csv"
done = set()
if out_path.exists():
    done = {r["group"] for r in csv.DictReader(open(out_path, encoding="utf-8"))}
todo = [g for g in src if g["group"] not in done]
print(f"{len(src)} Septembergruppen, {len(done)} fertig, {len(todo)} offen", file=sys.stderr, flush=True)

new = not out_path.exists()
f = open(out_path, "a", newline="", encoding="utf-8")
out = csv.DictWriter(f, fieldnames=fields)
if new:
    out.writeheader()
raw = open(RUN / "raw.jsonl", "a", encoding="utf-8")
question = Score(instructions=INSTRUCTIONS, criteria=CRITERIA)
lock = threading.Lock()
count = [0]


def weigh(g):
    with TypeSafeClient(model="jev-latest") as jev:  # eigener Client je Aufruf, thread-sicher
        j = jev.system_one(state=g["description"], questions={"importance": question})
    s = j.scores["importance"]
    row = dict(g, jev_v1_score=g["jev_score"], jev_v1_confidence=g["jev_confidence"],
               jev_score=f"{s.score:.4f}", jev_confidence=f"{s.confidence:.4f}",
               jev_in=j.usage.input_tokens or 0, jev_out=j.usage.output_tokens or 0)
    with lock:
        out.writerow(row)
        raw.write(json.dumps({"group": g["group"], "jev": j.model_dump(mode="json")}, default=str) + "\n")
        f.flush(); raw.flush()
        count[0] += 1
        if count[0] % 100 == 0:
            print(f"{count[0]}/{len(todo)}", file=sys.stderr, flush=True)


with ThreadPoolExecutor(WORKERS) as pool:
    for fut in [pool.submit(weigh, g) for g in todo]:
        try:
            fut.result()
        except Exception as e:  # einzelne Fehler protokollieren; Neustart holt sie nach
            print(f"Fehler: {e!r}", file=sys.stderr, flush=True)
f.close(); raw.close()

rows = list(csv.DictReader(open(out_path, encoding="utf-8")))
usage = {k: sum(int(r[k]) for r in rows) for k in ("jev_in", "jev_out")}
(RUN / "usage.json").write_text(json.dumps(usage, indent=2))
print(f"fertig: {len(rows)} Gruppen, Tokens {usage}", file=sys.stderr)
