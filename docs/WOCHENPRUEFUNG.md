# Wochenprüfung (ganzes Spiel auf Fehler)
Wunsch von Thomas (01.01.2027): optische Fehler regelmäßig selbst finden und beheben, das ganze Spiel wöchentlich untersuchen. Läuft samstags nachts als geplante Aufgabe.

Anlass war eine Flussmündung, die vor dem Meer aufhörte. Solche Fehler sieht man nur, wenn man **nah herangeht und auf Übergänge achtet**: Wo endet etwas? Wo stößt etwas aneinander? Steht etwas in der Luft oder im Wasser? Gibt es harte Kanten, Lücken, Quadrate?

## Jede Woche
1. **Weltkarte, automatisch:** `node tools/weltpruefung.mjs` (Mündungen, Lücken, Knicke, Orte im Wasser, Boote über Land, Dorfbäche unter Häusern oder mit losem Ende). Neue Fehlerarten dort als Regel ergänzen, damit sie nie wiederkommen.
2. **Spielproben:** `tools/proben/*.sql` nach `tools/proben/README.md` (rollen sich zurück), neue Zeilen in `tick_fehler`, Fehler in den Supabase-Logs.
3. **Kämpfe und Minispiele:** `python3 tools/kampftest.py werte 4`, `python3 tools/spieltest.py`.

## Jede Woche: Schwebendes, Lichter, Tempo (Thomas, 02.01.2027)
- **Nichts hängt in der Luft.** Keine Briefe, Zeichen, Funken oder kreisenden Punkte über Orten. Was los ist, steht als kleine Szene am Boden (`game/szenen.js`). Ausnahmen: gekreuzte Schwerter bei Schlachten und Fehden, Brieftauben, Vögel, Rauch.
- **Lichter gehören zu etwas:** Fenster (`bilder.get(id).fenster`), Turm (`.turm`), Fackel in einer Hand, Feuer am Boden. Auch auf Schnee und bei Nacht ansehen.
- **Tempo:** Was läuft, reitet oder rudert, nutzt `GANG`, `RITT`, `RUDER` in `game/leben.js` (Reisende: etwa 20 Schritte je Minute). Zwei Bilder im Abstand von 10 Sekunden vergleichen.
- Bilder: `python3 tools/kartenbild.py winter sz0,sz1,wache,kammwacht,salzwacht,raben leben szenen h=21`, ebenso Sommer mit `h=11` (`sz0` bis `sz23` = jede Szene einmal).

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
- 02.01.2027 (Hinweis von Thomas): Karte bei Tag und Nacht. Behoben: schwebender Brief, kreisende Punkte bei Festen und Bauten, Überfall-, Trauer- und Sturmzeichen, Nachtwache (neben der Straße, rund 20-mal zu schnell), Stadtlichter neben den Häusern, Turmfeuer neben Rabenfels, Lichtstrahl ohne Leuchtturm in Salzwacht, zu schnelle Reiter, Kähne, Laternen. Dazu Wolken und Nebel aus der Nähe weich statt stufig.
- 02.01.2027 (KW 53, Viertel 1 Dörfer, Frühling und Herbst, 16 Gegenden): Weltprüfung, Kampf- und Minispieltest sowie alle sechs Proben ohne Fehler, in `tick_fehler` nichts aus den letzten 7 Tagen. Behoben (`game/unten_wege.js`, `game/filler.js`): Bäche liefen in 11 Gegenden unter Häusern der Vorstadt durch; in Seeufer, Flussstadt, Hafen und Seestadt hörte der Bach mitten in der Wiese auf; schräge Stücke waren zu dünn. Neue Regel dazu in `tools/weltpruefung.mjs`. Offen: Punkte für Chat B in `ABSTIMMUNG.md`; `dorf_rangliste` 1,0 s und `gilde_brett` 0,8 s (einmal gemessen). Supabase-Logs der letzten 24 Stunden: `welt_karte` einmal abgebrochen (01.01., 14:49 UTC, Zeitüberschreitung; lief in der Probe danach unauffällig), `wetter_info` gesperrt bis 14:46 UTC (behoben mit 204). Nicht geprüft: ältere Logs, `tools/proben/strecke.mjs`, echte Anmeldung im Browser.
