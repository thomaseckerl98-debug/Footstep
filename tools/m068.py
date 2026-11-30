# Erzeugt migrations/068_push.sql – Benachrichtigungen aufs Handy (Web Push)
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '068_push.sql'
_p.clear()
A = _p.append

A(r'''
create table if not exists public.push_abos (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  endpoint text not null unique, p256dh text not null, auth text not null, geraet text,
  erstellt timestamptz not null default now(), zuletzt timestamptz
);
create index if not exists push_abos_spieler on public.push_abos (player_id);
alter table public.push_abos enable row level security;
drop policy if exists push_abos_eigene on public.push_abos;
create policy push_abos_eigene on public.push_abos for select to authenticated using (player_id = auth.uid());

create table if not exists public.push_queue (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  titel text not null, text text not null default '', tag text not null default 'mossheart', url text not null default './',
  schluessel text unique, sofort boolean not null default false,
  erstellt timestamptz not null default now(), gesendet timestamptz
);
create index if not exists push_queue_offen on public.push_queue (erstellt) where gesendet is null;
alter table public.push_queue enable row level security;

-- Token und Adresse der Edge Function (nur für Datenbank-Funktionen lesbar)
create table if not exists public.push_konfig (id int primary key default 1 check (id = 1), token text, url text, vapid_pub text, vapid_priv text, vapid_sub text);
alter table public.push_konfig enable row level security;
revoke all on public.push_konfig from anon, authenticated;
insert into public.push_konfig (id, url) values (1, 'https://jmybnbmfkbgnzrxbijrv.supabase.co/functions/v1/push-senden') on conflict (id) do nothing;

create table if not exists public.push_log (id bigserial primary key, at timestamptz not null default now(), text text);
alter table public.push_log enable row level security;

create or replace function public.push_neu(p_uid uuid, p_titel text, p_text text, p_tag text default 'mossheart', p_schluessel text default null, p_sofort boolean default false) returns void language plpgsql security definer set search_path = public as $$
begin
  if p_uid is null or not exists (select 1 from push_abos where player_id = p_uid) then return; end if;
  insert into push_queue (player_id, titel, text, tag, schluessel, sofort) values (p_uid, left(p_titel, 80), left(coalesce(p_text, ''), 300), coalesce(p_tag, 'mossheart'), p_schluessel, p_sofort)
    on conflict (schluessel) do nothing;
end $$;

-- Jeder Hinweis geht auch aufs Handy
create or replace function public.push_trg_hinweis() returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform push_neu(new.player_id, new.titel, new.text, 'hinweis-' || new.id);
  return new;
end $$;
drop trigger if exists push_hinweis on public.hinweise;
create trigger push_hinweis after insert on public.hinweise for each row execute function public.push_trg_hinweis();

-- Neues am Aushang: an den Dorfmeister, sonst an alle Spieler des Dorfes
create or replace function public.push_trg_aushang() returns trigger language plpgsql security definer set search_path = public as $$
declare a dorf_amt; t text; dn text; u uuid;
begin
  if new.status <> 'offen' then return new; end if;
  select * into a from dorf_amt where village_id = new.village_id;
  select regexp_replace(titel, '\{[^}]*\}', '…', 'g') into t from dorf_vorlagen where id = new.vorlage;
  select name into dn from villages where id = new.village_id;
  if a.meister_typ = 'spieler' and a.meister_player is not null then
    perform push_neu(a.meister_player, 'Eine Entscheidung wartet', coalesce(t, 'Neu am Aushang') || ' – in ' || coalesce(dn, 'deinem Dorf') || ' sollst du entscheiden.', 'aushang-' || new.id);
  else
    for u in select dorf_spieler(new.village_id) loop perform push_neu(u, 'Neu am Aushang', coalesce(t, 'Etwas ist geschehen') || ' (' || coalesce(dn, 'dein Dorf') || ')', 'aushang-' || new.id); end loop;
  end if;
  return new;
end $$;
drop trigger if exists push_aushang on public.dorf_ereignisse;
create trigger push_aushang after insert on public.dorf_ereignisse for each row execute function public.push_trg_aushang();

-- Zeitpunkte: angekommen, Beschäftigung fertig, Wahl in einer Stunde, Kampf beginnt
create or replace function public.push_zeit_tick() returns void language plpgsql security definer set search_path = public as $$
declare r record; u uuid;
begin
  for r in select p.id, p.weg_bis, coalesce(p.aufenthalt, heim_ort(p.id)) ort from profiles p
           where p.weg_bis between now() - interval '15 minutes' and now() and exists (select 1 from push_abos a where a.player_id = p.id) loop
    perform push_neu(r.id, 'Angekommen', 'Du bist in ' || coalesce(ort_name(r.ort), 'deinem Ziel') || ' angekommen.', 'reise', 'weg:' || r.id || ':' || extract(epoch from r.weg_bis)::bigint);
  end loop;
  for r in select b.id, b.player_id, coalesce(a.name, 'Deine Beschäftigung') nm from beschaeftigung b left join beschaeftigung_arten a on a.id = b.art
           where b.bis between now() - interval '15 minutes' and now() and b.ende_at is null loop
    perform push_neu(r.player_id, 'Fertig: ' || r.nm, 'Du kannst die Arbeit abschließen und den Ertrag einholen.', 'besch', 'besch:' || r.id);
  end loop;
  for r in select a.village_id, a.naechste_wahl, v.name from dorf_amt a join villages v on v.id = a.village_id
           where a.naechste_wahl between now() + interval '45 minutes' and now() + interval '65 minutes' loop
    for u in select dorf_spieler(r.village_id) loop
      perform push_neu(u, 'In einer Stunde ist Wahl', 'Um ' || to_char(r.naechste_wahl at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr wählt ' || r.name || ' den Dorfmeister.', 'wahl', 'wahl:' || r.village_id || ':' || extract(epoch from r.naechste_wahl)::bigint);
    end loop;
  end loop;
  for r in select s.id, s.ort, s.a_name, s.v_name, s.prep_bis from schlachten s where s.prep_bis between now() - interval '15 minutes' and now() and s.art <> 'zweikampf' loop
    for u in select distinct x from (select player_id x from schlacht_teilnehmer where schlacht_id = r.id and player_id is not null
                                     union select a_spieler from schlachten where id = r.id union select v_spieler from schlachten where id = r.id) q where x is not null loop
      perform push_neu(u, 'Der Kampf beginnt', r.a_name || ' gegen ' || r.v_name || ' in ' || ort_name(r.ort) || ' – jetzt zählt jede Hand.', 'schlacht-' || r.id, 'sch:' || r.id || ':' || u);
    end loop;
  end loop;
end $$;

-- Für die Edge Function: wartende Nachrichten holen (nachts 22–8 Uhr wird gesammelt, nicht gesendet)
create or replace function public.push_holen(p_token text) returns json language plpgsql security definer set search_path = public as $$
declare k push_konfig; h int := extract(hour from now() at time zone 'Europe/Berlin'); nachts boolean; r json;
begin
  select * into k from push_konfig where id = 1;
  if k.token is null or k.vapid_priv is null or p_token is distinct from k.token then raise exception 'nein'; end if;
  nachts := h >= 22 or h < 8;
  update push_queue set gesendet = now() where gesendet is null and erstellt < now() - interval '2 days';
  with offen as (
    select q.* from push_queue q where q.gesendet is null and (not nachts or q.sofort) order by q.erstellt for update skip locked
  ), proSpieler as (
    select player_id, count(*) n, (array_agg(titel order by erstellt desc))[1] titel, (array_agg(text order by erstellt desc))[1] text, (array_agg(tag order by erstellt desc))[1] tag,
           array_agg(id) ids, string_agg(titel, ' · ' order by erstellt) alle from offen group by player_id
  ), markiert as (
    update push_queue set gesendet = now() where id in (select unnest(ids) from proSpieler) returning id
  )
  select json_build_object('vapid', json_build_object('pub', k.vapid_pub, 'priv', k.vapid_priv, 'sub', coalesce(k.vapid_sub, 'https://mossheart.onrender.com')),
           'liste', coalesce(json_agg(json_build_object('endpoint', a.endpoint, 'p256dh', a.p256dh, 'auth', a.auth,
           'titel', case when s.n > 1 then 'Mossheart: ' || s.n || ' Neuigkeiten' else s.titel end,
           'text', case when s.n > 1 then left(s.alle, 280) else s.text end,
           'tag', case when s.n > 1 then 'sammel' else s.tag end, 'url', './')), '[]'::json))
    into r from proSpieler s join push_abos a on a.player_id = s.player_id;
  update push_abos set zuletzt = now() where player_id in (select player_id from push_queue where gesendet > now() - interval '5 seconds');
  return r;
end $$;

create or replace function public.push_ergebnis(p_token text, p_tote text[], p_fehler text[]) returns void language plpgsql security definer set search_path = public as $$
begin
  if p_token is distinct from (select token from push_konfig where id = 1) then raise exception 'nein'; end if;
  delete from push_abos where endpoint = any(coalesce(p_tote, '{}'));
  insert into push_log (text) select f from unnest(coalesce(p_fehler, '{}')) f;
  if coalesce(array_length(p_tote, 1), 0) > 0 then insert into push_log (text) values (array_length(p_tote, 1) || ' abgelaufene Abos entfernt'); end if;
end $$;

-- Anstoßen der Edge Function (nur wenn etwas wartet)
create or replace function public.push_ausloesen() returns int language plpgsql security definer set search_path = public, extensions as $$
declare k push_konfig; h int := extract(hour from now() at time zone 'Europe/Berlin'); st int;
begin
  select * into k from push_konfig where id = 1;
  if k.token is null or k.url is null then return 0; end if;
  if not exists (select 1 from push_queue where gesendet is null and (sofort or not (h >= 22 or h < 8))) then return 0; end if;
  perform extensions.http_set_curlopt('CURLOPT_TIMEOUT', '25');
  select status into st from extensions.http(('POST', k.url, array[extensions.http_header('x-push-token', k.token)], 'application/json', '{}')::extensions.http_request);
  if st <> 200 then insert into push_log (text) values ('Edge Function antwortet ' || st); end if;
  return st;
end $$;

-- Für die Oberfläche
create or replace function public.push_abo_speichern(p_endpoint text, p_p256dh text, p_auth text, p_geraet text) returns json language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Nicht angemeldet'; end if;
  if p_endpoint !~ '^https://' or length(p_endpoint) > 1000 or length(p_p256dh) > 200 or length(p_auth) > 100 then raise exception 'Ungültiges Abo.'; end if;
  insert into push_abos (player_id, endpoint, p256dh, auth, geraet) values (auth.uid(), p_endpoint, p_p256dh, p_auth, left(p_geraet, 80))
    on conflict (endpoint) do update set player_id = excluded.player_id, p256dh = excluded.p256dh, auth = excluded.auth, geraet = excluded.geraet;
  return json_build_object('ok', true, 'geraete', (select count(*) from push_abos where player_id = auth.uid()));
end $$;
create or replace function public.push_abo_loeschen(p_endpoint text) returns json language plpgsql security definer set search_path = public as $$
begin
  delete from push_abos where endpoint = p_endpoint and player_id = auth.uid();
  return json_build_object('ok', true, 'geraete', (select count(*) from push_abos where player_id = auth.uid()));
end $$;
create or replace function public.push_test() returns json language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from push_abos where player_id = auth.uid()) then raise exception 'Auf diesem Konto ist noch kein Gerät angemeldet.'; end if;
  perform push_neu(auth.uid(), 'Mossheart', 'So sehen Nachrichten aus deinem Dorf aus. Klappt!', 'test', null, true);
  return json_build_object('ok', true, 'text', 'Unterwegs – in spätestens einer Minute sollte die Nachricht auf deinem Gerät erscheinen.');
end $$;

revoke execute on function public.push_neu(uuid, text, text, text, text, boolean), public.push_zeit_tick(), public.push_ausloesen(), public.push_trg_hinweis(), public.push_trg_aushang() from public, anon, authenticated;
revoke execute on function public.push_holen(text), public.push_ergebnis(text, text[], text[]) from public, authenticated;
grant execute on function public.push_holen(text), public.push_ergebnis(text, text[], text[]) to anon;
grant execute on function public.push_abo_speichern(text, text, text, text), public.push_abo_loeschen(text), public.push_test() to authenticated;
select cron.schedule('mossheart-push-zeit', '* * * * *', 'select public.push_zeit_tick()');
select cron.schedule('mossheart-push', '* * * * *', 'select public.push_ausloesen()');
''')
OUT.write_text('-- 068: Push-Benachrichtigungen (erzeugt von tools/m068.py)\n' + '\n'.join(_p))
print(OUT)
