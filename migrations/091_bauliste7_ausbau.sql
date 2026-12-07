-- 091: Bauliste 7, alle Ausbauten sichtbar (erzeugt von tools/m091.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bau_anordnen(text,integer)'::regprocedure);
  if position($n0$  if n >= 7 then raise exception 'Auf der Bauliste stehen schon sieben Aufträge. Streich erst einen.'; end if;$n0$ in d) = 0 then
    if position($o0$  if n >= 3 then raise exception 'Auf der Bauliste stehen schon drei Aufträge. Streich erst einen.'; end if;$o0$ in d) = 0 then raise exception 'Patch dorf_bau_anordnen(text,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if n >= 3 then raise exception 'Auf der Bauliste stehen schon drei Aufträge. Streich erst einen.'; end if;$o0$, $n0$  if n >= 7 then raise exception 'Auf der Bauliste stehen schon sieben Aufträge. Streich erst einen.'; end if;$n0$);
  end if;
  if position($n1$c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 150);$n1$ in d) = 0 then
    if position($o1$c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 60);$o1$ in d) = 0 then raise exception 'Patch dorf_bau_anordnen(text,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 60);$o1$, $n1$c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 150);$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer)'::regprocedure);
  if position($n0$    -- jeder mögliche Ausbau wird angeboten; ohne besonderen Anlass einfach als Ausbau
$n0$ in d) = 0 then
    if position($o0$    continue when grund is null and vs is distinct from b.id;
$o0$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    continue when grund is null and vs is distinct from b.id;
$o0$, $n0$    -- jeder mögliche Ausbau wird angeboten; ohne besonderen Anlass einfach als Ausbau
$n0$);
  end if;
  if position($n1$'grund', coalesce(grund, 'Ausbau auf Stufe ' || (lv + 1) || ' – macht das Gebäude stärker.'))$n1$ in d) = 0 then
    if position($o1$'grund', coalesce(grund, 'Ein Vorschlag aus dem Dorf.'))$o1$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'grund', coalesce(grund, 'Ein Vorschlag aus dem Dorf.'))$o1$, $n1$'grund', coalesce(grund, 'Ausbau auf Stufe ' || (lv + 1) || ' – macht das Gebäude stärker.'))$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$  c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 150);$n0$ in d) = 0 then
    if position($o0$  c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 60);$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 60);$o0$, $n0$  c := eco_candidates(vid, e.rates, e.res, e.stimmung, e.hunger_h, 150);$n0$);
  end if;
  if position($n1$              from eco_buildings b where (b.mehrfach or not b.id = any(types)) and not exists (select 1 from jsonb_array_elements(c) x where x->>'gebaeude' = b.id and x->>'art' = 'neu')),
    -- Ausbauten, für die das Lager noch zu klein ist (mit dem, was fehlt)
    'ausbau_gesperrt', (select coalesce(json_agg(json_build_object('name', b.name || ' auf Stufe ' || (lv + 1), 'grund',
                'die Lager sind zu klein dafür (braucht ' || (select string_agg(val || ' ' || eco_res_name(k) || case when val::numeric > coalesce((e.rates->'cap'->>k)::numeric, 9999) then ', Lager fasst ' || (e.rates->'cap'->>k) else '' end, '; ') from jsonb_each_text(eco_kosten(b, lv + 1)) x(k, val)) || ')') order by b.name), '[]'::json)
              from (select (y->>0) typ, eco_lvl(e.stufen, (y->>1)::int) lv from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) y) l join eco_buildings b on b.id = l.typ
              where l.lv < b.max_stufe and exists (select 1 from jsonb_each_text(eco_kosten(b, l.lv + 1)) x(k, val) where val::numeric > coalesce((e.rates->'cap'->>k)::numeric, 9999))),$n1$ in d) = 0 then
    if position($o1$              from eco_buildings b where (b.mehrfach or not b.id = any(types)) and not exists (select 1 from jsonb_array_elements(c) x where x->>'gebaeude' = b.id and x->>'art' = 'neu')),$o1$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$              from eco_buildings b where (b.mehrfach or not b.id = any(types)) and not exists (select 1 from jsonb_array_elements(c) x where x->>'gebaeude' = b.id and x->>'art' = 'neu')),$o1$, $n1$              from eco_buildings b where (b.mehrfach or not b.id = any(types)) and not exists (select 1 from jsonb_array_elements(c) x where x->>'gebaeude' = b.id and x->>'art' = 'neu')),
    -- Ausbauten, für die das Lager noch zu klein ist (mit dem, was fehlt)
    'ausbau_gesperrt', (select coalesce(json_agg(json_build_object('name', b.name || ' auf Stufe ' || (lv + 1), 'grund',
                'die Lager sind zu klein dafür (braucht ' || (select string_agg(val || ' ' || eco_res_name(k) || case when val::numeric > coalesce((e.rates->'cap'->>k)::numeric, 9999) then ', Lager fasst ' || (e.rates->'cap'->>k) else '' end, '; ') from jsonb_each_text(eco_kosten(b, lv + 1)) x(k, val)) || ')') order by b.name), '[]'::json)
              from (select (y->>0) typ, eco_lvl(e.stufen, (y->>1)::int) lv from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) y) l join eco_buildings b on b.id = l.typ
              where l.lv < b.max_stufe and exists (select 1 from jsonb_each_text(eco_kosten(b, l.lv + 1)) x(k, val) where val::numeric > coalesce((e.rates->'cap'->>k)::numeric, 9999))),$n1$);
  end if;
  execute d;
end $p$;
