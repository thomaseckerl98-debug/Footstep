# Erzeugt migrations/170_balance_woche.sql
# Balance nach einer Woche (20.12.2026): Reichs-Beitritte ab 10 Orten halb so oft, Feste halbiert,
# Notversorgung für Spielerdörfer (Gut unter 10), Fehler in schlachten_pruefen behoben.
import pathlib
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '170_balance_woche.sql'
_p.clear()

A(r"""
-- Kleine Grundversorgung: fällt in einem Spielerdorf ein Gut unter 10, kommt jede Stunde 1 dazu (Sammler, Tausch, Nachbarn)
create or replace function public.dorf_notversorgung() returns int language plpgsql security definer set search_path = public as $$
declare v record; k text; d jsonb; n int := 0;
begin
  for v in select e.village_id, e.res from village_eco e where exists (select 1 from dorf_spieler(e.village_id)) loop
    d := '{}'::jsonb;
    foreach k in array array['holz', 'stein', 'waren', 'nahrung'] loop
      if coalesce((v.res->>k)::numeric, 0) < 10 then d := d || jsonb_build_object(k, 1); end if;
    end loop;
    if d <> '{}'::jsonb then perform eco_add(v.village_id, d); n := n + 1; end if;
  end loop;
  return n;
end $$;
""")

patch('schlachten_pruefen(boolean)', [
    ("select o.id, o.name, o.x, o.y into ra from welt_orte o where o.reich = f.a and o.art in ('burg', 'stadt') order by random() limit 1;",
     "select wo.id, wo.name, wo.x, wo.y into ra from welt_orte wo where wo.reich = f.a and wo.art in ('burg', 'stadt') order by random() limit 1;"),
    ("select o.id, o.name, o.x, o.y into rb from welt_orte o where o.reich = f.b and o.art in ('burg', 'stadt') order by sqrt(power(o.x - coalesce(ra.x, 0), 2) + power(o.y - coalesce(ra.y, 0), 2)) limit 1;",
     "select wo.id, wo.name, wo.x, wo.y into rb from welt_orte wo where wo.reich = f.b and wo.art in ('burg', 'stadt') order by sqrt(power(wo.x - coalesce(ra.x, 0), 2) + power(wo.y - coalesce(ra.y, 0), 2)) limit 1;"),
    ("begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;",
     "begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;\n  begin perform dorf_notversorgung(); exception when others then perform tick_fehler_merken('dorf_notversorgung', sqlerrm); end;"),
])

patch('reich_einladung_tick()', [
    ("if (ab->>'summe')::numeric + wurf >= 25 then",
     "if (ab->>'summe')::numeric + wurf >= 25 and (select count(*) from welt_orte x where x.reich = e.reich) >= 10 and random() < 0.5 then\n"
     "      update reich_einladung set status = 'abgelehnt', nochmal_ab = now() + interval '2 days', ergebnis = jsonb_build_object('summe', ab->'summe', 'wurf', wurf, 'zu_gross', true) where id = e.id;\n"
     "      perform reich_einladung_log(e.id, 'Der Rat von ' || o.name || ' zögert: Das Reich ist schon groß, und große Reiche fragen viel.');\n"
     "      perform hinweis_neu(e.von, 'info', o.name || ' zögert', 'Der Rat von ' || o.name || ' war beinahe überzeugt. Aber dein Reich ist schon groß, und man fürchtet, darin unterzugehen. Frag frühestens in zwei Tagen wieder.', jsonb_build_object('reich_einladung', e.id));\n"
     "    elsif (ab->>'summe')::numeric + wurf >= 25 then"),
])

patch('welt_tick()', [
    ("elsif random() < 0.004 * dt then\n      wl := wl + 2; perform welt_ereignis(o.id, 'fest',",
     "elsif random() < 0.002 * dt then\n      wl := wl + 2; perform welt_ereignis(o.id, 'fest',"),
])

patch('ki_doerfer_leben()', [
    ("case when v->>'art' = 'palisade' then 'mauer' else 'fest' end",
     "case when v->>'art' = 'palisade' then 'mauer' when random() < 0.5 then 'bau' else 'fest' end"),
])

OUT.write_text('\n'.join(_p))
print('170', OUT.stat().st_size)
