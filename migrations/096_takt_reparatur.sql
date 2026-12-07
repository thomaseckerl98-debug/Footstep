-- 096: Takt-Reparatur (erzeugt von tools/m096.py)
create table if not exists tick_fehler (id bigserial primary key, at timestamptz not null default now(), wo text not null, text text);
alter table tick_fehler enable row level security;
create or replace function tick_fehler_merken(p_wo text, p_text text) returns void language plpgsql security definer set search_path = public as $$
begin
  insert into tick_fehler (wo, text) values (p_wo, left(p_text, 500));
  delete from tick_fehler where at < now() - interval '30 days';
end $$;
create or replace function amt_tick_all() returns void language plpgsql security definer set search_path = public as $$
declare v record;
begin
  begin perform schlachten_pruefen(true); exception when others then perform tick_fehler_merken('schlachten_pruefen', sqlerrm); end;
  begin perform gilde_pruefen(); exception when others then perform tick_fehler_merken('gilde_pruefen', sqlerrm); end;
  begin perform amt_wahlen_pruefen(); exception when others then perform tick_fehler_merken('amt_wahlen_pruefen', sqlerrm); end;
  for v in select id from villages loop
    begin perform amt_tick(v.id); exception when others then perform tick_fehler_merken('amt_tick ' || v.id, sqlerrm); end;
  end loop;
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$exists (select 1 from sch_betroffen(p_id) bt(uid) join profiles p on p.id = bt.uid where p.ausblick_bis > now())$n0$ in d) = 0 then
    if position($o0$exists (select 1 from sch_betroffen(p_id) x join profiles p on p.id = x where p.ausblick_bis > now())$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$exists (select 1 from sch_betroffen(p_id) x join profiles p on p.id = x where p.ausblick_bis > now())$o0$, $n0$exists (select 1 from sch_betroffen(p_id) bt(uid) join profiles p on p.id = bt.uid where p.ausblick_bis > now())$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$  for s in select id from schlachten where status = 'angekuendigt' and erstellt < now() - interval '48 hours' loop begin perform sch_start(s.id); exception when others then perform tick_fehler_merken('sch_start ' || s.id, sqlerrm); end; end loop;$n0$ in d) = 0 then
    if position($o0$  for s in select id from schlachten where status = 'angekuendigt' and erstellt < now() - interval '48 hours' loop perform sch_start(s.id); end loop;$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  for s in select id from schlachten where status = 'angekuendigt' and erstellt < now() - interval '48 hours' loop perform sch_start(s.id); end loop;$o0$, $n0$  for s in select id from schlachten where status = 'angekuendigt' and erstellt < now() - interval '48 hours' loop begin perform sch_start(s.id); exception when others then perform tick_fehler_merken('sch_start ' || s.id, sqlerrm); end; end loop;$n0$);
  end if;
  if position($n1$  for s in select id from schlachten where status = 'kampf' loop begin perform sch_aufloesen_wenn(s.id); exception when others then perform tick_fehler_merken('sch_aufloesen ' || s.id, sqlerrm); end; end loop;$n1$ in d) = 0 then
    if position($o1$  for s in select id from schlachten where status = 'kampf' loop perform sch_aufloesen_wenn(s.id); end loop;$o1$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  for s in select id from schlachten where status = 'kampf' loop perform sch_aufloesen_wenn(s.id); end loop;$o1$, $n1$  for s in select id from schlachten where status = 'kampf' loop begin perform sch_aufloesen_wenn(s.id); exception when others then perform tick_fehler_merken('sch_aufloesen ' || s.id, sqlerrm); end; end loop;$n1$);
  end if;
  if position($n2$  begin perform kriege_pruefen(); exception when others then perform tick_fehler_merken('kriege_pruefen', sqlerrm); end;
  begin perform reiche_tick(); exception when others then perform tick_fehler_merken('reiche_tick', sqlerrm); end;
  begin perform handel_tick(); exception when others then perform tick_fehler_merken('handel_tick', sqlerrm); end;
  begin perform nebendoerfer_tick(); exception when others then perform tick_fehler_merken('nebendoerfer_tick', sqlerrm); end;
  begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;$n2$ in d) = 0 then
    if position($o2$  perform kriege_pruefen();
  perform reiche_tick();
  perform handel_tick();
  perform nebendoerfer_tick();
  perform rang_schnappschuss();$o2$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$  perform kriege_pruefen();
  perform reiche_tick();
  perform handel_tick();
  perform nebendoerfer_tick();
  perform rang_schnappschuss();$o2$, $n2$  begin perform kriege_pruefen(); exception when others then perform tick_fehler_merken('kriege_pruefen', sqlerrm); end;
  begin perform reiche_tick(); exception when others then perform tick_fehler_merken('reiche_tick', sqlerrm); end;
  begin perform handel_tick(); exception when others then perform tick_fehler_merken('handel_tick', sqlerrm); end;
  begin perform nebendoerfer_tick(); exception when others then perform tick_fehler_merken('nebendoerfer_tick', sqlerrm); end;
  begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'fuehrung', (select case when a.meister_typ = 'spieler' then coalesce((select pm.character_name from profiles pm where pm.id = a.meister_player), 'ein Spieler') || ' (Dorfmeister)'$n0$ in d) = 0 then
    if position($o0$'fuehrung', (select case when a.meister_typ = 'spieler' then p.character_name || ' (Dorfmeister)'$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'fuehrung', (select case when a.meister_typ = 'spieler' then p.character_name || ' (Dorfmeister)'$o0$, $n0$'fuehrung', (select case when a.meister_typ = 'spieler' then coalesce((select pm.character_name from profiles pm where pm.id = a.meister_player), 'ein Spieler') || ' (Dorfmeister)'$n0$);
  end if;
  execute d;
end $p$;
