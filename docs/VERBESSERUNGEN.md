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

## Nur Thomas
- Supabase-Dashboard: Schutz vor durchgesickerten Passwörtern einschalten.

## Erledigt
- 30.12.2026: Bauaufträge per Brieftaube an Orte im Reich.
- 30.12.2026: Held klein unten links, selbstausgleichende Schwierigkeit, Dorfgeflüster, Gärten und Teich nach Jahreszeit.
- 30.12.2026: Innen-/Außenring, Vorstadt, Felder, Hausvarianten, Bauplatz nach Lage.
- Leute, die in den Kampf gezogen sind, im Dorf ausblenden und bei `dorf_staerke` abziehen (leeres Dorf ist verwundbar).
