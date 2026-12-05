"""Ereignisse anhand der Jev-Urteile gruppieren.

Ein Paar ist ein Link, wenn Jev "same" wählt. Zwei Gruppen werden über einen Link nur zusammengelegt,
wenn (Average-Linkage) mindestens die Hälfte aller Paare zwischen ihnen Links sind; nicht beurteilte
Paare zählen als verschieden. So reicht ein einzelnes Brückenpaar nicht, um zwei Ereignisse zu verketten.
Nie werden zwei Ereignisse aus demselben Artikel in eine Gruppe gelegt (5.4). Sicherste Links zuerst;
die Links werden wiederholt durchlaufen, bis sich nichts mehr ändert.

Aufruf: group.py <jev_pairs-Verzeichnis> [single | schwelle]
  ohne:     Jev-Links, Average-Linkage      -> groups.csv
  single:   Jev-Links, transitiv (Vergleich) -> groups_single.csv
  schwelle: Embedding >= schwelle, transitiv -> groups_emb<schwelle>.csv
Ausgabe im selben Verzeichnis (eine Zeile pro Ereignis), Statistik auf stderr
"""
import collections
import csv
import json
import sys

RUN = sys.argv[1]
ARG = sys.argv[2] if len(sys.argv) > 2 else None
meta = json.load(open(f"{RUN}/meta.json", encoding="utf-8"))
ev = list(csv.DictReader(open(meta["events"], encoding="utf-8")))
pairs = list(csv.DictReader(open(f"{RUN}/pairs.csv", encoding="utf-8")))

if ARG is None or ARG == "single":
    links = [p for p in pairs if p["jev_choice"] == "same"]
    links.sort(key=lambda p: (-float(p["jev_p_same"]), -float(p["sim"])))
    average = ARG is None
    name = "groups.csv" if average else "groups_single.csv"
else:
    th = float(ARG)
    links = [p for p in pairs if float(p["sim"]) >= th]
    links.sort(key=lambda p: -float(p["sim"]))
    average = False
    name = f"groups_emb{th:.2f}.csv"

linked = {(int(p["event_a"]), int(p["event_b"])) for p in links}


def is_link(i, j):
    return (min(i, j), max(i, j)) in linked


root = list(range(len(ev)))                       # Gruppe je Ereignis
members = {i: [i] for i in range(len(ev))}        # Ereignisse je Gruppe
articles = {i: {ev[i]["line"]} for i in range(len(ev))}

blocked = set()
changed = True
while changed:
    changed = False
    for p in links:
        a, b = root[int(p["event_a"])], root[int(p["event_b"])]
        if a == b:
            continue
        if articles[a] & articles[b]:  # würde zwei Ereignisse desselben Artikels verbinden
            blocked.add((p["event_a"], p["event_b"]))
            continue
        if average:
            n = sum(is_link(x, y) for x in members[a] for y in members[b])
            if n < 0.5 * len(members[a]) * len(members[b]):
                continue
        for x in members[b]:
            root[x] = a
        members[a] += members.pop(b)
        articles[a] |= articles.pop(b)
        changed = True
    if not average:  # transitiv: ein Durchlauf genügt
        break

order = sorted(members.values(), key=lambda g: -len(g))

with open(f"{RUN}/{name}", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["group", "size", "event", "line", "description", "date", "date_precision", "status"])
    for gid, g in enumerate(order, 1):
        for i in sorted(g, key=lambda i: (ev[i]["date"], int(ev[i]["line"]))):
            e = ev[i]
            w.writerow([gid, len(g), i, e["line"], e["description"], e["date"], e["date_precision"], e["status"]])

sizes = collections.Counter(len(g) for g in order)
print(f"{name}: {len(links)} Links, {'Average-Linkage' if average else 'transitiv'}, "
      f"{len(blocked)} wegen gleichem Artikel verworfen", file=sys.stderr)
print(f"{len(ev)} Ereignisse -> {len(order)} Gruppen, davon {sum(1 for g in order if len(g) > 1)} mit >1 Ereignis",
      file=sys.stderr)
print("Größenverteilung:", dict(sorted(sizes.items())), file=sys.stderr)
