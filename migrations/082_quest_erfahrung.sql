-- 082: Quest-Erfahrung (erzeugt von tools/m082.py)

-- Grundwert je Questart: Hauptgeschichte und Weltereignisse lehren am meisten
create or replace function public.q_xp_basis(p_quest text) returns numeric language sql stable security definer set search_path = public as $$
  select case t.art when 'haupt' then 3 when 'chronik' then 3 when 'welt' then 3 when 'brett' then 2 else 1.5 end from quest_templates t where t.id = p_quest;
$$;

-- Erfahrung für eine Probe: Erfolg ×1,5, Misserfolg ×0,5; Bonus für Glanzleistung und für Erfolg gegen schlechte Chancen
create or replace function public.q_probe_xp(p_run bigint, p_skill text, p_ok boolean, p_wurf int, p_summe int, p_dc int) returns jsonb language plpgsql volatile security definer set search_path = public as $$
declare r quest_runs; b numeric; xp numeric; gruende text[] := '{}'; fl jsonb;
begin
  select * into r from quest_runs where id = p_run;
  b := coalesce(q_xp_basis(r.quest_id), 1.5);
  xp := b * case when p_ok then 1.5 else 0.5 end;
  if p_ok and (p_wurf = 20 or p_wurf + p_summe >= p_dc + 5) then xp := xp + b * 0.5; gruende := gruende || 'Glanzleistung'::text; end if;
  if p_ok and p_dc - p_summe >= 14 then xp := xp + b; gruende := gruende || 'gegen schlechte Chancen'::text; end if;
  if not p_ok then gruende := gruende || 'aus Fehlern gelernt'::text; end if;
  xp := round(xp, 1);
  perform fert_xp(r.player_id, p_skill, xp);
  fl := coalesce(r.flags->'fert_log', '{}'::jsonb);
  fl := jsonb_set(fl, array[p_skill], to_jsonb(coalesce((fl->>p_skill)::numeric, 0) + xp));
  update quest_runs set flags = flags || jsonb_build_object('fert_log', fl, 'fert_fehl', coalesce((flags->>'fert_fehl')::int, 0) + case when p_ok then 0 else 1 end) where id = p_run;
  return jsonb_build_object('xp', xp, 'gruende', to_jsonb(gruende));
end $$;

-- Abschluss: Bonus auf alle Fertigkeiten, die man in dieser Geschichte gebraucht hat; ohne Misserfolg +50 %
create or replace function public.q_abschluss_xp(p_run bigint) returns text language plpgsql volatile security definer set search_path = public as $$
declare r quest_runs; b numeric; fl jsonb; summe numeric; k text; v text; anteil numeric; teile text[] := '{}'; makellos boolean;
begin
  select * into r from quest_runs where id = p_run;
  if r.status <> 'fertig' or r.flags ? 'fert_bonus' then return ''; end if;
  fl := coalesce(r.flags->'fert_log', '{}'::jsonb);
  update quest_runs set flags = flags || '{"fert_bonus":true}' where id = p_run;
  if fl = '{}'::jsonb then return ''; end if;
  b := coalesce(q_xp_basis(r.quest_id), 1.5) * 2;
  makellos := coalesce((r.flags->>'fert_fehl')::int, 0) = 0;
  if makellos then b := b * 1.5; end if;
  select sum(value::numeric) into summe from jsonb_each_text(fl);
  for k, v in select * from jsonb_each_text(fl) loop
    anteil := round(b * v::numeric / greatest(0.1, summe) + 0.5, 1);
    perform fert_xp(r.player_id, k, anteil);
    teile := teile || (fert_name(k) || ' +' || replace((round(v::numeric + anteil, 1))::text, '.', ','));
  end loop;
  return 'Gelernt in dieser Geschichte: ' || array_to_string(teile, ', ') || ' Erfahrung' || case when makellos then ' (ohne einen Fehlschlag – Bonus!)' else '' end || '.';
end $$;


create or replace function public.fert_name(p text) returns text language sql immutable as $$
  select case p when 'anpacken' then 'Anpacken' when 'flink' then 'Flink' when 'heilkunde' then 'Heilkunde' when 'beruhigen' then 'Beruhigen' when 'einschuechtern' then 'Einschüchtern'
    when 'spuren' then 'Spuren lesen' when 'kampf' then 'Kampf' when 'ueberreden' then 'Überreden' when 'menschenkenntnis' then 'Menschenkenntnis' when 'altes_wissen' then 'Altes Wissen'
    when 'feilschen' then 'Feilschen' else initcap(replace(p, '_', ' ')) end;
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_choose(bigint,integer)'::regprocedure);
  if position($n0$hilfe text := null; gb int := 0; pxp jsonb; axp text;$n0$ in d) = 0 then
    if position($o0$hilfe text := null; gb int := 0;$o0$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$hilfe text := null; gb int := 0;$o0$, $n0$hilfe text := null; gb int := 0; pxp jsonb; axp text;$n0$);
  end if;
  if position($n1$  if o ? 'probe' then pxp := q_probe_xp(p_run, o->'probe'->>'id', ok, roll, (m->>'summe')::int, (m->>'dc')::int); res := jsonb_set(res, '{probe}', (res->'probe') || pxp); end if;$n1$ in d) = 0 then
    if position($o1$  if o ? 'probe' then perform fert_xp(r.player_id, o->'probe'->>'id', 0.3); end if;$o1$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  if o ? 'probe' then perform fert_xp(r.player_id, o->'probe'->>'id', 0.3); end if;$o1$, $n1$  if o ? 'probe' then pxp := q_probe_xp(p_run, o->'probe'->>'id', ok, roll, (m->>'summe')::int, (m->>'dc')::int); res := jsonb_set(res, '{probe}', (res->'probe') || pxp); end if;$n1$);
  end if;
  if position($n2$  if nxt is not null then extra := trim(extra || ' ' || q_enter(r.id, nxt)); end if;
  axp := q_abschluss_xp(r.id); if axp <> '' then extra := trim(coalesce(extra, '') || ' ' || axp); end if;$n2$ in d) = 0 then
    if position($o2$  if nxt is not null then extra := trim(extra || ' ' || q_enter(r.id, nxt)); end if;$o2$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$  if nxt is not null then extra := trim(extra || ' ' || q_enter(r.id, nxt)); end if;$o2$, $n2$  if nxt is not null then extra := trim(extra || ' ' || q_enter(r.id, nxt)); end if;
  axp := q_abschluss_xp(r.id); if axp <> '' then extra := trim(coalesce(extra, '') || ' ' || axp); end if;$n2$);
  end if;
  execute d;
end $p$;
