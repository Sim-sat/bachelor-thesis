#import "../template.typ": *

= Evaluation <evaluation>

== Referenzannotation

Um die Ereignisextraktion des #acr("LLM")s zu beurteilen, ist eine Vergleichsgrundlage notwendig. Es gibt keinen fertigen Datensatz mit der in dieser Arbeit benutzten Definition, daher wurde selbst eine Referenzannotation erstellt. Es wurden 50 zufällig ausgewählte Artikel manuell annotiert. Dabei wurde dasselbe Format verwendet, das auch das #acr("LLM") ausgibt (@tab:schema-beispiel). Als Grundlage für die Annotation diente die Definition aus @sec:definition, ergänzt um eine Richtlinie für Grenzfälle. Der Aufwand lag bei ca. 15 Minuten pro Artikel. Insgesamt sind so 291 Ereignisse zusammengekommen, im Schnitt 5,8 Ereignisse pro Artikel. Das passt zu den Ergebnissen von GDELT mit 4–8 Ereignissen pro Artikel (siehe @sec:event-streams). 38 Ereignisse (13~%) waren zum Zeitpunkt der Publikation geplant. Bei 10 der 50 Artikel entfällt die Hauptnachricht, da nur das Datum der Meldung und nicht das des Ereignisses selbst bekannt ist (@sec:definition).

#figure(
  table(
    columns: 4,
    align: (left, right, right, right),
    table.header([*Präzision*], [*vor 2026*], [*ab 2026*], [*gesamt*]),
    [`day`], [3], [85], [88],
    [`month`], [19], [70], [89],
    [`year`], [89], [25], [114],
    [*gesamt*], [111], [180], [291],
  ),
  caption: [Ereignisse der Referenzannotation nach Datumspräzision und Zeitraum],
) <tab:referenz>

Da nur eine Person annotiert hat, kann es trotz sorgfältiger Überlegung zu Unstimmigkeiten kommen. Um dem entgegenzuwirken, werden zehn Artikel nach vier Wochen erneut annotiert und mit der ersten Fassung verglichen.

== Vorgehen der Bewertung

Es werden alle von dem #acr("LLM") extrahierten Ereignisse eines Artikels mit den Ereignissen der Referenzannotation verglichen. Da das Feld `description` ein Freitextfeld ist, sind unterschiedliche Formulierungen nicht vermeidbar und erlaubt. Daher wird ein Satz-Embedding-Modell mit Kosinus-Ähnlichkeit verwendet, um Paare zu finden. Aufgrund der Menge der zu prüfenden Ergebnisse ist eine vollständige manuelle Prüfung zu zeitaufwendig, daher wird das Satz-Embedding-Modell `all-mpnet-base-v2` mit verschiedenen Schwellwerten verwendet. Ein weiterer Vorteil ist die Wiederholbarkeit der Ergebnisse, da das Modell pro Satz immer denselben Vektor erzeugt. Verglichen werden nur Ereignisse innerhalb desselben Artikels. Als Schwelle wurde 0,6 gewählt. Die Paare werden gierig zugeordnet: Sie werden absteigend nach Ähnlichkeit vergeben, wobei jedes Ereignis höchstens einmal zugeordnet wird. Als Paar gelten Ereignisse, die dasselbe Geschehen beschreiben. Die Formulierung spielt keine Rolle, und auch das Datum wird an dieser Stelle ignoriert und erst später ausgewertet. Ansonsten wäre es nicht möglich, die Datumsauflösung getrennt zu messen, und ein falsches Datum würde doppelt bestraft werden.

Bei gefundenen Paaren können die Attribute `date`, `date_precision` und `status` maschinell geprüft werden. Damit wird überprüft, wie gut das Modell die relativen Zeitangaben auflösen kann. Es werden die drei Metriken Precision, Recall und F1 (@sec:evaluationsgrundlagen) verwendet, für die drei Fälle unterschieden werden:
- richtig positiv: ein gefundenes Paar
- falsch positiv: ein #acr("LLM")-Ereignis ohne Gegenstück in der Referenzannotation
- falsch negativ: ein Ereignis der Referenzannotation, das nicht gefunden wurde

Das #acr("LLM") ist nicht deterministisch, daher werden Prompt v1 und Prompt v2 dreimal ausgeführt und der Mittelwert berichtet. Die Paare aller Läufe werden gleich geprüft und korrigiert.

Um die automatische Zuordnung zu überprüfen, wurden alle 119 Ereignisse des Pilotlaufs ohne Gegenstück manuell geprüft. Dabei fand sich nur ein Paar (Ähnlichkeit 0,59), das das Skript übersehen hat. Zusätzlich fielen über die Datumsprüfung drei falsch zugeordnete Paare auf, bei denen ähnlich formulierte, aber verschiedene Ereignisse verbunden wurden. Alle Fälle wurden manuell korrigiert. Die Paare von Lauf 2 und 3 wurden genauso korrigiert. Falsche Paare mit gleichem Datum findet die Prüfung natürlich nicht.

== Überarbeitung nach Pilotlauf

Nach dem Pilotlauf wurden alle Ereignisse ohne Gegenstück manuell geprüft, um Fehler der Referenzannotation zu finden und zu beheben. Dabei wurde ausschließlich nach der Richtlinie entschieden und nicht danach, ob das Modell ein Ereignis gefunden hat oder nicht. Insgesamt wurden 12 Ereignisse ergänzt, ein Ereignis gestrichen und fünf korrigiert (zwei vertauschte Preisangaben und drei falsche Datumsangaben). Ereignisse, die weder in der Referenzannotation noch vom Modell gefunden wurden, fehlen weiterhin, weshalb der Recall tendenziell zu hoch ausfallen kann.


== Bewertung der Gruppierung

Eine vollständige gruppierte Referenz wäre bei 2464 Ereignissen zu aufwendig. Deshalb wird in zwei Stufen bewertet. Im ersten Schritt wird eine geschichtete Stichprobe mit je 34 Einträgen pro Ähnlichkeitsbereich gezogen (0,1 Schritte der Ähnlichkeit ab 0,4 // noch umschreiben
). Je Bereich wird die Hälfte der Paare zur Wahl der Schwelle der Embedding-Variante verwendet, die andere Hälfte zur Bewertung aller Verfahren. Die Markierung erfolgt nur mit der Beschreibung und dem Datum, nicht mit dem vollständigen Artikeltext. Die Ergebnisse werden mit der Bereichsgröße gewichtet, da ansonsten die hohen Bereiche überrepräsentiert wären (vgl. @Cochran1977[Kap. 5]). Anschließend werden mit den gewichteten Werten Recall, Precision und F1 gebildet.

Im zweiten Schritt wurden die 20 größten Gruppen darauf überprüft, welche Ereignisse ihr zugeordnet sind und nicht dazu passen, um die Reinheit der Gruppen zu überprüfen. Dieser Schritt ist notwendig, weil sonst kaum erkannt werden kann, ob Ketten aus Ereignissen entstehen, die zwei ungleiche Ereignisse über Umwege zu einer Gruppe zuordnen würden.


== Bewertung der Gewichtung <sec:bewertung-gewichtung>

Die Website#footnote[#link("https://en.wikipedia.org/wiki/Portal:Current_events/September_2026")] _Current_events_ auf Wikipedia ist eine händisch getroffene Auswahl an wichtigen Ereignissen pro Tag. Sie ist keine echte Referenz, dient aber als unabhängiger Vergleich. Verglichen wird, wie viele der al

Das Monatsarchiv September 2026 des Portals _Current events_ von Wikipedia wurde am 13.12.2026 abgerufen und als HTML gespeichert. Daraus wurden 639 Einträge extrahiert, wobei ein Eintrag ein Listenpunkt ohne Unterpunkte darstellt. Die Quellenangaben am Satzende wurden entfernt. Die Zuordnung von Eintrag zu Gruppe geschieht nach demselben Verfahren wie die Gruppierung (@sec:impl-gruppierung): Das Datum muss (±1 Tag) übereinstimmen oder in der unspezifischeren Angabe enthalten sein. Anschließend wird die Vorauswahl über das Satz-Embedding-Modell `all-mpnet-base-v2` mit Schwelle 0,4 getroffen was zu 1310 Kandidatenpaaren führt. Anschließend wurde Jev mit derselben _Choice_-Frage wie bei der Gruppierung befragt und liefert für 178 `same` zurück, wobei er 0,66 Mio. Eingabe-Tokens zu einem Preis von ca. 0,03~\$ verursacht. Für jeden Eintrag gilt zunächst die Gruppe mit der höchsten Wahrscheinlichkeit für `same` als Treffer. 124 Einträge erhalten so eine passende Gruppe, allerdings erhalten nur 115 verschiedene Gruppen einen Eintrag. Aufgrund des geringen Umfangs ist eine manuelle Prüfung der Ergebnisse möglich und wird nach den folgenden Kriterien durchgeführt. Dabei werden zuerst die 124 besten Zuordnungen betrachtet und anschließend noch 57 weitere Paare mit Wahrscheinlichkeit für `same` von >= 0,5. Die 57 Paare werden untersucht, weil ein Eintrag zu mehreren Gruppen passen kann. Von den 181 Paaren wurden 161 als gleich und 20 als verschieden annotiert.

// Stichpunkte, noch ausformulieren
- letzter Satz des Absatzes oben ist überholt: verglichen wird jetzt die ganze Rangfolge (AUC), nicht nur der Anteil ab Stufe 3 → anpassen
- warum das Portal passt: laut Richtlinie muss jedes Ereignis dort von internationalem Interesse sein @GholipourGhalandari2020[S.~2] (Verweis auf @verwandte-arbeiten)
- Grundgesamtheit: nur Gruppen mit Datum im September 2026 (664 von 1.867), weil das Septemberportal ältere oder spätere Ereignisse nicht enthalten kann; 4 Gruppen außerhalb des Septembers mit Wikipedia-Treffer werden ignoriert
- eine Gruppe gilt als „in Wikipedia“, wenn ihr mindestens ein Eintrag manuell als gleich zugeordnet wurde
- Kriterium der manuellen Prüfung: Ist das Ereignis der Gruppe im Eintrag enthalten, gleich oder als Teil?
  - gleich: Gruppe und Eintrag beschreiben dasselbe, oder die Gruppe ist ein Teil des Eintrags (Angriff auf Kyjiw mit zwei Toten im Eintrag zu landesweiten Angriffen mit acht Toten; Stimmabgabe von Magdalena Andersson bei der Wahl in Schweden)
  - verschieden: der Eintrag ist nur ein Teil der Gruppe (Einnahme von Mokha gegenüber der gesamten Huthi-Offensive), die Gruppe ist nur Ursache (Vulkanausbruch als Grund einer Flughafenschließung), Folge oder Reaktion (Einbestellung des Botschafters gegenüber Schließung des Konsulats; Festnahme nach einer Notlandung)
  - Grund für die Regel: Wikipedia fasst anders zusammen als die Ereignisdefinition dieser Arbeit; mal bündelt ein Tageseintrag mehrere Ereignisse, mal wird ein laufendes Geschehen auf viele Meldungen verteilt
- Metriken (Definitionen in @sec:evaluationsgrundlagen), rangbasiert, weil die Varianten verschieden skaliert sind:
  - Hauptmaß AUC; 95-%-Konfidenzintervall per Bootstrap mit 1.000 Ziehungen, je Variante einzeln berechnet
  - Precision\@k für $k = 10, 25, 50, 100$; Gleichstände an der Grenze zählen anteilig (wichtig bei der Gruppengröße: 531 Gruppen mit nur einem Artikel)
  - Vergleichswert Zufall: AUC 0,5, Precision\@k gleich dem Anteil der Wikipedia-Gruppen
  - zusätzlich der Anteil in Wikipedia je Stufe (Score gerundet) bzw. je Gruppengröße
  - Spearman-Korrelation der Varianten untereinander

== Ergebnisse Extraktion

=== Pilotlauf

Der Pilotlauf mit Prompt v1 (@prompt-v1) findet 295 Ereignisse in den Artikeln. Im Vergleich zur Referenzannotation mit 291 Ereignissen ist das keine große Abweichung. Allerdings konnten daraus nur 239 Paare gebildet werden. 52 Ereignisse der Referenzannotation wurden nicht gefunden und sind somit falsch negativ. 56 Ereignisse wurden von dem #acr("LLM") gefunden, die nicht in der Referenzannotation stehen, und gelten somit als falsch positiv. Somit können folgende Metriken nach @sec:evaluationsgrundlagen berechnet werden:
- $"Precision" = 239 / 295 = "0,810"$
- $"Recall" = 239 / 291 = "0,821"$
- $"F1" = (2 dot "precision" dot "recall") / ("precision" + "recall") = "0,816"$

@tab:pilot zeigt zusätzlich zwei Wiederholungen mit identischem Prompt.

#figure(
  table(
    columns: 5,
    align: (left, right, right, right, right),
    table.header([*Metrik*], [*Lauf 1*], [*Lauf 2*], [*Lauf 3*], [*Mittel*]),
    [extrahierte Ereignisse], [295], [285], [278], [286],
    [Paare], [239], [232], [228], [233],
    table.hline(),
    [Precision], [0,810], [0,814], [0,820], [0,815],
    [Recall], [0,821], [0,797], [0,784], [0,801],
    [F1], [0,816], [0,806], [0,801], [0,808],
    table.hline(),
    [`date` korrekt], [0,971], [0,957], [0,952], [0,960],
    [`date_precision` korrekt], [0,979], [0,974], [0,969], [0,974],
    [`status` korrekt], [1,000], [1,000], [1,000], [1,000],
  ),
  caption: [Ergebnisse von Prompt v1 in drei Läufen (Lauf 1 = Pilotlauf; 291 Ereignisse in der Referenz); Attribute bezogen auf die Paare],
) <tab:pilot>

Von den 239 gefundenen Paaren hatten 7 das falsche Datum. Auffällig ist dabei, dass das #acr("LLM") bei vier Ereignissen eine zu präzise Datumsangabe verwendet hat. Beispielsweise wurde die Freigabe des Schiffes Lutuf zwei Wochen nach der Kaperung desselben Schiffes im August berichtet. Je nach Zeitpunkt im August kann das Ereignis natürlich auch im September liegen. Das Modell hat an dieser Stelle zwar Recht#footnote[#link("https://ltdn.org/en/somalia-lutuf-freed-as-turkey-extends-its-reach-into-maritime-security/")], kann dies aber nicht mit denen im Artikel vorhandenen Informationen begründen, sondern nur mit Weltwissen oder durch Zufall. Ein weiterer Fehler entstand durch die Verwendung des Wortes "overnight". Die Referenzannotation benutzt den vorherigen Tag, dies wurde dem Modell allerdings im Prompt nicht mitgeteilt, weshalb die Datierung auf den Tag des Morgens valide ist. Außerdem gab es in einem Fall ein Formatfehler. Es wurde ein Ereignis als `2026-06-01` mit precision `year` berichtet, was per Definition aber `2026-01-01` lauten müsste. Weltwissen wurde mutmaßlich auch im Fall einer Wahl in Deutschland verwendet, bei der das Modell aus "this weekend" auf Sonntag geschlossen hat, obwohl per Definition hier keine tagesgenaue Präzision vorhanden ist. Das Attribut `status` war in 100~% der Fälle korrekt.
Wenn man dies mit #cite(<Tan2023>, form: "normal") vergleicht, die eine korrekte Monatsauflösung in 30.5% der Fälle hatte, ist das ein überraschend gutes Ergebnis.

Das Modell schnitt am schlechtesten ab bei geplanten Ereignissen, wo nur 20 der 38 Ereignisse gefunden wurden. Der Großteil davon sind angekündigte Wahlen wie in Artikel 265 "pointing to elections in Poland, Italy, Spain, Greece and France". Die meisten geplanten Ereignisse stehen nur nebenbei im Artikel und sind nur mit dem Jahr oder Monat datiert. Es ist zu testen, ob ein expliziter Hinweis im Prompt die Erkennung dieser Ereignisse verbessert, oder ob ein Few-Shot-Prompt (@sec:varianten) notwendig ist, um dort bessere Ergebnisse zu erreichen. Der Zeitpunkt der Ereignisse spielt allerdings kaum eine Rolle. Hintergrundereignisse vor 2026 wurden fast genauso gut gefunden, wie solche aus 2026. Die Abweichung von 0,01 beim Recall ist nicht aussagekräftig genug, um daraus einen anderen Schluss zu ziehen.


#figure(
  table(
    columns: 4,
    align: (left, right, right, right),
    table.header([*Art*], [*Referenz*], [*gefunden*], [*Recall*]),
    [geplant], [38], [20], [0,53],
    [eingetreten vor 2026], [111], [95], [0,86],
    [eingetreten ab 2026], [142], [124], [0,87],
    table.hline(),
    [*gesamt*], [291], [239], [0,82],
  ),
  caption: [Recall des Pilotlaufs nach Art des Ereignisses],
) <tab:pilot-recall>

Die falsch positiven Ereignisse lassen sich in zwei Hauptkategorien einteilen. Zuerst wurden 22 Ereignisse von dem #acr("LLM") gefunden, deren Datum aber nur aus der Meldung bekannt ist. Darüber hinaus wurden 16 Ereignisse gefunden, die eine Äußerung darstellen, wie zum Beispiel Werbespots oder Reden. Die weiteren falsch Positiven Ereignisse sind in @tab:pilot-fp zu finden.

#figure(
  table(
    columns: 2,
    align: (left, right),
    table.header([*Ursache*], [*Anzahl*]),
    [Datum nur aus der Meldung bekannt oder nicht im Text], [22],
    [Äußerung (Rede, Stellungnahme, Beitrag, Werbespot)], [16],
    [Zustand, Statistik oder Bewertung], [7],
    [Dublette oder Teil eines anderen Ereignisses], [4],
    [nicht fest geplant oder bedingt], [2],
    [Datum aus Weltwissen oder zu unsicher], [2],
    [sonstige Grenzfälle], [3],
    table.hline(),
    [*gesamt*], [56],
  ),
  caption: [Falsch positive Ereignisse des Pilotlaufs nach Ursache],
) <tab:pilot-fp>

Zwischen den drei Läufen schwankt der F1-Wert von 0.801 bis 0.816, Precision ist stabil bei 0.81 bis 0.82, aber der Recall schwankt etwas stärker von 0.78 bis 0.82. Der Unterschied liegt vorallem in der Menge. Lauf 2 und 3 haben mit 285 und 278 weniger Ereignisse gefunden, was zu einer höheren Precision und niedrigerem Recall führt. 19 Artikel liefern bei allen drei Läufen die gleiche Anzahl an Ereignissen, bei neun Artikel schwankt die Anzahl sogar um mehr als drei. Zu den neun Artikel gehören vorallem Artikel mit vielen Grenzfällen, Hintergrundereignissen und Aufzählungen. Aus der Schwankung folgt, dass Unterschiede von Varianten unter 2-3 Prozentpunkten keine belastbaren Aussagen zulassen.

Um Hinweise auf die Fehler im Prompt zu erhalten wurde der Aufruf für zwei Artikel mit der Ausgabe der "Gedanken" des Modells wiederholt. Dabei ist dem Modell ein Widerspruch im Prompt aufgefallen, da ein Zeitschriftenartikel explizit ausgeschlossen wird, aber Veröffentlichungen gleichzeitig als Event gelten. Außerdem ist sich das Modell unsicher bei der Regel, dass das Datum der Meldung eines Ereignisses nicht ausreicht. Hier könnte man versuchen durch genauere Beschreibung ein besseres Ergebnis zu erzielen. Genau das wird im Prompt v2 versucht.
=== Prompt v2

Der Prompt v2 @prompt-v2 nimmt wie beschrieben die im Pilotlauf gesammelten Erkentnisse mit auf und erreicht dadurch messbar bessere Ergebnisse. Dem Prompt wurde die fehlende Bedeutung von "overnight" hinzugefügt und nochmal darauf hingewiesen, dass das Datum einer Aussage nicht ausreichend ist, um ein Ergebnis zu erkennen. Das Publikationsdatum darf explizit nicht als Ersatz benutzt werden. Die Regel für das Format des Datums wurde mit zwei Beispielen verstärkt und auch der Hinweis auf die Benutzung der gröberen Zeitangabe wurde hinzugefügt. . Außerdem wurde noch mal auf geplante Ergebnisse in der Zukunft hingewiesen, die auch in Aufzählungen und nur mit Jahresangabe gültige Ereignisse sind.

=== Vergleich v1 und v2

#figure(
  table(
    columns: 6,
    align: (left, right, right, right, right, right),
    table.header([*Metrik*], [*v1 Mittel*], [*v1 Spanne*], [*v2 Mittel*], [*v2 Spanne*], [*Differenz*]),
    [extrahierte Ereignisse], [286], [278–295], [281], [278–286], [−5],
    [Paare], [233], [228–239], [240], [237–242], [+7],
    table.hline(),
    [Precision], [0,815], [0,810–0,820], [0,854], [0,846–0,864], [+0,039],
    [Recall], [0,801], [0,784–0,821], [0,826], [0,814–0,832], [+0,025],
    [F1], [0,808], [0,801–0,816], [0,840], [0,833–0,848], [+0,032],
    table.hline(),
    [`date` korrekt], [0,960], [0,952–0,971], [0,988], [0,983–0,992], [+0,028],
    [`date_precision` korrekt], [0,974], [0,969–0,979], [0,989], [0,988–0,992], [+0,015],
    [`status` korrekt], [1,000], [1,000], [1,000], [1,000], [0],
  ),
  caption: [Prompt v1 und v2 im Vergleich, je drei Läufe (291 Ereignisse in der Referenz); Attribute bezogen auf die Paare],
) <tab:vergleich>

#figure(
  table(
    columns: 6,
    align: (left, right, right, right, right, right),
    table.header([*Art*], [*Referenz*], [*v1 gefunden*], [*v1 Recall*], [*v2 gefunden*], [*v2 Recall*]),
    [geplant], [38], [17,7], [0,46], [32,3], [0,85],
    [eingetreten vor 2026], [111], [91,3], [0,82], [92,3], [0,83],
    [eingetreten ab 2026], [142], [124,0], [0,87], [115,7], [0,81],
    table.hline(),
    [*gesamt*], [291], [233,0], [0,80], [240,3], [0,83],
  ),
  caption: [Recall nach Art des Ereignisses, Mittel aus je drei Läufen],
) <tab:vergleich-recall>

Prompt v2 schneidet im Vergleich zu v1 messbar besser ab. Der F1-Wert steigt um 3,2 Prozentpunkte, Precision um 3,9 Prozentpunkte. Der Recall ist nicht viel besser geworden und liegt bei 0,83. Die größte Veränderung liegt in der Erkennung von geplanten Ereignissen. Für geplante Ereignisse steigt der Recall von 0,46 auf 0,85 und hat sich damit fast verdoppelt. Datum und Datumspräzision verbessern sich beide um je 2.8 und 1.5 Prozentpunkte. Damit sind alle Messwerte verbessert worden. Das Modell findet aber weniger Ereignisse insgesamt, wahrscheinlich weil die Regel zu den Aussagen zu streng angewendet wird. Der Prompt v2 wird für die weiteren Untersuchungen unverändert als Basis benutzt.

=== Prompt v2 mit Few-Shot

Wie in @sec:llm erklärt, beinhaltet einen Few-Shot-Prompt mehr als eine beispielhafte Eingabe mit der gewünschten Ausgabe. Die Artikel 9 und 16 wurden annotiert und die erwartete #acr("JSON")-Ausgabe dem Prompt angehängt. Im Gegensatz zu @Brown2020 wurde die Performance deutlich schlechter. Der Recall und die Precision fallen deutlich ab und verlieren ca. 7 Prozentpunkte. Vor allem in den Hintergrundereignissen fällt der Recall am meisten (von 0,83 auf 0,70). Das könnte daran liegen, dass die beiden Beispiele nicht so viele Hintergrundereignisse haben. Die Eingabe-Token sind etwa 2,6 mal so viele wie im Zero-Shot und die Ausgabe-Tokens sind sogar um 30 % zurückgegangen. Damit sind Few-Shot-Prompts nicht so gut geeignet und die Gruppierung und Gewichtung wird ohne sie stattfinden.

#figure(
  table(
    columns: 4,
    align: (left, right, right, right),
    table.header([*Metrik*], [*v2*], [*v2 + Few-Shot*], [*Differenz*]),
    [Precision], [0,854], [0,780], [−0,074],
    [Recall], [0,826], [0,756], [−0,070],
    [F1], [0,840], [0,768], [−0,072],
  ),
  caption: [Prompt v2 ohne und mit Few-Shot (v2 Mittel aus drei Läufen, v2 + Few-Shot ein Lauf)],
) <tab:fewshot>

== Ergebnisse Gruppierung

Von den 204 Paaren der Stichprobe (@tab:paare-stichprobe) wurden 106 als gleich markiert. Der Anteil gleicher Paare steigt deutlich an mit steigender Ähnlichkeit. Während im Ähnlichkeitsbereich 0,4-0,5 nur ein Paar von 34 gleich markiert wurde, waren es im Ähnlichkeitsbereich 0,7-0,8 bereits 25 von 34. Eine hohe Ähnlichkeit reicht aber trotzdem nicht aus, um Gruppen zu bilden.

#figure(
  table(
    columns: 4,
    align: (left, right, right, right),
    table.header([*Ähnlichkeit*], [*Paare gesamt*], [*gezogen*], [*davon gleich*]),
    [0,4–0,5], [4.690], [34], [1],
    [0,5–0,6], [2.508], [34], [6],
    [0,6–0,7], [1.412], [34], [10],
    [0,7–0,8], [967], [34], [25],
    [0,8–0,9], [695], [34], [31],
    [0,9–1,0], [288], [34], [33],
    table.hline(),
    [*gesamt*], [10.560], [204], [106],
  ),
  caption: [Geschichtete Stichprobe der Kandidatenpaare nach Ähnlichkeitsbereich und Anteil der als gleich markierten Paare (unklar als verschieden gezählt)],
) <tab:paare-stichprobe>


Es wurden drei Verfahren benutzt und verglichen:
/ Embedding: es wurde ein Schwellwert von 0,67 benutzt, da dieser den höchsten F1-Wert mit 0,760 erreicht. Da auf der ersten Hälfte die Schwelle bestimmt wurde, wurden nur auf der anderen Hälfte bewertet.
/ Claude Haiku: schneidet kaum besser ab, als der Embedding Ansatz, verursacht aber deutlich höhere Kosten.
/ Jev: im Vergleich zu Claude Haiku schneidet Jev bei reduzierten Kosten von rund 70% besser ab als die anderen beiden Varianten. Jev erreicht einen F1-Wert von 0,853, und damit +0,081 gegenüber Haiku und +0,093 gegenüber dem Embedding. Precision und Recall steigen beide an. Verkettungen treten vor allem in großen Gruppen auf und können dort zu fehlerhaften Zuordnungen führen. Daher wurde die Reinheit der 20 größten zusätzlich geprüft.

Bei transitiver Gruppierung passen 87,1% der Ereignisse, 12 von 20 Gruppen sind rein. Die Fehler kozentrieren sich auf wenige Gruppe wie die Gruppe der UN-Generalversammlung. Dort betreffen 4 der 20 Ereignisse nur das Treffen selbst und der Rest sind Randereignisse von anderen Akteuren wie Trump und Burnham. Außerdem entstehen sie ähnliche Ereignisse, die zu verschiedenen Zeitpunken stattfinden, aber ein Ereignis eine unspezifischere Datumsangaben hat wie z.~B. ein Angriff auf Tankstellen in Kyiv am 11.09.2026 und ein Angriff auf Rechenzentren am 23.09.2026, die über Ereignisse mit der Angabe ‚September 2026‘ verbunden wurden. Man könnte hier natürlich eine Übereinstimmung der Datumspräzision fordern, aber das würde die ohnehin schon geringe Gruppengrößen weiter verkleinern. Durch Average-Linkage bleiben die Hauptereignisse fast vollständig zusammen, nur 39 Paare werden hier verloren (97,5%). Dafür sinkt die Zahl der Paare aus Hauptereignis und Fremdkörper in derselben Gruppe von 212 auf nur noch 45 und erzeugt dadurch deutlich reinere Gruppen. Entscheidend ist auch die Reihenfolge: Werden die Links nicht nach der Wahrscheinlichkeit von Jev, sondern zufällig verarbeitet, bleiben nur 78–91 % der Paare eines Hauptereignisses zusammen. Vor allem die großen Gruppen, die durch ein falsches Ereignis verbunden wurden, zerfallen dadurch, wie die Gruppe der UN-Generalversammlung.

Ebenso bleiben Fehlerurteile von Jev bestehen. Der Angriff der Hamas am 07.10.2023 und der Beginn des Krieges in Gaza werden als dasselbe Ereignis beurteilt und bilden eine Gruppe. Außerdem gibt es unreine Beschreibungen, die zwei Ereignisse beschreiben ("Wahl in Berlin und Mecklenburg-Vorpommern"). Diese gehören zu zwei Gruppen und sind damit eigentlich nicht vollständig korrekt in einer bestimmten Gruppe zuordbar. Diese Fehler werden nicht gemessen. Die Datumsregel, dass bei widersprüchlichen Datumangaben die unspezifischere genommen wird, wird in 3 von 204 Gruppen verwendet, etwa beim Gutachten des internationalen Gerichtshofs zur israelischen Besatzung, für das einmal Juni und einmal Juli 2024 berichtet wurde. Dort wurde dann das Jahr 2024 für die Gruppe gewählt.




#figure(
  table(
    columns: 4,
    align: (left, right, right, right),
    table.header([*Verfahren*], [*Precision*], [*Recall*], [*F1*]),
    [Embedding (Schwelle 0,67)], [0,809], [0,717], [0,760],
    [Claude Haiku], [0,836], [0,718], [0,772],
    [Jev], [0,898], [0,813], [0,853],
  ),
  caption: [Entscheidung über einzelne Paare auf der Bewertungshälfte (102 Paare), gewichtet mit der Größe der Bereiche],
) <tab:paare-ergebnis>

#figure(
  table(
    columns: 3,
    align: (left, right, right),
    table.header([*Metrik*], [*transitiv*], [*Average-Linkage*]),
    [passende Ereignisse (Reinheit)], [237 von 272 (87,1 %)], [–],
    [Gruppen ganz rein], [12 von 20], [–],
    table.hline(),
    [Hauptereignis-Paare zusammen], [1.585 von 1.585 (100 %)], [1.546 von 1.585 (97,5 %)],
    [Fremdkörper beim Hauptereignis], [212 von 212 (100 %)], [45 von 212 (21,2 %)],
  ),
  caption: [Reinheit der 20 größten Gruppen der transitiven Gruppierung und Wirkung von Average-Linkage auf dieselben Ereignisse],
) <tab:gruppen-reinheit>

== Ergebnisse Gewichtung

// Stichpunkte, noch ausformulieren
// - Ausgaben der beiden Modelle (alle 1.867 Gruppen):
//   - Jev: Konfidenz im Mittel 0,67, bei 33 Gruppen 0,0 (Wahrscheinlichkeit auf weit entfernte Stufen verteilt, @sec:jev; vgl. Ratte in Alberta im Vortest, @tab:vortest)
//   - Haiku: fast nur wenige Werte, oft halbe Stufen: 0,5 (395×), 1,5 (379×), 2,5 (209×); insgesamt 34 verschiedene Werte → viele Gleichstände
//   - Mittelwert Jev 1,75, Haiku 1,55: Haiku bewertet etwas zurückhaltender (passt zum Vortest)
// - 148 von 664 Septembergruppen (22,3~%) sind in Wikipedia; zufälliges Sortieren ergäbe also eine Precision\@k von 0,22
// - Gruppengröße ist die beste Variante (@tab:gewichtung): AUC 0,621 [0,58; 0,66], Precision\@10 0,97
//   - Precision\@10 ist keine glatte Zahl wegen Gleichstand an der Grenze: die 9 größten Gruppen sind alle in Wikipedia, Rang 10 fällt in drei Gruppen mit je 7 Artikeln, von denen 2 in Wikipedia sind
//   - der Anteil steigt klar mit der Größe: 1 Artikel 18~%, 2 Artikel 28~%, 3–4 Artikel 51~%, 5–9 Artikel 64~%, ab 10 Artikeln 100~% (6 von 6)
// - Jev und Haiku liegen nur wenig über Zufall und fast gleichauf (AUC 0,569 und 0,572, Intervalle überlappen fast vollständig, beide knapp über 0,5)
//   - Spearman Jev–Haiku 0,88, mit der Gruppengröße nur 0,24 bzw. 0,21: beide Modelle bewerten ähnlich, aber etwas anderes als die Menge der Berichterstattung
//   - ab Stufe 3 (Score ≥ 2,5, international oder global) sind 27~% (Jev, 56 von 210) bzw. 29~% (Haiku, 50 von 171) in Wikipedia, kaum mehr als 22~% insgesamt
//   - Stufe 4: Jev 1 von 9, Haiku 3 von 4 (zu wenige für eine Aussage)
//   - Jev Precision\@10 nur 0,10, also unter Zufall: die Top 10 sind meist Einzelartikel mit globalem Thema (Altman und Amodei vor dem UN-Sicherheitsrat, UN-Treffen zur Pandemievorsorge, antarktisches Meereis); zwei davon (Gipfel Trump–Xi, UN-Generalversammlung) stehen im Portal nur als Überschrift → Precision\@k bei kleinem $k$ unsicher, AUC als Hauptmaß
//   - Haiku Precision\@10 0,44: die Top 10 betreffen fast alle den Iran-Krieg
// - die Konfidenz von Jev taugt nicht als Filter (AUC 0,576 bei Konfidenz ≥ 0,5, 542 Gruppen, gegenüber 0,570 darunter, 122 Gruppen)
// - Wirkung der erweiterten Prüfung: nur mit den besten Zuordnungen (111 Gruppen in Wikipedia) lag die AUC bei 0,641 / 0,605 / 0,615; mit den weiteren Paaren sinken Jev und Haiku stärker als die Gruppengröße, weil die neuen Treffer oft kleine Teilereignisse sind, die beide Modelle zu Recht niedrig bewerten
// - für @diskussion: Wikipedia-Einträge haben im Schnitt nur 1,2 Quellen @GholipourGhalandari2020[S.~2], die Aufnahme hängt also nicht direkt an der Zahl der Artikel; trotzdem passt die Gruppengröße am besten
// - Kosten der gesamten Gewichtung ca. 0,15~\$ (Jev ca. 0,03~\$, Haiku ca. 0,12~\$), dazu ca. 0,03~\$ für den Abgleich mit Wikipedia

#figure(
  table(
    columns: 6,
    align: (left, right, right, right, right, right),
    table.header([*Variante*], [*AUC [95-%-KI]*], [*P\@10*], [*P\@25*], [*P\@50*], [*P\@100*]),
    [Gruppengröße], [0,621 [0,58; 0,66]], [0,97], [0,70], [0,61], [0,46],
    [Jev], [0,569 [0,52; 0,62]], [0,10], [0,21], [0,28], [0,30],
    [Claude Haiku], [0,572 [0,52; 0,62]], [0,44], [0,33], [0,36], [0,32],
    table.hline(),
    [Zufall], [0,500], [0,22], [0,22], [0,22], [0,22],
  ),
  caption: [Vergleich der Gewichtung mit dem Wikipedia-Portal _Current events_ (664 Gruppen im September 2026, davon 148 in Wikipedia)],
) <tab:gewichtung>
