# Erzeugt migrations/077_gebaeudekatalog.sql – 50 neue Gebäude, neue Berufe, Gebäude-Boni in eco_rates
import pathlib, sys, json
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
from gebaeude77 import G
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '077_gebaeudekatalog.sql'
_p.clear()
A = _p.append
q = lambda s: "'" + str(s).replace("'", "''") + "'"
A("alter table public.eco_buildings add column if not exists bonus jsonb not null default '{}';")
A("""create or replace function public.job_weiblich(p_job text) returns boolean language sql immutable as $$
  select coalesce(p_job, '') ~ '(in|frau|maid|magd)$' or p_job in ('Wache', 'Dorfälteste');
$$;""")
rows, jobs = [], []
for b in G:
    rows.append('(' + ', '.join([q(b['id']), q(b['name']), q(b['akk']), q(b['size']), q(json.dumps(b['kosten'])) + '::jsonb', str(b['arbeit']), str(b['max']), str(b['wohn']),
        str(b['stim']), str(b['schutz']), q(json.dumps(b['lager'])) + '::jsonb', "array[" + ','.join(q(x) for x in b['ben']) + "]::text[]", 'true' if b['laut'] else 'false',
        str(b['zuzug']), q(b['rolle']), 'true' if b['mehrfach'] else 'false', q(json.dumps(b['bonus'])) + '::jsonb']) + ')')
    for (job, res, rate, saison, hv, bau) in b['jobs']:
        jobs.append('(' + ', '.join([q(job), q(res), str(rate), q(b['id']), q(saison) if saison else 'null', str(bau), str(hv)]) + ')')
A("insert into public.eco_buildings (id, name, dat, size, kosten, arbeit, max_stufe, wohnraum, stimmung, schutz, lager, benoetigt, laut, zuzug, rolle, mehrfach, bonus) values\n  "
  + ',\n  '.join(rows) + "\non conflict (id) do update set name = excluded.name, dat = excluded.dat, size = excluded.size, kosten = excluded.kosten, arbeit = excluded.arbeit, max_stufe = excluded.max_stufe,"
  " wohnraum = excluded.wohnraum, stimmung = excluded.stimmung, schutz = excluded.schutz, lager = excluded.lager, benoetigt = excluded.benoetigt, laut = excluded.laut, zuzug = excluded.zuzug,"
  " rolle = excluded.rolle, mehrfach = excluded.mehrfach, bonus = excluded.bonus;")
A("insert into public.eco_jobs (job, res, rate, gebaeude, saison, bau, holz_verbrauch) values\n  " + ',\n  '.join(jobs)
  + "\non conflict (job) do update set res = excluded.res, rate = excluded.rate, gebaeude = excluded.gebaeude, saison = excluded.saison, bau = excluded.bau, holz_verbrauch = excluded.holz_verbrauch;")

# eco_rates: wie 074, plus Boni der Gebäude (Prozent, +25 % je Stufe über 1, gedeckelt)
src = open('/tmp/eco_rates_074.sql').read()
def rep(old, new):
    global src
    assert old in src, old
    src = src.replace(old, new, 1)
rep("besetzt text[]; helfer_in text[] := '{}';", "besetzt text[]; bon jsonb := '{}'; bk text; bvv text; helfer_in text[] := '{}';")
rep("""  -- Werkstätten, in denen schon jemand mit dem passenden Beruf arbeitet""",
"""  -- Boni aller Gebäude (z. B. Försterei +10 % Holz, Zimmerei +10 % Bau, Kornspeicher −5 % Essen)
  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop
    for bk, bvv in select x.key, x.value from eco_buildings bb, jsonb_each_text(bb.bonus) x where bb.id = lay.typ loop
      bon := jsonb_set(bon, array[bk], to_jsonb(coalesce((bon->>bk)::numeric, 0) + bvv::numeric * (1 + 0.25 * (eco_lvl(e.stufen, lay.plot) - 1)) / 100.0));
    end loop;
  end loop;
  bon := jsonb_build_object('holz', least(0.6, coalesce((bon->>'holz')::numeric, 0)), 'stein', least(0.6, coalesce((bon->>'stein')::numeric, 0)),
    'nahrung', least(0.6, coalesce((bon->>'nahrung')::numeric, 0)), 'waren', least(0.6, coalesce((bon->>'waren')::numeric, 0)),
    'bau', least(0.5, coalesce((bon->>'bau')::numeric, 0)), 'essen', least(0.3, coalesce((bon->>'essen')::numeric, 0)), 'heizen', least(0.3, coalesce((bon->>'heizen')::numeric, 0)));
  -- Werkstätten, in denen schon jemand mit dem passenden Beruf arbeitet""")
rep("        amt := j2.rate * 0.75 * eco_sfak(j2.saison, p_season);", "        amt := j2.rate * 0.75 * eco_sfak(j2.saison, p_season) * (1 + coalesce((bon->>j2.res)::numeric, 0));")
rep("    amt := j.rate * fac * eco_sfak(j.saison, p_season);", "    amt := j.rate * fac * eco_sfak(j.saison, p_season) * (1 + coalesce((bon->>j.res)::numeric, 0));")
rep("  essen := cnt * 0.3; heiz := cnt * case p_season when 'winter' then 0.03 when 'sommer' then 0 else 0.015 end;",
    "  bau := bau * (1 + (bon->>'bau')::numeric);\n  essen := cnt * 0.3 * (1 - (bon->>'essen')::numeric); heiz := cnt * case p_season when 'winter' then 0.03 when 'sommer' then 0 else 0.015 end * (1 - (bon->>'heizen')::numeric);")
rep("'aushilfe', jsonb_build_object(", "'bonus', bon, 'aushilfe', jsonb_build_object(")
A(src)

A(r"""
create or replace function public.dv_wirkung(b eco_buildings) returns text language sql stable security definer set search_path = public as $function$
  select concat_ws(' · ',
    case when b.wohnraum > 0 then '+' || b.wohnraum || ' Wohnraum' end,
    case when b.rolle in ('nahrung', 'holz', 'stein', 'waren') and exists (select 1 from eco_jobs j where j.gebaeude = b.id) then
      case b.rolle when 'nahrung' then 'mehr Nahrung' when 'holz' then 'mehr Holz' when 'stein' then 'mehr Stein' else 'mehr Waren' end end,
    case when b.lager <> '{}'::jsonb then 'Lager +' || (select string_agg(v || ' ' || eco_res_name(k), ', ') from jsonb_each_text(b.lager) x(k, v)) end,
    case when b.schutz > 0 then 'Schutz +' || b.schutz end,
    case when b.stimmung > 0 then 'Stimmung +' || b.stimmung when b.stimmung < 0 then 'Stimmung ' || b.stimmung end,
    case when b.zuzug > 0 then 'lockt Leute an' end,
    (select string_agg(case k when 'holz' then '+' || v || ' % Holz' when 'stein' then '+' || v || ' % Stein' when 'nahrung' then '+' || v || ' % Nahrung'
       when 'waren' then '+' || v || ' % Waren' when 'bau' then 'baut ' || v || ' % schneller' when 'essen' then v || ' % weniger Essen nötig' when 'heizen' then v || ' % weniger Brennholz' end, ', ')
     from jsonb_each_text(b.bonus) x(k, v)),
    (select 'Arbeitsplatz für ' || string_agg(j.job, ', ') from eco_jobs j where j.gebaeude = b.id));
$function$;
""")
OUT.write_text('-- 077: Gebäudekatalog (erzeugt von tools/m077.py aus tools/gebaeude77.py)\n' + '\n'.join(_p))
print(OUT, len(rows), len(jobs))
