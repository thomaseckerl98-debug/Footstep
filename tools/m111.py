# Erzeugt migrations/111_ruhm_taten.sql – Entscheidung 08.12.2026: Ruhm aus allen ruhmreichen Taten (Stufe „Mittel“, mit Nachzahlung)
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '111_ruhm_taten.sql'
_p.clear()
_p.append(r'''-- Ruhm je abgeschlossenem Abenteuer: nach Art und Schwere
create or replace function quest_ruhm(p_art text, p_schwer integer) returns integer language sql immutable set search_path = public as $$
  select case p_art
    when 'brett' then (array[1, 2, 4])[least(3, greatest(1, coalesce(p_schwer, 1)))]
    when 'haupt' then (array[2, 4, 6])[least(3, greatest(1, coalesce(p_schwer, 1)))]
    when 'chronik' then (array[5, 8, 12])[least(3, greatest(1, coalesce(p_schwer, 1)))]
    when 'ki' then least(3, greatest(1, coalesce(p_schwer, 1)))
    when 'erkundung' then 1 when 'ort' then 2 when 'welt' then 15 else 0 end; $$;

-- Wer schon Abenteuer erledigt hat, bekommt den Ruhm einmalig nachgezahlt (Weltgeschichten gaben schon vorher 15)
create table if not exists ruhm_nachzahlung (player_id uuid primary key references profiles(id) on delete cascade, ruhm integer not null, am timestamptz not null default now());
alter table ruhm_nachzahlung enable row level security;
with summe as (
  select q.player_id, sum(quest_ruhm(t.art, t.schwierigkeit))::int r
  from quest_runs q join quest_templates t on t.id = q.quest_id
  where q.status = 'fertig' and t.art <> 'welt' group by q.player_id),
neu as (insert into ruhm_nachzahlung (player_id, ruhm) select player_id, r from summe where r > 0 on conflict (player_id) do nothing returning player_id, ruhm)
update profiles p set ruhm = coalesce(p.ruhm, 0) + n.ruhm from neu n where p.id = n.player_id;
do $n$ declare x record; begin
  for x in select n.player_id, n.ruhm from ruhm_nachzahlung n where n.am > now() - interval '1 minute' loop
    perform hinweis_neu(x.player_id, 'info', 'Ruhm für deine Abenteuer: +' || x.ruhm,
      'Ab jetzt bringen alle ruhmreichen Taten Ruhm – nicht nur Kriege. Für die Abenteuer, die du schon bestanden hast, bekommst du ' || x.ruhm || ' Ruhm nachgezahlt.',
      jsonb_build_object('ruhm_nachzahlung', true));
  end loop;
end $n$;''')
patch('trg_quest_ansehen()', [("    if t.art = 'welt' then update profiles set ruhm = ruhm + 15 where id = new.player_id; end if;",
  "    if quest_ruhm(t.art, t.schwierigkeit) > 0 then update profiles set ruhm = coalesce(ruhm, 0) + quest_ruhm(t.art, t.schwierigkeit) where id = new.player_id; end if;")])
# Kämpfe auf der Karte: Überfall +1, Fehde +2
patch('welt_kampf_ende(bigint,boolean)', [
  ("    perform ansehen_add(uid, 6, 'Für ' || ort_name(fuer) || ' gekämpft');",
   "    perform ansehen_add(uid, 6, 'Für ' || ort_name(fuer) || ' gekämpft'); update profiles set ruhm = coalesce(ruhm, 0) + 2 where id = uid;"),
  ("  perform ansehen_add(uid, 6, 'Gekämpft: ' || e.text);",
   "  perform ansehen_add(uid, 6, 'Gekämpft: ' || e.text); update profiles set ruhm = coalesce(ruhm, 0) + 1 where id = uid;")])
# Siedlung ausbauen: Ortsbewohner +10, Helfer von außerhalb +3
patch('siedlung_abschluss(bigint)', [
  ("    perform fert_segen_geben(r.u, 'aufstieg', 'Stadtgründer',",
   "    update profiles set ruhm = coalesce(ruhm, 0) + case when r.u in (select dorf_spieler(pj.village_id)) then 10 else 3 end where id = r.u;\n    perform fert_segen_geben(r.u, 'aufstieg', 'Stadtgründer',")])
# Geheime Gildenaufträge: etwas weniger Ruhm als offene
patch('gilde_ausfuehren(bigint)', [
  ("  if not g.geheim and rufp > 0 then update profiles set ruhm = ruhm + greatest(1, rufp / 2) where id in",
   "  if rufp > 0 and ausg <> 'fehl' then update profiles set ruhm = coalesce(ruhm, 0) + case when g.geheim then greatest(1, rufp / 3) else greatest(1, rufp / 2) end where id in")])
patch('ruhm_info()', [("'quellen', json_build_array('Schlachten gewinnen (bis +12)', 'Bewaffnete zu Kämpfen schicken (+2 bis +6)', 'Am Ende eines Krieges (+5 bis +30)', 'Gildenaufträge mit gutem Ausgang')",
  "'quellen', json_build_array('Abenteuer bestehen (Brett +1 bis +4, Story +2 bis +6, Chronik +5 bis +12, Weltgeschichten +15)', 'Kämpfe auf der Karte (+1, Fehden +2)', 'Den Ort zur Stadt ausbauen (+10)', 'Gildenaufträge mit gutem Ausgang', 'Schlachten gewinnen (bis +12)', 'Bewaffnete zu Kämpfen schicken (+2 bis +6)', 'Am Ende eines Krieges (+5 bis +30)')")])
OUT.write_text('-- 111: Ruhm aus allen ruhmreichen Taten (erzeugt von tools/m111.py)\n' + '\n'.join(_p))
