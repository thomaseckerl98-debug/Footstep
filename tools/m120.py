# Erzeugt migrations/120_questorte_reich.sql – Entscheidungen 09.12.2026:
#  Questorte (art 'sonder') lassen sich ins Reich einladen; jeder bringt +15 Macht, Aufträge dort +1 Ruhm.
#  Erledigte Aufträge in einem Ort zählen bei der Abwägung (+6 je Auftrag, höchstens +24);
#  ab drei erledigten Aufträgen entscheidet ein Questort sofort („man kennt dich hier“).
#  Kurzname der Spielerreiche ohne Artikel; „Bund der welligen Geselligen“ heißt auf der Karte „Wellige Geselligen“.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '120_questorte_reich.sql'
_p.clear()
_p.append(r'''create or replace function reich_kurz(p_name text) returns text language sql immutable set search_path = public as $$
  select coalesce(nullif(array_to_string((regexp_split_to_array(regexp_replace(regexp_replace(btrim(p_name),
    '^(Königreich|Reich|Grafschaft|Mark|Bund|Herzogtum|Fürstentum|Freistaat|Stämme|Stamm|Rat|Orden)\s+', '', 'i'),
    '^((der|die|das|des|den|dem|von|vom|zu|zur|zum|am|im)\s+)+', '', 'i'), '\s+'))[1:2], ' '), ''), p_name); $$;
update welt_reiche set kurz = 'Wellige Geselligen' where id = 'r_f2c706b2';

-- Wie viele Aufträge ein Spieler in einem Ort schon erledigt hat
-- Abenteuer, die zu einem Ort gehören (Fundort, Startort oder Quest-ID endet auf _<ort>, z. B. e_wrack), plus Taten dort (Wochen-Aktionen)
create or replace function ort_auftraege_erledigt(p_uid uuid, p_ort text) returns integer language sql stable security definer set search_path = public as $$
  select ((select count(*) from quest_runs q join quest_templates t on t.id = q.quest_id
            where q.player_id = p_uid and q.status = 'fertig' and (t.fundort = p_ort or q.flags->>'start_ort' = p_ort or t.id ~ ('_' || p_ort || '$')))
        + (select count(*) from sonder_nutzung n where n.player_id = p_uid and n.ort = p_ort))::int; $$;

-- Macht eines Reichs: Orte mit Bewohnern wie bisher, jeder Questort +15
create or replace function reich_macht(p_reich text) returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(sum(case when art = 'sonder' then 15 else einwohner + 30 end), 0) from welt_orte where reich = p_reich; $$;''')
patch('reich_uebernehmen(text,text,text,boolean)', [("split_part(regexp_replace(p_name, '^(Königreich|Reich|Grafschaft|Mark|Bund|Herzogtum|Fürstentum)\\s+', '', 'i'), ' ', 1)", "reich_kurz(p_name)")])
patch('reich_einladung_info(text)', [
  ("  elsif o.art not in ('dorf', 'kloster') then grund := 'Städte und Burgen lassen sich nicht einladen – höchstens erobern.';",
   "  elsif o.art not in ('dorf', 'kloster', 'sonder') then grund := 'Städte und Burgen lassen sich nicht einladen – höchstens erobern.';"),
  ("    'abwaegung', ab, 'hier', spieler_ort_jetzt(uid) = p_ort,",
   "    'abwaegung', ab, 'hier', spieler_ort_jetzt(uid) = p_ort, 'questort', o.art = 'sonder', 'erledigt', ort_auftraege_erledigt(uid, p_ort), 'vertraut', o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3,")])
patch('reich_abwaegung(text,text,uuid)', [
  ("  -- Überzeugung durch Gesandte, Besuche und Aufträge\n",
   "  -- Was man hier schon für die Leute getan hat\n  n := ort_auftraege_erledigt(p_uid, p_ort);\n  if n > 0 then f := f || jsonb_build_object('text', n || case when n = 1 then ' Auftrag' else ' Aufträge' end || ' hier schon erledigt', 'pp', least(24, n * 6)); end if;\n  -- Überzeugung durch Gesandte, Besuche und Aufträge\n")])
patch('reich_einladen_kandidaten()', [("where o.reich <> mr and o.art in ('dorf', 'kloster') order by 4 limit 12) k);", "where o.reich <> mr and o.art in ('dorf', 'kloster', 'sonder') order by 4 limit 16) k);")])
# Questort, der dich kennt: entscheidet sofort
patch('reich_werben(text,text)', [
  ("    update reich_einladung set status = 'bedenkzeit', antwort_ab = now() + case when meister is not null then interval '3 days' else interval '3 hours' end where id = e.id;",
   "    update reich_einladung set status = 'bedenkzeit', antwort_ab = now() + case when meister is not null then interval '3 days' when o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3 then interval '0 minutes' else interval '3 hours' end where id = e.id;\n"
   "    if meister is null and o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3 then\n"
   "      perform reich_einladung_tick();\n"
   "      return json_build_object('ok', true, 'text', case when (select status from reich_einladung where id = e.id) = 'beigetreten' then 'Man kennt dich in ' || o.name || '. Ohne langes Zögern schließen sie sich deinem Reich an.' else 'Man kennt dich in ' || o.name || ' – aber diesmal winken sie ab. Frag in zwei Tagen wieder.' end);\n"
   "    end if;")])
# Aufträge an Orten des eigenen Reichs: +1 Ruhm
patch('trg_quest_ansehen()', [
  ("      where von = new.player_id and status = 'werben' and ort in (t.fundort, new.flags->>'start_ort');",
   "      where von = new.player_id and status = 'werben' and (ort in (t.fundort, new.flags->>'start_ort') or t.id ~ ('_' || ort || '$'));"),
  ("    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter\n",
  "    if reich_von(new.player_id) <> 'frei' and exists (select 1 from welt_orte w where w.reich = reich_von(new.player_id) and (w.id = t.fundort or (w.art = 'sonder' and t.id ~ ('_' || w.id || '$')))) then update profiles set ruhm = coalesce(ruhm, 0) + 1 where id = new.player_id; end if;\n    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter\n")])
# Wochen-Aktionen an Questorten: im eigenen Reich alle 3 Tage, und sie überzeugen beim Werben (+6)
patch('sonder_aktion(text,text)', [
  ("  if exists (select 1 from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - interval '7 days') then raise exception 'Das hast du diese Woche hier schon getan. Komm in ein paar Tagen wieder.'; end if;",
   "  if exists (select 1 from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - case when o.reich <> 'frei' and o.reich = reich_von(uid) then interval '3 days' else interval '7 days' end) then\n    raise exception '%', case when o.reich <> 'frei' and o.reich = reich_von(uid) then 'Das hast du hier vor Kurzem schon getan. Im eigenen Reich geht es alle drei Tage wieder.' else 'Das hast du diese Woche hier schon getan. Komm in ein paar Tagen wieder.' end; end if;"),
  ("  insert into sonder_nutzung (player_id, ort, wahl) values (uid, p_ort, p_wahl);",
   "  insert into sonder_nutzung (player_id, ort, wahl) values (uid, p_ort, p_wahl);\n  update reich_einladung set ueberzeugung = least(60, ueberzeugung + 6), log = log || jsonb_build_array(jsonb_build_object('at', now(), 'text', 'Du hast in ' || o.name || ' mit angepackt (+6 Überzeugung).')) where von = uid and ort = p_ort and status = 'werben';")])
OUT.write_text('-- 120: Questorte im Reich, Kurznamen (erzeugt von tools/m120.py)\n' + '\n'.join(_p))
