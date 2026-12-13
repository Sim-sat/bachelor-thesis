#import "../template.typ": *

= Implementierung <implementierung>


== Extraktion <sec:impl-extraktion>

Die Implementierung erfolgt als Python-Skript, das über das Anthropic SDK auf Claude zugreift. Verwendet wurde das Modell `claude-haiku-5-5` mit dem Effort `medium` und Adaptive Thinking ist aktiviert (@sec:llm). Mit `display: summarized` wird eine Zusammenfassung dieser Überlegungen zurückgegeben, die als Hinweis für die Fehleranalyse genutzt werden kann.  Diese Einstellung ändert nicht das Verhalten. Haiku ist aktuell das günstigste Modell von Anthropic und wird als optimal "for tasks such as classification, extraction, and routing" beschrieben#footnote[#link("https://platform.claude.com/docs/en/models/haiku-5-5/overview")]. Ein Testlauf mit dem höchsten Effort `max` wurde abgebrochen, da die Grenze von 16000 Tokens pro Artikel für die Artikel erreicht wurde und dieser Anstieg nicht im Verhältnis mit dem Nutzen steht. Für jeden der 50 Artikel aus der Referenzannotation wurde die API einzeln aufgerufen. Dabei wurde der jeweilige Prompt (@prompt-v1, @prompt-v2) als `messages`-Parameter übergeben und die Ausgabe auf 16.000 Tokens begrenzt, denn ein zu niedriger Wert würde eine unvollständige Antwort zur Folge haben. Tatsächlich wurden im Mittel ca. 1800 und maximal 4.730 Ausgabe-Tokens verbraucht, wobei das „Denken“ des Modells zu den Ausgabe-Tokens zählt, sodass keine Antworten abgeschnitten wurden. Pro Lauf wurde ein Ordner mit den Ereignissen als #acr("CSV")-Datei, den vollständigen API-Antworten und den Metadaten angelegt. Das Ausgabeschema wurde als Pydantic-Klasse definiert und mit dem Parameter `output_format` an das Modell übergeben. Die Klasse entspricht dabei @tab:schema. Die 50 Artikel benötigen ca. 155.000 Eingabe- und 90.000 Ausgabe-Tokens und verursachen damit Kosten von ca. 0,06~\$ pro Lauf (Haiku 5.5 kostet zum aktuellen Zeitpunkt 0,10~\$ pro 1 Mio. Eingabe-Tokens und 0,50~\$ pro 1 Mio. Ausgabe-Tokens#footnote[#link("https://platform.claude.com/docs/de/about-claude/pricing"), abgerufen am 22.11.2026]). Ohne gültiges Ergebnis wird der Artikel übersprungen und der Fehler protokolliert.

Für die Few-Shot-Variante werden die Artikel 9 und 16 mit Prompt v2 als Eingabe und der Referenzannotation im #acr("JSON")-Schema als Ausgabe als zusätzliche Information dem Prompt hinzugefügt. Dadurch steigen die Eingabe-Token von ca. 3500 auf 8900 Tokens an.

== Gruppierung <sec:impl-gruppierung>

Aus @sec:impl-extraktion wurden aus den 2465 Ereignissen 3034416 Paare gebildet, nach Datumsvorauswahl waren es nur noch 396810 (-87%) und nach der dem Benutzen des Satz-Embedding-Modells `all-mpnet-base-v2` mit Schwellwert 0,4 waren es noch 10560 Paare. Anschließend wurden drei Varianten ausgeführt und am Ende miteinander verglichen.

/ Embedding-Modell: das Embedding-Modell, das auch zur Vorauswahl benutzt wurde, wird mit einem Schwellwert von 0,67 verwendet, um Paare festzustellen. Die Schwelle wurde festgestellt indem in 0,01er Schritten der F1-Wert verglichen wurde. Der F1-Wert ist relativ stabil im Ähnlichkeitsbereich von 0,62 bis 0,70 und liegt immer über 0,70. Die Schwelle wurde mit der einen Hälfte der Stichprobe erstellt und auf der anderen Hälfte wird bewertet.
Für beide folgenden Varianten wurden die Paare übergeben mit der Frage `Do both descriptions refer to the same real-world event?`. Geantwortet wird entweder `same` oder `different`. Same ist definiert als "The same happening, possibly worded differently, or one being a direct part or immediate effect of the other.", different ist definiert als "different: Different happenings, e.g. a different action, place or main actor, or a later reaction to the first." // eventuell in Anhang verschieben
/ Claude Haiku 5.5: Lief nur auf der Stichprobe und hat dabei Kosten von ca 0,014\$ produziert.
/ `jev-1.14.0`: Jev wurde mit Fragetyp `choice` statt `noul` verwendet, da er
  - eine Wahrscheinlichkeit ausgibt, die im Nachgang verwendet wird um die Paare absteigend zu sortieren. Dies hat in Tests eine deutlich besseres Ergebnis erzeugt, als eine zufällige Sortierung.
  - beiden Antworten eine Beschreibung mitgegeben werden kann
  Da Jev auf der Stichprobe besser abschneidet als Claude bei deutlich geringeren Kosten wurde damit die gesamte Gruppierung durchgeführt. 2580 Paare wurden als gleich befunden mit 4,99 Mio. Eingabe Token, mit Kosten von ca 0,20\$. Das Ergebnis waren 1867 Gruppen, mit 240 Gruppen, die mehr als ein Ereignis beinhalten. Verwendet wurde ein average-linkage Verfahren, bei dem eine Verbindung von zwei Gruppen nur geschieht, wenn mindestens 50% der Paare eine Verbindung haben.

Für die beste Variante werden anschließend pro Gruppe die gesamte Gruppe an das Modell `claude-haiku-5-5` gegeben, um eine Beschreibung und ein Datum zu bestimmen. Dabei wird nur übernommen, was alle Beschreibungen der Ereignisse gemeinsam haben. Notwendig waren 240 Aufrufe mit Kosten von ca 0,02\$. Jev kann hier nicht benutzt werden, da es keine Textausgabe produziert.


== Gewichtung <sec:impl-gewichtung>

// Stichpunkte, noch ausformulieren
- Skript `weight.py`: Eingabe `groups.csv` aus der Gruppierung (1.867 Gruppen), Ausgabe `weights.csv` mit allen drei Varianten, dazu Rohantworten und Metadaten (Modell, Frage, Prompt)
- Eingabe je Gruppe nur die Gruppenbeschreibung (`description`), kein Datum und kein Artikeltext (@sec:gewichtung)
- Gruppengröße: steht schon in `groups.csv` (Anzahl Artikel), wird nur übernommen, kein Modellaufruf
- Jev:
  - angefragt als `jev-latest`, laut Rohantworten bei allen 1.867 Aufrufen `jev-1.14.0`
  - Fragetyp `score` mit der Anweisung `Global significance of this news event` und den fünf Stufen 0–4 als Kriterien (lokal bis global)
  - Jev liefert je Stufe eine Wahrscheinlichkeit; der Score ist der Erwartungswert darüber, also eine kontinuierliche Zahl zwischen 0 und 4, die sich gut sortieren lässt
  - zusätzlich eine Konfidenz (Mittel 0,67; bei 33 Gruppen 0,0)
- Claude:
  - `claude-haiku-5-5`, Effort `medium`, Adaptive Thinking, Structured Output mit einer Pydantic-Klasse mit dem einzigen Feld `score`
  - Prompt mit denselben fünf Stufen, Antwort als Zahl von 0 bis 4, Dezimalstellen erlaubt
  - der Score wird direkt vom Modell geschätzt, es gibt keine Wahrscheinlichkeiten je Stufe
  - Haiku nutzt oft Zwischenwerte: 0,5 (395×), 1,5 (379×), 2,5 (209×); insgesamt nur 34 verschiedene Werte
  - gedacht wird selten: im Mittel 52 Ausgabe-Tokens je Aufruf, maximal 284
- je Gruppe ein Aufruf pro Modell, keine Wiederholungen (Streuung siehe Vortest, @tab:vortest)
- 8 parallele Aufrufe; das Skript ist fortsetzbar und überspringt fertige Gruppen; keine Fehler, alle 1.867 Gruppen bewertet
- Tokens und Kosten: Jev 0,67 Mio. Eingabe-Tokens (ca. 0,03~\$, Preis laut Drittquellen), Haiku 0,67 Mio. Eingabe- und 0,10 Mio. Ausgabe-Tokens (ca. 0,12~\$)

=== Abgleich mit Wikipedia

- `wiki_parse.py`: Monatsarchiv des Portals _Current events_ als HTML gespeichert und in 639 Einträge an 30 Tagen zerlegt
  - ein Eintrag ist ein Listenpunkt ohne Unterliste; übergeordnete Punkte (Themen wie „2026 Iran war“) werden nur als Pfad in der Spalte `topic` mitgespeichert, aber nicht abgeglichen
  - Quellenangaben in Klammern am Satzende werden entfernt
- `wiki_match.py`: Zuordnung Eintrag → Gruppe, gleiches Vorgehen wie bei der Gruppierung (@sec:impl-gruppierung)
  - Datumsregel: Gruppen mit Präzision `day` höchstens ±1 Tag Abstand, bei `month` und `year` muss das Datum des Eintrags im Zeitraum liegen
  - Vorauswahl mit `all-mpnet-base-v2`, Schwelle 0,4: 1.310 Kandidatenpaare, 325 Einträge haben mindestens einen Kandidaten
  - Jev (`choice`, dieselbe Frage wie bei der Gruppierung) beurteilt jedes Paar: 178 Paare `same`, 0,66 Mio. Eingabe-Tokens
  - je Eintrag gilt die Gruppe mit der höchsten Wahrscheinlichkeit für `same` als Treffer: 124 Einträge, 115 verschiedene Gruppen
- `label_wiki.py`: manuelle Prüfung, gespeichert in `ref/wiki_zuordnung.csv`
  - zuerst die 124 besten Zuordnungen
  - danach 57 weitere Paare mit Wahrscheinlichkeit für `same` ≥ 0,5, weil eine Gruppe auch Teil eines Eintrags sein kann und aufgespaltene Gruppen sonst nicht zählen würden
  - Ergebnis: 161 Paare gleich, 20 verschieden; Kriterium siehe @sec:bewertung-gewichtung
- `weight_eval.py`: Auswertung der drei Varianten gegen die Zuordnung (@sec:bewertung-gewichtung)

== Automatische Zuordnung für die Evaluation <sec:impl-zuordnung>

Die extrahierten Ereignisse der 50 Artikel werden mittels Satz-Embeddings mit den Ereignissen der Referenzannotation verglichen. Verwendet wird das Modell `all-mpnet-base-v2`#footnote[#link("https://huggingface.co/sentence-transformers/all-mpnet-base-v2")] aus der Familie der Sentence-BERT-Modelle (siehe @sec:aehnlichkeit), das auf über einer Milliarde englischer Satzpaare trainiert wurde. Es wurde lokal auf der CPU ausgeführt. Verglichen werden nur Ereignisse innerhalb desselben Artikels. Als Schwelle wurde 0,6 gewählt, ihre Eignung wird in @evaluation geprüft. Die Paare werden gierig zugeordnet: Sie werden absteigend nach Ähnlichkeit vergeben, wobei jedes Ereignis höchstens einmal zugeordnet wird. Der Vorteil eines Satz-Embedding-Modells liegt in der Wiederholbarkeit der Bewertung und in der Zeitersparnis, da das Überprüfen der vorgeschlagenen Paare deutlich schneller geht als das manuelle Bilden der Paare. So können mehrere Varianten mit geringem Aufwand verglichen werden. Das Datum wird bei der Zuordnung bewusst nicht verwendet, sondern erst für die gefundenen Paare verglichen (siehe @evaluation).

