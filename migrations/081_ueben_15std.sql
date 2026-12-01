-- 081 (erzeugt von tools/m081.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.beschaeftigung_start(text,integer)'::regprocedure);
  if position($n0$  -- Dauer ist fest: bis zu 15 Stunden (Migration 081)$n0$ in d) = 0 then
    if position($o0$  if p_stunden is null or p_stunden < 1 or p_stunden > 12 then raise exception 'Zwischen 1 und 12 Stunden.'; end if;$o0$ in d) = 0 then raise exception 'Patch beschaeftigung_start(text,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if p_stunden is null or p_stunden < 1 or p_stunden > 12 then raise exception 'Zwischen 1 und 12 Stunden.'; end if;$o0$, $n0$  -- Dauer ist fest: bis zu 15 Stunden (Migration 081)$n0$);
  end if;
  if position($n1$now() + interval '15 hours'$n1$ in d) = 0 then
    if position($o1$now() + make_interval(hours => p_stunden)$o1$ in d) = 0 then raise exception 'Patch beschaeftigung_start(text,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$now() + make_interval(hours => p_stunden)$o1$, $n1$now() + interval '15 hours'$n1$);
  end if;
  execute d;
end $p$;

create or replace function public.beschaeftigung_start(p_art text) returns json language sql security definer set search_path = public as $$ select public.beschaeftigung_start(p_art, 15); $$;
grant execute on function public.beschaeftigung_start(text) to authenticated;