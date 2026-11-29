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
"""
out = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '061_quests_tiefe.sql'
out.write_text(sql); print(out, len(sql), len(rows), sum(len(r['def']['szenen']) for r in rows), 'Szenen')
