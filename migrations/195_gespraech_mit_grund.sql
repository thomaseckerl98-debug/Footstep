-- Gespräche nur mit Anlass
create or replace function public.naechster_schritt() returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); vid bigint := mein_dorf(uid); p profiles; s jsonb := '[]'; l json; z text; qn int; x record; gruss text; weg_tage int; seit timestamptz; geholfen boolean; bau record; neu boolean; n int;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into p from profiles where id = uid;
  if vid is null or p.startregion is null then return json_build_object('schritte', s); end if;
  -- ein Besuch endet nach drei Stunden Pause
  if p.zuletzt_da is null or p.zuletzt_da < now() - interval '3 hours' then
    update profiles set besuch_ab = coalesce(p.zuletzt_da, p.dorf_gesehen, p.created_at), zuletzt_da = now() where id = uid; p.besuch_ab := coalesce(p.zuletzt_da, p.dorf_gesehen, p.created_at);
  elsif p.zuletzt_da < now() - interval '5 minutes' then update profiles set zuletzt_da = now() where id = uid; end if;
  seit := coalesce(p.besuch_ab, now()); weg_tage := floor(extract(epoch from now() - seit) / 86400);
  select count(*) into qn from quest_runs where player_id = uid and status = 'fertig' and quest_id not like 'auftakt%';
  geholfen := exists (select 1 from tagwerk where player_id = uid and status <> 'offen'); neu := qn < 3;
  l := spieler_lage(uid); z := l->>'zustand';

  if weg_tage >= 3 then
    select string_agg(t, ' ') into gruss from (select text t from village_log where village_id = vid and at > seit and art in ('bau', 'zuzug', 'gut') order by (art = 'bau') desc, id desc limit 2) q;
    gruss := 'Schön, dass du wieder da bist. ' || coalesce('Inzwischen: ' || gruss, 'Hier ist alles ruhig geblieben.');
  end if;

  -- 1. etwas Angefangenes
  select r.id, t.titel, r.warte_bis into x from quest_runs r join quest_templates t on t.id = r.quest_id where r.player_id = uid and r.status = 'laeuft' and not q_nebenbei(r.quest_id) order by r.id desc limit 1;
  if x.id is not null then
    if x.warte_bis > now() then s := s || jsonb_build_object('p', 1, 'id', 'reise', 'art', 'quest_weiter', 'ziel', x.id, 'text', 'Du bist unterwegs in „' || x.titel || '“. Weiter geht es gegen ' || to_char(x.warte_bis at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr.', 'knopf', 'Ansehen');
    else s := s || jsonb_build_object('p', 1, 'id', 'quest_weiter', 'art', 'quest_weiter', 'ziel', x.id, 'text', 'Deine Geschichte „' || x.titel || '“ wartet auf dich.', 'knopf', 'Weiterlesen'); end if;
  elsif z = 'wahl' then s := s || jsonb_build_object('p', 1, 'id', 'heimweg', 'art', 'menu', 'ziel', 'karte', 'text', 'Dein Abenteuer ist vorbei. Wohin jetzt?', 'knopf', 'Zur Karte');
  elsif z = 'daheim' and p.startregion <> 'bestand' and not exists (select 1 from quest_runs where player_id = uid and quest_id = 'auftakt_' || p.startregion and status = 'fertig') then
    s := s || jsonb_build_object('p', 1, 'id', 'auftakt', 'art', 'quest', 'ziel', 'auftakt_' || p.startregion, 'text', 'Ein Reiter nähert sich eurem Lager. Er will mit dir sprechen.', 'knopf', 'Hingehen');
  end if;

  if z = 'daheim' and x.id is null then
    -- 2. der erste Abend
    if qn <= 1 and not exists (select 1 from quest_runs where player_id = uid and quest_id = 'erstes_feuer' and status = 'fertig') then
      select q.name into x from npcs q left join npc_relations r on r.npc_id = q.id and r.player_id = uid where q.village_id = vid and q.tot_at is null and not q.namenlos and coalesce(q.zustand, 'gesund') = 'gesund' order by coalesce(r.sympathy, 0) desc, q.id limit 1;
      if x.name is not null then s := s || jsonb_build_object('p', 2, 'id', 'feuer', 'art', 'feuer', 'text', x.name || ' sitzt im Langhaus vor dem kalten Herd und könnte Gesellschaft brauchen.', 'knopf', 'Dazusetzen'); end if;
    end if;
    -- 3. etwas ist fertig geworden
    select v.id, v.plot, b.name, v.art, v.stufe into bau from village_projects v join eco_buildings b on b.id = v.gebaeude where v.village_id = vid and v.status = 'fertig' and v.done_at > greatest(seit, now() - interval '14 days') order by v.done_at desc limit 1;
    if bau.id is not null then s := s || jsonb_build_object('p', 3, 'id', 'fertig' || bau.id, 'art', 'ansehen', 'ziel', bau.plot, 'text', case when bau.art = 'neu' then 'Neu im Dorf: ' || bau.name || '. Schau es dir an.' else bau.name || ' ist jetzt auf Stufe ' || bau.stufe || '.' end, 'knopf', 'Ansehen'); end if;
    -- 4. Entscheidungen
    select count(*) into n from hinweise where player_id = uid and typ = 'entscheide' and not erledigt;
    if n > 0 then s := s || jsonb_build_object('p', case when neu then 8.5 else 4 end, 'id', 'entscheide', 'art', 'todo', 'text', case when n = 1 then 'Jemand wartet auf deine Entscheidung.' else n || ' Dinge warten auf deine Entscheidung.' end, 'knopf', 'Lesen'); end if;
    -- 5. reden: nur mit einem echten Anlass (ein Gerücht oder eine Spur, die noch nicht im Tagebuch steht), höchstens eines am Tag
    if not exists (select 1 from npc_memories where player_id = uid and conv is not null and created_at > now() - interval '12 hours') then
      for x in select q.id, q.name, g.k, g.neu ntext, g.mehr, not exists (select 1 from player_journal j where j.player_id = uid and j.key = g.j) erstmals
                 from npcs q join npc_profiles pr on pr.npc_id = q.id
                 join (values ('mine', 'mine', 'kennt eine verlassene Mine in den Bergen', 'die verlassene Mine', array['mine_silber', 'mine_chronik', 'mine_pfad']),
                              ('hirsch', 'hirsch', 'erzählt von einem Hirsch mit silbernem Geweih', 'den Silberhirsch', array['hirsch_faehrte', 'hirsch_bote']),
                              ('lichter', 'lichter', 'erzählt von Lichtern, die nachts zwischen den Bäumen tanzen', 'die Lichter im Wald', array['lichter_eiche', 'lichter_zeit']),
                              ('feuer', 'feuer', 'hat gehört, dass jenseits der Berge Dörfer brennen', 'die brennenden Dörfer', array['feuer_echt']),
                              ('wache', 'nachbar_wache', 'fragt sich, warum das Nachbardorf Wachen aufstellt', 'die Wachen im Nachbardorf', array['nachbar_kontakt']),
                              ('eisen', 'eisen', 'hat gehört, dass im Tal das Eisen knapp wird', 'das knappe Eisen', array['eisen_haendler'])) g(k, j, neu, mehr, tief) on g.k = any(pr.wissen)
                where q.village_id = vid and q.tot_at is null and not q.namenlos
                  and (not exists (select 1 from player_journal j where j.player_id = uid and j.key = g.j)
                       or exists (select 1 from unnest(g.tief) d where d = any(pr.wissen) and not exists (select 1 from player_journal j where j.player_id = uid and j.key = d)))
                  and not exists (select 1 from npc_memories m where m.npc_id = q.id and m.player_id = uid and m.conv is not null and m.created_at > now() - interval '3 days')
                order by md5(q.id || g.k || berlin_day()::text) limit 1 loop
        s := s || jsonb_build_object('p', 7.5, 'id', 'reden' || x.id || x.k, 'art', 'reden', 'ziel', x.id, 'thema', x.k,
          'text', x.name || case when x.erstmals then ' ' || x.ntext else ' weiß mehr über ' || x.mehr end || '.', 'knopf', 'Nachfragen');
      end loop;
    end if;
    -- 6. helfen
    if not exists (select 1 from tagwerk where player_id = uid and tag = berlin_day()) then perform heute(); end if;
    for x in select w.id, npc_label(q.id, true) npc, a.titel, a.bitte, a.art, a.schwer from tagwerk w join npcs q on q.id = w.npc_id join tagwerk_arten a on a.id = w.art_id where w.player_id = uid and w.tag = berlin_day() and w.status = 'offen' order by q.namenlos, w.id limit 1 loop
      s := s || jsonb_build_object('p', 7, 'id', 'helfen' || x.id, 'art', 'helfen', 'ziel', x.id, 'text', x.npc || ' bittet um eine helfende Hand: ' || x.titel || case when x.titel ~ '[?!.]$' then '' else '.' end, 'knopf', 'Helfen', 'spiel', jsonb_build_object('art', x.art, 'schwer', x.schwer, 'titel', x.titel, 'text', x.npc || ': „' || x.bitte || '“', 'npc', x.npc));
    end loop;
    -- 7. eine Geschichte vom Brett (leichte zuerst)
    for x in select t.titel from quest_offers o join quest_templates t on t.id = o.template_id where o.player_id = uid and o.status = 'offen' and o.slot <> 'individuell' order by case when neu then coalesce(t.schwierigkeit, 1) else 0 end, random() limit 1 loop
      s := s || jsonb_build_object('p', 8, 'id', 'brett', 'art', 'menu', 'ziel', 'quests', 'text', 'Am Brett hängt eine neue Geschichte: „' || x.titel || '“.', 'knopf', 'Zum Brett');
    end loop;
    -- 8. gut aufhören können
    if not exists (select 1 from beschaeftigung where player_id = uid and ende_at is null) then
      select b.name into bau from village_projects v join eco_buildings b on b.id = v.gebaeude where v.village_id = vid and v.status = 'im_bau' limit 1;
      s := s || jsonb_build_object('p', 9, 'id', 'abschied', 'art', 'menu', 'ziel', 'training', 'text', 'Du willst Schluss machen? Gib deiner Figur etwas zu tun, bis du wiederkommst.' || coalesce(' Gebaut wird gerade: ' || bau.name || '.', ''), 'knopf', 'Etwas aussuchen');
    end if;
  elsif z = 'ort' then
    s := s || jsonb_build_object('p', 2, 'id', 'ort', 'art', 'menu', 'ziel', 'quests', 'text', 'Du bist in ' || coalesce(l->>'ort_name', 'der Fremde') || '. Hör dich um, was es hier gibt.', 'knopf', 'Umhören') || jsonb_build_object('p', case when weg_tage >= 3 then 1 else 3 end, 'id', 'heim', 'art', 'heim', 'text', case when weg_tage >= 3 then 'Daheim wird schon nach dir gefragt.' else 'Genug gesehen?' end || ' Der Weg nach Hause dauert etwa ' || sch_reise_min(uid, heim_ort(uid)) || ' Minuten.', 'knopf', 'Nach Hause');
  elsif z = 'weg' then
    s := s || jsonb_build_object('p', 2, 'id', 'weg', 'art', 'menu', 'ziel', 'karte', 'text', 'Du bist auf dem Weg nach ' || coalesce(l->>'nach_name', 'Hause') || ', Ankunft gegen ' || to_char((l->>'bis')::timestamptz at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr. Zeit, die Gegend anzusehen.', 'knopf', 'Zur Karte');
  end if;
  return json_build_object('gruss', gruss, 'neu', neu, 'schritte', (select coalesce(jsonb_agg(y order by (y->>'p')::numeric), '[]') from jsonb_array_elements(s) y));
end $f$;