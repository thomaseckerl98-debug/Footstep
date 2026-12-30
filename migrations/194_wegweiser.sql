-- Wegweiser, erstes Feuer, erster Bau

insert into public.quest_templates (id, titel, beschreibung, voraussetzung, def, art, schwierigkeit, rollen, kurz)
values ('erstes_feuer', 'Das erste Feuer', 'Das Langhaus ist kalt. Jemand sitzt vor der Feuerstelle und könnte Gesellschaft brauchen.', '{"wissen": "erstes_feuer_offen"}', $q${"start": "feuer", "szenen": {"feuer": {"ort": "dorf", "text": "Es wird dunkel. Der Wind fährt durch die Ritzen, und die große Feuerstelle im Langhaus ist noch kalt. {A} sitzt davor und pustet in ein Häufchen Späne. Es qualmt nur. „Ein Dorf ohne Feuer ist bloß ein paar Dächer“, sagt {A}. „Hilfst du mir?“", "optionen": [{"text": "„Natürlich. Ich hole trockenes Holz.“", "weiter": "holz"}, {"text": "Dich erst einmal dazusetzen und zuhören", "weiter": "zuhoeren"}]}, "zuhoeren": {"ort": "dorf", "text": "{A} rückt ein Stück zur Seite. „Bei uns daheim gab es einen Topf, der nie ganz leer wurde. Wer kam, warf etwas hinein. Wer Hunger hatte, nahm etwas heraus. Niemand hat je gezählt.“ Eine Weile ist es still. „Den Topf habe ich mitgebracht. Ich hab mich nur noch nicht getraut, ihn aufzuhängen.“", "optionen": [{"text": "„Dann hängen wir ihn heute auf. Ich hole Holz.“", "folgen": {"flag": ["topf"]}, "weiter": "holz"}]}, "holz": {"ort": "dorf", "text": "Hinter dem Langhaus liegen dicke Scheite. Ein paar gute Hiebe, und sie passen unter jeden Topf.", "optionen": [], "minispiel": {"art": "axt", "titel": "Holz für das erste Feuer", "schwer": 1, "erfolg": {"text": "Die Scheite springen sauber auseinander. Kurz darauf prasselt es, und die Wände werden golden.", "weiter": "gast"}, "misserfolg": {"text": "Die Axt bleibt zweimal stecken. {A} lacht, nicht über dich, sondern mit dir, und zu zweit geht es doch. Bald prasselt das Feuer.", "weiter": "gast"}}}, "gast": {"ort": "dorf", "text": "Das Licht fällt durch die offene Tür auf den Weg. Einer nach dem anderen kommt herein, um sich die Hände zu wärmen. Nur {B} bleibt auf der Schwelle stehen, ein kleines Bündel unter dem Arm. „Ich wollte nicht stören.“", "optionen": [{"text": "Zur Seite rücken und auf den freien Platz klopfen", "weiter": "buendel"}, {"text": "„Wer da steht, lässt die Wärme raus. Komm rein!“", "weiter": "buendel"}]}, "buendel": {"ort": "dorf", "text": "{B} setzt sich und wickelt das Bündel aus: ein halbes Brot, zwei Rüben und ein Stück Käse, sorgsam in Leinen geschlagen. „Mehr habe ich nicht. Aber allein schmeckt es mir hier nicht.“", "optionen": [{"text": "„In den Topf damit. Jeder gibt, jeder nimmt.“", "wenn": {"flag": "topf"}, "weiter": "ende_topf"}, {"text": "Das Brot brechen und herumreichen", "weiter": "ende_brot"}, {"text": "{B} nach einem Lied von daheim fragen", "weiter": "ende_lied"}]}, "ende_topf": {"ort": "dorf", "ende": true, "text": "{A} hängt den Topf über das Feuer, ganz vorsichtig. Rüben, Käserinde, eine Handvoll Kräuter aus irgendeiner Schürze. Es wird die seltsamste Suppe, die du je gegessen hast, und alle wollen einen zweiten Teller. Als du spät hinausgehst, brennt drinnen noch Licht. Der Topf ist nicht ganz leer.", "folgen": {"sym": {"A": 6, "B": 5}, "dorf": {"stimmung": 5}, "merkt": {"A": "{held} hat mit mir das erste Feuer gemacht und meinen alten Topf aufgehängt.", "B": "{held} hat mir am ersten Abend einen Platz am Feuer freigehalten."}, "chronik": ["erstes_feuer", "Am ersten Abend haben wir den Topf von {A} über das Feuer gehängt. Seitdem ist er nie ganz leer."]}}, "ende_brot": {"ort": "dorf", "ende": true, "text": "Das Brot wandert von Hand zu Hand, und am Ende hat jeder ein Stück. Es ist nicht viel. {B} schaut in die Runde und lächelt zum ersten Mal. „Jetzt schmeckt es“, sagt {B}. Draußen steht der Wind still.", "folgen": {"sym": {"A": 4, "B": 7}, "dorf": {"stimmung": 4}, "merkt": {"A": "{held} hat mit mir das erste Feuer im Langhaus gemacht.", "B": "{held} hat mein Brot mit allen geteilt, und plötzlich war ich nicht mehr allein."}, "chronik": ["erstes_feuer", "Am ersten Abend haben wir im Langhaus das Brot von {B} geteilt."]}}, "ende_lied": {"ort": "dorf", "ende": true, "text": "{B} wird rot, räuspert sich und beginnt ganz leise. Beim zweiten Vers summt {A} mit, beim dritten kennen alle die Melodie. Niemand weiß, woher. Du trägst sie noch im Ohr, als du dich schlafen legst.", "folgen": {"sym": {"A": 4, "B": 7}, "dorf": {"stimmung": 5}, "merkt": {"A": "{held} hat mit mir das erste Feuer im Langhaus gemacht.", "B": "{held} wollte am ersten Abend mein Lied hören. Alle haben mitgesummt."}, "chronik": ["erstes_feuer", "Am ersten Abend hat {B} im Langhaus ein Lied von daheim gesungen."]}}}}$q$::jsonb, 'haupt', 1, '{}', 'Ein ruhiger Abend, etwa fünf Minuten.')
on conflict (id) do update set titel = excluded.titel, beschreibung = excluded.beschreibung, voraussetzung = excluded.voraussetzung, def = excluded.def, kurz = excluded.kurz;

alter table public.profiles add column if not exists zuletzt_da timestamptz;
alter table public.profiles add column if not exists besuch_ab timestamptz;

-- Der Rat beginnt am ersten Abend etwas Kleines; alle packen an, darum steht es am nächsten Morgen
create or replace function public.erster_bau(p_v bigint) returns void language plpgsql security definer set search_path to 'public' as $f$
declare r jsonb; e village_eco; x jsonb; pr bigint;
begin
  perform eco_tick(p_v);
  if exists (select 1 from village_projects where village_id = p_v) then return; end if;
  select * into e from village_eco where village_id = p_v; if e.village_id is null then return; end if;
  r := eco_rates(p_v, eco_season(now()));
  select y into x from jsonb_array_elements(eco_candidates(p_v, r, e.res, e.stimmung, e.hunger_h::int, 40)) y
   where y->>'art' = 'neu' and y->>'gebaeude' <> 'feld' and coalesce((y->'kosten'->>'holz')::numeric, 0) <= (e.res->>'holz')::numeric and coalesce((y->'kosten'->>'stein')::numeric, 0) <= (e.res->>'stein')::numeric
     and coalesce((y->'kosten'->>'waren')::numeric, 0) <= (e.res->>'waren')::numeric order by (y->>'score')::numeric desc limit 1;
  if x is null then return; end if;
  insert into village_projects (village_id, art, gebaeude, plot, stufe, kosten, arbeit_soll, grund, reihe)
    values (p_v, 'neu', x->>'gebaeude', (x->>'plot')::int, 1, x->'kosten', least((x->>'arbeit')::numeric, greatest(5, round((r->>'bau')::numeric * 0.5 * 8))), 'Am ersten Abend packen alle mit an.', 1) returning id into pr;
  perform eco_log(p_v, 'plan', 'Der Dorfrat hat beschlossen: ' || eco_nom((select dat from eco_buildings where id = x->>'gebaeude')) || ' soll gebaut werden. Am ersten Abend packen alle mit an.', null, now());
  perform bau_nachruecken(p_v);
exception when others then perform tick_fehler_merken('erster_bau', sqlerrm);
end $f$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.startregion_waehlen(text)'::regprocedure);
  if position($n0$  perform erster_bau(v.id);
  return json_build_object('ok', true, 'dorf', nm,$n0$ in d) = 0 then
    if position($o0$  return json_build_object('ok', true, 'dorf', nm,$o0$ in d) = 0 then raise exception 'Patch startregion_waehlen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  return json_build_object('ok', true, 'dorf', nm,$o0$, $n0$  perform erster_bau(v.id);
  return json_build_object('ok', true, 'dorf', nm,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_list()'::regprocedure);
  if position($n0$where t.art = 'haupt' and t.fundort is null and (t.id <> 'erstes_feuer' or exists (select 1 from player_journal j0 where j0.player_id = uid and j0.key = 'erstes_feuer_offen')) and not exists$n0$ in d) = 0 then
    if position($o0$where t.art = 'haupt' and t.fundort is null and not exists$o0$ in d) = 0 then raise exception 'Patch quest_list(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$where t.art = 'haupt' and t.fundort is null and not exists$o0$, $n0$where t.art = 'haupt' and t.fundort is null and (t.id <> 'erstes_feuer' or exists (select 1 from player_journal j0 where j0.player_id = uid and j0.key = 'erstes_feuer_offen')) and not exists$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.heute()'::regprocedure);
  if position($n0$from (select q.*, row_number() over (partition by q.art order by q.rnd) rn from (
      select distinct on (n.id) n.id as npc, a.id as art, random() as rnd from npcs n join tagwerk_arten a on n.job = any(a.jobs)
      where n.village_id = v.id and n.tot_at is null$n0$ in d) = 0 then
    if position($o0$from (
      select distinct on (n.id) n.id as npc, a.id as art, random() as rnd from npcs n join tagwerk_arten a on n.job = any(a.jobs)
      where n.village_id = v.id and n.tot_at is null$o0$ in d) = 0 then raise exception 'Patch heute(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from (
      select distinct on (n.id) n.id as npc, a.id as art, random() as rnd from npcs n join tagwerk_arten a on n.job = any(a.jobs)
      where n.village_id = v.id and n.tot_at is null$o0$, $n0$from (select q.*, row_number() over (partition by q.art order by q.rnd) rn from (
      select distinct on (n.id) n.id as npc, a.id as art, random() as rnd from npcs n join tagwerk_arten a on n.job = any(a.jobs)
      where n.village_id = v.id and n.tot_at is null$n0$);
  end if;
  if position($n1$) q) x where x.rn = 1
    order by x.rnd limit greatest($n1$ in d) = 0 then
    if position($o1$) x
    order by x.rnd limit greatest($o1$ in d) = 0 then raise exception 'Patch heute(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$) x
    order by x.rnd limit greatest($o1$, $n1$) q) x where x.rn = 1
    order by x.rnd limit greatest($n1$);
  end if;
  execute d;
end $p$;


-- Startet „Das erste Feuer“ mit zwei echten Bewohnern des eigenen Dorfes
create or replace function public.erstes_feuer_start() returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); vid bigint := mein_dorf(uid); ids bigint[]; ro jsonb; r json; rid bigint;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select array_agg(id) into ids from (select n.id from npcs n left join npc_relations x on x.npc_id = n.id and x.player_id = uid where n.village_id = vid and n.tot_at is null and not n.namenlos and coalesce(n.zustand, 'gesund') = 'gesund'
    order by coalesce(x.sympathy, 0) desc, n.id limit 2) q;
  if coalesce(array_length(ids, 1), 0) < 2 then raise exception 'Heute Abend sind alle beschäftigt.'; end if;
  if not exists (select 1 from player_journal where player_id = uid and key = 'erstes_feuer_offen') then
    insert into player_journal (player_id, kind, key, title, text, status) values (uid, 'auftrag', 'erstes_feuer_offen', 'Das erste Feuer', 'Im Langhaus ist es noch kalt. Vielleicht setzt sich heute Abend jemand dazu.', 'offen'); end if;
  r := quest_start('erstes_feuer', '{}'); if not (r->>'ok')::boolean then return r; end if;
  select id into rid from quest_runs where player_id = uid and quest_id = 'erstes_feuer' and status = 'laeuft' order by id desc limit 1;
  select jsonb_object_agg(k, jsonb_build_object('id', n.id, 'name', n.name, 'beruf', n.job)) into ro from (values ('A', ids[1]), ('B', ids[2])) z(k, i) join npcs n on n.id = z.i;
  update quest_runs set rollen = ro where id = rid;
  return json_build_object('ok', true, 'view', quest_view(rid));
end $f$;

-- ───────── Der Wegweiser: ein freundlicher Vorschlag nach dem anderen ─────────
create or replace function public.naechster_schritt() returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); vid bigint := mein_dorf(uid); p profiles; s jsonb := '[]'; l json; z text; qn int; x record; gruss text; weg_tage int; seit timestamptz; geredet boolean; geholfen boolean; bau record; neu boolean; n int;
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
  geredet := exists (select 1 from npc_memories where player_id = uid and conv is not null); geholfen := exists (select 1 from tagwerk where player_id = uid and status <> 'offen'); neu := qn < 3 or not geredet;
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
    select count(distinct npc_id) into n from npc_memories where player_id = uid and conv is not null and created_at > now() - interval '12 hours';
    -- 5. reden: wer beim Feuer dabei war, sonst wer dich mag und lange nichts gehört hat
    for x in select q.id, q.name, q.job, (exists (select 1 from npc_memories m where m.npc_id = q.id and m.player_id = uid and m.text like '%erste Feuer%' or m.npc_id = q.id and m.player_id = uid and m.text like '%ersten Abend%')) feuer from npcs q left join npc_relations r on r.npc_id = q.id and r.player_id = uid
             where n < 2 and q.village_id = vid and q.tot_at is null and not q.namenlos and not exists (select 1 from npc_memories m where m.npc_id = q.id and m.player_id = uid and m.kind in ('gespraech', 'probe') and m.created_at > now() - interval '25 minutes') and not exists (select 1 from npc_memories m where m.npc_id = q.id and m.player_id = uid and m.conv is not null and m.created_at > now() - case when neu then interval '20 hours' else interval '3 days' end)
             order by 4 desc, coalesce(r.sympathy, 0) desc, q.id limit 1 loop
      s := s || jsonb_build_object('p', case when not geredet then 5 when n = 0 then 6 else 8.2 end, 'id', 'reden' || x.id, 'art', 'reden', 'ziel', x.id, 'text', case when not geredet then x.name || ' winkt dir zu. Sag doch mal Hallo.' when x.feuer then x.name || ' denkt noch an euren Abend am Feuer.' else x.name || ' würde sich über einen kurzen Plausch freuen.' end, 'knopf', 'Hingehen');
    end loop;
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
revoke execute on function public.erster_bau(bigint) from public, anon, authenticated;
revoke execute on function public.naechster_schritt(), public.erstes_feuer_start() from public, anon;
grant execute on function public.naechster_schritt(), public.erstes_feuer_start() to authenticated;
