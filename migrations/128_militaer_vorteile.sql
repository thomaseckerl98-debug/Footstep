-- 128: Militärgebäude im Krieg (erzeugt von tools/m128.py)

-- Spielerdörfer einer Seite: der Ort selbst (Angreifer-/Verteidigerdorf) und die Heimatdörfer der Spieler, die dort kämpfen
create or replace function public.sch_seite_doerfer(p_id bigint, p_seite text) returns bigint[] language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(distinct v) filter (where v is not null), '{}') from (
    select (select village_id from welt_orte where id = case when p_seite = 'A' then s.a_ort else s.v_ort end) v from schlachten s where s.id = p_id
    union all
    select mein_dorf(t.player_id) from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
     where t.schlacht_id = p_id and t.seite = p_seite and t.typ = 'spieler' and t.player_id is not null and t.abgezogen is null and t.modus <> 'geheim'
       and (s.status not in ('kampf', 'vorbei') or t.kampf_mod is not null)) q $$;

-- Höchste Stufe eines Gebäudes in einer Reihe von Dörfern (0 = keins)
create or replace function public.doerfer_gebaeude_stufe(p_v bigint[], p_typ text) returns integer language sql stable security definer set search_path = public as $$
  select coalesce(max(eco_lvl(e.stufen, layout_plot(v.layout, p_typ))), 0)::int
    from villages v left join village_eco e on e.village_id = v.id
   where v.id = any(p_v) and layout_plot(v.layout, p_typ) is not null $$;

-- Vorteile durch Militärgebäude für eine Seite (pp immer positiv = gut für diese Seite)
create or replace function public.sch_militaer(p_id bigint, p_seite text) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare s schlachten; vs bigint[]; f jsonb := '[]'; sum_pp numeric := 0; cap numeric; l int; x jsonb; verteidigt boolean;
begin
  select * into s from schlachten where id = p_id;
  if s.id is null or s.art = 'zweikampf' then return f; end if;
  vs := sch_seite_doerfer(p_id, p_seite);
  if coalesce(array_length(vs, 1), 0) = 0 then return f; end if;
  verteidigt := s.art = 'belagerung' and p_seite = 'V';
  l := doerfer_gebaeude_stufe(vs, 'kaserne');      if l > 0 then f := f || jsonb_build_object('text', 'Gedrillte Kämpfer aus der Kaserne', 'pp', least(5, 2 + l)); end if;
  l := doerfer_gebaeude_stufe(vs, 'ruestkammer');  if l > 0 then f := f || jsonb_build_object('text', 'Gut gerüstet aus der Rüstkammer', 'pp', least(4, 1 + l)); end if;
  l := doerfer_gebaeude_stufe(vs, 'schiessplatz'); if l > 0 then f := f || jsonb_build_object('text', case when verteidigt then 'Geübte Schützen auf den Mauern' else 'Geübte Schützen vom Schießplatz' end, 'pp', least(4, case when verteidigt then 2 else 1 end + l)); end if;
  l := doerfer_gebaeude_stufe(vs, 'turnierplatz'); if l > 0 then f := f || jsonb_build_object('text', 'Kampferprobte Recken vom Turnierplatz', 'pp', least(3, 1 + l)); end if;
  if verteidigt then
    vs := array[(select village_id from welt_orte where id = s.v_ort)];   -- Befestigungen zählen nur im belagerten Dorf selbst
    l := doerfer_gebaeude_stufe(vs, 'torhaus');     if l > 0 then f := f || jsonb_build_object('text', case when s.geraet is not null then 'Torhaus (der Rammbock setzt ihm zu)' else 'Ein festes Torhaus' end, 'pp', case when s.geraet is not null then 1 else least(4, 2 + l) end); end if;
    l := doerfer_gebaeude_stufe(vs, 'steinturm');   if l > 0 then f := f || jsonb_build_object('text', 'Steinturm mit weitem Schussfeld', 'pp', least(3, 1 + l)); end if;
    l := doerfer_gebaeude_stufe(vs, 'wassergraben'); if l > 0 then f := f || jsonb_build_object('text', 'Wassergraben vor den Mauern', 'pp', least(4, 2 + l)); end if;
  end if;
  -- Deckel: Angriff höchstens 10, Verteidigung einer Belagerung höchstens 14 Punkte
  cap := case when verteidigt then 14 else 10 end;
  for x in select * from jsonb_array_elements(f) loop sum_pp := sum_pp + (x->>'pp')::numeric; end loop;
  if sum_pp > cap then
    f := (select jsonb_agg(jsonb_set(e, '{pp}', to_jsonb(round((e->>'pp')::numeric * cap / sum_pp, 1)))) from jsonb_array_elements(f) e);
  end if;
  return f;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$  -- Militärgebäude beider Seiten
  f := f || coalesce((select jsonb_agg(jsonb_build_object('text', e->>'text', 'pp', (e->>'pp')::numeric)) from jsonb_array_elements(sch_militaer(p_id, 'V')) e), '[]'::jsonb)
         || coalesce((select jsonb_agg(jsonb_build_object('text', (e->>'text') || ' – beim Gegner', 'pp', -(e->>'pp')::numeric)) from jsonb_array_elements(sch_militaer(p_id, 'A')) e), '[]'::jsonb);
  -- Rammbock und Belagerungsgerät (nur bei Belagerungen)$n0$ in d) = 0 then
    if position($o0$  -- Rammbock und Belagerungsgerät (nur bei Belagerungen)$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Rammbock und Belagerungsgerät (nur bei Belagerungen)$o0$, $n0$  -- Militärgebäude beider Seiten
  f := f || coalesce((select jsonb_agg(jsonb_build_object('text', e->>'text', 'pp', (e->>'pp')::numeric)) from jsonb_array_elements(sch_militaer(p_id, 'V')) e), '[]'::jsonb)
         || coalesce((select jsonb_agg(jsonb_build_object('text', (e->>'text') || ' – beim Gegner', 'pp', -(e->>'pp')::numeric)) from jsonb_array_elements(sch_militaer(p_id, 'A')) e), '[]'::jsonb);
  -- Rammbock und Belagerungsgerät (nur bei Belagerungen)$n0$);
  end if;
  execute d;
end $p$;
