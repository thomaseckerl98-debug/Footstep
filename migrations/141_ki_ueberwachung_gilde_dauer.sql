-- 141: Gemini-Überwachung und Gildenauftrags-Dauer mit Pferden
--  * ki_protokoll: Was bei KI-Anfragen schiefging (Limit, Fehler bei Gesprächen, unbrauchbare eigene Geschichten).
--    Eingetragen von den bestehenden Funktionen ai_mark_blocked, ai_refund, quest_custom_fail – die Edge Functions bleiben unverändert.
--  * ki_ueberwachen(): meldet dem Spielleiter (Tommi) höchstens alle 12 Std., wenn Gemini gesperrt ist oder in 24 Std. 3+ Fehler auftraten.
--  * ki_status(): Überblick der letzten 7 Tage (für Nachfragen im Chat).
--  * gilde_brett zeigt die Dauer mit Pferde-Tempo (wie sie gilde_mission_start tatsächlich setzt).
create table if not exists public.ki_protokoll (id bigserial primary key, at timestamptz not null default now(), art text not null, grund text, player_id uuid);
alter table public.ki_protokoll enable row level security;
alter table public.ai_state add column if not exists gemeldet_at timestamptz;

create or replace function public.ki_log(p_art text, p_grund text) returns void language sql volatile security definer set search_path = public as $$
  insert into ki_protokoll (art, grund, player_id) values (p_art, left(p_grund, 80), auth.uid());
  delete from ki_protokoll where at < now() - interval '30 days'; $$;
revoke execute on function public.ki_log(text, text) from public, anon, authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ai_mark_blocked(text,timestamp with time zone,text)'::regprocedure);
  if position('ki_log(' in d) = 0 then
    d := replace(d, $o$  update ai_state set blocked_until$o$, $n$  perform ki_log('limit', p_grund || ' bis ' || to_char(p_until at time zone 'Europe/Berlin', 'DD.MM. HH24:MI'));
  update ai_state set blocked_until$n$);
  end if;
  execute d;
  d := pg_get_functiondef('public.ai_refund(text)'::regprocedure);
  if position('ki_log(' in d) = 0 then
    d := replace(d, $o$  update ai_usage set insp$o$, $n$  perform ki_log('fehler', 'Gespräch: Gemini antwortete nicht brauchbar – Ersatztext');
  update ai_usage set insp$n$);
  end if;
  execute d;
  d := pg_get_functiondef('public.quest_custom_fail(text,bigint)'::regprocedure);
  if position('ki_log(' in d) = 0 then
    d := replace(d, $o$  select * into r from quest_runs where id = p_run$o$, $n$  perform ki_log('quest', 'Eigene Geschichte konnte nicht geschrieben werden – Brettauftrag stattdessen');
  select * into r from quest_runs where id = p_run$n$);
  end if;
  execute d;
end $p$;

create or replace function public.ki_ueberwachen() returns void language plpgsql volatile security definer set search_path = public as $$
declare st ai_state; n int; admin uuid := '8adc8132-d453-4265-b29b-1598cc4cd295'; txt text;
begin
  select * into st from ai_state where id = 1;
  if st.gemeldet_at is not null and st.gemeldet_at > now() - interval '12 hours' then return; end if;
  select count(*) into n from ki_protokoll where at > now() - interval '24 hours' and art in ('fehler', 'quest');
  if st.blocked_until is not null and st.blocked_until > now() then
    txt := 'Das kostenlose Gemini-Kontingent ist aufgebraucht (bis ' || zeit_lesbar(st.blocked_until) || '). Bis dahin nutzen Gespräche feste Ersatztexte, und eigene Geschichten werden zu Brettaufträgen. Danach geht es von selbst weiter.';
  elsif n >= 3 then
    txt := 'In den letzten 24 Stunden ging ' || n || '-mal eine KI-Anfrage schief (Gespräche oder eigene Geschichten). Das Spiel hat Ersatztexte genutzt. Wenn das öfter passiert, lohnt ein Blick auf den Gemini-Schlüssel.';
  else return; end if;
  update ai_state set gemeldet_at = now() where id = 1;
  perform hinweis_neu(admin, 'info', 'Spielleitung: KI-Texte', txt, jsonb_build_object('ki', true));
end $$;

create or replace function public.ki_status() returns json language sql stable security definer set search_path = public as $$
  select json_build_object('gesperrt_bis', (select blocked_until from ai_state where id = 1),
    'anfragen_7_tage', (select coalesce(sum(calls), 0) from ai_usage where day > berlin_day() - 7),
    'probleme_7_tage', (select coalesce(json_object_agg(art, n), '{}'::json) from (select art, count(*) n from ki_protokoll where at > now() - interval '7 days' group by art) q),
    'letzte', (select coalesce(json_agg(json_build_object('at', at, 'art', art, 'grund', grund) order by at desc), '[]'::json) from (select * from ki_protokoll order by at desc limit 5) q)) $$;
revoke execute on function public.ki_status() from public, anon;

-- im 15-Minuten-Takt mitlaufen lassen
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladung_tick()'::regprocedure);
  if position('ki_ueberwachen' in d) = 0 then
    d := replace(d, $o$  begin perform reich_vorteile_tick();$o$, $n$  begin perform ki_ueberwachen(); exception when others then perform tick_fehler_merken('ki_ueberwachen', sqlerrm); end;
  begin perform reich_vorteile_tick();$n$);
    if position('ki_ueberwachen' in d) = 0 then raise exception 'Patch reich_einladung_tick: Ziel fehlt'; end if;
  end if;
  execute d;
end $p$;

-- Gildenbrett: Dauer mit Pferde-Tempo des eigenen Dorfs
do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_brett()'::regprocedure);
  if position('gk_dauer_tempo(auth.uid(), k.ort, k.dauer_min)' in d) = 0 then
    if position($o$'dauer_min', k.dauer_min,$o$ in d) = 0 then raise exception 'Patch gilde_brett: Ziel fehlt'; end if;
    d := replace(d, $o$'dauer_min', k.dauer_min,$o$, $n$'dauer_min', gk_dauer_tempo(auth.uid(), k.ort, k.dauer_min),$n$);
  end if;
  execute d;
end $p$;
