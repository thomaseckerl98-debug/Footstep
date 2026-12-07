-- 090: Klarere Gebäudewirkung, Dorfbilder auf der Karte (erzeugt von tools/m090.py)

create or replace function public.dv_wirkung(b eco_buildings) returns text language sql stable security definer set search_path = public as $$
  select concat_ws(' · ',
    case when b.wohnraum > 0 then '+' || b.wohnraum || ' Wohnraum' end,
    case when b.lager <> '{}'::jsonb then 'Lagerplatz dauerhaft +' || (select string_agg(v || ' ' || eco_res_name(k), ', +' order by k) from jsonb_each_text(b.lager) x(k, v))
      || case when b.max_stufe > 1 then ' (jede Ausbaustufe noch einmal so viel)' else '' end end,
    case when b.rolle in ('nahrung', 'holz', 'stein', 'waren') and exists (select 1 from eco_jobs j where j.gebaeude = b.id) then
      'Produktion: mehr ' || case b.rolle when 'nahrung' then 'Vorräte' when 'holz' then 'Holz' when 'stein' then 'Stein' else 'Waren' end || ' (Arbeitsplatz)' end,
    (select string_agg(case k when 'holz' then 'Produktion +' || v || ' % Holz' when 'stein' then 'Produktion +' || v || ' % Stein' when 'nahrung' then 'Produktion +' || v || ' % Vorräte'
       when 'waren' then 'Produktion +' || v || ' % Waren' when 'bau' then 'baut ' || v || ' % schneller' when 'essen' then v || ' % weniger Essen nötig' when 'heizen' then v || ' % weniger Brennholz' end, ' · ')
     from jsonb_each_text(b.bonus) x(k, v)),
    case when b.schutz > 0 then 'Schutz +' || b.schutz end,
    case when b.stimmung > 0 then 'Stimmung +' || b.stimmung when b.stimmung < 0 then 'Stimmung ' || b.stimmung end,
    case when b.zuzug > 0 then 'lockt Leute an' end,
    (select 'Arbeitsplatz für ' || string_agg(j.job, ', ') from eco_jobs j where j.gebaeude = b.id));
$$;
create or replace function public.dv_wirkung(b eco_buildings, p_stufe int) returns text language sql stable security definer set search_path = public as $$
  select case when coalesce(p_stufe, 1) > 1 then
    replace(replace(dv_wirkung(b), ' (jede Ausbaustufe noch einmal so viel)', ''),
      '+' || b.wohnraum || ' Wohnraum',
      '+' || greatest(0, (floor(b.wohnraum * (1 + 0.75 * (p_stufe - 1))) - floor(b.wohnraum * (1 + 0.75 * (p_stufe - 2))))::int) || ' Wohnraum')
  else dv_wirkung(b) end;
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'gebaeude', (select coalesce(json_agg(e->>0), '[]'::json) from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e),
            'ausbau', (select coalesce(json_agg(json_build_array(e->>0, eco_lvl((select ve.stufen from village_eco ve where ve.village_id = v.id), (e->>1)::int))), '[]'::json) from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e),
            'bewohner', (select (ve.rates->>'bewohner')::int from village_eco ve where ve.village_id = v.id),$n0$ in d) = 0 then
    if position($o0$'gebaeude', (select coalesce(json_agg(e->>0), '[]'::json) from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e),$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'gebaeude', (select coalesce(json_agg(e->>0), '[]'::json) from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e),$o0$, $n0$'gebaeude', (select coalesce(json_agg(e->>0), '[]'::json) from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e),
            'ausbau', (select coalesce(json_agg(json_build_array(e->>0, eco_lvl((select ve.stufen from village_eco ve where ve.village_id = v.id), (e->>1)::int))), '[]'::json) from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e),
            'bewohner', (select (ve.rates->>'bewohner')::int from village_eco ve where ve.village_id = v.id),$n0$);
  end if;
  execute d;
end $p$;
