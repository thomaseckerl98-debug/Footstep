-- 126: Pferdestall, Reiterei, Belagerungswerkstatt (erzeugt von tools/m126.py)

alter table public.schlachten add column if not exists geraet text;

-- Reisetempo eines Dorfs: Pferdestall 2×, mit Pferdeknecht 2,5×
create or replace function public.reise_tempo_dorf(p_v bigint) returns numeric language sql stable security definer set search_path = public as $$
  select case when p_v is null then 1.0
              when layout_plot((select layout from villages where id = p_v), 'pferdestall') is null then 1.0
              when exists (select 1 from npcs n where n.village_id = p_v and n.tot_at is null and n.job = 'Pferdeknecht') then 2.5
              else 2.0 end $$;
create or replace function public.reise_tempo(p_uid uuid) returns numeric language sql stable security definer set search_path = public as $$
  select reise_tempo_dorf(mein_dorf(p_uid)) $$;
create or replace function public.reise_tempo_ort(p_ort text) returns numeric language sql stable security definer set search_path = public as $$
  select reise_tempo_dorf((select village_id from welt_orte where id = p_ort)) $$;
-- Minuten zu Fuß → Minuten mit dem Tempo des eigenen Dorfs
create or replace function public.rt_min(p_uid uuid, p_m integer) returns integer language sql stable security definer set search_path = public as $$
  select case when p_m is null or p_m <= 0 then p_m else greatest(1, ceil(p_m / reise_tempo(p_uid)))::int end $$;

-- Gildenauftrag: Hin- und Rückweg werden mit Pferden kürzer, die Arbeit vor Ort nicht
create or replace function public.gk_dauer_tempo(p_uid uuid, p_ort text, p_dauer integer) returns integer language plpgsql stable security definer set search_path = public as $$
declare heim text := heim_ort(p_uid); t numeric := reise_tempo(p_uid); hin int; rueck int;
begin
  if t <= 1 or heim is null or heim = p_ort then return p_dauer; end if;
  hin := least(reise_minuten(heim, p_ort), round(p_dauer * 0.35)::int);
  rueck := least(heim_halb(reise_minuten(p_ort, heim)), round(p_dauer * 0.35)::int);
  return greatest(10, round(p_dauer - (hin + rueck) * (1 - 1 / t)))::int;
end $$;

-- Belagerung: Vorbereitung 12 Std., mit Belagerungsgerät 18 Std.
create or replace function public.sch_prep_dauer(p_id bigint) returns interval language sql stable security definer set search_path = public as $$
  select interval '12 hours' + case when (select geraet from schlachten where id = p_id) is not null then interval '6 hours' else interval '0' end $$;
-- Wann das Heer vor dem Ziel ankommt: sonst nach der halben Vorbereitung (beritten schneller), mit Gerät erst 6 Std. vor Kampfbeginn
create or replace function public.sch_marsch_an(p_id bigint) returns timestamptz language sql stable security definer set search_path = public as $$
  select case when s.prep_ab is null or s.prep_bis is null then null
              when s.geraet is not null then s.prep_bis - interval '6 hours'
              else s.prep_ab + (s.prep_bis - s.prep_ab) / 2 / reise_tempo_ort(s.a_ort) end
  from schlachten s where s.id = p_id $$;

-- Katalog: Belagerungswerkstatt + Zeugmeister; Pferdestall bekommt seinen neuen Zweck
insert into public.eco_buildings (id, name, dat, size, kosten, arbeit, max_stufe, wohnraum, stimmung, schutz, lager, benoetigt, laut, zuzug, rolle, mehrfach, bonus) values
  ('belagerungswerkstatt', 'Belagerungswerkstatt', 'eine Belagerungswerkstatt', 'L', '{"holz": 180, "stein": 40, "waren": 10}'::jsonb, 300, 3, 0, 0, 1, '{}'::jsonb, array['zimmerei']::text[], true, 0, 'schutz', false, '{}'::jsonb)
on conflict (id) do update set name = excluded.name, dat = excluded.dat, size = excluded.size, kosten = excluded.kosten, arbeit = excluded.arbeit, max_stufe = excluded.max_stufe,
  schutz = excluded.schutz, benoetigt = excluded.benoetigt, laut = excluded.laut, rolle = excluded.rolle;
insert into public.eco_jobs (job, res, rate, gebaeude, saison, bau, holz_verbrauch) values ('Zeugmeister', 'schutz', 0.35, 'belagerungswerkstatt', null, 0.3, 0.1)
on conflict (job) do update set res = excluded.res, rate = excluded.rate, gebaeude = excluded.gebaeude, saison = excluded.saison, bau = excluded.bau, holz_verbrauch = excluded.holz_verbrauch;

-- Was ein Angriff aus dem eigenen Dorf mitbringen kann
create or replace function public.angriff_optionen() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); hv bigint := mein_dorf(uid); lay jsonb; holz numeric;
begin
  select layout into lay from villages where id = hv;
  select coalesce((res->>'holz')::numeric, 0) into holz from village_eco where village_id = hv;
  return json_build_object('werkstatt', layout_plot(lay, 'belagerungswerkstatt') is not null, 'holz', round(coalesce(holz, 0)), 'kosten', 60,
    'zeugmeister', exists (select 1 from npcs n where n.village_id = hv and n.tot_at is null and n.job = 'Zeugmeister'),
    'tempo', reise_tempo(uid));
end $$;

-- Angriff/Eroberung mit oder ohne Rammbock
create or replace function public.schlacht_angriff_mit(p_ziel text, p_erobern boolean, p_geraet boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); hv bigint := mein_dorf(uid); r json; sid bigint;
begin
  if p_geraet then
    if layout_plot((select layout from villages where id = hv), 'belagerungswerkstatt') is null then raise exception 'Für Rammböcke braucht dein Dorf eine Belagerungswerkstatt.'; end if;
    if coalesce((select (res->>'holz')::numeric from village_eco where village_id = hv), 0) < 60 then raise exception 'Für Rammbock und Gerät braucht ihr 60 Holz im Lager.'; end if;
  end if;
  r := case when p_erobern then schlacht_erobern_planen(p_ziel) else schlacht_angriff_planen(p_ziel) end;
  sid := (r->>'id')::bigint;
  if p_geraet and sid is not null and (select a_ort from schlachten where id = sid) is not null then
    perform eco_add(hv, '{"holz": -60}'::jsonb);
    update schlachten set geraet = 'ramme', prep_bis = prep_bis + interval '6 hours', ende_bis = ende_bis + interval '6 hours' where id = sid;
    r := (r::jsonb || jsonb_build_object('text', (r->>'text') || ' Rammbock und Belagerungsgerät rollen mit – langsam. Gekämpft wird erst nach 18 Stunden.'))::json;
  end if;
  return r;
end $$;
revoke execute on function public.schlacht_angriff_mit(text, boolean, boolean) from public, anon;
grant execute on function public.schlacht_angriff_mit(text, boolean, boolean) to authenticated;
revoke execute on function public.angriff_optionen() from public, anon;
grant execute on function public.angriff_optionen() to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_start(text)'::regprocedure);
  if position($n0$m := reise_minuten(von, ziel); if ziel = heim then m := heim_halb(m); end if; m := rt_min(uid, m);$n0$ in d) = 0 then
    if position($o0$m := reise_minuten(von, ziel); if ziel = heim then m := heim_halb(m); end if;$o0$ in d) = 0 then raise exception 'Patch reise_start(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$m := reise_minuten(von, ziel); if ziel = heim then m := heim_halb(m); end if;$o0$, $n0$m := reise_minuten(von, ziel); if ziel = heim then m := heim_halb(m); end if; m := rt_min(uid, m);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_umleiten_min(uuid,text)'::regprocedure);
  if position($n0$+ rt_min(p_uid, case when p_ziel = a.id then 0 when p_ziel = heim then heim_halb(reise_minuten(a.id, p_ziel)) else reise_minuten(a.id, p_ziel) end);$n0$ in d) = 0 then
    if position($o0$+ case when p_ziel = a.id then 0 when p_ziel = heim then heim_halb(reise_minuten(a.id, p_ziel)) else reise_minuten(a.id, p_ziel) end;$o0$ in d) = 0 then raise exception 'Patch reise_umleiten_min(uuid,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$+ case when p_ziel = a.id then 0 when p_ziel = heim then heim_halb(reise_minuten(a.id, p_ziel)) else reise_minuten(a.id, p_ziel) end;$o0$, $n0$+ rt_min(p_uid, case when p_ziel = a.id then 0 when p_ziel = heim then heim_halb(reise_minuten(a.id, p_ziel)) else reise_minuten(a.id, p_ziel) end);$n0$);
  end if;
  if position($n1$then 0.08 / reise_tempo(p_uid) else$n1$ in d) = 0 then
    if position($o1$then 0.08 else$o1$ in d) = 0 then raise exception 'Patch reise_umleiten_min(uuid,text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$then 0.08 else$o1$, $n1$then 0.08 / reise_tempo(p_uid) else$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_ziele()'::regprocedure);
  if position($n0$when o.id = heim then rt_min(auth.uid(), heim_halb(reise_minuten(von, o.id))) else rt_min(auth.uid(), reise_minuten(von, o.id)) end)$n0$ in d) = 0 then
    if position($o0$when o.id = heim then heim_halb(reise_minuten(von, o.id)) else reise_minuten(von, o.id) end)$o0$ in d) = 0 then raise exception 'Patch reise_ziele(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$when o.id = heim then heim_halb(reise_minuten(von, o.id)) else reise_minuten(von, o.id) end)$o0$, $n0$when o.id = heim then rt_min(auth.uid(), heim_halb(reise_minuten(von, o.id))) else rt_min(auth.uid(), reise_minuten(von, o.id)) end)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_reise_min(uuid,text)'::regprocedure);
  if position($n0$return coalesce(rt_min(p_uid, m), 0);$n0$ in d) = 0 then
    if position($o0$return coalesce(m, 0);$o0$ in d) = 0 then raise exception 'Patch sch_reise_min(uuid,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$return coalesce(m, 0);$o0$, $n0$return coalesce(rt_min(p_uid, m), 0);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_beitreten(bigint,text,text,bigint[],text)'::regprocedure);
  if position($n0$if von <> s.ort then m := rt_min(uid, reise_minuten(von, s.ort)); end if;$n0$ in d) = 0 then
    if position($o0$if von <> s.ort then m := reise_minuten(von, s.ort); end if;$o0$ in d) = 0 then raise exception 'Patch schlacht_beitreten(bigint,text,text,bigint[],text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if von <> s.ort then m := reise_minuten(von, s.ort); end if;$o0$, $n0$if von <> s.ort then m := rt_min(uid, reise_minuten(von, s.ort)); end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.hilfe_kaempfer(bigint,uuid,integer)'::regprocedure);
  if position($n0$m := rt_min(uid, reise_minuten(heim, s.ort));$n0$ in d) = 0 then
    if position($o0$m := reise_minuten(heim, s.ort);$o0$ in d) = 0 then raise exception 'Patch hilfe_kaempfer(bigint,uuid,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$m := reise_minuten(heim, s.ort);$o0$, $n0$m := rt_min(uid, reise_minuten(heim, s.ort));$n0$);
  end if;
  if position($n1$case when reise_tempo(uid) > 1 then ' satteln die Pferde und reiten nach ' else ' greifen zu Speer und Schild und marschieren nach ' end$n1$ in d) = 0 then
    if position($o1$' greifen zu Speer und Schild und marschieren nach '$o1$ in d) = 0 then raise exception 'Patch hilfe_kaempfer(bigint,uuid,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$' greifen zu Speer und Schild und marschieren nach '$o1$, $n1$case when reise_tempo(uid) > 1 then ' satteln die Pferde und reiten nach ' else ' greifen zu Speer und Schild und marschieren nach ' end$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.hilfe_senden(uuid,jsonb,jsonb,bigint[],text)'::regprocedure);
  if position($n0$min := greatest(10, rt_min(uid, reise_minuten(v_von, v_nach)));$n0$ in d) = 0 then
    if position($o0$min := greatest(10, reise_minuten(v_von, v_nach));$o0$ in d) = 0 then raise exception 'Patch hilfe_senden(uuid,jsonb,jsonb,bigint[],text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$min := greatest(10, reise_minuten(v_von, v_nach));$o0$, $n0$min := greatest(10, rt_min(uid, reise_minuten(v_von, v_nach)));$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_heimweg(bigint,text)'::regprocedure);
  if position($n0$if ziel = heim and q_misserfolg(r.id) then m := heim_halb(m); end if; m := rt_min(uid, m);$n0$ in d) = 0 then
    if position($o0$if ziel = heim and q_misserfolg(r.id) then m := heim_halb(m); end if;$o0$ in d) = 0 then raise exception 'Patch quest_heimweg(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if ziel = heim and q_misserfolg(r.id) then m := heim_halb(m); end if;$o0$, $n0$if ziel = heim and q_misserfolg(r.id) then m := heim_halb(m); end if; m := rt_min(uid, m);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_heimweg_info(bigint)'::regprocedure);
  if position($n0$if q_misserfolg(p_run) then hm := heim_halb(hm); end if; hm := rt_min(r.player_id, hm);$n0$ in d) = 0 then
    if position($o0$if q_misserfolg(p_run) then hm := heim_halb(hm); end if;$o0$ in d) = 0 then raise exception 'Patch q_heimweg_info(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if q_misserfolg(p_run) then hm := heim_halb(hm); end if;$o0$, $n0$if q_misserfolg(p_run) then hm := heim_halb(hm); end if; hm := rt_min(r.player_id, hm);$n0$);
  end if;
  if position($n1$rt_min(r.player_id, case when von is null then reise_minuten(heim, o.id) + greatest(5, round(d))::int else reise_minuten(von, o.id) end) m$n1$ in d) = 0 then
    if position($o1$case when von is null then reise_minuten(heim, o.id) + greatest(5, round(d))::int else reise_minuten(von, o.id) end m$o1$ in d) = 0 then raise exception 'Patch q_heimweg_info(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$case when von is null then reise_minuten(heim, o.id) + greatest(5, round(d))::int else reise_minuten(von, o.id) end m$o1$, $n1$rt_min(r.player_id, case when von is null then reise_minuten(heim, o.id) + greatest(5, round(d))::int else reise_minuten(von, o.id) end) m$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_abort(bigint)'::regprocedure);
  if position($n0$m := rt_min(uid, heim_halb(m));$n0$ in d) = 0 then
    if position($o0$m := heim_halb(m);$o0$ in d) = 0 then raise exception 'Patch quest_abort(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$m := heim_halb(m);$o0$, $n0$m := rt_min(uid, heim_halb(m));$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_enter(bigint,text)'::regprocedure);
  if position($n0$warte_bis = now() + make_interval(mins => rt_min(r.player_id, m)),$n0$ in d) = 0 then
    if position($o0$warte_bis = now() + make_interval(mins => m),$o0$ in d) = 0 then raise exception 'Patch q_enter(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$warte_bis = now() + make_interval(mins => m),$o0$, $n0$warte_bis = now() + make_interval(mins => rt_min(r.player_id, m)),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_view(bigint)'::regprocedure);
  if position($n0$'reise_min', (select rt_min(r.player_id, q_reise_eff(r.id, x)) from$n0$ in d) = 0 then
    if position($o0$'reise_min', (select q_reise_eff(r.id, x) from$o0$ in d) = 0 then raise exception 'Patch quest_view(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'reise_min', (select q_reise_eff(r.id, x) from$o0$, $n0$'reise_min', (select rt_min(r.player_id, q_reise_eff(r.id, x)) from$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_dauer(text)'::regprocedure);
  if position($n0$return json_build_object('min', coalesce(rt_min(auth.uid(), mn), 0), 'max', rt_min(auth.uid(), mx), 'heimweg', rt_min(auth.uid(), hm), 'tempo', reise_tempo(auth.uid()),$n0$ in d) = 0 then
    if position($o0$return json_build_object('min', coalesce(mn, 0), 'max', mx, 'heimweg', hm,$o0$ in d) = 0 then raise exception 'Patch quest_dauer(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$return json_build_object('min', coalesce(mn, 0), 'max', mx, 'heimweg', hm,$o0$, $n0$return json_build_object('min', coalesce(rt_min(auth.uid(), mn), 0), 'max', rt_min(auth.uid(), mx), 'heimweg', rt_min(auth.uid(), hm), 'tempo', reise_tempo(auth.uid()),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.anwerbung_planen(uuid,text,text,text,timestamp with time zone)'::regprocedure);
  if position($n0$an := t + make_interval(mins => rt_min(p_uid, reise_minuten(cur.id, nx.id)));$n0$ in d) = 0 then
    if position($o0$an := t + make_interval(mins => reise_minuten(cur.id, nx.id));$o0$ in d) = 0 then raise exception 'Patch anwerbung_planen(uuid,text,text,text,timestamp with time zone): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$an := t + make_interval(mins => reise_minuten(cur.id, nx.id));$o0$, $n0$an := t + make_interval(mins => rt_min(p_uid, reise_minuten(cur.id, nx.id)));$n0$);
  end if;
  if position($n1$rt_min(p_uid, heim_halb(reise_minuten(fund, p_heim)))$n1$ in d) = 0 then
    if position($o1$heim_halb(reise_minuten(fund, p_heim))$o1$ in d) = 0 then raise exception 'Patch anwerbung_planen(uuid,text,text,text,timestamp with time zone): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$heim_halb(reise_minuten(fund, p_heim))$o1$, $n1$rt_min(p_uid, heim_halb(reise_minuten(fund, p_heim)))$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.anwerbung_abbrechen()'::regprocedure);
  if position($n0$m := rt_min(uid, heim_halb(greatest(10, round(sqrt(power(hx.x - px, 2) + power(hx.y - py, 2)) / 4000.0 * 240))::int));$n0$ in d) = 0 then
    if position($o0$m := heim_halb(greatest(10, round(sqrt(power(hx.x - px, 2) + power(hx.y - py, 2)) / 4000.0 * 240))::int);$o0$ in d) = 0 then raise exception 'Patch anwerbung_abbrechen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$m := heim_halb(greatest(10, round(sqrt(power(hx.x - px, 2) + power(hx.y - py, 2)) / 4000.0 * 240))::int);$o0$, $n0$m := rt_min(uid, heim_halb(greatest(10, round(sqrt(power(hx.x - px, 2) + power(hx.y - py, 2)) / 4000.0 * 240))::int));$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_mission_start(bigint,bigint[])'::regprocedure);
  if position($n0$ende := now() + make_interval(mins => gk_dauer_tempo(uid, k.ort, k.dauer_min));$n0$ in d) = 0 then
    if position($o0$ende := now() + make_interval(mins => k.dauer_min);$o0$ in d) = 0 then raise exception 'Patch gilde_mission_start(bigint,bigint[]): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$ende := now() + make_interval(mins => k.dauer_min);$o0$, $n0$ende := now() + make_interval(mins => gk_dauer_tempo(uid, k.ort, k.dauer_min));$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gk_lage(bigint)'::regprocedure);
  if position($n0$least(rt_min(ms.von, reise_minuten(von, ms.ort)), round(dauer * 0.35)::int)$n0$ in d) = 0 then
    if position($o0$least(reise_minuten(von, ms.ort), round(dauer * 0.35)::int)$o0$ in d) = 0 then raise exception 'Patch gk_lage(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$least(reise_minuten(von, ms.ort), round(dauer * 0.35)::int)$o0$, $n0$least(rt_min(ms.von, reise_minuten(von, ms.ort)), round(dauer * 0.35)::int)$n0$);
  end if;
  if position($n1$least(rt_min(ms.von, heim_halb(reise_minuten(ms.ort, heim))), round(dauer * 0.35)::int)$n1$ in d) = 0 then
    if position($o1$least(heim_halb(reise_minuten(ms.ort, heim)), round(dauer * 0.35)::int)$o1$ in d) = 0 then raise exception 'Patch gk_lage(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$least(heim_halb(reise_minuten(ms.ort, heim)), round(dauer * 0.35)::int)$o1$, $n1$least(rt_min(ms.von, heim_halb(reise_minuten(ms.ort, heim))), round(dauer * 0.35)::int)$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_auftrag_vorschau(text,text)'::regprocedure);
  if position($n0$'minuten', rt_min(uid, reise_minuten(heim_ort(uid), p_ziel))$n0$ in d) = 0 then
    if position($o0$'minuten', reise_minuten(heim_ort(uid), p_ziel)$o0$ in d) = 0 then raise exception 'Patch gilde_auftrag_vorschau(text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'minuten', reise_minuten(heim_ort(uid), p_ziel)$o0$, $n0$'minuten', rt_min(uid, reise_minuten(heim_ort(uid), p_ziel))$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.handel_dauer(text,text)'::regprocedure);
  if position($n0$coalesce(reise_minuten(p_a, p_b), 120)) / 240.0) / greatest(reise_tempo_ort(p_a), reise_tempo_ort(p_b))$n0$ in d) = 0 then
    if position($o0$coalesce(reise_minuten(p_a, p_b), 120)) / 240.0)$o0$ in d) = 0 then raise exception 'Patch handel_dauer(text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$coalesce(reise_minuten(p_a, p_b), 120)) / 240.0)$o0$, $n0$coalesce(reise_minuten(p_a, p_b), 120)) / 240.0) / greatest(reise_tempo_ort(p_a), reise_tempo_ort(p_b))$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_start(bigint)'::regprocedure);
  if position($n0$prep_bis = now() + sch_prep_dauer(p_id), ende_bis = now() + sch_prep_dauer(p_id) + interval '24 hours'$n0$ in d) = 0 then
    if position($o0$prep_bis = now() + interval '12 hours', ende_bis = now() + interval '36 hours'$o0$ in d) = 0 then raise exception 'Patch sch_start(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$prep_bis = now() + interval '12 hours', ende_bis = now() + interval '36 hours'$o0$, $n0$prep_bis = now() + sch_prep_dauer(p_id), ende_bis = now() + sch_prep_dauer(p_id) + interval '24 hours'$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$when now() < sch_marsch_an(s.id) then s.a_name || ' zieht' || case when s.geraet is not null then ' mit Rammbock und Belagerungsgerät' else '' end || ' gegen ' || o.name || '.'$n0$ in d) = 0 then
    if position($o0$when now() < s.prep_ab + (s.prep_bis - s.prep_ab) / 2 then s.a_name || ' zieht gegen ' || o.name || '.'$o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$when now() < s.prep_ab + (s.prep_bis - s.prep_ab) / 2 then s.a_name || ' zieht gegen ' || o.name || '.'$o0$, $n0$when now() < sch_marsch_an(s.id) then s.a_name || ' zieht' || case when s.geraet is not null then ' mit Rammbock und Belagerungsgerät' else '' end || ' gegen ' || o.name || '.'$n0$);
  end if;
  if position($n1$case when s.status <> 'kampf' then sch_marsch_an(s.id) end marsch_an$n1$ in d) = 0 then
    if position($o1$case when s.status <> 'kampf' then s.prep_ab + (s.prep_bis - s.prep_ab) / 2 end marsch_an$o1$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$case when s.status <> 'kampf' then s.prep_ab + (s.prep_bis - s.prep_ab) / 2 end marsch_an$o1$, $n1$case when s.status <> 'kampf' then sch_marsch_an(s.id) end marsch_an$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$  -- Rammbock und Belagerungsgerät (nur bei Belagerungen); mit Zeugmeister noch wuchtiger
  if s.geraet is not null and s.art = 'belagerung' then
    f := f || jsonb_build_object('text', 'Rammbock und Belagerungsgerät' || case when exists (select 1 from npcs n where n.village_id = (select village_id from welt_orte where id = s.a_ort) and n.tot_at is null and n.job = 'Zeugmeister') then ' (vom Zeugmeister gebaut)' else '' end,
      'pp', -(5 + 2 * coalesce((select mauer from welt_orte where id = s.v_ort), 0)
              + case when exists (select 1 from npcs n where n.village_id = (select village_id from welt_orte where id = s.a_ort) and n.tot_at is null and n.job = 'Zeugmeister') then 3 else 0 end));
  end if;
  -- Reiterei: auf offenem Feld stark, bei Belagerungen nutzlos
  if s.art = 'feldschlacht' then
    for x in select z.seite, sum(z.pp) pp, string_agg(z.nm, ', ') nm from (
               select distinct on (t.seite, q.vid) t.seite, q.vid, case when reise_tempo_dorf(q.vid) >= 2.5 then 6 else 4 end pp, v.name nm
                 from schlacht_teilnehmer t
                 cross join lateral (select case when t.player_id is not null then mein_dorf(t.player_id)
                                                 else (select w.village_id from welt_orte w where w.name = t.herkunft and w.village_id is not null limit 1) end vid) q
                 join villages v on v.id = q.vid
                where t.schlacht_id = p_id and t.abgezogen is null and t.modus <> 'geheim' and reise_tempo_dorf(q.vid) > 1) z group by z.seite loop
      f := f || jsonb_build_object('text', 'Berittene aus ' || x.nm, 'pp', case when x.seite = 'V' then least(12, x.pp) else -least(12, x.pp) end);
    end loop;
  end if;
  return f;
end$n0$ in d) = 0 then
    if position($o0$  return f;
end$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  return f;
end$o0$, $n0$  -- Rammbock und Belagerungsgerät (nur bei Belagerungen); mit Zeugmeister noch wuchtiger
  if s.geraet is not null and s.art = 'belagerung' then
    f := f || jsonb_build_object('text', 'Rammbock und Belagerungsgerät' || case when exists (select 1 from npcs n where n.village_id = (select village_id from welt_orte where id = s.a_ort) and n.tot_at is null and n.job = 'Zeugmeister') then ' (vom Zeugmeister gebaut)' else '' end,
      'pp', -(5 + 2 * coalesce((select mauer from welt_orte where id = s.v_ort), 0)
              + case when exists (select 1 from npcs n where n.village_id = (select village_id from welt_orte where id = s.a_ort) and n.tot_at is null and n.job = 'Zeugmeister') then 3 else 0 end));
  end if;
  -- Reiterei: auf offenem Feld stark, bei Belagerungen nutzlos
  if s.art = 'feldschlacht' then
    for x in select z.seite, sum(z.pp) pp, string_agg(z.nm, ', ') nm from (
               select distinct on (t.seite, q.vid) t.seite, q.vid, case when reise_tempo_dorf(q.vid) >= 2.5 then 6 else 4 end pp, v.name nm
                 from schlacht_teilnehmer t
                 cross join lateral (select case when t.player_id is not null then mein_dorf(t.player_id)
                                                 else (select w.village_id from welt_orte w where w.name = t.herkunft and w.village_id is not null limit 1) end vid) q
                 join villages v on v.id = q.vid
                where t.schlacht_id = p_id and t.abgezogen is null and t.modus <> 'geheim' and reise_tempo_dorf(q.vid) > 1) z group by z.seite loop
      f := f || jsonb_build_object('text', 'Berittene aus ' || x.nm, 'pp', case when x.seite = 'V' then least(12, x.pp) else -least(12, x.pp) end);
    end loop;
  end if;
  return f;
end$n0$);
  end if;
  execute d;
end $p$;
