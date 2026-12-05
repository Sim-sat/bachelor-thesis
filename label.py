"""Paare aus ref/paare.csv nacheinander markieren.

Tasten: j = gleich, n = verschieden, u = unklar (n + Notiz "unklar"),
        k = Kommentar eingeben (danach j/n), z = zurück zum vorigen Paar, q = beenden.
Gespeichert wird nach jedem Paar; schon markierte Paare werden übersprungen.
"""
import csv
import os
import shutil
import sys
import termios
import textwrap
import tty

PATH = sys.argv[1] if len(sys.argv) > 1 else "ref/paare.csv"
rows = list(csv.DictReader(open(PATH, encoding="utf-8")))
fields = list(rows[0].keys())


def save():
    tmp = PATH + ".tmp"
    with open(tmp, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        w.writerows(rows)
    os.replace(tmp, PATH)  # atomar, damit bei Abbruch nichts kaputtgeht


def key():
    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        return sys.stdin.read(1).lower()
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)


def show(r, done):
    w = max(min(shutil.get_terminal_size().columns, 100) - 4, 40)
    print("\033[2J\033[H", end="")  # Bildschirm leeren
    print(f"Paar {r['id']}   ({done}/{len(rows)} markiert)\n")
    for s in "ab":
        d = r.get("date_" + s, "")
        p = r.get("precision_" + s, "")
        d = {"month": d[:7], "year": d[:4]}.get(p, d)  # 2026-09-01/month -> 2026-09
        print(f"  {s.upper()}  {d} ({p})   Artikel {r['line_' + s]}")
        print(textwrap.indent(textwrap.fill(r["description_" + s], w), "    "), "\n")
    if r["gleich"]:
        print(f"  bisher: {r['gleich']} {r['notiz']}\n")
    print("  [j] gleich  [n] verschieden  [u] unklar  [k] Kommentar  [z] zurück  [q] beenden")


history = []
i = 0
while True:
    while i < len(rows) and rows[i]["gleich"].strip():
        i += 1
    if i >= len(rows):
        print("\nAlle Paare markiert.")
        break
    r = rows[i]
    show(r, sum(1 for x in rows if x["gleich"].strip()))
    c = key()
    if c == "q" or c == "\x03":
        break
    if c == "z":
        if history:
            i = history.pop()
            rows[i]["gleich"] = ""  # zum erneuten Markieren freigeben
            save()
        continue
    if c == "k":
        print("\n  Kommentar: ", end="", flush=True)
        r["notiz"] = input().strip()
        show(r, sum(1 for x in rows if x["gleich"].strip()))
        c = key()
        while c not in "jnu":
            c = key()
    if c == "u":
        r["gleich"], r["notiz"] = "n", (r["notiz"] + "; unklar").lstrip("; ") if "unklar" not in r["notiz"] else r["notiz"]
    elif c in ("j", "n"):
        r["gleich"] = c
    else:
        continue
    save()
    history.append(i)
    i += 1

print(f"\n{sum(1 for x in rows if x['gleich'].strip())}/{len(rows)} markiert, gespeichert in {PATH}")
