-- 104: Vorrat und Stimmung gleich rechnen (erzeugt von tools/m104.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_rates(bigint,text)'::regprocedure);
  if position($n0$netto := (pn + bn) * (0.7 + 0.6 * coalesce(e.stimmung, 50) / 100) * case when coalesce(e.hunger_h, 0) > 0 then 0.85 else 1 end - essen;$n0$ in d) = 0 then
    if position($o0$netto := pn + bn - essen;$o0$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$netto := pn + bn - essen;$o0$, $n0$netto := (pn + bn) * (0.7 + 0.6 * coalesce(e.stimmung, 50) / 100) * case when coalesce(e.hunger_h, 0) > 0 then 0.85 else 1 end - essen;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer)'::regprocedure);
  if position($n0$netto_n numeric := ((r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0)) * (0.7 + 0.6 * coalesce(stim, 50) / 100) * case when coalesce(hunger, 0) > 0 then 0.85 else 1 end - essen;$n0$ in d) = 0 then
    if position($o0$netto_n numeric := (r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - essen - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0);$o0$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$netto_n numeric := (r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - essen - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0);$o0$, $n0$netto_n numeric := ((r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0)) * (0.7 + 0.6 * coalesce(stim, 50) / 100) * case when coalesce(hunger, 0) > 0 then 0.85 else 1 end - essen;$n0$);
  end if;
  if position($n1$case when netto_n < 0 or hunger > 0 then 'Es wird mehr gegessen, als hereinkommt.' else 'Es kommt mehr herein, als gegessen wird – aber die Vorräte reichen nur für etwa ' || greatest(1, round(tage))::int || case when round(tage) <= 1 then ' Tag' else ' Tage' end || '. Ein Polster für den Winter schadet nicht.' end$n1$ in d) = 0 then
    if position($o1$'Es wird mehr gegessen, als hereinkommt.'$o1$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'Es wird mehr gegessen, als hereinkommt.'$o1$, $n1$case when netto_n < 0 or hunger > 0 then 'Es wird mehr gegessen, als hereinkommt.' else 'Es kommt mehr herein, als gegessen wird – aber die Vorräte reichen nur für etwa ' || greatest(1, round(tage))::int || case when round(tage) <= 1 then ' Tag' else ' Tage' end || '. Ein Polster für den Winter schadet nicht.' end$n1$);
  end if;
  execute d;
end $p$;
