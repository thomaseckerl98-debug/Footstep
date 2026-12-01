-- 078: Externe Sicherung nach pCloud (jede Nacht). Der Link-Code liegt nur in der gesperrten Tabelle, nicht im Repo.
create table if not exists public.sicherung_konfig (id int primary key default 1 check (id = 1), pcloud_code text, host text not null default 'eapi.pcloud.com', aktiv boolean not null default true);
alter table public.sicherung_konfig enable row level security;
revoke all on public.sicherung_konfig from anon, authenticated;
insert into public.sicherung_konfig (id) values (1) on conflict (id) do nothing;
create table if not exists public.sicherung_log (id bigserial primary key, at timestamptz not null default now(), ok boolean, bytes int, text text);
alter table public.sicherung_log enable row level security;
revoke all on public.sicherung_log from anon, authenticated;

-- Alle Spieldaten als JSON (ohne Geheimnisse; von den Konten nur Kennung, E-Mail und Datum, keine Passwörter)
create or replace function public.sicherung_json() returns text language plpgsql volatile security definer set search_path = public as $$
declare t record; teile text[] := '{}'; j text;
begin
  for t in select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
           where n.nspname = 'public' and c.relkind = 'r' and c.relname not in ('push_konfig', 'sicherung_konfig', 'sicherung_log', 'push_abos') order by c.relname loop
    execute format('select coalesce(json_agg(x), ''[]''::json)::text from public.%I x', t.relname) into j;
    teile := teile || (to_json(t.relname)::text || ':' || j);
  end loop;
  teile := teile || ('"_konten":' || (select coalesce(json_agg(json_build_object('id', u.id, 'email', u.email, 'erstellt', u.created_at)), '[]'::json)::text from auth.users u));
  return '{"_stand":' || to_json(now())::text || ',"_version":1,' || array_to_string(teile, ',') || '}';
end $$;

create or replace function public.sicherung_extern() returns text language plpgsql volatile security definer set search_path = public, extensions as $$
declare k sicherung_konfig; inhalt text; grenze text := 'MossheartGrenze' || md5(random()::text); r record; datei text;
begin
  select * into k from sicherung_konfig where id = 1;
  if not k.aktiv or k.pcloud_code is null then insert into sicherung_log (ok, text) values (false, 'Kein pCloud-Link hinterlegt.'); return 'kein Link'; end if;
  inhalt := sicherung_json();
  datei := 'mossheart-' || to_char(now() at time zone 'Europe/Berlin', 'YYYY-MM-DD') || '.json';
  perform extensions.http_set_curlopt('CURLOPT_TIMEOUT', '120');
  select status, content into r from extensions.http_post('https://' || k.host || '/uploadtolink?code=' || k.pcloud_code || '&names=Mossheart',
    '--' || grenze || E'\r\nContent-Disposition: form-data; name="file"; filename="' || datei || E'"\r\nContent-Type: application/json\r\n\r\n' || inhalt || E'\r\n--' || grenze || E'--\r\n',
    'multipart/form-data; boundary=' || grenze);
  insert into sicherung_log (ok, bytes, text) values (r.status = 200 and r.content like '%"result": 0%', octet_length(inhalt), datei || ': ' || r.status || ' ' || left(regexp_replace(coalesce(r.content, ''), '\s+', ' ', 'g'), 300));
  return r.status || ' ' || left(r.content, 200);
end $$;
revoke execute on function public.sicherung_json(), public.sicherung_extern() from public, anon, authenticated;
select cron.schedule('mossheart-sicherung-extern', '15 3 * * *', $c$select public.sicherung_extern()$c$);
