# Erzeugt migrations/114_aufgaben_hintergrund.sql – Entscheidung 08.12.2026: Vorbereitungsaufgaben laufen im Hintergrund und blockieren nichts
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '114_aufgaben_hintergrund.sql'
_p.clear()
patch('pruefe_frei()', [("  if exists (select 1 from schlacht_aufgaben where player_id = auth.uid() and not fertig and bis > now()) then raise exception 'Du bist gerade mit der Kampfvorbereitung beschäftigt.'; end if;\n",
  "  -- (seit 114: Vorbereitungsaufgaben laufen im Hintergrund weiter)\n")])
patch('schlacht_autoreise_tick()', [("    if exists (select 1 from schlacht_aufgaben where player_id = r.uid and not fertig and bis > now()) then continue; end if;\n", "")])
OUT.write_text('-- 114: Vorbereitungsaufgaben blockieren nichts mehr (erzeugt von tools/m114.py)\n' + '\n'.join(_p))
