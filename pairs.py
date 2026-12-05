"""Kandidatenpaare für die Gruppierung ziehen, die manuell markiert werden.

Vorauswahl wie in 5.4: verschiedene Artikel, Datum enthalten bzw. ±1 Tag.
Dann geschichtete Stichprobe über Ähnlichkeitsbereiche 0,4-1,0, damit nicht fast nur
eindeutig verschiedene Paare gezogen werden. Je Bereich eine Hälfte zur Wahl der Schwelle,
eine Hälfte zur Bewertung.

Ausgabe (blind, Beschreibung und Datum, ohne Ähnlichkeit, gemischt): ref/paare.csv, Spalte "gleich" ausfüllen (j/n)
Schlüssel: ref/paare_meta.csv (id, Ähnlichkeit, Bereich, Teil)
"""
import csv
import datetime as dt
import random
import sys

import numpy as np
from sentence_transformers import SentenceTransformer

RUN = sys.argv[1]  # z. B. runs/2026-11-26_haiku_medium_all
SEED = 2026
PER_BIN = 34
BINS = [(0.4, 0.5), (0.5, 0.6), (0.6, 0.7), (0.7, 0.8), (0.8, 0.9), (0.9, 1.01)]

ev = list(csv.DictReader(open(f"{RUN}/events.csv", encoding="utf-8")))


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
        return abs((a1 - a2).days) <= 1  # Zeitzonen, "overnight"
    return (a1 <= a2 and b2 <= b1) or (a2 <= a1 and b1 <= b2)  # eine Angabe enthält die andere


E = SentenceTransformer("all-mpnet-base-v2").encode(
    [e["description"] for e in ev], normalize_embeddings=True, batch_size=64)
sim = E @ E.T
cand = [(i, j, float(sim[i, j])) for i in range(len(ev)) for j in range(i + 1, len(ev))
        if ev[i]["line"] != ev[j]["line"] and compatible(i, j)]
print(f"{len(ev)} Ereignisse, {len(ev) * (len(ev) - 1) // 2} Paare, {len(cand)} nach Datumsvorauswahl",
      file=sys.stderr)

rng = random.Random(SEED)
picked = []
for lo, hi in BINS:
    pool = [c for c in cand if lo <= c[2] < hi]
    sel = rng.sample(pool, PER_BIN)
    for k, c in enumerate(sel):
        picked.append((*c, f"{lo:.1f}-{min(hi, 1.0):.1f}", "schwelle" if k % 2 == 0 else "bewertung"))
    print(f"{lo:.1f}-{min(hi, 1.0):.1f}: {len(pool)} Kandidaten, {PER_BIN} gezogen", file=sys.stderr)
rng.shuffle(picked)


cols = ["line", "description", "date", "precision"]  # was auch die Methode sieht; line zum Nachschlagen


def info(i):
    e = ev[i]
    return [e["line"], e["description"], e["date"], e["date_precision"]]


with open("ref/paare.csv", "w", newline="", encoding="utf-8") as f, \
        open("ref/paare_meta.csv", "w", newline="", encoding="utf-8") as g:
    w, m = csv.writer(f), csv.writer(g)
    w.writerow(["id"] + [f"{c}_a" for c in cols] + [f"{c}_b" for c in cols] + ["gleich", "notiz"])
    m.writerow(["id", "sim", "bereich", "teil", "event_a", "event_b"])
    for n, (i, j, s, b, t) in enumerate(picked, 1):
        w.writerow([n] + info(i) + info(j) + ["", ""])
        m.writerow([n, f"{s:.4f}", b, t, i, j])
