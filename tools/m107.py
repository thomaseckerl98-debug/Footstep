# Erzeugt migrations/107_ruhm_80.sql – Entscheidung 08.12.2026: ein weiteres Nebendorf je 80 Ruhm (vorher 120)
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '107_ruhm_80.sql'
_p.clear()
_p.append(r'''create or replace function nebendorf_max(p_uid uuid) returns integer language sql stable security definer set search_path = public as $$
  select 1 + floor(coalesce((select ruhm from profiles where id = p_uid), 0) / 80.0)::int; $$;''')
patch('erobern_info(text)', [("(mx * 120)", "(mx * 80)")])
patch('ruhm_info()', [("'naechstes_bei', mx * 120", "'naechstes_bei', mx * 80")])
OUT.write_text('-- 107: Nebendörfer je 80 Ruhm (erzeugt von tools/m107.py)\n' + '\n'.join(_p))
