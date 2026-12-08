# Erzeugt migrations/110_kampfdauer.sql – Entscheidung 08.12.2026: Story-Kämpfe dauern 10/15/20 Min. je nach Schwere (1/2/3)
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '110_kampfdauer.sql'
_p.clear()
_p.append(r'''create or replace function kampf_dauer(p_schwer integer) returns integer language sql immutable set search_path = public as $$
  select case coalesce(p_schwer, 2) when 1 then 600 when 3 then 1200 else 900 end; $$;''')
patch('quest_view(bigint)', [("'dauer', (sz->'minispiel'->>'dauer')::int,",
  "'dauer', case when sz->'minispiel'->>'art' = 'kampf' then kampf_dauer((sz->'minispiel'->>'schwer')::int) else (sz->'minispiel'->>'dauer')::int end,")])
patch('q_kampf(jsonb)', [("select ceil(max((s.value->'minispiel'->>'dauer')::numeric) / 60)::int",
  "select ceil(max(kampf_dauer((s.value->'minispiel'->>'schwer')::int)) / 60.0)::int")])
OUT.write_text('-- 110: Kampfdauer nach Schwere (erzeugt von tools/m110.py)\n' + '\n'.join(_p))
