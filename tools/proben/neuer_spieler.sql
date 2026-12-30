-- Spielt einen ganz neuen Spieler von der Anmeldung bis zum nächsten Tag (eigene Figur nur in dieser Transaktion, wird immer zurückgerollt).
-- Ergebnis steht in der „Fehlermeldung“: was der Neue sieht, liest und tun kann. Region, Ton und Antworten sind jedes Mal zufällig.
do $t$ declare u uuid := gen_random_uuid(); o text := ''; j jsonb; q record; r quest_runs; sz jsonb; i int; n int; reg text; np record; rid bigint; txt text; qn int := 0; k int := 0; f text; auf text[] := '{}';
begin
 perform set_config('statement_timeout','100000',true);
 insert into auth.users (id, aud, role, email, raw_user_meta_data) values (u, 'authenticated', 'authenticated', 'probe-'||u||'@probe.invalid', '{"character_name":"Probe Wanda"}');
 perform set_config('request.jwt.claims', json_build_object('sub',u,'role','authenticated')::text, true);
 reg := (array['moosherz','rabenfels','salzbund','ostmark','nebelmoor'])[1+floor(random()*5)::int];
 o := o||'REGION '||reg; begin o := o||' '||left(startregion_waehlen(reg)::text,300); exception when others then o := o||E'\nFEHLER Region '||sqlerrm; end;
 foreach f in array array['einfuehrung_status','heute','quest_list','quest_board','get_village_state','get_my_residents','dorf_bauliste','beschaeftigung_status','news_postfach','ort_besuch','reise_ziele','hinweise_status','dorf_gaeste','welt_quests','gilde_status','herrschaft_status','siedlung_status','ruhm_info'] loop
  begin if f='siedlung_status' then execute 'select siedlung_status(null)::text' into txt; else execute format('select %I()::text',f) into txt; end if;
   o := o||E'\n['||f||'] '||coalesce(length(txt),0)||' Z. '||left(coalesce(txt,'LEER'), case when f in ('einfuehrung_status','heute','news_postfach') then 60 when f in ('quest_list','quest_board') then 60 else 60 end);
  exception when others then o := o||E'\nFEHLER '||f||': '||sqlerrm; end; end loop;
 o := o||E'\nBEWOHNER mit Namen '||(select count(*) filter (where not namenlos)||' von '||count(*) from npcs where village_id=mein_dorf(u) and tot_at is null)||E'\nBITTEN '||(select string_agg((e->>'npc')||': '||(e->>'titel'),' | ') from json_array_elements(heute()->'tagwerk') e);
 -- mit drei Bewohnern reden
 for np in select id,name,job from npcs where village_id=mein_dorf(u) and tot_at is null and not namenlos order by random() limit 3 loop
  begin o := o||E'\nREDEN '||np.name||' ('||np.job||'): '||left(talk_to_npc(np.id,'freundlich','dorf','probe')::text,350); exception when others then o := o||E'\nFEHLER reden '||np.name||': '||sqlerrm; end; end loop;
 -- bis zu drei Geschichten spielen, wie sie dem Neuen angeboten werden
 for i in 1..3 loop begin
  rid := null; select z.* into q from (select x.id::text oid, x.template_id qid, 1 a from quest_offers x where i>1 and x.player_id=u and to_jsonb(x)->>'status'='offen' and not (x.template_id = any(auf))
     union all select null, e->>'id', 2 from json_array_elements(quest_list()->'quests') e where i=1 and (e->>'offen')::boolean) z where z.qid is not null order by a, random() limit 1;
  exit when q.qid is null; auf := auf||q.qid;
  update profiles set weg_bis=null, aufenthalt=null where id=u; update quest_runs set heimweg_offen=false where player_id=u;
  if q.oid is not null then perform quest_take(q.oid::bigint,'{}'); else perform quest_start(q.qid,'{}'); end if;
  select id into rid from quest_runs where player_id=u and status='laeuft' order by id desc limit 1;
  o := o||E'\n\nQUEST '||q.qid||' „'||(select titel from quest_templates where id=q.qid)||'“';
  k := 0; for n in 1..50 loop k := n; select * into r from quest_runs where id=rid; exit when r.status<>'laeuft';
   sz := (select def->'szenen'->r.szene from quest_templates where id=r.quest_id);
   if n<=7 or r.status<>'laeuft' then o := o||E'\n  '||r.szene||': '||left(coalesce(sz->>'text','(kein Text)'),420)||coalesce(' ['||(select string_agg(left(e->>'text',70),' | ') from jsonb_array_elements(sz->'optionen') e)||']',''); end if;
   if sz ? 'reise' then update quest_runs set warte_bis=null where id=rid; perform quest_choose(rid,1); continue; end if;
   if sz ? 'minispiel' then perform quest_minigame(rid, random()<0.65); continue; end if;
   select (array_agg(nn order by random()))[1] into i from jsonb_array_elements(sz->'optionen') with ordinality e(x,nn) where q_cond(r,x->'wenn');
   if i is null then raise exception 'SACKGASSE % (Rätsel %)', r.szene, sz ? 'raetsel'; end if; perform quest_choose(rid,i);
  end loop; select * into r from quest_runs where id=rid; qn := qn+1; o := o||E'\n  ENDE '||r.status||' '||r.szene||' nach '||(k-1)||' Schritten: '||left(coalesce((select def->'szenen'->r.szene->>'text' from quest_templates where id=r.quest_id),''),300);
 exception when others then o := o||E'\nFEHLER Quest '||coalesce(q.qid,'?')||': '||sqlerrm; end; end loop;
 begin update profiles set weg_bis=null, aufenthalt=null where id=u; update quest_runs set heimweg_offen=false, status=case when status='laeuft' then 'abgebrochen' else status end where player_id=u;
  o := o||E'\n\nHEUTE nach dem Spielen: '||(select string_agg((e->>'npc')||': '||(e->>'titel')||' '||(e->>'status'),' | ') from json_array_elements(heute()->'tagwerk') e); exception when others then o := o||E'\nFEHLER heute2 '||sqlerrm; end;
 begin select id into rid from tagwerk where player_id=u order by id desc limit 1; update npcs set namenlos=true where id=(select npc_id from tagwerk where id=rid); o := o||E'\nHELFEN '||tagwerk_fertig(rid,true)::text; exception when others then o := o||E'\nFEHLER Helfen '||sqlerrm; end;
 -- Übernacht: die Dorfuhr läuft 20 Stunden, danach schaut der Neue wieder herein
 begin update village_eco set tick_at = tick_at - interval '20 hours' where village_id=mein_dorf(u); perform eco_tick(mein_dorf(u));
  o := o||E'\nNÄCHSTER TAG Lager '||(select res::text||' Stimmung '||stimmung from village_eco where village_id=mein_dorf(u))||' Bau '||coalesce((select string_agg(gebaeude||' '||status,', ') from village_projects where village_id=mein_dorf(u)),'nichts')
   ||E'\n Chronik: '||coalesce((select string_agg(left(to_jsonb(z)->>'text',140),' / ') from (select * from village_log where village_id=mein_dorf(u) order by id desc limit 6) z),'-')||E'\n heute: '||(select string_agg((e->>'npc')||': '||(e->>'titel')||' '||(e->>'status'),' | ') from json_array_elements(heute()->'tagwerk') e); exception when others then o := o||E'\nFEHLER Tag 2 '||sqlerrm; end;
 raise exception 'Gespielt: % Geschichten % ', qn, o; end $t$;
