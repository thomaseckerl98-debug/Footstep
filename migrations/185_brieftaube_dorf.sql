-- Brieftaube für Dorfentscheidungen: Einladen, Aufnahme neuer Familien, Ereignis-Entscheidungen des Dorfmeisters.
-- Die Taube führt die Aktion bei Ankunft im Namen des Spielers aus (aktueller Stand des Dorfes).
alter table dorf_taube add column if not exists ergebnis text;

create or replace function brief_senden(p_aktion text, p_payload jsonb) returns timestamptz language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); an timestamptz;
begin
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  an := now() + make_interval(mins => brief_entfernung(uid));
  insert into dorf_taube (village_id, player_id, aktion, payload, ankunft) values (vid, uid, p_aktion, p_payload, an);
  return an;
end $$;

create or replace function dorf_einladen_taube(p_npc bigint) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); an timestamptz;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if brief_entfernung(uid) = 0 then return dorf_einladen(p_npc); end if;
  if exists (select 1 from dorf_taube where player_id = uid and not erledigt and aktion = 'einladen' and (payload->>'npc')::bigint = p_npc) then raise exception 'Die Brieftaube für diese Einladung ist schon unterwegs.'; end if;
  an := brief_senden('einladen', jsonb_build_object('npc', p_npc));
  return json_build_object('ok', true, 'text', 'Die Brieftaube mit deiner Einladung kommt gegen ' || to_char(an at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr an.');
end $$;

create or replace function umzug_entscheiden_taube(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); an timestamptz;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if brief_entfernung(uid) = 0 then return umzug_entscheiden(p_id, p_ja); end if;
  if exists (select 1 from dorf_taube where player_id = uid and not erledigt and aktion = 'umzug' and (payload->>'id')::bigint = p_id) then raise exception 'Über diese Familie entscheidet schon eine Brieftaube.'; end if;
  an := brief_senden('umzug', jsonb_build_object('id', p_id, 'ja', p_ja));
  return json_build_object('ok', true, 'text', 'Die Brieftaube mit deiner Entscheidung kommt gegen ' || to_char(an at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr an.');
end $$;

create or replace function amt_entscheiden_taube(p_ereignis bigint, p_wahl int) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); an timestamptz;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if brief_entfernung(uid) = 0 then return amt_entscheiden(p_ereignis, p_wahl); end if;
  if exists (select 1 from dorf_taube where player_id = uid and not erledigt and aktion = 'amt' and (payload->>'ereignis')::bigint = p_ereignis) then raise exception 'Über dieses Ereignis entscheidet schon eine Brieftaube.'; end if;
  an := brief_senden('amt', jsonb_build_object('ereignis', p_ereignis, 'wahl', p_wahl));
  return json_build_object('ok', true, 'text', 'Die Brieftaube mit deiner Entscheidung kommt gegen ' || to_char(an at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr an.');
end $$;

create or replace function dorf_taube_tick() returns int language plpgsql security definer set search_path = public as $$
declare t dorf_taube; n int := 0; r json; txt text; fehler text;
begin
  for t in select * from dorf_taube where not erledigt and ankunft <= now() order by ankunft for update skip locked loop
    update dorf_taube set erledigt = true where id = t.id;
    r := null; txt := null; fehler := null;
    begin
      if t.aktion = 'aushang' then
        insert into dorf_aushang (village_id, job, bis, von) values (t.village_id, t.payload->>'job', t.ankunft + interval '3 days', t.player_id)
          on conflict (village_id) do update set job = excluded.job, bis = excluded.bis, von = excluded.von;
        perform eco_log(t.village_id, 'bau', 'Am Brett hängt ein Aushang: ' || coalesce((t.payload->>'job') || ' gesucht', 'Leute gesucht') || '. Die Brieftaube hat ihn gebracht.', null, now());
        txt := 'Der Aushang hängt jetzt drei Tage am Brett.';
      else
        -- die Funktion läuft im Namen des Spielers, der die Taube geschickt hat
        perform set_config('request.jwt.claims', json_build_object('sub', t.player_id::text, 'role', 'authenticated')::text, true);
        if t.aktion = 'einladen' then r := dorf_einladen((t.payload->>'npc')::bigint);
        elsif t.aktion = 'umzug' then r := umzug_entscheiden((t.payload->>'id')::bigint, (t.payload->>'ja')::boolean);
        elsif t.aktion = 'amt' then r := amt_entscheiden((t.payload->>'ereignis')::bigint, (t.payload->>'wahl')::int);
        end if;
        txt := coalesce(r->>'text', r->>'grund', 'Erledigt.');
      end if;
    exception when others then fehler := sqlerrm;
    end;
    update dorf_taube set ergebnis = coalesce(txt, 'Nicht ausgeführt: ' || fehler) where id = t.id;
    insert into hinweise (player_id, typ, titel, text, ref) values (t.player_id, 'info', 'Brieftaube angekommen', coalesce(txt, 'Nicht ausgeführt: ' || fehler), jsonb_build_object('taube', t.id));
    n := n + 1;
  end loop;
  return n;
end $$;
