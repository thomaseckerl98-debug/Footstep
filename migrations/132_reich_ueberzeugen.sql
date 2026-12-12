-- 132: Mehr Wege, ein Dorf vom eigenen Reich zu überzeugen
--  Geschenke in jedem Rohstoff (Holz, Stein, Nahrung, Waren) – was das Dorf gerade braucht, zählt mehr.
--  Missionen: beim Bau helfen, Handwerker oder Heiler schicken, Bewaffnete auf Wache, ein Fest ausrichten,
--  einen Streit schlichten (vor Ort). Missionen brauchen Zeit und wirken erst, wenn sie zurückkommen.
alter table public.reich_einladung add column if not exists missionen jsonb not null default '[]', add column if not exists mission_ab jsonb not null default '{}';

-- Was ein Ort gerade gebrauchen kann
create or replace function public.reich_bedarf(p_ort text) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare o welt_orte; b text[] := '{}'; g text[] := '{}'; ev village_eco; k text;
begin
  select * into o from welt_orte where id = p_ort;
  if o.village_id is not null then
    select * into ev from village_eco where village_id = o.village_id;
    foreach k in array array['holz','stein','nahrung','waren'] loop
      if coalesce((ev.res->>k)::numeric, 0) < coalesce((ev.rates->'cap'->>k)::numeric, 100) * 0.2 then b := b || k; end if;
    end loop;
    if array_length(b, 1) > 0 then g := g || 'Das Lager ist knapp'::text; end if;
  else
    if o.vorhaben is not null then b := b || array['holz','stein']; g := g || ('Sie bauen gerade ' || (o.vorhaben->>'name')); end if;
    if o.wohlstand < 45 or exists (select 1 from welt_ereignisse e where e.ort = o.id and e.art in ('brand','seuche','ueberfall','duerre','krise') and e.von > now() - interval '7 days') then
      b := b || 'nahrung'::text; g := g || 'Harte Zeiten – es fehlt an Essen'::text;
    end if;
    if 'weiler' = any(o.spezial) then b := b || 'waren'::text; g := g || 'Ein kleiner Weiler braucht Werkzeug'::text; end if;
  end if;
  return jsonb_build_object('res', to_jsonb(b), 'gruende', to_jsonb(g),
    'krise', exists (select 1 from welt_ereignisse e where e.ort = p_ort and e.art in ('brand','seuche','ueberfall','krise') and e.von > now() - interval '7 days'),
    'vorhaben', case when o.village_id is null then o.vorhaben->>'name' end);
end $$;

-- Was man selbst zum Werben einsetzen kann
create or replace function public.reich_werben_optionen(p_ort text, p_uid uuid) returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object('bedarf', reich_bedarf(p_ort),
    'lager', (select jsonb_build_object('holz', round(coalesce((res->>'holz')::numeric, 0)), 'stein', round(coalesce((res->>'stein')::numeric, 0)), 'nahrung', round(coalesce((res->>'nahrung')::numeric, 0)), 'waren', round(coalesce((res->>'waren')::numeric, 0))) from village_eco where village_id = mein_dorf(p_uid)),
    'handwerker', (select n.name || ' (' || n.job || ')' from npcs n join eco_jobs j on j.job = n.job where n.village_id = mein_dorf(p_uid) and n.tot_at is null and j.bau >= 0.5 order by random() limit 1),
    'heiler', (select n.name || ' (' || n.job || ')' from npcs n where n.village_id = mein_dorf(p_uid) and n.tot_at is null and n.job in ('Heilerin', 'Kräuterfrau', 'Bader', 'Kräutersammlerin') limit 1),
    'hier', spieler_ort_jetzt(p_uid) = p_ort) $$;

-- Laufende Missionen abschließen (läuft mit reich_einladung_tick, alle 15 Min.)
create or replace function public.reich_missionen_tick() returns integer language plpgsql volatile security definer set search_path = public as $$
declare e reich_einladung; m jsonb; rest jsonb; n int := 0; o welt_orte;
begin
  for e in select * from reich_einladung where status in ('werben', 'bedenkzeit') and jsonb_array_length(missionen) > 0 for update skip locked loop
    rest := '[]';
    for m in select * from jsonb_array_elements(e.missionen) loop
      if (m->>'bis')::timestamptz <= now() then
        update reich_einladung set ueberzeugung = least(60, ueberzeugung + (m->>'pp')::numeric) where id = e.id;
        perform reich_einladung_log(e.id, (m->>'fertig') || ' (+' || (m->>'pp') || ' Überzeugung)');
        select * into o from welt_orte where id = e.ort;
        if (m->>'fortschritt') is not null and o.vorhaben is not null then
          update welt_orte set vorhaben = vorhaben || jsonb_build_object('fortschritt', least(0.99, coalesce((vorhaben->>'fortschritt')::numeric, 0) + (m->>'fortschritt')::numeric), 'stockt', false) where id = o.id;
        end if;
        if m->>'art' = 'patrouille' then perform welt_ereignis(e.ort, 'alltag', 'Bewaffnete aus ' || coalesce(ort_name(heim_ort(e.von)), 'der Nachbarschaft') || ' haben in ' || o.name || ' Wache gehalten. Die Leute danken es ihnen.', interval '20 hours'); end if;
        if m->>'art' = 'fest' then perform welt_ereignis(e.ort, 'fest', o.name || ' feiert ein Fest, das ' || (select name from welt_reiche where id = e.reich) || ' ausgerichtet hat.', interval '20 hours'); end if;
        n := n + 1;
      else rest := rest || jsonb_build_array(m); end if;
    end loop;
    update reich_einladung set missionen = rest where id = e.id;
  end loop;
  return n;
end $$;

-- Neue Handlungen in reich_werben
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_werben(text,text)'::regprocedure);
  if position('-- Geschenke in jedem Rohstoff' in d) = 0 then
    if position($o$  raise exception 'Unbekannte Handlung.';$o$ in d) = 0 then raise exception 'Patch reich_werben: Ziel fehlt'; end if;
    d := replace(d, $o$  raise exception 'Unbekannte Handlung.';$o$, $n$  -- Geschenke in jedem Rohstoff, einmal am Tag; was gebraucht wird, zählt mehr
  if p_art like 'geschenk_%' then
    declare k text := substring(p_art from 10); menge int; pp int; bed boolean;
    begin
      if k not in ('holz', 'stein', 'nahrung', 'waren') then raise exception 'Unbekanntes Geschenk.'; end if;
      if e.gesandt_tag = berlin_day() then raise exception 'Heute ist schon ein Geschenk nach % gegangen.', o.name; end if;
      menge := case k when 'holz' then 40 when 'stein' then 30 when 'nahrung' then 50 else 10 end;
      select * into ev from village_eco where village_id = hv;
      if coalesce((ev.res->>k)::numeric, 0) < menge then raise exception 'Dafür braucht dein Dorf % %.', menge, eco_res_name(k); end if;
      bed := reich_bedarf(p_ort)->'res' ? k;
      pp := case when k = 'waren' then 5 else 4 end + case when bed then 3 else 0 end;
      perform eco_add(hv, jsonb_build_object(k, -menge));
      update reich_einladung set ueberzeugung = least(60, ueberzeugung + pp), gesandt_tag = berlin_day() where id = e.id;
      perform dipl_aendern(heim_ort(uid), p_ort, 2);
      txt := 'Ein Karren mit ' || menge || ' ' || eco_res_name(k) || ' rollt nach ' || o.name || '.' || case when bed then ' Genau das fehlt dort gerade – man ist gerührt.' else '' end || ' (+' || pp || ' Überzeugung)';
      perform reich_einladung_log(e.id, txt); return json_build_object('ok', true, 'text', txt);
    end;
  end if;
  -- Missionen: brauchen Zeit, wirken bei Rückkehr; jede Art höchstens alle 2 Tage (Fest alle 3)
  if p_art in ('bauhilfe', 'handwerker', 'heiler', 'patrouille', 'fest', 'schlichten') then
    declare opt jsonb := reich_werben_optionen(p_ort, uid); kost jsonb; std int; pp int; fort numeric; fertig text; k text; erfolg boolean;
    begin
      if (e.mission_ab->>p_art)::timestamptz > now() then raise exception 'Das geht in % erst wieder ab %.', o.name, zeit_lesbar((e.mission_ab->>p_art)::timestamptz); end if;
      if exists (select 1 from jsonb_array_elements(e.missionen) m where m->>'art' = p_art) then raise exception 'Diese Mission läuft schon.'; end if;
      if p_art = 'bauhilfe' then
        if opt->'bedarf'->>'vorhaben' is null then raise exception '% baut gerade nichts.', o.name; end if;
        kost := '{"holz": 25, "stein": 15}'; std := 6; pp := 7; fort := 0.25;
        txt := 'Deine Leute fahren Holz und Stein nach ' || o.name || ' und helfen auf der Baustelle mit (' || (opt->'bedarf'->>'vorhaben') || ').';
        fertig := 'Deine Leute kommen aus ' || o.name || ' zurück – der Bau ist ein gutes Stück weiter.';
      elsif p_art = 'handwerker' then
        if opt->>'handwerker' is null then raise exception 'In deinem Dorf lebt niemand, der ein Handwerk am Bau versteht.'; end if;
        kost := '{"holz": 10}'; std := 12; pp := case when opt->'bedarf'->>'vorhaben' is not null then 8 else 6 end; fort := case when opt->'bedarf'->>'vorhaben' is not null then 0.15 end;
        txt := (opt->>'handwerker') || ' geht für einen halben Tag nach ' || o.name || ' und repariert, was dort anfällt.';
        fertig := split_part(opt->>'handwerker', ' (', 1) || ' ist aus ' || o.name || ' zurück. Dächer, Zäune und Brunnen sind wieder in Ordnung.';
      elsif p_art = 'heiler' then
        if opt->>'heiler' is null then raise exception 'In deinem Dorf lebt niemand, der heilen kann (Heilerin, Kräuterfrau, Bader).'; end if;
        kost := '{"nahrung": 10}'; std := 6; pp := case when (opt->'bedarf'->>'krise')::boolean then 10 else 6 end;
        txt := (opt->>'heiler') || ' macht sich mit Kräutern und Verbänden auf nach ' || o.name || '.';
        fertig := split_part(opt->>'heiler', ' (', 1) || ' hat in ' || o.name || ' Kranke und Verletzte versorgt.' || case when (opt->'bedarf'->>'krise')::boolean then ' Nach den schweren Tagen vergisst man das dort nicht.' else '' end;
      elsif p_art = 'patrouille' then
        kost := '{"nahrung": 20}'; std := 8; pp := 7;
        txt := 'Bewaffnete aus deinem Dorf ziehen nach ' || o.name || ' und halten dort eine Nacht lang Wache.';
        fertig := 'Die Wache in ' || o.name || ' ist vorbei. Man hat gesehen: Dein Reich schützt seine Freunde.';
      elsif p_art = 'fest' then
        kost := '{"nahrung": 40, "waren": 5}'; std := 4; pp := 8;
        txt := 'Du lässt in ' || o.name || ' ein Fest ausrichten: Braten, Bier und Musik – auf Kosten deines Reichs.';
        fertig := 'Das Fest in ' || o.name || ' war ein Erfolg. Man stößt auf dein Reich an.';
      else -- schlichten: nur vor Ort, sofort, mit Glück
        if not coalesce((opt->>'hier')::boolean, false) then raise exception 'Um einen Streit zu schlichten, musst du selbst in % sein.', o.name; end if;
        erfolg := random() < 0.6 + case when ort_auftraege_erledigt(uid, p_ort) > 0 then 0.15 else 0 end;
        pp := case when erfolg then 8 else 2 end;
        update reich_einladung set ueberzeugung = least(60, ueberzeugung + pp), mission_ab = mission_ab || jsonb_build_object(p_art, now() + interval '2 days') where id = e.id;
        txt := case when erfolg then 'Zwei Familien in ' || o.name || ' lagen im Streit um eine Weide. Du hörst beide an und findest einen Weg, mit dem alle leben können.'
                    else 'Du versuchst, einen Streit in ' || o.name || ' zu schlichten. Ganz gelingt es nicht – aber man rechnet dir den Versuch an.' end || ' (+' || pp || ' Überzeugung)';
        perform reich_einladung_log(e.id, txt); return json_build_object('ok', true, 'text', txt);
      end if;
      select * into ev from village_eco where village_id = hv;
      for k in select jsonb_object_keys(kost) loop
        if coalesce((ev.res->>k)::numeric, 0) < (kost->>k)::numeric then raise exception 'Dafür braucht dein Dorf % %.', kost->>k, eco_res_name(k); end if;
      end loop;
      perform eco_add(hv, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(kost)));
      update reich_einladung set missionen = missionen || jsonb_build_array(jsonb_build_object('art', p_art, 'bis', now() + make_interval(hours => std), 'pp', pp, 'fortschritt', fort, 'fertig', fertig)),
        mission_ab = mission_ab || jsonb_build_object(p_art, now() + case when p_art = 'fest' then interval '3 days' else interval '2 days' end) where id = e.id;
      perform dipl_aendern(heim_ort(uid), p_ort, 1);
      txt := txt || ' Zurück etwa ' || zeit_lesbar(now() + make_interval(hours => std)) || '.';
      perform reich_einladung_log(e.id, txt); return json_build_object('ok', true, 'text', txt);
    end;
  end if;
  raise exception 'Unbekannte Handlung.';$n$);
  end if;
  execute d;
end $p$;

-- Info: laufende Missionen, Sperrzeiten und was man einsetzen kann
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladung_info(text)'::regprocedure);
  if position('reich_werben_optionen' in d) = 0 then
    if position($o$'ergebnis', e.ergebnis, 'log', e.log) end,$o$ in d) = 0 then raise exception 'Patch reich_einladung_info: Ziel fehlt'; end if;
    d := replace(d, $o$'ergebnis', e.ergebnis, 'log', e.log) end,$o$, $n$'ergebnis', e.ergebnis, 'log', e.log, 'missionen', e.missionen, 'mission_ab', e.mission_ab) end,
    'werben', case when grund is null then reich_werben_optionen(p_ort, uid) end,$n$);
  end if;
  execute d;
end $p$;

-- Missionen mit dem 15-Minuten-Takt abschließen
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladung_tick()'::regprocedure);
  if position('reich_missionen_tick' in d) = 0 then
    if position($o$  for e in select * from reich_einladung where status = 'bedenkzeit'$o$ in d) = 0 then raise exception 'Patch reich_einladung_tick: Ziel fehlt'; end if;
    d := replace(d, $o$  for e in select * from reich_einladung where status = 'bedenkzeit'$o$, $n$  begin perform reich_missionen_tick(); exception when others then perform tick_fehler_merken('reich_missionen_tick', sqlerrm); end;
  for e in select * from reich_einladung where status = 'bedenkzeit'$n$);
  end if;
  execute d;
end $p$;
