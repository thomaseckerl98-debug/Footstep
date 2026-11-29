# Erzeugt migrations/061_quests_tiefe.sql aus tiefe1–3 (Brett-Quests mit Tiefe und Folgequests)
import json, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from qlib import pruefe
import tiefe1, tiefe2, tiefe3, sim
rows = []
for q in tiefe1.Q + tiefe2.Q + tiefe3.Q:
    pruefe(q['id'], q['start'], q['szenen'])
    d = {'start': q['start'], 'szenen': q['szenen']}
    if q.get('zielort'): d['zielort'] = q['zielort']
    if q.get('anzeige'): d['anzeige'] = q['anzeige']
    if q.get('voraus'): d['voraus'] = {'chronik': q['voraus']['chronik'], 'von': 'b_' + q['voraus']['von']}
    rows.append({'id': 'b_' + q['id'], 'titel': q['titel'], 'kurz': q['kurz'], 'schwierigkeit': q['schwierigkeit'], 'rollen': q['rollen'], 'def': d})
J = json.dumps(rows, ensure_ascii=False, separators=(',', ':'))
assert '$q$' not in J
sql = f"""-- 061: {len(rows)} Brett-Quests mit Tiefe (Mehrheitsentscheidungen, Grauzonen, Folgequests). Erzeugt von quests/tiefe_sql.py
insert into public.quest_templates (id, titel, beschreibung, kurz, art, schwierigkeit, rollen, def)
select e->>'id', e->>'titel', e->>'kurz', e->>'kurz', 'brett', (e->>'schwierigkeit')::int, e->'rollen', e->'def' from jsonb_array_elements($q${J}$q$::jsonb) e
on conflict (id) do update set titel = excluded.titel, beschreibung = excluded.beschreibung, kurz = excluded.kurz, art = excluded.art, schwierigkeit = excluded.schwierigkeit, rollen = excluded.rollen, def = excluded.def;

-- Abgenommene Aushänge blockieren ihren Platz nicht mehr (auch nicht am selben Tag)
update public.quest_offers set tag = tag - 40 where status = 'abgelaufen' and tag >= berlin_day() - 2;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_board()'::regprocedure);
  if position('or (tag = d and status <> ''abgelaufen'')' in d) = 0 then
    if position('or tag = d));' in d) = 0 then raise exception 'Patch quest_board: Ziel fehlt'; end if;
    d := replace(d, 'or tag = d));', 'or (tag = d and status <> ''abgelaufen'')));');
  end if;
  execute d;
end $p$;
"""
out = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '061_quests_tiefe.sql'
out.write_text(sql); print(out, len(sql), len(rows), sum(len(r['def']['szenen']) for r in rows), 'Szenen')
