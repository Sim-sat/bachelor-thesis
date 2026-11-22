#import "../template.typ": *

= Einleitung <einleitung>

== Motivation und Problemstellung

Täglich erscheinen weltweit sehr viele Nachrichtenartikel, in denen dieselben Ereignisse von verschiedenen Quellen mehrfach, zeitversetzt und unterschiedlich ausführlich beschrieben werden. Um aus dieser Textmenge die wesentlichen Ereignisse zu gewinnen, ist eine strukturierte Darstellung mit Zeitangabe und Gewichtung wünschenswert, die sich filtern, sortieren und weiterverarbeiten lässt. Klassische Verfahren der Ereignisextraktion sind meist an vordefinierte Ereignistypen oder annotierte Trainingsdaten gebunden @Doddington2004. Ein #acr("LLM") kann Texte dagegen allein anhand von Anweisungen und Beispielen im Prompt bearbeiten, ohne dafür nachtrainiert zu werden @Brown2020.

== Forschungsfrage und Zielsetzung

Ziel der Arbeit ist es, aus einem Korpus englischer Nachrichtenartikel mithilfe eines #acr("LLM") automatisch die wichtigsten Ereignisse zu extrahieren und mit Attributen in einer #acr("CSV")-Datei oder Datenbank zu speichern.

#quote(block: true)[
  Wie zuverlässig kann ein #acrs("LLM") Ereignisse samt Zeitangaben aus Nachrichtenartikeln extrahieren, und welchen Einfluss haben Modellwahl, Prompt und Einstellungen auf die Qualität?
]

== Aufbau der Arbeit

In @grundlagen werden die für diese Arbeit benötigten Grundlagen wie #acr("LLM")s, Ereignisextraktion, Evaluationsmetriken, Zeitausdrücke und semantische Ähnlichkeit erklärt. @verwandte-arbeiten stellt Arbeiten vor, die ebenfalls Ereignisextraktion mit #acr("LLM")s untersucht haben, sowie Arbeiten dies mit anderen Ansätzen untersucht haben. @datengrundlage beschreibt die Herkunft und den Charakter des Korpus, der in dieser Arbeit verwendet wird sowie die Nachbereitung der Daten, sodass sie im notwendigen Format für die Verwendung vorliegen. Zusätzlich wird die Stichprobe vorgestellt, die für die Evaluation notwendig ist. @konzept beschreibt den Ablauf der Extraktion von der Definition eines Ereignisses, wie sie der #acr("LLM") übergeben wird, über das Ausgabeschema sowie den Aufbau der Pipelines, die Gruppierung, Gewichtung und die Varianten. @implementierung beschreibt die konkreten Implementationsschritte und erklärt ausgewählte Entscheidungen des Python-Codes. @evaluation untersucht anschließend die Ergebnisse und stellt fest, wie gut die Extraktion, die Gewichtung und die Gruppierung funktioniert haben. Als Grundlagen wird die Referenzannotation benutzt. @diskussion diskutiert diese Ergebnisse und @fazit beantwortet abschließend die Forschungsfrage

