-- Probe: Schlachtaufruf, Nachkommen, Vermummte, Bauliste. Endet immer mit einem Fehler (Rückrollen), ändert nichts.
do $t$ declare o text:=''; u uuid:='8adc8132-d453-4265-b29b-1598cc4cd295'; v uuid; sid bigint; r json; q text; st text;
begin
 perform set_config('request.jwt.claims', json_build_object('sub',u,'role','authenticated')::text, true);
 o:=o||(select coalesce(string_agg(s.id||' p '||(sch_chance(s.id)->>'p')||' p0 '||(sch_chance(s.id)->>'p0')||' f='||(select string_agg((e->>'text')||(e->>'pp'),';') from jsonb_array_elements(sch_faktoren(s.id)) e),E'\n'),'') from schlachten s where status<>'vorbei');
 perform eco_tick(2);
 o:=o||E'\nBAU '||coalesce((select string_agg(gebaeude||' '||status,',') from village_projects where village_id=2 and status='im_bau'),'nix')||' res '||(select res::text from village_eco where village_id=2);
 o:=o||E'\nMAP '||left((welt_unterwegs()->'vermummte')::text,900)||' heere '||left((welt_unterwegs()->'heere')::text,1200);
 update schlachten set status='vorbei' where status<>'vorbei';
 sid:=sch_neu('belagerung','v10','Söldner','Heidrun',null,'v10',30,25,'Test','banditen',null,null);
 update schlachten set status='vorbereitung',prep_ab=now(),prep_bis=now()+interval '12 hours',ende_bis=now()+interval '36 hours' where id=sid;
 o:=o||E'\nINFO '||schlacht_dorf_info(sid)::text||' lage '||(spieler_lage(u)::text);
 begin r:=schlacht_aufruf(sid,'V','offen','fragen',null,'hier',null); o:=o||E'\nFRAGEN/HIER '||r::text||' seite '||sch_seite(sid,u)||' V='||sch_staerke(sid,'V')||' heere '||(select string_agg((h->>'name')||' n'||(h->>'anzahl')||' gr'||(h->>'gr')||' ich'||(h->>'ich'),';') from json_array_elements(welt_unterwegs()->'heere') h); raise exception 'x1'; exception when others then if sqlerrm<>'x1' then o:=o||E'\nE1 '||sqlerrm; end if; end;
 begin r:=schlacht_aufruf(sid,'V','offen','alle',null,'direkt',null); o:=o||E'\nALLE/DIREKT '||r::text||' lage '||spieler_lage(u)::text||' V='||sch_staerke(sid,'V')||' nahrung '||(select (res->>'nahrung')||' bonus '||bonus from village_eco where village_id=2)||' heere '||(select string_agg((h->>'name')||' n'||(h->>'anzahl')||' gr'||(h->>'gr'),';') from json_array_elements(welt_unterwegs()->'heere') h)||' '||schlacht_teilnahme(sid,'hier')::text||' seite '||sch_seite(sid,u)||schlacht_teilnahme(sid,'direkt')::text; raise exception 'x1'; exception when others then if sqlerrm<>'x1' then o:=o||E'\nE2 '||sqlerrm; end if; end;
 begin r:=schlacht_aufruf(sid,'V','hinterhalt','fragen',null,'direkt',null); o:=o||E'\nHINT '||r::text||' innen '||left((welt_unterwegs()->'vermummte')::text,700);
   select id into v from profiles where id<>u and heim_ort(id) not in ('v2','v10') limit 1;
   perform set_config('request.jwt.claims', json_build_object('sub',v,'role','authenticated')::text, true);
   o:=o||E'\n AUSSEN '||left((welt_unterwegs()->'vermummte')::text,500)||' heere '||(select count(*) from json_array_elements(welt_unterwegs()->'heere'))||' spieler '||welt_spieler(u,'v2',false)::text||' v-kraefte '||(select json_array_length(e->'kraefte'->'v') from json_array_elements(schlacht_status()) e where (e->>'id')::bigint=sid);
   perform set_config('request.jwt.claims', json_build_object('sub',u,'role','authenticated')::text, true);
 raise exception 'x1'; exception when others then perform set_config('request.jwt.claims', json_build_object('sub',u,'role','authenticated')::text, true); if sqlerrm<>'x1' then o:=o||E'\nE3 '||sqlerrm; end if; end;
 foreach q in array array['ueben','brett','haupt','weg','ort'] loop begin
   r:=schlacht_aufruf(sid,'V','offen','allein',null,'nach',null); st:=r->>'text';
   if q='ueben' then insert into beschaeftigung(player_id,art,start,bis) select u,id,now()-interval '1 hour',now()+interval '5 hours' from beschaeftigung_arten limit 1;
   elsif q in ('brett','haupt') then insert into quest_runs(player_id,quest_id,szene) select u,t.id,(select k from jsonb_object_keys(t.def->'szenen') k where not coalesce(t.def->'heim','[]'::jsonb) ? k limit 1) from quest_templates t where t.art=q and t.def ? 'szenen' limit 1;
   elsif q='weg' then update profiles set aufenthalt='v3',weg_von='v2',weg_ab=now()-interval '10 minutes',weg_bis=now()+interval '30 minutes' where id=u;
   else update profiles set aufenthalt='v4',weg_bis=null where id=u; end if;
   st:=st||' | '||(spieler_lage(u)->>'zustand')||' min '||sch_reise_min(u,'v10');
   perform schlacht_autoreise_tick(); st:=st||' frueh:'||(spieler_lage(u)->>'zustand');
   update schlachten set prep_bis=now()+make_interval(mins=>sch_reise_min(u,'v10')+5) where id=sid;
   perform schlacht_autoreise_tick(); st:=st||' los:'||(spieler_lage(u)->>'zustand')||' nach '||coalesce(spieler_lage(u)->>'nach','-')||' rechtzeitig '||coalesce(((spieler_lage(u)->>'bis')::timestamptz<=(select prep_bis from schlachten where id=sid))::text,'-')||' offeneQ '||(select count(*) from quest_runs where player_id=u and status='laeuft')||' besch '||(select count(*) from beschaeftigung where player_id=u and ende_at is null);
   if q='haupt' then update schlachten set prep_bis=now()-interval '1 second' where id=sid; st:=st||' abzug '||sch_abzug(sid); update schlachten set status='kampf' where id=sid; update quest_runs set status='fertig',heimweg_offen=true where player_id=u and status='laeuft'; perform schlacht_autoreise_tick(); st:=st||' danach:'||(spieler_lage(u)->>'zustand')||' '||coalesce(spieler_lage(u)->>'nach','-'); end if;
   o:=o||E'\n'||q||': '||st; raise exception 'x1'; exception when others then if sqlerrm<>'x1' then o:=o||E'\n'||q||' FEHLER '||sqlerrm||' '||coalesce(st,''); end if; end; end loop;
 begin perform schlacht_aufruf(sid,'V','offen','allein',null,'nach',null); o:=o||E'\nGILDE '||gilde_schlacht_rufen(sid)::text; raise exception 'x1'; exception when others then if sqlerrm<>'x1' then o:=o||E'\nE4 '||sqlerrm; end if; end;
 begin perform schlacht_aufruf(sid,'V','offen','fragen',null,'hier',null); perform sch_aufloesen(sid); o:=o||E'\nENDE '||(select ergebnis->>'text' from schlachten where id=sid)||' dank '||(select count(*) from hinweise h where h.player_id=u and h.ref @> jsonb_build_object('schlacht_dank',sid)); raise exception 'x1'; exception when others then if sqlerrm<>'x1' then o:=o||E'\nE5 '||sqlerrm; end if; end;
 raise exception '%', o;
end $t$;
