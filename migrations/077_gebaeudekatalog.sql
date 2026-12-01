-- 077: Gebäudekatalog (erzeugt von tools/m077.py aus tools/gebaeude77.py)
alter table public.eco_buildings add column if not exists bonus jsonb not null default '{}';
create or replace function public.job_weiblich(p_job text) returns boolean language sql immutable as $$
  select coalesce(p_job, '') ~ '(in|frau|maid|magd)$' or p_job in ('Wache', 'Dorfälteste');
$$;
insert into public.eco_buildings (id, name, dat, size, kosten, arbeit, max_stufe, wohnraum, stimmung, schutz, lager, benoetigt, laut, zuzug, rolle, mehrfach, bonus) values
  ('grubenhaus', 'Grubenhaus', 'ein Grubenhaus', 'S', '{"holz": 25}'::jsonb, 30, 2, 1, -0.5, 0, '{}'::jsonb, array[]::text[], false, 0, 'wohnen', true, '{}'::jsonb),
  ('steinhaus', 'Steinhaus', 'ein Steinhaus', 'M', '{"holz": 60, "stein": 90}'::jsonb, 180, 6, 5, 1, 0.5, '{}'::jsonb, array['steinmetz']::text[], false, 0, 'wohnen', true, '{}'::jsonb),
  ('gesindehaus', 'Gesindehaus', 'ein Gesindehaus', 'M', '{"holz": 110, "stein": 20}'::jsonb, 160, 5, 4, 0, 0, '{}'::jsonb, array['scheune']::text[], false, 0, 'wohnen', true, '{}'::jsonb),
  ('bauernhof', 'Bauernhof', 'einen Bauernhof', 'L', '{"holz": 160, "stein": 30}'::jsonb, 240, 5, 5, 0, 0, '{"nahrung": 40}'::jsonb, array['feld']::text[], false, 0, 'wohnen', true, '{}'::jsonb),
  ('herrenhaus', 'Herrenhaus', 'ein Herrenhaus', 'L', '{"holz": 200, "stein": 160, "waren": 20}'::jsonb, 450, 5, 6, 4, 0, '{}'::jsonb, array['langhaus','steinmetz']::text[], false, 1, 'wohnen', false, '{}'::jsonb),
  ('fischerhuette', 'Fischerhütte', 'eine Fischerhütte', 'S', '{"holz": 45}'::jsonb, 90, 5, 0, 0, 0, '{}'::jsonb, array[]::text[], false, 0, 'nahrung', false, '{}'::jsonb),
  ('gemuesegarten', 'Gemüsegarten', 'einen Gemüsegarten', 'M', '{"holz": 30}'::jsonb, 50, 5, 0, 0, 0, '{}'::jsonb, array[]::text[], false, 0, 'nahrung', true, '{}'::jsonb),
  ('obstgarten', 'Obstgarten', 'einen Obstgarten', 'M', '{"holz": 50}'::jsonb, 90, 5, 0, 1, 0, '{}'::jsonb, array[]::text[], false, 0, 'nahrung', false, '{}'::jsonb),
  ('huehnerhof', 'Hühnerhof', 'einen Hühnerhof', 'S', '{"holz": 35}'::jsonb, 60, 4, 0, 0, 0, '{}'::jsonb, array[]::text[], true, 0, 'nahrung', false, '{}'::jsonb),
  ('schweinekoben', 'Schweinekoben', 'einen Schweinekoben', 'M', '{"holz": 70}'::jsonb, 120, 5, 0, 0, 0, '{}'::jsonb, array['feld']::text[], true, 0, 'nahrung', false, '{}'::jsonb),
  ('kaeserei', 'Käserei', 'eine Käserei', 'S', '{"holz": 60, "stein": 20}'::jsonb, 110, 4, 0, 0, 0, '{}'::jsonb, array['stall']::text[], false, 0, 'nahrung', false, '{}'::jsonb),
  ('raeucherkammer', 'Räucherkammer', 'eine Räucherkammer', 'S', '{"holz": 50, "stein": 20}'::jsonb, 90, 4, 0, 0, 0, '{}'::jsonb, array['jagdhuette']::text[], false, 0, 'nahrung', false, '{"essen": 5}'::jsonb),
  ('pilzkeller', 'Pilzkeller', 'einen Pilzkeller', 'S', '{"holz": 40, "stein": 15}'::jsonb, 80, 4, 0, 0, 0, '{}'::jsonb, array[]::text[], false, 0, 'nahrung', false, '{}'::jsonb),
  ('fischteich', 'Fischteich', 'einen Fischteich', 'M', '{"holz": 60, "stein": 30}'::jsonb, 140, 5, 0, 0, 0, '{}'::jsonb, array[]::text[], false, 0, 'nahrung', false, '{}'::jsonb),
  ('bewaesserung', 'Bewässerungsgraben', 'einen Bewässerungsgraben', 'M', '{"holz": 40, "stein": 40}'::jsonb, 120, 4, 0, 0, 0, '{}'::jsonb, array['feld']::text[], false, 0, 'nahrung', false, '{"nahrung": 10}'::jsonb),
  ('kornspeicher', 'Kornspeicher', 'einen Kornspeicher', 'M', '{"holz": 80, "stein": 40}'::jsonb, 150, 5, 0, 0, 0, '{"nahrung": 200}'::jsonb, array['feld']::text[], false, 0, 'lager', false, '{"essen": 5}'::jsonb),
  ('foersterei', 'Försterei', 'eine Försterei', 'S', '{"holz": 50}'::jsonb, 90, 5, 0, 0, 0, '{}'::jsonb, array['holzfaeller']::text[], false, 0, 'holz', false, '{"holz": 10}'::jsonb),
  ('holzplatz', 'Holzplatz', 'einen Holzplatz', 'M', '{"holz": 60}'::jsonb, 80, 5, 0, 0, 0, '{"holz": 200}'::jsonb, array[]::text[], false, 0, 'lager', false, '{}'::jsonb),
  ('steinbruch', 'Steinbruch', 'einen Steinbruch', 'L', '{"holz": 90}'::jsonb, 180, 5, 0, 0, 0, '{}'::jsonb, array['steinmetz']::text[], true, 0, 'stein', false, '{}'::jsonb),
  ('lehmgrube', 'Lehmgrube', 'eine Lehmgrube', 'M', '{"holz": 40}'::jsonb, 70, 4, 0, 0, 0, '{}'::jsonb, array[]::text[], false, 0, 'stein', false, '{}'::jsonb),
  ('ziegelei', 'Ziegelei', 'eine Ziegelei', 'M', '{"holz": 80, "stein": 30}'::jsonb, 160, 4, 0, 0, 0, '{}'::jsonb, array['lehmgrube']::text[], false, 0, 'stein', false, '{"bau": 5}'::jsonb),
  ('erzgrube', 'Erzgrube', 'eine Erzgrube', 'L', '{"holz": 120, "stein": 40}'::jsonb, 260, 5, 0, 0, 0, '{}'::jsonb, array['steinmetz']::text[], true, 0, 'waren', false, '{}'::jsonb),
  ('zimmerei', 'Zimmerei', 'eine Zimmerei', 'M', '{"holz": 90, "waren": 5}'::jsonb, 170, 4, 0, 0, 0, '{}'::jsonb, array['saegewerk']::text[], true, 0, 'holz', false, '{"bau": 10}'::jsonb),
  ('pechsiederei', 'Pechsiederei', 'eine Pechsiederei', 'S', '{"holz": 40}'::jsonb, 80, 4, 0, 0, 0, '{}'::jsonb, array['holzfaeller']::text[], false, 0, 'waren', false, '{}'::jsonb),
  ('seilerei', 'Seilerei', 'eine Seilerei', 'M', '{"holz": 60}'::jsonb, 110, 4, 0, 0, 0, '{}'::jsonb, array[]::text[], false, 0, 'waren', false, '{"bau": 5}'::jsonb),
  ('korbflechterei', 'Korbflechterei', 'eine Korbflechterei', 'S', '{"holz": 30}'::jsonb, 60, 4, 0, 0, 0, '{}'::jsonb, array[]::text[], false, 0, 'waren', false, '{}'::jsonb),
  ('tischlerei', 'Tischlerei', 'eine Tischlerei', 'S', '{"holz": 60}'::jsonb, 120, 4, 0, 1, 0, '{}'::jsonb, array['saegewerk']::text[], false, 0, 'waren', false, '{}'::jsonb),
  ('faerberei', 'Färberei', 'eine Färberei', 'S', '{"holz": 50, "stein": 10}'::jsonb, 100, 4, 0, 1, 0, '{}'::jsonb, array['weberei']::text[], false, 0, 'waren', false, '{}'::jsonb),
  ('kuerschnerei', 'Kürschnerei', 'eine Kürschnerei', 'S', '{"holz": 55}'::jsonb, 100, 4, 0, 0, 0, '{}'::jsonb, array['gerberei']::text[], false, 0, 'waren', false, '{}'::jsonb),
  ('glashuette', 'Glashütte', 'eine Glashütte', 'M', '{"holz": 90, "stein": 60}'::jsonb, 220, 4, 0, 1, 0, '{}'::jsonb, array['koehlerei']::text[], false, 0, 'waren', false, '{}'::jsonb),
  ('werkzeugmacherei', 'Werkzeugmacherei', 'eine Werkzeugmacherei', 'S', '{"holz": 50, "stein": 30}'::jsonb, 130, 4, 0, 0, 0, '{}'::jsonb, array['schmiede']::text[], false, 0, 'waren', false, '{"holz": 5, "stein": 5}'::jsonb),
  ('bognerei', 'Bognerei', 'eine Bognerei', 'S', '{"holz": 50}'::jsonb, 100, 4, 0, 0, 1, '{}'::jsonb, array['jagdhuette']::text[], false, 0, 'waren', false, '{}'::jsonb),
  ('salzsiede', 'Salzsiede', 'eine Salzsiede', 'M', '{"holz": 70, "stein": 30}'::jsonb, 150, 4, 0, 0, 0, '{}'::jsonb, array[]::text[], false, 0, 'waren', false, '{"essen": 5}'::jsonb),
  ('ruestkammer', 'Rüstkammer', 'eine Rüstkammer', 'M', '{"holz": 70, "stein": 70, "waren": 10}'::jsonb, 230, 4, 0, 0, 2, '{}'::jsonb, array['schmiede']::text[], false, 0, 'waren', false, '{}'::jsonb),
  ('badehaus', 'Badehaus', 'ein Badehaus', 'M', '{"holz": 90, "stein": 50}'::jsonb, 200, 5, 0, 3, 0, '{}'::jsonb, array[]::text[], false, 0, 'gemeinschaft', false, '{}'::jsonb),
  ('festwiese', 'Festwiese', 'eine Festwiese', 'L', '{"holz": 60}'::jsonb, 90, 4, 0, 3, 0, '{}'::jsonb, array[]::text[], false, 1, 'gemeinschaft', false, '{}'::jsonb),
  ('dorfbrunnen', 'Dorfbrunnen', 'einen Dorfbrunnen', 'S', '{"stein": 50}'::jsonb, 90, 4, 0, 2, 0, '{}'::jsonb, array[]::text[], false, 0.5, 'gemeinschaft', false, '{}'::jsonb),
  ('kraeutergarten', 'Kräutergarten', 'einen Kräutergarten', 'S', '{"holz": 30}'::jsonb, 60, 4, 0, 1, 0, '{}'::jsonb, array[]::text[], false, 0, 'gemeinschaft', false, '{}'::jsonb),
  ('dorfschule', 'Dorfschule', 'eine Dorfschule', 'M', '{"holz": 90, "stein": 40}'::jsonb, 190, 4, 0, 0, 0, '{}'::jsonb, array['schreibstube']::text[], false, 1, 'gemeinschaft', false, '{"waren": 5, "bau": 5}'::jsonb),
  ('bibliothek', 'Bibliothek', 'eine Bibliothek', 'M', '{"holz": 80, "stein": 90}'::jsonb, 260, 4, 0, 2, 0, '{}'::jsonb, array['schreibstube']::text[], false, 0, 'gemeinschaft', false, '{"bau": 5}'::jsonb),
  ('spielmannsbuehne', 'Spielmannsbühne', 'eine Spielmannsbühne', 'S', '{"holz": 45}'::jsonb, 80, 4, 0, 1, 0, '{}'::jsonb, array[]::text[], true, 0, 'gemeinschaft', false, '{}'::jsonb),
  ('gerichtslinde', 'Gerichtslinde', 'eine Gerichtslinde', 'S', '{"holz": 10, "stein": 30}'::jsonb, 60, 3, 0, 2, 1, '{}'::jsonb, array[]::text[], false, 0, 'gemeinschaft', false, '{}'::jsonb),
  ('turnierplatz', 'Turnierplatz', 'einen Turnierplatz', 'L', '{"holz": 120, "stein": 20}'::jsonb, 220, 4, 0, 3, 1, '{}'::jsonb, array['kaserne']::text[], true, 1, 'gemeinschaft', false, '{}'::jsonb),
  ('torhaus', 'Torhaus', 'ein Torhaus', 'M', '{"holz": 80, "stein": 90}'::jsonb, 260, 4, 0, 0, 4, '{}'::jsonb, array['palisade']::text[], false, 0, 'schutz', false, '{}'::jsonb),
  ('steinturm', 'Steinturm', 'einen Steinturm', 'S', '{"holz": 30, "stein": 110}'::jsonb, 240, 5, 0, 0, 5, '{}'::jsonb, array['steinmetz','wachturm']::text[], false, 0, 'schutz', true, '{}'::jsonb),
  ('schiessplatz', 'Schießplatz', 'einen Schießplatz', 'M', '{"holz": 60}'::jsonb, 110, 4, 0, 0, 2, '{}'::jsonb, array['jagdhuette']::text[], false, 0, 'schutz', false, '{}'::jsonb),
  ('wassergraben', 'Wassergraben', 'einen Wassergraben', 'L', '{"holz": 40, "stein": 60}'::jsonb, 220, 3, 0, 0, 5, '{}'::jsonb, array['palisade']::text[], false, 0, 'schutz', false, '{}'::jsonb),
  ('pferdestall', 'Pferdestall', 'einen Pferdestall', 'L', '{"holz": 140, "stein": 20}'::jsonb, 220, 4, 0, 0, 0, '{}'::jsonb, array['stall']::text[], true, 0, 'schutz', false, '{"bau": 5}'::jsonb),
  ('kontor', 'Handelskontor', 'ein Handelskontor', 'M', '{"holz": 90, "stein": 60, "waren": 10}'::jsonb, 230, 4, 0, 0, 0, '{}'::jsonb, array['markt']::text[], false, 0.5, 'waren', false, '{}'::jsonb),
  ('gildenhaus', 'Gildenhaus', 'ein Gildenhaus', 'L', '{"holz": 160, "stein": 100, "waren": 15}'::jsonb, 380, 4, 0, 2, 0, '{}'::jsonb, array['markt','schreibstube']::text[], false, 1, 'gemeinschaft', false, '{"waren": 10}'::jsonb)
on conflict (id) do update set name = excluded.name, dat = excluded.dat, size = excluded.size, kosten = excluded.kosten, arbeit = excluded.arbeit, max_stufe = excluded.max_stufe, wohnraum = excluded.wohnraum, stimmung = excluded.stimmung, schutz = excluded.schutz, lager = excluded.lager, benoetigt = excluded.benoetigt, laut = excluded.laut, zuzug = excluded.zuzug, rolle = excluded.rolle, mehrfach = excluded.mehrfach, bonus = excluded.bonus;
insert into public.eco_jobs (job, res, rate, gebaeude, saison, bau, holz_verbrauch) values
  ('Großbauer', 'nahrung', 0.6, 'bauernhof', 'feld', 0.3, 0),
  ('Fischerin', 'nahrung', 0.6, 'fischerhuette', 'jagd', 0.15, 0),
  ('Gärtnerin', 'nahrung', 0.55, 'gemuesegarten', 'feld', 0.15, 0),
  ('Obstbauer', 'nahrung', 0.5, 'obstgarten', 'feld', 0.15, 0),
  ('Geflügelmagd', 'nahrung', 0.45, 'huehnerhof', null, 0.15, 0),
  ('Schweinehirt', 'nahrung', 0.55, 'schweinekoben', null, 0.2, 0),
  ('Käserin', 'nahrung', 0.5, 'kaeserei', null, 0.15, 0),
  ('Räucherer', 'nahrung', 0.3, 'raeucherkammer', null, 0.15, 0.05),
  ('Pilzsammlerin', 'nahrung', 0.4, 'pilzkeller', null, 0.15, 0),
  ('Teichwirt', 'nahrung', 0.5, 'fischteich', null, 0.15, 0),
  ('Förster', 'holz', 0.4, 'foersterei', null, 0.4, 0),
  ('Steinbrecher', 'stein', 0.6, 'steinbruch', null, 0.4, 0),
  ('Lehmstecher', 'stein', 0.35, 'lehmgrube', null, 0.3, 0),
  ('Ziegler', 'stein', 0.45, 'ziegelei', null, 0.3, 0.1),
  ('Erzhauer', 'waren', 0.3, 'erzgrube', null, 0.3, 0),
  ('Dachdecker', 'holz', 0.25, 'zimmerei', null, 0.8, 0),
  ('Pechsieder', 'waren', 0.2, 'pechsiederei', null, 0.15, 0.1),
  ('Seiler', 'waren', 0.22, 'seilerei', null, 0.2, 0),
  ('Korbflechterin', 'waren', 0.18, 'korbflechterei', null, 0.15, 0),
  ('Tischler', 'waren', 0.24, 'tischlerei', null, 0.3, 0),
  ('Färberin', 'waren', 0.2, 'faerberei', null, 0.15, 0),
  ('Kürschner', 'waren', 0.24, 'kuerschnerei', null, 0.15, 0),
  ('Glasbläser', 'waren', 0.3, 'glashuette', null, 0.15, 0.2),
  ('Werkzeugmacher', 'waren', 0.18, 'werkzeugmacherei', null, 0.3, 0.1),
  ('Bogner', 'waren', 0.2, 'bognerei', null, 0.15, 0),
  ('Salzsieder', 'waren', 0.22, 'salzsiede', null, 0.15, 0.15),
  ('Plattner', 'waren', 0.22, 'ruestkammer', null, 0.3, 0.1),
  ('Bader', 'stimmung', 0.8, 'badehaus', null, 0.15, 0.1),
  ('Kräutersammlerin', 'stimmung', 0.6, 'kraeutergarten', null, 0.15, 0),
  ('Lehrerin', 'stimmung', 0.6, 'dorfschule', null, 0.1, 0),
  ('Bibliothekarin', 'stimmung', 0.6, 'bibliothek', null, 0.1, 0),
  ('Spielmann', 'stimmung', 1, 'spielmannsbuehne', null, 0.1, 0),
  ('Torwächter', 'schutz', 0.5, 'torhaus', null, 0.3, 0),
  ('Schützin', 'schutz', 0.6, 'schiessplatz', null, 0.3, 0),
  ('Pferdeknecht', 'schutz', 0.4, 'pferdestall', null, 0.4, 0),
  ('Kaufmann', 'waren', 0.35, 'kontor', null, 0.1, 0)
on conflict (job) do update set res = excluded.res, rate = excluded.rate, gebaeude = excluded.gebaeude, saison = excluded.saison, bau = excluded.bau, holz_verbrauch = excluded.holz_verbrauch;
create or replace function public.eco_rates(p_v bigint, p_season text) returns jsonb language plpgsql stable security definer set search_path = public as $function$
declare v villages; e village_eco; n record; j eco_jobs; j2 eco_jobs; pl int; fac numeric; amt numeric;
  ph numeric := 0; ps numeric := 0; pn numeric := 0; pw numeric := 0; bh numeric := 0; bs numeric := 0; bn numeric := 0; bw numeric := 0;
  stim numeric := 0; schutz numeric := 0; bau numeric := 0; cnt int := 0; wohn numeric := 0; gstim numeric := 0; zuz numeric := 0;
  cap jsonb := '{"holz":200,"stein":150,"nahrung":150,"waren":40}'; b eco_buildings; lay record; lv int; k text; val text;
  besetzt text[]; bon jsonb := '{}'; bk text; bvv text; helfer_in text[] := '{}'; helfer jsonb := '[]'::jsonb; hb text; essen numeric; heiz numeric; netto numeric; aus_n numeric := 0; aus_h numeric := 0;
begin
  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;
  -- Boni aller Gebäude (z. B. Försterei +10 % Holz, Zimmerei +10 % Bau, Kornspeicher −5 % Essen)
  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop
    for bk, bvv in select x.key, x.value from eco_buildings bb, jsonb_each_text(bb.bonus) x where bb.id = lay.typ loop
      bon := jsonb_set(bon, array[bk], to_jsonb(coalesce((bon->>bk)::numeric, 0) + bvv::numeric * (1 + 0.25 * (eco_lvl(e.stufen, lay.plot) - 1)) / 100.0));
    end loop;
  end loop;
  bon := jsonb_build_object('holz', least(0.6, coalesce((bon->>'holz')::numeric, 0)), 'stein', least(0.6, coalesce((bon->>'stein')::numeric, 0)),
    'nahrung', least(0.6, coalesce((bon->>'nahrung')::numeric, 0)), 'waren', least(0.6, coalesce((bon->>'waren')::numeric, 0)),
    'bau', least(0.5, coalesce((bon->>'bau')::numeric, 0)), 'essen', least(0.3, coalesce((bon->>'essen')::numeric, 0)), 'heizen', least(0.3, coalesce((bon->>'heizen')::numeric, 0)));
  -- Werkstätten, in denen schon jemand mit dem passenden Beruf arbeitet
  select coalesce(array_agg(distinct j3.gebaeude), '{}') into besetzt from npcs n3 join eco_jobs j3 on j3.job = n3.job
    where n3.village_id = p_v and n3.tot_at is null and layout_plot(v.layout, j3.gebaeude) is not null;
  for n in select id, job, name from npcs where village_id = p_v loop
    cnt := cnt + 1; ph := ph + 0.02; pn := pn + 0.08; pw := pw - 0.006;
    select * into j from eco_jobs where job = n.job;
    if j.job is null then pn := pn + 0.15; ph := ph + 0.05; bau := bau + 0.15; continue; end if;
    pl := layout_plot(v.layout, j.gebaeude);
    -- Wer keinen eigenen Arbeitsplatz hat, hilft in einer Grundwerkstatt aus, in der noch niemand arbeitet
    if pl is null and j.gebaeude is not null then
      select bb into hb from unnest(array['holzfaeller', 'feld', 'jagdhuette', 'steinmetz']) with ordinality u(bb, ord)
        where layout_plot(v.layout, bb) is not null and not bb = any(besetzt) and not bb = any(helfer_in) order by ord limit 1;
      if hb is not null then
        select * into j2 from eco_jobs ej where ej.gebaeude = hb and ej.bau < 0.5 order by ej.rate desc limit 1;
        if j2.job is null then select * into j2 from eco_jobs ej where ej.gebaeude = hb order by ej.rate desc limit 1; end if;
        helfer_in := helfer_in || hb; helfer := helfer || jsonb_build_object('name', n.name, 'beruf', n.job, 'hilft', (select name from eco_buildings where id = hb));
        amt := j2.rate * 0.75 * eco_sfak(j2.saison, p_season) * (1 + coalesce((bon->>j2.res)::numeric, 0));
        if j2.res = 'holz' then ph := ph + amt; elsif j2.res = 'stein' then ps := ps + amt; elsif j2.res = 'nahrung' then pn := pn + amt; elsif j2.res = 'waren' then pw := pw + amt; end if;
        ph := ph - j.holz_verbrauch; bau := bau + j.bau;
        continue;
      end if;
    end if;
    fac := case when j.gebaeude is null then 0.8 when pl is null then 0.5 else 1 + 0.15 * (eco_lvl(e.stufen, pl) - 1) end;
    amt := j.rate * fac * eco_sfak(j.saison, p_season) * (1 + coalesce((bon->>j.res)::numeric, 0));
    if j.res = 'holz' then if j.bau >= 0.5 then bh := bh + amt; else ph := ph + amt; end if;
    elsif j.res = 'stein' then if j.bau >= 0.5 then bs := bs + amt; else ps := ps + amt; end if;
    elsif j.res = 'nahrung' then if j.bau >= 0.5 then bn := bn + amt; else pn := pn + amt; end if;
    elsif j.res = 'waren' then if j.bau >= 0.5 then bw := bw + amt; else pw := pw + amt; end if;
    elsif j.res = 'stimmung' then stim := stim + 3 * j.rate * fac;
    elsif j.res = 'schutz' then schutz := schutz + 3 * j.rate * fac; end if;
    ph := ph - j.holz_verbrauch; bau := bau + j.bau;
  end loop;
  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop
    select * into b from eco_buildings where id = lay.typ; continue when b.id is null;
    lv := eco_lvl(e.stufen, lay.plot);
    wohn := wohn + floor(b.wohnraum * (1 + 0.34 * (lv - 1)));
    gstim := gstim + b.stimmung * (1 + 0.1 * (lv - 1)); schutz := schutz + b.schutz * (1 + 0.1 * (lv - 1)); zuz := zuz + b.zuzug;
    for k, val in select * from jsonb_each_text(b.lager) loop cap := jsonb_set(cap, array[k], to_jsonb((cap->>k)::numeric + val::numeric * lv)); end loop;
  end loop;
  -- Grundversorgung: Reicht Essen oder Brennholz nicht, packen alle mit an (Beeren, Fallen, Eisfischen, Reisig).
  -- Das deckt die Lücke grob, aber nicht unbegrenzt – und es bremst Bau und Handwerk etwas.
  bau := bau * (1 + (bon->>'bau')::numeric);
  essen := cnt * 0.3 * (1 - (bon->>'essen')::numeric); heiz := cnt * case p_season when 'winter' then 0.03 when 'sommer' then 0 else 0.015 end * (1 - (bon->>'heizen')::numeric);
  netto := pn + bn - essen;
  if netto < 0 then
    aus_n := least(-netto * 1.05, cnt * 0.12);
    pn := pn + aus_n; pw := pw - aus_n * 0.15; bau := bau * (1 - least(0.35, aus_n / greatest(0.1, essen)));
  end if;
  netto := ph + bh * 0.5 - heiz;
  if netto < 0 then aus_h := least(-netto * 1.1, cnt * 0.05); ph := ph + aus_h; end if;
  return jsonb_build_object('p', jsonb_build_object('holz', ph, 'stein', ps, 'nahrung', pn, 'waren', pw), 'b', jsonb_build_object('holz', bh, 'stein', bs, 'nahrung', bn, 'waren', bw),
    'essen', essen, 'heizen', heiz, 'bau', bau, 'bewohner', cnt, 'wohnraum', wohn, 'cap', cap, 'stim_jobs', least(20, stim), 'stim_geb', least(20, gstim * 3), 'schutz', schutz, 'zuzug', zuz, 'season', p_season,
    'bonus', bon, 'aushilfe', jsonb_build_object('nahrung', round(aus_n, 3), 'holz', round(aus_h, 3)), 'helfer', helfer);
end;
$function$;

create or replace function public.dv_wirkung(b eco_buildings) returns text language sql stable security definer set search_path = public as $function$
  select concat_ws(' · ',
    case when b.wohnraum > 0 then '+' || b.wohnraum || ' Wohnraum' end,
    case when b.rolle in ('nahrung', 'holz', 'stein', 'waren') and exists (select 1 from eco_jobs j where j.gebaeude = b.id) then
      case b.rolle when 'nahrung' then 'mehr Nahrung' when 'holz' then 'mehr Holz' when 'stein' then 'mehr Stein' else 'mehr Waren' end end,
    case when b.lager <> '{}'::jsonb then 'Lager +' || (select string_agg(v || ' ' || eco_res_name(k), ', ') from jsonb_each_text(b.lager) x(k, v)) end,
    case when b.schutz > 0 then 'Schutz +' || b.schutz end,
    case when b.stimmung > 0 then 'Stimmung +' || b.stimmung when b.stimmung < 0 then 'Stimmung ' || b.stimmung end,
    case when b.zuzug > 0 then 'lockt Leute an' end,
    (select string_agg(case k when 'holz' then '+' || v || ' % Holz' when 'stein' then '+' || v || ' % Stein' when 'nahrung' then '+' || v || ' % Nahrung'
       when 'waren' then '+' || v || ' % Waren' when 'bau' then 'baut ' || v || ' % schneller' when 'essen' then v || ' % weniger Essen nötig' when 'heizen' then v || ' % weniger Brennholz' end, ', ')
     from jsonb_each_text(b.bonus) x(k, v)),
    (select 'Arbeitsplatz für ' || string_agg(j.job, ', ') from eco_jobs j where j.gebaeude = b.id));
$function$;
