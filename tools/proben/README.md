# Tägliche Proben (alles wird zurückgerollt, niemand merkt etwas)
Über Supabase `execute_sql` ausführen. Jede Datei endet absichtlich mit `raise exception` – die „Fehlermeldung“ ist das Ergebnis.
- `ansichten.sql`: ruft für jeden Spieler alle Ansichten auf. Soll: `Aufrufe N`, danach nichts (sonst FEHLER/LANGSAM-Zeilen).
- `quests.sql`: spielt alle offenen Aushänge 4× mit zufälligen Antworten durch, mit Minispielen und Rätseln. Soll: keine Zeile mit SACKGASSE/ENDLOS. „Du bist gerade beschäftigt“ ist in Ordnung.
Bilder ohne Anmeldung: `python3 tools/dorfbilder.py spieler|alle|eins <land>`, Gebäudekatalog: `python3 tools/baubogen.py`.
Vor jedem Commit mit geänderten Spieldateien genau einmal: `python3 tools/versionen.py`.
- `neuer_spieler.sql`: spielt eine eigene, frische Figur („Probe Wanda“) von der Anmeldung über Gespräche und bis zu drei Geschichten bis zum nächsten Tag. Der Ausdruck zeigt, was ein Neuer wirklich liest. FEHLER und SACKGASSE beheben, den Rest wie ein Spieler lesen.
- `schlacht.sql`: Schlachtaufruf, Nachkommen, Vermummte.
Kurze Ausgabe ohne Quelltext (eine Datei je Aufruf, Commit-SHA einsetzen):
`do $w$ declare b text; begin select content into b from http_get('https://raw.githubusercontent.com/thomaseckerl98-debug/Footstep/<SHA>/tools/proben/<datei>.sql'); begin execute b; exception when others then b := sqlerrm; end; raise exception '%', b; end $w$;`
- `reise_handel.sql`: frische Figur reist, besucht alle Sonderorte, fragt Handel an. Soll: kein FEHLER, kein WIDERSPRUCH.
