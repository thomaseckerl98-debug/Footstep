do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_spieler(uuid,text,boolean)'::regprocedure);
  if position($n0$'start_pos', json_build_object('x', (lg->>'ax')::numeric, 'y', (lg->>'ay')::numeric), 'ziel_pos', json_build_object('x', (lg->>'zx')::numeric, 'y', (lg->>'zy')::numeric), 'u0', u0, 'u1', u1,
      'von_pos', case when lg->>'ab' is not null then q_lage_pos(lg, u0) end,$n0$ in d) = 0 then
    if position($o0$'von_pos', case when lg->>'ab' is not null then q_lage_pos(lg, u0) end,$o0$ in d) = 0 then raise exception 'Patch welt_spieler(uuid,text,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'von_pos', case when lg->>'ab' is not null then q_lage_pos(lg, u0) end,$o0$, $n0$'start_pos', json_build_object('x', (lg->>'ax')::numeric, 'y', (lg->>'ay')::numeric), 'ziel_pos', json_build_object('x', (lg->>'zx')::numeric, 'y', (lg->>'zy')::numeric), 'u0', u0, 'u1', u1,
      'von_pos', case when lg->>'ab' is not null then q_lage_pos(lg, u0) end,$n0$);
  end if;
  execute d;
end $p$;
