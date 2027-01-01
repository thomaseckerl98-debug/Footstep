# Wochenprüfung (ganzes Spiel auf Fehler)
Wunsch von Thomas (01.01.2027): optische Fehler regelmäßig selbst finden und beheben, das ganze Spiel wöchentlich untersuchen. Läuft samstags nachts als geplante Aufgabe.

Anlass war eine Flussmündung, die vor dem Meer aufhörte. Solche Fehler sieht man nur, wenn man **nah herangeht und auf Übergänge achtet**: Wo endet etwas? Wo stößt etwas aneinander? Steht etwas in der Luft oder im Wasser? Gibt es harte Kanten, Lücken, Quadrate?

## Jede Woche
1. **Weltkarte, automatisch:** `node tools/weltpruefung.mjs` (Mündungen, Lücken, Knicke, Orte im Wasser, Boote über Land). Neue Fehlerarten dort als Regel ergänzen, damit sie nie wiederkommen.
2. **Spielproben:** `tools/proben/*.sql` nach `tools/proben/README.md` (rollen sich zurück), neue Zeilen in `tick_fehler`, Fehler in den Supabase-Logs.
3. **Kämpfe und Minispiele:** `python3 tools/kampftest.py werte 4`, `python3 tools/spieltest.py`.

## Jede Woche ein Viertel ansehen (Kalenderwoche modulo 4), nah und fern
- **0 Weltkarte:** `node tools/gelaendebild.mjs <jz> /tmp/a.ppm "x,y" …` für Küsten, Flüsse, Gebirge, Moor, Inseln; `python3 tools/kartenbild.py <jz> ganz,reise,sonnhafen,falben,wehrhaven,moor,raben`; Straßen, Brücken, Ortsbilder, Beschriftung, Nacht.
- **1 Dörfer:** `python3 tools/dorfbilder.py alle --bogen` (16 Gegenden), echte Dörfer mit frischem Layout; Zäune, Mauern, Tore, Wege, Brücken, Schatten.
- **2 Gebäude, Figuren, Kämpfe:** `python3 tools/baubogen.py` mit Ausbaustufen, `python3 tools/kampftest.py bilder`, Fundbilder, Figuren in allen Richtungen.
- **3 Fenster und Handy:** `python3 tools/appbild.py` (PC und Handy), Karte mit `handy`, Wetterfenster, lange Texte, abgeschnittene Knöpfe, Rechtschreibung.

Die Jahreszeit wechselt mit: gerade Wochen Winter und Sommer, ungerade Frühling und Herbst.

## Danach
Gefundenes beheben, Ergebnis unten eintragen (Datum, geprüft, gefunden, behoben, offen).

## Protokoll
- 01.01.2027: Flüsse und Küste. Behoben: sechs Mündungen, trockene Lücken in Rotbach, Klarbach, Ginsterbach, Haken am Klarbach, Eisquadrate an Einmündungen, harte Schaumkante, harte Schattenkanten an Flüssen und Küste.
