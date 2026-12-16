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

Alle 1867 Gruppen aus @sec:impl-gruppierung werden in drei Varianten (vgl @sec:gewichtung) bewertet. Die erste Variante ist die Gruppengröße, die bereits aus der Gruppierung feststeht und keine weitere Arbeit erfordert. Anschließend werden Claude und Jev miteinander verglichen, wobei beide Modelle nur die erzeugte Gruppenbeschreibung als Eingabe erhalten zusätzlich zu der in @sec:gewichtung beschriebenen Skala mit der Anweisung `Glboal significance of this news event`.

Jev wurde mit Version `jev-1.14.0` und Fragetyp _Score_ aufgerufen, wobei die Skala im Feld `criteria` übergeben wird. Gespeichert wurde der Score sowie die Konfidenz pro Gruppe. Die 0,67 Mio. Eingabe-Tokens haben ca. 0,03~\$ gekostet.

Claude wurde wie in vorherigen Versuchen mit Modell `claude-haiku-5-5`, Effort `medium`, Adaptive Thinking sowie Structured Output mit dem einzigen Feld `score` aufgerufen. Anders als bei Jev muss die Skala direkt im Prompt stehen. Die Antwort wird vom Modell nur geschätzt und es gibt keine Wahrscheinlichkeiten je Stufe und keine Konfidenz. Die ebenfalls 0,67 Mio Eingabe-Tokens haben ca. 0,12~\$ gekostet. Die Ausgabe-Tokens waren mit Mittel 52 je Aufruf, höchstens 284 was auf geringes Denken hinweist.

== Hilfsverfahren für die Evaluation <sec:impl-evaluation>

Die folgenden zwei Verfahren gehören nicht zur Pipeline, sondern sie werden für die anschließende Bewertung verwendet. Aufgrund der Menge der zu prüfenden Ergebnisse ist eine vollständige manuelle Prüfung zu zeitaufwendig, daher wird das Satz-Embedding-Modell `all-mpnet-base-v2`#footnote[#link("https://huggingface.co/sentence-transformers/all-mpnet-base-v2")] mit verschiedenen Schwellwerten verwendet. Das Modell wurde auf einer Milliarde englischer Satzpaare trainiert und wird lokal auf der CPU ausgeführt. Ein weiterer Vorteil ist die Wiederholbarkeit der Ergebnisse, da das Modell pro Satz immer denselben Vektor erzeugt.

=== Zuordnung zur Referenzannotation <sec:impl-zuordnung>

Die extrahierten Ereignisse der 50 Artikel werden mittels Satz-Embeddings mit den Ereignissen der Referenzannotation verglichen. Verglichen werden nur Ereignisse innerhalb desselben Artikels. Als Schwelle wurde 0,6 gewählt, ihre Eignung wird in @evaluation geprüft. Die Paare werden gierig zugeordnet: Sie werden absteigend nach Ähnlichkeit vergeben, wobei jedes Ereignis höchstens einmal zugeordnet wird. Das Datum wird bei der Zuordnung bewusst nicht verwendet, sondern erst für die gefundenen Paare verglichen (siehe @evaluation).


=== Abgleich mit Wikipedia <sec:impl-wiki>

Das Monatsarchiv September 2026 des Portals _Current events_ von Wikipedia wurde am 13.12.2026 abgerufen und als HTML gespeichert. Daraus wurden 639 Einträge extrahiert, wobei ein Eintrag ein Listenpunkt ohne Unterpunkte darstellt. Die Quellenangaben am Satzende wurden entfernt. Die Zuordnung von Eintrag zu Gruppe geschieht nach demselben Verfahren wie die Gruppierung (@sec:impl-gruppierung): Das Datum muss (±1 Tag) übereinstimmen oder in der unspezifischeren Angabe enthalten sein. Anschließend wird die Vorauswahl über das Satz-Embedding-Modell `all-mpnet-base-v2` mit Schwelle 0,4 getroffen was zu 1310 Kandidatenpaaren führt. Anschließend wurde Jev mit derselben _Choice_-Frage wie bei der Gruppierung befragt und liefert für 178 `same` zurück, wobei er 0,66 Mio. Eingabe-Tokens zu einem Pries von ca. 0,03~\$ verursacht. Für jeden Eintrag gilt zunächst die Gruppe mit der höchsten Wahrscheinlichkeit für `same` als Treffer. 124 Einträge erhalten so eine passende Gruppe, allerdings erhalten nur 115 verschiedene Gruppen einen Eintrag. Aufgrund des geringen Umfangs ist eine manuelle Prüfung der Ergebnisse möglich und wird nach den Kriterien aus @sec:bewertung-gewichtung durchgeführt. Dabei werden zuerst die 124 besten Zuordnungen betrachtet und anschließend noch 57 weitere Paare mit Wahrscheinlichkeit für `same` von >= 0,5. Die 57 Paare werden untersucht, weil ein Eintrag zu mehreren Gruppen passen kann. Von den 181 Paaren wurden 161 als gleich und 20 als verschieden annotiert.

