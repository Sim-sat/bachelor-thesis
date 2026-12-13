#import "../template.typ": *

= Prompts <anhang-prompts>

// Prompt wird aus der Kopie von runs/2026-11-19_haiku_medium/meta.json gelesen (figures/prompt-v1.json).
// {published}, {headline} und {body} werden pro Artikel ersetzt.
// Prompt v2 aus runs/2026-11-24_haiku_medium/meta.json (figures/prompt-v2.json).
// TODO: Pydantic-Schema einfügen oder auf @tab:schema verweisen.

#let meta-v1 = json("../figures/prompt-v1.json")
#figure(
  align(left, text(size: 8pt, raw(meta-v1.prompt, block: true))),
  caption: [Prompt v1 (Pilotlauf, Modell #raw(meta-v1.model), effort #raw(meta-v1.effort))],
  kind: raw,
) <prompt-v1>

#let meta-v2 = json("../figures/prompt-v2.json")
#figure(
  align(left, text(size: 8pt, raw(meta-v2.prompt, block: true))),
  caption: [Prompt v2 (Modell #raw(meta-v2.model), effort #raw(meta-v2.effort))],
  kind: raw,
) <prompt-v2>

// Paarfrage aus runs/2026-11-29_judge/meta.json (figures/judge.json),
// Gruppenbeschreibung aus runs/2026-12-04_groups/meta.json (figures/group-description.json).
#let judge = json("../figures/judge.json")
#let jq = judge.jev_question
#figure(
  align(left, text(size: 8pt, raw(
    "instructions: " + jq.instructions + "\n\ncriteria:\n" +
    jq.criteria.pairs().map(((k, v)) => "  " + k + ": " + v).join("\n") +
    "\n\nstate:\n  event_a: {description, date, precision}\n  event_b: {description, date, precision}",
    block: true))),
  caption: [Frage an Jev zur Gruppierung (Fragetyp `Choice`)],
  kind: raw,
) <prompt-jev-paar>

#figure(
  align(left, text(size: 8pt, raw(judge.prompt, block: true))),
  caption: [Prompt an Claude Haiku zum Vergleich der Paare (Modell #raw(judge.claude_model), effort #raw(judge.effort), Ausgabe `same: bool`)],
  kind: raw,
) <prompt-haiku-paar>

#let gd = json("../figures/group-description.json")
#figure(
  align(left, text(size: 8pt, raw(gd.prompt, block: true))),
  caption: [Prompt zur Beschreibung der Gruppen (Modell #raw(gd.model), effort #raw(gd.effort)); `{items}` enthält die Beschreibungen aller Mitglieder],
  kind: raw,
) <prompt-gruppe>

= Skripte zur Datenanalyse <anhang-skripte>

#figure(
  ```bash
  jq -r '
    [.tags[] | select(.type == "tone") | .id | sub("^tone/"; "") | sub("-tone$"; "")] as $t
    | ["newsletter", "letters", "callout", "obituaries", "analysis",
       "explainers", "features", "profiles", "interview", "news"]
    | map(select(. as $p | $t | index($p))) | .[0] // "ohne Tag"
  ' guardian_world_2026-09.jsonl | sort | uniq -c | sort -rn
  ```,
  caption: [Zählen der Artikeltypen nach Priorität],
) <lst:laden>

#figure(
  ```bash
  jq '[(.headline + .body) | scan("[\u200b-\u200d\u2060\ufeff]")] | length' \
    guardian_world_2026-09.clean.jsonl \
    | awk '{s += $1; if ($1 > 0) n++} END {print s, "Zeichen in", n, "Artikeln"}'
  ```,
  caption: [Zählen der breitenlosen Zeichen],
) <lst:zero-width>

#figure(
  ```bash
  jq -s 'map(select(.body | test("was amended on"))) | length' \
    guardian_world_2026-09.clean.jsonl
  ```,
  caption: [Zählen der Artikel mit Korrekturhinweis],
) <lst:korrekturen>

= Weitere Ergebnisse

#figure(
  table(
    columns: 5,
    align: (left, right, right, right, right),
    table.header([*Ereignis*], [*Jev Mittel*], [*Jev Spanne*], [*Haiku Mittel*], [*Haiku Spanne*]),
    [Ratte in Alberta], [2,77], [2,64–2,91], [0,67], [0,50–1,00],
    [Angriff auf Geheimdienst-HQ], [3,00], [2,98–3,03], [2,79], [2,50–3,10],
    [Schiffe in der Straße von Hormus], [3,31], [3,28–3,33], [3,50], [3,50–3,50],
  ),
  caption: [Vortest der Gewichtung mit zehn Aufrufen je Ereignis],
) <tab:vortest>

#pagebreak(weak: true)
#figure(
  text(size: 8pt, table(
    columns: (auto, auto, 1fr, auto, auto),
    align: (right, left, left, center, center),
    table.header([*Nr.*], [*Datum*], [*Beschreibung*], [*passt*], [*AL*]),
    [1], [09/2026], [Andy Burnham meets US president Donald Trump at the UN General Assembly in New York.], [n], [B],
    [2], [09/2026], [Donald Trump is expected to hold meetings with senior European leaders at the UN General Assembly in New York City.], [n], [F],
    [3], [09/2026], [The UN General Assembly convenes in New York.], [j], [A],
    [4], [09/2026], [Trump meets the six Gulf Cooperation Council member states at the UN General Assembly in New York.], [n], [G],
    [5], [09/2026], [Volodymyr Zelenskyy and Donald Trump are scheduled to meet in New York during the UN General Assembly.], [n], [C],
    [6], [09/2026], [Donald Trump and Volodymyr Zelenskyy are expected to hold a face-to-face meeting on the sidelines of the UN General Assembly in New York.], [n], [C],
    [7], [09/2026], [Heads of government meet at the UN General Assembly in New York.], [j], [A],
    [8], [09/2026], [Iranian president Masoud Pezeshkian addresses the UN General Assembly in New York.], [n], [E],
    [9], [22.09.], [The UN General Assembly general debate begins in New York.], [j], [A],
    [10], [22.09.], [The UN General Assembly opens in New York.], [j], [A],
    [11], [22.09.], [Donald Trump addresses the United Nations General Assembly in New York.], [n], [D],
    [12], [22.09.], [Most of the Iranian delegation walks out of the hall during Donald Trump's speech at the UN General Assembly in New York.], [n], [D],
    [13], [22.09.], [Volodymyr Zelenskyy met Donald Trump at the UN headquarters in New York to discuss efforts to end the war with Russia, including a possible energy ceasefire.], [n], [C],
    [14], [22.09.], [Andy Burnham meets Donald Trump face-to-face in New York on the sidelines of the UN general assembly.], [n], [B],
    [15], [22.09.], [Donald Trump meets Prime Minister Andy Burnham on the fringes of the UN General Assembly in New York.], [n], [B],
    [16], [22.09.], [Donald Trump holds his first in-person meeting with Andy Burnham at the UN in New York.], [n], [B],
    [17], [22.09.], [Volodymyr Zelenskyy meets Donald Trump in the United States.], [n], [C],
    [18], [23.09.], [Iranian President Masoud Pezeshkian is due to address the UN General Assembly in New York.], [n], [E],
    [19], [23.09.], [Delcy Rodríguez addresses the UN General Assembly in New York.], [n], [H],
    [20], [23.09.], [Zelenskyy meets world leaders at the UN General Assembly in New York.], [n], [A],
  )),
  caption: [Gruppe zur UN-Generalversammlung bei transitiver Gruppierung: manuelle Markierung (passt zum Hauptereignis j/n) und Gruppe nach Average-Linkage (AL, Buchstaben nach Größe)],
) <tab:unga>
