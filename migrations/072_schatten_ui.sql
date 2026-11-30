-- 072: Schatten der Gilde, Oberfläche (erzeugt von tools/m072.py)

create or replace function public.gilde_schatten() returns jsonb language sql stable security definer set search_path = public as $$ select gilde_druck_info(auth.uid()); $$;
grant execute on function public.gilde_schatten() to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_brett()'::regprocedure);
  if position($n0$'darf', me.rang in ('meister', 'gildenmeister'), 'schatten', gilde_druck_info(uid),$n0$ in d) = 0 then
    if position($o0$'darf', me.rang in ('meister', 'gildenmeister'),$o0$ in d) = 0 then raise exception 'Patch gilde_brett(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'darf', me.rang in ('meister', 'gildenmeister'),$o0$, $n0$'darf', me.rang in ('meister', 'gildenmeister'), 'schatten', gilde_druck_info(uid),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_status()'::regprocedure);
  if position($n0$'angebote', (select coalesce(json_agg(json_build_object('id', an.id, 'text', an.text, 'art', an.art))$n0$ in d) = 0 then
    if position($o0$'angebote', (select coalesce(json_agg(json_build_object('id', an.id, 'text', an.text))$o0$ in d) = 0 then raise exception 'Patch gilde_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'angebote', (select coalesce(json_agg(json_build_object('id', an.id, 'text', an.text))$o0$, $n0$'angebote', (select coalesce(json_agg(json_build_object('id', an.id, 'text', an.text, 'art', an.art))$n0$);
  end if;
  execute d;
end $p$;
