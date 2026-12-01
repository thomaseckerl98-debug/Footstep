# Erzeugt migrations/075_bauliste_eigene.sql – Aliase in dorf_bauliste 'eigene' eindeutig
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '075_bauliste_eigene.sql'
_p.clear()
alt = """(select json_build_object('name', a.name, 'bis', b.bis, 'ertrag', (select jsonb_object_agg(k, round(v::numeric * extract(epoch from (b.bis - b.start)) / 3600 * (1 + 0.15 * fert_bonus(uid, a.fert[1])))) from jsonb_each_text(a.ertrag) x(k, v) where k in ('holz', 'stein', 'nahrung', 'waren')))
               from beschaeftigung b join beschaeftigung_arten a on a.id = b.art where b.player_id = uid and b.ende_at is null)"""
neu = """(select json_build_object('name', ba.name, 'bis', bz.bis, 'ertrag', (select jsonb_object_agg(ek, round(ev::numeric * extract(epoch from (bz.bis - bz.start)) / 3600 * (1 + 0.15 * fert_bonus(uid, ba.fert[1])))) from jsonb_each_text(ba.ertrag) ex(ek, ev) where ek in ('holz', 'stein', 'nahrung', 'waren')))
               from beschaeftigung bz join beschaeftigung_arten ba on ba.id = bz.art where bz.player_id = uid and bz.ende_at is null order by bz.id desc limit 1)"""
patch('dorf_bauliste()', [(alt, neu)])
OUT.write_text('-- 075 (erzeugt von tools/m075.py)\n' + '\n'.join(_p))
