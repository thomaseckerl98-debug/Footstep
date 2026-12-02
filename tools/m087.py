# Erzeugt migrations/087_erfahrung_feinschliff.sql – oberste Stufen brauchen mehr, Quests etwas weniger (Simulation: Großmeister aktiv ~5 Wochen)
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '087_erfahrung_feinschliff.sql'
_p.clear()
A = _p.append
A(r'''
-- Stufen: 40 / 120 / 260 / 480 / 800 / 1400 (bis „Geübt“ unverändert, danach steiler)
create or replace function public.fert_stufe(p_xp numeric) returns integer language sql immutable set search_path = public as $$
  select case when x >= 1400 then 6 when x >= 800 then 5 when x >= 480 then 4 when x >= 260 then 3 when x >= 120 then 2 when x >= 40 then 1 else 0 end
  from (select greatest(0, coalesce(p_xp, 0)) x) s;
$$;
create or replace function public.q_xp_basis(p_quest text) returns numeric language sql stable security definer set search_path = public as $$
  select (case t.art when 'haupt' then 3 when 'chronik' then 3 when 'welt' then 3 when 'ki' then 2.5 when 'brett' then 2 when 'erkundung' then 1.5 else 2 end)
         * (0.75 + 0.25 * coalesce(t.schwierigkeit, 2)) from quest_templates t where t.id = p_quest;
$$;
create or replace function public.q_xp_abschluss(p_quest text) returns numeric language sql stable security definer set search_path = public as $$
  select (case t.art when 'haupt' then 18 when 'chronik' then 18 when 'welt' then 18 when 'ki' then 12 when 'brett' then 4 when 'erkundung' then 3 else 6 end)
         * (0.75 + 0.25 * coalesce(t.schwierigkeit, 2)) from quest_templates t where t.id = p_quest;
$$;
''')
patch('q_abschluss_xp(bigint)', [
  ("case when makellos then 6 else 4 end, case when makellos then 30 else 20 end,", "case when makellos then 6 else 4 end, case when makellos then 25 else 15 end,"),
])
OUT.write_text('-- 087: Erfahrung Feinschliff (erzeugt von tools/m087.py)\n' + '\n'.join(_p))
