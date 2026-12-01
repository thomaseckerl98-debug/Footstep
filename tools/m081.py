# Erzeugt migrations/081_ueben_15std.sql – Üben läuft immer bis zu 15 Stunden, Aufhören gibt anteilig
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '081_ueben_15std.sql'
_p.clear()
patch('beschaeftigung_start(text,integer)', [
  ("  if p_stunden is null or p_stunden < 1 or p_stunden > 12 then raise exception 'Zwischen 1 und 12 Stunden.'; end if;", "  -- Dauer ist fest: bis zu 15 Stunden (Migration 081)"),
  ("now() + make_interval(hours => p_stunden)", "now() + interval '15 hours'"),
])
_p.append("create or replace function public.beschaeftigung_start(p_art text) returns json language sql security definer set search_path = public as $$ select public.beschaeftigung_start(p_art, 15); $$;\ngrant execute on function public.beschaeftigung_start(text) to authenticated;")
OUT.write_text('-- 081 (erzeugt von tools/m081.py)\n' + '\n'.join(_p))
