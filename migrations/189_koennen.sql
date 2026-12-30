-- Selbstausgleichende Schwierigkeit: je Spieler und Spielart ein Wert (−2 leichter … +2 schwerer).
-- Sieg +0,175, Niederlage −0,325: im Gleichgewicht gelingen rund 65 % der Versuche.
create table if not exists public.spiel_koennen (
  player_id uuid not null references public.profiles(id) on delete cascade, art text not null, wert numeric not null default 0,
  spiele int not null default 0, siege int not null default 0, zuletzt timestamptz not null default now(), primary key (player_id, art));
alter table public.spiel_koennen enable row level security;
revoke all on public.spiel_koennen from anon, authenticated;

create or replace function public.koennen_laden() returns json language sql stable security definer set search_path to 'public' as $f$
  select json_build_object('arten', coalesce(json_object_agg(art, wert), '{}'::json), 'schnitt', coalesce(round(avg(wert) filter (where art <> 'kampf'), 3), 0))
  from spiel_koennen where player_id = auth.uid();
$f$;

create or replace function public.koennen_melden(p_art text, p_erfolg boolean) returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); s numeric; w numeric; d numeric := case when p_erfolg then 0.175 else -0.325 end;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if p_art is null or p_art !~ '^[a-z_]{2,24}$' then raise exception 'Unbekannte Spielart'; end if;
  if not exists (select 1 from spiel_koennen where player_id = uid and art = p_art) and (select count(*) from spiel_koennen where player_id = uid) >= 80 then raise exception 'Zu viele Spielarten'; end if;
  -- neue Spielart startet beim halben Schnitt der übrigen: wer überall gut ist, fängt nicht wieder ganz leicht an
  select coalesce(avg(wert) filter (where art <> 'kampf'), 0) * 0.5 into s from spiel_koennen where player_id = uid;
  insert into spiel_koennen as k (player_id, art, wert, spiele, siege) values (uid, p_art, greatest(-2, least(2, s + d)), 1, case when p_erfolg then 1 else 0 end)
    on conflict (player_id, art) do update set wert = greatest(-2, least(2, k.wert + d)), spiele = k.spiele + 1, siege = k.siege + excluded.siege, zuletzt = now()
    returning wert into w;
  return json_build_object('wert', w, 'schnitt', (select coalesce(round(avg(wert) filter (where art <> 'kampf'), 3), 0) from spiel_koennen where player_id = uid));
end $f$;
revoke execute on function public.koennen_laden(), public.koennen_melden(text, boolean) from public, anon;
grant execute on function public.koennen_laden(), public.koennen_melden(text, boolean) to authenticated;
