-- Äcker am Dorfrand statt Feld auf einem Bauplatz
insert into public.eco_plots (id, size, ab_stufe) values (92, 'L', 0) on conflict (id) do nothing;
update public.eco_buildings set mehrfach = false where id = 'feld';
update public.eco_bauplan set grund = case stufe when 2 then 'Ein zweiter Acker am Dorfrand ernährt mehr Leute.' when 3 then 'Noch ein Acker draußen am Rand: mehr Ernte für mehr Leute.' else 'Ein weiterer Acker füllt die Speicher für ein großes Dorf.' end where gebaeude = 'feld' and stufe > 1;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer)'::regprocedure);
  if position($n0$o->>'gebaeude' not in ('palisade', 'steinmauer', 'feld');$n0$ in d) = 0 then
    if position($o0$o->>'gebaeude' not in ('palisade', 'steinmauer');$o0$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$o->>'gebaeude' not in ('palisade', 'steinmauer');$o0$, $n0$o->>'gebaeude' not in ('palisade', 'steinmauer', 'feld');$n0$);
  end if;
  if position($n1$if b.id = 'feld' then plot := 92;  -- Äcker liegen am Dorfrand, nicht auf einem Bauplatz
      elsif b.id in ('palisade', 'steinmauer') then$n1$ in d) = 0 then
    if position($o1$if b.id in ('palisade', 'steinmauer') then$o1$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$if b.id in ('palisade', 'steinmauer') then$o1$, $n1$if b.id = 'feld' then plot := 92;  -- Äcker liegen am Dorfrand, nicht auf einem Bauplatz
      elsif b.id in ('palisade', 'steinmauer') then$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_layout_speichern(jsonb)'::regprocedure);
  if position($n0$    if x->>0 in ('palisade', 'steinmauer', 'feld') then
      if not cur @> jsonb_build_array(x) then raise exception 'Mauern und Äcker lassen sich nicht umstellen.'; end if;$n0$ in d) = 0 then
    if position($o0$    if x->>0 in ('palisade', 'steinmauer') then
      if not cur @> jsonb_build_array(x) then raise exception 'Die Mauer lässt sich nicht umstellen.'; end if;$o0$ in d) = 0 then raise exception 'Patch dorf_layout_speichern(jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if x->>0 in ('palisade', 'steinmauer') then
      if not cur @> jsonb_build_array(x) then raise exception 'Die Mauer lässt sich nicht umstellen.'; end if;$o0$, $n0$    if x->>0 in ('palisade', 'steinmauer', 'feld') then
      if not cur @> jsonb_build_array(x) then raise exception 'Mauern und Äcker lassen sich nicht umstellen.'; end if;$n0$);
  end if;
  if position($n1$  -- Die Ausbaustufe zieht mit dem Gebäude um
  update village_eco ve set stufen = (ve.stufen - array(select jsonb_object_keys(m)) - array(select value from jsonb_each_text(m)))
      || coalesce((select jsonb_object_agg(w.value, ve.stufen->w.key) from jsonb_each_text(m) w where ve.stufen ? w.key), '{}'::jsonb) where ve.village_id = vid;
  update villages set layout = p_layout where id = vid;$n1$ in d) = 0 then
    if position($o1$  update villages set layout = p_layout where id = vid;$o1$ in d) = 0 then raise exception 'Patch dorf_layout_speichern(jsonb): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  update villages set layout = p_layout where id = vid;$o1$, $n1$  -- Die Ausbaustufe zieht mit dem Gebäude um
  update village_eco ve set stufen = (ve.stufen - array(select jsonb_object_keys(m)) - array(select value from jsonb_each_text(m)))
      || coalesce((select jsonb_object_agg(w.value, ve.stufen->w.key) from jsonb_each_text(m) w where ve.stufen ? w.key), '{}'::jsonb) where ve.village_id = vid;
  update villages set layout = p_layout where id = vid;$n1$);
  end if;
  execute d;
end $p$;

do $m$ declare f record; d text; n int := 0; begin
  for f in select oid, proname from pg_proc where pronamespace = 'public'::regnamespace and proname in ('eco_on_village', 'dorf_anlegen') loop
    d := pg_get_functiondef(f.oid); if position('["feld",92]' in d) > 0 then n := n + 1; continue; end if;
    if position('["feld",13]' in d) = 0 then raise exception 'Startfeld fehlt in %', f.proname; end if;
    execute replace(d, '["feld",13]', '["feld",92]'); n := n + 1;
  end loop; if n < 2 then raise exception 'nur % Startfunktionen', n; end if;
end $m$;
-- Bestehende Dörfer: Feld auf die Flur, mit der höchsten je erreichten Stufe (beim Umstellen gingen Stufen verloren)
do $m$ declare v record; alt int; st int; b eco_buildings; begin
  select * into b from eco_buildings where id = 'feld';
  for v in select vi.id, vi.layout, ve.stufen from villages vi join village_eco ve on ve.village_id = vi.id where vi.layout @> '[["feld"]]' or exists (select 1 from jsonb_array_elements(vi.layout) q(e) where q.e->>0 = 'feld') loop
    alt := layout_plot(v.layout, 'feld'); continue when alt = 92;
    st := greatest(eco_lvl(v.stufen, alt), coalesce((select max(p.stufe) from village_projects p where p.village_id = v.id and p.gebaeude = 'feld' and p.status = 'fertig'), 1));
    update villages set layout = (select jsonb_agg(case when q.e->>0 = 'feld' then '["feld",92]'::jsonb else q.e end order by q.o) from jsonb_array_elements(v.layout) with ordinality q(e, o)) where id = v.id;
    update village_eco set stufen = (stufen - alt::text - case when exists (select 1 from jsonb_array_elements(v.layout) q(e) where q.e->>1 = '13' and q.e->>0 <> 'feld') then '' else '13' end) || case when st > 1 then jsonb_build_object('92', st) else '{}'::jsonb end where village_id = v.id;
    update village_projects set plot = 92, stufe = st + 1, kosten = eco_kosten(b, st + 1), arbeit_soll = ceil(b.arbeit * power(1.5, st)) where village_id = v.id and gebaeude = 'feld' and art = 'ausbau' and status = 'geplant';
    update village_projects set plot = 92 where village_id = v.id and gebaeude = 'feld' and status = 'im_bau';
    update village_extras set plot_id = 92 where village_id = v.id and gebaeude = 'feld';
  end loop;
  -- Tannhöhe: Das ausgebaute Langhaus hat beim Umstellen seine Stufe 2 verloren
  update village_eco ve set stufen = ve.stufen || '{"28": 2}' from villages vi where vi.id = ve.village_id and vi.id = 2 and vi.layout @> '[["langhaus", 28]]' and eco_lvl(ve.stufen, 28) < 2;
end $m$;