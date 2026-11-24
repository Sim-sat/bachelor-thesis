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
