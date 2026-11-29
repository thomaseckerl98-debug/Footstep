# Erzeugt migrations/056_questorte_besuch.sql
# Quest-Orte erreicht man nur über ihre Geschichte (keine freie Reise dorthin); Ortsfenster kennt die Sonder-Art.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '056_questorte_besuch.sql'
_p.clear(); A = _p.append
A(r"""
create or replace function public.besuchbar(p_id text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from welt_orte o where o.id = p_id
                 and (o.art <> 'sonder' or o.spezial[1] = any(array['klause', 'markt', 'koehlerei', 'steinbruch', 'hexe', 'turm', 'faehre', 'leuchtturm'])));
$$;
""")
patch('ort_besuch()', [("'stil', o.stil,", "'stil', o.stil, 'spezial', o.spezial,")])
OUT.write_text('-- 056: Quest-Orte nur über ihre Geschichte (erzeugt von tools/m056.py)\n' + '\n'.join(_p))
print(OUT, OUT.stat().st_size)
