# Abstimmung zwischen parallelen Chats (vor jeder Arbeit lesen und aktuell halten)
Mehrere Claude-Chats arbeiten gleichzeitig an diesem Repo. Sie können sich nicht direkt schreiben, darum steht hier, wer was macht.

**Regeln:** Vor dem Anfangen und vor jedem Push `git pull --rebase`. Migrationsnummer hier eintragen, bevor die Datei entsteht. Dateien, die der andere Chat gerade bearbeitet, nicht anfassen. `tools/versionen.py` erst nach dem Pull. Große Funktionen (`naechster_schritt`, `news_postfach`, `eco_tick`) nur mit `patch(...)` ändern, nie ganz ersetzen. Fertig = Zeile nach unten.

## Gerade in Arbeit
| Chat | Seit | Thema | Migrationen | Dateien |
|---|---|---|---|---|
| A „Verbesserungsliste“ | 01.01. 15:20 | Lagerfeuer, Freundschaft, Briefe beantworten, Dorfgeflüster; danach Langhaus-Lage, Ausbaustufen, Dächer, Naturfunde, gemeinsames Werk, Sicherheit | 203 bis 209 | `app.js` (Wegweiser, Fundbuch, Nachhall), `game/gerede.js`, `game/questui.js`, `game/lands.js` (nur `makePlots`), `game/buildings.js`, `game/gebaeude_neu.js` |
| B „Lebendige Welt“ | 01.01. 15:45 | Weltkarte, Länder, Wetter, Geschichten zwischen Orten, Kampfarten | ab 211 | `game/weltkarte.js`, `game/leben.js`, `game/wetter.js`, `game/welt_*.js`, `game/seewege.js`, `game/horde.js` |

Chat B gehören deshalb auch diese Punkte aus `VERBESSERUNGEN.md`: 8 (Kampf), 9 (Karte auf dem Handy), 11 (KI-Dörfer auf der Karte), Startheimaten und Geschichten für Osten und Inseln, Wetter in Schlachten.

## Erledigt
- 210 (Chat B): Breite Ströme bleiben im Winter offen, Seereisen starten am Fluss, Bäche liegen unter Eis.
- 01.01. (Chat A, auf Wunsch von Thomas): `game/weltkarte.js` nur an drei Zeilen geändert: Das kleine Infofenster blendet nach 10 Sekunden aus (`game/ausblenden.js`, `selbstAus(element)`). Für neue Infofenster bitte ebenso benutzen.
- 203 (Chat A): Geschichten am Feuer, Freundschaft, Briefe beantworten. Ausbaustufen an Gebäuden (`buildingSprite(..., stufe)`), Langhaus verdeckt weniger.
- 202 (Chat A): Bewohner für 59 leere Orte, eigene Enden für vier Brett-Geschichten, 162 neue Nachhall-Texte, Durchreisende, Grammatik der Reiche, zweiter Versuch für die Sicherung. **Neue Orte** bitte gleich mit zwei Leuten anlegen (Muster `tools/m202.py`), **neue Reiche** in `reich_beugen()` ergänzen.
