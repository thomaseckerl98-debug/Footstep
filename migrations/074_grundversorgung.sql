-- 074: Grundversorgung (erzeugt von tools/m074.py)

create or replace function public.eco_rates(p_v bigint, p_season text) returns jsonb language plpgsql stable security definer set search_path = public as $function$
declare v villages; e village_eco; n record; j eco_jobs; j2 eco_jobs; pl int; fac numeric; amt numeric;
  ph numeric := 0; ps numeric := 0; pn numeric := 0; pw numeric := 0; bh numeric := 0; bs numeric := 0; bn numeric := 0; bw numeric := 0;
  stim numeric := 0; schutz numeric := 0; bau numeric := 0; cnt int := 0; wohn numeric := 0; gstim numeric := 0; zuz numeric := 0;
  cap jsonb := '{"holz":200,"stein":150,"nahrung":150,"waren":40}'; b eco_buildings; lay record; lv int; k text; val text;
  besetzt text[]; helfer_in text[] := '{}'; helfer jsonb := '[]'::jsonb; hb text; essen numeric; heiz numeric; netto numeric; aus_n numeric := 0; aus_h numeric := 0;
begin
  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;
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
        amt := j2.rate * 0.75 * eco_sfak(j2.saison, p_season);
        if j2.res = 'holz' then ph := ph + amt; elsif j2.res = 'stein' then ps := ps + amt; elsif j2.res = 'nahrung' then pn := pn + amt; elsif j2.res = 'waren' then pw := pw + amt; end if;
        ph := ph - j.holz_verbrauch; bau := bau + j.bau;
        continue;
      end if;
    end if;
    fac := case when j.gebaeude is null then 0.8 when pl is null then 0.5 else 1 + 0.15 * (eco_lvl(e.stufen, pl) - 1) end;
    amt := j.rate * fac * eco_sfak(j.saison, p_season);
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
  essen := cnt * 0.3; heiz := cnt * case p_season when 'winter' then 0.03 when 'sommer' then 0 else 0.015 end;
  netto := pn + bn - essen;
  if netto < 0 then
    aus_n := least(-netto * 1.05, cnt * 0.12);
    pn := pn + aus_n; pw := pw - aus_n * 0.15; bau := bau * (1 - least(0.35, aus_n / greatest(0.1, essen)));
  end if;
  netto := ph + bh * 0.5 - heiz;
  if netto < 0 then aus_h := least(-netto * 1.1, cnt * 0.05); ph := ph + aus_h; end if;
  return jsonb_build_object('p', jsonb_build_object('holz', ph, 'stein', ps, 'nahrung', pn, 'waren', pw), 'b', jsonb_build_object('holz', bh, 'stein', bs, 'nahrung', bn, 'waren', bw),
    'essen', essen, 'heizen', heiz, 'bau', bau, 'bewohner', cnt, 'wohnraum', wohn, 'cap', cap, 'stim_jobs', least(20, stim), 'stim_geb', least(20, gstim * 3), 'schutz', schutz, 'zuzug', zuz, 'season', p_season,
    'aushilfe', jsonb_build_object('nahrung', round(aus_n, 3), 'holz', round(aus_h, 3)), 'helfer', helfer);
end;
$function$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer)'::regprocedure);
  if position($n0$netto_n numeric := (r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - essen - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0);$n0$ in d) = 0 then
    if position($o0$netto_n numeric := (r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - essen;$o0$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$netto_n numeric := (r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - essen;$o0$, $n0$netto_n numeric := (r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - essen - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$'bewohner', (e.rates->>'bewohner')::int, 'wohnraum', (e.rates->>'wohnraum')::int,
    'jahreszeit', e.rates->>'season', 'aushilfe', e.rates->'aushilfe', 'helfer', e.rates->'helfer',
    'essen_tag', round((e.rates->>'essen')::numeric * 24), 'heizen_tag', round((e.rates->>'heizen')::numeric * 24, 1),
    'eigene', (select json_build_object('name', a.name, 'bis', b.bis, 'ertrag', (select jsonb_object_agg(k, round(v::numeric * extract(epoch from (b.bis - b.start)) / 3600 * (1 + 0.15 * fert_bonus(uid, a.fert[1])))) from jsonb_each_text(a.ertrag) x(k, v) where k in ('holz', 'stein', 'nahrung', 'waren')))
               from beschaeftigung b join beschaeftigung_arten a on a.id = b.art where b.player_id = uid and b.ende_at is null));$n0$ in d) = 0 then
    if position($o0$'bewohner', (e.rates->>'bewohner')::int, 'wohnraum', (e.rates->>'wohnraum')::int);$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'bewohner', (e.rates->>'bewohner')::int, 'wohnraum', (e.rates->>'wohnraum')::int);$o0$, $n0$'bewohner', (e.rates->>'bewohner')::int, 'wohnraum', (e.rates->>'wohnraum')::int,
    'jahreszeit', e.rates->>'season', 'aushilfe', e.rates->'aushilfe', 'helfer', e.rates->'helfer',
    'essen_tag', round((e.rates->>'essen')::numeric * 24), 'heizen_tag', round((e.rates->>'heizen')::numeric * 24, 1),
    'eigene', (select json_build_object('name', a.name, 'bis', b.bis, 'ertrag', (select jsonb_object_agg(k, round(v::numeric * extract(epoch from (b.bis - b.start)) / 3600 * (1 + 0.15 * fert_bonus(uid, a.fert[1])))) from jsonb_each_text(a.ertrag) x(k, v) where k in ('holz', 'stein', 'nahrung', 'waren')))
               from beschaeftigung b join beschaeftigung_arten a on a.id = b.art where b.player_id = uid and b.ende_at is null));$n0$);
  end if;
  execute d;
end $p$;
