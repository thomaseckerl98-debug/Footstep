# Erzeugt migrations/098_lager_richtung.sql: Heerlager stehen auf der Seite des Gegners (Feld „gegen“)
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '098_lager_richtung.sql'
_p.clear()
patch('welt_unterwegs()', [
  ("case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis",
   "case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen"),
  ("'dem Feind') || '.', null\n", "'dem Feind') || '.', null, case when o.id = k.a_ort then k.b_ort else k.a_ort end\n"),
  ("'Hier wurde vor Kurzem gekämpft: ' || s.a_name || ' gegen ' || s.v_name || '.', coalesce(s.ende_bis, s.erstellt) + interval '36 hours'",
   "'Hier wurde vor Kurzem gekämpft: ' || s.a_name || ' gegen ' || s.v_name || '.', coalesce(s.ende_bis, s.erstellt) + interval '36 hours', null::text"),
])
OUT.write_text('-- 098: Lagerrichtung (erzeugt von tools/m098.py)\n' + '\n'.join(_p))
