import csv
import datetime
import importlib.metadata
import json
import os
import pathlib
import sys
from typing import Literal

import anthropic
from dotenv import load_dotenv
from pydantic import BaseModel

load_dotenv()

MODEL = "claude-haiku-5-5"

PROMPT_VERSION = "v2"
PROMPT = """Extract all events from the news article below.

An event is a concrete happening that the article explicitly reports as having occurred or as firmly planned. Judge only by what the article says. Historical happenings count if the article dates them, even if they are mentioned only in passing.

Time:
- The article itself must give a point or period in time for the happening. Do not use outside knowledge.
- The time must belong to the happening itself. If only the date of a statement about it or the publication date is known, skip the happening. The date of a statement is not the date of what it reports: in "X said on Tuesday that he had signed the deal", Tuesday dates the statement, and the signing has no time of its own.
- A time reference carries over to the following sentences as long as they clearly describe the same episode.
- If the time is uncertain, keep only the part that is certain. If not even the year is certain, skip the happening.

Not events:
- Speculation, forecasts, hypothetical or negated happenings, and intentions without a reported realisation.
- Planned happenings without any time. A planned happening counts if the article gives a time for it, even a coarse one such as "next year" or "in October". Something "expected" at a given time counts as planned.
- States, ongoing processes and developments, opinions, evaluations, statistics and trends.
- Communication of any kind, such as statements, interviews, speeches, briefings, press conferences, letters, adverts, social media posts, criticism, and newspaper or magazine articles. If a communication reports a happening, extract that happening only if the article gives a time for the happening itself.

These count as events: meetings, summits, phone calls, negotiations and visits, as well as invitations, applications, court rulings, resignations, official notifications and the publication of a report, study or book. Newspaper and magazine articles, interviews and opinion pieces are not publications in this sense. For an announcement, extract the announced happening with its date, not the announcement.

One or several events:
- Extract each happening only once per article, using the most specific time given.
- Steps of a happening at the same time and place by the same actors, its start (such as an arrival for a summit), its direct effects and its details belong to that happening.
- Happenings with different main actors are separate events, even if they are causally linked or simultaneous.
- Several similar happenings that the article names individually are separate events: "elections in Poland, Italy and Spain next year" are three events. If they are only counted, extract one event.
- A single happening that affects several places is one event.

For each event give:
- description: one English sentence in the present tense, saying who did what and where if known
- date: YYYY-MM-DD, the point in time or the start of the period. Resolve relative dates that refer to the happening ("on Tuesday") using the publication date, but never use the publication date in place of a missing time. With precision month write YYYY-MM-01, with precision year write YYYY-01-01.
- date_precision:
  - day only if the article's wording fixes the day. If you would have to guess the day or work it out from outside knowledge, use month or year.
  - month for a month or a vague period such as "last week" or "late last month"; if the period spans two months, use the month with more days
  - year for a year or a season
  - "overnight" means the night before publication: the day before, precision day
  - "this weekend" gives Saturday with precision day only for a happening that lasts the weekend; otherwise use month
- status: occurred, or planned if the happening lies after the publication date

Published: {published}
Headline: {headline}

{body}"""


class Event(BaseModel):
    description: str
    date: datetime.date
    date_precision: Literal["day", "month", "year"]
    status: Literal["occurred", "planned"]


class Events(BaseModel):
    events: list[Event]


EFFORT = os.environ.get("EFFORT", "medium")  # Testlauf: EFFORT=max
THINKING = {"type": "adaptive", "display": "summarized"}  # display ändert nur, was zurückkommt
ALL = bool(os.environ.get("ALL"))  # ALL=1: alle Artikel statt nur der 50 annotierten
base = pathlib.Path("runs") / f"{datetime.date.today()}_haiku_{EFFORT}{'_all' if ALL else ''}"
RUN, i = base, 2
while RUN.exists():  # mehrere Läufe am selben Tag: _2, _3, …
    RUN, i = base.with_name(f"{base.name}_{i}"), i + 1
RUN.mkdir(parents=True)
client = anthropic.Anthropic()  # Reads ANTHROPIC_API_KEY.
lines = open(sys.argv[1], encoding="utf-8").readlines()
todo = [l.split()[0] for l in open("ref/annotated.txt") if l.strip()]  # "B" = Überschrift ohne Ereignis
if ALL:
    todo = [str(n) for n in range(1, len(lines) + 1)]

# Few-Shot (FEWSHOT=1): Artikel 9 und 16 mit der eigenen Annotation (ref/pilot.csv) als vorgemachte Beispiele,
# gleicher Prompt wie v2; die Artikel gehören nicht zu den 50 ausgewerteten
examples = []
if os.environ.get("FEWSHOT"):
    PROMPT_VERSION += "+fewshot"
    ann = list(csv.DictReader(open("ref/pilot.csv", encoding="utf-8")))
    for n in (9, 16):
        a = json.loads(lines[n - 1])
        evs = [{k: e[k] for k in ("description", "date", "date_precision", "status")}
               for e in ann if e["article_id"] == a["id"]]
        assert evs, n
        examples += [{"role": "user", "content": PROMPT.format(**a)},
                     {"role": "assistant", "content": json.dumps({"events": evs}, ensure_ascii=False)}]

(RUN / "meta.json").write_text(json.dumps(
    {"prompt_version": PROMPT_VERSION, "model": MODEL, "effort": EFFORT, "thinking": THINKING, "sdk": importlib.metadata.version("anthropic"),
     "prompt": PROMPT, "examples": examples}, indent=2, ensure_ascii=False))

with open(RUN / "raw.jsonl", "w") as raw, open(RUN / "events.csv", "w", newline="") as f:
    out = csv.writer(f)
    out.writerow(["line", "article_id", "description", "date", "date_precision", "status"])
    for n in todo:
        a = json.loads(lines[int(n) - 1])
        r = client.messages.parse(
            model=MODEL,
            max_tokens=16000,
            thinking=THINKING,
            output_config={"effort": EFFORT},
            messages=examples + [{"role": "user", "content": PROMPT.format(**a)}],
            output_format=Events,
        )
        raw.write(json.dumps({"line": n, "response": r.to_dict()}, default=str) + "\n")
        if r.parsed_output is None:
            print(f"Zeile {n}: stop_reason={r.stop_reason}, übersprungen", file=sys.stderr)
            continue
        for e in r.parsed_output.events:
            out.writerow([n, a["id"], e.description, e.date, e.date_precision, e.status])
        raw.flush(); f.flush()  # Zwischenstand sichern
        print(f"Zeile {n}: {len(r.parsed_output.events)} Ereignisse", file=sys.stderr)
