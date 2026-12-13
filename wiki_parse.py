"""Wikipedia-Portal "Current events" (Monatsarchiv) in eine Liste von Ereignissen umwandeln.

Ein Ereignis ist ein Listenpunkt ohne Unterliste (Blatt). Übergeordnete Listenpunkte sind Themen
(z. B. "Middle Eastern crisis > 2026 Iran war") und werden als Pfad mitgespeichert.
Quellenangaben in Klammern am Ende, z. B. "(BBC News)", werden entfernt.

Aufruf: wiki_parse.py ref/wikipedia/september_2026.html
Ausgabe: gleiche Datei mit .csv (id, date, category, topic, text)
"""
import csv
import re
import sys
from html.parser import HTMLParser

SRC = sys.argv[1]


class P(HTMLParser):
    def __init__(self):
        super().__init__()
        self.date = None
        self.in_date = False
        self.in_content = 0      # Tiefe der div-Verschachtelung im Inhaltsbereich
        self.in_cat = False
        self.category = ""
        self.stack = []          # offene li: [text, hat_unterliste]
        self.rows = []
        self.cat_buf = ""

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        cls = a.get("class") or ""
        if tag == "span" and "dtstart" in cls:
            self.in_date = True
        if tag == "div":
            if "current-events-content" in cls:
                self.in_content = 1
            elif self.in_content:
                self.in_content += 1
        if not self.in_content:
            return
        if tag == "p":
            self.in_cat, self.cat_buf = True, ""
        elif tag == "li":
            self.stack.append(["", False])
        elif tag == "ul" and self.stack:
            self.stack[-1][1] = True

    def handle_endtag(self, tag):
        if tag == "span" and self.in_date:
            self.in_date = False
        if not self.in_content:
            return
        if tag == "div":
            self.in_content -= 1
            if not self.in_content:
                self.category = ""
        elif tag == "p" and self.in_cat:
            self.in_cat = False
            self.category = self.cat_buf.strip()
        elif tag == "li" and self.stack:
            text, has_sub = self.stack.pop()
            if not has_sub:
                text = re.sub(r"\s+", " ", text).strip()
                text = re.sub(r"(\s*\([^()]*\))+\s*$", "", text) if text.endswith(")") else text
                topic = " > ".join(re.sub(r"\s+", " ", s[0]).strip() for s in self.stack)
                self.rows.append([self.date, self.category, topic, text])

    def handle_data(self, data):
        if self.in_date:
            self.date = data.strip()
        if not self.in_content:
            return
        if self.in_cat:
            self.cat_buf += data
        elif self.stack and not self.stack[-1][1]:  # Text nur bis zur Unterliste zählt zum Punkt
            self.stack[-1][0] += data


p = P()
p.feed(open(SRC, encoding="utf-8").read())
out = SRC.rsplit(".", 1)[0] + ".csv"
with open(out, "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["id", "date", "category", "topic", "text"])
    for n, r in enumerate(p.rows, 1):
        w.writerow([n] + r)
print(f"{len(p.rows)} Ereignisse an {len({r[0] for r in p.rows})} Tagen -> {out}", file=sys.stderr)
