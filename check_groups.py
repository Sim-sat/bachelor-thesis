"""Reinheit der größten Gruppen prüfen.

Beim ersten Aufruf werden die N größten Gruppen aus groups.csv nach ref/gruppen.csv kopiert.
Danach wird jede Gruppe angezeigt. Man tippt die Nummern der Ereignisse, die NICHT zum
Hauptereignis der Gruppe passen (z. B. "3 7 12"). Hauptereignis = das, was die meisten
Mitglieder beschreiben. Leer + Enter = alles passt. z = vorige Gruppe neu, q = beenden.
Gespeichert wird nach jeder Gruppe; fertige Gruppen werden übersprungen.

Aufruf: check_groups.py [groups.csv] [N]
"""
import csv
import os
import shutil
import sys
import textwrap

SRC = sys.argv[1] if len(sys.argv) > 1 else "runs/2026-12-01_jev_pairs/groups.csv"
N = int(sys.argv[2]) if len(sys.argv) > 2 else 20
PATH = "ref/gruppen.csv"

if not os.path.exists(PATH):
    src = [r for r in csv.DictReader(open(SRC, encoding="utf-8")) if int(r["group"]) <= N]
    with open(PATH, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(src[0].keys()) + ["passt", "notiz"])
        w.writeheader()
        w.writerows({**r, "passt": "", "notiz": ""} for r in src)
    print(f"{PATH} angelegt aus {SRC} ({N} Gruppen, {len(src)} Ereignisse)")

rows = list(csv.DictReader(open(PATH, encoding="utf-8")))
fields = list(rows[0].keys())
groups = {}
for r in rows:
    groups.setdefault(r["group"], []).append(r)
order = sorted(groups, key=int)


def save():
    tmp = PATH + ".tmp"
    with open(tmp, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        w.writerows(rows)
    os.replace(tmp, PATH)


def show(g):
    w = max(min(shutil.get_terminal_size().columns, 110) - 18, 40)
    print("\033[2J\033[H", end="")
    done = sum(1 for k in order if groups[k][0]["passt"])
    print(f"Gruppe {g}  ({len(groups[g])} Ereignisse)   [{done}/{len(order)} Gruppen geprüft]\n")
    for n, r in enumerate(groups[g], 1):
        d, p = r["date"], r["date_precision"]
        d = {"month": d[:7], "year": d[:4]}.get(p, d)
        lines = textwrap.wrap(r["description"], w) or [""]
        print(f"{n:>3}  {d:<10} {lines[0]}")
        for l in lines[1:]:
            print(f"{'':>15}{l}")
    print("\nNummern, die NICHT passen (leer = alle passen), z = zurück, q = beenden")


history = []
i = 0
while i < len(order):
    g = order[i]
    if groups[g][0]["passt"]:
        i += 1
        continue
    show(g)
    a = input("> ").strip().lower()
    if a == "q":
        break
    if a == "z":
        if history:
            i = history.pop()
            for r in groups[order[i]]:
                r["passt"] = ""
            save()
        continue
    try:
        bad = {int(x) for x in a.replace(",", " ").split()}
    except ValueError:
        continue
    if any(b < 1 or b > len(groups[g]) for b in bad):
        continue
    note = input("Notiz (optional): ").strip()
    for n, r in enumerate(groups[g], 1):
        r["passt"] = "n" if n in bad else "j"
    groups[g][0]["notiz"] = note
    save()
    history.append(i)
    i += 1

done = [k for k in order if groups[k][0]["passt"]]
ev = [r for k in done for r in groups[k]]
ok = sum(r["passt"] == "j" for r in ev)
print(f"\n{len(done)}/{len(order)} Gruppen geprüft", end="")
if ev:
    print(f", {ok}/{len(ev)} Ereignisse passen ({ok / len(ev):.1%}), "
          f"{sum(all(r['passt'] == 'j' for r in groups[k]) for k in done)} Gruppen ganz rein")
else:
    print()
