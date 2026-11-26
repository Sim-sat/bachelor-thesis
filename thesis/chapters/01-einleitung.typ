#import "../template.typ": *

= Einleitung <einleitung>

== Motivation und Problemstellung

Täglich erscheinen weltweit sehr viele Nachrichtenartikel, in denen dieselben Ereignisse von verschiedenen Quellen mehrfach, zeitversetzt und unterschiedlich ausführlich beschrieben werden. Um aus dieser Textmenge die wesentlichen Ereignisse zu gewinnen, ist eine strukturierte Darstellung mit Zeitangabe und Gewichtung wünschenswert, die sich filtern, sortieren und weiterverarbeiten lässt. Klassische Verfahren der Ereignisextraktion sind meist an vordefinierte Ereignistypen oder annotierte Trainingsdaten gebunden @Doddington2004. Ein #acr("LLM") kann Texte dagegen allein anhand von Anweisungen und Beispielen im Prompt bearbeiten, ohne dafür nachtrainiert zu werden @Brown2020.

Ein Beispiel aus dem verwendeten Korpus ist die Flutkatastrophe an der Grenze zwischen Nepal und Tibet vom 26.8.2026. 17 Artikel des Guardian berichten im September darüber, aber meistens über die Folgeereignisse wie die Rettung von Arbeitern oder Reden in der Politik. Die Flut selber wird nur im Hintergrund erwähnt, mit verschiedenen Zeitangaben wie "nearly a week after", "nine days after", "last month" oder auch "on 27 August". Diese Hintergrundereignisse müssen erstmal gefunden werden, dann muss das Datum korrekt aufgelöst werden, meistens relativ zum Erscheinungsdatum des Artikels und zusätzlich sollten alle gefunden Ereignisse zu einem Ereignis zusammengefasst werden. Am Ende möchte man den gefunden (gruppierten Ereignissen) eine Wichtigkeit zuschreiben. All diese Punkte werden in dieser Arbeit untersucht und beispielhaft am Korpus des Guardian durchgeführt.

== Forschungsfrage und Zielsetzung

Ziel der Arbeit ist eine Pipeline, die aus einem Korpus englischer Nachrichtenartikel mithilfe eines #acr("LLM") Ereignisse extrahiert, das Datum des Ereignisses aufgelöst, die Ereignisse über mehrere Artikel gruppiert und Ereignisse nach ihrer Bedeutung gewichtet. Das Resultat ist eine #acr("CSV")-Datei, die jedes Ereignis mit einigen Attributen beinhaltet und sich sortieren bzw. filtern lässt. Daraus ergibt sich die folgende Forschungsfrage:


#quote(block: true)[
  Wie zuverlässig kann ein #acrs("LLM") Ereignisse samt Zeitangaben aus Nachrichtenartikeln extrahieren und artikelübergreifend zu gewichteten Ereignissen zusammenführen?
]

Diese Frage wird in drei Teilfragen zerlegt:
- Wie präzise erkennt das #acr("LLM") Ereignisse und ihr Datum im Vergleich zu einer Referenzannotation und wie beeinflusst der Prompt oder Few-Shot-Beispiele das Ergebnis?
- Wie gut lassen sich Ereignisse artikelübergreifend demselben Ereignis zuordnen und welche Rolle kann ein #acr("LLM") dabei übernehmen?
- Wie gut lässt sich ein #acr("LLM") benutzen, um die zusammengefassten Artikel zu gewichten?

Untersucht werden Artikel aus der Rubrik World des Guardian aus dem September 2026 (@datengrundlage) mit Claude Haiku 5.5 ohne Nachtraining. Es gibt keine vorgegeben Ereignistypen, sondern ein Ereignis gilt als Geschehen mit konkretem Zeitstempel (@sec:definition).

== Aufbau der Arbeit

In @grundlagen werden die für diese Arbeit benötigten Grundlagen wie #acr("LLM")s, Ereignisextraktion, Evaluationsmetriken, Zeitausdrücke und semantische Ähnlichkeit erklärt. @verwandte-arbeiten stellt Arbeiten vor, die ebenfalls Ereignisextraktion mit #acr("LLM")s untersucht haben, sowie Arbeiten dies mit anderen Ansätzen untersucht haben. @datengrundlage beschreibt die Herkunft und den Charakter des Korpus, der in dieser Arbeit verwendet wird sowie die Nachbereitung der Daten, sodass sie im notwendigen Format für die Verwendung vorliegen. Zusätzlich wird die Stichprobe vorgestellt, die für die Evaluation notwendig ist. @konzept beschreibt den Ablauf der Extraktion von der Definition eines Ereignisses, wie sie der #acr("LLM") übergeben wird, über das Ausgabeschema sowie den Aufbau der Pipelines, die Gruppierung, Gewichtung und die Varianten. @implementierung beschreibt die konkreten Implementationsschritte und erklärt ausgewählte Entscheidungen des Python-Codes. @evaluation untersucht anschließend die Ergebnisse und stellt fest, wie gut die Extraktion, die Gewichtung und die Gruppierung funktioniert haben. Als Grundlage wird die Referenzannotation benutzt. @diskussion diskutiert diese Ergebnisse und @fazit beantwortet abschließend die Forschungsfrage.

