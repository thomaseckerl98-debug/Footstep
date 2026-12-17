# Plan: Verborgenes Logbuch und wöchentliche Echo-Quest (gebaut als Migration 169 am 17.12.2026, siehe dezember-erweiterungen.md)

Wunsch von Thomas: Für jeden Spieler ein für ihn unsichtbares Logbuch aller Taten (Menschen, Orte, Tiere, Politik, er selbst, Zeitvertreib). Einmal pro Woche kommt eine Quest, die normal wirkt, aber auf einen Eintrag daraus eingeht, damit man spürt: Meine Taten haben Folgen.

## Entscheidungen (von Thomas gewählt)
- **Schreiber:** KI schreibt die Quest; scheitert sie, kommt eine handgeschriebene Vorlage mit den Namen und Orten des Spielers.
- **Ort:** als normaler Aushang am Quest-Brett (Schwierigkeit Mittel), nichts verrät, dass sie besonders ist.
- **Bezug:** natürlich. Figuren dürfen auf damals anspielen („Du bist doch der, der …“), die Quest ist nie als Rückblick gekennzeichnet.
- **Wenig Taten:** erst ab etwa 5 Einträgen mit Gewicht ≥ 2 (Stand 17.12.: nur Tommi klar darüber, Emmi/BootyTickler knapp).

## Bauplan (Migration 169)
1. **Tabelle `spieler_logbuch`** (RLS an, keine Policy → Spieler sehen nichts): player_id, at, bereich (menschen/orte/tiere/politik/selbst/zeitvertreib/kampf/handel), art, quelle + quelle_id (unique je Spieler), npc_id, ort, tier, wertung (−2…+2), gewicht (1–5), text, daten, echo_at.
2. **`logbuch_sammeln(p_seit)`**, cron alle 20 Min. (Fenster 2 Std.), einmal rückwirkend komplett. Quellen:
   - `chronicle` (Gewicht 4; NPC über die Quest, die zur selben Zeit endete, oder Namenssuche; Ort über Namen aus `welt_orte`; Tier über Wortliste: Hund, Wolf, Ziege, Schaf, Pferd, Kauz, Fuchs, Hirsch, Bär, Eber, Rabe, Krähe, Katze, Kuh …, Wortgrenzen `\m…\M`, damit „Rabenfels“ nicht als Rabe zählt). Wertung aus dem Schlüssel (`_gut`, `_gerettet`, `_frieden` positiv; `_flut`, `_tot` negativ) und Wörtern.
   - `quest_runs` fertig (Gewicht 2, Rollen, letzte Entscheidungen aus `flags.wege`).
   - `npc_memories`: Art `ki` (Gewicht 3), sonst nur bei |sympathy_delta| ≥ 3.
   - `npc_relations.lebensretter` (Gewicht 5), `welt_taten` mit player_id (Politik/Kampf/Handel/Orte), `dorf_taten`, `schlacht_teilnehmer`+`schlachten`, `lehen_anliegen` (vom Spieler entschieden), Beruf (`profiles.beruf`), `hochzeiten`.
   - `beschaeftigung` zusammengefasst: Schwellen 3/10/25/50 je Tätigkeit („geht oft Holz schlagen“).
3. **Tabelle `logbuch_echo`** (player_id, woche, eintrag_id, weg ki/vorlage, status ki_offen/ki_schreibt/angeboten/gespielt/ohne, tid, angebot_id), eine je Woche. Fälliger Tag je Spieler und Woche Mo–Do (Hash), damit es nicht immer montags kommt.
4. **Auswahl:** Einträge 2–90 Tage alt, noch nie benutzt, NPC lebt; Punkte = Gewicht×2 + |Wertung|×1,5 + jüngere Einträge bevorzugt + Zufall; Abzug, wenn Bereich oder Figur in den letzten Echos schon vorkamen.
5. **KI-Weg ohne Neu-Ausrollen von `quest-weaver`:** Die Datenbank gibt den Rahmen vor.
   - `quest_board` ruft am Ende `echo_tick(uid)` auf und liefert ein unauffälliges Feld `nachladen`; der Client ruft dann still `quest-weaver` mit `{nachschub:true}` auf und zeichnet das Brett neu.
   - `quest_nachschub_context` liefert bei offenem Echo einen eigenen Kontext: thema = Aufhänger in Spielsprache (wird Szene „anreise“ und Brett-Text, ≤ 400 Zeichen), Hintergrund mit Eintrag und verwandten Einträgen wird an `dorf` angehängt, die erinnerte Figur steht in `bewohner` (damit die KI sie als Rolle A nehmen kann). Entwurf mit `def = {"echo": true}`.
   - `quest_nachschub_bedarf`: Echo-Entwürfe bei `schreibt` und `heute` nicht mitzählen (sonst verrät der Hinweis „Eine neue Geschichte wird geschrieben“ das Echo).
   - `quest_nachschub_install`: Echo → art `brett`, schwierigkeit 2, Angebot in Slot `mittel2` mit den Rollen (die erinnerte Figur darf aus einem anderen Ort sein).
   - `quest_nachschub_fail` oder nach 15 Min. ohne Ergebnis: Ersatz-Vorlage.
   - `quest_board`-Zufallsauswahl: Vorlagen mit `def ? 'echo'` ausschließen.
6. **Ersatz-Vorlagen** (`quests/echo.py`, mit `qlib.pruefe`), Rollen kommen aus dem Logbuch: A = erinnerte Figur, B = jemand aus dem Dorf, Scheinrollen ohne id (`O` Ort, `T`/`TA` Tier im 1./4. Fall). Sieben Stück: Menschen gut, Menschen schlecht, Tiere, Orte, Politik/Lehen, Kampf, Zeitvertreib. Optional neuer Folgen-Schlüssel `ort_wert` (z. B. Unruhe −2 im eigenen Lehen) in `q_apply`.
7. Client (`app.js`): im Brett-Laden `b.nachladen` → stiller Aufruf, danach Brett neu zeichnen, kein Toast.

## Beobachtung am 17.12.
Ein KI-Entwurf (`n_909c7c606bb2`, 20:05 Uhr) hing im Zustand `entwurf`, ohne Eintrag in `ki_protokoll`. Darum ist die 15-Minuten-Ersatzregel wichtig.
