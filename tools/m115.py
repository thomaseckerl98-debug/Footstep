# Erzeugt migrations/115_bedenkzeit_zeit.sql – Entscheidung 08.12.2026: Ende der Bedenkzeit bei der Huldigung anzeigen
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '115_bedenkzeit_zeit.sql'
_p.clear()
_p.append(r'''-- Zeitpunkt lesbar: „heute 10:30“, „morgen 10:30“ oder „Do., 10:30“ (deutsche Zeit)
create or replace function zeit_lesbar(p_t timestamptz) returns text language sql stable set search_path = public as $$
  select case when (p_t at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date then 'heute '
              when (p_t at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date + 1 then 'morgen '
              else (array['So.', 'Mo.', 'Di.', 'Mi.', 'Do.', 'Fr.', 'Sa.'])[extract(dow from p_t at time zone 'Europe/Berlin')::int + 1] || ', ' end
         || to_char(p_t at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr'; $$;''')
patch('lehen_status()', [("jsonb_build_object('text', 'Nach einer Bedenkzeit wieder fragen', 'ok', w.huldigung_ab is null or w.huldigung_ab <= now())",
  "jsonb_build_object('text', case when w.huldigung_ab is not null and w.huldigung_ab > now() then 'Bedenkzeit des Rats – wieder fragen ab ' || zeit_lesbar(w.huldigung_ab) else 'Keine Bedenkzeit offen' end, 'ok', w.huldigung_ab is null or w.huldigung_ab <= now())")])
patch('lehen_huldigung(text)', [("In zwei Tagen kannst du wieder fragen – aber man ist etwas abgekühlt.';",
  "In zwei Tagen (ab ' || zeit_lesbar(now() + interval '2 days') || ') kannst du wieder fragen – aber man ist etwas abgekühlt.';")])
OUT.write_text('-- 115: Ende der Bedenkzeit anzeigen (erzeugt von tools/m115.py)\n' + '\n'.join(_p))
