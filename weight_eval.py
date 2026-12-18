"""Gewichtung mit dem Wikipedia-Portal "Current events" vergleichen.

Grundgesamtheit: alle Gruppen mit Datum im September 2026 (nur diese kann das Portal enthalten).
Eine Gruppe gilt als "in Wikipedia", wenn ihr in ref/wiki_zuordnung.csv mindestens ein Eintrag
mit gleich = j zugeordnet ist. Verglichen werden Gruppengröße, Jev und Haiku über
- AUC: Wahrscheinlichkeit, dass eine Wikipedia-Gruppe höher bewertet ist als eine andere
  (Gleichstand zählt halb), mit 95-%-Bootstrap-Intervall
- Precision@k: Anteil der Wikipedia-Gruppen unter den k höchstbewerteten (Gleichstände anteilig)
- Anteil in Wikipedia je Stufe bzw. Gruppengröße
- Spearman-Korrelation der Varianten untereinander

Aufruf: weight_eval.py [runs/<datum>_weights/weights.csv] [ref/wiki_zuordnung.csv]
"""
import csv
import sys

import numpy as np

WEIGHTS = sys.argv[1] if len(sys.argv) > 1 else "runs/2026-12-10_weights/weights.csv"
WIKI = sys.argv[2] if len(sys.argv) > 2 else "ref/wiki_zuordnung.csv"
VARIANTS = {"Gruppengröße": "size", "Jev": "jev_score", "Haiku": "haiku_score"}
KS = [10, 25, 50, 100]
rng = np.random.default_rng(42)

hits = {r["group"] for r in csv.DictReader(open(WIKI, encoding="utf-8")) if r["gleich"] == "j"}
allg = list(csv.DictReader(open(WEIGHTS, encoding="utf-8")))
groups = [g for g in allg if g["date"].startswith("2026-09")]
y = np.array([g["group"] in hits for g in groups])
s = {v: np.array([float(g[c]) for g in groups]) for v, c in VARIANTS.items()}
conf = np.array([float(g["jev_confidence"]) for g in groups])
print(f"{len(groups)} von {len(allg)} Gruppen im September 2026, davon {y.sum()} in Wikipedia "
      f"({y.mean():.1%}); {len(hits) - y.sum()} Wikipedia-Gruppen außerhalb des Septembers ignoriert\n")


def rank(x):  # Ränge 1..n, Gleichstände gemittelt
    order = np.argsort(x, kind="stable")
    r = np.empty(len(x))
    r[order] = np.arange(1, len(x) + 1)
    for v in np.unique(x):
        r[x == v] = r[x == v].mean()
    return r


def auc(x, y):  # Mann-Whitney-U / (n1 * n0)
    n1, n0 = y.sum(), (~y).sum()
    return (rank(x)[y].sum() - n1 * (n1 + 1) / 2) / (n1 * n0)


def prec_at(x, y, k):
    t = np.sort(x)[::-1][k - 1]  # Wert an Position k
    above, tied = x > t, x == t
    return (y[above].sum() + y[tied].mean() * (k - above.sum())) / k


def ci(x, y, n=1000):
    b = [auc(x[i], y[i]) for i in (rng.integers(0, len(y), len(y)) for _ in range(n))]
    return np.percentile(b, [2.5, 97.5])


print("Variante       AUC    95-%-KI         " + "  ".join(f"P@{k:<4}" for k in KS))
for v, x in s.items():
    lo, hi = ci(x, y)
    print(f"{v:<14} {auc(x, y):.3f}  [{lo:.3f}, {hi:.3f}]  "
          + "  ".join(f"{prec_at(x, y, k):.2f} " for k in KS))
print(f"Zufall         0.500                   " + "  ".join(f"{y.mean():.2f} " for _ in KS))

hc = conf >= 0.5
print(f"\nJev nach Konfidenz: >= 0,5 ({hc.sum()} Gruppen) AUC {auc(s['Jev'][hc], y[hc]):.3f}; "
      f"< 0,5 ({(~hc).sum()}) AUC {auc(s['Jev'][~hc], y[~hc]):.3f}")

print("\nAnteil in Wikipedia je Stufe (gerundeter Score)")
for v in ("Jev", "Haiku"):
    lv = np.clip(np.floor(s[v] + 0.5), 0, 4)  # kaufmännisch runden, np.rint macht aus 2,5 eine 2
    print(f"  {v:<6}" + "".join(f"  {int(l)}: {y[lv == l].sum():>3}/{(lv == l).sum():<4} ({y[lv == l].mean():.0%})"
                                 for l in range(5) if (lv == l).any()))
print("  ab Stufe 3 (international/global): "
      + ", ".join(f"{v} {y[s[v] >= 2.5].sum()}/{(s[v] >= 2.5).sum()} ({y[s[v] >= 2.5].mean():.0%})"
                  for v in ("Jev", "Haiku")))

print("\nAnteil in Wikipedia je Gruppengröße")
for lo, hi in ((1, 1), (2, 2), (3, 4), (5, 9), (10, 999)):
    m = (s["Gruppengröße"] >= lo) & (s["Gruppengröße"] <= hi)
    lab = str(lo) if lo == hi else f"{lo}+" if hi == 999 else f"{lo}–{hi}"
    print(f"  {lab:<5} {y[m].sum():>3}/{m.sum():<4} ({y[m].mean():.0%})")

print("\nSpearman (alle Septembergruppen)")
names = list(s)
for i, a in enumerate(names):
    for b in names[i + 1:]:
        print(f"  {a} – {b}: {np.corrcoef(rank(s[a]), rank(s[b]))[0, 1]:.3f}")
