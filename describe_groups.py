"""Je Gruppe eine Beschreibung, ein Datum und einen Status bestimmen.

Beschreibung: Gruppen mit einem Ereignis behalten dessen Beschreibung; größere Gruppen bekommen
eine neue von Claude Haiku, die aus allen Beschreibungen der Mitglieder zusammengefasst wird.
Datum (ohne Modell): Es zählen nur die Mitglieder mit der genauesten Angabe. Liegen deren Daten
höchstens einen Tag auseinander (Zeitzonen), gilt das häufigste. Sonst wird auf die nächstgröbere
Angabe ausgewichen, die alle umfasst (Monat, dann Jahr), z. B. bei mehrtägigen Ereignissen.
Status: occurred, sobald ein Mitglied occurred ist, sonst planned.

Aufruf: describe_groups.py <jev_pairs-Verzeichnis>   (liest dort groups.csv)
Ausgabe: runs/<datum>_groups/ mit groups.csv (eine Zeile pro Gruppe), raw.jsonl, meta.json, usage.json
"""
import collections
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

load_dotenv()

MODEL = "claude-haiku-5-5"
EFFORT = "medium"
WORKERS = 8
PROMPT = """The following descriptions, taken from different news articles, all refer to the same real-world event.
Write one description of this event: one English sentence in the present tense, saying who did what and where if known.
Only state what the descriptions agree on; leave out details that only some of them mention or that contradict each other.

{items}"""

SRC = pathlib.Path(sys.argv[1]) / "groups.csv"
RUN = pathlib.Path("runs") / f"{dt.date.today()}_groups"
RUN.mkdir(parents=True, exist_ok=False)
(RUN / "meta.json").write_text(json.dumps(
    {"source": str(SRC), "model": MODEL, "effort": EFFORT, "prompt": PROMPT,
     "date_rule": "genaueste Angaben; Spanne <= 1 Tag: häufigstes, sonst Monat bzw. Jahr, das alle umfasst",
     "status_rule": "occurred, sobald ein Mitglied occurred"}, indent=2, ensure_ascii=False))


class Description(BaseModel):
    description: str


groups = collections.defaultdict(list)
for r in csv.DictReader(open(SRC, encoding="utf-8")):
    groups[int(r["group"])].append(r)

RANK = {"day": 0, "month": 1, "year": 2}


def group_date(m):
    best = min(RANK[r["date_precision"]] for r in m)
    prec = [k for k, v in RANK.items() if v == best][0]
    dates = [dt.date.fromisoformat(r["date"]) for r in m if r["date_precision"] == prec]
    if prec == "day" and (max(dates) - min(dates)).days > 1:
        if len({(d.year, d.month) for d in dates}) == 1:
            return dates[0].replace(day=1).isoformat(), "month", True
        prec, dates = "month", [d.replace(day=1) for d in dates]
    if prec == "month" and len({(d.year, d.month) for d in dates}) > 1:
        return dates[0].replace(month=1, day=1).isoformat(), "year", True
    c = collections.Counter(dates)
    top = max(c.values())
    return min(d for d in c if c[d] == top).isoformat(), prec, prec != {0: "day", 1: "month", 2: "year"}[best]


claude = anthropic.Anthropic()
usage = {"in": 0, "out": 0}
lock = threading.Lock()
desc = {}
raw = open(RUN / "raw.jsonl", "w", encoding="utf-8")


def describe(gid):
    m = groups[gid]
    items = "\n".join(f"- {r['description']}" for r in m)
    h = claude.messages.parse(
        model=MODEL, max_tokens=16000,
        thinking={"type": "adaptive", "display": "summarized"},
        output_config={"effort": EFFORT},
        messages=[{"role": "user", "content": PROMPT.format(items=items)}],
        output_format=Description,
    )
    with lock:
        usage["in"] += h.usage.input_tokens
        usage["out"] += h.usage.output_tokens
        desc[gid] = h.parsed_output.description if h.parsed_output else ""
        raw.write(json.dumps({"group": gid, "response": h.to_dict()}, default=str) + "\n")
        raw.flush()


big = [g for g, m in groups.items() if len(m) > 1]
with ThreadPoolExecutor(WORKERS) as pool:
    for fut in [pool.submit(describe, g) for g in big]:
        fut.result()
raw.close()

coarser = 0
with open(RUN / "groups.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["group", "size", "articles", "description", "date", "date_precision", "date_coarsened", "status",
                "events"])
    for gid in sorted(groups):
        m = groups[gid]
        d, p, c = group_date(m) if len(m) > 1 else (m[0]["date"], m[0]["date_precision"], False)
        coarser += c
        status = "occurred" if any(r["status"] == "occurred" for r in m) else "planned"
        w.writerow([gid, len(m), len({r["line"] for r in m}), desc.get(gid, m[0]["description"]), d, p, c, status,
                    " ".join(r["event"] for r in m)])

(RUN / "usage.json").write_text(json.dumps(usage, indent=2))
print(f"{len(groups)} Gruppen, {len(big)} beschrieben, Datum vergröbert bei {coarser}, Tokens {usage}",
      file=sys.stderr)
