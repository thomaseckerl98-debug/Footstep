-- 083: Mehr Wohnraum, Segen für große Taten (erzeugt von tools/m083.py)
update public.eco_buildings set wohnraum = 2 where id = 'grubenhaus';
update public.eco_buildings set wohnraum = 3 where id = 'huette';
update public.eco_buildings set wohnraum = 6 where id = 'wohnhaus';
update public.eco_buildings set wohnraum = 8 where id = 'steinhaus';
update public.eco_buildings set wohnraum = 6 where id = 'gesindehaus';
update public.eco_buildings set wohnraum = 6 where id = 'bauernhof';
update public.eco_buildings set wohnraum = 10 where id = 'langhaus';
update public.eco_buildings set wohnraum = 8 where id = 'herrenhaus';
update public.eco_buildings set wohnraum = 3 where id = 'gasthaus';
update public.eco_buildings set wohnraum = 6 where id = 'kaserne';
do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_rates(bigint,text)'::regprocedure);
  if position($n0$wohn := wohn + floor(b.wohnraum * (1 + 0.5 * (lv - 1)));$n0$ in d) = 0 then
    if position($o0$wohn := wohn + floor(b.wohnraum * (1 + 0.34 * (lv - 1)));$o0$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$wohn := wohn + floor(b.wohnraum * (1 + 0.34 * (lv - 1)));$o0$, $n0$wohn := wohn + floor(b.wohnraum * (1 + 0.5 * (lv - 1)));$n0$);
  end if;
  execute d;
end $p$;


-- Wirkung eines Ausbaus: zeigt den echten Zuwachs an Wohnraum für diese Stufe
create or replace function public.dv_wirkung(b eco_buildings, p_stufe int) returns text language sql stable security definer set search_path = public as $$
  select case when b.wohnraum > 0 and coalesce(p_stufe, 1) > 1 then
    replace(dv_wirkung(b), '+' || b.wohnraum || ' Wohnraum',
      '+' || (floor(b.wohnraum * (1 + 0.5 * (p_stufe - 1))) - floor(b.wohnraum * (1 + 0.5 * (p_stufe - 2))))::int || ' Wohnraum')
  else dv_wirkung(b) end;
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$'wirkung', dv_wirkung(b, coalesce((x->>'stufe')::int, 1)),$n0$ in d) = 0 then
    if position($o0$'wirkung', dv_wirkung(b),$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'wirkung', dv_wirkung(b),$o0$, $n0$'wirkung', dv_wirkung(b, coalesce((x->>'stufe')::int, 1)),$n0$);
  end if;
  execute d;
end $p$;


create table if not exists public.fert_segen (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  quelle text not null,
  titel text not null,
  skills text[] not null,
  faktor numeric not null default 2,
  ab timestamptz not null default now(),
  bis timestamptz not null,
  einmal numeric not null default 0,
  ref text not null,
  unique (player_id, ref)
);
create index if not exists fert_segen_aktiv on public.fert_segen (player_id, bis);
alter table public.fert_segen enable row level security;
revoke all on public.fert_segen from anon, authenticated;

-- Erfahrung ohne Segen (Üben, Einmal-Boni)
create or replace function public.fert_xp_roh(p_uid uuid, p_id text, p_h numeric) returns void language sql security definer set search_path = public as $$
  insert into fertigkeiten (player_id, id, xp) values (p_uid, p_id, greatest(0, p_h)) on conflict (player_id, id) do update set xp = fertigkeiten.xp + greatest(0, excluded.xp);
$$;
create or replace function public.fert_segen_faktor(p_uid uuid, p_id text) returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(max(faktor), 1) from fert_segen where player_id = p_uid and p_id = any(skills) and bis > now();
$$;
-- Erfahrung aus Abenteuern, Gilde, Schlachten: zählt bei aktivem Segen doppelt
create or replace function public.fert_xp(p_uid uuid, p_id text, p_h numeric) returns void language sql security definer set search_path = public as $$
  select fert_xp_roh(p_uid, p_id, p_h * fert_segen_faktor(p_uid, p_id));
$$;

create or replace function public.fert_namen(p text[]) returns text language sql immutable as $$
  select case when coalesce(array_length(p, 1), 0) <= 1 then coalesce(fert_name(p[1]), '')
    else (select string_agg(fert_name(x), ', ') from unnest(p[1:array_length(p, 1) - 1]) x) || ' und ' || fert_name(p[array_length(p, 1)]) end;
$$;

create or replace function public.fert_segen_geben(p_uid uuid, p_quelle text, p_titel text, p_skills text[], p_tage numeric, p_einmal numeric, p_ref text, p_text text default null)
returns text language plpgsql volatile security definer set search_path = public as $$
declare sk text[]; k text; n int; b timestamptz; ein numeric; txt text;
begin
  sk := array(select distinct x from unnest(coalesce(p_skills, '{}')) x where coalesce(x, '') <> '' order by 1);
  n := coalesce(array_length(sk, 1), 0);
  if p_uid is null or n = 0 then return ''; end if;
  b := now() + make_interval(secs => round(p_tage * 86400)::int);
  insert into fert_segen (player_id, quelle, titel, skills, bis, einmal, ref) values (p_uid, p_quelle, p_titel, sk, b, p_einmal, p_ref)
    on conflict (player_id, ref) do nothing;
  if not found then return ''; end if;
  ein := round(p_einmal / n, 1);
  foreach k in array sk loop perform fert_xp_roh(p_uid, k, ein); end loop;
  txt := 'Sofort +' || replace(ein::text, '.', ',') || ' Erfahrung in ' || fert_namen(sk) || '. Bis '
    || to_char(b at time zone 'Europe/Berlin', 'DD.MM., HH24') || ' Uhr zählt jede Erfahrung darin doppelt (außer beim Üben).';
  perform hinweis_neu(p_uid, 'info', 'Segen: ' || p_titel, coalesce(p_text || ' ', '') || txt, jsonb_build_object('segen', p_ref));
  return 'Segen „' || p_titel || '“: ' || txt;
end $$;

create or replace function public.fert_segen_liste(p_uid uuid) returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('titel', titel, 'quelle', quelle, 'skills', skills, 'bis', bis, 'faktor', faktor) order by bis), '[]'::json)
  from fert_segen where player_id = p_uid and bis > now();
$$;

-- Proben: Segen sichtbar in der Würfelzeile
create or replace function public.q_probe_xp(p_run bigint, p_skill text, p_ok boolean, p_wurf int, p_summe int, p_dc int) returns jsonb language plpgsql volatile security definer set search_path = public as $$
declare r quest_runs; b numeric; xp numeric; gruende text[] := '{}'; fl jsonb; mf numeric;
begin
  select * into r from quest_runs where id = p_run;
  b := coalesce(q_xp_basis(r.quest_id), 1);
  xp := b * case when p_ok then 1.5 else 0.5 end;
  if p_ok and (p_wurf = 20 or p_wurf + p_summe >= p_dc + 5) then xp := xp + b * 0.5; gruende := gruende || 'Glanzleistung'::text; end if;
  if p_ok and p_dc - p_summe >= 14 then xp := xp + b; gruende := gruende || 'gegen schlechte Chancen'::text; end if;
  if not p_ok then gruende := gruende || 'aus Fehlern gelernt'::text; end if;
  mf := fert_segen_faktor(r.player_id, p_skill);
  if mf > 1 then xp := xp * mf; gruende := gruende || 'Segen ×2'::text; end if;
  xp := round(xp, 1);
  perform fert_xp_roh(r.player_id, p_skill, xp);
  fl := coalesce(r.flags->'fert_log', '{}'::jsonb);
  fl := jsonb_set(fl, array[p_skill], to_jsonb(coalesce((fl->>p_skill)::numeric, 0) + xp));
  update quest_runs set flags = flags || jsonb_build_object('fert_log', fl, 'fert_fehl', coalesce((flags->>'fert_fehl')::int, 0) + case when p_ok then 0 else 1 end) where id = p_run;
  return jsonb_build_object('xp', xp, 'gruende', to_jsonb(gruende));
end $$;

-- Abschluss: Bonus (mit Segen ×2), danach Segen für große Geschichten
create or replace function public.q_abschluss_xp(p_run bigint) returns text language plpgsql volatile security definer set search_path = public as $$
declare r quest_runs; b numeric; fl jsonb; summe numeric; k text; v text; anteil numeric; teile text[] := '{}'; makellos boolean; t quest_templates; sg text := '';
begin
  select * into r from quest_runs where id = p_run;
  if r.status <> 'fertig' or r.flags ? 'fert_bonus' then return ''; end if;
  fl := coalesce(r.flags->'fert_log', '{}'::jsonb);
  update quest_runs set flags = flags || '{"fert_bonus":true}' where id = p_run;
  if fl = '{}'::jsonb then return ''; end if;
  select * into t from quest_templates where id = r.quest_id;
  b := coalesce(q_xp_basis(r.quest_id), 1) * 2;
  makellos := coalesce((r.flags->>'fert_fehl')::int, 0) = 0;
  if makellos then b := b * 1.5; end if;
  select sum(value::numeric) into summe from jsonb_each_text(fl);
  for k, v in select * from jsonb_each_text(fl) loop
    anteil := round((b * v::numeric / greatest(0.1, summe) + 0.5) * fert_segen_faktor(r.player_id, k), 1);
    perform fert_xp_roh(r.player_id, k, anteil);
    teile := teile || (fert_name(k) || ' +' || replace((round(v::numeric + anteil, 1))::text, '.', ','));
  end loop;
  if t.art in ('haupt', 'chronik', 'welt') then
    sg := fert_segen_geben(r.player_id, 'quest', coalesce(t.titel, 'Eine große Geschichte'), array(select jsonb_object_keys(fl)),
      case when makellos then 6 else 4 end, case when makellos then 12 else 8 end, 'quest:' || r.id, 'Für den Abschluss von „' || coalesce(t.titel, 'einer großen Geschichte') || '“.');
  elsif makellos then
    sg := fert_segen_geben(r.player_id, 'quest', coalesce(t.titel, 'Ein sauberer Auftrag'), array(select jsonb_object_keys(fl)), 3, 4, 'quest:' || r.id,
      'Für „' || coalesce(t.titel, 'einen Auftrag') || '“ ohne einen einzigen Fehlschlag.');
  end if;
  return 'Gelernt in dieser Geschichte: ' || array_to_string(teile, ', ') || ' Erfahrung' || case when makellos then ' (ohne einen Fehlschlag – Bonus!)' else '' end || '.'
    || case when sg <> '' then ' ' || sg else '' end;
end $$;

-- Gerettete Leben: Segen auf Heilkunde und die Fertigkeiten dieser Geschichte
create or replace function public.q_gerettet(p_run bigint, p_rollen jsonb) returns void language plpgsql security definer set search_path = public as $$
declare r quest_runs; k text; nid bigint; namen text[] := '{}';
begin
  select * into r from quest_runs where id = p_run;
  for k in select jsonb_array_elements_text(p_rollen) loop
    nid := (r.rollen->k->>'id')::bigint;
    if nid is not null then
      insert into npc_relations (npc_id, player_id, sympathy, loyalty, lebensretter) values (nid, r.player_id, 20, 40, true)
        on conflict (npc_id, player_id) do update set lebensretter = true;
      namen := namen || coalesce((select name from npcs where id = nid), r.rollen->k->>'name');
    end if;
  end loop;
  if array_length(namen, 1) > 0 then
    perform fert_segen_geben(r.player_id, 'rettung', 'Lebensretter', array['heilkunde'] || array(select jsonb_object_keys(coalesce(r.flags->'fert_log', '{}'::jsonb))),
      5, 10, 'rettung:' || p_run, 'Du hast ' || array_to_string(namen, ' und ') || ' das Leben gerettet.');
  end if;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen(bigint)'::regprocedure);
  if position($n0$    if ruhm_pl > 0 then update profiles set ruhm = ruhm + ruhm_pl where id = x.player_id; end if;
    if (x.sd = 'V') = vsieg then
      perform fert_segen_geben(x.player_id, 'schlacht', case s.art when 'zweikampf' then 'Sieg im Zweikampf' when 'belagerung' then case when vsieg then 'Belagerung abgewehrt' else 'Belagerung gewonnen' end else 'Sieg bei ' || ort_name(s.ort) end,
        case when s.art = 'zweikampf' then array['kampf', 'einschuechtern'] else array['kampf', 'flink'] end,
        case when fall = 'wunder' then 8 when s.art = 'zweikampf' then 4 else 5 end, case when fall = 'wunder' then 18 when s.art = 'zweikampf' then 8 else 12 end,
        'schlacht:' || p_id, case when fall = 'wunder' then 'Ein Sieg gegen alle Erwartung.' else 'Du warst dabei, als es darauf ankam.' end);
    end if;$n0$ in d) = 0 then
    if position($o0$    if ruhm_pl > 0 then update profiles set ruhm = ruhm + ruhm_pl where id = x.player_id; end if;$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if ruhm_pl > 0 then update profiles set ruhm = ruhm + ruhm_pl where id = x.player_id; end if;$o0$, $n0$    if ruhm_pl > 0 then update profiles set ruhm = ruhm + ruhm_pl where id = x.player_id; end if;
    if (x.sd = 'V') = vsieg then
      perform fert_segen_geben(x.player_id, 'schlacht', case s.art when 'zweikampf' then 'Sieg im Zweikampf' when 'belagerung' then case when vsieg then 'Belagerung abgewehrt' else 'Belagerung gewonnen' end else 'Sieg bei ' || ort_name(s.ort) end,
        case when s.art = 'zweikampf' then array['kampf', 'einschuechtern'] else array['kampf', 'flink'] end,
        case when fall = 'wunder' then 8 when s.art = 'zweikampf' then 4 else 5 end, case when fall = 'wunder' then 18 when s.art = 'zweikampf' then 8 else 12 end,
        'schlacht:' || p_id, case when fall = 'wunder' then 'Ein Sieg gegen alle Erwartung.' else 'Du warst dabei, als es darauf ankam.' end);
    end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_kampf_ende(bigint,boolean)'::regprocedure);
  if position($n0$    perform fert_xp(uid, 'kampf', 4);
    perform fert_segen_geben(uid, 'fehde', 'Für ' || ort_name(fuer) || ' gekämpft', array['kampf'], 3, 5, 'fehde:' || e.id, null);$n0$ in d) = 0 then
    if position($o0$    perform fert_xp(uid, 'kampf', 4);$o0$ in d) = 0 then raise exception 'Patch welt_kampf_ende(bigint,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    perform fert_xp(uid, 'kampf', 4);$o0$, $n0$    perform fert_xp(uid, 'kampf', 4);
    perform fert_segen_geben(uid, 'fehde', 'Für ' || ort_name(fuer) || ' gekämpft', array['kampf'], 3, 5, 'fehde:' || e.id, null);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.hochzeit_pruefen()'::regprocedure);
  if position($n0$      update hochzeiten set begonnen = true where id = h.id;
      perform fert_segen_geben(h.a, 'hochzeit', 'Frisch vermählt', array['ueberreden', 'menschenkenntnis', 'beruhigen'], 8, 15, 'hochzeit:' || h.id, 'Zur Hochzeit mit ' || nb || '.');
      perform fert_segen_geben(h.b, 'hochzeit', 'Frisch vermählt', array['ueberreden', 'menschenkenntnis', 'beruhigen'], 8, 15, 'hochzeit:' || h.id, 'Zur Hochzeit mit ' || na || '.');$n0$ in d) = 0 then
    if position($o0$      update hochzeiten set begonnen = true where id = h.id;$o0$ in d) = 0 then raise exception 'Patch hochzeit_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      update hochzeiten set begonnen = true where id = h.id;$o0$, $n0$      update hochzeiten set begonnen = true where id = h.id;
      perform fert_segen_geben(h.a, 'hochzeit', 'Frisch vermählt', array['ueberreden', 'menschenkenntnis', 'beruhigen'], 8, 15, 'hochzeit:' || h.id, 'Zur Hochzeit mit ' || nb || '.');
      perform fert_segen_geben(h.b, 'hochzeit', 'Frisch vermählt', array['ueberreden', 'menschenkenntnis', 'beruhigen'], 8, 15, 'hochzeit:' || h.id, 'Zur Hochzeit mit ' || na || '.');$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.hochzeit_mitfeiern(text)'::regprocedure);
  if position($n0$  if neu and uid not in (h.a, h.b) then
    perform fert_segen_geben(uid, 'hochzeit', 'Hochzeitsgast', array['ueberreden', 'menschenkenntnis'], 3, 5, 'hochzeit:' || h.id, 'Du hast mit ' || (select character_name from profiles where id = h.b) || ' und ' || (select character_name from profiles where id = h.a) || ' gefeiert.');$n0$ in d) = 0 then
    if position($o0$  if neu and uid not in (h.a, h.b) then$o0$ in d) = 0 then raise exception 'Patch hochzeit_mitfeiern(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if neu and uid not in (h.a, h.b) then$o0$, $n0$  if neu and uid not in (h.a, h.b) then
    perform fert_segen_geben(uid, 'hochzeit', 'Hochzeitsgast', array['ueberreden', 'menschenkenntnis'], 3, 5, 'hochzeit:' || h.id, 'Du hast mit ' || (select character_name from profiles where id = h.b) || ' und ' || (select character_name from profiles where id = h.a) || ' gefeiert.');$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.beschaeftigung_abschluss(uuid,boolean)'::regprocedure);
  if position($n0$    perform fert_xp_roh(p_uid, f, h * case when i = 1 then 1 else 0.5 end);$n0$ in d) = 0 then
    if position($o0$    perform fert_xp(p_uid, f, h * case when i = 1 then 1 else 0.5 end);$o0$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    perform fert_xp(p_uid, f, h * case when i = 1 then 1 else 0.5 end);$o0$, $n0$    perform fert_xp_roh(p_uid, f, h * case when i = 1 then 1 else 0.5 end);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.beschaeftigung_status()'::regprocedure);
  if position($n0$    'segen', fert_segen_liste(uid),
    'fertigkeiten', (select coalesce(json_object_agg(f.id,$n0$ in d) = 0 then
    if position($o0$    'fertigkeiten', (select coalesce(json_object_agg(f.id,$o0$ in d) = 0 then raise exception 'Patch beschaeftigung_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    'fertigkeiten', (select coalesce(json_object_agg(f.id,$o0$, $n0$    'segen', fert_segen_liste(uid),
    'fertigkeiten', (select coalesce(json_object_agg(f.id,$n0$);
  end if;
  execute d;
end $p$;
