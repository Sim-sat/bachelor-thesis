#import "../template.typ": *

= Datengrundlage <datengrundlage>

== Auswahl des Korpus

Die über die kostenlose #acr("API") abrufbaren Artikel des Guardian @GuardianAPI bieten sich als Korpus an, da die Artikel aktuell sind und über alle notwendigen Attribute verfügen, darunter Titel, Volltext, Tags und Zeitstempel. Zusätzlich werden die Artikeltexte ohne HTML, Navigation und Werbung zurückgegeben und besitzen redaktionell gepflegte Metadaten.


== Abruf und Umfang

Die Rubrik _World_ umfasst insgesamt rund 237.000 Artikel#footnote[Feld `total` der Antwort auf `/search?section=world&type=article`, abgerufen am 18.10.2026.], weshalb der Zeitraum auf September 2026 beschränkt wurde. Außerdem sollte so die Chance auf Artikel erhöht werden, die über dieselben Ereignisse schreiben, um die Gruppierung der Ereignisse zu untersuchen. Die #acr("API")-Antwort wurde mithilfe eines Python-Skripts in einer #acr("JSONL")-Datei gespeichert. #acr("JSONL") bietet in diesem Fall den Vorteil, dass jede Zeile ein Artikel ist und die Datei Zeile für Zeile verarbeitet und erweitert werden kann. Mithilfe des Parameters `show-tags=tone,series` werden die Typen der Artikel aufgelistet, die dann zusammengefasst werden können (siehe Anhang, @lst:laden). Die Verteilung der Artikeltypen zeigt @tab:artikeltypen. Für Artikel, die mehrere Typen haben (immer _news_ und ein weiterer), wurde der spezifischere gewählt. Zusätzlich wurden Meinungsbeiträge (`tone/comment`) über die #acr("API") ausgeschlossen. Das betraf im gewählten Zeitraum nur einen Artikel. Es gibt 7 bis 27 Artikel pro Tag und im Median 778 Wörter pro Artikel, im Mittel 876, Minimum 71 und Maximum 4594.

== Vorbereitung <sec:vorbereitung>

Da die #acr("API") viele Felder mitliefert, die nicht notwendig sind, wurden die überflüssigen Felder mithilfe eines Python-Skripts entfernt. Übrig bleiben die Felder `id`, `published`, `headline` und `body`.

Bei der Sichtung der Daten zeigten sich einige Auffälligkeiten:
- 121 Artikel enthalten breitenlose Zeichen in Überschrift oder Fließtext (insgesamt 925, siehe @lst:zero-width)
- 23 Artikel enthalten Korrekturhinweise der Redaktion, z. B. „This article was amended on …“ (siehe @lst:korrekturen)

Auf eine Bereinigung wurde bewusst verzichtet, um die Robustheit gegenüber realen Texten zu prüfen.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, right, right, right, right),
    table.header(
      table.cell(rowspan: 2, align: horizon)[*Artikeltyp*],
      table.cell(colspan: 2)[*Korpus*],
      table.cell(colspan: 2)[*Stichprobe*],
      [*Anzahl*], [*Anteil*], [*Anzahl*], [*Anteil*],
    ),
    [News], [283], [59,6 %], [24], [48 %],
    [Features], [71], [14,9 %], [5], [10 %],
    [Explainers], [36], [7,6 %], [6], [12 %],
    [Newsletter], [27], [5,7 %], [4], [8 %],
    [Analysis], [20], [4,2 %], [4], [8 %],
    [Ohne Tag], [14], [2,9 %], [1], [2 %],
    [Letters], [13], [2,7 %], [5], [10 %],
    [Obituaries], [5], [1,1 %], [1], [2 %],
    [Callout], [3], [0,6 %], [0], [0 %],
    [Profiles], [2], [0,4 %], [0], [0 %],
    [Interview], [1], [0,2 %], [0], [0 %],
    table.hline(),
    [*Gesamt*], [*475*], [*100 %*], [*50*], [*100 %*],
  ),
  caption: [Zusammensetzung des Korpus und der Stichprobe (@sec:stichprobe) nach Artikeltyp (Guardian-Tone-Tags, Hauptkategorie nach Priorität)],
) <tab:artikeltypen>

== Stichprobe <sec:stichprobe>

Um die Extraktion zu bewerten wurden 50 der 475 Artikel zufällig gezogen (mit der Python Methode `random.sample` mit Seed 2026), sodass sich die Stichprobe reproduzieren lässt. Nur die Artikel 9 und 16 wurden ausgeommen, da sie als Beispiele für die Few-Shot-Extraktion (@sec:varianten) dienen sollen. Die Artikel Artikel wurden nach der Richtlinie aus @sec:definition annotiert und ergeben 291 Ereignisse (@tab:referenz). Alle Varianten teilen sich die Referenzannotation.


// TODO Stichpunkte 4.4 (Stand 22.11.)
// - genau genommen 80 Artikel gezogen (ref/sample.tsv), annotiert die ersten 50 (ref/annotated.txt)
//   → entweder so offen schreiben (übrige 30 als Reserve) oder Satz oben so lassen; nicht verschweigen, falls im Repo sichtbar
// - keine getrennte Testmenge: dieselben 50 Artikel für Pilotlauf, Fehleranalyse und Bewertung von Prompt v2
//   → Einschränkung in @evaluation (7.1/7.5) benennen
// - 10 der 50 Entwicklungsartikel ohne Ereignis in der Überschrift (Markierung B, Regel B aus @sec:definition)
// - evtl.: Zusammensetzung der Stichprobe nach Artikeltyp neben @tab:artikeltypen stellen (zeigt, dass sie repräsentativ ist)
