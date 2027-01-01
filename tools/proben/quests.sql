do $t$ declare a record; k int; i int; r quest_runs; rid bigint; j jsonb; sz jsonb; nopt int; nr int; ok int:=0; mini int:=0; rat int:=0; o text:=''; v int := 0; begin
for a in select z.id, z.player_id from (select x.id, x.player_id, row_number() over (partition by coalesce(to_jsonb(x)->>'quest_id', to_jsonb(x)->>'template_id', to_jsonb(x)->>'template', x.id::text) order by x.id desc) rn from quest_offers x where to_jsonb(x)->>'status'='offen') z where rn=1 loop
 v := v+1;
 for k in 1..4 loop
  begin
   perform set_config('request.jwt.claims', json_build_object('sub', a.player_id,'role','authenticated')::text, true);
   update quest_runs set status='abgebrochen' where player_id=a.player_id and status='laeuft';
   update profiles set weg_bis=null, aufenthalt=heim_ort(id) where id=a.player_id; update beschaeftigung set ende_at=now() where player_id=a.player_id and ende_at is null; -- wer beschäftigt ist, kann nicht aufbrechen
   j := quest_take(a.id,'{}')::jsonb; rid := null; select id into rid from quest_runs where player_id=a.player_id and status='laeuft' order by id desc limit 1;
   if rid is null then raise exception 'kein Lauf: %', left(j::text,200); end if;
   for i in 1..60 loop
    select * into r from quest_runs where id=rid; exit when r.status<>'laeuft';
    sz := (select def->'szenen'->r.szene from quest_templates where id=r.quest_id);
    if sz ? 'reise' then update quest_runs set warte_bis=null where id=rid; perform quest_choose(rid,1); continue; end if;
    -- Minispiel mit 65 % Erfolg, Rätsel zur Hälfte richtig
    if sz ? 'minispiel' then mini:=mini+1; perform quest_minigame(rid, random()<0.65); continue; end if;
    if sz ? 'raetsel' then rat:=rat+1; perform quest_answer(rid, case when random()<0.5 then sz->'raetsel'->'antworten'->>0 else 'keine Ahnung' end); continue; end if;
    select count(*), (array_agg(n order by random()))[1] into nopt, nr from jsonb_array_elements(sz->'optionen') with ordinality e(x,n) where q_cond(r, x->'wenn');
    if nopt=0 then raise exception 'SACKGASSE %', r.szene; end if;
    perform quest_choose(rid,nr); end loop;
   select * into r from quest_runs where id=rid; if r.status='laeuft' then raise exception 'ENDLOS %', r.szene; end if;
   raise exception 'OK';
  exception when others then if sqlerrm='OK' then ok:=ok+1; else o := o||E'\n'||coalesce(r.quest_id,'?')||' '||a.id||': '||left(sqlerrm,160); end if; end;
 end loop; end loop; raise exception 'Angebote % ok %, Minispiele %, Rätsel % %', v, ok, mini, rat, o; end $t$;
