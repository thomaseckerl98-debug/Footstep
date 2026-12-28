do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_rates(bigint,text)'::regprocedure);
  if position($n0$  cnt := cnt + coalesce((select round(masse)::int from dorf_bevoelkerung where village_id = p_v), 0);
  ph := ph + 0.02 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);
  pn := pn + 0.08 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);
  pw := pw - 0.006 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);
  essen := cnt * 0.3 * (1 - (bon->>'essen')::numeric);$n0$ in d) = 0 then
    if position($o0$  essen := cnt * 0.3 * (1 - (bon->>'essen')::numeric);$o0$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  essen := cnt * 0.3 * (1 - (bon->>'essen')::numeric);$o0$, $n0$  cnt := cnt + coalesce((select round(masse)::int from dorf_bevoelkerung where village_id = p_v), 0);
  ph := ph + 0.02 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);
  pn := pn + 0.08 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);
  pw := pw - 0.006 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);
  essen := cnt * 0.3 * (1 - (bon->>'essen')::numeric);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_zuzug(bigint,timestamptz,bigint)'::regprocedure);
  if position($n0$      insert into dorf_bevoelkerung (village_id, masse) values (p_v, 1)
        on conflict (village_id) do update set masse = dorf_bevoelkerung.masse + 1;
      update village_eco set zuzug_at = p_at where village_id = p_v;
      perform eco_log(p_v, 'zuzug', 'Ein Neuankömmling ist ins Dorf gezogen.', null, p_at);
      return 0;$n0$ in d) = 0 then
    if position($o0$      nid := npc_neu_namenlos(p_v);
      update village_eco set zuzug_at = p_at where village_id = p_v;
      perform eco_log(p_v, 'zuzug', npc_label(nid, true) || ' ist ins Dorf gezogen.', nid, p_at);
      return nid;$o0$ in d) = 0 then raise exception 'Patch eco_zuzug(bigint,timestamptz,bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      nid := npc_neu_namenlos(p_v);
      update village_eco set zuzug_at = p_at where village_id = p_v;
      perform eco_log(p_v, 'zuzug', npc_label(nid, true) || ' ist ins Dorf gezogen.', nid, p_at);
      return nid;$o0$, $n0$      insert into dorf_bevoelkerung (village_id, masse) values (p_v, 1)
        on conflict (village_id) do update set masse = dorf_bevoelkerung.masse + 1;
      update village_eco set zuzug_at = p_at where village_id = p_v;
      perform eco_log(p_v, 'zuzug', 'Ein Neuankömmling ist ins Dorf gezogen.', null, p_at);
      return 0;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_tick(bigint)'::regprocedure);
  if position($n0$      if w.id is null then
        update dorf_bevoelkerung set masse = greatest(0, masse - 1) where village_id = p_v;
        perform eco_log(p_v, 'wegzug', 'Ein Bewohner hat das Dorf vor dem Hunger verlassen.', null, t);
      end if;
      hunger := 0; weg := true;$n0$ in d) = 0 then
    if position($o0$      hunger := 0; weg := true;$o0$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      hunger := 0; weg := true;$o0$, $n0$      if w.id is null then
        update dorf_bevoelkerung set masse = greatest(0, masse - 1) where village_id = p_v;
        perform eco_log(p_v, 'wegzug', 'Ein Bewohner hat das Dorf vor dem Hunger verlassen.', null, t);
      end if;
      hunger := 0; weg := true;$n0$);
  end if;
  execute d;
end $p$;

