-- 069: Dorfverwaltung (erzeugt von tools/m069.py)

alter table public.village_projects add column if not exists reihe int;
alter table public.dorf_amt add column if not exists arbeitstag_at timestamptz;

create table if not exists public.dorf_einladungen (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  npc_id bigint not null references public.npcs(id) on delete cascade,
  at timestamptz not null default now(), angenommen boolean not null default false
);
create index if not exists dorf_einladungen_idx on public.dorf_einladungen (player_id, npc_id, at);
alter table public.dorf_einladungen enable row level security;

-- Wer darf das Dorf lenken? Der Dorfmeister – sonst niemand (Vorschläge laufen weiter über den Dorfrat).
create or replace function public.dv_dorf(p_uid uuid) returns bigint language sql stable security definer set search_path = public as $$
  select mein_dorf(p_uid);
$$;

create or replace function public.dv_fehlt(p_kosten jsonb, p_res jsonb) returns jsonb language sql immutable as $$
  select coalesce(jsonb_object_agg(k, ceil(v::numeric - coalesce((p_res->>k)::numeric, 0))), '{}'::jsonb)
  from jsonb_each_text(coalesce(p_kosten, '{}'::jsonb)) x(k, v) where coalesce((p_res->>k)::numeric, 0) < v::numeric;
$$;

-- Ungefähr wann das Material da ist (Stunden), nach dem aktuellen Zuwachs; null = kommt so nicht zusammen
create or replace function public.dv_eta(p_fehlt jsonb, p_trend jsonb) returns numeric language sql immutable as $$
  select case when p_fehlt = '{}'::jsonb then 0
              when exists (select 1 from jsonb_each_text(p_fehlt) x(k, v) where coalesce((p_trend->>k)::numeric, 0) <= 0.01) then null
              else (select max(v::numeric / (p_trend->>k)::numeric) from jsonb_each_text(p_fehlt) x(k, v)) end;
$$;

create or replace function public.dv_wirkung(b eco_buildings) returns text language sql stable security definer set search_path = public as $$
  select concat_ws(' · ',
    case when b.wohnraum > 0 then '+' || b.wohnraum || ' Wohnraum' end,
    case b.rolle when 'nahrung' then 'mehr Nahrung' when 'holz' then 'mehr Holz' when 'stein' then 'mehr Stein' when 'waren' then 'mehr Waren'
                 when 'lager' then 'größere Lager' when 'schutz' then 'mehr Schutz' end,
    case when b.stimmung > 0 then 'Stimmung +' || b.stimmung when b.stimmung < 0 then 'Stimmung ' || b.stimmung end,
    case when b.zuzug > 0 then 'lockt Leute an' end,
    (select 'Arbeitsplatz für ' || string_agg(j.job, ', ') from eco_jobs j where j.gebaeude = b.id));
$$;

-- Alles für den Reiter „Bauen“
create or replace function public.dorf_bauliste() returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); e village_eco; v villages; meister boolean; c jsonb; types text[]; pr village_projects; a dorf_amt; prof profiles;
begin
  if vid is null then return null; end if;
  perform eco_tick(vid);
  select * into e from village_eco where village_id = vid; select * into v from villages where id = vid; select * into a from dorf_amt where village_id = vid; select * into prof from profiles where id = uid;
  meister := amt_ist_meister(uid, vid);
  select coalesce(array_agg(x->>0), '{}') into types from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) x;
  c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 60);
  select * into pr from village_projects where village_id = vid and status = 'im_bau' order by id limit 1;
  return json_build_object(
    'meister', meister, 'res', e.res, 'cap', e.rates->'cap',
    'pro_tag', (select jsonb_object_agg(k, round((e.trend->>k)::numeric * 24, 1)) from jsonb_object_keys(e.trend) k),
    'bau', case when pr.id is not null then json_build_object('id', pr.id, 'name', (select name from eco_buildings where id = pr.gebaeude), 'art', pr.art, 'stufe', pr.stufe,
        'fortschritt', round(least(1, pr.arbeit_ist / pr.arbeit_soll), 2),
        'fertig_etwa', now() + make_interval(secs => greatest(0, pr.arbeit_soll - pr.arbeit_ist) / greatest(0.3, (e.rates->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100)) * 3600)) end,
    'liste', (select coalesce(json_agg(json_build_object('id', q.id, 'gebaeude', q.gebaeude, 'name', b.name, 'art', q.art, 'stufe', q.stufe, 'kosten', q.kosten,
                'fehlt', dv_fehlt(q.kosten, e.res), 'eta_h', round(dv_eta(dv_fehlt(q.kosten, e.res), e.trend)), 'grund', q.grund, 'vom_meister', q.vorgeschlagen is not null) order by q.reihe nulls last, q.id), '[]'::json)
              from village_projects q join eco_buildings b on b.id = q.gebaeude where q.village_id = vid and q.status = 'geplant'),
    'optionen', (select coalesce(json_agg(json_build_object('gebaeude', x->>'gebaeude', 'name', x->>'name', 'art', x->>'art', 'stufe', (x->>'stufe')::int, 'plot', (x->>'plot')::int,
                'kosten', x->'kosten', 'fehlt', dv_fehlt(x->'kosten', e.res), 'grund', x->>'grund', 'rolle', b.rolle, 'wirkung', dv_wirkung(b),
                'empfohlen', (x->>'score')::numeric >= 15) order by (x->>'score')::numeric desc), '[]'::json)
              from jsonb_array_elements(c) x join eco_buildings b on b.id = x->>'gebaeude'),
    'gesperrt', (select coalesce(json_agg(json_build_object('name', b.name, 'grund',
                case when not (b.benoetigt <@ types) then 'braucht zuerst: ' || (select string_agg(bb.name, ', ') from eco_buildings bb where bb.id = any(b.benoetigt) and not bb.id = any(types))
                     when exists (select 1 from jsonb_each_text(eco_kosten(b, 1)) x(k, val) where val::numeric > coalesce((e.rates->'cap'->>k)::numeric, 9999)) then 'die Lager sind zu klein dafür (braucht ' || (select string_agg(val || ' ' || eco_res_name(k), ', ') from jsonb_each_text(eco_kosten(b, 1)) x(k, val)) || ')'
                     when exists (select 1 from village_projects p where p.village_id = vid and p.status in ('geplant', 'im_bau') and p.gebaeude = b.id and p.art = 'neu') then 'ist schon geplant'
                     else 'gerade kein passender Bauplatz frei' end) order by b.name), '[]'::json)
              from eco_buildings b where (b.mehrfach or not b.id = any(types)) and not exists (select 1 from jsonb_array_elements(c) x where x->>'gebaeude' = b.id and x->>'art' = 'neu')),
    'arbeitstag_ab', case when a.arbeitstag_at > now() - interval '20 hours' then a.arbeitstag_at + interval '20 hours' end,
    'vorschlag_ab', case when prof.vorschlag_at > now() - interval '20 hours' then prof.vorschlag_at + interval '20 hours' end,
    'bewohner', (e.rates->>'bewohner')::int, 'wohnraum', (e.rates->>'wohnraum')::int);
end $$;

-- Bauauftrag des Dorfmeisters: kommt auf die Bauliste (höchstens 3), jederzeit
create or replace function public.dorf_bau_anordnen(p_gebaeude text, p_plot int default null) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); e village_eco; x jsonb; c jsonb; n int; nm text; rn int; b eco_buildings;
begin
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  if not amt_ist_meister(uid, vid) then raise exception 'Bauaufträge erteilt nur der Dorfmeister.'; end if;
  perform eco_tick(vid);
  select * into e from village_eco where village_id = vid for update;
  -- Was der Rat selbst geplant hatte, legt er zur Seite, sobald der Dorfmeister bestimmt
  update village_projects set status = 'verworfen' where village_id = vid and status = 'geplant' and vorgeschlagen is null;
  select count(*) into n from village_projects where village_id = vid and status = 'geplant';
  if n >= 3 then raise exception 'Auf der Bauliste stehen schon drei Aufträge. Streich erst einen.'; end if;
  c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 60);
  select y into x from jsonb_array_elements(c) y where y->>'gebaeude' = p_gebaeude and (p_plot is null or (y->>'plot')::int = p_plot) order by (y->>'score')::numeric desc limit 1;
  if x is null then raise exception 'Das kann gerade nicht gebaut werden.'; end if;
  select * into b from eco_buildings where id = p_gebaeude;
  select coalesce(max(reihe), 0) + 1 into rn from village_projects where village_id = vid and status = 'geplant';
  select character_name into nm from profiles where id = uid;
  insert into village_projects (village_id, art, gebaeude, plot, stufe, kosten, arbeit_soll, grund, vorgeschlagen, reihe)
    values (vid, x->>'art', x->>'gebaeude', (x->>'plot')::int, (x->>'stufe')::int, x->'kosten', (x->>'arbeit')::numeric, 'Ein Bauauftrag des Dorfmeisters ' || nm || '.', uid, rn);
  perform eco_log(vid, 'plan', nm || ' hat als Dorfmeister angeordnet, ' || case when x->>'art' = 'neu' then b.dat || ' zu bauen' else (case when b.dat like 'eine %' then 'die ' when b.dat like 'einen %' then 'den ' else 'das ' end) || b.name || ' auszubauen' end || '.', null, now());
  return json_build_object('ok', true, 'text', case when n = 0 and not exists (select 1 from village_projects where village_id = vid and status = 'im_bau')
      then 'Der Rat nickt: „Wird gemacht. Sobald das Material da ist, fangen wir an.“' else 'Kommt auf die Bauliste – an Stelle ' || (n + 1) || '.' end);
end $$;

-- Bauliste umsortieren oder streichen
create or replace function public.dorf_bau_aendern(p_id bigint, p_aktion text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); ids bigint[]; i int; j int; t bigint; nm text;
begin
  if not amt_ist_meister(uid, vid) then raise exception 'Die Bauliste führt der Dorfmeister.'; end if;
  select array_agg(id order by reihe nulls last, id) into ids from village_projects where village_id = vid and status = 'geplant';
  i := array_position(ids, p_id); if i is null then raise exception 'Dieser Auftrag steht nicht (mehr) auf der Liste.'; end if;
  if p_aktion = 'entfernen' then
    update village_projects set status = 'verworfen' where id = p_id;
    select b.name into nm from village_projects q join eco_buildings b on b.id = q.gebaeude where q.id = p_id;
    perform eco_log(vid, 'plan', 'Der Dorfmeister hat ' || nm || ' von der Bauliste gestrichen.', null, now());
    ids := array_remove(ids, p_id);
  elsif p_aktion in ('hoch', 'runter') then
    j := case when p_aktion = 'hoch' then i - 1 else i + 1 end;
    if j < 1 or j > array_length(ids, 1) then return json_build_object('ok', true); end if;
    t := ids[i]; ids[i] := ids[j]; ids[j] := t;
  else raise exception 'Unbekannte Änderung.'; end if;
  for i in 1..coalesce(array_length(ids, 1), 0) loop update village_projects set reihe = i where id = ids[i]; end loop;
  return json_build_object('ok', true);
end $$;

-- Arbeitstag ausrufen: das ganze Dorf packt einen Tag lang für eine Sache an (einmal am Tag)
create or replace function public.dorf_arbeitstag(p_art text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); e village_eco; a dorf_amt; bew int; d jsonb; stim numeric; txt text; nm text;
begin
  if not amt_ist_meister(uid, vid) then raise exception 'Einen Arbeitstag ruft nur der Dorfmeister aus.'; end if;
  perform eco_tick(vid);
  select * into a from dorf_amt where village_id = vid for update;
  if a.arbeitstag_at > now() - interval '20 hours' then raise exception 'Die Leute haben erst vor Kurzem einen Arbeitstag hinter sich. Wieder ab % Uhr.', to_char((a.arbeitstag_at + interval '20 hours') at time zone 'Europe/Berlin', 'DD.MM. HH24:MI'); end if;
  select * into e from village_eco where village_id = vid for update;
  bew := greatest(3, (e.rates->>'bewohner')::int);
  d := case p_art
    when 'holz' then jsonb_build_object('holz', round(4 + 1.2 * bew), 'nahrung', -3 * bew)
    when 'stein' then jsonb_build_object('stein', round(2 + 0.8 * bew), 'nahrung', -3 * bew)
    when 'nahrung' then jsonb_build_object('nahrung', 5 * bew)
    when 'fest' then jsonb_build_object('nahrung', -4 * bew, 'waren', -least(5, floor(coalesce((e.res->>'waren')::numeric, 0))))
    else null end;
  if d is null then raise exception 'Unbekannter Arbeitstag.'; end if;
  if coalesce((e.res->>'nahrung')::numeric, 0) + coalesce((d->>'nahrung')::numeric, 0) < 0 then raise exception 'Dafür reichen die Vorräte nicht. Wer hungrig ist, arbeitet nicht.'; end if;
  stim := case p_art when 'holz' then -2 when 'stein' then -3 when 'nahrung' then -1 else 8 end;
  perform eco_add(vid, d);
  update village_eco set stimmung = greatest(0, least(100, stimmung + stim)) where village_id = vid;
  update dorf_amt set arbeitstag_at = now() where village_id = vid;
  select character_name into nm from profiles where id = uid;
  txt := case p_art
    when 'holz' then 'Auf Geheiß von ' || nm || ' zieht das halbe Dorf mit Äxten in den Wald. Am Abend liegen ' || (d->>'holz') || ' Ladungen Holz am Lagerplatz – und alle sind müde.'
    when 'stein' then nm || ' ruft zum Steinebrechen. Mit Hacken und Keilen holt das Dorf ' || (d->>'stein') || ' Ladungen Stein aus dem Hang. Die Rücken schmerzen.'
    when 'nahrung' then 'Sammeltag! Beeren, Pilze, Fallen im Wald, Netze im Bach – ' || (d->>'nahrung') || ' Rationen kommen zusammen.'
    else nm || ' lädt zum Dorffest. Es wird gegessen, getanzt und viel zu laut gesungen. Die Stimmung steigt.' end;
  perform eco_log(vid, 'amt', txt, null, now());
  return json_build_object('ok', true, 'text', txt);
end $$;

-- Gäste im Dorf: jeden Tag dieselben (passt zu den Wanderern, die durchs Dorf laufen)
create or replace function public.dorf_gaeste() returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); e village_eco; bew int; wr int; meister boolean; prof profiles;
begin
  if vid is null then return '[]'::json; end if;
  select * into e from village_eco where village_id = vid; select * into prof from profiles where id = uid;
  bew := (e.rates->>'bewohner')::int; wr := (e.rates->>'wohnraum')::int; meister := amt_ist_meister(uid, vid);
  return json_build_object('darf', meister or coalesce(prof.ansehen, 0) >= 70, 'meister', meister, 'bewohner', bew, 'wohnraum', wr, 'platz', bew <= wr + 1,
    'gaeste', (select coalesce(json_agg(json_build_object('id', w.id, 'name', w.name, 'job', w.job, 'look', w.look, 'wesen', npc_wesen(w.traits), 'stimmung', npc_stimmung(coalesce(w.sympathy, 0)),
        'arbeitsplatz', exists (select 1 from eco_jobs j, villages vv where vv.id = vid and j.job = w.job and exists (select 1 from jsonb_array_elements(coalesce(vv.layout, '[]'::jsonb)) lx where lx->>0 = j.gebaeude)),
        'gefragt_ab', (select max(at) + interval '3 days' from dorf_einladungen d where d.player_id = uid and d.npc_id = w.id and d.at > now() - interval '3 days'))), '[]'::json)
      from (select n.id, n.name, n.job, n.look, n.traits, r.sympathy from npcs n left join npc_relations r on r.npc_id = n.id and r.player_id = uid
            where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.namenlos and not n.reserviert
            order by md5(n.id::text || berlin_day()::text || vid::text) limit 3) w));
end $$;

-- Einen Wanderer einladen, im Dorf zu bleiben
create or replace function public.dorf_einladen(p_npc bigint) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); n npcs; r npc_relations; e village_eco; prof profiles; meister boolean; ch numeric; arbeit boolean; bew int; wr int; named int; ok boolean; nm text;
begin
  perform pruefe_im_dorf();
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  select * into prof from profiles where id = uid; meister := amt_ist_meister(uid, vid);
  if not meister and coalesce(prof.ansehen, 0) < 70 then raise exception 'Fremde ins Dorf holen darf nur der Dorfmeister – oder wer im Dorf sehr angesehen ist.'; end if;
  select * into n from npcs where id = p_npc for update;
  if n.id is null or n.tot_at is not null or n.village_id is not null or n.travel_to is not null or n.namenlos or n.reserviert then raise exception 'Diese Person ist schon weitergezogen.'; end if;
  if not exists (select 1 from json_array_elements((dorf_gaeste())->'gaeste') g where (g->>'id')::bigint = p_npc) then raise exception '% ist heute nicht bei euch zu Gast.', n.name; end if;
  if exists (select 1 from dorf_einladungen where player_id = uid and npc_id = p_npc and at > now() - interval '3 days') then raise exception 'Du hast % erst vor Kurzem gefragt. Lass ein paar Tage vergehen.', n.name; end if;
  perform eco_tick(vid);
  select * into e from village_eco where village_id = vid;
  bew := (e.rates->>'bewohner')::int; wr := (e.rates->>'wohnraum')::int;
  if bew > wr + 1 then
    return json_build_object('ok', false, 'text', n.name || ' schaut sich um. „Und wo soll ich schlafen – bei euch im Stall? Ihr habt ja selbst kaum Platz.“ (Erst mehr Wohnraum bauen.)');
  end if;
  select count(*) into named from npcs where village_id = vid and not namenlos and tot_at is null;
  if named >= npc_namen_cap(vid) + 2 then
    return json_build_object('ok', false, 'text', n.name || ' zögert. „So ein großes Dorf? Da kennt doch keiner keinen.“ (Das Dorf muss erst noch wachsen.)');
  end if;
  select * into r from npc_relations where npc_id = p_npc and player_id = uid;
  arbeit := exists (select 1 from eco_jobs j, villages vv where vv.id = vid and j.job = n.job and exists (select 1 from jsonb_array_elements(coalesce(vv.layout, '[]'::jsonb)) lx where lx->>0 = j.gebaeude))
            and not exists (select 1 from npcs o where o.village_id = vid and o.job = n.job and o.tot_at is null);
  ch := 0.3 + coalesce(r.sympathy, 0) / 150.0 + (e.stimmung - 50) / 200.0 + case when arbeit then 0.15 else 0 end
        + fert_bonus(uid, 'ueberreden') * 0.05 + case when bew > wr then -0.1 else 0 end + case when meister then 0.05 else 0 end;
  ch := greatest(0.1, least(0.9, ch));
  ok := random() < ch;
  insert into dorf_einladungen (player_id, npc_id, angenommen) values (uid, p_npc, ok);
  perform fert_xp(uid, 'ueberreden', case when ok then 3 else 1 end);
  if not ok then
    insert into npc_relations (npc_id, player_id, sympathy, loyalty) values (p_npc, uid, 1, 0)
      on conflict (npc_id, player_id) do update set sympathy = least(100, npc_relations.sympathy + 1), updated_at = now();
    return json_build_object('ok', false, 'text', n.name || ' lächelt. „Freundlich von dir. Aber mich zieht es weiter – vielleicht ein andermal.“ (In drei Tagen kannst du wieder fragen, falls ' || n.name || ' noch in der Gegend ist.)');
  end if;
  perform eco_zuzug(vid, now(), p_npc);
  insert into npc_relations (npc_id, player_id, sympathy, loyalty) values (p_npc, uid, 6, 5)
    on conflict (npc_id, player_id) do update set sympathy = least(100, npc_relations.sympathy + 6), loyalty = least(100, npc_relations.loyalty + 5), updated_at = now();
  insert into npc_memories (npc_id, player_id, kind, text, sympathy_delta) values (p_npc, uid, 'gespraech', prof.character_name || ' hat mich eingeladen, im Dorf zu bleiben. Ich bin geblieben.', 6);
  return json_build_object('ok', true, 'text', n.name || ' stellt das Bündel ab. „Ein Dach, ein Feuer und Leute, die einen fragen, ob man bleiben will … Na gut. Ich bleibe.“' || case when arbeit then ' Als ' || n.job || ' gibt es hier gleich Arbeit.' else '' end);
end $$;

revoke execute on function public.dv_dorf(uuid) from public, anon, authenticated;
grant execute on function public.dorf_bauliste(), public.dorf_bau_anordnen(text, int), public.dorf_bau_aendern(bigint, text), public.dorf_arbeitstag(text), public.dorf_gaeste(), public.dorf_einladen(bigint) to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_tick(bigint)'::regprocedure);
  if position($n0$select * into pr from village_projects where village_id = p_v and status in ('geplant','im_bau') order by (status = 'im_bau') desc, reihe nulls last, id limit 1;$n0$ in d) = 0 then
    if position($o0$select * into pr from village_projects where village_id = p_v and status in ('geplant','im_bau') order by id limit 1;$o0$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select * into pr from village_projects where village_id = p_v and status in ('geplant','im_bau') order by id limit 1;$o0$, $n0$select * into pr from village_projects where village_id = p_v and status in ('geplant','im_bau') order by (status = 'im_bau') desc, reihe nulls last, id limit 1;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_view(bigint,uuid)'::regprocedure);
  if position($n0$select * into pl from village_projects where village_id = p_v and status = 'geplant' order by reihe nulls last, id limit 1;$n0$ in d) = 0 then
    if position($o0$select * into pl from village_projects where village_id = p_v and status = 'geplant' order by id limit 1;$o0$ in d) = 0 then raise exception 'Patch eco_view(bigint,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select * into pl from village_projects where village_id = p_v and status = 'geplant' order by id limit 1;$o0$, $n0$select * into pl from village_projects where village_id = p_v and status = 'geplant' order by reihe nulls last, id limit 1;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_talk(bigint,bigint)'::regprocedure);
  if position($n0$select * into pl from village_projects where village_id = p_v and status = 'geplant' order by reihe nulls last, id limit 1;$n0$ in d) = 0 then
    if position($o0$select * into pl from village_projects where village_id = p_v and status = 'geplant' order by id limit 1;$o0$ in d) = 0 then raise exception 'Patch eco_talk(bigint,bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select * into pl from village_projects where village_id = p_v and status = 'geplant' order by id limit 1;$o0$, $n0$select * into pl from village_projects where village_id = p_v and status = 'geplant' order by reihe nulls last, id limit 1;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_vorschlagen(text)'::regprocedure);
  if position($j$if amt_ist_meister(auth.uid(), mein_dorf(auth.uid())) then return dorf_bau_anordnen(p_gebaeude, null); end if;$j$ in d) = 0 then d := regexp_replace(d, '\mbegin\M', 'begin ' || $j$if amt_ist_meister(auth.uid(), mein_dorf(auth.uid())) then return dorf_bau_anordnen(p_gebaeude, null); end if;$j$); end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_my_residents()'::regprocedure);
  if position($n0$not n.namenlos and not n.reserviert order by md5(n.id::text || berlin_day()::text || coalesce(mein_dorf(auth.uid())::text, '')) limit 3$n0$ in d) = 0 then
    if position($o0$not n.namenlos and not n.reserviert order by random() limit 3$o0$ in d) = 0 then raise exception 'Patch get_my_residents(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$not n.namenlos and not n.reserviert order by random() limit 3$o0$, $n0$not n.namenlos and not n.reserviert order by md5(n.id::text || berlin_day()::text || coalesce(mein_dorf(auth.uid())::text, '')) limit 3$n0$);
  end if;
  execute d;
end $p$;
