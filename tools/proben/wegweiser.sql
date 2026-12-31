-- Folgt mit einer frischen Figur nur dem Wegweiser: immer der erste Vorschlag. Danach ein Tag Pause und eine Woche Pause. Rollt sich zurück.
do $t$ declare u uuid := gen_random_uuid(); o text := ''; j jsonb; e jsonb; i int; k int; r quest_runs; sz jsonb; n int; rid bigint; reg text; x record; begin
 perform set_config('statement_timeout','100000',true);
 insert into auth.users (id, aud, role, email, raw_user_meta_data) values (u,'authenticated','authenticated','probe-'||u||'@probe.invalid','{"character_name":"Probe Wanda"}');
 perform set_config('request.jwt.claims', json_build_object('sub',u,'role','authenticated')::text, true);
 o := 'vor der Wahl der Gegend: '||naechster_schritt()::text; reg := (array['moosherz','rabenfels','salzbund','ostmark','nebelmoor'])[1+floor(random()*5)::int]; perform startregion_waehlen(reg);
 o := o||E'\nBau am ersten Abend: '||coalesce((select string_agg(gebaeude||' '||status||' Arbeit '||arbeit_soll||' Lager '||(select res::text from village_eco where village_id=mein_dorf(u)),', ') from village_projects where village_id=mein_dorf(u)),'nichts');
 for i in 1..10 loop
  if i = 7 then update village_eco set tick_at=tick_at-interval '14 hours' where village_id=mein_dorf(u); perform eco_tick(mein_dorf(u)); update profiles set zuletzt_da=now()-interval '14 hours' where id=u; update village_projects set done_at=now()-interval '1 hour' where village_id=mein_dorf(u) and status='fertig'; update npc_memories set created_at=created_at-interval '1 day' where player_id=u; update nachhall set faellig_at=faellig_at-interval '16 hours' where player_id=u; o := o||E'\n— nächster Morgen: '||coalesce((select string_agg(gebaeude||' '||status,', ') from village_projects where village_id=mein_dorf(u)),'-'); end if;
  if i = 9 then update profiles set zuletzt_da=now()-interval '8 days' where id=u; update nachhall set faellig_at=faellig_at-interval '8 days' where player_id=u; o := o||E'\n— nach acht Tagen'; end if;
  j := naechster_schritt()::jsonb; e := j->'schritte'->0; o := o||E'\n'||i||'. '||coalesce('['||(j->>'gruss')||'] ','')||coalesce(e->>'text','(nichts)')||' ['||coalesce(e->>'knopf','')||']  danach: '||coalesce((select string_agg(y->>'id',', ') from jsonb_array_elements(j->'schritte') y),'');
  begin rid := null;
   if e->>'art' = 'quest' then perform quest_start(e->>'ziel','{}'); elsif e->>'art' = 'feuer' then perform erstes_feuer_start();
   elsif e->>'art' = 'reden' then o := o||' -> '||(talk_to_npc((e->>'ziel')::bigint,'freundlich','alltag','c'||i)->>'reaktion');
   elsif e->>'art' = 'nachhall' then o := o||' -> '||(e->'brief'->>'text'); perform news_lesen(array['b:'||(e->>'ziel')]);
   elsif e->>'art' = 'helfen' then o := o||' -> '||(tagwerk_fertig((e->>'ziel')::bigint,true)->>'text'); end if;
   select id into rid from quest_runs where player_id=u and status='laeuft' order by id desc limit 1;
   if rid is not null then for k in 1..20 loop select * into r from quest_runs where id=rid; exit when r.status<>'laeuft'; o := o||E'\n     '||left(quest_view(rid)->>'text',230); sz := (select def->'szenen'->r.szene from quest_templates where id=r.quest_id);
     if sz ? 'minispiel' then perform quest_minigame(rid, random()<0.6); continue; end if;
     select (array_agg(nn order by random()))[1] into n from jsonb_array_elements(sz->'optionen') with ordinality z(q,nn) where q_cond(r,q->'wenn'); if n is null then raise exception 'SACKGASSE %', r.szene; end if; perform quest_choose(rid,n); end loop;
    select * into r from quest_runs where id=rid; o := o||E'\n     ENDE '||r.szene||' '||r.status; update quest_runs set heimweg_offen=false where id=rid; end if;
  exception when others then o := o||E'\n  FEHLER '||sqlerrm; end; end loop;
 o := o||E'\nChronik: '||coalesce((select string_agg(text,' / ') from (select text from player_journal where player_id=u order by id desc limit 3) z),'-')||E'\n\nBestehende Spieler:';
 for x in select id, character_name c from profiles where id<>u loop begin perform set_config('request.jwt.claims', json_build_object('sub',x.id,'role','authenticated')::text, true); j := naechster_schritt()::jsonb; o := o||E'\n'||x.c||': '||coalesce(j->>'gruss','')||' | '||coalesce((select string_agg(y->>'text',' | ') from jsonb_array_elements(j->'schritte') y),'-'); exception when others then o := o||E'\n'||x.c||' FEHLER '||sqlerrm; end; end loop;
 o := o||E'\nNachhall geplant: '||coalesce((select string_agg(distinct p.character_name||' '||z.n||' (bis '||z.bis::date||')', ', ') from (select player_id, count(*) n, max(faellig_at) bis from nachhall group by 1) z join profiles p on p.id=z.player_id),'-')||' Platzhalter übrig: '||(select count(*) from nachhall where text||von ~ '[{}]'); o := o||E'\nFehler: '||coalesce((select string_agg(wo||' '||text,';') from tick_fehler where at>=now()),'keine'); raise exception '%', o; end $t$;
