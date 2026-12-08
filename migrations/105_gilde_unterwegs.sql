-- 105: Gildenaufträge bewegen die Figur (erzeugt von tools/m105.py)
alter table gilde_missionen add column if not exists start_ort text;

-- Steht der Spieler gerade als Kämpfer in einer Schlacht, die noch nicht vorbei ist?
create or replace function gk_kaempft(p_uid uuid) returns text language sql stable security definer set search_path = public as $$
  select ort_name(s.ort) from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
   where t.player_id = p_uid and t.typ = 'spieler' and s.status <> 'vorbei' order by s.id desc limit 1 $$;

-- Wege eines Gildenauftrags: hin (höchstens 35 % der Dauer), dort, zurück (höchstens 35 %), daheim zum Ende
create or replace function gk_lage(p_m bigint) returns json language plpgsql stable security definer set search_path = public as $$
declare ms gilde_missionen; heim text; von text; hin int; rueck int; dauer numeric; hin_bis timestamptz; rueck_ab timestamptz; ph text; titel text;
begin
  select * into ms from gilde_missionen where id = p_m; if ms.id is null then return null; end if;
  heim := heim_ort(ms.spieler); von := coalesce(ms.start_ort, heim);
  dauer := extract(epoch from (ms.ende - ms.start)) / 60;
  hin := case when von = ms.ort then 0 else least(reise_minuten(von, ms.ort), round(dauer * 0.35)::int) end;
  rueck := case when heim = ms.ort then 0 else least(heim_halb(reise_minuten(ms.ort, heim)), round(dauer * 0.35)::int) end;
  hin_bis := ms.start + make_interval(mins => hin); rueck_ab := ms.ende - make_interval(mins => rueck);
  ph := case when now() < hin_bis then 'hin' when now() < rueck_ab then 'dort' else 'zurueck' end;
  titel := coalesce(gk_vorlagen()->ms.vorlage->>'titel', 'Gildenauftrag');
  return json_build_object('zustand', 'gilde', 'mission', ms.id, 'titel', titel, 'phase', ph, 'ort', ms.ort, 'ort_name', ort_name(ms.ort), 'heim', heim,
    'von', case ph when 'hin' then von when 'dort' then ms.ort else ms.ort end,
    'nach', case ph when 'zurueck' then heim else ms.ort end,
    'nach_name', ort_name(case ph when 'zurueck' then heim else ms.ort end),
    'ab', case ph when 'hin' then ms.start when 'dort' then hin_bis else rueck_ab end,
    'bis', case ph when 'hin' then hin_bis when 'dort' then rueck_ab else ms.ende end,
    'ende', ms.ende, 'reist', ph <> 'dort', 'begleiter', '[]'::json);
end $$;

-- Figur losschicken: Startort merken; nach dem Auftrag ist man daheim
create or replace function gk_spieler_los(p_m bigint) returns void language plpgsql security definer set search_path = public as $$
declare ms gilde_missionen; p profiles;
begin
  select * into ms from gilde_missionen where id = p_m; if ms.spieler is null then return; end if;
  select * into p from profiles where id = ms.spieler;
  if ms.start_ort is null then update gilde_missionen set start_ort = coalesce(p.aufenthalt, heim_ort(ms.spieler)) where id = p_m; end if;
  update profiles set aufenthalt = null, weg_von = ms.ort, weg_ab = ms.ende - interval '1 minute', weg_bis = ms.ende - interval '1 second', weg_pos = null where id = ms.spieler;
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.spieler_lage(uuid)'::regprocedure);
  if position($n0$  if exists (select 1 from gilde_missionen gm where gm.spieler = p_uid and gm.status = 'laeuft' and gm.ende > now()) then
    return gk_lage((select gm.id from gilde_missionen gm where gm.spieler = p_uid and gm.status = 'laeuft' and gm.ende > now() order by gm.ende desc limit 1));
  end if;
  select r.id, t.titel into f from quest_runs r$n0$ in d) = 0 then
    if position($o0$  select r.id, t.titel into f from quest_runs r$o0$ in d) = 0 then raise exception 'Patch spieler_lage(uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  select r.id, t.titel into f from quest_runs r$o0$, $n0$  if exists (select 1 from gilde_missionen gm where gm.spieler = p_uid and gm.status = 'laeuft' and gm.ende > now()) then
    return gk_lage((select gm.id from gilde_missionen gm where gm.spieler = p_uid and gm.status = 'laeuft' and gm.ende > now() order by gm.ende desc limit 1));
  end if;
  select r.id, t.titel into f from quest_runs r$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_spieler(uuid,text,boolean)'::regprocedure);
  if position($n0$  elsif l->>'zustand' = 'gilde' then
    select * into a from welt_orte where id = l->>'von'; select * into b from welt_orte where id = l->>'nach';
    if (l->>'reist')::boolean and a.id is not null and b.id is not null then
      t := least(1, greatest(0, extract(epoch from (now() - (l->>'ab')::timestamptz)) / greatest(60, extract(epoch from ((l->>'bis')::timestamptz - (l->>'ab')::timestamptz)))));
      return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'), 'art', 'gilde', 'reist', true, 'ab', l->>'ab', 'bis', l->>'bis', 't', round(t, 3),
        'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y), 'pos', json_build_object('x', round(a.x + (b.x - a.x) * t), 'y', round(a.y + (b.y - a.y) * t))));
    end if;
    return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'), 'art', 'gilde', 'reist', false, 'pos', json_build_object('x', b.x + 18, 'y', b.y + 26), 'ort_id', b.id));
  elsif l->>'zustand' = 'ort' then$n0$ in d) = 0 then
    if position($o0$  elsif l->>'zustand' = 'ort' then$o0$ in d) = 0 then raise exception 'Patch welt_spieler(uuid,text,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  elsif l->>'zustand' = 'ort' then$o0$, $n0$  elsif l->>'zustand' = 'gilde' then
    select * into a from welt_orte where id = l->>'von'; select * into b from welt_orte where id = l->>'nach';
    if (l->>'reist')::boolean and a.id is not null and b.id is not null then
      t := least(1, greatest(0, extract(epoch from (now() - (l->>'ab')::timestamptz)) / greatest(60, extract(epoch from ((l->>'bis')::timestamptz - (l->>'ab')::timestamptz)))));
      return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'), 'art', 'gilde', 'reist', true, 'ab', l->>'ab', 'bis', l->>'bis', 't', round(t, 3),
        'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y), 'pos', json_build_object('x', round(a.x + (b.x - a.x) * t), 'y', round(a.y + (b.y - a.y) * t))));
    end if;
    return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'), 'art', 'gilde', 'reist', false, 'pos', json_build_object('x', b.x + 18, 'y', b.y + 26), 'ort_id', b.id));
  elsif l->>'zustand' = 'ort' then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.spieler_unterwegs(uuid)'::regprocedure);
  if position($n0$  elsif l->>'zustand' = 'gilde' then l := l || jsonb_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'));
  elsif l->>'zustand' = 'ort' then$n0$ in d) = 0 then
    if position($o0$  elsif l->>'zustand' = 'ort' then$o0$ in d) = 0 then raise exception 'Patch spieler_unterwegs(uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  elsif l->>'zustand' = 'ort' then$o0$, $n0$  elsif l->>'zustand' = 'gilde' then l := l || jsonb_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'));
  elsif l->>'zustand' = 'ort' then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_mission_start(bigint,bigint[])'::regprocedure);
  if position($n0$      perform pruefe_frei();
      if gk_kaempft(uid) is not null then raise exception 'Du stehst in % als Kämpfer bereit. Erst nach dem Kampf kannst du mit der Gilde losziehen.', gk_kaempft(uid); end if;
      l := spieler_lage(uid);$n0$ in d) = 0 then
    if position($o0$      perform pruefe_frei();
      l := spieler_lage(uid);$o0$ in d) = 0 then raise exception 'Patch gilde_mission_start(bigint,bigint[]): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      perform pruefe_frei();
      l := spieler_lage(uid);$o0$, $n0$      perform pruefe_frei();
      if gk_kaempft(uid) is not null then raise exception 'Du stehst in % als Kämpfer bereit. Erst nach dem Kampf kannst du mit der Gilde losziehen.', gk_kaempft(uid); end if;
      l := spieler_lage(uid);$n0$);
  end if;
  if position($n1$p_mitglieder, sp, uid, ch, ende);
  if sp is not null then perform gk_spieler_los(currval(pg_get_serial_sequence('gilde_missionen', 'id'))); end if;$n1$ in d) = 0 then
    if position($o1$p_mitglieder, sp, uid, ch, ende);$o1$ in d) = 0 then raise exception 'Patch gilde_mission_start(bigint,bigint[]): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$p_mitglieder, sp, uid, ch, ende);$o1$, $n1$p_mitglieder, sp, uid, ch, ende);
  if sp is not null then perform gk_spieler_los(currval(pg_get_serial_sequence('gilde_missionen', 'id'))); end if;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_geheim_antwort(bigint,boolean)'::regprocedure);
  if position($n0$  if l->>'zustand' in ('daheim', 'ort') and gk_kaempft(uid) is null and not exists (select 1 from beschaeftigung bx where bx.player_id = uid and bx.ende_at is null) and not gk_unterwegs(me.id)$n0$ in d) = 0 then
    if position($o0$  if l->>'zustand' in ('daheim', 'ort') and not gk_unterwegs(me.id)$o0$ in d) = 0 then raise exception 'Patch gilde_geheim_antwort(bigint,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if l->>'zustand' in ('daheim', 'ort') and not gk_unterwegs(me.id)$o0$, $n0$  if l->>'zustand' in ('daheim', 'ort') and gk_kaempft(uid) is null and not exists (select 1 from beschaeftigung bx where bx.player_id = uid and bx.ende_at is null) and not gk_unterwegs(me.id)$n0$);
  end if;
  if position($n1$mit, sp, uid, ch, ende);
  if sp is not null then perform gk_spieler_los(currval(pg_get_serial_sequence('gilde_missionen', 'id'))); end if;$n1$ in d) = 0 then
    if position($o1$mit, sp, uid, ch, ende);$o1$ in d) = 0 then raise exception 'Patch gilde_geheim_antwort(bigint,boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$mit, sp, uid, ch, ende);$o1$, $n1$mit, sp, uid, ch, ende);
  if sp is not null then perform gk_spieler_los(currval(pg_get_serial_sequence('gilde_missionen', 'id'))); end if;$n1$);
  end if;
  execute d;
end $p$;

update gilde_missionen set start_ort = 'v4' where id = 28 and start_ort is null and status = 'laeuft';
select gk_spieler_los(m.id) from gilde_missionen m where m.status = 'laeuft' and m.spieler is not null and m.ende > now();