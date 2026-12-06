-- 089: Geschichten nur einmal, Einführung (erzeugt von tools/m089.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_list()'::regprocedure);
  if position($n0$       where t.art = 'haupt' and t.fundort is null and not exists (select 1 from quest_runs q0 where q0.player_id = uid and q0.quest_id = t.id and q0.status = 'fertig') and$n0$ in d) = 0 then
    if position($o0$       where t.art = 'haupt' and t.fundort is null and$o0$ in d) = 0 then raise exception 'Patch quest_list(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$       where t.art = 'haupt' and t.fundort is null and$o0$, $n0$       where t.art = 'haupt' and t.fundort is null and not exists (select 1 from quest_runs q0 where q0.player_id = uid and q0.quest_id = t.id and q0.status = 'fertig') and$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ort_besuch(text)'::regprocedure);
  if position($n0$from quest_templates t where t.art = 'haupt' and q_welt_ok(t.voraussetzung) and not exists (select 1 from quest_runs q0 where q0.player_id = uid and q0.quest_id = t.id and q0.status = 'fertig') and (t.fundort = o.id$n0$ in d) = 0 then
    if position($o0$from quest_templates t where t.art = 'haupt' and q_welt_ok(t.voraussetzung) and (t.fundort = o.id$o0$ in d) = 0 then raise exception 'Patch ort_besuch(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from quest_templates t where t.art = 'haupt' and q_welt_ok(t.voraussetzung) and (t.fundort = o.id$o0$, $n0$from quest_templates t where t.art = 'haupt' and q_welt_ok(t.voraussetzung) and not exists (select 1 from quest_runs q0 where q0.player_id = uid and q0.quest_id = t.id and q0.status = 'fertig') and (t.fundort = o.id$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_start(text,bigint[])'::regprocedure);
  if position($n0$  if exists (select 1 from quest_runs where player_id = auth.uid() and status = 'laeuft' and not q_nebenbei(quest_id)) then raise exception 'Du bist schon unterwegs'; end if;
  if exists (select 1 from quest_runs where player_id = auth.uid() and quest_id = p_quest and status = 'fertig') then raise exception 'Diese Geschichte hast du schon erlebt.'; end if;$n0$ in d) = 0 then
    if position($o0$  if exists (select 1 from quest_runs where player_id = auth.uid() and status = 'laeuft' and not q_nebenbei(quest_id)) then raise exception 'Du bist schon unterwegs'; end if;$o0$ in d) = 0 then raise exception 'Patch quest_start(text,bigint[]): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if exists (select 1 from quest_runs where player_id = auth.uid() and status = 'laeuft' and not q_nebenbei(quest_id)) then raise exception 'Du bist schon unterwegs'; end if;$o0$, $n0$  if exists (select 1 from quest_runs where player_id = auth.uid() and status = 'laeuft' and not q_nebenbei(quest_id)) then raise exception 'Du bist schon unterwegs'; end if;
  if exists (select 1 from quest_runs where player_id = auth.uid() and quest_id = p_quest and status = 'fertig') then raise exception 'Diese Geschichte hast du schon erlebt.'; end if;$n0$);
  end if;
  execute d;
end $p$;


alter table public.profiles add column if not exists gelernt text[] not null default '{}';
alter table public.profiles add column if not exists einfuehrung_gefragt boolean not null default false;

create or replace function public.einfuehrung_status() returns json language sql stable security definer set search_path = public as $$
  select json_build_object('gelernt', coalesce(gelernt, '{}'), 'gefragt', einfuehrung_gefragt) from profiles where id = auth.uid();
$$;
create or replace function public.einfuehrung_gelernt(p_id text, p_ja boolean default true) returns json language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Nicht angemeldet'; end if;
  if coalesce(p_id, '') !~ '^[a-z_]{2,30}$' then raise exception 'Unbekannter Teil'; end if;
  update profiles set gelernt = case when p_ja then (select array_agg(distinct x) from unnest(gelernt || p_id) x) else array_remove(gelernt, p_id) end, einfuehrung_gefragt = true where id = auth.uid();
  return einfuehrung_status();
end $$;
create or replace function public.einfuehrung_gefragt() returns void language sql security definer set search_path = public as $$
  update profiles set einfuehrung_gefragt = true where id = auth.uid();
$$;
revoke all on function public.einfuehrung_status(), public.einfuehrung_gelernt(text, boolean), public.einfuehrung_gefragt() from anon;
grant execute on function public.einfuehrung_status(), public.einfuehrung_gelernt(text, boolean), public.einfuehrung_gefragt() to authenticated;
