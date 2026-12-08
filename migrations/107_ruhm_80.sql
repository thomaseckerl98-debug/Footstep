-- 107: Nebendörfer je 80 Ruhm (erzeugt von tools/m107.py)
create or replace function nebendorf_max(p_uid uuid) returns integer language sql stable security definer set search_path = public as $$
  select 1 + floor(coalesce((select ruhm from profiles where id = p_uid), 0) / 80.0)::int; $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.erobern_info(text)'::regprocedure);
  if position($n0$(mx * 80)$n0$ in d) = 0 then
    if position($o0$(mx * 120)$o0$ in d) = 0 then raise exception 'Patch erobern_info(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$(mx * 120)$o0$, $n0$(mx * 80)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ruhm_info()'::regprocedure);
  if position($n0$'naechstes_bei', mx * 80$n0$ in d) = 0 then
    if position($o0$'naechstes_bei', mx * 120$o0$ in d) = 0 then raise exception 'Patch ruhm_info(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'naechstes_bei', mx * 120$o0$, $n0$'naechstes_bei', mx * 80$n0$);
  end if;
  execute d;
end $p$;
