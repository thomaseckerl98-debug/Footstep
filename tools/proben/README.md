# Tägliche Proben (alles wird zurückgerollt, niemand merkt etwas)
Über Supabase `execute_sql` ausführen. Jede Datei endet absichtlich mit `raise exception` – die „Fehlermeldung“ ist das Ergebnis.
- `ansichten.sql`: ruft für jeden Spieler alle Ansichten auf. Soll: `Aufrufe N`, danach nichts (sonst FEHLER/LANGSAM-Zeilen).
- `quests.sql`: spielt alle offenen Aushänge 4× mit zufälligen Antworten durch. Soll: keine Zeile mit SACKGASSE/ENDLOS. „Du bist gerade beschäftigt“ ist in Ordnung.
Bilder ohne Anmeldung: `python3 tools/dorfbilder.py spieler|alle|eins <land>`, Gebäudekatalog: `python3 tools/baubogen.py`.
Vor jedem Commit mit geänderten Spieldateien genau einmal: `python3 tools/versionen.py`.
