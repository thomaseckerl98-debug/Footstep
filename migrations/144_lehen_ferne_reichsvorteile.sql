-- 144: Lehenseid für fernere Orte, Reichsvorteile für freie Orte (erzeugt von tools/m144.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_info(text)'::regprocedure);
  if position($n0$jsonb_build_object('text', case when d <= 700 then 'Nachbarort (' || reise_minuten(heim, p_ort) || ' Min. zu Fuß) – das hilft beim Werben' when d <= 1700 then o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt: möglich, aber der Rat ist skeptischer, dein Dorf muss stärker sein und ein fernes Lehen wird schneller unruhig' else o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt – zu weit für einen Lehenseid (höchstens etwa ' || round(1700 / 4000.0 * 240) || ' Min.). Bleibt die Eroberung.' end, 'ok', d <= 1700, 'warn', d > 700 and d <= 1700),$n0$ in d) = 0 then
    if position($o0$jsonb_build_object('text', 'Nachbarort (höchstens etwa einen halben Tagesmarsch entfernt)' || case when d > 700 then ' – ' || o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt, erlaubt sind etwa ' || round(700 / 4000.0 * 240) || ' Min. (Laufzeit ohne Pferd)' else '' end, 'ok', d <= 700),$o0$ in d) = 0 then raise exception 'Patch lehen_info(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$jsonb_build_object('text', 'Nachbarort (höchstens etwa einen halben Tagesmarsch entfernt)' || case when d > 700 then ' – ' || o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt, erlaubt sind etwa ' || round(700 / 4000.0 * 240) || ' Min. (Laufzeit ohne Pferd)' else '' end, 'ok', d <= 700),$o0$, $n0$jsonb_build_object('text', case when d <= 700 then 'Nachbarort (' || reise_minuten(heim, p_ort) || ' Min. zu Fuß) – das hilft beim Werben' when d <= 1700 then o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt: möglich, aber der Rat ist skeptischer, dein Dorf muss stärker sein und ein fernes Lehen wird schneller unruhig' else o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt – zu weit für einen Lehenseid (höchstens etwa ' || round(1700 / 4000.0 * 240) || ' Min.). Bleibt die Eroberung.' end, 'ok', d <= 1700, 'warn', d > 700 and d <= 1700),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_passiv(lehen_werbung)'::regprocedure);
  if position($n0$gruende jsonb := '[]'::jsonb; dd numeric;$n0$ in d) = 0 then
    if position($o0$gruende jsonb := '[]'::jsonb;$o0$ in d) = 0 then raise exception 'Patch lehen_passiv(lehen_werbung): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$gruende jsonb := '[]'::jsonb;$o0$, $n0$gruende jsonb := '[]'::jsonb; dd numeric;$n0$);
  end if;
  if position($n1$  select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) into dd from welt_orte a, welt_orte b where a.id = p_w.heim and b.id = p_w.ort;
  if dd <= 700 then r := jsonb_set(r, '{schutz}', to_jsonb((r->>'schutz')::int + 1)); gruende := gruende || to_jsonb('Ihr seid Nachbarn – Hilfe wäre schnell da'::text);
  elsif dd > 1100 then r := jsonb_set(r, '{schutz}', to_jsonb((r->>'schutz')::int - 1)); gruende := gruende || to_jsonb('Ihr seid weit weg – wer hilft im Ernstfall?'::text); end if;
  return r || jsonb_build_object('gruende', gruende);$n1$ in d) = 0 then
    if position($o1$  return r || jsonb_build_object('gruende', gruende);$o1$ in d) = 0 then raise exception 'Patch lehen_passiv(lehen_werbung): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  return r || jsonb_build_object('gruende', gruende);$o1$, $n1$  select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) into dd from welt_orte a, welt_orte b where a.id = p_w.heim and b.id = p_w.ort;
  if dd <= 700 then r := jsonb_set(r, '{schutz}', to_jsonb((r->>'schutz')::int + 1)); gruende := gruende || to_jsonb('Ihr seid Nachbarn – Hilfe wäre schnell da'::text);
  elsif dd > 1100 then r := jsonb_set(r, '{schutz}', to_jsonb((r->>'schutz')::int - 1)); gruende := gruende || to_jsonb('Ihr seid weit weg – wer hilft im Ernstfall?'::text); end if;
  return r || jsonb_build_object('gruende', gruende);$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_status()'::regprocedure);
  if position($n0$rat jsonb := '[]'::jsonb; z int; fr jsonb; dd numeric; sf numeric;$n0$ in d) = 0 then
    if position($o0$rat jsonb := '[]'::jsonb; z int; fr jsonb;$o0$ in d) = 0 then raise exception 'Patch lehen_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$rat jsonb := '[]'::jsonb; z int; fr jsonb;$o0$, $n0$rat jsonb := '[]'::jsonb; z int; fr jsonb; dd numeric; sf numeric;$n0$);
  end if;
  if position($n1$  kg := coalesce((select koenig_gunst from dorf_amt where village_id = mein_dorf(uid)), 50);
  select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) into dd from welt_orte a, welt_orte b where a.id = w.heim and b.id = w.ort;
  sf := 1.3 + greatest(0, coalesce(dd, 0) - 700) / 2500.0;$n1$ in d) = 0 then
    if position($o1$  kg := coalesce((select koenig_gunst from dorf_amt where village_id = mein_dorf(uid)), 50);$o1$ in d) = 0 then raise exception 'Patch lehen_status(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  kg := coalesce((select koenig_gunst from dorf_amt where village_id = mein_dorf(uid)), 50);$o1$, $n1$  kg := coalesce((select koenig_gunst from dorf_amt where village_id = mein_dorf(uid)), 50);
  select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) into dd from welt_orte a, welt_orte b where a.id = w.heim and b.id = w.ort;
  sf := 1.3 + greatest(0, coalesce(dd, 0) - 700) / 2500.0;$n1$);
  end if;
  if position($n2$jsonb_build_object('text', 'Dein Dorf ist stark genug, um sie zu schützen' || case when sf > 1.31 then ' (weil ihr weit weg seid, braucht es mehr: etwa ' || round(ks * sf) || ', ihr habt ' || round(kr) || ')' else '' end, 'ok', kr >= ks * sf),$n2$ in d) = 0 then
    if position($o2$jsonb_build_object('text', 'Dein Dorf ist stark genug, um sie zu schützen', 'ok', kr >= ks * 1.3),$o2$ in d) = 0 then raise exception 'Patch lehen_status(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$jsonb_build_object('text', 'Dein Dorf ist stark genug, um sie zu schützen', 'ok', kr >= ks * 1.3),$o2$, $n2$jsonb_build_object('text', 'Dein Dorf ist stark genug, um sie zu schützen' || case when sf > 1.31 then ' (weil ihr weit weg seid, braucht es mehr: etwa ' || round(ks * sf) || ', ihr habt ' || round(kr) || ')' else '' end, 'ok', kr >= ks * sf),$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_huldigung(text)'::regprocedure);
  if position($n0$dp := dipl_punkte(w.heim, w.ort); pr := greatest(0.1, least(0.95, 0.2 + dp / 60.0
    - greatest(0, coalesce((select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) from welt_orte a, welt_orte b where a.id = w.heim and b.id = w.ort), 0) - 700) / 5000.0));$n0$ in d) = 0 then
    if position($o0$dp := dipl_punkte(w.heim, w.ort); pr := greatest(0.1, least(0.95, 0.2 + dp / 60.0));$o0$ in d) = 0 then raise exception 'Patch lehen_huldigung(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$dp := dipl_punkte(w.heim, w.ort); pr := greatest(0.1, least(0.95, 0.2 + dp / 60.0));$o0$, $n0$dp := dipl_punkte(w.heim, w.ort); pr := greatest(0.1, least(0.95, 0.2 + dp / 60.0
    - greatest(0, coalesce((select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) from welt_orte a, welt_orte b where a.id = w.heim and b.id = w.ort), 0) - 700) / 5000.0));$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.nebendoerfer_tick()'::regprocedure);
  if position($n0$           + case when o.geadelt is not null then -0.6 else 0 end
           -- Ferne Lehen: der Herr ist weit, die Leute fühlen sich allein gelassen
           + greatest(0, coalesce((select sqrt(power(hh2.x - o.x, 2) + power(hh2.y - o.y, 2)) from welt_orte hh2 where hh2.id = heim_ort(o.herr)), 0) - 700) / 5000.0;$n0$ in d) = 0 then
    if position($o0$           + case when o.geadelt is not null then -0.6 else 0 end;$o0$ in d) = 0 then raise exception 'Patch nebendoerfer_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$           + case when o.geadelt is not null then -0.6 else 0 end;$o0$, $n0$           + case when o.geadelt is not null then -0.6 else 0 end
           -- Ferne Lehen: der Herr ist weit, die Leute fühlen sich allein gelassen
           + greatest(0, coalesce((select sqrt(power(hh2.x - o.x, 2) + power(hh2.y - o.y, 2)) from welt_orte hh2 where hh2.id = heim_ort(o.herr)), 0) - 700) / 5000.0;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_abwaegung(text,text,uuid)'::regprocedure);
  if position($n0$  -- Freie Orte sehen, was ein Reich bringt (Rastrecht, Handel ohne Wartezeit, Waffenhilfe) – je mehr Siedlungen, desto mehr
  if o.reich = 'frei' then
    n := (select count(*) from welt_orte w where w.reich = p_reich and w.id <> o.id and w.art in ('dorf', 'kloster', 'stadt', 'grossstadt', 'burg'));
    f := f || jsonb_build_object('text', 'Was ein Reich bietet: Rastrecht, Handel ohne Wartezeit, Waffenhilfe' || case when n > 0 then ' (' || n || case when n = 1 then ' Siedlung' else ' Siedlungen' end || ' gehören schon dazu)' else '' end, 'pp', least(9, 1 + 2 * n));
    if o.wesen = 'bedaechtig' then f := f || jsonb_build_object('text', 'Man ist bedächtig und bindet sich nicht gern', 'pp', -4);
    elsif o.wesen = 'zerstritten' then f := f || jsonb_build_object('text', 'Im Ort ist man sich uneins', 'pp', -3); end if;
  end if;
  -- Nähe zum nächsten Ort des Reichs$n0$ in d) = 0 then
    if position($o0$  -- Nähe zum nächsten Ort des Reichs$o0$ in d) = 0 then raise exception 'Patch reich_abwaegung(text,text,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Nähe zum nächsten Ort des Reichs$o0$, $n0$  -- Freie Orte sehen, was ein Reich bringt (Rastrecht, Handel ohne Wartezeit, Waffenhilfe) – je mehr Siedlungen, desto mehr
  if o.reich = 'frei' then
    n := (select count(*) from welt_orte w where w.reich = p_reich and w.id <> o.id and w.art in ('dorf', 'kloster', 'stadt', 'grossstadt', 'burg'));
    f := f || jsonb_build_object('text', 'Was ein Reich bietet: Rastrecht, Handel ohne Wartezeit, Waffenhilfe' || case when n > 0 then ' (' || n || case when n = 1 then ' Siedlung' else ' Siedlungen' end || ' gehören schon dazu)' else '' end, 'pp', least(9, 1 + 2 * n));
    if o.wesen = 'bedaechtig' then f := f || jsonb_build_object('text', 'Man ist bedächtig und bindet sich nicht gern', 'pp', -4);
    elsif o.wesen = 'zerstritten' then f := f || jsonb_build_object('text', 'Im Ort ist man sich uneins', 'pp', -3); end if;
  end if;
  -- Nähe zum nächsten Ort des Reichs$n0$);
  end if;
  execute d;
end $p$;
