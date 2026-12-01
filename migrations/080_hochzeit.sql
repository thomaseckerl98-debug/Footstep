-- 080: Hochzeiten zwischen Spielern – Ankündigung, Zusagen, Mitfeiern, Feier-Screen, Umzugsangebot
create table if not exists public.hochzeiten (
  id bigserial primary key,
  a uuid not null references public.profiles(id) on delete cascade,   -- in dessen Dorf gefeiert wird
  b uuid not null references public.profiles(id) on delete cascade,
  village_id bigint not null references public.villages(id),
  ort text not null,
  am timestamptz not null, ende timestamptz not null,
  status text not null default 'geplant',     -- geplant | vorbei
  angekuendigt boolean not null default false, begonnen boolean not null default false,
  umzug text not null default 'offen'          -- offen | angenommen | abgelehnt
);
alter table public.hochzeiten enable row level security;
create table if not exists public.hochzeit_gaeste (
  hochzeit_id bigint not null references public.hochzeiten(id) on delete cascade,
  player_id uuid not null references public.profiles(id) on delete cascade,
  zugesagt_at timestamptz, dabei_at timestamptz, wunsch text,
  primary key (hochzeit_id, player_id)
);
alter table public.hochzeit_gaeste enable row level security;
alter table public.profiles add column if not exists partner_id uuid references public.profiles(id) on delete set null;

create or replace function public.hz_person(p uuid) returns json language sql stable security definer set search_path = public as $$
  select json_build_object('id', id, 'name', character_name, 'look', look, 'dorf', (select name from villages where id = mein_dorf(p))) from profiles where id = p;
$$;

create or replace function public.hochzeit_pruefen() returns void language plpgsql volatile security definer set search_path = public as $$
declare h hochzeiten; na text; nb text; u uuid; wann text;
begin
  for h in select * from hochzeiten where status = 'geplant' for update skip locked loop
    na := (select character_name from profiles where id = h.a); nb := (select character_name from profiles where id = h.b);
    wann := to_char(h.am at time zone 'Europe/Berlin', 'DD.MM.') || ' um ' || to_char(h.am at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr';
    if not h.angekuendigt then
      for u in select id from profiles loop
        perform hinweis_neu(u, 'info', 'Einladung zur Hochzeit',
          case when u in (h.a, h.b) then 'Eure Hochzeit ist angekündigt: am ' || wann || ' in ' || ort_name(h.ort) || '. Das ganze Moosland ist eingeladen.'
               else nb || ' und ' || na || ' heiraten am ' || wann || ' in ' || ort_name(h.ort) || '. Du bist herzlich eingeladen – sag zu und feiere mit!' end,
          jsonb_build_object('hochzeit', h.id, 'k', 'einladung'));
      end loop;
      perform eco_log(h.village_id, 'gut', 'Im Dorf wird eine Hochzeit vorbereitet: ' || nb || ' und ' || na || ' heiraten am ' || wann || '.', null, now());
      if mein_dorf(h.b) is distinct from h.village_id then perform eco_log(mein_dorf(h.b), 'gut', nb || ' wird am ' || wann || ' in ' || ort_name(h.ort) || ' ' || na || ' heiraten.', null, now()); end if;
      update hochzeiten set angekuendigt = true where id = h.id;
    end if;
    if not h.begonnen and now() >= h.am then
      update profiles set partner_id = h.b where id = h.a;
      update profiles set partner_id = h.a where id = h.b;
      update hochzeiten set begonnen = true where id = h.id;
      for u in select id from profiles loop
        perform hinweis_neu(u, 'info', 'Die Hochzeit beginnt!', nb || ' und ' || na || ' haben sich in ' || ort_name(h.ort) || ' das Jawort gegeben. Die Feier läuft bis Mitternacht – komm dazu!', jsonb_build_object('hochzeit', h.id, 'k', 'beginn'));
      end loop;
      perform eco_log(h.village_id, 'gut', nb || ' und ' || na || ' haben geheiratet. Das ganze Dorf feiert unter den Laternen.', null, now());
    end if;
    if now() >= h.ende then update hochzeiten set status = 'vorbei' where id = h.id; end if;
  end loop;
end $$;

create or replace function public.hochzeit_status() returns json language plpgsql volatile security definer set search_path = public as $$
declare uid uuid := auth.uid(); h hochzeiten; g hochzeit_gaeste;
begin
  perform hochzeit_pruefen();
  select * into h from hochzeiten where ende > now() - interval '3 days' or (umzug = 'offen' and b = uid) order by am desc limit 1;
  if h.id is null then return null; end if;
  select * into g from hochzeit_gaeste where hochzeit_id = h.id and player_id = uid;
  return json_build_object('id', h.id, 'a', hz_person(h.a), 'b', hz_person(h.b), 'ort', h.ort, 'ort_name', ort_name(h.ort), 'am', h.am, 'ende', h.ende, 'jetzt', now(),
    'phase', case when now() < h.am then 'bald' when now() < h.ende then 'feier' else 'vorbei' end,
    'brautpaar', uid in (h.a, h.b), 'zugesagt', g.zugesagt_at is not null or uid in (h.a, h.b), 'dabei', g.dabei_at is not null, 'mein_wunsch', g.wunsch,
    'gaeste', (select coalesce(json_agg(json_build_object('name', p.character_name, 'look', p.look, 'dabei', x.dabei_at is not null, 'wunsch', x.wunsch) order by coalesce(x.dabei_at, x.zugesagt_at)), '[]'::json)
               from hochzeit_gaeste x join profiles p on p.id = x.player_id where x.hochzeit_id = h.id and x.player_id not in (h.a, h.b)),
    'umzug', case when uid = h.b and h.umzug = 'offen' and now() >= h.am and mein_dorf(h.b) is distinct from h.village_id then
       json_build_object('dorf', (select name from villages where id = h.village_id), 'partner', (select character_name from profiles where id = h.a), 'meister', amt_ist_meister(uid, mein_dorf(uid))) end);
end $$;

create or replace function public.hochzeit_zusagen() returns json language plpgsql volatile security definer set search_path = public as $$
declare uid uuid := auth.uid(); h hochzeiten;
begin
  select * into h from hochzeiten where status = 'geplant' order by am limit 1;
  if h.id is null then raise exception 'Gerade steht keine Hochzeit an.'; end if;
  insert into hochzeit_gaeste (hochzeit_id, player_id, zugesagt_at) values (h.id, uid, now())
    on conflict (hochzeit_id, player_id) do update set zugesagt_at = coalesce(hochzeit_gaeste.zugesagt_at, now());
  return json_build_object('ok', true);
end $$;

create or replace function public.hochzeit_mitfeiern(p_wunsch text default null) returns json language plpgsql volatile security definer set search_path = public as $$
declare uid uuid := auth.uid(); h hochzeiten; neu boolean; w text := nullif(left(trim(coalesce(p_wunsch, '')), 140), '');
begin
  perform hochzeit_pruefen();
  select * into h from hochzeiten where status = 'geplant' and now() >= am and now() < ende order by am limit 1;
  if h.id is null then raise exception 'Die Feier hat noch nicht begonnen – oder ist schon vorbei.'; end if;
  neu := not exists (select 1 from hochzeit_gaeste where hochzeit_id = h.id and player_id = uid and dabei_at is not null);
  insert into hochzeit_gaeste (hochzeit_id, player_id, zugesagt_at, dabei_at, wunsch) values (h.id, uid, now(), now(), w)
    on conflict (hochzeit_id, player_id) do update set dabei_at = coalesce(hochzeit_gaeste.dabei_at, now()), wunsch = coalesce(w, hochzeit_gaeste.wunsch);
  if neu and uid not in (h.a, h.b) then
    update village_eco set stimmung = least(100, stimmung + 2) where village_id = h.village_id;
    perform hinweis_neu(h.a, 'info', (select character_name from profiles where id = uid) || ' feiert mit', coalesce('„' || w || '“', 'Ein Gast mehr unter den Laternen.'), jsonb_build_object('hochzeit', h.id, 'gast', uid::text));
    perform hinweis_neu(h.b, 'info', (select character_name from profiles where id = uid) || ' feiert mit', coalesce('„' || w || '“', 'Ein Gast mehr unter den Laternen.'), jsonb_build_object('hochzeit', h.id, 'gast', uid::text));
  end if;
  return json_build_object('ok', true, 'neu', neu);
end $$;

-- Umzug nach der Hochzeit: die oder der Zweite zieht ins Dorf des Partners (ohne Reise)
create or replace function public.hochzeit_umzug(p_annehmen boolean) returns json language plpgsql volatile security definer set search_path = public as $$
declare uid uuid := auth.uid(); h hochzeiten; alt bigint; altname text; p profiles; ziel text;
begin
  select * into h from hochzeiten where b = uid and umzug = 'offen' and now() >= am order by am desc limit 1;
  if h.id is null then raise exception 'Gerade gibt es kein Umzugsangebot.'; end if;
  if not p_annehmen then update hochzeiten set umzug = 'abgelehnt' where id = h.id; return json_build_object('ok', true, 'text', 'Du bleibst, wo du bist. Ihr seid trotzdem verheiratet.'); end if;
  if exists (select 1 from beschaeftigung where player_id = uid and ende_at is null) then raise exception 'Du bist gerade beschäftigt. Beende das zuerst unter „Üben“.'; end if;
  if anwerbung_aktiv_id(uid) is not null then raise exception 'Du bist gerade auf Anwerbereise.'; end if;
  select * into p from profiles where id = uid for update;
  alt := mein_dorf(uid); altname := (select name from villages where id = alt); ziel := (select name from villages where id = h.village_id);
  if alt is distinct from h.village_id then
    if amt_ist_meister(uid, alt) then
      update dorf_amt set meister_typ = 'vorsteher', meister_player = null, seit = now() where village_id = alt;
      perform eco_log(alt, 'amt', p.character_name || ' hat das Amt niedergelegt und ist zu ' || (select character_name from profiles where id = h.a) || ' gezogen.', null, now());
    end if;
    insert into dorf_ansehen (player_id, village_id, ansehen, bis) values (uid, alt, coalesce(p.ansehen, 0), now())
      on conflict (player_id, village_id) do update set ansehen = excluded.ansehen, bis = now();
    update profiles set dorf_id = h.village_id, ansehen = coalesce((select ansehen from dorf_ansehen where player_id = uid and village_id = h.village_id), 0),
      bewohner_seit = now(), aufenthalt = null, weg_von = null, weg_ab = null, weg_bis = null, weg_pos = null, dorf_gesehen = now() where id = uid;
    perform eco_log(alt, 'zuzug', p.character_name || ' ist fortgezogen – zu ' || (select character_name from profiles where id = h.a) || ' nach ' || ziel || '.', null, now());
    perform eco_log(h.village_id, 'zuzug', p.character_name || ' ist nach der Hochzeit hierher gezogen. Willkommen!', null, now());
    perform amt_init(h.village_id);
  end if;
  update hochzeiten set umzug = 'angenommen' where id = h.id;
  return json_build_object('ok', true, 'dorf', ziel, 'text', 'Du packst deine Sachen und ziehst zu ' || (select character_name from profiles where id = h.a) || ' nach ' || ziel || '.');
end $$;

grant execute on function public.hochzeit_status(), public.hochzeit_zusagen(), public.hochzeit_mitfeiern(text), public.hochzeit_umzug(boolean) to authenticated;
revoke execute on function public.hochzeit_pruefen() from public, anon, authenticated;
select cron.schedule('mossheart-hochzeit', '*/5 * * * *', $c$select public.hochzeit_pruefen()$c$);
