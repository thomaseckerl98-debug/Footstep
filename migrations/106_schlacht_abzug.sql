-- 106: Schlacht frei verlassen, es zählt wer zum Beginn da ist (erzeugt von tools/m106.py)
alter table schlacht_teilnehmer add column if not exists abgezogen timestamptz;

create or replace function sch_vor_ort(p_uid uuid, p_ort text) returns boolean language plpgsql stable security definer set search_path = public as $$
declare l json := spieler_lage(p_uid);
begin
  return (l->>'zustand' = 'ort' and l->>'ort' = p_ort) or (l->>'zustand' = 'daheim' and l->>'heim' = p_ort) or (l->>'zustand' = 'weg' and l->>'nach' = p_ort);
end $$;

-- Nur Kämpfe, die noch nicht begonnen haben: dort hält einen die Liste (zählt nur, wer zum Beginn da ist)
create or replace function gk_kaempft(p_uid uuid) returns text language sql stable security definer set search_path = public as $$
  select ort_name(s.ort) from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
   where t.player_id = p_uid and t.typ = 'spieler' and t.modus in ('offen', 'hinterhalt') and t.abgezogen is null and s.status in ('angekuendigt', 'vorbereitung') order by s.id desc limit 1 $$;

-- Zum Kampfbeginn: wer nicht vor Ort ist, ist abgezogen
create or replace function sch_abzug(p_id bigint) returns int language plpgsql security definer set search_path = public as $$
declare s schlachten; t record; n int := 0; on_ text;
begin
  select * into s from schlachten where id = p_id; if s.id is null then return 0; end if;
  on_ := ort_name(s.ort);
  for t in select x.id, x.player_id from schlacht_teilnehmer x where x.schlacht_id = p_id and x.typ = 'spieler' and x.player_id is not null and x.modus in ('offen', 'hinterhalt') and x.abgezogen is null loop
    continue when sch_vor_ort(t.player_id, s.ort);
    update schlacht_teilnehmer set abgezogen = now() where id = t.id;
    perform ansehen_add(t.player_id, -2, 'Vor der Schlacht um ' || on_ || ' abgezogen');
    perform hinweis_neu(t.player_id, 'info', 'Nicht dabei in ' || on_,
      'Als der Kampf um ' || on_ || ' begann, warst du nicht dort. Du zählst nicht mit – und wer auf dich gezählt hatte, redet darüber.', jsonb_build_object('schlacht', p_id, 'abzug', true));
    n := n + 1;
  end loop;
  return n;
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$  perform sch_abzug(sx.id) from schlachten sx where sx.status = 'vorbereitung' and sx.prep_bis <= now();
  update schlachten set status = 'kampf' where status = 'vorbereitung' and prep_bis <= now();$n0$ in d) = 0 then
    if position($o0$  update schlachten set status = 'kampf' where status = 'vorbereitung' and prep_bis <= now();$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  update schlachten set status = 'kampf' where status = 'vorbereitung' and prep_bis <= now();$o0$, $n0$  perform sch_abzug(sx.id) from schlachten sx where sx.status = 'vorbereitung' and sx.prep_bis <= now();
  update schlachten set status = 'kampf' where status = 'vorbereitung' and prep_bis <= now();$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_staerke(bigint,text)'::regprocedure);
  if position($n0$t.modus <> 'geheim' and t.modus <> 'dorf' and t.abgezogen is null$n0$ in d) = 0 then
    if position($o0$t.modus <> 'geheim' and t.modus <> 'dorf'$o0$ in d) = 0 then raise exception 'Patch sch_staerke(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$t.modus <> 'geheim' and t.modus <> 'dorf'$o0$, $n0$t.modus <> 'geheim' and t.modus <> 'dorf' and t.abgezogen is null$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_seite(bigint,uuid)'::regprocedure);
  if position($n0$where schlacht_id = p_id and player_id = p_uid and abgezogen is null)$n0$ in d) = 0 then
    if position($o0$where schlacht_id = p_id and player_id = p_uid)$o0$ in d) = 0 then raise exception 'Patch sch_seite(bigint,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$where schlacht_id = p_id and player_id = p_uid)$o0$, $n0$where schlacht_id = p_id and player_id = p_uid and abgezogen is null)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen(bigint)'::regprocedure);
  if position($n0$t.typ = 'spieler' and t.abgezogen is null and (t.ankunft is null$n0$ in d) = 0 then
    if position($o0$t.typ = 'spieler' and (t.ankunft is null$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$t.typ = 'spieler' and (t.ankunft is null$o0$, $n0$t.typ = 'spieler' and t.abgezogen is null and (t.ankunft is null$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen_wenn(bigint)'::regprocedure);
  if position($n0$typ = 'spieler' and modus <> 'geheim' and abgezogen is null and (ankunft$n0$ in d) = 0 then
    if position($o0$typ = 'spieler' and modus <> 'geheim' and (ankunft$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen_wenn(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$typ = 'spieler' and modus <> 'geheim' and (ankunft$o0$, $n0$typ = 'spieler' and modus <> 'geheim' and abgezogen is null and (ankunft$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_dank(bigint,boolean)'::regprocedure);
  if position($n0$t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V') order by$n0$ in d) = 0 then
    if position($o0$t.player_id is not null and t.seite in ('A', 'V') order by$o0$ in d) = 0 then raise exception 'Patch schlacht_dank(bigint,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$t.player_id is not null and t.seite in ('A', 'V') order by$o0$, $n0$t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V') order by$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_held(bigint,text)'::regprocedure);
  if position($n0$t.player_id is not null and t.abgezogen is null and sch_seite_reich$n0$ in d) = 0 then
    if position($o0$t.player_id is not null and sch_seite_reich$o0$ in d) = 0 then raise exception 'Patch krieg_held(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$t.player_id is not null and sch_seite_reich$o0$, $n0$t.player_id is not null and t.abgezogen is null and sch_seite_reich$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_lohn(bigint,text,boolean)'::regprocedure);
  if position($n0$t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V')) z$n0$ in d) = 0 then
    if position($o0$t.player_id is not null and t.seite in ('A', 'V')) z$o0$ in d) = 0 then raise exception 'Patch krieg_lohn(bigint,text,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$t.player_id is not null and t.seite in ('A', 'V')) z$o0$, $n0$t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V')) z$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_uebersicht()'::regprocedure);
  if position($n0$t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V')) z$n0$ in d) = 0 then
    if position($o0$t.player_id is not null and t.seite in ('A', 'V')) z$o0$ in d) = 0 then raise exception 'Patch krieg_uebersicht(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$t.player_id is not null and t.seite in ('A', 'V')) z$o0$, $n0$t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V')) z$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_status()'::regprocedure);
  if position($n0$'modus', t.modus, 'unterwegs', t.ankunft > now(), 'abgezogen', t.abgezogen is not null, 'vor_ort', case when t.typ = 'spieler' and t.player_id is not null and s.status in ('angekuendigt', 'vorbereitung') then sch_vor_ort(t.player_id, s.ort) end)$n0$ in d) = 0 then
    if position($o0$'modus', t.modus, 'unterwegs', t.ankunft > now())$o0$ in d) = 0 then raise exception 'Patch schlacht_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'modus', t.modus, 'unterwegs', t.ankunft > now())$o0$, $n0$'modus', t.modus, 'unterwegs', t.ankunft > now(), 'abgezogen', t.abgezogen is not null, 'vor_ort', case when t.typ = 'spieler' and t.player_id is not null and s.status in ('angekuendigt', 'vorbereitung') then sch_vor_ort(t.player_id, s.ort) end)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_mission_start(bigint,bigint[])'::regprocedure);
  if position($n0$      -- Wer in einer Kampfliste steht, darf gehen; zum Kampfbeginn zählt nur, wer vor Ort ist
$n0$ in d) = 0 then
    if position($o0$      if gk_kaempft(uid) is not null then raise exception 'Du stehst in % als Kämpfer bereit. Erst nach dem Kampf kannst du mit der Gilde losziehen.', gk_kaempft(uid); end if;
$o0$ in d) = 0 then raise exception 'Patch gilde_mission_start(bigint,bigint[]): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      if gk_kaempft(uid) is not null then raise exception 'Du stehst in % als Kämpfer bereit. Erst nach dem Kampf kannst du mit der Gilde losziehen.', gk_kaempft(uid); end if;
$o0$, $n0$      -- Wer in einer Kampfliste steht, darf gehen; zum Kampfbeginn zählt nur, wer vor Ort ist
$n0$);
  end if;
  if position($n1$'text', coalesce('Deinen Platz in der Kampfliste von ' || gk_kaempft(sp) || ' gibst du damit auf – zum Kampfbeginn zählt nur, wer vor Ort ist. ', '') || nm || ' ' || case when array_length(p_mitglieder, 1) = 1$n1$ in d) = 0 then
    if position($o1$'text', nm || ' ' || case when array_length(p_mitglieder, 1) = 1$o1$ in d) = 0 then raise exception 'Patch gilde_mission_start(bigint,bigint[]): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'text', nm || ' ' || case when array_length(p_mitglieder, 1) = 1$o1$, $n1$'text', coalesce('Deinen Platz in der Kampfliste von ' || gk_kaempft(sp) || ' gibst du damit auf – zum Kampfbeginn zählt nur, wer vor Ort ist. ', '') || nm || ' ' || case when array_length(p_mitglieder, 1) = 1$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_start(text)'::regprocedure);
  if position($n0$'daheim', ziel = heim, 'warnung', case when gk_kaempft(uid) is not null and gk_kaempft(uid) <> ort_name(ziel) then 'Du stehst in der Kampfliste von ' || gk_kaempft(uid) || '. Bist du zum Kampfbeginn nicht dort, zählst du nicht mit.' end);$n0$ in d) = 0 then
    if position($o0$'daheim', ziel = heim);$o0$ in d) = 0 then raise exception 'Patch reise_start(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'daheim', ziel = heim);$o0$, $n0$'daheim', ziel = heim, 'warnung', case when gk_kaempft(uid) is not null and gk_kaempft(uid) <> ort_name(ziel) then 'Du stehst in der Kampfliste von ' || gk_kaempft(uid) || '. Bist du zum Kampfbeginn nicht dort, zählst du nicht mit.' end);$n0$);
  end if;
  execute d;
end $p$;

update schlacht_teilnehmer set abgezogen = now() where schlacht_id = 15 and player_id = '8adc8132-d453-4265-b29b-1598cc4cd295' and typ = 'spieler' and abgezogen is null;