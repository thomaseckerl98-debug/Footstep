-- 110: Kampfdauer nach Schwere (erzeugt von tools/m110.py)
create or replace function kampf_dauer(p_schwer integer) returns integer language sql immutable set search_path = public as $$
  select case coalesce(p_schwer, 2) when 1 then 600 when 3 then 1200 else 900 end; $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_view(bigint)'::regprocedure);
  if position($n0$'dauer', case when sz->'minispiel'->>'art' = 'kampf' then kampf_dauer((sz->'minispiel'->>'schwer')::int) else (sz->'minispiel'->>'dauer')::int end,$n0$ in d) = 0 then
    if position($o0$'dauer', (sz->'minispiel'->>'dauer')::int,$o0$ in d) = 0 then raise exception 'Patch quest_view(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'dauer', (sz->'minispiel'->>'dauer')::int,$o0$, $n0$'dauer', case when sz->'minispiel'->>'art' = 'kampf' then kampf_dauer((sz->'minispiel'->>'schwer')::int) else (sz->'minispiel'->>'dauer')::int end,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_kampf(jsonb)'::regprocedure);
  if position($n0$select ceil(max(kampf_dauer((s.value->'minispiel'->>'schwer')::int)) / 60.0)::int$n0$ in d) = 0 then
    if position($o0$select ceil(max((s.value->'minispiel'->>'dauer')::numeric) / 60)::int$o0$ in d) = 0 then raise exception 'Patch q_kampf(jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select ceil(max((s.value->'minispiel'->>'dauer')::numeric) / 60)::int$o0$, $n0$select ceil(max(kampf_dauer((s.value->'minispiel'->>'schwer')::int)) / 60.0)::int$n0$);
  end if;
  execute d;
end $p$;
