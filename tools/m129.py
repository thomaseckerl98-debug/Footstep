# Erzeugt migrations/129_dorfzustand.sql – „Wie es dem Dorf geht“ mit der aktuellen Rechnung
#  Essen: nicht mehr nur Verbrauch gegen Vorrat, sondern Ertrag minus Verbrauch (pro Stunde, wie eco_rates rechnet).
#  Werkzeug: Schwellen am Lager (Deckel) statt fester Zahlen. „Vorräte“ heißt jetzt „Nahrung“.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '129_dorfzustand.sql'
_p.clear()
A(r"""
-- Nahrung pro Stunde: Ertrag (Berufe, Nebenher, Aushilfe) minus Essen
create or replace function public.eco_nahrung_netto(p_v bigint) returns numeric language sql stable security definer set search_path = public as $$
  select coalesce((r->'p'->>'nahrung')::numeric, 0) + coalesce((r->'neben'->>'nahrung')::numeric, 0) + coalesce((r->'aushilfe'->>'nahrung')::numeric, 0) - coalesce((r->>'essen')::numeric, 0)
  from (select rates r from village_eco where village_id = p_v) q $$;
create or replace function public.eco_res_name(k text) returns text language sql immutable set search_path = public as $$
  select case k when 'holz' then 'Holz' when 'stein' then 'Stein' when 'nahrung' then 'Nahrung' when 'waren' then 'Werkzeug und Waren' else k end $$;
""")
patch('eco_ampeln(bigint)', [
  ("t_n numeric;", "t_n numeric; netto numeric; cap_n numeric; cap_w numeric; wv numeric;"),
  ("tage := (e.res->>'nahrung')::numeric / greatest(0.1, essen * 24);",
   "netto := eco_nahrung_netto(p_v); cap_n := greatest(1, coalesce((r->'cap'->>'nahrung')::numeric, 150)); cap_w := greatest(1, coalesce((r->'cap'->>'waren')::numeric, 40)); wv := coalesce((e.res->>'waren')::numeric, 0);\n  tage := case when netto >= 0 then 999 else (e.res->>'nahrung')::numeric / greatest(0.01, -netto * 24) end;"),
  ("t_n := coalesce((e.trend->>'nahrung')::numeric, 0);", "t_n := netto;"),
  ("'menge', case when e.hunger_h > 0 then 'nichts' when tage < 3 then 'wenig' when tage < 10 then 'ausreichend' else 'viel' end, 'ampel', case when e.hunger_h > 0 or tage < 1 then 'rot' when tage < 3 or t_n < -0.15 then 'gelb' else 'gruen' end,",
   "'menge', case when e.hunger_h > 0 then 'nichts' when (e.res->>'nahrung')::numeric < cap_n * 0.12 then 'wenig' when (e.res->>'nahrung')::numeric < cap_n * 0.5 then 'ausreichend' else 'viel' end, 'ampel', case when e.hunger_h > 0 or tage < 1 then 'rot' when tage < 3 or t_n < -0.15 then 'gelb' else 'gruen' end,"),
  ("when t_n > 0.15 then 'Es kommt mehr herein, als gegessen wird.' else 'Alle werden satt.' end),",
   "when t_n > 0.15 then 'Es kommt mehr herein, als gegessen wird – jeden Tag etwa ' || round(t_n * 24) || ' mehr im Lager.' else 'Alle werden satt, es bleibt aber kaum etwas übrig.' end),"),
  ("when tage < 3 then 'Die Vorräte reichen nur noch wenige Tage.' when t_n < -0.15 then 'Noch ist genug da, aber es wird mehr gegessen als hereinkommt.'",
   "when tage < 3 then 'Es wird mehr gegessen, als hereinkommt – die Nahrung reicht nur noch etwa ' || greatest(1, round(tage)) || ' Tage.' when t_n < -0.15 then 'Noch ist genug da, aber es wird mehr gegessen, als hereinkommt (reicht etwa ' || round(tage) || ' Tage).'"),
  ("'text', case when e.hunger_h > 0 then 'Die Vorräte sind leer. Es wird gehungert.' when tage < 1 then 'Die Vorräte reichen kaum noch bis morgen.'",
   "'text', case when e.hunger_h > 0 then 'Die Nahrung ist aufgebraucht. Es wird gehungert.' when tage < 1 then 'Es wird mehr gegessen, als hereinkommt – die Nahrung reicht kaum noch bis morgen.'"),
  ("jsonb_build_object('id', 'werkzeug', 'name', 'Werkzeug und Waren', 'menge', case when (e.res->>'waren')::numeric < 1 then 'nichts' when (e.res->>'waren')::numeric < 12 then 'wenig' when (e.res->>'waren')::numeric < 35 then 'ausreichend' else 'viel' end, 'ampel', case when (e.res->>'waren')::numeric < 3 then 'rot' when (e.res->>'waren')::numeric < 12 then 'gelb' else 'gruen' end,",
   "jsonb_build_object('id', 'werkzeug', 'name', 'Werkzeug und Waren', 'menge', case when wv < 1 then 'nichts' when wv < cap_w * 0.3 then 'wenig' when wv < cap_w * 0.75 then 'ausreichend' else 'viel' end, 'ampel', case when wv < 3 then 'rot' when wv < cap_w * 0.3 then 'gelb' else 'gruen' end,"),
  ("'text', case when (e.res->>'waren')::numeric < 3 then 'Werkzeug ist abgenutzt, Ersatz fehlt. Größere Ausbauten gehen so nicht.' when (e.res->>'waren')::numeric < 12 then 'Es reicht für den Alltag, für große Ausbauten wird es eng.' else 'Gutes Werkzeug für alle.' end),",
   "'text', case when wv < 3 then 'Werkzeug ist abgenutzt, Ersatz fehlt. Größere Ausbauten gehen so nicht.' when wv < cap_w * 0.3 then 'Es reicht für den Alltag, für große Ausbauten wird es eng.' when wv < cap_w * 0.75 then 'Genug Werkzeug und Waren für die nächsten Ausbauten.' else 'Das Lager ist voll Werkzeug und Waren.' end\n      || case when coalesce((r->'p'->>'waren')::numeric, 0) + coalesce((r->'neben'->>'waren')::numeric, 0) <= 0.05 then ' Neues kommt kaum dazu.' else '' end),"),
])
patch('eco_gueter(bigint)', [("vorrat_ok := coalesce((e.res->>'nahrung')::numeric, 0) > essen * 48;",
  "vorrat_ok := coalesce((e.res->>'nahrung')::numeric, 0) > essen * 48 or coalesce(eco_nahrung_netto(p_v), 0) >= 0;")])
patch('eco_view(bigint,uuid)', [("case k2 when 'nahrung' then essen * 24 else 5 end",
  "case k2 when 'nahrung' then case when coalesce(eco_nahrung_netto(p_v), 0) >= 0 then essen * 4 else essen * 24 end else 5 end")])
OUT.write_text('-- 129: Dorfzustand mit aktueller Rechnung (erzeugt von tools/m129.py)\n' + '\n'.join(_p))
print(len(OUT.read_text()))
