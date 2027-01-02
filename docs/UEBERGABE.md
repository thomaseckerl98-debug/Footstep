# Mossheart – Übergabe (für jeden neuen Chat oder eine neue Person)

Stand: 02.01.2027 (Wochenprüfung Dorfbäche, Menschen, Lagerfeuer, Freundschaft, Natur, gemeinsames Werk, Rechte) · Migration 212 · gemaltes Dorfbild in Tannhöhe · app.js?v=193 · Parallele Chats: `docs/ABSTIMMUNG.md` · Versionen zählt `tools/versionen.py` · Fahrplan: `docs/PLAN_BIS_30_JANUAR.md` · Aufgaben: `docs/VERBESSERUNGEN.md` · Änderungen: `docs/dezember-erweiterungen.md`

Dieses Dokument reicht, um ohne Vorwissen am Spiel weiterzuarbeiten. Ausführliche Regeln je Bereich stehen in den Projekt-Dokumenten des Claude-Projekts „Mossheart“ (`claude/mossheart-*.md`). Bei Widerspruch gilt der Code.

## 1. Was Mossheart ist
Browser-Multiplayer-Spiel für Tommi (Thomas) und Freunde (Steff, Maycer/Moritz, Karoc u. a.): Pen-&-Paper-Abenteuer, Pixelart, Dorf baut sich selbst in Echtzeit aus, Weltkarte mit KI-Reichen, Kriegen, Handel, Lehen und eigenen Reichen. Kämpfe als Horde-Actionspiel (Vampire-Survivors-artig). Keine laufenden Kosten.

## 2. Wo alles liegt
| Teil | Ort |
|---|---|
| Spiel (live) | https://mossheart.onrender.com (Ersatz: GitHub Pages https://thomaseckerl98-debug.github.io/Footstep/) |
| Quellcode | GitHub `thomaseckerl98-debug/Footstep`, Branch `main`, öffentlich, kein Build-Schritt |
| Hosting | Render, Static Site `mossheart` (srv-dc03jg2jnfac738scf7g), Workspace tea-dc03gvh7lnhs739j93o0 |
| Datenbank & Logik | Supabase (Gratis-Tarif), Projekt `jmybnbmfkbgnzrxbijrv`, Region EU |
| KI-Texte | Google Gemini (Gratis-Kontingent) über Supabase Edge Functions `npc-talk` und `quest-weaver` |
| Push-Nachrichten | Edge Function `push-senden` |
| Sicherung | täglich 02:30 Schnappschuss in der Datenbank (`backup.take_snapshot`), 03:15 Kopie nach pCloud (`sicherung_extern`) |

Fast die ganze Spiellogik steckt in Postgres-Funktionen (gut 600). Der Browser ruft sie per `db.rpc(...)` auf. Spieler können nichts direkt in Tabellen schreiben.

## 3. Geheimnisse – nie ins Repo, nie in den Chat
- Supabase `service_role`/`secret` Key und Datenbank-Passwort: werden nie gebraucht und nie verwendet.
- `GEMINI_API_KEY`: Secret in Supabase (Edge Functions → Secrets), vom Nutzer selbst eingetragen.
- Funktions-Token der Edge Functions: liegt in `app_private.fn_token`. Im Repo steht `__FN_TOKEN__`; beim Deploy einer Edge Function wird es durch den echten Wert ersetzt (oder per Secret `MOSSHEART_FN_TOKEN`). **Wer eine Edge Function neu deployt, ohne das zu beachten, legt Gespräche und KI-Quests lahm.**
- Öffentlich und harmlos: `config.js` (Projekt-URL, publishable Key, öffentlicher VAPID-Schlüssel).

## 4. So wird ein Update eingespielt
1. **Datenbank:** neue Datei `migrations/NNN_name.sql` (fortlaufend, zuletzt 164).
   - Bestehende Funktionen werden nicht von Hand neu geschrieben, sondern gepatcht: `pg_get_functiondef` lesen, Text ersetzen, `execute` (Hilfsfunktion `patch()` in `tools/m036.py`; Beispiele `tools/m126.py` ff.). Ein Patch bricht ab, wenn der Zieltext fehlt.
   - Erst im Rückroll-Test prüfen: Datei committen und pushen, im SQL `http_get` auf die Raw-Datei mit festem Commit-SHA, md5 vergleichen, `execute`, prüfen, am Ende `raise exception` (alles wird zurückgerollt). Dann dasselbe ohne `raise` per `apply_migration`.
   - Spieler-Sicht testen mit `set_config('request.jwt.claims', ...)` und `request.jwt.claim.sub` (Tommi: 8adc8132-d453-4265-b29b-1598cc4cd295, Dorf 2 Tannhöhe, Ort `v2`).
2. **Browser-Code:** Dateien ändern, **Cache-Version hochzählen**: In `index.html` `app.js?v=` und `style.css?v=`; ändert sich ein Modul unter `game/`, dessen `?v=` in **jedem** importierenden Modul erhöhen (Kette bis app.js). `core.js?v=1` nie ändern.
3. `git push` auf `main`, danach Render „Deploy“ auslösen (der Push allein deployt nicht zuverlässig). Nach ~2 Minuten live.
4. Optisch prüfen: lokaler Test mit Fake-Supabase (`/home/claude/tools/browser_test.mjs`, Mocks über `INIT=…`), Screenshot ansehen.

## 5. Regeln für die Arbeit (vom Nutzer festgelegt)
- Immer auf Deutsch antworten. Entscheidungen als Auswahl (AskUserQuestion) anbieten, nicht als Freitext.
- Nichts erfinden: Fakten prüfen oder eine Wahrscheinlichkeit nennen. Bei Unklarheit fragen.
- Keine DELETE/DROP/TRUNCATE über die Datenbank-Werkzeuge (auch nicht in Rückroll-Tests), kein UPDATE ohne WHERE, kein Force-Push, keine Test-Konten ohne Nachfrage, keine fremden Marken/Figuren nachbauen.
- Am Ende jeder Umsetzung mit Screenshot prüfen und ehrlich sagen, was nicht geprüft werden konnte.
- PL/pgSQL-Falle: In einer `if`-Bedingung kein `case … then …` (der Parser beendet die Bedingung am ersten `then`). Textliterale beim Anhängen an `text[]` mit `::text` casten. Tabellen-Aliase nicht wie Schleifenvariablen nennen.

## 6. Hintergrund-Abläufe (pg_cron)
| Job | Takt | Was |
|---|---|---|
| mossheart-dorf | stündlich :07 | `eco_tick_all` – Wirtschaft aller Spielerdörfer |
| mossheart-amt | stündlich :17 | `amt_tick_all` → Schlachten, Kriege, Reiche, Herrscher, Handel, Nebendörfer, Gilden, Ämter |
| mossheart-welt | alle 3 Std. :41 | `welt_tick` – KI-Orte, Fehden, Handelszüge, `ki_doerfer_leben` (Vorhaben, Alltag, Schutzsuche) |
| mossheart-reich-einladung | alle 15 Min. | Einladungen, Missionen, tägliche Reichsvorteile, KI-Überwachung |
| mossheart-schlacht-reise | alle 5 Min. | automatische Anreise zu Schlachten, fällige Schlachtentscheidungen |
| mossheart-baustelle | alle 10 Min. | `baustelle_tick` – Mitarbeit auf der Baustelle alle 30 Min. gutschreiben |
| weitere | 1–10 Min. | Anwerbung, Gilde, Handel, Hilfe, Hochzeit, Push |
| mossheart-wege | täglich 03:53 | `wege_tick` – Wege entstehen, werden ausgebaut oder wachsen zu |
| Sicherung | 02:30 / 03:15 | Schnappschuss und pCloud |

Fehler aus den Abläufen landen in `tick_fehler` (30 Tage). `ki_status()` zeigt Gemini-Nutzung und -Probleme; bei Sperre oder 3+ Fehlern am Tag bekommt Tommi einen Hinweis.

## 7. Spielbereiche (Kurzüberblick, Details in den Projekt-Dokumenten)
- **Dorf:** Wirtschaft (`eco_rates`, `eco_tick`), Bauliste, Siedlungsstufen, Ämter/Dorfmeister, Gäste und Aushang, Beschäftigungen („Üben“, inkl. Baustelle).
- **Abenteuer:** Quests als Szenengraph (`quest_templates`), Brett- und Hauptquests, KI-Quests über `quest-weaver`, Minispiele, Kämpfe (`game/horde.js`).
- **Figuren:** jede einmal in der Welt, Beziehungen pro Spieler, Gespräche über `npc-talk` mit Spielleiter-Prüfung.
- **Weltkarte:** `welt_karte()`, Reisen (`reise_start`, Umplanen unterwegs, Rastrecht, Pferde), alle Orte bereisbar.
- **Krieg:** Belagerungen und Feldschlachten (`schlachten`, `sch_faktoren`, `sch_chance`), Kriege der KI-Reiche (`welt_kriege`), Militärgebäude, Reiterei, Rammbock.
- **Reiche:** KI-Herrscher mit Wesen, eigenes Reich gründen, Orte einladen (Geschenke, Missionen), Lehen, Reichsvorteile.
- **Gilde:** Aufträge, Schatten-Modus, Gildenbrett.

## 8. Wenn das Claude-Abo endet
Das Spiel läuft weiter: Render, Supabase und Gemini sind kostenlos und brauchen niemanden. Zu beachten:
- **Supabase pausiert Gratis-Projekte nach etwa 7 Tagen ohne Aktivität.** Solange jemand spielt, passiert das nicht. Sonst im Supabase-Dashboard „Restore“ klicken.
- Weiterentwickeln geht mit jedem Claude-Konto (oder einem anderen Werkzeug): Repo klonen, dieses Dokument lesen, Supabase- und Render-Zugang verbinden.
- Gemini-Gratiskontingent: Wird es knapp, nutzt das Spiel Ersatztexte; nichts geht kaputt.

## 9. Wichtige Zahlen zum Nachschlagen
- Reisezeit: `reise_minuten` = effektive Entfernung über Straßen/Fähren/querfeldein (`welt_reisezeit`) / 4000 × 240 Min.; Heimwege halb; Pferdestall ×2, mit Pferdeknecht ×2,5; Rastrecht im eigenen Reich −20 %.
- Belagerung: 12 Std. Vorbereitung (mit Rammbock 18), Entscheidung spätestens 12 Std. nach dem ersten Kampf.
- Krieg endet bei 3 Siegen, nach der 5. Schlacht oder nach 14 Tagen.
- Siegchance: Stärke beider Seiten plus Faktoren in Prozentpunkten (`sch_faktoren`), begrenzt auf 10–90 %.
- Reich-Einladung: Abwägung ab 25 Punkten; Überzeugung zählt höchstens 40.
- Lehen: bis etwa 100 Min. Fußweg (Nachbarn bis 42 Min. bevorzugt), gleiches Reich oder frei, höchstens 3.
