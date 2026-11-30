# Erzeugt migrations/062_wahl_montag.sql – Dorfwahlen montags um 18 Uhr (Berliner Zeit) statt sonntags
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '062_wahl_montag.sql'
_p.clear()
A = _p.append
A(r'''
-- Nächster Montag 18:00 Berliner Zeit, der noch in der Zukunft liegt
create or replace function public.naechster_wahltag() returns timestamptz language sql stable set search_path = public as $$
  select (s + case when s <= (now() at time zone 'Europe/Berlin') then interval '7 days' else interval '0' end) at time zone 'Europe/Berlin'
  from (select date_trunc('week', now() at time zone 'Europe/Berlin') + interval '18 hours' s) x;
$$;
-- Alter Name bleibt für bestehende Aufrufer, zeigt jetzt auf Montag
create or replace function public.naechster_sonntag() returns timestamptz language sql stable set search_path = public as $$ select naechster_wahltag(); $$;
''')
patch('amt_wahl(quest_runs)', [
  ("naechste_wahl = now() + interval '7 days' where village_id = v;", "naechste_wahl = naechster_wahltag() where village_id = v;"),
])
patch('amt_auto_wahl(bigint,uuid)', [
  ("update dorf_amt set naechste_wahl = now() + interval '7 days' where village_id = p_v;", "update dorf_amt set naechste_wahl = naechster_wahltag() where village_id = p_v;"),
])
A(r'''
-- Laufende Termine auf den nächsten Montag 18 Uhr legen
update public.dorf_amt set naechste_wahl = naechster_wahltag() where naechste_wahl is not null;
''')
OUT.write_text('-- 062: Wahl montags 18 Uhr (erzeugt von tools/m062.py)\n' + '\n'.join(_p))
print(OUT)
