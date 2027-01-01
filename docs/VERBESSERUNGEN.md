# Verbesserungsliste (täglicher Lauf, bis 30.01.2027)
Reihenfolge und Ziele: `docs/PLAN_BIS_30_JANUAR.md` (aktuelle Etappe zuerst). Pro Lauf EIN Punkt, fertig mit Bild und Probe. Erledigtes nach unten mit Datum. Große neue Spielsysteme nur vorschlagen.

## Offen
1. Schwelle 50 % der Gästeliste und Schwierigkeitswerte (`spiel_koennen`, Siegquote 55–75 %) nach echten Zahlen bewerten. Am 01.01. gab es erst einen einzigen Messwert, daher noch nicht möglich. Sonntags ansehen.
2. Ab 08.01. messen, ob mehr Leute über die erste Geschichte hinauskommen (`quest_runs`, `profiles.zuletzt_da`).
3. Nachhall für Erkundungs-Geschichten (`e_*`) und KI-Geschichten; weitere Lagerfeuer-Geschichten (jetzt 10, reicht für 40 Abende), weitere Antwortbriefe (jetzt 44).
4. Eigene Enden auch für `b_brunnen`, `b_nebel`, `mine`.
5. Freundschaft: aus dem Andenken eine eigene kleine Geschichte der Person machen.

## Bei Chat B (siehe `docs/ABSTIMMUNG.md`)
6. Kampf (`horde.js`): Bildrate messen. Wetter in Schlachten und bei Lehen-Abgaben.
7. Weltkarte: Beschriftungen auf dem Handy, Mauer und Vorstadt bei KI-Dörfern, fertige gemeinsame Werke zeigen. `reise_ziele()` braucht seit den neuen Orten etwa 1,2 Sekunden.
8. Kapitänsrat, Freibeuter, Falbenbund und Deichbund als Startheimat (Auftakt-Geschichten, Plätze in `welt_plaetze`), eigene Geschichten im Osten.

## Nur Thomas
- Supabase-Dashboard: Schutz vor durchgesickerten Passwörtern einschalten.

## Erledigt
- 01.01.2027 (auf Wunsch von Thomas „alle umsetzen“): Lagerfeuer-Geschichten, Freundschaft in drei Stufen, Briefe beantworten, Pflanzen und Tiere im Fundbuch, gemeinsames Werk, Bewohner für 59 leere Orte, Durchreisende, eigene Enden für vier Geschichten, 162 Nachhall-Texte, Grammatik der Reiche, Ortsbilder nach Jahreszeit, Ausbaustufen sichtbar, Dächer je Handwerk, Langhaus verdeckt weniger, Dorfgeflüster nach Beruf, Infofenster blenden aus, Rechte der Server-Funktionen, Sicherung mit zweitem Versuch, Questprobe mit Minispielen und Rätseln, Figur erstellen kürzer. Betten in Tannhöhe: 41 Bewohner bei 53 Plätzen, erledigt.
- 01.01.2027: Stille Orte mit Fundbuch, Sperrzeit der Sonderorte richtig angezeigt, Grammatik der Reiche, Überschriften bei Neuigkeiten im Ort.
- 31.12.2026: Nachhall (Briefe und Besuche nach Geschichten), Gruß nur einmal je Besuch, Grammatik im ersten Tagebucheintrag.
- 30.12.2026: Wegweiser, „Das erste Feuer“, erster Bau über Nacht, keine doppelten Bitten.
- 30.12.2026: Bauaufträge per Brieftaube an Orte im Reich.
- 30.12.2026: Held klein unten links, selbstausgleichende Schwierigkeit, Dorfgeflüster, Gärten und Teich nach Jahreszeit.
- 30.12.2026: Innen-/Außenring, Vorstadt, Felder, Hausvarianten, Bauplatz nach Lage.
- Leute, die in den Kampf gezogen sind, im Dorf ausblenden und bei `dorf_staerke` abziehen (leeres Dorf ist verwundbar).
