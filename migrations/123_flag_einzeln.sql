-- 123: flag als Wort oder Liste (erzeugt von tools/m123.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_apply(bigint,jsonb)'::regprocedure);
  if position($n0$from jsonb_array_elements_text(case when jsonb_typeof(f->'flag') = 'array' then f->'flag' else jsonb_build_array(f->'flag') end) x)$n0$ in d) = 0 then
    if position($o0$from jsonb_array_elements_text(f->'flag') x)$o0$ in d) = 0 then raise exception 'Patch q_apply(bigint,jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from jsonb_array_elements_text(f->'flag') x)$o0$, $n0$from jsonb_array_elements_text(case when jsonb_typeof(f->'flag') = 'array' then f->'flag' else jsonb_build_array(f->'flag') end) x)$n0$);
  end if;
  execute d;
end $p$;
