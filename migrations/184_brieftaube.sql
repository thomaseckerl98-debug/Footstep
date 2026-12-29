-- Brieftaube: Entscheidungen von unterwegs kommen mit Verzögerung an (Entfernung zum Dorf).
-- Quests starten nur im eigenen Dorf (eine Quest gleichzeitig gilt bereits).

create table if not exists dorf_taube (
  id bigserial primary key,
  village_id bigint not null references villages(id) on delete cascade,
  player_id uuid not null references profiles(id) on delete cascade,
  aktion text not null,
  payload jsonb not null default '{}',
  ankunft timestamptz not null,
  erledigt boolean not null default false,
  at timestamptz not null default now()
);
create index if not exists dorf_taube_offen on dorf_taube (ankunft) where not erledigt;
alter table dorf_taube enable row level security;

-- Minuten bis die Taube am Dorf ist; 0 = man ist zu Hause
create or replace function brief_entfernung(p_uid uuid) returns int language plpgsql stable security definer set search_path = public as $$
declare p profiles; heim text; von text;
begin
  select * into p from profiles where id = p_uid;
  if p.aufenthalt is null and (p.weg_bis is null or p.weg_bis <= now()) then return 0; end if;
  heim := heim_ort(p_uid); von := coalesce(p.aufenthalt, p.weg_von);
  if von is null or heim is null then return 10; end if;
  return greatest(10, coalesce(reise_minuten(von, heim), 120));
end $$;

-- Aushang: zu Hause sofort, unterwegs per Taube
create or replace function dorf_aushang_taube(p_job text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); e village_eco; prof profiles; m int; an timestamptz;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  m := brief_entfernung(uid);
  if m = 0 then return dorf_aushang_setzen(p_job); end if;
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  select * into prof from profiles where id = uid;
  if not amt_ist_meister(uid, vid) and coalesce(prof.ansehen, 0) < 70 then raise exception 'Einen Aushang macht der Dorfmeister – oder wer im Dorf sehr angesehen ist.'; end if;
  if p_job is not null and not exists (select 1 from eco_jobs where job = p_job) then raise exception 'Diesen Beruf gibt es nicht.'; end if;
  select * into e from village_eco where village_id = vid;
  if coalesce((e.res->>'waren')::numeric, 0) < 10 then raise exception 'Für den Aushang (Papier, Siegel, ein Bote in die Nachbarorte) braucht ihr 10 Waren.'; end if;
  perform eco_add(vid, '{"waren": -10}'::jsonb);
  an := now() + make_interval(mins => m);
  insert into dorf_taube (village_id, player_id, aktion, payload, ankunft) values (vid, uid, 'aushang', jsonb_build_object('job', p_job), an);
  return json_build_object('ok', true, 'text', 'Die Brieftaube bringt den Aushang und kommt gegen ' || to_char(an at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr an. Die 10 Waren sind schon verbraucht.');
end $$;

-- Taube-Ankunft (alle 5 Minuten per Cron)
create or replace function dorf_taube_tick() returns int language plpgsql security definer set search_path = public as $$
declare t dorf_taube; n int := 0;
begin
  for t in select * from dorf_taube where not erledigt and ankunft <= now() order by ankunft for update skip locked loop
    update dorf_taube set erledigt = true where id = t.id;
    if t.aktion = 'aushang' then
      insert into dorf_aushang (village_id, job, bis, von) values (t.village_id, t.payload->>'job', t.ankunft + interval '3 days', t.player_id)
        on conflict (village_id) do update set job = excluded.job, bis = excluded.bis, von = excluded.von;
      perform eco_log(t.village_id, 'bau', 'Am Brett hängt ein Aushang: ' || coalesce((t.payload->>'job') || ' gesucht', 'Leute gesucht') || '. Die Brieftaube hat ihn gebracht.', null, now());
    end if;
    n := n + 1;
  end loop;
  return n;
end $$;

select cron.schedule('mossheart-taube', '*/5 * * * *', 'select public.dorf_taube_tick()');

-- Quest-Start: nur im eigenen Dorf (die Regel „eine Quest gleichzeitig“ steht schon in quest_start)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_start(text,bigint[])'::regprocedure);
  if position('Du bist schon unterwegs' in d) = 0 then raise exception 'quest_start: Muster nicht gefunden'; end if;
  d := replace(d, $q$raise exception 'Du bist schon unterwegs'; end if;$q$, $q$raise exception 'Du bist schon unterwegs'; end if;
  if brief_entfernung(auth.uid()) > 0 then raise exception 'Quests startest du nur in deinem Dorf. Von unterwegs schick eine Brieftaube.'; end if;$q$);
  execute d;
end $p$;
