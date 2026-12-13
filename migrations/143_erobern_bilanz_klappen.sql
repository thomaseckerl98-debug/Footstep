-- 143: Erobern ohne Feindschaft, Rohstoff-Bilanz, Klappzustand (erzeugt von tools/m143.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.erobern_info(text)'::regprocedure);
  if position($n0$jsonb_build_object('text', case when im_krieg then 'Kriegsgegner: ' || krieg_reich_name(o.reich) || ' liegt mit deinem Reich im Krieg' when st <= -4 then 'Feindschaft: ' || dipl_name(st, true) || ' – ein Feldzug gilt als gerecht' else 'Ohne echte Feindschaft (' || dipl_name(st, true) || '): erlaubt, aber dein Ansehen sinkt deutlich und die Nachbarn nehmen es übel' end, 'ok', true, 'warn', not im_krieg and st > -4),$n0$ in d) = 0 then
    if position($o0$jsonb_build_object('text', case when im_krieg then 'Kriegsgegner: ' || krieg_reich_name(o.reich) || ' liegt mit deinem Reich im Krieg' else 'Feindschaft: ' || dipl_name(st, true) || ' (' || st || ', nötig ≤ −4)' end, 'ok', im_krieg or st <= -4),$o0$ in d) = 0 then raise exception 'Patch erobern_info(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$jsonb_build_object('text', case when im_krieg then 'Kriegsgegner: ' || krieg_reich_name(o.reich) || ' liegt mit deinem Reich im Krieg' else 'Feindschaft: ' || dipl_name(st, true) || ' (' || st || ', nötig ≤ −4)' end, 'ok', im_krieg or st <= -4),$o0$, $n0$jsonb_build_object('text', case when im_krieg then 'Kriegsgegner: ' || krieg_reich_name(o.reich) || ' liegt mit deinem Reich im Krieg' when st <= -4 then 'Feindschaft: ' || dipl_name(st, true) || ' – ein Feldzug gilt als gerecht' else 'Ohne echte Feindschaft (' || dipl_name(st, true) || '): erlaubt, aber dein Ansehen sinkt deutlich und die Nachbarn nehmen es übel' end, 'ok', true, 'warn', not im_krieg and st > -4),$n0$);
  end if;
  if position($n1$return json_build_object('ungerecht', not im_krieg and st > -4, 'ok', ruhm >= ruhm_bed and kr >= bed$n1$ in d) = 0 then
    if position($o1$return json_build_object('ok', ruhm >= ruhm_bed and (im_krieg or st <= -4) and kr >= bed$o1$ in d) = 0 then raise exception 'Patch erobern_info(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$return json_build_object('ok', ruhm >= ruhm_bed and (im_krieg or st <= -4) and kr >= bed$o1$, $n1$return json_build_object('ungerecht', not im_krieg and st > -4, 'ok', ruhm >= ruhm_bed and kr >= bed$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_erobern_planen(text)'::regprocedure);
  if position($n0$  r := schlacht_angriff_planen(p_ziel); sid := (r->>'id')::bigint;
  -- Eroberung ohne Feindschaft: zusätzlicher Ansehensverlust (der Angriff selbst kostet schon etwas)
  if coalesce((info->>'ungerecht')::boolean, false) then perform ansehen_add(uid, -5, 'Eroberungszug ohne Feindschaft gegen ' || o.name); end if;$n0$ in d) = 0 then
    if position($o0$  r := schlacht_angriff_planen(p_ziel); sid := (r->>'id')::bigint;$o0$ in d) = 0 then raise exception 'Patch schlacht_erobern_planen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  r := schlacht_angriff_planen(p_ziel); sid := (r->>'id')::bigint;$o0$, $n0$  r := schlacht_angriff_planen(p_ziel); sid := (r->>'id')::bigint;
  -- Eroberung ohne Feindschaft: zusätzlicher Ansehensverlust (der Angriff selbst kostet schon etwas)
  if coalesce((info->>'ungerecht')::boolean, false) then perform ansehen_add(uid, -5, 'Eroberungszug ohne Feindschaft gegen ' || o.name); end if;$n0$);
  end if;
  execute d;
end $p$;


-- Abgaben eines Lehens pro Stunde (ohne Seiteneffekte; nebendoerfer_tick bucht sie)
create or replace function public.lehen_abgabe(o welt_orte) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare d jsonb := '{}'; pr jsonb; nb int; wert numeric; e village_eco; k text; c numeric; hh numeric;
begin
  if o.abgaben is null or o.abgaben <= 0 then return d; end if;
  if o.village_id is null then
    pr := handel_profil(o.id); nb := greatest(1, jsonb_array_length(pr->'bietet'));
    wert := least(12, sqrt(greatest(1, coalesce(o.einwohner, 50))) / 4 * o.abgaben / 10.0) * case o.haltung when 'angriffslustig' then 1.3 when 'wehrhaft' then 0.8 else 1 end;
    for k in select jsonb_array_elements_text(pr->'bietet') loop d := d || jsonb_build_object(k, round(wert / nb / handel_wert(k), 2)); end loop;
  else
    select * into e from village_eco where village_id = o.village_id;
    foreach k in array array['nahrung', 'holz', 'stein', 'waren'] loop
      c := greatest(1, coalesce((e.rates->'cap'->>k)::numeric, 1)); hh := coalesce((e.res->>k)::numeric, 0);
      if hh > 0.5 * c then d := d || jsonb_build_object(k, round((hh - 0.5 * c) * o.abgaben / 100.0 * 0.15, 2)); end if;
    end loop;
  end if;
  return d;
end $$;
revoke execute on function public.lehen_abgabe(welt_orte) from public, anon, authenticated;

-- Nahrung pro Stunde unterm Strich: genau wie die Wirtschaft rechnet (Stimmung, Hunger, Rationen)
create or replace function public.eco_nahrung_netto(p_v bigint) returns numeric language sql stable security definer set search_path = public as $$
  select coalesce((trend->>'nahrung')::numeric, 0) from village_eco where village_id = p_v $$;

-- Rohstoffe am Tag nach Quellen
create or replace function public.dorf_bilanz() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); e village_eco; r jsonb; cnt int; f numeric; lf numeric := 0.5; fk text := 'ausgewogen'; meister boolean;
  mult jsonb; bauend boolean; sf numeric; k text; ks text[] := array['holz', 'stein', 'nahrung', 'waren'];
  bew jsonb := '{}'; werk jsonb := '{}'; verb jsonb := '{}'; leh jsonb := '{}'; rei jsonb := '{}'; summe jsonb := '{}'; dorf jsonb := '{}';
  grund numeric; essen numeric; ration boolean; o welt_orte; a jsonb; lehen jsonb := '[]'; rg welt_reiche; rorte text[] := '{}'; v numeric; x numeric;
begin
  if vid is null then return null; end if;
  select * into e from village_eco where village_id = vid; r := e.rates; cnt := coalesce((r->>'bewohner')::int, 0);
  select coalesce(meister_typ = 'spieler', false), coalesce(fokus, 'ausgewogen') into meister, fk from dorf_amt where village_id = vid;
  meister := coalesce(meister, false); if meister then lf := 1; end if; fk := coalesce(fk, 'ausgewogen');
  mult := case when not meister then '{"holz":1,"stein":1,"nahrung":1,"waren":1}'::jsonb
    when fk = 'nahrung' then '{"holz":0.95,"stein":0.95,"nahrung":1.25,"waren":0.95}' when fk = 'baustoffe' then '{"holz":1.2,"stein":1.2,"nahrung":0.97,"waren":0.95}'
    when fk = 'handwerk' then '{"holz":0.97,"stein":0.97,"nahrung":1,"waren":1.3}' else '{"holz":1,"stein":1,"nahrung":1,"waren":1}' end;
  f := (0.7 + 0.6 * coalesce(e.stimmung, 50) / 100) * case when coalesce(e.hunger_h, 0) > 0 then 0.85 else 1 end;
  sf := coalesce(siedlung_f(vid, 'prod'), 1);
  essen := coalesce((r->>'essen')::numeric, 0); ration := coalesce((e.res->>'nahrung')::numeric, 0) < essen * 24;
  foreach k in array ks loop
    grund := case k when 'holz' then 0.02 * cnt when 'nahrung' then 0.08 * cnt when 'waren' then -0.006 * cnt else 0 end;
    x := (grund + coalesce((r->'neben'->>k)::numeric, 0) + coalesce((r->'aushilfe'->>k)::numeric, 0)) * f * (case when k = 'nahrung' then 1 else lf end) * (mult->>k)::numeric * sf;
    bew := bew || jsonb_build_object(k, round(x * 24, 1));
    v := case k when 'nahrung' then essen * case when ration then 0.7 else 1 end when 'holz' then coalesce((r->>'heizen')::numeric, 0) else 0 end;
    verb := verb || jsonb_build_object(k, round(-v * 24, 1));
    dorf := dorf || jsonb_build_object(k, round(coalesce((e.trend->>k)::numeric, 0) * 24, 1));
    werk := werk || jsonb_build_object(k, round((coalesce((e.trend->>k)::numeric, 0) + v - x) * 24, 1));
  end loop;
  -- Lehen (stündlich gebucht)
  for o in select * from welt_orte where herr = uid order by name loop
    a := lehen_abgabe(o);
    lehen := lehen || jsonb_build_object('id', o.id, 'name', o.name, 'abgaben', o.abgaben, 'unruhe', round(coalesce(o.unruhe, 0)),
      'tag', (select coalesce(jsonb_object_agg(key, round(value::numeric * 24, 1)), '{}') from jsonb_each_text(a)), 'summe', o.abgabe_summe);
    for k in select jsonb_object_keys(a) loop leh := leh || jsonb_build_object(k, round(coalesce((leh->>k)::numeric, 0) + (a->>k)::numeric * 24, 1)); end loop;
  end loop;
  -- Reich (einmal am Tag an den Gründer)
  select * into rg from welt_reiche where gruender = uid and aufgeloest is null limit 1;
  if rg.id is not null then
    for o in select * from welt_orte where reich = rg.id and village_id is null and herr is null and art in ('dorf', 'kloster') order by name loop
      rorte := rorte || o.name;
      for k in select jsonb_object_keys(reich_abgabe_von(o)) loop
        rei := rei || jsonb_build_object(k, coalesce((rei->>k)::numeric, 0) + round((reich_abgabe_von(o)->>k)::numeric * (0.5 + o.wohlstand / 100.0)));
      end loop;
    end loop;
  end if;
  foreach k in array ks loop
    summe := summe || jsonb_build_object(k, round((dorf->>k)::numeric + coalesce((leh->>k)::numeric, 0) + coalesce((rei->>k)::numeric, 0), 1));
  end loop;
  return json_build_object(
    'quellen', jsonb_build_array(
      jsonb_build_object('id', 'werk', 'name', 'Gebäude & Berufe', 'text', 'Was die Leute in Werkstätten, auf Feldern und im Wald erarbeiten (nach Werkzeugverschleiß).', 'werte', werk),
      jsonb_build_object('id', 'bew', 'name', 'Bewohner nebenbei', 'text', 'Nebenberufe, Sammeln und Aushelfen aller ' || cnt || ' Bewohner.', 'werte', bew),
      jsonb_build_object('id', 'verb', 'name', 'Essen & Heizen', 'text', case when ration then 'Die Nahrung ist knapp – es wird mit kleineren Rationen gegessen.' else cnt || ' Leute essen und heizen.' end, 'werte', verb),
      jsonb_build_object('id', 'lehen', 'name', 'Lehen', 'text', case when jsonb_array_length(lehen) = 0 then 'Noch keine Nebendörfer.' else 'Abgaben deiner Nebendörfer (stündlich).' end, 'werte', leh),
      jsonb_build_object('id', 'reich', 'name', 'Reich', 'text', case when rg.id is null then 'Du hast kein eigenes Reich gegründet.' when cardinality(rorte) = 0 then 'Noch keine Dörfer im Reich, die Abgaben zahlen.' else 'Tägliche Abgaben aus ' || array_to_string(rorte, ', ') || '.' end, 'werte', rei)),
    'dorf', dorf, 'summe', summe, 'ration', ration, 'lehen', lehen, 'reich', case when rg.id is not null then json_build_object('name', rg.name, 'orte', rorte) end,
    'stimmung', round(coalesce(e.stimmung, 50)), 'bewohner', cnt, 'wohnraum', (r->>'wohnraum')::int, 'schutz', round(coalesce((r->>'schutz')::numeric, 0), 1),
    'staerke', round(coalesce(herr_staerke(uid), 0)), 'fokus', case when meister then fk end,
    'handel', (select count(*) from handelsabkommen h where h.status = 'aktiv' and (h.a_ort = 'v' || vid or h.b_ort = 'v' || vid)));
end $$;
revoke execute on function public.dorf_bilanz() from public, anon;
grant execute on function public.dorf_bilanz() to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.nebendoerfer_tick()'::regprocedure);
  if position($n0$      d := lehen_abgabe(o);
      if o.village_id is not null and d <> '{}' then perform eco_add(o.village_id, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(d))); end if;$n0$ in d) = 0 then
    if position($o0$      if o.village_id is null then
        pr := handel_profil(o.id); nb := greatest(1, jsonb_array_length(pr->'bietet'));
        wert := least(12, sqrt(greatest(1, coalesce(o.einwohner, 50))) / 4 * o.abgaben / 10.0) * case o.haltung when 'angriffslustig' then 1.3 when 'wehrhaft' then 0.8 else 1 end;
        for k in select jsonb_array_elements_text(pr->'bietet') loop d := d || jsonb_build_object(k, round(wert / nb / handel_wert(k), 2)); end loop;
      else
        select * into e from village_eco where village_id = o.village_id;
        foreach k in array array['nahrung', 'holz', 'stein', 'waren'] loop
          c := greatest(1, coalesce((e.rates->'cap'->>k)::numeric, 1)); hh := coalesce((e.res->>k)::numeric, 0);
          if hh > 0.5 * c then d := d || jsonb_build_object(k, round((hh - 0.5 * c) * o.abgaben / 100.0 * 0.15, 2)); end if;
        end loop;
        if d <> '{}' then perform eco_add(o.village_id, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(d))); end if;
      end if;$o0$ in d) = 0 then raise exception 'Patch nebendoerfer_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      if o.village_id is null then
        pr := handel_profil(o.id); nb := greatest(1, jsonb_array_length(pr->'bietet'));
        wert := least(12, sqrt(greatest(1, coalesce(o.einwohner, 50))) / 4 * o.abgaben / 10.0) * case o.haltung when 'angriffslustig' then 1.3 when 'wehrhaft' then 0.8 else 1 end;
        for k in select jsonb_array_elements_text(pr->'bietet') loop d := d || jsonb_build_object(k, round(wert / nb / handel_wert(k), 2)); end loop;
      else
        select * into e from village_eco where village_id = o.village_id;
        foreach k in array array['nahrung', 'holz', 'stein', 'waren'] loop
          c := greatest(1, coalesce((e.rates->'cap'->>k)::numeric, 1)); hh := coalesce((e.res->>k)::numeric, 0);
          if hh > 0.5 * c then d := d || jsonb_build_object(k, round((hh - 0.5 * c) * o.abgaben / 100.0 * 0.15, 2)); end if;
        end loop;
        if d <> '{}' then perform eco_add(o.village_id, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(d))); end if;
      end if;$o0$, $n0$      d := lehen_abgabe(o);
      if o.village_id is not null and d <> '{}' then perform eco_add(o.village_id, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(d))); end if;$n0$);
  end if;
  execute d;
end $p$;


alter table public.profiles add column if not exists ui jsonb not null default '{}';
create or replace function public.ui_zustand() returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce((select ui from profiles where id = auth.uid()), '{}'::jsonb) $$;
-- p_werte: {"schlüssel": true/false, …}; höchstens 400 Einträge, Schlüssel höchstens 120 Zeichen
create or replace function public.ui_klapp_setzen(p_werte jsonb) returns void language plpgsql security definer set search_path = public as $$
declare u jsonb; k text; val jsonb;
begin
  if auth.uid() is null or jsonb_typeof(p_werte) <> 'object' then return; end if;
  select coalesce(ui->'klapp', '{}') into u from profiles where id = auth.uid();
  for k, val in select key, value from jsonb_each(p_werte) loop
    if length(k) <= 120 and jsonb_typeof(val) = 'boolean' then u := u || jsonb_build_object(k, val); end if;
  end loop;
  if (select count(*) from jsonb_object_keys(u)) > 400 then
    u := (select jsonb_object_agg(key, value) from (select key, value from jsonb_each(u) limit 400) q);
  end if;
  update profiles set ui = jsonb_set(coalesce(ui, '{}'), '{klapp}', u) where id = auth.uid();
end $$;
revoke execute on function public.ui_zustand(), public.ui_klapp_setzen(jsonb) from public, anon;
grant execute on function public.ui_zustand(), public.ui_klapp_setzen(jsonb) to authenticated;
