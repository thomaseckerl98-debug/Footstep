# Verbesserungsliste (täglicher Lauf, bis 30.01.2027)
Reihenfolge und Ziele: `docs/PLAN_BIS_30_JANUAR.md` (aktuelle Etappe zuerst). Pro Lauf EIN Punkt, fertig mit Bild und Probe. Erledigtes nach unten mit Datum. Große neue Spielsysteme nur vorschlagen.

## Offen
1. Langhaus (Platz 1) verdeckt in kleinen Dörfern das Wohnhaus dahinter (Heidrun, Nebelfjord): in `makePlots` seitlich versetzen, Nummern behalten, alle 16 Gegenden prüfen.
2. Ausbaustufen sichtbar machen: Gebäude ab Stufe 3 und 5 mit Anbau, Steinsockel, Wimpel (heute sehen alle Stufen gleich aus).
3. Durchreisende mit gebrauchten Berufen: ist kein freier NPC mit dem Beruf da, einen passenden erzeugen (höchstens 1 je Dorf und Woche, Balance prüfen).
4. Schwelle 50 % der Gästeliste nach echten Zahlen bewerten.
5. Mehr Betten durch Gesinde-/Steinhaus in der Vorstadt für große Dörfer (Tannhöhe: 41 Bewohner bei 45 Betten).
6. Lange Zeit unspezifische Dächer bei Werkstätten: Zimmerei, Seilerei, Tischlerei stärker unterscheiden.
7. Minispiele und Rätsel in `tools/proben/quests.sql` mitspielen.
8. Kampf (`horde.js`): Probe mit `kampftest2.html`, Bilder pro Welle prüfen, Bildrate messen.
9. Weltkarte: Übersicht auf dem Handy, Beschriftungen überlappen?
10. Sicherheit: SECURITY-DEFINER-Funktionen, die der Client nicht braucht, für `anon` sperren – in kleinen Gruppen, danach `ansichten.sql`.
11. Dörfer der KI: Mauer und Vorstadt auch auf der Weltkarte erkennbar.

12. Dorfgeflüster (`game/gerede.js`): mehr Sätze, Beruf und Charakter der Figur einbeziehen, Nachbarn mit Namen ansprechen.
13. Schwierigkeitswerte (`spiel_koennen`) sonntags ansehen: Siegquote je Spielart sollte bei 55–75 % liegen; Ausreißer in der Grundschwierigkeit anpassen.

## Aus dem täglichen Spielen (Spieltagebuch: `docs/SPIELTAGEBUCH.md`)
14. Nachhall ausbauen: Texte für weitere Geschichten in `nachhall_texte` (noch ohne: g_siegel, g_moor, g_prediger, g_rutger, die übrigen Brett-Aufträge, Orts-Geschichten; KI-Geschichten könnten ihren Nachhall beim Schreiben gleich mitliefern).
15. Anmeldung und Figur erstellen: Klicks zählen, Texte kürzen; `tools/appbild.py` dafür erweitern.
16. Nach einer Woche mit `quest_runs` und `profiles.zuletzt_da` messen, ob mehr Leute über die erste Geschichte hinauskommen.
17. 14 Orte ohne einen einzigen Bewohner (Traubenhang, Eisgrund, Butterau, Brandenstein …): je zwei bis drei Leute mit Namen ansiedeln.
18. `b_brand` und `b_hohlweg`: eigene Enden je Entscheidung, danach passender Nachhall.
19. Ortsbilder (`ortBildCanvas`) zeigen immer grüne Wiese: nach Jahreszeit färben.
20. „Salzbund … brechen ein“, „Stämme … will“: Einzahl und Mehrzahl in Kriegsmeldungen (`krieg_schlacht`).

## Gründe wiederzukommen (echt, ohne Druck; Reihenfolge = Vorschlag)
Regel: Vorfreude statt Verlustangst. Keine Serien, die reißen, keine Strafe fürs Wegbleiben, keine Glücksspiel-Kisten, keine künstliche Verknappung, höchstens die Benachrichtigungen, die der Spieler will.
A. **Lagerfeuer am Abend:** Ein Bewohner erzählt seine Lebensgeschichte in kurzen Kapiteln, eins je Tag, an spannender Stelle offen. Wer fehlt, hört später weiter.
B. **Nachhall:** erledigt am 31.12. für 51 Enden. Idee dazu: auf einen Brief mit einem Satz antworten können, und Tage später kommt noch einer.
C. **Freundschaft öffnet Türen:** Ab bestimmten Beziehungsstufen ein persönliches Geheimnis, ein Erbstück oder eine eigene kleine Quest dieser Person.
D. **Fundbuch:** Anfang erledigt am 01.01. (20 stille Orte, 40 Funde). Weiter: Pflanzen, Tiere und Fische je Gegend, mit Zeichnung.
E. **Gemeinsames Werk der Freunde:** Eine Brücke oder Kapelle auf der Weltkarte, an der alle Spieler mitbauen, mit Namen auf einer Tafel.

## Nur Thomas
- Supabase-Dashboard: Schutz vor durchgesickerten Passwörtern einschalten.

## Erledigt
- 01.01.2027: Stille Orte mit Fundbuch, Sperrzeit der Sonderorte richtig angezeigt, Grammatik der Reiche, Überschriften bei Neuigkeiten im Ort.
- 31.12.2026: Nachhall (Briefe und Besuche nach Geschichten), Gruß nur einmal je Besuch, Grammatik im ersten Tagebucheintrag.
- 30.12.2026: Wegweiser, „Das erste Feuer“, erster Bau über Nacht, keine doppelten Bitten.
- 30.12.2026: Bauaufträge per Brieftaube an Orte im Reich.
- 30.12.2026: Held klein unten links, selbstausgleichende Schwierigkeit, Dorfgeflüster, Gärten und Teich nach Jahreszeit.
- 30.12.2026: Innen-/Außenring, Vorstadt, Felder, Hausvarianten, Bauplatz nach Lage.
- Leute, die in den Kampf gezogen sind, im Dorf ausblenden und bei `dorf_staerke` abziehen (leeres Dorf ist verwundbar).

- [ ] Kapitänsrat und Freibeuter als Startheimat (wie Falbenbund/Deichbund, Landschaft `insel`)
- [ ] Falbenbund und Deichbund als Startheimat: je eine Auftakt-Geschichte (`auftakt_falbenbund`, `auftakt_deichbund`) und Plätze in `welt_plaetze` (Vorschläge rechnet `tools/orte_osten.mjs` aus).
- [ ] Eigene Geschichten im Osten: Der Große Ritt zum Mitreiten, eine Sturmnacht am Deich.
- [ ] Wetter in Schlachten (Regen und Sturm schwächen Bogenschützen) und bei Lehen-Abgaben
