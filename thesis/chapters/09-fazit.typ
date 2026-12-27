#import "../template.typ": *

= Fazit und Ausblick <fazit>

Das Ziel der Arbeit war die Erstellung und Bewertung einer Pipeline zur Extraktion, Gruppierung und Gewichtung von Ereignissen aus Guardian Artikeln aus dem September 2026. Zu beantworten war die Frage:
#quote(block: true)[
  Wie zuverlässig kann ein #acrs("LLM") Ereignisse samt Zeitangaben aus Nachrichtenartikeln extrahieren und artikelübergreifend zu gewichteten Ereignissen zusammenführen?

]

Die erste Teilfrage: "Wie präzise erkennt das #acr("LLM") Ereignisse und ihr Datum im Vergleich zu einer Referenzannotation und wie beeinflusst der Prompt oder Few-Shot-Beispiele das Ergebnis?", kann mit einem F1-Wert von 0,840 als äußerst positiv bewertet werden. Die Erkennung des Datums lag bei 98,9~%, was im Vergleich zu #cite(<Tan2023>, form: "prose") ein viel besseres Ergebnis ist und auch als alleinstehendes Ergebnis überzeugen kann. Der Prompt beeinflusst das Ergebnis stark, der F1-Wert steigt um 0,032 Punkte im Vergleich zum ersten Prompt. Vor Allem der Recall der geplanten Ereignisse steigt von 0,46 auf 0,85.  Die Few-Shot-Beispiele haben entgegen der Erwartung einen deutlich negativen Einfluss.

Die zweite Teilfrage: "Wie gut lassen sich Ereignisse artikelübergreifend demselben Ereignis zuordnen und welche Rolle kann ein #acr("LLM") dabei übernehmen?", kann ebenfalls positiv beantwortet werden. Ein #acr("LLM") funktioniert gut als Richter über Kandidatenpaare. Allerdings ist die Vorauswahl über Datum und Embedding-Modell entscheidend. Hier gewinnt Jev deutlich gegenüber Haiku bei ca. 70~% geringeren Kosten.

Die letzte Teilfrage: "Wie gut lässt sich ein #acr("LLM") benutzen, um die zusammengefassten Artikel zu gewichten?", muss negativ beantwortet werden. Jev und Haiku schneiden kaum besser als der Zufall ab und die Gruppengröße alleine ist ohne extra Aufwand deutlich besser. Dies bestätigt die Verwendung der Gruppengröße wie in GDELT mit `NumArticles` angedeutet @Leetaru2013. Jev und Haiku entscheiden zwar ähnlich, aber schlecht und bewerten selbst Ereignisse ohne eine Folge als global entscheidend.

Diese Frage wird in drei Teilfragen zerlegt:
- Wie präzise erkennt das #acr("LLM") Ereignisse und ihr Datum im Vergleich zu einer Referenzannotation und wie beeinflusst der Prompt oder Few-Shot-Beispiele das Ergebnis?
- Wie gut lassen sich Ereignisse artikelübergreifend demselben Ereignis zuordnen und welche Rolle kann ein #acr("LLM") dabei übernehmen?
- Wie gut lässt sich ein #acr("LLM") benutzen, um die zusammengefassten Artikel zu gewichten?


Die Extraktion samt Datum mittels #acr("LLM") ist zuverlässig und brauchbar. Die Gruppierung funktioniert ebenfalls gut, nur die Gewichtung mittels #acr("LLM") ist kaum besser als der Zufall und unterliegt in der Arbeit der reinen Artikelanzahl.

Um aussagekräftigere Ergebnisse zu erhalten, könnten die Referenzartikel mit mehreren Personen annotiert werden und die Anzahl dieser deutlich erhöht werden. Auch wäre es sinnvoll die Pipeline auf einer deutlich größeren Datenmenge wie ein ganzes Jahr oder Jahrzehnt und auf einer anderen Quelle auszuführen. Der Vergleich mit anderen und vor allem teureren Modellen wie Claude Opus wäre ebenfalls interessant. Die Pipeline könnte außerdem durchgehend bewertet werden statt nur die Stufen einzeln. Das würde vielleicht andere Varianten bevorzugen. Die Gruppierung könnte außerdem durch ein Modell erweitert werden, dass am Ende große Gruppen durchsucht und Ereignisse entfernt. Die Gewichtung könnte als Kombination aus Gruppengröße sowie #acr("LLM") untersucht werden und vielleicht statt nur der Gruppenbeschreibung, alle oder einige Artikel der Ereignisse als Kontext.
