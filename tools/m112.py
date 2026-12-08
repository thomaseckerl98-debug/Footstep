# Erzeugt migrations/112_heer_marsch.sql – Entscheidung 08.12.2026: Angreifer marschieren die erste Hälfte der Vorbereitung, dann belagern sie
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '112_heer_marsch.sql'
_p.clear()
patch('welt_unterwegs()', [
  ("               case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen\n",
   "               case when s.status = 'kampf' then 'Hier wird gekämpft!' when now() < s.prep_ab + (s.prep_bis - s.prep_ab) / 2 then s.a_name || ' zieht gegen ' || o.name || '.' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen,\n               case when s.status <> 'kampf' then s.prep_ab end marsch_ab, case when s.status <> 'kampf' then s.prep_ab + (s.prep_bis - s.prep_ab) / 2 end marsch_an, ao.x von_x, ao.y von_y\n"),
  ("s.ende_bis, null::text\n          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)",
   "s.ende_bis, null::text, null::timestamptz, null::timestamptz, null::int, null::int\n          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)"),
  ("else k.a_ort end\n          from welt_kriege k", "else k.a_ort end, null::timestamptz, null::timestamptz, null::int, null::int\n          from welt_kriege k"),
  ("+ interval '36 hours', null::text\n", "+ interval '36 hours', null::text, null::timestamptz, null::timestamptz, null::int, null::int\n"),
])
OUT.write_text('-- 112: Heer marschiert in der ersten Hälfte der Vorbereitung (erzeugt von tools/m112.py)\n' + '\n'.join(_p))
