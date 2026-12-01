# Erzeugt migrations/073_beschaeftigung_ertrag.sql – Beschäftigungen bringen dem Dorf spürbar mehr, mit Zahlen im Ergebnis
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '073_beschaeftigung_ertrag.sql'
_p.clear()
A = _p.append
A(r'''
-- Ertrag pro Stunde (vor dem Übungsbonus von +15 % je Stufe der ersten Fertigkeit)
update beschaeftigung_arten set ertrag = '{"holz": 6}'::jsonb where id = 'holz';
update beschaeftigung_arten set ertrag = '{"nahrung": 10}'::jsonb where id = 'feld';
update beschaeftigung_arten set ertrag = '{"bau": 4}'::jsonb where id = 'bau';
update beschaeftigung_arten set ertrag = '{"nahrung": 7, "waren": 0.3}'::jsonb where id = 'jagd';
update beschaeftigung_arten set ertrag = '{"waren": 1.5}'::jsonb where id = 'kraeuter';
update beschaeftigung_arten set ertrag = '{"waren": 2}'::jsonb where id = 'markt';
insert into beschaeftigung_arten (id, name, text, fert, ertrag, jobs, taetigkeit, sort)
values ('stein', 'Steine brechen', 'Mit Hacke und Keil am Hang: Brocken lösen, zuschlagen, auf den Karren wuchten. Jeder Stein ein Stück Haus.',
        array['anpacken', 'altes_wissen'], '{"stein": 4}'::jsonb, array['Steinmetz', 'Bergmann', 'Maurer'], 'bricht Steine am Hang', 1)
on conflict (id) do update set ertrag = excluded.ertrag, text = excluded.text, fert = excluded.fert, jobs = excluded.jobs, taetigkeit = excluded.taetigkeit;
update beschaeftigung_arten set sort = sort + 1 where id <> 'holz' and id <> 'stein' and sort >= 2;
update beschaeftigung_arten set sort = 2 where id = 'stein';
''')
patch('beschaeftigung_abschluss(uuid,boolean)', [
  ("d := d || jsonb_build_object(f, round((a.ertrag->>f)::numeric * h, 1));",
   "d := d || jsonb_build_object(f, round((a.ertrag->>f)::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), 1));"),
  ("if d <> '{}'::jsonb then perform eco_add(vid, d); eff := coalesce(eco_effekt(d), ''); end if;",
   "if d <> '{}'::jsonb then perform eco_add(vid, d); eff := 'Ins Dorflager: ' || (select string_agg('+' || replace(round(value::numeric, case when value::numeric < 10 then 1 else 0 end)::text, '.', ',') || ' ' || eco_res_name(key), ', ') from jsonb_each_text(d)) || '.';\n      if exists (select 1 from jsonb_each_text(d) x, village_eco ve where ve.village_id = vid and (ve.res->>x.key)::numeric >= (ve.rates->'cap'->>x.key)::numeric - 0.5) then eff := eff || ' Das Lager ist jetzt voll – mehr passt nicht hinein.'; end if;\n    end if;"),
  ("update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + (a.ertrag->>'bau')::numeric * h) where id = pr.id returning * into pr;",
   "update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1]))) where id = pr.id returning * into pr;"),
])
patch('beschaeftigung_status()', [
  ("'arten', (select coalesce(json_agg(json_build_object('id', a.id, 'name', a.name, 'text', a.text, 'fert', a.fert) order by a.sort)",
   "'arten', (select coalesce(json_agg(json_build_object('id', a.id, 'name', a.name, 'text', a.text, 'fert', a.fert, 'bonus', round(15 * fert_bonus(uid, a.fert[1])), 'ertrag', (select jsonb_object_agg(k, round(v::numeric * (1 + 0.15 * fert_bonus(uid, a.fert[1])), 1)) from jsonb_each_text(a.ertrag) x(k, v) where k in ('holz', 'stein', 'nahrung', 'waren', 'bau'))) order by a.sort)"),
])
OUT.write_text('-- 073: Beschäftigungen bringen mehr (erzeugt von tools/m073.py)\n' + '\n'.join(_p))
print(OUT)
