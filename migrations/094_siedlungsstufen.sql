-- 094: Siedlungsstufen (erzeugt von tools/m094.py)
create table if not exists siedlung (
  village_id bigint primary key references villages(id), stufe smallint not null default 0, seit timestamptz not null default now(),
  stadtrecht text, boni_ruhen boolean not null default false, unter_seit timestamptz, abgabe_at timestamptz);
alter table siedlung enable row level security;
create table if not exists siedlung_projekte (
  id bigserial primary key, village_id bigint not null references villages(id), ziel smallint not null, kosten jsonb not null, geliefert jsonb not null default '{}',
  arbeit_soll numeric not null, arbeit_ist numeric not null default 0, status text not null default 'material', stadtrecht text,
  ehrentafel jsonb not null default '{}', gestartet_von uuid, started_at timestamptz not null default now(), tick_at timestamptz not null default now(), done_at timestamptz);
alter table siedlung_projekte enable row level security;
create index if not exists siedlung_projekte_aktiv on siedlung_projekte (village_id) where status in ('material', 'bau');
alter table eco_plots add column if not exists ab_stufe smallint not null default 0;
insert into eco_plots (id, size, ab_stufe) values (24, 'M', 1), (25, 'S', 1), (26, 'M', 1), (27, 'S', 1), (28, 'M', 1), (29, 'L', 1), (30, 'M', 2), (31, 'S', 2), (32, 'M', 2), (33, 'L', 2), (34, 'S', 2), (35, 'M', 2), (36, 'S', 2), (37, 'M', 2), (38, 'L', 3), (39, 'M', 3), (40, 'S', 3), (41, 'M', 3), (42, 'L', 3), (43, 'S', 3), (44, 'M', 3), (45, 'S', 3), (46, 'M', 3), (47, 'L', 3) on conflict (id) do update set size = excluded.size, ab_stufe = excluded.ab_stufe;
create or replace function siedlung_stufe(p_v bigint) returns int language sql stable security definer set search_path = public as $$
  select coalesce((select stufe from siedlung where village_id = p_v), 0)::int $$;
create or replace function siedlung_name(st int) returns text language sql immutable as $$
  select (array['Dorf', 'Marktflecken', 'Stadt', 'Großstadt'])[least(3, greatest(0, st)) + 1] $$;
-- Boni je Stufe (ruhen, wenn zu wenige Bewohner bleiben)
create or replace function siedlung_f(p_v bigint, art text) returns numeric language sql stable security definer set search_path = public as $$
  select case when coalesce(s.boni_ruhen, false) or coalesce(s.stufe, 0) = 0 then 1
    else 1 + (case art when 'prod' then array[0.08, 0.16, 0.25] when 'bau' then array[0.10, 0.20, 0.30] when 'lager' then array[0.25, 0.50, 1.00] else array[0, 0, 0] end)[s.stufe] end
  from (select 1) x left join siedlung s on s.village_id = p_v $$;
create or replace function siedlung_cap(p_v bigint, cap jsonb) returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_object_agg(k, round(v::numeric * siedlung_f(p_v, 'lager'))), cap) from jsonb_each_text(cap) x(k, v) $$;
-- Verwaltung kostet Waren: am Tag 2 / 5 / 12
create or replace function siedlung_unterhalt(p_v bigint) returns numeric language sql stable security definer set search_path = public as $$
  select (array[0, 2, 5, 12])[siedlung_stufe(p_v) + 1] / 24.0 $$;
-- höhere Gebäudegrenzen: Marktflecken +1 für Wohnen, Lager und Markt; Stadt +1 für alle; Großstadt +2 für alle
create or replace function siedlung_maxbonus(p_v bigint, b eco_buildings) returns int language sql stable security definer set search_path = public as $$
  select case siedlung_stufe(p_v) when 0 then 0 when 1 then case when b.rolle in ('wohnen', 'lager') or b.id in ('markt', 'kontor') then 1 else 0 end when 2 then 1 else 2 end
    * case when b.max_stufe <= 1 then 0 else 1 end $$;
create or replace function siedlung_baustelle(p_v bigint) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from siedlung_projekte where village_id = p_v and status = 'bau') $$;

create or replace function siedlung_ziel_kosten(z int) returns jsonb language sql immutable as $$
  select case z when 1 then '{"holz": 400, "stein": 300, "waren": 80}'::jsonb when 2 then '{"holz": 900, "stein": 800, "waren": 200}'::jsonb else '{"holz": 2000, "stein": 2000, "waren": 500}'::jsonb end $$;
create or replace function siedlung_ziel_arbeit(z int) returns numeric language sql immutable as $$ select (array[1200, 3000, 7000])[z]::numeric $$;

-- Bedingungen für die nächste Stufe als Checkliste
create or replace function siedlung_bedingungen(p_v bigint) returns json language plpgsql stable security definer set search_path = public as $$
declare st int := siedlung_stufe(p_v); z int := st + 1; s siedlung; v villages; types text[]; bew int; stim numeric; ruhm int; abk int; oid text; tage numeric; l jsonb := '[]';
begin
  if z > 3 then return json_build_object('ziel', null, 'punkte', '[]'::json, 'alle_ok', false); end if;
  select * into s from siedlung where village_id = p_v; select * into v from villages where id = p_v;
  select coalesce(array_agg(x->>0), '{}') into types from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) x;
  select count(*) into bew from npcs where village_id = p_v and tot_at is null;
  select stimmung into stim from village_eco where village_id = p_v;
  select coalesce(sum(coalesce(p.ruhm, 0)), 0) into ruhm from profiles p where p.id in (select dorf_spieler(p_v));
  oid := (select id from welt_orte where village_id = p_v);
  select count(*) into abk from handelsabkommen where status = 'aktiv' and (a_ort = oid or b_ort = oid);
  tage := extract(epoch from (now() - coalesce(s.seit, now()))) / 86400;
  if z = 1 then
    l := jsonb_build_array(
      jsonb_build_object('text', 'Mindestens 20 Bewohner', 'ok', bew >= 20, 'ist', bew, 'soll', 20),
      jsonb_build_object('text', 'Ein Marktplatz', 'ok', 'markt' = any(types)),
      jsonb_build_object('text', 'Ein Lagerhaus oder ein Kornspeicher', 'ok', 'lagerhaus' = any(types) or 'kornspeicher' = any(types)),
      jsonb_build_object('text', 'Mindestens 10 Gebäude', 'ok', cardinality(types) >= 10, 'ist', cardinality(types), 'soll', 10),
      jsonb_build_object('text', 'Stimmung mindestens 55', 'ok', coalesce(stim, 0) >= 55, 'ist', round(coalesce(stim, 0)), 'soll', 55));
  elsif z = 2 then
    l := jsonb_build_array(
      jsonb_build_object('text', 'Mindestens 40 Bewohner', 'ok', bew >= 40, 'ist', bew, 'soll', 40),
      jsonb_build_object('text', 'Eine Steinmauer und ein Torhaus', 'ok', 'steinmauer' = any(types) and 'torhaus' = any(types)),
      jsonb_build_object('text', 'Drei Steinhäuser', 'ok', (select count(*) from unnest(types) t where t = 'steinhaus') >= 3, 'ist', (select count(*) from unnest(types) t where t = 'steinhaus'), 'soll', 3),
      jsonb_build_object('text', 'Eine Schreibstube oder eine Gerichtslinde', 'ok', 'schreibstube' = any(types) or 'gerichtslinde' = any(types)),
      jsonb_build_object('text', 'Stimmung mindestens 60', 'ok', coalesce(stim, 0) >= 60, 'ist', round(coalesce(stim, 0)), 'soll', 60),
      jsonb_build_object('text', 'Ruhm der Spieler im Ort zusammen mindestens 60', 'ok', ruhm >= 60, 'ist', ruhm, 'soll', 60),
      jsonb_build_object('text', 'Seit mindestens 14 Tagen Marktflecken', 'ok', tage >= 14, 'ist', floor(tage), 'soll', 14));
  else
    l := jsonb_build_array(
      jsonb_build_object('text', 'Mindestens 80 Bewohner', 'ok', bew >= 80, 'ist', bew, 'soll', 80),
      jsonb_build_object('text', 'Ein Handelskontor oder ein Gildenhaus', 'ok', 'kontor' = any(types) or 'gildenhaus' = any(types)),
      jsonb_build_object('text', 'Ein Steinturm', 'ok', 'steinturm' = any(types)),
      jsonb_build_object('text', 'Ein Heilerhaus', 'ok', 'heilerhaus' = any(types)),
      jsonb_build_object('text', 'Stimmung mindestens 65', 'ok', coalesce(stim, 0) >= 65, 'ist', round(coalesce(stim, 0)), 'soll', 65),
      jsonb_build_object('text', 'Ruhm der Spieler im Ort zusammen mindestens 150', 'ok', ruhm >= 150, 'ist', ruhm, 'soll', 150),
      jsonb_build_object('text', 'Zwei Handelsabkommen', 'ok', abk >= 2, 'ist', abk, 'soll', 2),
      jsonb_build_object('text', 'Seit mindestens 30 Tagen Stadt', 'ok', tage >= 30, 'ist', floor(tage), 'soll', 30));
  end if;
  return json_build_object('ziel', z, 'name', siedlung_name(z), 'punkte', l, 'alle_ok', not exists (select 1 from jsonb_array_elements(l) x where not (x->>'ok')::boolean));
end $$;

-- Material, Arbeit, Boni-Prüfung, Abgaben: läuft mit eco_tick
create or replace function siedlung_tick(p_v bigint) returns void language plpgsql security definer set search_path = public as $$
declare pj siedlung_projekte; e village_eco; h numeric; k text; need numeric; have numeric; cap numeric; take numeric; gel jsonb; amt numeric; s siedlung; req int; bew int; meister uuid;
begin
  select * into pj from siedlung_projekte where village_id = p_v and status in ('material', 'bau') order by id desc limit 1 for update;
  if pj.id is not null then
    h := least(336, extract(epoch from (now() - pj.tick_at)) / 3600);
    if h >= 0.25 then
      select * into e from village_eco where village_id = p_v for update;
      if pj.status = 'material' then
        -- was über ein Viertel des Lagers hinausgeht, wird zur Baustelle gebracht
        gel := pj.geliefert;
        for k in select jsonb_object_keys(pj.kosten) loop
          need := (pj.kosten->>k)::numeric - coalesce((gel->>k)::numeric, 0); continue when need <= 0;
          have := coalesce((e.res->>k)::numeric, 0); cap := coalesce((e.rates->'cap'->>k)::numeric, 100);
          take := least(need, greatest(0, have - cap * 0.25));
          if take > 0 then gel := jsonb_set(gel, array[k], to_jsonb(round(coalesce((gel->>k)::numeric, 0) + take, 1))); e.res := jsonb_set(e.res, array[k], to_jsonb(round(have - take, 2))); end if;
        end loop;
        update village_eco set res = e.res where village_id = p_v;
        update siedlung_projekte set geliefert = gel, tick_at = now(),
          status = case when not exists (select 1 from jsonb_each_text(kosten) x(k2, v2) where v2::numeric > coalesce((gel->>k2)::numeric, 0) + 0.5) then 'bau' else status end where id = pj.id returning * into pj;
        if pj.status = 'bau' then perform eco_log(p_v, 'bau', 'Alles Material für den großen Ausbau liegt bereit. Jetzt wird gebaut.', null, now()); end if;
      else
        -- 60 % der Bauleute arbeiten am großen Ausbau, der Rest an der Bauliste
        amt := coalesce((e.rates->>'bau')::numeric, 1) * h * 0.6 * (0.7 + 0.6 * coalesce(e.stimmung, 50) / 100);
        update siedlung_projekte set arbeit_ist = least(arbeit_soll, arbeit_ist + amt), tick_at = now() where id = pj.id returning * into pj;
        if pj.arbeit_ist >= pj.arbeit_soll then perform siedlung_abschluss(pj.id); end if;
      end if;
    end if;
  end if;
  select * into s from siedlung where village_id = p_v for update;
  if s.village_id is not null and s.stufe > 0 then
    req := (array[20, 40, 80])[s.stufe];
    select count(*) into bew from npcs where village_id = p_v and tot_at is null;
    meister := (select meister_player from dorf_amt where village_id = p_v and meister_typ = 'spieler');
    if bew < req * 0.6 then
      if s.unter_seit is null then update siedlung set unter_seit = now() where village_id = p_v;
      elsif s.unter_seit < now() - interval '7 days' and not s.boni_ruhen then
        update siedlung set boni_ruhen = true where village_id = p_v;
        if meister is not null then perform hinweis_neu(meister, 'loese', 'Die Vorteile als ' || siedlung_name(s.stufe) || ' ruhen',
          'Seit einer Woche leben zu wenige Leute im Ort (' || bew || ' von mindestens ' || ceil(req * 0.6) || '). Hol neue Bewohner – dann gelten die Vorteile wieder.', jsonb_build_object('siedlung', p_v)); end if;
      end if;
    elsif s.unter_seit is not null or s.boni_ruhen then
      update siedlung set unter_seit = null, boni_ruhen = false where village_id = p_v;
    end if;
    -- Stadtrecht vom König: 5 % der Waren gehen täglich als Abgabe an die Krone
    if s.stadtrecht = 'koenig' and (s.abgabe_at is null or s.abgabe_at < now() - interval '1 day') then
      select * into e from village_eco where village_id = p_v;
      perform eco_add(p_v, jsonb_build_object('waren', -round(coalesce((e.res->>'waren')::numeric, 0) * 0.05, 1)));
      update siedlung set abgabe_at = now() where village_id = p_v;
    end if;
  end if;
end $$;

create or replace function siedlung_abschluss(p_id bigint) returns void language plpgsql security definer set search_path = public as $$
declare pj siedlung_projekte; oid text; nm text; k text; r record; xp numeric; txt text;
begin
  select * into pj from siedlung_projekte where id = p_id for update;
  if pj.id is null or pj.status = 'fertig' then return; end if;
  update siedlung_projekte set status = 'fertig', done_at = now(), arbeit_ist = arbeit_soll where id = pj.id;
  insert into siedlung (village_id, stufe, seit, stadtrecht) values (pj.village_id, pj.ziel, now(), pj.stadtrecht)
    on conflict (village_id) do update set stufe = excluded.stufe, seit = now(), stadtrecht = coalesce(excluded.stadtrecht, siedlung.stadtrecht), boni_ruhen = false, unter_seit = null;
  select id, name into oid, nm from welt_orte where village_id = pj.village_id;
  if oid is not null then
    update welt_orte set art = case pj.ziel when 2 then 'stadt' when 3 then 'grossstadt' else art end,
      spezial = case when pj.ziel = 1 and not ('markt' = any(coalesce(spezial, '{}'))) then array_append(coalesce(spezial, '{}'), 'markt') else spezial end where id = oid;
    if pj.stadtrecht = 'frei' then
      update welt_beziehungen set art = 'rivalitaet', grund = 'Freistadt – ohne Erlaubnis der Krone ausgerufen' where a = oid and art = 'vasall';
    end if;
    insert into welt_ereignisse (ort, art, text, von, bis) values (oid, 'aufstieg', nm || ' ist jetzt ' || case pj.ziel when 1 then 'ein Marktflecken' when 2 then case when pj.stadtrecht = 'frei' then 'eine freie Stadt' else 'eine Stadt mit dem Recht des Königs' end else 'eine Großstadt' end || '!', now(), now() + interval '2 days');
  end if;
  txt := 'Großes Fest in ' || coalesce(nm, 'eurem Ort') || ': Ihr seid jetzt ' || case pj.ziel when 1 then 'ein Marktflecken' when 2 then 'eine Stadt' else 'eine Großstadt' end || '!';
  perform eco_log(pj.village_id, 'bau', txt || ' Mehr Bauplätze in der Vorstadt, höhere Gebäude und mehr Vorrat.', null, now());
  -- Segen „Stadtgründer“ für alle, die geholfen haben, und alle Spieler im Ort
  xp := (array[30, 45, 60])[pj.ziel];
  for r in select distinct u from (select k2::uuid u from jsonb_object_keys(pj.ehrentafel) k2 union select dorf_spieler(pj.village_id)) z loop
    perform fert_segen_geben(r.u, 'aufstieg', 'Stadtgründer', array['anpacken', 'ueberreden', 'menschenkenntnis'], 6, xp, 'aufstieg_' || pj.id,
      'Du hast geholfen, ' || coalesce(nm, 'einen Ort') || ' groß zu machen.');
    perform hinweis_neu(r.u, 'info', txt, 'Alle, die mit angepackt haben, stehen auf der Ehrentafel – und tragen sechs Tage lang den Segen „Stadtgründer“.', jsonb_build_object('aufstieg', pj.id));
  end loop;
end $$;

-- Hilfe am Bau: Arbeit für den großen Ausbau (mit Ehrentafel)
create or replace function siedlung_arbeit(p_v bigint, p_amt numeric, p_uid uuid) returns boolean language plpgsql security definer set search_path = public as $$
declare pj siedlung_projekte; nm text; et jsonb;
begin
  select * into pj from siedlung_projekte where village_id = p_v and status = 'bau' order by id desc limit 1 for update;
  if pj.id is null then return false; end if;
  nm := (select character_name from profiles where id = p_uid);
  et := coalesce(pj.ehrentafel->(p_uid::text), jsonb_build_object('name', nm, 'material', 0, 'arbeit', 0));
  et := jsonb_set(et, '{arbeit}', to_jsonb(round(coalesce((et->>'arbeit')::numeric, 0) + p_amt, 1)));
  update siedlung_projekte set arbeit_ist = least(arbeit_soll, arbeit_ist + p_amt), ehrentafel = jsonb_set(ehrentafel, array[p_uid::text], et) where id = pj.id returning * into pj;
  if pj.arbeit_ist >= pj.arbeit_soll then perform siedlung_abschluss(pj.id); end if;
  return true;
end $$;

-- Übersicht für den eigenen Ort (oder einen fremden Spielerort, wenn man dort ist)
create or replace function siedlung_status(p_ort text default null) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint; st int; s siedlung; pj siedlung_projekte; b json; meister boolean; eigen boolean;
begin
  if p_ort is null then vid := mein_dorf(uid); else vid := (select village_id from welt_orte where id = p_ort); end if;
  if vid is null then return null; end if;
  eigen := vid = mein_dorf(uid);
  perform eco_tick(vid);
  st := siedlung_stufe(vid); select * into s from siedlung where village_id = vid;
  select * into pj from siedlung_projekte where village_id = vid and status in ('material', 'bau') order by id desc limit 1;
  meister := amt_ist_meister(uid, vid);
  b := siedlung_bedingungen(vid);
  return json_build_object('stufe', st, 'name', siedlung_name(st), 'eigen', eigen, 'meister', meister, 'ruhen', coalesce(s.boni_ruhen, false), 'stadtrecht', s.stadtrecht,
    'plaetze', (array[23, 29, 37, 47])[st + 1], 'boni', json_build_object('prod', siedlung_f(vid, 'prod'), 'lager', siedlung_f(vid, 'lager'), 'bau', siedlung_f(vid, 'bau'), 'unterhalt', (array[0, 2, 5, 12])[st + 1]),
    'naechste', b, 'kosten', case when st < 3 then siedlung_ziel_kosten(st + 1) end, 'arbeit', case when st < 3 then siedlung_ziel_arbeit(st + 1) end,
    'darf_spenden', amt_ist_meister(uid, mein_dorf(uid)) and pj.status = 'material',
    'projekt', case when pj.id is not null then json_build_object('id', pj.id, 'ziel', pj.ziel, 'name', siedlung_name(pj.ziel), 'status', pj.status, 'kosten', pj.kosten, 'geliefert', pj.geliefert,
      'arbeit_soll', pj.arbeit_soll, 'arbeit_ist', round(pj.arbeit_ist), 'stadtrecht', pj.stadtrecht, 'seit', pj.started_at,
      'ehrentafel', (select coalesce(json_agg(json_build_object('name', x.value->>'name', 'material', round(coalesce((x.value->>'material')::numeric, 0)), 'arbeit', round(coalesce((x.value->>'arbeit')::numeric, 0)))
          order by coalesce((x.value->>'material')::numeric, 0) + coalesce((x.value->>'arbeit')::numeric, 0) * 3 desc), '[]'::json) from jsonb_each(pj.ehrentafel) x)) end);
end $$;

create or replace function siedlung_starten(p_stadtrecht text default null) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := mein_dorf(uid); st int; b json; z int; nm text;
begin
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  if not amt_ist_meister(uid, vid) then raise exception 'Den großen Ausbau beginnt der Dorfmeister.'; end if;
  if exists (select 1 from siedlung_projekte where village_id = vid and status in ('material', 'bau')) then raise exception 'Der große Ausbau läuft schon.'; end if;
  st := siedlung_stufe(vid); z := st + 1;
  if z > 3 then raise exception 'Größer geht es nicht.'; end if;
  b := siedlung_bedingungen(vid);
  if not (b->>'alle_ok')::boolean then raise exception 'Noch sind nicht alle Bedingungen erfüllt.'; end if;
  if z = 2 and coalesce(p_stadtrecht, '') not in ('koenig', 'frei') then raise exception 'Für das Stadtrecht musst du dich entscheiden: vom König erbitten oder Freistadt ausrufen.'; end if;
  insert into siedlung (village_id, stufe) values (vid, st) on conflict (village_id) do nothing;
  insert into siedlung_projekte (village_id, ziel, kosten, arbeit_soll, stadtrecht, gestartet_von) values (vid, z, siedlung_ziel_kosten(z), siedlung_ziel_arbeit(z), case when z = 2 then p_stadtrecht end, uid);
  nm := (select character_name from profiles where id = uid);
  perform eco_log(vid, 'plan', nm || ' hat den großen Ausbau begonnen: ' || case z when 1 then 'Marktrecht erwirken' when 2 then 'Stadtrecht erwirken' else 'Zur Großstadt ausbauen' end || '. Alle sind gefragt.', null, now());
  return json_build_object('ok', true, 'text', 'Der große Ausbau beginnt! Erst wird Material gesammelt – alles, was über ein Viertel des Lagers hinausgeht, kommt auf die Baustelle. Mitspieler können spenden und mit anpacken.');
end $$;

-- Spende aus dem Lager des eigenen Dorfes (nur Dorfmeister); Helfer aus anderen Orten bekommen Ansehen im Zielort
create or replace function siedlung_spenden(p_ort text, p_res text, p_menge numeric) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); von bigint := mein_dorf(uid); vid bigint; pj siedlung_projekte; e village_eco; need numeric; m numeric; nm text; et jsonb; ans int; dn text;
begin
  vid := coalesce((select village_id from welt_orte where id = p_ort), mein_dorf(uid));
  if p_res not in ('holz', 'stein', 'waren') or coalesce(p_menge, 0) <= 0 then raise exception 'Ungültige Spende.'; end if;
  if not amt_ist_meister(uid, von) then raise exception 'Aus dem Dorflager spenden darf nur der Dorfmeister.'; end if;
  perform eco_tick(von);
  select * into pj from siedlung_projekte where village_id = vid and status = 'material' order by id desc limit 1 for update;
  if pj.id is null then raise exception 'Gerade wird dort kein Material gesammelt.'; end if;
  select * into e from village_eco where village_id = von;
  need := (pj.kosten->>p_res)::numeric - coalesce((pj.geliefert->>p_res)::numeric, 0);
  m := least(p_menge, need, floor(coalesce((e.res->>p_res)::numeric, 0)));
  if m <= 0 then raise exception 'Davon ist nichts mehr nötig – oder euer Lager ist leer.'; end if;
  perform eco_add(von, jsonb_build_object(p_res, -m));
  nm := (select character_name from profiles where id = uid);
  et := coalesce(pj.ehrentafel->(uid::text), jsonb_build_object('name', nm, 'material', 0, 'arbeit', 0));
  et := jsonb_set(et, '{material}', to_jsonb(round(coalesce((et->>'material')::numeric, 0) + m)));
  update siedlung_projekte set geliefert = jsonb_set(geliefert, array[p_res], to_jsonb(round(coalesce((geliefert->>p_res)::numeric, 0) + m, 1))), ehrentafel = jsonb_set(ehrentafel, array[uid::text], et) where id = pj.id;
  dn := (select name from villages where id = vid);
  if vid <> von then
    ans := greatest(1, round(m / 60));
    insert into dorf_ansehen (player_id, village_id, ansehen, bis) values (uid, vid, ans, now())
      on conflict (player_id, village_id) do update set ansehen = dorf_ansehen.ansehen + ans, bis = now();
    perform eco_log(vid, 'hilfe', nm || ' aus ' || coalesce((select name from villages where id = von), 'der Fremde') || ' schickt ' || m || ' ' || eco_res_name(p_res) || ' für den großen Ausbau.', null, now());
  end if;
  return json_build_object('ok', true, 'text', m || ' ' || eco_res_name(p_res) || ' gehen an den großen Ausbau in ' || dn || '.' || case when vid <> von then ' Dort steigt dein Ansehen.' else '' end);
end $$;
revoke all on function siedlung_status(text), siedlung_starten(text), siedlung_spenden(text, text, numeric) from anon;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_rates(bigint,text)'::regprocedure);
  if position($n0$return jsonb_build_object('p', jsonb_build_object('holz', ph * siedlung_f(p_v, 'prod'), 'stein', ps * siedlung_f(p_v, 'prod'), 'nahrung', pn * siedlung_f(p_v, 'prod'), 'waren', pw * siedlung_f(p_v, 'prod') - siedlung_unterhalt(p_v)), 'b', jsonb_build_object('holz', bh * siedlung_f(p_v, 'prod'), 'stein', bs * siedlung_f(p_v, 'prod'), 'nahrung', bn * siedlung_f(p_v, 'prod'), 'waren', bw * siedlung_f(p_v, 'prod')),$n0$ in d) = 0 then
    if position($o0$return jsonb_build_object('p', jsonb_build_object('holz', ph, 'stein', ps, 'nahrung', pn, 'waren', pw), 'b', jsonb_build_object('holz', bh, 'stein', bs, 'nahrung', bn, 'waren', bw),$o0$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$return jsonb_build_object('p', jsonb_build_object('holz', ph, 'stein', ps, 'nahrung', pn, 'waren', pw), 'b', jsonb_build_object('holz', bh, 'stein', bs, 'nahrung', bn, 'waren', bw),$o0$, $n0$return jsonb_build_object('p', jsonb_build_object('holz', ph * siedlung_f(p_v, 'prod'), 'stein', ps * siedlung_f(p_v, 'prod'), 'nahrung', pn * siedlung_f(p_v, 'prod'), 'waren', pw * siedlung_f(p_v, 'prod') - siedlung_unterhalt(p_v)), 'b', jsonb_build_object('holz', bh * siedlung_f(p_v, 'prod'), 'stein', bs * siedlung_f(p_v, 'prod'), 'nahrung', bn * siedlung_f(p_v, 'prod'), 'waren', bw * siedlung_f(p_v, 'prod')),$n0$);
  end if;
  if position($n1$'essen', essen, 'heizen', heiz, 'bau', bau * siedlung_f(p_v, 'bau'), 'bewohner', cnt, 'wohnraum', wohn, 'cap', siedlung_cap(p_v, cap),$n1$ in d) = 0 then
    if position($o1$'essen', essen, 'heizen', heiz, 'bau', bau, 'bewohner', cnt, 'wohnraum', wohn, 'cap', cap,$o1$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'essen', essen, 'heizen', heiz, 'bau', bau, 'bewohner', cnt, 'wohnraum', wohn, 'cap', cap,$o1$, $n1$'essen', essen, 'heizen', heiz, 'bau', bau * siedlung_f(p_v, 'bau'), 'bewohner', cnt, 'wohnraum', wohn, 'cap', siedlung_cap(p_v, cap),$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_tick(bigint)'::regprocedure);
  if position($n0$update village_projects set arbeit_ist = arbeit_ist + (r->>'bau')::numeric * f * lf * case when siedlung_baustelle(p_v) then 0.4 else 1 end where id = pr.id returning * into pr;$n0$ in d) = 0 then
    if position($o0$update village_projects set arbeit_ist = arbeit_ist + (r->>'bau')::numeric * f * lf where id = pr.id returning * into pr;$o0$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$update village_projects set arbeit_ist = arbeit_ist + (r->>'bau')::numeric * f * lf where id = pr.id returning * into pr;$o0$, $n0$update village_projects set arbeit_ist = arbeit_ist + (r->>'bau')::numeric * f * lf * case when siedlung_baustelle(p_v) then 0.4 else 1 end where id = pr.id returning * into pr;$n0$);
  end if;
  if position($n1$    trend = jsonb_build_object('holz', round(d_holz, 3), 'stein', round(d_stein, 3), 'nahrung', round(d_nahr, 3), 'waren', round(d_war, 3))
  where village_id = p_v;
  perform siedlung_tick(p_v);
$n1$ in d) = 0 then
    if position($o1$    trend = jsonb_build_object('holz', round(d_holz, 3), 'stein', round(d_stein, 3), 'nahrung', round(d_nahr, 3), 'waren', round(d_war, 3))
  where village_id = p_v;
$o1$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    trend = jsonb_build_object('holz', round(d_holz, 3), 'stein', round(d_stein, 3), 'nahrung', round(d_nahr, 3), 'waren', round(d_war, 3))
  where village_id = p_v;
$o1$, $n1$    trend = jsonb_build_object('holz', round(d_holz, 3), 'stein', round(d_stein, 3), 'nahrung', round(d_nahr, 3), 'waren', round(d_war, 3))
  where village_id = p_v;
  perform siedlung_tick(p_v);
$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer)'::regprocedure);
  if position($n0$    continue when not b.mehrfach and b.id = any(types) and not (siedlung_stufe(p_v) >= 2 and b.id in ('markt', 'gasthaus', 'schmiede') and (select count(*) from unnest(types) t where t = b.id) < 2);
$n0$ in d) = 0 then
    if position($o0$    continue when not b.mehrfach and b.id = any(types);
$o0$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    continue when not b.mehrfach and b.id = any(types);
$o0$, $n0$    continue when not b.mehrfach and b.id = any(types) and not (siedlung_stufe(p_v) >= 2 and b.id in ('markt', 'gasthaus', 'schmiede') and (select count(*) from unnest(types) t where t = b.id) < 2);
$n0$);
  end if;
  if position($n1$        and eco_size(p.size) >= eco_size(b.size) and p.ab_stufe <= siedlung_stufe(p_v)
$n1$ in d) = 0 then
    if position($o1$        and eco_size(p.size) >= eco_size(b.size)
$o1$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$        and eco_size(p.size) >= eco_size(b.size)
$o1$, $n1$        and eco_size(p.size) >= eco_size(b.size) and p.ab_stufe <= siedlung_stufe(p_v)
$n1$);
  end if;
  if position($n2$  select count(*) into frei_plots from eco_plots p where p.id < 90 and p.ab_stufe <= siedlung_stufe(p_v)
$n2$ in d) = 0 then
    if position($o2$  select count(*) into frei_plots from eco_plots p where p.id < 90
$o2$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$  select count(*) into frei_plots from eco_plots p where p.id < 90
$o2$, $n2$  select count(*) into frei_plots from eco_plots p where p.id < 90 and p.ab_stufe <= siedlung_stufe(p_v)
$n2$);
  end if;
  if position($n3$    lv := eco_lvl(e.stufen, lay.plot); continue when lv >= b.max_stufe + siedlung_maxbonus(p_v, b);$n3$ in d) = 0 then
    if position($o3$    lv := eco_lvl(e.stufen, lay.plot); continue when lv >= b.max_stufe;$o3$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$    lv := eco_lvl(e.stufen, lay.plot); continue when lv >= b.max_stufe;$o3$, $n3$    lv := eco_lvl(e.stufen, lay.plot); continue when lv >= b.max_stufe + siedlung_maxbonus(p_v, b);$n3$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$              where l.lv < b.max_stufe + siedlung_maxbonus(vid, b) and exists$n0$ in d) = 0 then
    if position($o0$              where l.lv < b.max_stufe and exists$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$              where l.lv < b.max_stufe and exists$o0$, $n0$              where l.lv < b.max_stufe + siedlung_maxbonus(vid, b) and exists$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_mithelfen()'::regprocedure);
  if position($n0$  if pr.id is null and not siedlung_baustelle(v.id) then return json_build_object('ok', false, 'grund', 'keine_baustelle'); end if;$n0$ in d) = 0 then
    if position($o0$  if pr.id is null then return json_build_object('ok', false, 'grund', 'keine_baustelle'); end if;$o0$ in d) = 0 then raise exception 'Patch dorf_mithelfen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if pr.id is null then return json_build_object('ok', false, 'grund', 'keine_baustelle'); end if;$o0$, $n0$  if pr.id is null and not siedlung_baustelle(v.id) then return json_build_object('ok', false, 'grund', 'keine_baustelle'); end if;$n0$);
  end if;
  if position($n1$  if siedlung_baustelle(v.id) then
    perform siedlung_arbeit(v.id, amt * 2, auth.uid()); update profiles set hilfe_at = now() where id = auth.uid();
    perform eco_log(v.id, 'hilfe', prof.character_name || ' hat beim großen Ausbau mit angepackt.', null);
    return json_build_object('ok', true, 'text', 'Du packst beim großen Ausbau mit an. Dein Name steht jetzt auf der Ehrentafel.', 'fertig', false);
  end if;
  update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + amt) where id = pr.id returning * into pr;$n1$ in d) = 0 then
    if position($o1$  update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + amt) where id = pr.id returning * into pr;$o1$ in d) = 0 then raise exception 'Patch dorf_mithelfen(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + amt) where id = pr.id returning * into pr;$o1$, $n1$  if siedlung_baustelle(v.id) then
    perform siedlung_arbeit(v.id, amt * 2, auth.uid()); update profiles set hilfe_at = now() where id = auth.uid();
    perform eco_log(v.id, 'hilfe', prof.character_name || ' hat beim großen Ausbau mit angepackt.', null);
    return json_build_object('ok', true, 'text', 'Du packst beim großen Ausbau mit an. Dein Name steht jetzt auf der Ehrentafel.', 'fertig', false);
  end if;
  update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + amt) where id = pr.id returning * into pr;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.beschaeftigung_abschluss(uuid,boolean)'::regprocedure);
  if position($n0$      select * into pr from village_projects where village_id = vid and status = 'im_bau' order by id limit 1 for update;
      if siedlung_baustelle(vid) then perform siedlung_arbeit(vid, (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), p_uid); eff := trim(eff || ' Deine Arbeit ging an den großen Ausbau.'); pr := null; end if;
      if pr.id is not null then$n0$ in d) = 0 then
    if position($o0$      select * into pr from village_projects where village_id = vid and status = 'im_bau' order by id limit 1 for update;
      if pr.id is not null then$o0$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      select * into pr from village_projects where village_id = vid and status = 'im_bau' order by id limit 1 for update;
      if pr.id is not null then$o0$, $n0$      select * into pr from village_projects where village_id = vid and status = 'im_bau' order by id limit 1 for update;
      if siedlung_baustelle(vid) then perform siedlung_arbeit(vid, (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), p_uid); eff := trim(eff || ' Deine Arbeit ging an den großen Ausbau.'); pr := null; end if;
      if pr.id is not null then$n0$);
  end if;
  execute d;
end $p$;
