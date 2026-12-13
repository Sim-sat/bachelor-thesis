"""Gruppen gewichten: Jev (Fragetyp Score) und Claude Haiku auf derselben 5-stufigen Skala.

Eingabe ist nur die Beschreibung der Gruppe (5.5), nicht der Artikeltext. Frage und Skala wie im
Vortest (jev_test.py, haiku_test.py). Die dritte Variante, die Gruppengröße (Anzahl Artikel),
steht schon in groups.csv und wird nur übernommen.

Aufruf: weight.py <groups-Verzeichnis>   (z. B. runs/2026-12-04_groups)
Ausgabe: runs/<datum>_weights/weights.csv, raw.jsonl, meta.json, usage.json
Fortsetzbar: mit dem Ausgabeverzeichnis als zweitem Argument werden fertige Gruppen übersprungen.
"""
import csv
import datetime as dt
import json
import pathlib
import sys
import threading
from concurrent.futures import ThreadPoolExecutor

import anthropic
from dotenv import load_dotenv
from pydantic import BaseModel
from typesafe_sdk import Score, TypeSafeClient

load_dotenv()

MODEL = "claude-haiku-5-5"
EFFORT = "medium"
WORKERS = 8
INSTRUCTIONS = "Global significance of this news event"
CRITERIA = [
    "Local: relevant only to a city or region",
    "National: relevant to one country",
    "Regional: affects several countries",
    "International: consequences for many countries or major power blocs",
    "Global: worldwide consequences, historic significance",
]
PROMPT = ("Rate the global significance of this news event as a number from 0 to 4. Decimals are allowed.\n"
          + "\n".join(f"{i} = {c}" for i, c in enumerate(CRITERIA))
          + "\n\nEvent: {event}")


class Rating(BaseModel):
    score: float


SRC = pathlib.Path(sys.argv[1]) / "groups.csv"
RUN = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path("runs") / f"{dt.date.today()}_weights"
RUN.mkdir(parents=True, exist_ok=True)
(RUN / "meta.json").write_text(json.dumps(
    {"source": str(SRC), "jev_model": "jev-latest",
     "jev_question": {"instructions": INSTRUCTIONS, "criteria": CRITERIA},
     "claude_model": MODEL, "effort": EFFORT, "prompt": PROMPT}, indent=2, ensure_ascii=False))

groups = list(csv.DictReader(open(SRC, encoding="utf-8")))
out_path = RUN / "weights.csv"
done = set()
if out_path.exists():
    done = {r["group"] for r in csv.DictReader(open(out_path, encoding="utf-8"))}
todo = [g for g in groups if g["group"] not in done]
print(f"{len(groups)} Gruppen, {len(done)} fertig, {len(todo)} offen", file=sys.stderr, flush=True)

new = not out_path.exists()
f = open(out_path, "a", newline="", encoding="utf-8")
out = csv.writer(f)
if new:
    out.writerow(["group", "size", "articles", "description", "date", "date_precision", "status",
                  "jev_score", "jev_confidence", "haiku_score",
                  "jev_in", "jev_out", "haiku_in", "haiku_out"])
raw = open(RUN / "raw.jsonl", "a", encoding="utf-8")
question = Score(instructions=INSTRUCTIONS, criteria=CRITERIA)
claude = anthropic.Anthropic()
lock = threading.Lock()
count = [0]


def weigh(g):
    with TypeSafeClient(model="jev-latest") as jev:  # eigener Client je Aufruf, thread-sicher
        j = jev.system_one(state=g["description"], questions={"importance": question})
    s = j.scores["importance"]
    h = claude.messages.parse(
        model=MODEL, max_tokens=16000,
        thinking={"type": "adaptive", "display": "summarized"},
        output_config={"effort": EFFORT},
        messages=[{"role": "user", "content": PROMPT.format(event=g["description"])}],
        output_format=Rating,
    )
    hs = h.parsed_output.score if h.parsed_output else ""
    with lock:
        out.writerow([g["group"], g["size"], g["articles"], g["description"], g["date"], g["date_precision"],
                      g["status"], f"{s.score:.4f}", f"{s.confidence:.4f}", hs,
                      j.usage.input_tokens or 0, j.usage.output_tokens or 0,
                      h.usage.input_tokens, h.usage.output_tokens])
        raw.write(json.dumps({"group": g["group"], "jev": j.model_dump(mode="json"), "haiku": h.to_dict()},
                             default=str) + "\n")
        f.flush(); raw.flush()
        count[0] += 1
        if count[0] % 200 == 0:
            print(f"{count[0]}/{len(todo)}", file=sys.stderr, flush=True)


with ThreadPoolExecutor(WORKERS) as pool:
    for fut in [pool.submit(weigh, g) for g in todo]:
        try:
            fut.result()
        except Exception as e:  # einzelne Fehler protokollieren; Neustart holt sie nach
            print(f"Fehler: {e!r}", file=sys.stderr, flush=True)
f.close(); raw.close()

rows = list(csv.DictReader(open(out_path, encoding="utf-8")))
usage = {k: sum(int(r[k]) for r in rows) for k in ("jev_in", "jev_out", "haiku_in", "haiku_out")}
(RUN / "usage.json").write_text(json.dumps(usage, indent=2))
print(f"fertig: {len(rows)} Gruppen, Tokens {usage}", file=sys.stderr)
