-- 079: Nebenberufe (erzeugt von tools/m079.py)

alter table public.npcs add column if not exists nebenberufe text[];

create or replace function public.npc_nebenberufe(p_job text, p_w int default 0) returns text[] language plpgsql volatile security definer set search_path = public as $$
declare hj eco_jobs; liste text[] := '{}'; x text;
begin
  select * into hj from eco_jobs where job = p_job;
  -- 1. ein Grundberuf (Essen, Holz, Stein)
  select ej.job into x from eco_jobs ej where ej.job <> coalesce(p_job, '') and (p_w = 1 or not job_weiblich(ej.job))
    and ej.job = any(array['Holzfäller','Bauer','Bäuerin','Jäger','Jägerin','Fischer','Fischerin','Gärtnerin','Hirte','Lehmstecher','Pilzsammlerin','Geflügelmagd','Fallensteller','Obstbauer','Steinbrecher','Förster'])
    order by random() limit 1;
  if x is not null then liste := liste || x; end if;
  -- 2. etwas Verwandtes (gleicher Rohstoff oder gleiche Werkstatt)
  x := null;
  select ej.job into x from eco_jobs ej where ej.job <> coalesce(p_job, '') and not ej.job = any(liste) and (p_w = 1 or not job_weiblich(ej.job))
    and (ej.res = hj.res or ej.gebaeude = hj.gebaeude) order by random() limit 1;
  if x is not null then liste := liste || x; end if;
  -- 3. der Rest frei
  while cardinality(liste) < 3 loop
    x := null;
    select ej.job into x from eco_jobs ej where ej.job <> coalesce(p_job, '') and not ej.job = any(liste) and (p_w = 1 or not job_weiblich(ej.job)) order by random() limit 1;
    exit when x is null; liste := liste || x;
  end loop;
  return liste;
end $$;

create or replace function public.trg_npc_nebenberufe() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.nebenberufe is null or cardinality(new.nebenberufe) = 0
     or (tg_op = 'UPDATE' and new.job is distinct from old.job and new.job = any(new.nebenberufe)) then
    new.nebenberufe := npc_nebenberufe(new.job, coalesce((new.look->>'w')::int, 0));
  end if;
  return new;
end $$;
drop trigger if exists npc_nebenberufe on public.npcs;
create trigger npc_nebenberufe before insert or update of job, nebenberufe on public.npcs for each row execute function public.trg_npc_nebenberufe();
update public.npcs set nebenberufe = npc_nebenberufe(job, coalesce((look->>'w')::int, 0)) where nebenberufe is null;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_rates(bigint,text)'::regprocedure);
  if position($n0$bon jsonb := '{}'; nb text; jn eco_jobs; nfac numeric; namt numeric; nw numeric; bedarf jsonb; neben jsonb := '{}'; bk text;$n0$ in d) = 0 then
    if position($o0$bon jsonb := '{}'; bk text;$o0$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$bon jsonb := '{}'; bk text;$o0$, $n0$bon jsonb := '{}'; nb text; jn eco_jobs; nfac numeric; namt numeric; nw numeric; bedarf jsonb; neben jsonb := '{}'; bk text;$n0$);
  end if;
  if position($n1$  -- Bedarf: Was knapp ist, darauf legen die Leute in ihren Nebenberufen mehr Gewicht
  bedarf := jsonb_build_object(
    'nahrung', case when coalesce((e.rates->'aushilfe'->>'nahrung')::numeric, 0) > 0 or coalesce((e.trend->>'nahrung')::numeric, 0) < 0 then 1.5
                    when coalesce((e.res->>'nahrung')::numeric, 0) < 0.5 * coalesce((e.rates->'cap'->>'nahrung')::numeric, 150) then 1.0 else 0.6 end,
    'holz', case when coalesce((e.rates->'aushilfe'->>'holz')::numeric, 0) > 0 or coalesce((e.trend->>'holz')::numeric, 0) < 0 then 1.5
                 when coalesce((e.res->>'holz')::numeric, 0) < 0.5 * coalesce((e.rates->'cap'->>'holz')::numeric, 200) then 1.0 else 0.6 end,
    'stein', case when coalesce((e.res->>'stein')::numeric, 0) < 0.5 * coalesce((e.rates->'cap'->>'stein')::numeric, 150) then 1.0 else 0.6 end,
    'waren', case when coalesce((e.res->>'waren')::numeric, 0) < 0.5 * coalesce((e.rates->'cap'->>'waren')::numeric, 40) then 0.9 else 0.5 end,
    'stimmung', case when coalesce(e.stimmung, 50) < 50 then 1.3 else 0.6 end, 'schutz', 0.6);
  -- Werkstätten, in denen schon jemand mit dem passenden Beruf arbeitet$n1$ in d) = 0 then
    if position($o1$  -- Werkstätten, in denen schon jemand mit dem passenden Beruf arbeitet$o1$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  -- Werkstätten, in denen schon jemand mit dem passenden Beruf arbeitet$o1$, $n1$  -- Bedarf: Was knapp ist, darauf legen die Leute in ihren Nebenberufen mehr Gewicht
  bedarf := jsonb_build_object(
    'nahrung', case when coalesce((e.rates->'aushilfe'->>'nahrung')::numeric, 0) > 0 or coalesce((e.trend->>'nahrung')::numeric, 0) < 0 then 1.5
                    when coalesce((e.res->>'nahrung')::numeric, 0) < 0.5 * coalesce((e.rates->'cap'->>'nahrung')::numeric, 150) then 1.0 else 0.6 end,
    'holz', case when coalesce((e.rates->'aushilfe'->>'holz')::numeric, 0) > 0 or coalesce((e.trend->>'holz')::numeric, 0) < 0 then 1.5
                 when coalesce((e.res->>'holz')::numeric, 0) < 0.5 * coalesce((e.rates->'cap'->>'holz')::numeric, 200) then 1.0 else 0.6 end,
    'stein', case when coalesce((e.res->>'stein')::numeric, 0) < 0.5 * coalesce((e.rates->'cap'->>'stein')::numeric, 150) then 1.0 else 0.6 end,
    'waren', case when coalesce((e.res->>'waren')::numeric, 0) < 0.5 * coalesce((e.rates->'cap'->>'waren')::numeric, 40) then 0.9 else 0.5 end,
    'stimmung', case when coalesce(e.stimmung, 50) < 50 then 1.3 else 0.6 end, 'schutz', 0.6);
  -- Werkstätten, in denen schon jemand mit dem passenden Beruf arbeitet$n1$);
  end if;
  if position($n2$for n in select id, job, name, nebenberufe from npcs where village_id = p_v loop
    cnt := cnt + 1; ph := ph + 0.02; pn := pn + 0.08; pw := pw - 0.006;
    -- Nebenberufe: je 15 % eines Profis, gewichtet nach Bedarf; ohne passende Werkstatt nur 40 %
    foreach nb in array coalesce(n.nebenberufe, '{}'::text[]) loop
      select * into jn from eco_jobs where job = nb; continue when jn.job is null;
      nfac := case when jn.gebaeude is null then 0.8 when layout_plot(v.layout, jn.gebaeude) is null then 0.4 else 1 + 0.15 * (eco_lvl(e.stufen, layout_plot(v.layout, jn.gebaeude)) - 1) end;
      nw := coalesce((bedarf->>jn.res)::numeric, 0.6);
      if jn.res in ('stimmung', 'schutz') then namt := 3 * jn.rate * nfac * 0.15 * nw;
      else namt := jn.rate * nfac * eco_sfak(jn.saison, p_season) * 0.15 * nw * (1 + coalesce((bon->>jn.res)::numeric, 0)); end if;
      if jn.res = 'holz' then ph := ph + namt; elsif jn.res = 'stein' then ps := ps + namt; elsif jn.res = 'nahrung' then pn := pn + namt; elsif jn.res = 'waren' then pw := pw + namt;
      elsif jn.res = 'stimmung' then stim := stim + namt; elsif jn.res = 'schutz' then schutz := schutz + namt; end if;
      ph := ph - jn.holz_verbrauch * 0.15 * nw; bau := bau + jn.bau * 0.15;
      neben := jsonb_set(neben, array[jn.res], to_jsonb(round(coalesce((neben->>jn.res)::numeric, 0) + namt, 4)));
    end loop;$n2$ in d) = 0 then
    if position($o2$for n in select id, job, name from npcs where village_id = p_v loop
    cnt := cnt + 1; ph := ph + 0.02; pn := pn + 0.08; pw := pw - 0.006;$o2$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$for n in select id, job, name from npcs where village_id = p_v loop
    cnt := cnt + 1; ph := ph + 0.02; pn := pn + 0.08; pw := pw - 0.006;$o2$, $n2$for n in select id, job, name, nebenberufe from npcs where village_id = p_v loop
    cnt := cnt + 1; ph := ph + 0.02; pn := pn + 0.08; pw := pw - 0.006;
    -- Nebenberufe: je 15 % eines Profis, gewichtet nach Bedarf; ohne passende Werkstatt nur 40 %
    foreach nb in array coalesce(n.nebenberufe, '{}'::text[]) loop
      select * into jn from eco_jobs where job = nb; continue when jn.job is null;
      nfac := case when jn.gebaeude is null then 0.8 when layout_plot(v.layout, jn.gebaeude) is null then 0.4 else 1 + 0.15 * (eco_lvl(e.stufen, layout_plot(v.layout, jn.gebaeude)) - 1) end;
      nw := coalesce((bedarf->>jn.res)::numeric, 0.6);
      if jn.res in ('stimmung', 'schutz') then namt := 3 * jn.rate * nfac * 0.15 * nw;
      else namt := jn.rate * nfac * eco_sfak(jn.saison, p_season) * 0.15 * nw * (1 + coalesce((bon->>jn.res)::numeric, 0)); end if;
      if jn.res = 'holz' then ph := ph + namt; elsif jn.res = 'stein' then ps := ps + namt; elsif jn.res = 'nahrung' then pn := pn + namt; elsif jn.res = 'waren' then pw := pw + namt;
      elsif jn.res = 'stimmung' then stim := stim + namt; elsif jn.res = 'schutz' then schutz := schutz + namt; end if;
      ph := ph - jn.holz_verbrauch * 0.15 * nw; bau := bau + jn.bau * 0.15;
      neben := jsonb_set(neben, array[jn.res], to_jsonb(round(coalesce((neben->>jn.res)::numeric, 0) + namt, 4)));
    end loop;$n2$);
  end if;
  if position($n3$'bonus', bon, 'neben', neben, 'aushilfe',$n3$ in d) = 0 then
    if position($o3$'bonus', bon, 'aushilfe',$o3$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$'bonus', bon, 'aushilfe',$o3$, $n3$'bonus', bon, 'neben', neben, 'aushilfe',$n3$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_my_residents()'::regprocedure);
  if position($n0$'id', n.id, 'name', n.name, 'job', n.job, 'nebenberufe', n.nebenberufe, 'look', n.look,$n0$ in d) = 0 then
    if position($o0$'id', n.id, 'name', n.name, 'job', n.job, 'look', n.look,$o0$ in d) = 0 then raise exception 'Patch get_my_residents(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'id', n.id, 'name', n.name, 'job', n.job, 'look', n.look,$o0$, $n0$'id', n.id, 'name', n.name, 'job', n.job, 'nebenberufe', n.nebenberufe, 'look', n.look,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$'aushilfe', e.rates->'aushilfe', 'neben', e.rates->'neben',$n0$ in d) = 0 then
    if position($o0$'aushilfe', e.rates->'aushilfe',$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'aushilfe', e.rates->'aushilfe',$o0$, $n0$'aushilfe', e.rates->'aushilfe', 'neben', e.rates->'neben',$n0$);
  end if;
  execute d;
end $p$;
