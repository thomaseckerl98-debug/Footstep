# Erzeugt migrations/119_anpacken_gilde5_berufe.sql – Entscheidungen 09.12.2026:
#  Mitarbeiten am Bau zählt stark: jede Stunde spart dem Bau etwa drei Stunden (mind. 12 Arbeit pro Stunde).
#  Gildenaufträge: bis zu fünf Leute, jede weitere Person hebt die Chance (abnehmend).
#  Berufe-Hilfe: welcher Beruf in welchem Gebäude wirkt und ob es im Dorf steht.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '119_anpacken_gilde5_berufe.sql'
_p.clear()
_p.append(r'''-- Arbeit, die eine Stunde Mitanpacken bringt: dreimal so viel wie das ganze Dorf in einer Stunde schafft (mind. 12)
create or replace function bau_hilfe_stunde(p_v bigint) returns numeric language sql stable security definer set search_path = public as $$
  select greatest(12, coalesce((eco_rates(p_v, eco_season(now()))->>'bau')::numeric, 0) * 3); $$;

update beschaeftigung_arten set text = 'Balken tragen, Lehm stampfen, Steine setzen. Jede Stunde, die du mitarbeitest, spart dem Bau etwa drei Stunden.' where id = 'bau';

-- Berufe: wo sie wirken, ob das Gebäude im eigenen Dorf steht und wie viele Bewohner ihn haben
create or replace function beruf_hilfe() returns json language plpgsql stable security definer set search_path = public as $$
declare v bigint := mein_dorf(auth.uid()); lay jsonb;
begin
  select layout into lay from villages where id = v;
  return (select coalesce(json_agg(json_build_object('job', j.job, 'gebaeude', j.gebaeude, 'gebaeude_name', b.name, 'res', j.res, 'saison', j.saison,
      'im_dorf', exists (select 1 from jsonb_array_elements(coalesce(lay, '[]')) e where e->>0 = j.gebaeude),
      'bewohner', (select count(*) from npcs n where n.village_id = v and n.tot_at is null and n.job = j.job),
      'kann_auch', (select count(*) from npcs n where n.village_id = v and n.tot_at is null and j.job = any(coalesce(n.nebenberufe, '{}'))))), '[]'::json)
    from eco_jobs j left join eco_buildings b on b.id = j.gebaeude);
end $$;''')
patch('beschaeftigung_abschluss(uuid,boolean)', [
  ("perform siedlung_arbeit(vid, (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), p_uid);",
   "perform siedlung_arbeit(vid, bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), p_uid);"),
  ("update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1]))) where id = pr.id returning * into pr;",
   "update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1]))) where id = pr.id returning * into pr;")])
patch('gilde_mission_start(bigint,bigint[])', [("array_length(p_mitglieder, 1) > 3 then raise exception 'Schick eine bis drei Personen.';",
  "array_length(p_mitglieder, 1) > 5 then raise exception 'Schick eine bis fünf Personen.';")])
patch('gk_chance(text,integer,bigint[],numeric)', [("tot := tot + s * (array[1, 0.6, 0.4])[least(3, i + 1)];",
  "tot := tot + s * (array[1, 0.6, 0.4, 0.3, 0.25])[least(5, i + 1)];")])
OUT.write_text('-- 119: Anpacken, Gilde bis fünf, Berufe-Hilfe (erzeugt von tools/m119.py)\n' + '\n'.join(_p))
