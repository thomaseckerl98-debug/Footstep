-- 087: Erfahrung Feinschliff (erzeugt von tools/m087.py)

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

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_abschluss_xp(bigint)'::regprocedure);
  if position($n0$case when makellos then 6 else 4 end, case when makellos then 25 else 15 end,$n0$ in d) = 0 then
    if position($o0$case when makellos then 6 else 4 end, case when makellos then 30 else 20 end,$o0$ in d) = 0 then raise exception 'Patch q_abschluss_xp(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$case when makellos then 6 else 4 end, case when makellos then 30 else 20 end,$o0$, $n0$case when makellos then 6 else 4 end, case when makellos then 25 else 15 end,$n0$);
  end if;
  execute d;
end $p$;
