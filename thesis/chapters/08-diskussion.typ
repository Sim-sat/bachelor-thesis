#import "../template.typ": *

= Diskussion <diskussion>

// TODO Stichpunkte Einschränkungen (Stand 24.11.)
// - keine Testmenge: v2 auf denselben 50 Artikeln abgeleitet und gemessen → Ergebnis eher optimistisch;
//   dagegen: nur allgemeine Regeln aus der vorab erstellten Richtlinie, keine artikelspezifischen Anpassungen
// - Referenzannotation nach dem Pilotlauf überarbeitet → Vorteil für Lauf 1 (findet 12 der 14 geänderten Ereignisse,
//   Lauf 2 und 3 nur 9 und 10); alle v2-Läufe nach der Überarbeitung
// - Ereignisse, die weder Referenz noch Modell gefunden haben, fehlen → Recall eher zu hoch
// - nur eine Person hat annotiert → Wiederholungsannotation von zehn Artikeln
// - Nichtdeterminismus: drei Läufe sind wenig; Spannweite bei v1 1,5 Punkte F1
// - alle Änderungen von v2 in einem Schritt → Effekt nicht einzelnen Regeln zuzuordnen;
//   Zielkonflikt Precision/Recall durch die strengere Regel zu Aussagen
// - Zuordnung: falsche Paare mit gleichem Datum findet die Datumsprüfung nicht
// - Datumsauflösung sehr gut (v2 98,8 %) im Vergleich zu @Tan2023 (30,5 % Monat), aber andere Aufgabe und Modelle


// TODO Gruppierung notieren: Sammelereignisse (Regel "ein Ereignis" verletzt); uneinheitliche Angaben
// zum Angreifer (Pipeline); Markierung durch eine Person; 204 Paare auch zur Wahl von Jev
// genutzt; Haiku-Prüfung großer Gruppen als Ausblick

// TODO Gewichtung: Einschränkungen
// - Themenüberschriften werden nicht abgeglichen: Der Gipfel Trump–Xi (7 Artikel) und die UN-Generalversammlung (5 Artikel) stehen im Portal nur als Überschrift und zählen deshalb nicht; viele Überschriften sind Sammelthemen ohne eigenes Datum („Russo-Ukrainian war“) und hätten fast jede Gruppe zum Treffer gemacht
// - geprüft wurden nur Paare mit Ähnlichkeit ≥ 0,4 und hoher Wahrscheinlichkeit für `same`; das Endergebnis der Wahl in Schweden passt eigentlich zu einem späteren Eintrag, Jev gab dort aber nur 0,17
// - auch unbedeutende Teilereignisse zählen als Treffer (Stimmabgabe Andersson); Wikipedia misst damit eher, worüber berichtet wurde, als weltweite Bedeutung
// - Konfidenzintervalle je Variante einzeln: Überlappung ist nur eine grobe Faustregel für Unterschiede zwischen Varianten
// - Zuordnung und manuelle Prüfung durch eine Person
