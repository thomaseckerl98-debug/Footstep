
-- Kleine Grundversorgung: fällt in einem Spielerdorf ein Gut unter 10, kommt jede Stunde 1 dazu (Sammler, Tausch, Nachbarn)
create or replace function public.dorf_notversorgung() returns int language plpgsql security definer set search_path = public as $$
declare v record; k text; d jsonb; n int := 0;
begin
  for v in select e.village_id, e.res from village_eco e where exists (select 1 from dorf_spieler(e.village_id)) loop
    d := '{}'::jsonb;
    foreach k in array array['holz', 'stein', 'waren', 'nahrung'] loop
      if coalesce((v.res->>k)::numeric, 0) < 10 then d := d || jsonb_build_object(k, 1); end if;
    end loop;
    if d <> '{}'::jsonb then perform eco_add(v.village_id, d); n := n + 1; end if;
  end loop;
  return n;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$select wo.id, wo.name, wo.x, wo.y into ra from welt_orte wo where wo.reich = f.a and wo.art in ('burg', 'stadt') order by random() limit 1;$n0$ in d) = 0 then
    if position($o0$select o.id, o.name, o.x, o.y into ra from welt_orte o where o.reich = f.a and o.art in ('burg', 'stadt') order by random() limit 1;$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select o.id, o.name, o.x, o.y into ra from welt_orte o where o.reich = f.a and o.art in ('burg', 'stadt') order by random() limit 1;$o0$, $n0$select wo.id, wo.name, wo.x, wo.y into ra from welt_orte wo where wo.reich = f.a and wo.art in ('burg', 'stadt') order by random() limit 1;$n0$);
  end if;
  if position($n1$select wo.id, wo.name, wo.x, wo.y into rb from welt_orte wo where wo.reich = f.b and wo.art in ('burg', 'stadt') order by sqrt(power(wo.x - coalesce(ra.x, 0), 2) + power(wo.y - coalesce(ra.y, 0), 2)) limit 1;$n1$ in d) = 0 then
    if position($o1$select o.id, o.name, o.x, o.y into rb from welt_orte o where o.reich = f.b and o.art in ('burg', 'stadt') order by sqrt(power(o.x - coalesce(ra.x, 0), 2) + power(o.y - coalesce(ra.y, 0), 2)) limit 1;$o1$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$select o.id, o.name, o.x, o.y into rb from welt_orte o where o.reich = f.b and o.art in ('burg', 'stadt') order by sqrt(power(o.x - coalesce(ra.x, 0), 2) + power(o.y - coalesce(ra.y, 0), 2)) limit 1;$o1$, $n1$select wo.id, wo.name, wo.x, wo.y into rb from welt_orte wo where wo.reich = f.b and wo.art in ('burg', 'stadt') order by sqrt(power(wo.x - coalesce(ra.x, 0), 2) + power(wo.y - coalesce(ra.y, 0), 2)) limit 1;$n1$);
  end if;
  if position($n2$begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;
  begin perform dorf_notversorgung(); exception when others then perform tick_fehler_merken('dorf_notversorgung', sqlerrm); end;$n2$ in d) = 0 then
    if position($o2$begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;$o2$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;$o2$, $n2$begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;
  begin perform dorf_notversorgung(); exception when others then perform tick_fehler_merken('dorf_notversorgung', sqlerrm); end;$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladung_tick()'::regprocedure);
  if position($n0$if (ab->>'summe')::numeric + wurf >= 25 and (select count(*) from welt_orte x where x.reich = e.reich) >= 10 and random() < 0.5 then
      update reich_einladung set status = 'abgelehnt', nochmal_ab = now() + interval '2 days', ergebnis = jsonb_build_object('summe', ab->'summe', 'wurf', wurf, 'zu_gross', true) where id = e.id;
      perform reich_einladung_log(e.id, 'Der Rat von ' || o.name || ' zögert: Das Reich ist schon groß, und große Reiche fragen viel.');
      perform hinweis_neu(e.von, 'info', o.name || ' zögert', 'Der Rat von ' || o.name || ' war beinahe überzeugt. Aber dein Reich ist schon groß, und man fürchtet, darin unterzugehen. Frag frühestens in zwei Tagen wieder.', jsonb_build_object('reich_einladung', e.id));
    elsif (ab->>'summe')::numeric + wurf >= 25 then$n0$ in d) = 0 then
    if position($o0$if (ab->>'summe')::numeric + wurf >= 25 then$o0$ in d) = 0 then raise exception 'Patch reich_einladung_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if (ab->>'summe')::numeric + wurf >= 25 then$o0$, $n0$if (ab->>'summe')::numeric + wurf >= 25 and (select count(*) from welt_orte x where x.reich = e.reich) >= 10 and random() < 0.5 then
      update reich_einladung set status = 'abgelehnt', nochmal_ab = now() + interval '2 days', ergebnis = jsonb_build_object('summe', ab->'summe', 'wurf', wurf, 'zu_gross', true) where id = e.id;
      perform reich_einladung_log(e.id, 'Der Rat von ' || o.name || ' zögert: Das Reich ist schon groß, und große Reiche fragen viel.');
      perform hinweis_neu(e.von, 'info', o.name || ' zögert', 'Der Rat von ' || o.name || ' war beinahe überzeugt. Aber dein Reich ist schon groß, und man fürchtet, darin unterzugehen. Frag frühestens in zwei Tagen wieder.', jsonb_build_object('reich_einladung', e.id));
    elsif (ab->>'summe')::numeric + wurf >= 25 then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_tick()'::regprocedure);
  if position($n0$elsif random() < 0.002 * dt then
      wl := wl + 2; perform welt_ereignis(o.id, 'fest',$n0$ in d) = 0 then
    if position($o0$elsif random() < 0.004 * dt then
      wl := wl + 2; perform welt_ereignis(o.id, 'fest',$o0$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$elsif random() < 0.004 * dt then
      wl := wl + 2; perform welt_ereignis(o.id, 'fest',$o0$, $n0$elsif random() < 0.002 * dt then
      wl := wl + 2; perform welt_ereignis(o.id, 'fest',$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ki_doerfer_leben()'::regprocedure);
  if position($n0$case when v->>'art' = 'palisade' then 'mauer' when random() < 0.5 then 'bau' else 'fest' end$n0$ in d) = 0 then
    if position($o0$case when v->>'art' = 'palisade' then 'mauer' else 'fest' end$o0$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$case when v->>'art' = 'palisade' then 'mauer' else 'fest' end$o0$, $n0$case when v->>'art' = 'palisade' then 'mauer' when random() < 0.5 then 'bau' else 'fest' end$n0$);
  end if;
  execute d;
end $p$;
