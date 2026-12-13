"""Zuordnungen Wikipedia-Eintrag -> Gruppe nacheinander prüfen.

Beim ersten Aufruf werden alle zugeordneten Einträge aus matches.csv nach ref/wiki_zuordnung.csv kopiert
(quelle = bester). Danach werden bei jedem Aufruf weitere Kandidatenpaare aus pairs.csv mit
jev_p_same >= MIN_P ergänzt (quelle = weitere), weil eine Gruppe auch Teil eines Eintrags sein kann
und aufgeteilte Gruppen sonst nicht zählen.
Frage: Ist das Ereignis der Gruppe im Eintrag enthalten (gleich oder als Teil)?
Tasten: j = gleich, n = verschieden, u = unklar (n + Notiz "unklar"),
        k = Kommentar eingeben (danach j/n/u), z = zurück, q = beenden.
Gespeichert wird nach jedem Eintrag; schon markierte werden übersprungen.

Aufruf: label_wiki.py [runs/<datum>_wiki]
"""
import csv
import os
import shutil
import sys
import termios
import textwrap
import tty

RUN = sys.argv[1] if len(sys.argv) > 1 else "runs/2026-12-10_wiki"
PATH = "ref/wiki_zuordnung.csv"
MIN_P = 0.5
FIELDS = ["wiki_id", "date", "category", "wiki_text", "group", "group_date", "group_precision",
          "group_description", "jev_p_same", "gleich", "notiz", "quelle"]
meta = __import__("json").load(open(f"{RUN}/meta.json", encoding="utf-8"))
groups = {g["group"]: g for g in csv.DictReader(open(meta["weights"], encoding="utf-8"))}

if not os.path.exists(PATH):
    with open(PATH, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS)
        w.writeheader()
        n = 0
        for m in csv.DictReader(open(f"{RUN}/matches.csv", encoding="utf-8")):
            if not m["group"]:
                continue
            g = groups[m["group"]]
            w.writerow({"wiki_id": m["wiki_id"], "date": m["date"], "category": m["category"],
                        "wiki_text": m["wiki_text"], "group": m["group"], "group_date": g["date"],
                        "group_precision": g["date_precision"], "group_description": g["description"],
                        "jev_p_same": m["jev_p_same"], "gleich": "", "notiz": "", "quelle": "bester"})
            n += 1
    print(f"{PATH} angelegt ({n} Zuordnungen)")

rows = list(csv.DictReader(open(PATH, encoding="utf-8")))
for r in rows:
    r["quelle"] = r.get("quelle") or "bester"
seen = {(r["wiki_id"], r["group"]) for r in rows}
wiki = {m["wiki_id"]: m for m in csv.DictReader(open(f"{RUN}/matches.csv", encoding="utf-8"))}
extra = sorted((p for p in csv.DictReader(open(f"{RUN}/pairs.csv", encoding="utf-8"))
                if float(p["jev_p_same"]) >= MIN_P and (p["wiki_id"], p["group"]) not in seen),
               key=lambda p: (int(p["wiki_id"]), p["group"]))
for p in extra:
    m, g = wiki[p["wiki_id"]], groups[p["group"]]
    rows.append({"wiki_id": p["wiki_id"], "date": m["date"], "category": m["category"],
                 "wiki_text": m["wiki_text"], "group": p["group"], "group_date": g["date"],
                 "group_precision": g["date_precision"], "group_description": g["description"],
                 "jev_p_same": p["jev_p_same"], "gleich": "", "notiz": "", "quelle": "weitere"})


def save():
    tmp = PATH + ".tmp"
    with open(tmp, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS)
        w.writeheader()
        w.writerows(rows)
    os.replace(tmp, PATH)


def key():
    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        return sys.stdin.read(1).lower()
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)


def show(r):
    w = max(min(shutil.get_terminal_size().columns, 100) - 4, 40)
    done = sum(1 for x in rows if x["gleich"].strip())
    print("\033[2J\033[H", end="")
    print(f"Zuordnung {rows.index(r) + 1}/{len(rows)}   ({done} markiert, {r['quelle']})\n")
    print(f"  WIKIPEDIA  {r['date']}   ({r['category']})")
    print(textwrap.indent(textwrap.fill(r["wiki_text"], w), "    "), "\n")
    d, p = r["group_date"], r["group_precision"]
    d = {"month": d[:7], "year": d[:4]}.get(p, d)
    print(f"  GRUPPE     {d} ({p})   Gruppe {r['group']}")
    print(textwrap.indent(textwrap.fill(r["group_description"], w), "    "), "\n")
    if r["gleich"]:
        print(f"  bisher: {r['gleich']} {r['notiz']}\n")
    print("  [j] gleich  [n] verschieden  [u] unklar  [k] Kommentar  [z] zurück  [q] beenden")


history = []
i = 0
while True:
    while i < len(rows) and rows[i]["gleich"].strip():
        i += 1
    if i >= len(rows):
        print("\nAlle Zuordnungen markiert.")
        break
    r = rows[i]
    show(r)
    c = key()
    if c in ("q", "\x03"):
        break
    if c == "z":
        if history:
            i = history.pop()
            rows[i]["gleich"] = ""
            save()
        continue
    if c == "k":
        print("\n  Kommentar: ", end="", flush=True)
        r["notiz"] = input().strip()
        show(r)
        c = key()
        while c not in "jnu":
            c = key()
    if c == "u":
        r["gleich"] = "n"
        if "unklar" not in r["notiz"]:
            r["notiz"] = (r["notiz"] + "; unklar").lstrip("; ")
    elif c in ("j", "n"):
        r["gleich"] = c
    else:
        continue
    save()
    history.append(i)
    i += 1

done = [x for x in rows if x["gleich"].strip()]
print(f"\n{len(done)}/{len(rows)} markiert, davon {sum(x['gleich'] == 'j' for x in done)} gleich -> {PATH}")
