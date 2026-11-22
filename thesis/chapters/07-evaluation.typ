#import "../template.typ": *

= Evaluation <evaluation>


== Referenzannotation

Um die Ereignisextraktion des #acr("LLM")s zu beurteilen, ist eine Vergleichsgrundlage notwendig. Es gibt keinen fertigen Datensatz mit der in dieser Arbeit benutzten Definition, daher wurde selbst eine Referenzannotation erstellt. Es wurden 50 zufällig ausgewählte Artikel manuell annotiert. Dabei wurde dasselbe Format verwendet, das auch das #acr("LLM") ausgibt (@tab:schema-beispiel). Als Grundlage für die Annotation diente die Definition aus @sec:definition, ergänzt um eine Richtlinie für Grenzfälle. Der Aufwand lag bei ca. 15 Minuten pro Artikel. Insgesamt sind so 291 Ereignisse zusammengekommen, im Schnitt 5,8 Ereignisse pro Artikel. Das passt zu den Ergebnissen von GDELT mit 4–8 Ereignissen pro Artikel (siehe @sec:event-streams). 38 Ereignisse (13~%) waren zum Zeitpunkt der Publikation geplant. Bei 10 der 50 Artikel entfällt die Hauptnachricht, da nur das Datum der Meldung und nicht das des Ereignisses selbst bekannt ist (@sec:definition).

#figure(
  table(
    columns: 4,
    align: (left, right, right, right),
    table.header([*Präzision*], [*vor 2026*], [*ab 2026*], [*gesamt*]),
    [`day`], [3], [86], [89],
    [`month`], [19], [69], [88],
    [`year`], [89], [25], [114],
    [*gesamt*], [111], [180], [291],
  ),
  caption: [Ereignisse der Referenzannotation nach Datumspräzision und Zeitraum],
) <tab:referenz>

Da nur eine Person annotiert hat, kann es trotz sorgfältiger Überlegung zu Unstimmigkeiten kommen. Um dem entgegenzuwirken, werden zehn Artikel nach vier Wochen erneut annotiert und mit der ersten Fassung verglichen.

== Überarbeitung nach Pilotlauf

Nach dem Pilotlauf wurden alle Ereignisse ohne Gegenstück manuell geprüft, um Fehler der Referenzannotation zu finden und zu beheben. Dabei wurde ausschließlich nach der Richtlinie entschieden und nicht danach, ob das Modell ein Ereignis gefunden hat oder nicht. Insgesamt wurden 12 Ereignisse ergänzt, ein Ereignis gestrichen und vier korrigiert (zwei vertauschte Preisangaben und zwei falsche Datumsangaben). Ereignisse, die weder in der Referenzannotation noch vom Modell gefunden wurden, fehlen weiterhin, weshalb der Recall tendenziell zu hoch ausfallen kann.


== Vorgehen der Bewertung

Es werden alle von dem #acr("LLM") extrahierten Ereignisse eines Artikels mit den Ereignissen der Referenzannotation verglichen. Da das Feld `description` ein Freitextfeld ist, sind unterschiedliche Formulierungen nicht vermeidbar und erlaubt. Daher wird, wie in @sec:impl-zuordnung beschrieben, ein Satz-Embedding-Modell mit Kosinus-Ähnlichkeit verwendet, um Paare zu finden. Als Paar gelten Ereignisse, die dasselbe Geschehen beschreiben. Die Formulierung spielt keine Rolle, und auch das Datum wird an dieser Stelle ignoriert und erst später ausgewertet. Ansonsten wäre es nicht möglich, die Datumsauflösung getrennt zu messen, und ein falsches Datum würde doppelt bestraft werden.

Bei gefundenen Paaren können die Attribute `date`, `date_precision` und `status` maschinell geprüft werden. Damit wird überprüft, wie gut das Modell die relativen Zeitangaben auflösen kann. Es werden die drei Metriken Precision, Recall und F1 (@sec:evaluationsgrundlagen) verwendet, für die drei Fälle unterschieden werden:
- richtig positiv: ein gefundenes Paar
- falsch positiv: ein #acr("LLM")-Ereignis ohne Gegenstück in der Referenzannotation
- falsch negativ: ein Ereignis der Referenzannotation, das nicht gefunden wurde

Um die automatische Zuordnung zu überprüfen, wurden alle 119 Ereignisse ohne Gegenstück manuell geprüft. Dabei fand sich nur ein Paar (Ähnlichkeit 0,59), das das Skript übersehen hat. Zusätzlich fiel über die Datumsprüfung ein falsch zugeordnetes Paar auf. Beide Fälle wurden manuell korrigiert.

== Bewertung der Gruppierung

Die Referenzannotation wurde manuell gruppiert. Wie bei der Extraktion wird sich manuell mit der Ausgabe verglichen.

== Bewertung der Gewichtung

Die Website#footnote[#link("https://en.wikipedia.org/wiki/Portal:Current_events/September_2026")] _Current_events_ auf Wikipedia ist eine händisch getroffene Auswahl and wichtigen Ereignissen pro Tag. Sie ist keine echte Referenz, dient aber als unabhängiger Vergleich. Verglichen wird, wie viele der als international oder global wichtig eingestuften Ereignisgruppen dort auftauchen. // wird noch geändert

== Ergebnisse Extraktion

#figure(
  table(
    columns: 2,
    align: (left, right),
    table.header([*Metrik*], [*Prompt v1*]),
    [Precision], [0,817],
    [Recall], [0,828],
    [F1], [0,823],
    table.hline(),
    [`date` korrekt], [0,963],
    [`date_precision` korrekt], [0,979],
    [`status` korrekt], [1,000],
  ),
  caption: [Ergebnisse des Pilotlaufs (295 extrahierte Ereignisse, 291 in der Referenz, 241 Paare); Attribute bezogen auf die Paare],
) <tab:pilot>

#figure(
  table(
    columns: 4,
    align: (left, right, right, right),
    table.header([*Art*], [*Referenz*], [*gefunden*], [*Recall*]),
    [geplant], [38], [20], [0,53],
    [eingetreten vor 2026], [111], [95], [0,86],
    [eingetreten ab 2026], [142], [126], [0,89],
    table.hline(),
    [*gesamt*], [291], [241], [0,83],
  ),
  caption: [Recall des Pilotlaufs nach Art des Ereignisses],
) <tab:pilot-recall>

// TODO Stichpunkte 7.5 (Stand 22.11., Lauf 1 = Pilotlauf mit Prompt v1)
// - Struktur: erst Pilotlauf v1 + Fehleranalyse, dann daraus abgeleitete Regeln, dann Ergebnis v2 im Vergleich
// - Zahlen gegen die überarbeitete Referenz (291 Ereignisse)
// - Lauf 1: 295 LLM-Ereignisse, 291 Referenz, 241 Paare → 54 falsch positiv, 50 falsch negativ
// - Precision 0,817 · Recall 0,828 · F1 0,823 (Tabelle; später Spalte für Prompt v2 daneben)
// - Einschränkung v2: Regeln aus Fehlerkategorien derselben 50 Artikel abgeleitet und dort bewertet
//   → Verbesserung eher überschätzt; jede neue Regel mit ihrer Fehlerkategorie und Anzahl belegen
// - optional Plausibilitätscheck: 5 nicht annotierte Artikel aus dem Lauf über alle 475 ansehen,
//   ob die Fehlerkategorien dort auch seltener sind (keine Messung, nur Hinweis)
// - Attribute der 241 Paare: date 96,3 % (9 falsch), date_precision 97,9 %, status 100 %
// - Recall nach Art (Vorschlag für Tabelle):
//   - geplant: 20 von 38 gefunden (≈ 0,53) → größte Schwäche
//   - vor 2026: 95 von 111 (≈ 0,86), meist beiläufig erwähnte Hintergrundereignisse verpasst
//   - eingetreten ab 2026: 126 von 142 (≈ 0,89)
// - verpasst (FN): geplante Ereignisse mit grobem Datum ("next year"-Wahlen), beiläufige historische Ereignisse
// - falsch positiv (FP), Kategorien aus ref/revision_lauf1.csv (Anzahl je Kategorie noch auszählen):
//   - Regel B: nur das Meldedatum bekannt
//   - Äußerungen (Reden, Posts, Stellungnahmen, Magazinbeiträge)
//   - Statistiken / Trends
//   - Dubletten: ein Ereignis in zwei geteilt (2 L3, 404 L1, 181 L4)
// - die 9 Datumsfehler einzeln einordnen (gute Tabelle oder Aufzählung):
//   - Rückfall auf den Publikationstag statt Vortag: 55 (09-03 statt 09-02), 334 (09-21 statt 09-20)
//   - Weltwissen / falscher Tag: 310 (09-20 statt 09-19)
//   - zu präzise bei vagen Angaben: 396 (Tag statt Monat), 163 (Tag statt Monat), 131 (Monat statt Jahr)
//   - Zeitangabe aus falschem Satz: 296, 233 (Monat statt Jahr)
//   - Formatfehler: 420 (Präzision year, aber Monat 06 statt 01)
// - Bezug zu @sec:zeitausdruecke: Tan2023 fand 30,5 % korrekte Monate bei gpt-3.5 → hier deutlich besser, auch auf Tagesebene
// - Überleitung: Fehlermuster sind Grundlage für Prompt v2 (@sec:varianten)

== Ergebnisse Gruppierung/Gewichtung
