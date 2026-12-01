-- 076: Anwerbung (erzeugt von tools/m076.py)

create table if not exists public.anwerbungen (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  village_id bigint not null references public.villages(id) on delete cascade,
  job text not null,
  start_ort text not null,
  heim text not null,
  start_at timestamptz not null default now(),
  route jsonb not null default '[]',          -- [{o, an, ab}] – geplante Stationen (bleibt beim Spieler unsichtbar)
  fund_ort text, fund_at timestamptz,         -- wo und wann jemand gefunden wird
  heim_von jsonb,                             -- {x, y} Start des Heimwegs
  heim_ab timestamptz, heim_an timestamptz not null,
  npc_id bigint references public.npcs(id) on delete set null,
  abgebrochen boolean not null default false,
  status text not null default 'laeuft',      -- laeuft | fertig | abgebrochen
  gemeldet_fund boolean not null default false,
  ergebnis text
);
create index if not exists anwerbungen_player_idx on public.anwerbungen (player_id, status);
alter table public.anwerbungen enable row level security;


create or replace function public.anw_chance(p_ort text, p_job text, p_uid uuid) returns numeric language sql stable security definer set search_path = public as $$
  select least(0.85, (case o.art when 'grossstadt' then 0.42 when 'stadt' then 0.32 when 'burg' then 0.22 when 'kloster' then 0.18
                               when 'dorf' then 0.14 + least(0.10, coalesce(o.einwohner, 0) / 600.0) else 0.08 end)
    * case when p_job = any(array['Bauer','Bäuerin','Holzfäller','Hirte','Jäger','Jägerin','Wäscherin','Stallbursche','Fischer']) then 1.25
           when p_job = any(array['Falknerin','Imkerin','Pfeilmacher','Waffenschmiedin','Rattenfänger','Metzger']) then 0.75 else 1 end
    + 0.03 * fert_bonus(p_uid, 'ueberreden')
    + case when exists (select 1 from npcs n where n.welt_ort = o.id and n.village_id is null and n.job = p_job and not n.namenlos and not n.reserviert and n.tot_at is null and n.travel_to is null) then 0.4 else 0 end)
  from welt_orte o where o.id = p_ort;
$$;


create or replace function public.anwerbung_aktiv_id(p_uid uuid) returns bigint language sql stable security definer set search_path = public as $$
  select id from anwerbungen where player_id = p_uid and status = 'laeuft' and heim_an > now() order by id desc limit 1;
$$;
create or replace function public.anw_artikel(p_job text) returns text language sql stable security definer set search_path = public as $$
  select case when job_weiblich(p_job) then 'eine ' else 'einen ' end || p_job;
$$;
create or replace function public.anw_ein(p_job text) returns text language sql stable security definer set search_path = public as $$
  select case when job_weiblich(p_job) then 'eine ' else 'ein ' end || p_job;
$$;


create or replace function public.anwerbung_lage(p_id bigint) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare a anwerbungen; s jsonb; px numeric; py numeric; pt timestamptz; po welt_orte; hx welt_orte; t numeric; nm text;
begin
  select * into a from anwerbungen where id = p_id; if a.id is null then return null; end if;
  select * into po from welt_orte where id = a.start_ort; px := po.x; py := po.y; pt := a.start_at;
  select * into hx from welt_orte where id = a.heim;
  nm := (select name from npcs where id = a.npc_id);
  for s in select * from jsonb_array_elements(a.route) loop
    select * into po from welt_orte where id = s->>'o';
    if now() < (s->>'an')::timestamptz then
      t := least(1, greatest(0, extract(epoch from now() - pt) / greatest(60, extract(epoch from (s->>'an')::timestamptz - pt))));
      return jsonb_build_object('art', 'weg', 'nach', po.id, 'nach_name', po.name, 'ab', pt, 'bis', s->>'an', 't', round(t, 3),
        'von_pos', jsonb_build_object('x', round(px), 'y', round(py)), 'nach_pos', jsonb_build_object('x', po.x, 'y', po.y),
        'pos', jsonb_build_object('x', round(px + (po.x - px) * t), 'y', round(py + (po.y - py) * t)), 'heimweg', false, 'gefunden', nm);
    end if;
    if now() < (s->>'ab')::timestamptz then
      return jsonb_build_object('art', 'ort', 'ort', po.id, 'ort_name', po.name, 'bis', s->>'ab', 'pos', jsonb_build_object('x', po.x + 18, 'y', po.y + 26),
        'heimweg', false, 'gefunden', case when a.fund_ort = po.id and now() >= a.fund_at then nm end);
    end if;
    px := po.x; py := po.y; pt := (s->>'ab')::timestamptz;
  end loop;
  if a.heim_von is not null then px := (a.heim_von->>'x')::numeric; py := (a.heim_von->>'y')::numeric; end if;
  pt := coalesce(a.heim_ab, pt);
  t := least(1, greatest(0, extract(epoch from now() - pt) / greatest(60, extract(epoch from a.heim_an - pt))));
  return jsonb_build_object('art', 'weg', 'nach', hx.id, 'nach_name', hx.name, 'ab', pt, 'bis', a.heim_an, 't', round(t, 3),
    'von_pos', jsonb_build_object('x', round(px), 'y', round(py)), 'nach_pos', jsonb_build_object('x', hx.x, 'y', hx.y),
    'pos', jsonb_build_object('x', round(px + (hx.x - px) * t), 'y', round(py + (hx.y - py) * t)), 'heimweg', true, 'gefunden', nm);
end $$;

create or replace function public.anwerbung_titel(p_id bigint) returns text language plpgsql stable security definer set search_path = public as $$
declare a anwerbungen; l jsonb; nm text;
begin
  select * into a from anwerbungen where id = p_id; l := anwerbung_lage(p_id); nm := l->>'gefunden';
  if nm is not null then return 'Kehrt mit ' || nm || ' (' || a.job || ') heim'; end if;
  if (l->>'heimweg')::boolean then return 'Kehrt von der Suche heim'; end if;
  if l->>'art' = 'ort' then return 'Sucht ' || anw_artikel(a.job) || ' – hört sich in ' || (l->>'ort_name') || ' um'; end if;
  return 'Sucht ' || anw_artikel(a.job) || ' – unterwegs nach ' || (l->>'nach_name');
end $$;


create or replace function public.anwerbung_lage_json(p_uid uuid) returns json language plpgsql stable security definer set search_path = public as $$
declare i bigint := anwerbung_aktiv_id(p_uid); l jsonb; a anwerbungen;
begin
  if i is null then return null; end if;
  select * into a from anwerbungen where id = i; l := anwerbung_lage(i);
  return json_build_object('zustand', 'suche', 'anwerbung', i, 'titel', anwerbung_titel(i), 'job', a.job, 'heim', a.heim, 'begleiter', '[]'::json,
    'reist', l->>'art' = 'weg', 'bis', l->>'bis', 'nach_name', l->>'nach_name', 'ort_name', l->>'ort_name', 'heimweg', (l->>'heimweg')::boolean, 'gefunden', l->>'gefunden', 'heim_an', a.heim_an);
end $$;

create or replace function public.anwerbung_welt(p_uid uuid, p_ort text, p_ich boolean) returns json language plpgsql stable security definer set search_path = public as $$
declare i bigint := anwerbung_aktiv_id(p_uid); l jsonb;
begin
  if i is null then return null; end if;
  l := anwerbung_lage(i);
  return json_build_object('name', (select character_name from profiles where id = p_uid), 'ich', p_ich, 'ort', p_ort,
    'unterwegs', case when l->>'art' = 'weg'
      then json_build_object('titel', anwerbung_titel(i), 'art', 'weg', 'reist', true, 'ab', l->>'ab', 'bis', l->>'bis', 't', (l->>'t')::numeric, 'von_pos', l->'von_pos', 'nach_pos', l->'nach_pos', 'pos', l->'pos', 'suche', true)
      else json_build_object('titel', anwerbung_titel(i), 'art', 'ort', 'reist', false, 'pos', l->'pos', 'ort_id', l->>'ort', 'suche', true) end);
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.spieler_lage(uuid)'::regprocedure);
  if position($j$if anwerbung_aktiv_id(p_uid) is not null then return anwerbung_lage_json(p_uid); end if;
  $j$ in d) = 0 then d := regexp_replace(d, '\mbegin\M', 'begin ' || $j$if anwerbung_aktiv_id(p_uid) is not null then return anwerbung_lage_json(p_uid); end if;
  $j$); end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_spieler(uuid,text,boolean)'::regprocedure);
  if position($j$if anwerbung_aktiv_id(p_uid) is not null then return anwerbung_welt(p_uid, p_ort, p_ich); end if;
  $j$ in d) = 0 then d := regexp_replace(d, '\mbegin\M', 'begin ' || $j$if anwerbung_aktiv_id(p_uid) is not null then return anwerbung_welt(p_uid, p_ort, p_ich); end if;
  $j$); end if;
  execute d;
end $p$;


create or replace function public.anwerbung_planen(p_uid uuid, p_start text, p_heim text, p_job text, p_ab timestamptz) returns jsonb language plpgsql volatile security definer set search_path = public as $$
declare cur welt_orte; nx welt_orte; besucht text[] := array[p_start, p_heim]; t timestamptz := p_ab; an timestamptz; ab timestamptz; route jsonb := '[]'; ch numeric; i int := 0; fund text; fat timestamptz;
begin
  select * into cur from welt_orte where id = p_start;
  loop
    i := i + 1; exit when i > 60;
    select o.* into nx from welt_orte o where besuchbar(o.id) and not o.id = any(besucht)
      order by sqrt(power(o.x - cur.x, 2) + power(o.y - cur.y, 2)) * (0.75 + random() * 0.5) limit 1;
    if nx.id is null then besucht := array[cur.id, p_heim]; continue; end if;
    an := t + make_interval(mins => reise_minuten(cur.id, nx.id));
    ab := an + make_interval(mins => 25 + floor(random() * 25)::int);
    ch := case when an - p_ab >= interval '20 hours' then 1 else anw_chance(nx.id, p_job, p_uid) end;
    route := route || jsonb_build_object('o', nx.id, 'an', an, 'ab', ab);
    if random() < ch then fund := nx.id; fat := an + (ab - an) / 2; exit; end if;
    besucht := besucht || nx.id; cur := nx; t := ab;
  end loop;
  if fund is null then fund := cur.id; fat := t; end if;
  return jsonb_build_object('route', route, 'fund_ort', fund, 'fund_at', fat,
    'heim_ab', (route->-1->>'ab')::timestamptz, 'heim_an', (route->-1->>'ab')::timestamptz + make_interval(mins => heim_halb(reise_minuten(fund, p_heim))));
end $$;


create or replace function public.dorf_gesucht(p_v bigint) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare v villages; e village_eco; r jsonb; season text; types text[]; besetzt text[]; geplant text[]; aus_n numeric; aus_h numeric; tr jsonb; liste jsonb := '[]';
begin
  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;
  r := coalesce(e.rates, '{}'); season := coalesce(r->>'season', eco_season(now())); tr := coalesce(e.trend, '{}');
  aus_n := coalesce((r->'aushilfe'->>'nahrung')::numeric, 0); aus_h := coalesce((r->'aushilfe'->>'holz')::numeric, 0);
  select coalesce(array_agg(lx->>0), '{}') into types from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) lx;
  select coalesce(array_agg(distinct j3.gebaeude), '{}') into besetzt from npcs n3 join eco_jobs j3 on j3.job = n3.job where n3.village_id = p_v and n3.tot_at is null and j3.gebaeude = any(types);
  select coalesce(array_agg(distinct q.gebaeude), '{}') into geplant from village_projects q where q.village_id = p_v and q.status in ('geplant', 'im_bau') and q.art = 'neu';
  select coalesce(jsonb_agg(x order by (x->>'score')::numeric desc), '[]') into liste from (
    select distinct on (coalesce(z.gebaeude, z.job)) jsonb_build_object('job', z.job, 'res', z.res, 'score', round(z.score, 3), 'pro_tag', round(z.amt * 24, 1), 'grund', z.grund) x
    from (
      select j.job, j.res, j.gebaeude, amt,
        (amt * case j.res when 'nahrung' then case when aus_n > 0 then 3 when coalesce((tr->>'nahrung')::numeric, 0) < 0 then 2 else 1 end
                          when 'holz' then case when aus_h > 0 then 3 when coalesce((tr->>'holz')::numeric, 0) < 0 then 2 else 1.2 end
                          when 'stein' then 1.1 when 'waren' then 0.8 when 'stimmung' then case when e.stimmung < 50 then 0.6 else 0.25 end else 0.2 end
          + case when leer then 0.5 else 0 end - 0.12 * (select count(*) from npcs o where o.village_id = p_v and o.job = j.job and o.tot_at is null)) * case when bald then 0.6 else 1 end as score,
        case when bald then 'Sobald die ' || bn || ' steht, hätte ' || anw_ein(j.job) || ' dort Arbeit.'
             when leer then 'Die ' || bn || ' steht leer – ' || anw_ein(j.job) || ' würde dort sofort arbeiten (etwa ' || round(amt * 24) || ' ' || eco_res_name(j.res) || ' am Tag).'
             when j.res = 'nahrung' and (aus_n > 0 or coalesce((tr->>'nahrung')::numeric, 0) < 0) then 'Es fehlen Vorräte – ' || anw_ein(j.job) || ' bringt etwa ' || round(amt * 24) || ' am Tag.'
             when j.res = 'holz' and (aus_h > 0 or coalesce((tr->>'holz')::numeric, 0) < 0) then 'Es fehlt Brennholz – ' || anw_ein(j.job) || ' bringt etwa ' || round(amt * 24) || ' am Tag.'
             when j.res in ('stimmung', 'schutz') then initcap(left(anw_ein(j.job), 1)) || substr(anw_ein(j.job), 2) || ' tut dem Dorf gut (' || case j.res when 'stimmung' then 'Stimmung' else 'Schutz' end || ').'
             else 'Bringt etwa ' || round(amt * 24) || ' ' || eco_res_name(j.res) || ' am Tag.' end as grund
      from (
        select j0.*, j0.rate * eco_sfak(j0.saison, season) * case when j0.res in ('stimmung', 'schutz') then 0.5 else 1 end as amt,
          (j0.gebaeude is not null and j0.gebaeude = any(types) and not j0.gebaeude = any(besetzt)) as leer,
          (j0.gebaeude is not null and not j0.gebaeude = any(types) and j0.gebaeude = any(geplant)) as bald,
          (select name from eco_buildings b where b.id = j0.gebaeude) as bn
        from eco_jobs j0 where j0.gebaeude is null or j0.gebaeude = any(types) or j0.gebaeude = any(geplant)
      ) j
    ) z order by coalesce(z.gebaeude, z.job), z.score desc
  ) q;
  return (select coalesce(jsonb_agg(y), '[]') from (select y from jsonb_array_elements(liste) y limit 4) w);
end $$;


create or replace function public.anwerbung_abschluss(p_uid uuid) returns void language plpgsql volatile security definer set search_path = public as $$
declare a anwerbungen; nid bigint; nm text; named int; prof profiles;
begin
  for a in select * from anwerbungen where player_id = p_uid and status = 'laeuft' for update skip locked loop
    select * into prof from profiles where id = a.player_id;
    if not a.abgebrochen and a.npc_id is null and a.fund_at <= now() then
      select n.id into nid from npcs n where n.welt_ort = a.fund_ort and n.village_id is null and n.job = a.job and not n.namenlos and not n.reserviert and n.tot_at is null and n.travel_to is null limit 1;
      if nid is null then
        nid := npc_neu_namenlos(a.village_id, a.job);
        update npcs set village_id = null, welt_ort = a.fund_ort, namenlos = false where id = nid;
      end if;
      update npcs set reserviert = true where id = nid;
      nm := (select name from npcs where id = nid);
      update anwerbungen set npc_id = nid where id = a.id; a.npc_id := nid;
      insert into npc_relations (npc_id, player_id, sympathy, loyalty) values (nid, p_uid, 10, 6)
        on conflict (npc_id, player_id) do update set sympathy = greatest(npc_relations.sympathy, 10), updated_at = now();
      perform fert_xp(p_uid, 'ueberreden', 3);
      if a.heim_an > now() then
        perform hinweis_neu(p_uid, 'anwerbung', 'Gefunden: ' || nm, 'In ' || ort_name(a.fund_ort) || ' hast du ' || nm || ' gefunden, ' || anw_artikel(a.job) || '. ' || case when job_weiblich(a.job) then 'Sie' else 'Er' end || ' kommt mit dir – ihr seid gegen ' || to_char(a.heim_an at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr daheim.', jsonb_build_object('anwerbung', a.id, 'k', 'fund'));
      end if;
    end if;
    if a.heim_an <= now() then
      if a.npc_id is not null and not a.abgebrochen then
        update npcs set reserviert = false, welt_ort = null where id = a.npc_id;
        perform eco_zuzug(a.village_id, a.heim_an, a.npc_id);
        select count(*) into named from npcs where village_id = a.village_id and not namenlos and tot_at is null;
        if named > npc_namen_cap(a.village_id) + 2 then update npcs set namenlos = true where id = a.npc_id; end if;
        nm := (select name from npcs where id = a.npc_id);
        insert into npc_memories (npc_id, player_id, kind, text, sympathy_delta) values (a.npc_id, p_uid, 'gespraech', coalesce(prof.character_name, 'Jemand') || ' hat mich in ' || ort_name(a.fund_ort) || ' angeworben. Jetzt lebe ich hier.', 4);
        update anwerbungen set status = 'fertig', ergebnis = nm || ' (' || a.job || ') aus ' || ort_name(a.fund_ort) || ' lebt jetzt bei euch.' where id = a.id;
        perform hinweis_neu(p_uid, 'anwerbung', nm || ' ist angekommen', nm || ' (' || a.job || ') aus ' || ort_name(a.fund_ort) || ' zieht bei euch ein.', jsonb_build_object('anwerbung', a.id, 'k', 'da'));
      else
        update anwerbungen set status = 'abgebrochen', ergebnis = coalesce(ergebnis, 'Die Suche wurde abgebrochen.') where id = a.id;
      end if;
    end if;
  end loop;
end $$;

create or replace function public.anwerbung_pruefen() returns void language plpgsql volatile security definer set search_path = public as $$
declare u uuid;
begin
  for u in select distinct player_id from anwerbungen where status = 'laeuft' and (heim_an <= now() or (npc_id is null and not abgebrochen and fund_at <= now())) loop
    perform anwerbung_abschluss(u);
  end loop;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.pruefe_frei()'::regprocedure);
  if position($j$perform anwerbung_abschluss(auth.uid()); if anwerbung_aktiv_id(auth.uid()) is not null then raise exception 'Du bist auf Anwerbereise (%). Brich sie im Dorf unter Bewohner ab, wenn du etwas anderes tun willst.', anwerbung_titel(anwerbung_aktiv_id(auth.uid())); end if;
  $j$ in d) = 0 then d := regexp_replace(d, '\mbegin\M', 'begin ' || $j$perform anwerbung_abschluss(auth.uid()); if anwerbung_aktiv_id(auth.uid()) is not null then raise exception 'Du bist auf Anwerbereise (%). Brich sie im Dorf unter Bewohner ab, wenn du etwas anderes tun willst.', anwerbung_titel(anwerbung_aktiv_id(auth.uid())); end if;
  $j$); end if;
  execute d;
end $p$;


create or replace function public.anwerbung_info() returns json language plpgsql volatile security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); i bigint; a anwerbungen; l jsonb; e village_eco; prof profiles; letzte anwerbungen;
begin
  if vid is null then return null; end if;
  perform anwerbung_abschluss(uid);
  select * into prof from profiles where id = uid; select * into e from village_eco where village_id = vid;
  i := anwerbung_aktiv_id(uid);
  if i is not null then select * into a from anwerbungen where id = i; l := anwerbung_lage(i); end if;
  select * into letzte from anwerbungen where player_id = uid and status <> 'laeuft' and coalesce(heim_an, start_at) > now() - interval '2 days' order by id desc limit 1;
  return json_build_object(
    'darf', amt_ist_meister(uid, vid) or coalesce(prof.ansehen, 0) >= 70,
    'bewohner', (e.rates->>'bewohner')::int, 'wohnraum', (e.rates->>'wohnraum')::int,
    'gesucht', dorf_gesucht(vid),
    'berufe', (select json_agg(json_build_object('job', j.job, 'res', j.res, 'gebaeude', (select name from eco_buildings b where b.id = j.gebaeude),
                 'arbeit', j.gebaeude is null or exists (select 1 from villages vv, jsonb_array_elements(coalesce(vv.layout, '[]'::jsonb)) lx where vv.id = vid and lx->>0 = j.gebaeude)) order by j.res, j.job) from eco_jobs j),
    'aktiv', case when i is not null then json_build_object('id', i, 'job', a.job, 'start', a.start_at, 'heim_an', case when a.npc_id is not null or a.abgebrochen then a.heim_an end,
       'titel', anwerbung_titel(i), 'lage', l, 'abbrechbar', a.npc_id is null and not a.abgebrochen and not (l->>'heimweg')::boolean,
       'stationen', (select coalesce(json_agg(json_build_object('ort', ort_name(s->>'o'), 'an', s->>'an',
            'ergebnis', case when a.fund_ort = s->>'o' and a.fund_at <= now() and not a.abgebrochen then 'gefunden' when (s->>'ab')::timestamptz <= now() then 'niemand' else 'sucht' end)), '[]'::json)
          from jsonb_array_elements(a.route) s where (s->>'an')::timestamptz <= now())) end,
    'letzte', case when letzte.id is not null then json_build_object('ergebnis', letzte.ergebnis, 'status', letzte.status) end);
end $$;

create or replace function public.anwerbung_start(p_job text) returns json language plpgsql volatile security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); l json; heim text; von text; plan jsonb; prof profiles; e village_eco; nid bigint;
begin
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  if not exists (select 1 from eco_jobs where job = p_job) then raise exception 'Diesen Beruf gibt es hier nicht.'; end if;
  select * into prof from profiles where id = uid;
  if not amt_ist_meister(uid, vid) and coalesce(prof.ansehen, 0) < 70 then raise exception 'Leute anwerben darf der Dorfmeister – oder wer im Dorf sehr angesehen ist (Ansehen 70).'; end if;
  perform pruefe_frei();
  l := spieler_lage(uid); heim := l->>'heim';
  if l->>'zustand' not in ('daheim', 'ort') then raise exception 'Du bist gerade unterwegs.'; end if;
  von := coalesce(l->>'ort', heim);
  select * into e from village_eco where village_id = vid;
  if (e.rates->>'bewohner')::int > (e.rates->>'wohnraum')::int + 3 then raise exception 'Es ist schon viel zu eng im Dorf. Baut erst Wohnraum, bevor ihr noch mehr Leute holt.'; end if;
  plan := anwerbung_planen(uid, von, heim, p_job, now());
  insert into anwerbungen (player_id, village_id, job, start_ort, heim, route, fund_ort, fund_at, heim_ab, heim_an)
    values (uid, vid, p_job, von, heim, plan->'route', plan->>'fund_ort', (plan->>'fund_at')::timestamptz, (plan->>'heim_ab')::timestamptz, (plan->>'heim_an')::timestamptz)
    returning id into nid;
  update profiles set aufenthalt = null, weg_bis = null where id = uid;
  return json_build_object('ok', true, 'id', nid, 'text', 'Du schnürst dein Bündel und ziehst los, um ' || anw_artikel(p_job) || ' zu finden. Erster Halt: ' || ort_name(plan->'route'->0->>'o') || '. Spätestens nach einem Tag hast du jemanden – mit Glück viel früher.');
end $$;

create or replace function public.anwerbung_abbrechen() returns json language plpgsql volatile security definer set search_path = public as $$
declare uid uuid := auth.uid(); i bigint; a anwerbungen; l jsonb; neu jsonb := '[]'; s jsonb; hx welt_orte; px numeric; py numeric; m int;
begin
  perform anwerbung_abschluss(uid);
  i := anwerbung_aktiv_id(uid); if i is null then raise exception 'Du bist auf keiner Anwerbereise.'; end if;
  select * into a from anwerbungen where id = i for update;
  if a.npc_id is not null then raise exception 'Du hast schon jemanden gefunden – ihr seid auf dem Heimweg.'; end if;
  l := anwerbung_lage(i);
  if (l->>'heimweg')::boolean then raise exception 'Du bist schon auf dem Heimweg.'; end if;
  for s in select * from jsonb_array_elements(a.route) loop
    exit when (s->>'an')::timestamptz > now();
    neu := neu || case when (s->>'ab')::timestamptz > now() then jsonb_set(s, '{ab}', to_jsonb(now())) else s end;
  end loop;
  px := (l->'pos'->>'x')::numeric; py := (l->'pos'->>'y')::numeric;
  if l->>'art' = 'ort' then select x, y into px, py from welt_orte where id = l->>'ort'; end if;
  select * into hx from welt_orte where id = a.heim;
  m := heim_halb(greatest(10, round(sqrt(power(hx.x - px, 2) + power(hx.y - py, 2)) / 4000.0 * 240))::int);
  update anwerbungen set route = neu, abgebrochen = true, fund_ort = null, fund_at = null, heim_von = jsonb_build_object('x', round(px), 'y', round(py)), heim_ab = now(), heim_an = now() + make_interval(mins => m),
    ergebnis = 'Die Suche nach ' || anw_artikel(a.job) || ' wurde abgebrochen.' where id = i;
  return json_build_object('ok', true, 'text', 'Du gibst die Suche auf und machst dich auf den Heimweg (etwa ' || m || ' Min.).');
end $$;

grant execute on function public.anwerbung_info() to authenticated;
grant execute on function public.anwerbung_start(text) to authenticated;
grant execute on function public.anwerbung_abbrechen() to authenticated;
revoke execute on function public.anwerbung_planen(uuid, text, text, text, timestamptz) from public, anon, authenticated;
revoke execute on function public.anwerbung_abschluss(uuid) from public, anon, authenticated;
revoke execute on function public.anwerbung_pruefen() from public, anon, authenticated;

select cron.schedule('mossheart-anwerbung', '*/5 * * * *', $c$select public.anwerbung_pruefen()$c$);
