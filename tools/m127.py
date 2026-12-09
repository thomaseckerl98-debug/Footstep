# Erzeugt migrations/127_krieg_karte.sql – Kriegs-Fehden auf der Karte bekommen Stand und Kriegsende
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '127_krieg_karte.sql'
_p.clear()
patch('welt_karte()', [("json_build_object('id', id, 'ort', ort, 'ziel', ziel, 'art', art, 'text', text, 'von', von, 'bis', bis) order by von desc), '[]'::json) from welt_ereignisse where bis > now() and not erledigt)",
  "json_build_object('id', id, 'ort', ort, 'ziel', ziel, 'art', art, 'text', text, 'von', von, 'bis', bis, 'krieg', case when ref like 'krieg:%' then (select json_build_object('a', krieg_reich_name(k.a_reich), 'b', krieg_reich_name(k.b_reich), 'siege_a', k.siege_a, 'siege_b', k.siege_b, 'schlachten', k.schlachten, 'beginn', k.beginn, 'spaetestens', k.beginn + interval '14 days') from welt_kriege k where k.id = substring(ref from 7)::bigint and k.status = 'aktiv') end) order by von desc), '[]'::json) from welt_ereignisse where bis > now() and not erledigt)")])
OUT.write_text('-- 127: Krieg auf der Karte (erzeugt von tools/m127.py)\n' + '\n'.join(_p))
