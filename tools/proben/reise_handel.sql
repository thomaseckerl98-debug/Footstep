-- Frische Figur reist in zwei Orte, redet dort, besucht alle Sonderorte in Reichweite, bittet um Handel und kehrt heim. Rollt sich zurück.
do $t$ declare u uuid := gen_random_uuid(); o text := ''; j jsonb; z record; np record; s jsonb; a jsonb; i int := 0; reg text; begin
 perform set_config('statement_timeout','100000',true);
 insert into auth.users (id, aud, role, email, raw_user_meta_data) values (u,'authenticated','authenticated','probe-'||u||'@probe.invalid','{"character_name":"Probe Wanda"}');
 perform set_config('request.jwt.claims', json_build_object('sub',u,'role','authenticated')::text, true);
 reg := (array['moosherz','rabenfels','salzbund','ostmark','nebelmoor'])[1+floor(random()*5)::int]; perform startregion_waehlen(reg);
 o := reg||' Lager '||(select res::text from village_eco where village_id=mein_dorf(u));
 for z in select e->>'id' id, e->>'name' name, (e->>'minuten')::int m, row_number() over (order by (e->>'minuten')::int) n from jsonb_array_elements(reise_ziele()::jsonb->'ziele') e where not (e->>'heim')::boolean and e->>'art'<>'sonder' order by 3 limit 3 loop begin
   if z.n <= 2 then
   o := o||E'\n\nREISE '||(reise_start(z.id)::jsonb - 'ankunft')::text; update profiles set weg_bis=now()-interval '1 second' where id=u; j := ort_besuch()::jsonb;
   o := o||E'\n '||coalesce((j->>'name')||' ('||(j->>'art')||') '||coalesce(j->>'text','OHNE TEXT')||' | '||coalesce(j->>'existenz','-')||' | Reich '||coalesce(j->'reich'->>'name','-')||' | Leute '||(select count(*) filter (where not (b->>'namenlos')::boolean)||' mit Namen von '||count(*) from jsonb_array_elements(j->'bewohner') b)||' | Aufgaben '||coalesce((select string_agg(q->>'titel',', ') from jsonb_array_elements(j->'quests') q),'keine')||E'\n Neues: '||coalesce((select string_agg(q->>'text',' / ') from jsonb_array_elements(j->'neuigkeiten') q),'nichts'),'FEHLER kein Ortsbesuch');
   for np in select (b->>'id')::bigint id, b->>'name' name, b->>'beruf' job from jsonb_array_elements(j->'bewohner') b where not (b->>'namenlos')::boolean limit 1 loop o := o||E'\n REDEN '||np.name||' ('||np.job||') '||left(talk_to_npc(np.id,'freundlich','dorf','probe')::text,250); end loop;
   o := o||E'\n Einzug: '||left(coalesce(dorf_einzug_info()::text,'-'),200);
   end if;
   o := o||E'\n HANDEL mit '||z.name||' ('||z.m||' Min.): '||handel_anfragen(z.id)::text;
  exception when others then o := o||E'\nFEHLER '||z.name||': '||sqlerrm; end; end loop;
 for z in select w.id, w.name, w.spezial[1] typ, w.reich from welt_orte w where w.art='sonder' loop begin
   update profiles set aufenthalt=z.id, weg_bis=null, weg_von=null where id=u; s := sonder_info(z.id)::jsonb; a := s->'aktionen'->0;
   o := o||E'\nSONDER '||z.name||' ('||coalesce(z.typ,'-')||', '||case when z.reich = reich_von(u) and z.reich<>'frei' then 'eigenes Reich' else z.reich end||') besuchbar '||besuchbar(z.id)||': '||jsonb_array_length(s->'aktionen')||' Angebote';
   if a is null then continue; end if; begin o := o||' → '||(a->>'titel')||': '||(sonder_aktion(z.id,a->>'id')->>'text'); exception when others then o := o||' → ABGELEHNT '||sqlerrm; continue; end;
   update sonder_nutzung set at = at - interval '4 days' where player_id=u and ort=z.id; update profiles set aufenthalt=z.id, weg_bis=null, weg_von=null where id=u; s := sonder_info(z.id)::jsonb; i := 0;
   begin perform sonder_aktion(z.id,a->>'id'); i := 1; exception when others then null; end;
   if (i=1) <> (s->>'frei_ab' is null) then o := o||' ## WIDERSPRUCH nach 4 Tagen: Server erlaubt '||i||', Anzeige gesperrt bis '||coalesce(s->>'frei_ab','-'); end if;
  exception when others then o := o||E'\nFEHLER '||z.name||': '||sqlerrm; end; end loop;
 begin update profiles set aufenthalt=(select w.id from welt_orte w where w.art<>'sonder' and besuchbar(w.id) and w.id<>heim_ort(u) limit 1), weg_bis=null where id=u; update village_eco set tick_at=tick_at-interval '20 hours' where village_id=mein_dorf(u); perform eco_tick(mein_dorf(u)); perform handel_tick();
  o := o||E'\n\nHEIM '||(reise_start('heim')::jsonb->>'minuten')||' Min. Lager '||(select res::text from village_eco where village_id=mein_dorf(u))||E'\nHandel: '||left((handel_status()::jsonb->'unterwegs')::text,500)||E'\nChronik: '||coalesce((select string_agg(text,' / ') from (select to_jsonb(l)->>'text' text from village_log l where village_id=mein_dorf(u) order by id desc limit 8) x),'-'); exception when others then o := o||E'\nFEHLER heim '||sqlerrm; end;
 raise exception '%', o; end $t$;
