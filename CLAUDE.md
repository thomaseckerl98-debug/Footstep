# Mossheart – Hinweise für Claude (wird beim Arbeiten im Repo automatisch gelesen)

Mossheart ist das Browser-Multiplayer-Spiel von Thomas („Tommi“) und seinen Freunden. Antworte immer **komplett auf Deutsch**, Thomas ist technisch unerfahren: Schritte, die er selbst machen muss, Klick für Klick erklären.

## Zuerst lesen
0. `docs/ABSTIMMUNG.md` – welcher Chat gerade woran arbeitet, reservierte Migrationsnummern und Dateien. Vor dem Anfangen eintragen.
1. `docs/UEBERGABE.md` – wo alles liegt, wie Updates eingespielt werden, Hintergrund-Abläufe.
2. `docs/dezember-erweiterungen.md` – alle Änderungen seit Migration 145, neueste unten.
3. Die neueste Datei in `migrations/` zeigt den aktuellen Stand der Datenbank (nächste Nummer = höchste + 1).

## Feste Regeln
- Niemals den Supabase **service_role/secret Key** oder das **DB-Passwort** verwenden oder erfragen. Keine Passwörter/API-Keys/Tokens im Chat annehmen, nie Geheimnisse committen.
- Edge Functions **`npc-talk` und `quest-weaver` nicht neu ausrollen** (Platzhalter `__FN_TOKEN__`, live läuft die Version mit echtem Token).
- Tabellen `app_private`, `push_konfig`, `sicherung_konfig` nie auslesen oder ausgeben.
- **Kein DELETE/DROP/TRUNCATE** über die Datenbank-Werkzeuge (auch nicht in Rückroll-Tests), **kein UPDATE ohne WHERE**, **kein Force-Push**.
- Testkonten nur nach Rückfrage. Nichts aus bekannten Werken nachbauen. Keine Magie, keine Götter, keine Untoten.
- Nichts erfinden: prüfen oder Wahrscheinlichkeit nennen. Bei Unklarheit fragen, Entscheidungen als Auswahl anbieten.
- Jede Änderung **immer auch am Server und für alle 4 Jahreszeiten** umsetzen (Thomas erwähnt das nicht mehr extra).
- **Zeigen statt beschriften:** Eigenheiten (Kampfweise, Brauch, Stimmung, Wetter) sieht und spürt man im Spiel, sie stehen nicht als Textzeile mit Namen da. Thomas nennt nur Beispiele; die Idee wird immer für das ganze Spiel zu Ende gedacht.
- **Ruhiger Takt:** Neue Meldungen nur über `geschichten_tick()` (höchstens ein Schritt alle fünf Stunden). Leben auf der Karte lieber als Bild in `game/leben.js`.
- **Balance** bei jeder Änderung mitprüfen und mit Zahlen berichten.
- Am Ende **immer visuell prüfen** (Screenshot) und ob es zum Spielstil passt.
- **Selbst nach Fehlern suchen:** Optische und andere Fehler ohne Aufforderung finden und beheben, auch neben der eigentlichen Aufgabe. Jede Woche das ganze Spiel nach `docs/WOCHENPRUEFUNG.md` durchsehen.

## Ablauf je Änderung
Migration per `tools/mNNN.py` (`from m036 import A, patch, parts as _p; _p.clear()`) → Commit → Push → Rückroll-Test (Raw-Datei per `http_get` über Commit-SHA, md5 prüfen, ausführen, `raise exception`) → `apply_migration` → Client-`?v=` hochzählen → Push → Render `trigger_deploy` für `srv-dc03jg2jnfac738scf7g` → Screenshot.

## Übergabe aktuell halten (Pflicht)
Nach jeder Migration: `docs/dezember-erweiterungen.md` ergänzen und in `docs/UEBERGABE.md` die Zeile „Stand: …“ (Datum, Migration, Versionen) aktualisieren. So kann jeder neue Claude-Account allein aus dem Repo weitermachen.

## Selbst ansehen und sparsam arbeiten
- Bilder ohne Anmeldung: `python3 tools/dorfbilder.py spieler|alle|eins <land>` (Ausschnitt `--w --x --y --h`, `--s winter --t nacht`), Gebäude: `python3 tools/baubogen.py`. Mehrere Bilder zu einem Bogen zusammenfassen.
- Vor jedem Commit mit geänderten Spieldateien genau einmal `python3 tools/versionen.py`.
- Proben mit Rückrollen: `tools/proben/`. Nächste Aufgaben: `docs/VERBESSERUNGEN.md`.
- Fahrplan mit Etappen und Zielgruppen: `docs/PLAN_BIS_30_JANUAR.md`. Minispiele testen: `python3 tools/spieltest.py`. Spielansicht mit Figur: `dorfbilder.py spieler --dorf Tannhoehe --held --px 400 --h 860` (Handy).
- Echte Dorf-Layouts stehen in `tools/dorf_layouts.json`; bei Bedarf aus `villages.layout` auffrischen.
