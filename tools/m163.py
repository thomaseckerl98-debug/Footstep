# Erzeugt migrations/163_abenteuer_route.sql
#  • Abenteuer-Reisen auf der Karte folgen den Straßen: welt_spieler gibt Startort, Ort der Geschichte und die
#    Anteile u0/u1 mit; der Kartenrechner legt die ganze Strecke über das Wegnetz (wie bei normalen Reisen) und
#    setzt die Figur anteilig darauf. Vorher lag jeder Abschnitt auf der Luftlinie, und nur der Abschnitt wurde geroutet.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '163_abenteuer_route.sql'
_p.clear()
patch('welt_spieler(uuid,text,boolean)', [(
  "'von_pos', case when lg->>'ab' is not null then q_lage_pos(lg, u0) end,",
  "'start_pos', json_build_object('x', (lg->>'ax')::numeric, 'y', (lg->>'ay')::numeric), 'ziel_pos', json_build_object('x', (lg->>'zx')::numeric, 'y', (lg->>'zy')::numeric), 'u0', u0, 'u1', u1,\n      'von_pos', case when lg->>'ab' is not null then q_lage_pos(lg, u0) end,")])
OUT.write_text('\n'.join(_p))
print('163', len('\n'.join(_p)))
