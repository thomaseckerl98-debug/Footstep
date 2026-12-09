-- 129: Dorfzustand mit aktueller Rechnung (erzeugt von tools/m129.py)

-- Nahrung pro Stunde: Ertrag (Berufe, Nebenher, Aushilfe) minus Essen
create or replace function public.eco_nahrung_netto(p_v bigint) returns numeric language sql stable security definer set search_path = public as $$
  select coalesce((r->'p'->>'nahrung')::numeric, 0) + coalesce((r->'neben'->>'nahrung')::numeric, 0) + coalesce((r->'aushilfe'->>'nahrung')::numeric, 0) - coalesce((r->>'essen')::numeric, 0)
  from (select rates r from village_eco where village_id = p_v) q $$;
create or replace function public.eco_res_name(k text) returns text language sql immutable set search_path = public as $$
  select case k when 'holz' then 'Holz' when 'stein' then 'Stein' when 'nahrung' then 'Nahrung' when 'waren' then 'Werkzeug und Waren' else k end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_ampeln(bigint)'::regprocedure);
  if position($n0$t_n numeric; netto numeric; cap_n numeric; cap_w numeric; wv numeric;$n0$ in d) = 0 then
    if position($o0$t_n numeric;$o0$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$t_n numeric;$o0$, $n0$t_n numeric; netto numeric; cap_n numeric; cap_w numeric; wv numeric;$n0$);
  end if;
  if position($n1$netto := eco_nahrung_netto(p_v); cap_n := greatest(1, coalesce((r->'cap'->>'nahrung')::numeric, 150)); cap_w := greatest(1, coalesce((r->'cap'->>'waren')::numeric, 40)); wv := coalesce((e.res->>'waren')::numeric, 0);
  tage := case when netto >= 0 then 999 else (e.res->>'nahrung')::numeric / greatest(0.01, -netto * 24) end;$n1$ in d) = 0 then
    if position($o1$tage := (e.res->>'nahrung')::numeric / greatest(0.1, essen * 24);$o1$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$tage := (e.res->>'nahrung')::numeric / greatest(0.1, essen * 24);$o1$, $n1$netto := eco_nahrung_netto(p_v); cap_n := greatest(1, coalesce((r->'cap'->>'nahrung')::numeric, 150)); cap_w := greatest(1, coalesce((r->'cap'->>'waren')::numeric, 40)); wv := coalesce((e.res->>'waren')::numeric, 0);
  tage := case when netto >= 0 then 999 else (e.res->>'nahrung')::numeric / greatest(0.01, -netto * 24) end;$n1$);
  end if;
  if position($n2$t_n := netto;$n2$ in d) = 0 then
    if position($o2$t_n := coalesce((e.trend->>'nahrung')::numeric, 0);$o2$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$t_n := coalesce((e.trend->>'nahrung')::numeric, 0);$o2$, $n2$t_n := netto;$n2$);
  end if;
  if position($n3$'menge', case when e.hunger_h > 0 then 'nichts' when (e.res->>'nahrung')::numeric < cap_n * 0.12 then 'wenig' when (e.res->>'nahrung')::numeric < cap_n * 0.5 then 'ausreichend' else 'viel' end, 'ampel', case when e.hunger_h > 0 or tage < 1 then 'rot' when tage < 3 or t_n < -0.15 then 'gelb' else 'gruen' end,$n3$ in d) = 0 then
    if position($o3$'menge', case when e.hunger_h > 0 then 'nichts' when tage < 3 then 'wenig' when tage < 10 then 'ausreichend' else 'viel' end, 'ampel', case when e.hunger_h > 0 or tage < 1 then 'rot' when tage < 3 or t_n < -0.15 then 'gelb' else 'gruen' end,$o3$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$'menge', case when e.hunger_h > 0 then 'nichts' when tage < 3 then 'wenig' when tage < 10 then 'ausreichend' else 'viel' end, 'ampel', case when e.hunger_h > 0 or tage < 1 then 'rot' when tage < 3 or t_n < -0.15 then 'gelb' else 'gruen' end,$o3$, $n3$'menge', case when e.hunger_h > 0 then 'nichts' when (e.res->>'nahrung')::numeric < cap_n * 0.12 then 'wenig' when (e.res->>'nahrung')::numeric < cap_n * 0.5 then 'ausreichend' else 'viel' end, 'ampel', case when e.hunger_h > 0 or tage < 1 then 'rot' when tage < 3 or t_n < -0.15 then 'gelb' else 'gruen' end,$n3$);
  end if;
  if position($n4$when t_n > 0.15 then 'Es kommt mehr herein, als gegessen wird – jeden Tag etwa ' || round(t_n * 24) || ' mehr im Lager.' else 'Alle werden satt, es bleibt aber kaum etwas übrig.' end),$n4$ in d) = 0 then
    if position($o4$when t_n > 0.15 then 'Es kommt mehr herein, als gegessen wird.' else 'Alle werden satt.' end),$o4$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 4 fehlt'; end if;
    d := replace(d, $o4$when t_n > 0.15 then 'Es kommt mehr herein, als gegessen wird.' else 'Alle werden satt.' end),$o4$, $n4$when t_n > 0.15 then 'Es kommt mehr herein, als gegessen wird – jeden Tag etwa ' || round(t_n * 24) || ' mehr im Lager.' else 'Alle werden satt, es bleibt aber kaum etwas übrig.' end),$n4$);
  end if;
  if position($n5$when tage < 3 then 'Es wird mehr gegessen, als hereinkommt – die Nahrung reicht nur noch etwa ' || greatest(1, round(tage)) || ' Tage.' when t_n < -0.15 then 'Noch ist genug da, aber es wird mehr gegessen, als hereinkommt (reicht etwa ' || round(tage) || ' Tage).'$n5$ in d) = 0 then
    if position($o5$when tage < 3 then 'Die Vorräte reichen nur noch wenige Tage.' when t_n < -0.15 then 'Noch ist genug da, aber es wird mehr gegessen als hereinkommt.'$o5$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 5 fehlt'; end if;
    d := replace(d, $o5$when tage < 3 then 'Die Vorräte reichen nur noch wenige Tage.' when t_n < -0.15 then 'Noch ist genug da, aber es wird mehr gegessen als hereinkommt.'$o5$, $n5$when tage < 3 then 'Es wird mehr gegessen, als hereinkommt – die Nahrung reicht nur noch etwa ' || greatest(1, round(tage)) || ' Tage.' when t_n < -0.15 then 'Noch ist genug da, aber es wird mehr gegessen, als hereinkommt (reicht etwa ' || round(tage) || ' Tage).'$n5$);
  end if;
  if position($n6$'text', case when e.hunger_h > 0 then 'Die Nahrung ist aufgebraucht. Es wird gehungert.' when tage < 1 then 'Es wird mehr gegessen, als hereinkommt – die Nahrung reicht kaum noch bis morgen.'$n6$ in d) = 0 then
    if position($o6$'text', case when e.hunger_h > 0 then 'Die Vorräte sind leer. Es wird gehungert.' when tage < 1 then 'Die Vorräte reichen kaum noch bis morgen.'$o6$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 6 fehlt'; end if;
    d := replace(d, $o6$'text', case when e.hunger_h > 0 then 'Die Vorräte sind leer. Es wird gehungert.' when tage < 1 then 'Die Vorräte reichen kaum noch bis morgen.'$o6$, $n6$'text', case when e.hunger_h > 0 then 'Die Nahrung ist aufgebraucht. Es wird gehungert.' when tage < 1 then 'Es wird mehr gegessen, als hereinkommt – die Nahrung reicht kaum noch bis morgen.'$n6$);
  end if;
  if position($n7$jsonb_build_object('id', 'werkzeug', 'name', 'Werkzeug und Waren', 'menge', case when wv < 1 then 'nichts' when wv < cap_w * 0.3 then 'wenig' when wv < cap_w * 0.75 then 'ausreichend' else 'viel' end, 'ampel', case when wv < 3 then 'rot' when wv < cap_w * 0.3 then 'gelb' else 'gruen' end,$n7$ in d) = 0 then
    if position($o7$jsonb_build_object('id', 'werkzeug', 'name', 'Werkzeug und Waren', 'menge', case when (e.res->>'waren')::numeric < 1 then 'nichts' when (e.res->>'waren')::numeric < 12 then 'wenig' when (e.res->>'waren')::numeric < 35 then 'ausreichend' else 'viel' end, 'ampel', case when (e.res->>'waren')::numeric < 3 then 'rot' when (e.res->>'waren')::numeric < 12 then 'gelb' else 'gruen' end,$o7$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 7 fehlt'; end if;
    d := replace(d, $o7$jsonb_build_object('id', 'werkzeug', 'name', 'Werkzeug und Waren', 'menge', case when (e.res->>'waren')::numeric < 1 then 'nichts' when (e.res->>'waren')::numeric < 12 then 'wenig' when (e.res->>'waren')::numeric < 35 then 'ausreichend' else 'viel' end, 'ampel', case when (e.res->>'waren')::numeric < 3 then 'rot' when (e.res->>'waren')::numeric < 12 then 'gelb' else 'gruen' end,$o7$, $n7$jsonb_build_object('id', 'werkzeug', 'name', 'Werkzeug und Waren', 'menge', case when wv < 1 then 'nichts' when wv < cap_w * 0.3 then 'wenig' when wv < cap_w * 0.75 then 'ausreichend' else 'viel' end, 'ampel', case when wv < 3 then 'rot' when wv < cap_w * 0.3 then 'gelb' else 'gruen' end,$n7$);
  end if;
  if position($n8$'text', case when wv < 3 then 'Werkzeug ist abgenutzt, Ersatz fehlt. Größere Ausbauten gehen so nicht.' when wv < cap_w * 0.3 then 'Es reicht für den Alltag, für große Ausbauten wird es eng.' when wv < cap_w * 0.75 then 'Genug Werkzeug und Waren für die nächsten Ausbauten.' else 'Das Lager ist voll Werkzeug und Waren.' end
      || case when coalesce((r->'p'->>'waren')::numeric, 0) + coalesce((r->'neben'->>'waren')::numeric, 0) <= 0.05 then ' Neues kommt kaum dazu.' else '' end),$n8$ in d) = 0 then
    if position($o8$'text', case when (e.res->>'waren')::numeric < 3 then 'Werkzeug ist abgenutzt, Ersatz fehlt. Größere Ausbauten gehen so nicht.' when (e.res->>'waren')::numeric < 12 then 'Es reicht für den Alltag, für große Ausbauten wird es eng.' else 'Gutes Werkzeug für alle.' end),$o8$ in d) = 0 then raise exception 'Patch eco_ampeln(bigint): Ziel 8 fehlt'; end if;
    d := replace(d, $o8$'text', case when (e.res->>'waren')::numeric < 3 then 'Werkzeug ist abgenutzt, Ersatz fehlt. Größere Ausbauten gehen so nicht.' when (e.res->>'waren')::numeric < 12 then 'Es reicht für den Alltag, für große Ausbauten wird es eng.' else 'Gutes Werkzeug für alle.' end),$o8$, $n8$'text', case when wv < 3 then 'Werkzeug ist abgenutzt, Ersatz fehlt. Größere Ausbauten gehen so nicht.' when wv < cap_w * 0.3 then 'Es reicht für den Alltag, für große Ausbauten wird es eng.' when wv < cap_w * 0.75 then 'Genug Werkzeug und Waren für die nächsten Ausbauten.' else 'Das Lager ist voll Werkzeug und Waren.' end
      || case when coalesce((r->'p'->>'waren')::numeric, 0) + coalesce((r->'neben'->>'waren')::numeric, 0) <= 0.05 then ' Neues kommt kaum dazu.' else '' end),$n8$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_gueter(bigint)'::regprocedure);
  if position($n0$vorrat_ok := coalesce((e.res->>'nahrung')::numeric, 0) > essen * 48 or coalesce(eco_nahrung_netto(p_v), 0) >= 0;$n0$ in d) = 0 then
    if position($o0$vorrat_ok := coalesce((e.res->>'nahrung')::numeric, 0) > essen * 48;$o0$ in d) = 0 then raise exception 'Patch eco_gueter(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$vorrat_ok := coalesce((e.res->>'nahrung')::numeric, 0) > essen * 48;$o0$, $n0$vorrat_ok := coalesce((e.res->>'nahrung')::numeric, 0) > essen * 48 or coalesce(eco_nahrung_netto(p_v), 0) >= 0;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_view(bigint,uuid)'::regprocedure);
  if position($n0$case k2 when 'nahrung' then case when coalesce(eco_nahrung_netto(p_v), 0) >= 0 then essen * 4 else essen * 24 end else 5 end$n0$ in d) = 0 then
    if position($o0$case k2 when 'nahrung' then essen * 24 else 5 end$o0$ in d) = 0 then raise exception 'Patch eco_view(bigint,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$case k2 when 'nahrung' then essen * 24 else 5 end$o0$, $n0$case k2 when 'nahrung' then case when coalesce(eco_nahrung_netto(p_v), 0) >= 0 then essen * 4 else essen * 24 end else 5 end$n0$);
  end if;
  execute d;
end $p$;
