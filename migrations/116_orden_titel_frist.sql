-- 116: Orden, Titel, Entscheidungsfrist (erzeugt von tools/m116.py)
-- Spätestens 12 Std. nach dem ersten gespielten Kampf (oder beim alten Ende) wird entschieden
create or replace function sch_entscheid_bis(p_id bigint) returns timestamptz language sql stable security definer set search_path = public as $$
  select least(s.ende_bis, (select min(t.kampf_at) from schlacht_teilnehmer t where t.schlacht_id = s.id and t.kampf_at is not null) + interval '12 hours')
  from schlachten s where s.id = p_id; $$;

-- Rekorde aus dem Kampf
create table if not exists spieler_rekorde (player_id uuid not null references profiles(id) on delete cascade, art text not null, wert integer not null, am timestamptz not null default now(), primary key (player_id, art));
alter table spieler_rekorde enable row level security;

create or replace function orden_kombi(p_wert integer) returns jsonb language sql immutable set search_path = public as $$
  select case
    when p_wert >= 10000 then jsonb_build_object('stufe', 5, 'name', 'Sternenkette', 'metall', 'stern', 'naechste', null)
    when p_wert >= 4000 then jsonb_build_object('stufe', 4, 'name', 'Smaragdene Klingenkette', 'metall', 'smaragd', 'naechste', 10000)
    when p_wert >= 1500 then jsonb_build_object('stufe', 3, 'name', 'Goldene Klingenkette', 'metall', 'gold', 'naechste', 4000)
    when p_wert >= 500 then jsonb_build_object('stufe', 2, 'name', 'Silberne Klingenkette', 'metall', 'silber', 'naechste', 1500)
    when p_wert >= 100 then jsonb_build_object('stufe', 1, 'name', 'Bronzene Klingenkette', 'metall', 'bronze', 'naechste', 500)
    else jsonb_build_object('stufe', 0, 'name', null, 'metall', null, 'naechste', 100) end; $$;

-- Nach jedem Kampf: höchste Serie merken, neuen Orden melden
create or replace function kampf_rekord(p_serie integer, p_kills integer default 0) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); alt int; vor jsonb; nach jsonb; s int := least(greatest(coalesce(p_serie, 0), 0), 200000);
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  alt := coalesce((select wert from spieler_rekorde where player_id = uid and art = 'kombi'), 0);
  if s <= alt then return json_build_object('ok', true, 'rekord', false, 'wert', alt); end if;
  insert into spieler_rekorde (player_id, art, wert) values (uid, 'kombi', s) on conflict (player_id, art) do update set wert = excluded.wert, am = now();
  vor := orden_kombi(alt); nach := orden_kombi(s);
  if (nach->>'stufe')::int > (vor->>'stufe')::int then
    perform hinweis_neu(uid, 'info', 'Neuer Orden: ' || (nach->>'name'), 'Für eine Serie von ' || s || ' Treffern am Stück. Du findest ihn in deinem Charakterprofil.', jsonb_build_object('orden', 'kombi', 'stufe', nach->'stufe'));
  end if;
  return json_build_object('ok', true, 'rekord', true, 'wert', s, 'vorher', alt, 'orden', case when (nach->>'stufe')::int > (vor->>'stufe')::int then nach end);
end $$;

-- Orden und verdiente Titel (eigenes Profil oder das eines anderen Spielers)
create or replace function spieler_auszeichnungen(p_uid uuid default null) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := coalesce(p_uid, auth.uid()); k int; t jsonb := '[]'::jsonb; n int;
begin
  if uid is null then return null; end if;
  k := coalesce((select wert from spieler_rekorde where player_id = uid and art = 'kombi'), 0);
  if exists (select 1 from dorf_amt where meister_player = uid) or exists (select 1 from gilde_mitglieder where player_id = uid and rang = 'gildenmeister') then
    t := t || jsonb_build_object('id', 'anfuehrer', 'name', 'Anführer', 'text', 'Führt ein Dorf als Dorfmeister oder eine Gilde als Gildenmeister.'); end if;
  if exists (select 1 from schlacht_aufgaben where player_id = uid and aufgabe = 'kinder' and erfolg) or (select count(*) from welt_taten where player_id = uid and art = 'kampf') >= 3 then
    t := t || jsonb_build_object('id', 'lebensretter', 'name', 'Lebensretter', 'text', 'Hat Kinder und Alte vor einer Schlacht in Sicherheit gebracht oder drei Überfälle abgewehrt.'); end if;
  n := (select count(distinct s.id) from schlacht_teilnehmer x join schlachten s on s.id = x.schlacht_id
        where x.player_id = uid and x.kampf_mod is not null and s.status = 'vorbei' and s.ergebnis ? 'v_sieg' and ((x.seite = 'V') = (s.ergebnis->>'v_sieg')::boolean));
  if n >= 3 then t := t || jsonb_build_object('id', 'schlachtensieger', 'name', 'Schlachtensieger', 'text', 'Hat ' || n || ' Schlachten selbst mitgekämpft und gewonnen.'); end if;
  n := (select count(*) from welt_orte where herr = uid);
  if n >= 1 then t := t || jsonb_build_object('id', 'lehnsherr', 'name', 'Lehnsherr', 'text', 'Herrscht über ' || n || case when n = 1 then ' Nebendorf.' else ' Nebendörfer.' end); end if;
  if exists (select 1 from siedlung_projekte where status = 'fertig' and ehrentafel ? uid::text) then
    t := t || jsonb_build_object('id', 'stadtgruender', 'name', 'Stadtgründer', 'text', 'Steht auf der Ehrentafel eines Ortes, der zur Stadt aufgestiegen ist.'); end if;
  n := (select count(*) from quest_runs q join quest_templates qt on qt.id = q.quest_id where q.player_id = uid and q.status = 'fertig' and qt.art = 'chronik');
  if n >= 3 then t := t || jsonb_build_object('id', 'chronist', 'name', 'Chronist des Tals', 'text', n || ' Kapitel der Chronik miterlebt.'); end if;
  n := (select count(*) from quest_runs where player_id = uid and status = 'fertig');
  if n >= 25 then t := t || jsonb_build_object('id', 'abenteurer', 'name', 'Abenteurer', 'text', n || ' Abenteuer bestanden.'); end if;
  if coalesce((select ruhm from profiles where id = uid), 0) >= 100 then
    t := t || jsonb_build_object('id', 'ruhmreich', 'name', 'Ruhmreich', 'text', 'Mehr als 100 Ruhm erworben.'); end if;
  return json_build_object('kombi', json_build_object('wert', k, 'orden', orden_kombi(k), 'am', (select am from spieler_rekorde where player_id = uid and art = 'kombi')), 'titel', t);
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen_wenn(bigint)'::regprocedure);
  if position($n0$  if s.status = 'kampf' and (now() >= coalesce(sch_entscheid_bis(p_id), s.ende_bis) or not exists ($n0$ in d) = 0 then
    if position($o0$  if s.status = 'kampf' and (now() >= s.ende_bis or not exists ($o0$ in d) = 0 then raise exception 'Patch sch_aufloesen_wenn(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if s.status = 'kampf' and (now() >= s.ende_bis or not exists ($o0$, $n0$  if s.status = 'kampf' and (now() >= coalesce(sch_entscheid_bis(p_id), s.ende_bis) or not exists ($n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_staerke(bigint,text)'::regprocedure);
  if position($n0$and t.abgezogen is null and (t.ankunft is null or t.ankunft <= coalesce(s.prep_bis, now()))
                     and (t.typ <> 'spieler' or t.player_id is null or s.status not in ('kampf', 'vorbei') or t.kampf_mod is not null)), 0)$n0$ in d) = 0 then
    if position($o0$and t.abgezogen is null and (t.ankunft is null or t.ankunft <= coalesce(s.prep_bis, now()))), 0)$o0$ in d) = 0 then raise exception 'Patch sch_staerke(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$and t.abgezogen is null and (t.ankunft is null or t.ankunft <= coalesce(s.prep_bis, now()))), 0)$o0$, $n0$and t.abgezogen is null and (t.ankunft is null or t.ankunft <= coalesce(s.prep_bis, now()))
                     and (t.typ <> 'spieler' or t.player_id is null or s.status not in ('kampf', 'vorbei') or t.kampf_mod is not null)), 0)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_status()'::regprocedure);
  if position($n0$'status', s.status, 'erstellt', s.erstellt, 'prep_bis', s.prep_bis, 'ende_bis', s.ende_bis, 'entscheid_bis', case when s.status = 'kampf' then sch_entscheid_bis(s.id) end,$n0$ in d) = 0 then
    if position($o0$'status', s.status, 'erstellt', s.erstellt, 'prep_bis', s.prep_bis, 'ende_bis', s.ende_bis,$o0$ in d) = 0 then raise exception 'Patch schlacht_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'status', s.status, 'erstellt', s.erstellt, 'prep_bis', s.prep_bis, 'ende_bis', s.ende_bis,$o0$, $n0$'status', s.status, 'erstellt', s.erstellt, 'prep_bis', s.prep_bis, 'ende_bis', s.ende_bis, 'entscheid_bis', case when s.status = 'kampf' then sch_entscheid_bis(s.id) end,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_autoreise_tick()'::regprocedure);
  if position($n0$  for r in select id from schlachten where status = 'kampf' and now() >= sch_entscheid_bis(id) loop
    begin perform sch_aufloesen_wenn(r.id); exception when others then perform tick_fehler_merken('sch_aufloesen ' || r.id, sqlerrm); end;
  end loop;
  return n;
end$n0$ in d) = 0 then
    if position($o0$  return n;
end$o0$ in d) = 0 then raise exception 'Patch schlacht_autoreise_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  return n;
end$o0$, $n0$  for r in select id from schlachten where status = 'kampf' and now() >= sch_entscheid_bis(id) loop
    begin perform sch_aufloesen_wenn(r.id); exception when others then perform tick_fehler_merken('sch_aufloesen ' || r.id, sqlerrm); end;
  end loop;
  return n;
end$n0$);
  end if;
  execute d;
end $p$;

insert into spieler_rekorde (player_id, art, wert, am) values ('8adc8132-d453-4265-b29b-1598cc4cd295', 'kombi', 6490, '2026-12-09 08:17:00+00') on conflict (player_id, art) do update set wert = greatest(spieler_rekorde.wert, excluded.wert);