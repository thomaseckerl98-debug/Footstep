-- 055: Questweg mit Fortschritt (erzeugt von tools/m055.py)

update public.quest_templates set def = jsonb_set(def, '{zielort}', '"lauterquell"') where id = 'b_s_pass';

-- Ist eine Reise-Szene ein Rückweg? (Ziel ist das Dorf, oder Name/Text sprechen vom Heimweg)
create or replace function public.q_ist_rueck(p_quest text, p_szene text) returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(t.def->'szenen'->(t.def->'szenen'->p_szene->'reise'->>'weiter')->>'ort' = 'dorf', false)
      or p_szene ~* '(rueck|heim|zurueck)'
      or coalesce(t.def->'szenen'->p_szene->'reise'->>'text', '') ~* '(zurück|heimweg|rückweg|nach hause|ins tal hinab|steigst ins tal)'
  from quest_templates t where t.id = p_quest;
$$;
-- Gesamte Hin- und Rückreise einer Quest in Minuten (wie im Spiel verkürzt)
create or replace function public.q_hin_rueck(p_quest text) returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object('h', coalesce(sum(q_reise_min((s->'reise'->>'minuten')::numeric)) filter (where not q_ist_rueck(p_quest, k)), 0),
                            'r', coalesce(sum(q_reise_min((s->'reise'->>'minuten')::numeric)) filter (where q_ist_rueck(p_quest, k)), 0))
  from quest_templates t, jsonb_each(t.def->'szenen') e(k, s) where t.id = p_quest and s ? 'reise';
$$;
create or replace function public.q_u(p_hin numeric, p_back numeric, p_hr jsonb) returns numeric language sql immutable as $$
  select round(greatest(0, least(1, coalesce(p_hin, 0) / greatest(1, coalesce((p_hr->>'h')::numeric, 0))) * (1 - least(1, coalesce(p_back, 0) / greatest(1, coalesce(nullif((p_hr->>'r')::numeric, 0), (p_hr->>'h')::numeric, 1))))), 3);
$$;

-- Lage einer Quest auf der Karte: Start, Ziel, Fortschritt (von/bis, live)
create or replace function public.q_lage(p_run bigint) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare r quest_runs; t quest_templates; a welt_orte; zp jsonb; hr jsonb; u0 numeric; u1 numeric; ab timestamptz; bis timestamptz; ort text; tot numeric; d numeric; dv numeric; draussen_szene boolean;
begin
  select * into r from quest_runs where id = p_run; select * into t from quest_templates where id = r.quest_id;
  select * into a from welt_orte where id = coalesce(r.flags->>'start_ort', heim_ort(r.player_id));
  if a.id is null then return null; end if;
  zp := coalesce(q_pos(p_run, 100000), jsonb_build_object('x', a.x, 'y', a.y));
  ort := t.def->'szenen'->r.szene->>'ort';
  draussen_szene := coalesce(ort, 'dorf') <> 'dorf' and not (coalesce(t.def->'heim', '[]'::jsonb) ? r.szene);
  hr := q_hin_rueck(r.quest_id);
  if r.warte_bis is not null and r.warte_bis > now() and r.flags ? 'u_von' then
    u0 := (r.flags->>'u_von')::numeric; u1 := (r.flags->>'u')::numeric; ab := r.updated_at; bis := r.warte_bis;
  elsif r.flags ? 'u' then
    u0 := (r.flags->>'u')::numeric; u1 := u0;
  elsif (hr->>'h')::numeric > 0 then
    -- ältere Läufe ohne Fortschritt: aus den Gehminuten schätzen
    d := q_draussen(p_run);
    if r.warte_bis is not null and r.warte_bis > now() and r.flags ? 'pos_von' then
      dv := (r.flags->>'pos_von')::numeric; u0 := least(1, dv / (hr->>'h')::numeric); u1 := least(1, d / (hr->>'h')::numeric); ab := r.updated_at; bis := r.warte_bis;
    else u0 := least(1, d / (hr->>'h')::numeric); u1 := u0; end if;
  else
    u0 := 0; u1 := 0;
  end if;
  -- Quests ohne Reise-Szenen: in Szenen draußen geht man in der Zeit seit dem Aufbruch hinaus
  if draussen_szene and u0 = 0 and u1 = 0 and ab is null and (hr->>'h')::numeric = 0 then
    tot := greatest(3, sqrt(power((zp->>'x')::numeric - a.x, 2) + power((zp->>'y')::numeric - a.y, 2)) * 240 / 4000.0);
    u0 := 0; u1 := 1; ab := r.started_at; bis := r.started_at + make_interval(secs => tot * 60);
  end if;
  return jsonb_build_object('ax', a.x, 'ay', a.y, 'zx', (zp->>'x')::numeric, 'zy', (zp->>'y')::numeric, 'u0', u0, 'u1', u1, 'ab', ab, 'bis', bis, 'draussen', draussen_szene);
end $$;
create or replace function public.q_lage_pos(p_l jsonb, p_u numeric) returns jsonb language sql immutable as $$
  select jsonb_build_object('x', round((p_l->>'ax')::numeric + ((p_l->>'zx')::numeric - (p_l->>'ax')::numeric) * p_u), 'y', round((p_l->>'ay')::numeric + ((p_l->>'zy')::numeric - (p_l->>'ay')::numeric) * p_u));
$$;
-- Aktuelle Position (für den Heimweg nach Abbruch oder Ende)
create or replace function public.q_jetzt_pos(p_run bigint) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare l jsonb := q_lage(p_run); u numeric;
begin
  if l is null then return null; end if;
  u := (l->>'u1')::numeric;
  if l->>'ab' is not null and l->>'bis' is not null and (l->>'bis')::timestamptz > now() then
    u := (l->>'u0')::numeric + ((l->>'u1')::numeric - (l->>'u0')::numeric) * greatest(0, least(1, extract(epoch from (now() - (l->>'ab')::timestamptz)) / greatest(1, extract(epoch from ((l->>'bis')::timestamptz - (l->>'ab')::timestamptz)))));
  end if;
  return q_lage_pos(l, u);
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_enter(bigint,text)'::regprocedure);
  if position($n0$declare r quest_runs; sz jsonb; extra text := ''; m int; d numeric; zo text; rk boolean; hr jsonb; uo numeric; hin numeric; bk numeric; un numeric;$n0$ in d) = 0 then
    if position($o0$declare r quest_runs; sz jsonb; extra text := ''; m int; d numeric; zo text;$o0$ in d) = 0 then raise exception 'Patch q_enter(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare r quest_runs; sz jsonb; extra text := ''; m int; d numeric; zo text;$o0$, $n0$declare r quest_runs; sz jsonb; extra text := ''; m int; d numeric; zo text; rk boolean; hr jsonb; uo numeric; hin numeric; bk numeric; un numeric;$n0$);
  end if;
  if position($n1$    zo := (select def->'szenen'->(sz->'reise'->>'weiter')->>'ort' from quest_templates where id = r.quest_id);
    rk := coalesce(q_ist_rueck(r.quest_id, p_szene), false); hr := q_hin_rueck(r.quest_id);
    uo := coalesce((r.flags->>'u')::numeric, 0); hin := coalesce((r.flags->>'hin')::numeric, 0); bk := coalesce((r.flags->>'back')::numeric, 0);
    if uo = 0 and not rk then hin := 0; bk := 0; end if;
    if rk then bk := bk + m; else hin := hin + m; end if;
    un := case when zo = 'dorf' and r.flags->>'start_ort' is null then 0 else q_u(hin, bk, hr) end;
$n1$ in d) = 0 then
    if position($o1$    zo := (select def->'szenen'->(sz->'reise'->>'weiter')->>'ort' from quest_templates where id = r.quest_id);
$o1$ in d) = 0 then raise exception 'Patch q_enter(bigint,text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    zo := (select def->'szenen'->(sz->'reise'->>'weiter')->>'ort' from quest_templates where id = r.quest_id);
$o1$, $n1$    zo := (select def->'szenen'->(sz->'reise'->>'weiter')->>'ort' from quest_templates where id = r.quest_id);
    rk := coalesce(q_ist_rueck(r.quest_id, p_szene), false); hr := q_hin_rueck(r.quest_id);
    uo := coalesce((r.flags->>'u')::numeric, 0); hin := coalesce((r.flags->>'hin')::numeric, 0); bk := coalesce((r.flags->>'back')::numeric, 0);
    if uo = 0 and not rk then hin := 0; bk := 0; end if;
    if rk then bk := bk + m; else hin := hin + m; end if;
    un := case when zo = 'dorf' and r.flags->>'start_ort' is null then 0 else q_u(hin, bk, hr) end;
$n1$);
  end if;
  if position($n2$'draussen', case when zo = 'dorf' and flags->>'start_ort' is null then 0 else d + m end, 'u_von', uo, 'u', un, 'hin', hin, 'back', bk)$n2$ in d) = 0 then
    if position($o2$'draussen', case when zo = 'dorf' and flags->>'start_ort' is null then 0 else d + m end)$o2$ in d) = 0 then raise exception 'Patch q_enter(bigint,text): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'draussen', case when zo = 'dorf' and flags->>'start_ort' is null then 0 else d + m end)$o2$, $n2$'draussen', case when zo = 'dorf' and flags->>'start_ort' is null then 0 else d + m end, 'u_von', uo, 'u', un, 'hin', hin, 'back', bk)$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_abort(bigint)'::regprocedure);
  if position($n0$weg_pos = case when von is null then q_jetzt_pos(r.id) end$n0$ in d) = 0 then
    if position($o0$weg_pos = case when von is null then q_pos(r.id, d) end$o0$ in d) = 0 then raise exception 'Patch quest_abort(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$weg_pos = case when von is null then q_pos(r.id, d) end$o0$, $n0$weg_pos = case when von is null then q_jetzt_pos(r.id) end$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_heimweg(bigint,text)'::regprocedure);
  if position($n0$weg_pos = case when von is null then q_jetzt_pos(r.id) end$n0$ in d) = 0 then
    if position($o0$weg_pos = case when von is null then q_pos(r.id, d) end$o0$ in d) = 0 then raise exception 'Patch quest_heimweg(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$weg_pos = case when von is null then q_pos(r.id, d) end$o0$, $n0$weg_pos = case when von is null then q_jetzt_pos(r.id) end$n0$);
  end if;
  execute d;
end $p$;


-- Kartenfigur aus der Quest-Lage
create or replace function public.welt_spieler(p_uid uuid, p_ort text, p_ich boolean) returns json language plpgsql stable security definer set search_path = public as $$
declare q record; t numeric; l json; a welt_orte; b welt_orte; nm text; pos jsonb; lg jsonb; u0 numeric; u1 numeric; daheim boolean; jetzt jsonb;
begin
  nm := (select character_name from profiles where id = p_uid);
  l := spieler_lage(p_uid);
  if l->>'zustand' = 'weg' then
    select * into a from welt_orte where id = l->>'von'; select * into b from welt_orte where id = l->>'nach';
    pos := (select weg_pos from profiles where id = p_uid);
    t := least(1, greatest(0, extract(epoch from (now() - (l->>'ab')::timestamptz)) / greatest(60, extract(epoch from ((l->>'bis')::timestamptz - (l->>'ab')::timestamptz)))));
    return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', 'Auf dem Weg nach ' || b.name, 'art', 'weg', 'reist', true, 'bis', l->>'bis', 'ab', l->>'ab', 't', round(t, 3),
      'von_pos', json_build_object('x', coalesce((pos->>'x')::numeric, a.x), 'y', coalesce((pos->>'y')::numeric, a.y)), 'nach_pos', json_build_object('x', b.x, 'y', b.y),
      'pos', json_build_object('x', round(coalesce((pos->>'x')::numeric, a.x) + (b.x - coalesce((pos->>'x')::numeric, a.x)) * t), 'y', round(coalesce((pos->>'y')::numeric, a.y) + (b.y - coalesce((pos->>'y')::numeric, a.y)) * t))));
  elsif l->>'zustand' = 'ort' then
    select * into b from welt_orte where id = l->>'ort';
    return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', 'In ' || b.name, 'art', 'ort', 'reist', false, 'pos', json_build_object('x', b.x + 18, 'y', b.y + 26), 'ort_id', b.id));
  elsif l->>'zustand' = 'wahl' and l->>'ort' is not null then
    select * into b from welt_orte where id = l->>'ort';
    return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', l->>'titel', 'art', 'wahl', 'reist', false, 'pos', json_build_object('x', b.x + 18, 'y', b.y + 26)));
  end if;
  select r.id, r.szene, r.warte_bis, tp.titel, tp.art, tp.def->'szenen'->r.szene->>'ort' ort, coalesce(tp.def->>'zielort', tp.def->>'ziel') ziel, r.flags->>'start_ort' start_ort into q
    from quest_runs r join quest_templates tp on tp.id = r.quest_id where r.player_id = p_uid and (r.status = 'laeuft' or (r.status = 'fertig' and r.heimweg_offen)) order by r.status = 'laeuft' desc, q_nebenbei(r.quest_id), r.id desc limit 1;
  if q.id is null then return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', null); end if;
  lg := q_lage(q.id);
  if lg is null then return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', null); end if;
  u0 := (lg->>'u0')::numeric; u1 := (lg->>'u1')::numeric;
  daheim := q.start_ort is null and u0 < 0.02 and u1 < 0.02;
  jetzt := q_jetzt_pos(q.id);
  return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort,
    'unterwegs', json_build_object('titel', q.titel, 'art', q.art, 'ziel_art', coalesce(q.ort, 'wald'), 'ziel_ort', q.ziel, 'daheim', daheim,
      'von_pos', case when lg->>'ab' is not null then q_lage_pos(lg, u0) end, 'nach_pos', case when lg->>'ab' is not null then q_lage_pos(lg, u1) end,
      'ab', lg->>'ab', 'bis', lg->>'bis', 'pos', jetzt, 't', round(u1, 3),
      'reist', lg->>'bis' is not null and (lg->>'bis')::timestamptz > now(), 'minuten_weg', null));
end $$;

-- Laufende Quests mit Reisen: Fortschritt nachtragen (z. B. wer gerade über den Weißen Pass zurückkommt)
update public.quest_runs r set flags = r.flags || jsonb_build_object('hin', (q_hin_rueck(r.quest_id)->>'h')::numeric, 'back', round(extract(epoch from (r.warte_bis - r.updated_at)) / 60),
         'u_von', 1, 'u', q_u((q_hin_rueck(r.quest_id)->>'h')::numeric, round(extract(epoch from (r.warte_bis - r.updated_at)) / 60), q_hin_rueck(r.quest_id)))
  where r.status = 'laeuft' and not r.flags ? 'u' and r.warte_bis > now() and q_ist_rueck(r.quest_id, r.szene) and (q_hin_rueck(r.quest_id)->>'h')::numeric > 0;
update public.quest_runs r set flags = r.flags || jsonb_build_object('u', least(1, q_draussen(r.id) / (q_hin_rueck(r.quest_id)->>'h')::numeric), 'hin', q_draussen(r.id), 'back', 0)
  where r.status = 'laeuft' and not r.flags ? 'u' and (q_hin_rueck(r.quest_id)->>'h')::numeric > 0;
revoke execute on function public.q_ist_rueck(text, text), public.q_hin_rueck(text), public.q_lage(bigint), public.q_jetzt_pos(bigint) from public, anon, authenticated;
