#import "../template.typ": *

= Implementierung <implementierung>


== Extraktion <sec:impl-extraktion>

Die Implementierung erfolgt als Python-Skript, das über das Anthropic SDK auf Claude zugreift. Verwendet wurde das Modell `claude-haiku-5-5` mit dem Effort `medium` und Adaptive Thinking ist aktiviert (@sec:llm). Mit `display: summarized` wird eine Zusammenfassung dieser Überlegungen zurückgegeben, die als Hinweis für die Fehleranalyse genutzt werden kann.  Diese Einstellung ändert nicht das Verhalten. Haiku ist aktuell das günstigste Modell von Anthropic und wird als optimal "for tasks such as classification, extraction, and routing" beschrieben#footnote[#link("https://platform.claude.com/docs/en/models/haiku-5-5/overview")]. Ein Testlauf mit dem höchsten Effort `max` wurde abgebrochen, da die Grenze von 16000 Tokens pro Artikel für die Artikel erreicht wurde und dieser Anstieg nicht im Verhältnis mit dem Nutzen steht. Für jeden der 50 Artikel aus der Referenzannotation wurde die API einzeln aufgerufen. Dabei wurde der jeweilige Prompt (@prompt-v1, @prompt-v2) als `messages`-Parameter übergeben und die Ausgabe auf 16.000 Tokens begrenzt, denn ein zu niedriger Wert würde eine unvollständige Antwort zur Folge haben. Tatsächlich wurden im Mittel ca. 1800 und maximal 4.730 Ausgabe-Tokens verbraucht, wobei das „Denken“ des Modells zu den Ausgabe-Tokens zählt, sodass keine Antworten abgeschnitten wurden. Pro Lauf wurde ein Ordner mit den Ereignissen als #acr("CSV")-Datei, den vollständigen API-Antworten und den Metadaten angelegt. Das Ausgabeschema wurde als Pydantic-Klasse definiert und mit dem Parameter `output_format` an das Modell übergeben. Die Klasse entspricht dabei @tab:schema. Die 50 Artikel benötigen ca. 155.000 Eingabe- und 90.000 Ausgabe-Tokens und verursachen damit Kosten von ca. 0,06~\$ pro Lauf (Haiku 5.5 kostet zum aktuellen Zeitpunkt 0,10~\$ pro 1 Mio. Eingabe-Tokens und 0,50~\$ pro 1 Mio. Ausgabe-Tokens#footnote[#link("https://platform.claude.com/docs/de/about-claude/pricing"), abgerufen am 22.11.2026]). Ohne gültiges Ergebnis wird der Artikel übersprungen und der Fehler protokolliert.

Für die Few-Shot-Variante werden die Artikel 9 und 16 mit Prompt v2 als Eingabe und der Referenzannotation im #acr("JSON")-Schema als Ausgabe als zusätzliche Information dem Prompt hinzugefügt. Dadurch steigen die Eingabe-Token von ca. 3500 auf 8900 Tokens an.

== Gruppierung <sec:impl-gruppierung>

== Gewichtung <sec:impl-gewichtung>

== Automatische Zuordnung für die Evaluation <sec:impl-zuordnung>

Die extrahierten Ereignisse der 50 Artikel werden mittels Satz-Embeddings mit den Ereignissen der Referenzannotation verglichen. Verwendet wird das Modell `all-mpnet-base-v2`#footnote[#link("https://huggingface.co/sentence-transformers/all-mpnet-base-v2")] aus der Familie der Sentence-BERT-Modelle (siehe @sec:aehnlichkeit), das auf über einer Milliarde englischer Satzpaare trainiert wurde. Es wurde lokal auf der CPU ausgeführt. Verglichen werden nur Ereignisse innerhalb desselben Artikels. Als Schwelle wurde 0,6 gewählt, ihre Eignung wird in @evaluation geprüft. Die Paare werden gierig zugeordnet: Sie werden absteigend nach Ähnlichkeit vergeben, wobei jedes Ereignis höchstens einmal zugeordnet wird. Der Vorteil eines Satz-Embedding-Modells liegt in der Wiederholbarkeit der Bewertung und in der Zeitersparnis, da das Überprüfen der vorgeschlagenen Paare deutlich schneller geht als das manuelle Bilden der Paare. So können mehrere Varianten mit geringem Aufwand verglichen werden. Das Datum wird bei der Zuordnung bewusst nicht verwendet, sondern erst für die gefundenen Paare verglichen (siehe @evaluation).

