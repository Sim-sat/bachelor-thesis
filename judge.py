"""Markierte Paare (ref/paare.csv) von Jev und Claude Haiku beurteilen lassen.

Beide Modelle sehen dasselbe wie bei der manuellen Markierung: Beschreibung und Datum.
Ausgabe: runs/<datum>_judge/urteile.csv (id, jev_p_same, jev_choice, haiku_same) und raw.jsonl
"""
import csv
import datetime
import json
import pathlib

import anthropic
from dotenv import load_dotenv
from pydantic import BaseModel
from typesafe_sdk import Choice, TypeSafeClient

load_dotenv()

QUESTION = "Do both descriptions refer to the same real-world event?"
SAME = ("The same happening, possibly worded differently, or one being a direct part "
        "or immediate effect of the other.")
DIFFERENT = ("Different happenings, e.g. a different action, place or main actor, "
             "or a later reaction to the first.")

PROMPT = f"""{QUESTION}

same: {SAME}
different: {DIFFERENT}

Event A: {{a}}
Event B: {{b}}"""

MODEL = "claude-haiku-5-5"
EFFORT = "medium"


class Verdict(BaseModel):
    same: bool


def event(r, s):
    return {"description": r["description_" + s], "date": r["date_" + s], "precision": r["precision_" + s]}


rows = list(csv.DictReader(open("ref/paare.csv", encoding="utf-8")))
RUN = pathlib.Path("runs") / f"{datetime.date.today()}_judge"
RUN.mkdir(parents=True, exist_ok=False)
(RUN / "meta.json").write_text(json.dumps(
    {"jev_model": "jev-latest", "jev_question": {"instructions": QUESTION, "criteria": {"same": SAME, "different": DIFFERENT}},
     "claude_model": MODEL, "effort": EFFORT, "prompt": PROMPT}, indent=2, ensure_ascii=False))

question = Choice(instructions=QUESTION, criteria={"same": SAME, "different": DIFFERENT})
claude = anthropic.Anthropic()
usage = {"jev_in": 0, "jev_out": 0, "haiku_in": 0, "haiku_out": 0}

with TypeSafeClient(model="jev-latest") as jev, \
        open(RUN / "urteile.csv", "w", newline="", encoding="utf-8") as f, open(RUN / "raw.jsonl", "w") as raw:
    out = csv.writer(f)
    out.writerow(["id", "jev_p_same", "jev_choice", "jev_confidence", "haiku_same"])
    for r in rows:
        a, b = event(r, "a"), event(r, "b")
        j = jev.system_one(state={"event_a": a, "event_b": b}, questions={"same_event": question})
        ans = j.choices["same_event"]
        usage["jev_in"] += j.usage.input_tokens or 0
        usage["jev_out"] += j.usage.output_tokens or 0

        h = claude.messages.parse(
            model=MODEL, max_tokens=16000,
            thinking={"type": "adaptive", "display": "summarized"},
            output_config={"effort": EFFORT},
            messages=[{"role": "user", "content": PROMPT.format(a=json.dumps(a), b=json.dumps(b))}],
            output_format=Verdict,
        )
        usage["haiku_in"] += h.usage.input_tokens
        usage["haiku_out"] += h.usage.output_tokens
        same = h.parsed_output.same if h.parsed_output else ""

        out.writerow([r["id"], f"{ans.probabilities.get('same', 0):.4f}", ans.choice, f"{ans.confidence:.4f}", same])
        raw.write(json.dumps({"id": r["id"], "jev": j.model_dump(mode="json"), "haiku": h.to_dict()}, default=str) + "\n")
        f.flush(); raw.flush()

print(usage)
(RUN / "usage.json").write_text(json.dumps(usage, indent=2))
