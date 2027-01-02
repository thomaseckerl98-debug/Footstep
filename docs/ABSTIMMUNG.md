# Abstimmung zwischen parallelen Chats (vor jeder Arbeit lesen und aktuell halten)
Mehrere Claude-Chats arbeiten gleichzeitig an diesem Repo. Sie können sich nicht direkt schreiben, darum steht hier, wer was macht.

**Wichtig bei neuen Server-Funktionen:** `revoke all ... from public` nimmt auch angemeldeten Spielern das Recht. Danach immer `grant execute on function public.NAME(...) to authenticated;`. So war `wetter_info` seit Migration 200 für alle Spieler gesperrt (behoben mit 204). Prüfen: `python3 tools/rechte.py pruefen > /tmp/r.sql` und ausführen.

**Regeln:** Vor dem Anfangen und vor jedem Push `git pull --rebase`. Migrationsnummer hier eintragen, bevor die Datei entsteht. Dateien, die der andere Chat gerade bearbeitet, nicht anfassen. `tools/versionen.py` erst nach dem Pull. Große Funktionen (`naechster_schritt`, `news_postfach`, `eco_tick`) nur mit `patch(...)` ändern, nie ganz ersetzen. Fertig = Zeile nach unten.

## Gerade in Arbeit
| Chat | Seit | Thema | Migrationen | Dateien |
|---|---|---|---|---|
| A „Verbesserungsliste“ | 01.01. 15:20 | Proben, Anmeldung, Doku | 206 bis 209 | `app.js` (Wegweiser, Fundbuch, Nachhall), `game/gerede.js`, `game/questui.js`, `game/lands.js` (nur `makePlots`), `game/buildings.js`, `game/gebaeude_neu.js` |
| B „Lebendige Welt“ | 01.01. 15:45 | Weltkarte, Länder, Wetter, Geschichten zwischen Orten, Kampfarten | ab 213 | `game/weltkarte.js`, `game/leben.js`, `game/szenen.js`, `game/wetter.js`, `game/welt_*.js`, `game/seewege.js`, `game/horde.js`, heute auch `game/scene.js`, `game/life.js`, `game/aecker.js`, `game/malerisch.js`, `game/malworker.js`, `game/umfassung.js` |

Chat B gehören deshalb auch diese Punkte aus `VERBESSERUNGEN.md`: 8 (Kampf), 9 (Karte auf dem Handy), 11 (KI-Dörfer auf der Karte), Startheimaten und Geschichten für Osten und Inseln, Wetter in Schlachten.

## Fundstücke der Wochenprüfung für Chat B (02.01., nicht angefasst, weil eure Dateien)
- **Großer Hof steht auf der Palisade:** Ein großes Gebäude auf Platz 48 (links außen) ragt in allen Gegenden über die Palisade, der Zaun endet am Haus. Ursache: Platz bei x = -158 (`VS_SEITE_X` in `game/scene.js`), Palisade bei x = -86 (`ringPunkte` in `game/umfassung.js`). Bild: `python3 tools/dorfbilder.py eins hochtal --s herbst --x -240 --y 480 --w 400 --h 260 --px 760`.
- **Kein Wassertor in der Palisade unten:** Der Bach verschwindet davor und kommt dahinter wieder heraus. `p.wasser` in `ringPunkte` kennt nur `LAND.onStream`, nicht `baecheUnten`.
- **Farbsprung am alten Bildrand (y = 540):** Oben ist das Wasser heller als unten, gut zu sehen in Aue.
- Zur Kenntnis: `baecheUnten` führt Bäche jetzt neben den Häusern vorbei und auch Seezuflüsse nach unten. Im gemalten Dorf Tannhöhe liegen dadurch Bach, Steg, Trampelpfade und einige Bäume unterhalb der Mauer anders.

## Erledigt
- 02.01. (Wochenprüfung): Dorfbäche, `game/unten_wege.js`, `game/filler.js`, Regel in `tools/weltpruefung.mjs`.
- 02.01. (Chat B): Keine schwebenden Zeichen mehr auf der Karte, Szenen in `game/szenen.js`. Neue Ereignisse bitte dort als Bild ergänzen.
- 01.01. (Chat B): Gemaltes Dorfbild, nur Dorf 2 (`docs/DORFBILD.md`). In `app.js` eine Zeile in `startGame`-Nähe (`scene.setStil`).
- 212 (Chat B, Wunsch von Thomas): Feld auf Platz 92 ohne Bauplatz, `game/aecker.js`; berührt `game/scene.js`, `game/life.js`, `game/nature.js`. Platznummern ab 90 sind keine Bauplätze.
- 211 (Chat B): Umplanen immer vom aktuellen Punkt. In `app.js` nur `setUnterwegs`, `reiseZiele`, `reisen` berührt (`wegMelden`).
- 204, 205 (Chat A): Rechte aller Server-Funktionen, Pflanzen und Tiere im Fundbuch, gemeinsames Werk (`werke`, `showWerk()`). **Für Chat B:** Fertige Werke (`werke.status = 'fertig'`) könnten auf der Weltkarte stehen; Bilder liefert `werkBild()` in `game/fundbilder.js`.
- 210 (Chat B): Breite Ströme bleiben im Winter offen, Seereisen starten am Fluss, Bäche liegen unter Eis.
- 01.01. (Chat A, auf Wunsch von Thomas): `game/weltkarte.js` nur an drei Zeilen geändert: Das kleine Infofenster blendet nach 10 Sekunden aus (`game/ausblenden.js`, `selbstAus(element)`). Für neue Infofenster bitte ebenso benutzen.
- 203 (Chat A): Geschichten am Feuer, Freundschaft, Briefe beantworten. Ausbaustufen an Gebäuden (`buildingSprite(..., stufe)`), Langhaus verdeckt weniger.
- 202 (Chat A): Bewohner für 59 leere Orte, eigene Enden für vier Brett-Geschichten, 162 neue Nachhall-Texte, Durchreisende, Grammatik der Reiche, zweiter Versuch für die Sicherung. **Neue Orte** bitte gleich mit zwei Leuten anlegen (Muster `tools/m202.py`), **neue Reiche** in `reich_beugen()` ergänzen.
