-- Bauaufträge per Brieftaube: Der Reichsgründer (und jeder Lehnsherr für seine Lehen) schickt Orten seines Reichs einen Bauauftrag,
-- wahlweise mit einem Viertel der Baukosten aus dem eigenen Lager. Der Karren kommt nach der Taube an.
alter table welt_orte add column if not exists auftrag jsonb;

create or replace function public.bauauftrag_darf(p_uid uuid, o welt_orte) returns boolean language sql stable security definer set search_path to 'public' as $f$
  select p_uid is not null and o.id is distinct from heim_ort(p_uid) and (o.village_id is not null or o.art in ('dorf', 'kloster'))
    and (o.herr = p_uid or exists (select 1 from welt_reiche r where r.id = o.reich and r.id <> 'frei' and r.gruender = p_uid and r.aufgeloest is null));
$f$;

-- Orte ohne eigenes Dorf im Spiel: überschaubare Auswahl mit Aufwand wie bei ki_vorhaben_waehlen
create or replace function public.bauauftrag_ki(o welt_orte) returns jsonb language sql stable set search_path to 'public' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('gebaeude', a, 'name', nm, 'was', was, 'aufwand', auf, 'kosten', k, 'schutz', sch, 'grund', gr) order by nr), '[]') from (values
    (1, 'palisade', 'Palisade', 'eine Palisade', 2.0, '{"holz":150}'::jsonb, true, 'Hält Plünderer draußen.', coalesce(o.mauer, 0) = 0),
    (2, 'wachturm', 'Wachturm', 'einen Wachturm', 1.8, '{"holz":84}'::jsonb, true, 'Wer früh warnt, verliert weniger.', coalesce(o.tuerme, 0) < 2),
    (3, 'haus', 'Wohnhaus', 'ein neues Haus', 1.0, '{"holz":75,"stein":21}'::jsonb, false, 'Platz für eine weitere Familie.', o.haeuser < case when 'weiler' = any(o.spezial) then 7 when o.art = 'kloster' then 9 else 22 end),
    (4, 'brunnen', 'Brunnen', 'einen neuen Brunnen', 0.8, '{"stein":50}'::jsonb, false, 'Hebt den Wohlstand ein wenig.', true),
    (5, 'scheune', 'Scheune', 'eine große Scheune', 1.3, '{"holz":120}'::jsonb, false, 'Hebt den Wohlstand ein wenig.', true),
    (6, 'muehle', 'Mühle', 'eine Mühle', 2.0, '{"holz":120,"stein":40}'::jsonb, false, 'Mahlt für die ganze Gegend.', o.haeuser >= 8 and not 'muehle' = any(o.spezial)),
    (7, 'markt', 'Marktplatz', 'einen Marktplatz', 2.5, '{"holz":84}'::jsonb, false, 'Zieht Händler an.', o.haeuser >= 11 and not 'markt' = any(o.spezial))
  ) x(nr, a, nm, was, auf, k, sch, gr, ok) where ok;
$f$;

create or replace function public.bauauftrag_anteil(p_kosten jsonb) returns jsonb language sql immutable set search_path to 'public' as $f$
  select coalesce(jsonb_object_agg(k, ceil(v::numeric * 0.25)), '{}') from jsonb_each_text(coalesce(p_kosten, '{}')) x(k, v) where k in ('holz', 'stein', 'waren') and v::numeric > 0;
$f$;

create or replace function public.bauauftrag_leiter(o welt_orte) returns json language sql stable security definer set search_path to 'public' as $f$
  select case when a.meister_typ = 'spieler' then json_build_object('name', (select character_name from profiles where id = a.meister_player), 'spieler', true, 'uid', a.meister_player)
    when o.herr is not null and (o.statthalter_npc is not null or o.statthalter_spieler is not null) then json_build_object('name', lehen_statthalter_name(o), 'spieler', false)
    else json_build_object('name', coalesce((select name from npcs where id = a.vorsteher_npc and tot_at is null), 'Der Dorfrat'), 'spieler', false) end
  from (select 1) e left join dorf_amt a on a.village_id = o.village_id;
$f$;

create or replace function public.bauauftrag_optionen(p_ort text) returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); o welt_orte; e village_eco; c jsonb;
begin
  select * into o from welt_orte where id = p_ort;
  if o.id is null or not bauauftrag_darf(uid, o) then raise exception 'Diesem Ort kannst du keine Bauaufträge geben.'; end if;
  if o.village_id is null then
    return (select coalesce(json_agg((y - 'aufwand') || jsonb_build_object('material', bauauftrag_anteil(y->'kosten'))), '[]') from jsonb_array_elements(bauauftrag_ki(o)) y);
  end if;
  perform eco_tick(o.village_id); select * into e from village_eco where village_id = o.village_id;
  c := eco_candidates(o.village_id, e.rates, e.res, e.stimmung, e.hunger_h::int, 150);
  return (select coalesce(json_agg(json_build_object('gebaeude', q.g, 'name', q.nm || case when q.art = 'ausbau' then ' ausbauen (Stufe ' || q.st || ')' else '' end, 'kosten', q.k, 'material', bauauftrag_anteil(q.k), 'schutz', q.sch,
      'grund', q.gr, 'im_lager', dv_fehlt(q.k, e.res) = '{}'::jsonb) order by q.sch desc, q.art = 'neu' desc, q.sc desc), '[]')
    from (select distinct on (y->>'gebaeude') y->>'gebaeude' g, y->>'name' nm, y->>'art' art, y->>'stufe' st, y->'kosten' k, y->>'grund' gr, (y->>'score')::numeric sc,
            y->>'gebaeude' in ('palisade', 'steinmauer', 'wachturm', 'torhaus', 'steinturm', 'wassergraben', 'kaserne', 'ruestkammer') sch
          from jsonb_array_elements(c) y order by y->>'gebaeude', (y->>'score')::numeric desc) q
    where q.sch or q.sc in (select s from (select (y->>'score')::numeric s from jsonb_array_elements(c) y order by 1 desc limit 16) z));
end $f$;

create or replace function public.bauauftrag_info() returns json language plpgsql stable security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); von text; p profiles;
begin
  select * into p from profiles where id = uid;
  von := case when p.weg_bis > now() then coalesce(p.weg_von, heim_ort(uid)) else coalesce(p.aufenthalt, heim_ort(uid)) end;
  return json_build_object('material_erlaubt', coalesce(amt_ist_meister(uid, vid), false), 'res', (select res from village_eco where village_id = vid),
    'orte', (select coalesce(json_agg(x order by (x->>'umkaempft')::boolean desc, (x->>'angriffe')::int desc, x->>'name'), '[]') from (
      select jsonb_build_object('id', o.id, 'name', o.name, 'art', o.art, 'lehen', o.herr = uid, 'leiter', bauauftrag_leiter(o)->>'name', 'leiter_spieler', coalesce((bauauftrag_leiter(o)->>'spieler')::boolean, false),
        'mauer', case when o.village_id is not null then case when v.layout::text like '%"steinmauer"%' then 2 when v.layout::text like '%"palisade"%' then 1 else 0 end else coalesce(o.mauer, 0) end,
        'angriffe', (select count(*) from schlachten s where s.ort = o.id and s.art = 'belagerung' and s.prep_ab > now() - interval '21 days'),
        'umkaempft', exists (select 1 from schlachten s where s.ort = o.id and s.status in ('vorbereitung', 'kampf')),
        'minuten', greatest(10, coalesce(reise_minuten(von, o.id), 120)),
        'im_bau', coalesce(o.vorhaben->>'name', (select b.name from village_projects q join eco_buildings b on b.id = q.gebaeude where q.village_id = o.village_id and q.status = 'im_bau' order by q.id limit 1)),
        'unterwegs', (select jsonb_build_object('was', t.payload->>'name', 'an', t.ankunft, 'karren', t.aktion = 'baumaterial') from dorf_taube t where t.player_id = uid and not t.erledigt and t.aktion in ('bauauftrag', 'baumaterial') and t.payload->>'ort' = o.id order by t.ankunft limit 1),
        'material_ab', (select max(t.at) + interval '3 days' from dorf_taube t where t.player_id = uid and t.aktion = 'baumaterial' and t.payload->>'ort' = o.id and t.at > now() - interval '3 days')) x
      from welt_orte o left join villages v on v.id = o.village_id where bauauftrag_darf(uid, o)) y));
end $f$;

create or replace function public.bauauftrag_senden(p_ort text, p_gebaeude text, p_material boolean default false) returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); o welt_orte; opt jsonb; p profiles; von text; an timestamptz; an2 timestamptz; m jsonb; res jsonb; fehlt jsonb; nm text;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  select * into p from profiles where id = uid for update;
  select * into o from welt_orte where id = p_ort;
  if o.id is null or not bauauftrag_darf(uid, o) then raise exception 'Diesem Ort kannst du keine Bauaufträge geben.'; end if;
  if exists (select 1 from dorf_taube where player_id = uid and not erledigt and aktion in ('bauauftrag', 'baumaterial') and payload->>'ort' = p_ort) then raise exception 'Nach % ist schon ein Bauauftrag unterwegs.', o.name; end if;
  select y into opt from jsonb_array_elements(bauauftrag_optionen(p_ort)::jsonb) y where y->>'gebaeude' = p_gebaeude;
  if opt is null then raise exception 'Das kann % gerade nicht bauen.', o.name; end if;
  nm := opt->>'name';
  von := case when p.weg_bis > now() then coalesce(p.weg_von, heim_ort(uid)) else coalesce(p.aufenthalt, heim_ort(uid)) end;
  an := now() + make_interval(mins => greatest(10, coalesce(reise_minuten(von, p_ort), 120)));
  if p_material then
    if not coalesce(amt_ist_meister(uid, vid), false) then raise exception 'Über das Lager deines Dorfs entscheidet nur der Dorfmeister.'; end if;
    if exists (select 1 from dorf_taube where player_id = uid and aktion = 'baumaterial' and payload->>'ort' = p_ort and at > now() - interval '3 days') then raise exception 'Nach % ist in den letzten drei Tagen schon Material gegangen. Den Auftrag allein kannst du trotzdem schicken.', o.name; end if;
    m := opt->'material'; perform eco_tick(vid);
    select e.res into res from village_eco e where village_id = vid for update;
    fehlt := dv_fehlt(m, res);
    if fehlt <> '{}'::jsonb then raise exception 'Dafür reicht dein Lager nicht: Es fehlen %.', (select string_agg(v || ' ' || eco_res_name(k), ', ') from jsonb_each_text(fehlt) x(k, v)); end if;
    perform eco_add(vid, (select jsonb_object_agg(k, -v::numeric) from jsonb_each_text(m) x(k, v)));
    an2 := greatest(an + interval '10 minutes', now() + make_interval(mins => greatest(30, coalesce(reise_minuten(heim_ort(uid), p_ort), 120))));
    insert into dorf_taube (village_id, player_id, aktion, payload, ankunft) values (vid, uid, 'baumaterial', jsonb_build_object('ort', p_ort, 'gebaeude', p_gebaeude, 'name', nm, 'material', m), an2);
    perform eco_log(vid, 'handel', p.character_name || ' schickt einen Karren mit Baumaterial nach ' || o.name || '.', null, now());
  end if;
  insert into dorf_taube (village_id, player_id, aktion, payload, ankunft) values (vid, uid, 'bauauftrag', jsonb_build_object('ort', p_ort, 'gebaeude', p_gebaeude, 'name', nm, 'mit', p_material), an);
  return json_build_object('ok', true, 'text', 'Die Brieftaube nach ' || o.name || ' ist unterwegs und kommt gegen ' || to_char(an at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr an.'
    || case when p_material then ' Der Karren mit ' || (select string_agg(v || ' ' || eco_res_name(k), ', ') from jsonb_each_text(m) x(k, v)) || ' folgt gegen ' || to_char(an2 at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr.' else '' end);
end $f$;

-- Ankunft der Taube: Auftrag kommt an die Spitze der Bauliste. Führt ein anderer Spieler das Dorf, ist es eine Bitte am Ende seiner Liste.
create or replace function public.bauauftrag_ankunft(p_uid uuid, p jsonb) returns text language plpgsql security definer set search_path to 'public' as $f$
declare o welt_orte; e village_eco; c jsonb; x jsonb; b eco_buildings; wer text; l json; fremd boolean; rn int; was text; sp uuid; ki jsonb;
begin
  select * into o from welt_orte where id = p->>'ort' for update;
  if o.id is null or not bauauftrag_darf(p_uid, o) then return coalesce(o.name, 'Der Ort') || ' gehört nicht mehr zu dir. Der Auftrag wurde nicht angenommen.'; end if;
  select character_name into wer from profiles where id = p_uid; l := bauauftrag_leiter(o); fremd := coalesce((l->>'spieler')::boolean, false) and l->>'uid' is distinct from p_uid::text;
  if o.village_id is null then
    select y into ki from jsonb_array_elements(bauauftrag_ki(o)) y where y->>'gebaeude' = p->>'gebaeude';
    if ki is null then return o.name || ' hat das inzwischen schon.'; end if;
    ki := jsonb_build_object('art', ki->>'gebaeude', 'name', ki->>'was', 'aufwand', (ki->>'aufwand')::numeric, 'w', 1, 'befehl', true);
    if o.vorhaben is null then
      ki := ki || jsonb_build_object('fortschritt', 0, 'start', now(), 'nr', floor(random() * 1e6)::int);
      update welt_orte set vorhaben = ki, auftrag = null where id = o.id;
      perform welt_ereignis(o.id, 'bau', 'Auf Wunsch von ' || wer || ' baut ' || o.name || ' ' || (ki->>'name') || '.', interval '2 days', null, 'vh:' || o.id || ':' || (ki->>'nr'));
      return (l->>'name') || ' aus ' || o.name || ': „Wir fangen gleich an.“ Sie bauen ' || (ki->>'name') || '.';
    end if;
    update welt_orte set auftrag = ki where id = o.id;
    return (l->>'name') || ' aus ' || o.name || ': „Erst machen wir ' || (o.vorhaben->>'name') || ' fertig, dann kommt dein Auftrag dran.“';
  end if;
  perform eco_tick(o.village_id); select * into e from village_eco where village_id = o.village_id for update;
  c := eco_candidates(o.village_id, e.rates, e.res, e.stimmung, e.hunger_h::int, 150);
  select y into x from jsonb_array_elements(c) y where y->>'gebaeude' = p->>'gebaeude' order by (y->>'score')::numeric desc limit 1;
  if x is null then return o.name || ' kann das gerade nicht bauen oder hat es schon geplant.'; end if;
  select * into b from eco_buildings where id = x->>'gebaeude';
  if fremd then
    if (select count(*) from village_projects where village_id = o.village_id and status = 'geplant') >= 7 then return 'Die Bauliste von ' || o.name || ' ist voll. ' || (l->>'name') || ' muss erst Platz schaffen.'; end if;
    select coalesce(max(reihe), 0) + 1 into rn from village_projects where village_id = o.village_id and status = 'geplant';
  else
    update village_projects set status = 'verworfen' where village_id = o.village_id and status = 'geplant' and vorgeschlagen is null;
    select coalesce(min(reihe), 1) - 1 into rn from village_projects where village_id = o.village_id and status = 'geplant';
  end if;
  was := case when x->>'art' = 'neu' then b.dat || ' zu bauen' else (case when b.dat like 'eine %' then 'die ' when b.dat like 'einen %' then 'den ' else 'das ' end) || b.name || ' auszubauen' end;
  insert into village_projects (village_id, art, gebaeude, plot, stufe, kosten, arbeit_soll, grund, vorgeschlagen, reihe)
    values (o.village_id, x->>'art', x->>'gebaeude', (x->>'plot')::int, (x->>'stufe')::int, x->'kosten', (x->>'arbeit')::numeric, 'Ein Bauauftrag aus dem Reich, von ' || wer || '.', p_uid, rn);
  perform eco_log(o.village_id, 'plan', 'Eine Brieftaube von ' || wer || ' bittet ' || o.name || ', ' || was || '.', null, now());
  for sp in select s from dorf_spieler(o.village_id) s where s <> p_uid loop
    perform hinweis_neu(sp, 'info', 'Bauauftrag aus dem Reich', wer || ' bittet ' || o.name || ', ' || was || '.' || case when fremd then ' Der Auftrag steht am Ende der Bauliste; der Dorfmeister entscheidet.' else '' end, jsonb_build_object('bauauftrag', o.id, 'was', x->>'gebaeude'));
  end loop;
  return case when fremd then (l->>'name') || ' hat deine Bitte auf der Bauliste von ' || o.name || '.' else (l->>'name') || ' aus ' || o.name || ': „Steht ganz oben auf der Liste. Sobald das Material da ist, fangen wir an.“' end;
end $f$;

-- Ankunft des Karrens: Material hilft wirklich, und beide Dörfer rechnen es dem Spieler hoch an
create or replace function public.baumaterial_ankunft(p_uid uuid, p_vid bigint, p jsonb) returns text language plpgsql security definer set search_path to 'public' as $f$
declare o welt_orte; wer text; m text; ist jsonb;
begin
  select * into o from welt_orte where id = p->>'ort' for update; select character_name into wer from profiles where id = p_uid;
  select string_agg(v || ' ' || eco_res_name(k), ', ') into m from jsonb_each_text(p->'material') x(k, v);
  if o.id is null or not bauauftrag_darf(p_uid, o) then perform eco_add(p_vid, p->'material'); return 'Der Karren kam zurück: ' || coalesce(o.name, 'Der Ort') || ' gehört nicht mehr zu dir. Das Material liegt wieder im Lager.'; end if;
  if o.village_id is not null then
    perform eco_add(o.village_id, (p->'material') || '{"stimmung": 4}');
    insert into npc_relations (npc_id, player_id, sympathy, loyalty) select n.id, p_uid, 14, 33 from npcs n where n.village_id = o.village_id and n.tot_at is null
      on conflict (npc_id, player_id) do update set sympathy = least(100, npc_relations.sympathy + 4), loyalty = least(100, npc_relations.loyalty + 3), updated_at = now();
    perform eco_log(o.village_id, 'handel', wer || ' hat Baumaterial geschickt: ' || m || '. Das vergisst man hier nicht.', null, now());
  else
    ist := case when o.vorhaben->>'art' = p->>'gebaeude' then o.vorhaben else null end;
    update welt_orte set unruhe = greatest(0, unruhe - 8), wohlstand = least(98, wohlstand + 1),
      vorhaben = case when ist is not null then vorhaben || jsonb_build_object('fortschritt', least(0.95, coalesce((vorhaben->>'fortschritt')::numeric, 0) + 0.25), 'stockt', false) else vorhaben end,
      auftrag = case when ist is null and auftrag->>'art' = p->>'gebaeude' then auftrag || '{"fortschritt": 0.25}' else auftrag end where id = o.id;
    if o.statthalter_npc is not null then
      insert into npc_relations (npc_id, player_id, sympathy, loyalty) values (o.statthalter_npc, p_uid, 14, 33)
        on conflict (npc_id, player_id) do update set sympathy = least(100, npc_relations.sympathy + 4), loyalty = least(100, npc_relations.loyalty + 3), updated_at = now();
    end if;
    perform welt_ereignis(o.id, 'alltag', 'Ein Karren von ' || wer || ' bringt Baumaterial nach ' || o.name || '. Die Leute jubeln.', interval '20 hours');
  end if;
  -- das eigene Dorf ist stolz; Ansehen höchstens einmal in 20 Stunden, damit Karren keine Ansehensquelle werden
  update npc_relations r set sympathy = least(100, r.sympathy + 1), updated_at = now() from npcs n where n.id = r.npc_id and n.village_id = p_vid and n.tot_at is null and not n.namenlos and r.player_id = p_uid;
  if not exists (select 1 from ansehen_log where player_id = p_uid and grund like 'Baumaterial für %' and (to_jsonb(ansehen_log)->>'at')::timestamptz > now() - interval '20 hours') then
    perform ansehen_add(p_uid, 3, 'Baumaterial für ' || o.name);
  end if;
  return o.name || ' hat das Baumaterial bekommen: ' || m || '. Dort und bei dir zu Hause spricht man gut über dich.';
end $f$;

do $p$ declare d text; a text; b text; begin
  d := pg_get_functiondef('public.dorf_taube_tick()'::regprocedure);
  a := $x$        elsif t.aktion = 'amt' then$x$; b := $x$        elsif t.aktion = 'bauauftrag' then r := json_build_object('text', bauauftrag_ankunft(t.player_id, t.payload));
        elsif t.aktion = 'baumaterial' then r := json_build_object('text', baumaterial_ankunft(t.player_id, t.village_id, t.payload));
        elsif t.aktion = 'amt' then$x$;
  if position('bauauftrag_ankunft' in d) = 0 then
    if position(a in d) = 0 or position($x$'info', 'Brieftaube angekommen'$x$ in d) = 0 then raise exception 'Patch dorf_taube_tick: Ziel fehlt'; end if;
    d := replace(replace(d, a, b), $x$'info', 'Brieftaube angekommen'$x$, $x$'info', case when t.aktion = 'baumaterial' then 'Karren angekommen' else 'Brieftaube angekommen' end$x$); execute d;
  end if;
  d := pg_get_functiondef('public.ki_doerfer_leben()'::regprocedure);
  if position('o.auftrag' in d) = 0 then
    a := $x$      if random() < start_p * dt then
        v := ki_vorhaben_waehlen(o) || jsonb_build_object('fortschritt', 0,$x$;
    if position(a in d) = 0 then raise exception 'Patch ki_doerfer_leben: Ziel fehlt'; end if;
    d := replace(d, a, $x$      if o.auftrag is not null or random() < start_p * dt then
        if o.auftrag is not null then update welt_orte set auftrag = null where id = o.id; end if;
        v := coalesce(o.auftrag, ki_vorhaben_waehlen(o)) || jsonb_build_object('fortschritt', coalesce((o.auftrag->>'fortschritt')::numeric, 0),$x$); execute d;
  end if;
end $p$;

revoke execute on function public.bauauftrag_darf(uuid, welt_orte), public.bauauftrag_ki(welt_orte), public.bauauftrag_anteil(jsonb), public.bauauftrag_leiter(welt_orte), public.bauauftrag_ankunft(uuid, jsonb), public.baumaterial_ankunft(uuid, bigint, jsonb) from public, anon, authenticated;
revoke execute on function public.bauauftrag_info(), public.bauauftrag_optionen(text), public.bauauftrag_senden(text, text, boolean) from public, anon;
grant execute on function public.bauauftrag_info(), public.bauauftrag_optionen(text), public.bauauftrag_senden(text, text, boolean) to authenticated;
