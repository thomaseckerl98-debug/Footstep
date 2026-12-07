# Erzeugt migrations/091_bauliste7_ausbau.sql
# 1) Bauliste: bis zu 7 Aufträge
# 2) Alle möglichen Ausbauten werden angeboten (nicht nur, wenn der Rat einen Grund sieht)
# 3) Ausbauten, für die das Lager zu klein ist, stehen mit Grund unter „Noch nicht möglich“
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '091_bauliste7_ausbau.sql'
_p.clear()
patch('dorf_bau_anordnen(text,integer)', [
  ("  if n >= 3 then raise exception 'Auf der Bauliste stehen schon drei Aufträge. Streich erst einen.'; end if;",
   "  if n >= 7 then raise exception 'Auf der Bauliste stehen schon sieben Aufträge. Streich erst einen.'; end if;"),
  ("c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 60);", "c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 150);"),
])
patch('eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer)', [
  ("    continue when grund is null and vs is distinct from b.id;\n", "    -- jeder mögliche Ausbau wird angeboten; ohne besonderen Anlass einfach als Ausbau\n"),
  ("'grund', coalesce(grund, 'Ein Vorschlag aus dem Dorf.'))", "'grund', coalesce(grund, 'Ausbau auf Stufe ' || (lv + 1) || ' – macht das Gebäude stärker.'))"),
])
patch('dorf_bauliste()', [
  ("  c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 60);", "  c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 150);"),
  ("              from eco_buildings b where (b.mehrfach or not b.id = any(types)) and not exists (select 1 from jsonb_array_elements(c) x where x->>'gebaeude' = b.id and x->>'art' = 'neu')),",
   "              from eco_buildings b where (b.mehrfach or not b.id = any(types)) and not exists (select 1 from jsonb_array_elements(c) x where x->>'gebaeude' = b.id and x->>'art' = 'neu')),\n"
   "    -- Ausbauten, für die das Lager noch zu klein ist (mit dem, was fehlt)\n"
   "    'ausbau_gesperrt', (select coalesce(json_agg(json_build_object('name', b.name || ' auf Stufe ' || (lv + 1), 'grund',\n"
   "                'die Lager sind zu klein dafür (braucht ' || (select string_agg(val || ' ' || eco_res_name(k) || case when val::numeric > coalesce((e.rates->'cap'->>k)::numeric, 9999) then ', Lager fasst ' || (e.rates->'cap'->>k) else '' end, '; ') from jsonb_each_text(eco_kosten(b, lv + 1)) x(k, val)) || ')') order by b.name), '[]'::json)\n"
   "              from (select (y->>0) typ, eco_lvl(e.stufen, (y->>1)::int) lv from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) y) l join eco_buildings b on b.id = l.typ\n"
   "              where l.lv < b.max_stufe and exists (select 1 from jsonb_each_text(eco_kosten(b, l.lv + 1)) x(k, val) where val::numeric > coalesce((e.rates->'cap'->>k)::numeric, 9999))),"),
])
OUT.write_text('-- 091: Bauliste 7, alle Ausbauten sichtbar (erzeugt von tools/m091.py)\n' + '\n'.join(_p))
