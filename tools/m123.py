# Erzeugt migrations/123_flag_einzeln.sql – Bugfix 09.12.2026: „cannot extract elements from a scalar“ in Kapitel 4
#  q_apply akzeptiert bei "flag" jetzt auch ein einzelnes Wort statt nur einer Liste.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '123_flag_einzeln.sql'
_p.clear()
patch('q_apply(bigint,jsonb)', [("from jsonb_array_elements_text(f->'flag') x)",
  "from jsonb_array_elements_text(case when jsonb_typeof(f->'flag') = 'array' then f->'flag' else jsonb_build_array(f->'flag') end) x)")])
OUT.write_text('-- 123: flag als Wort oder Liste (erzeugt von tools/m123.py)\n' + '\n'.join(_p))
