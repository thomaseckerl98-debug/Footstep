-- 047: 50 neue Namen, Kriege zwischen KI-Reichen (erzeugt von tools/m047.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.npc_neu_namenlos(bigint,text)'::regprocedure);
  if position($n0$'Gerlach','Henning','Ludger','Ruprecht','Tammo','Adalbert','Burkhard','Dankwart','Erchanger','Friedhelm','Gottschalk','Hademar','Isenbart','Kilian','Leuthold','Markward','Norbert','Ortwin','Pankraz','Reinhold','Sigmar','Theobald','Utz','Wolfhart','Gebhard','Heribert','Kasimir','Lutwin','Ekkehard','Rüdiger'];$n0$ in d) = 0 then
    if position($o0$'Gerlach','Henning','Ludger','Ruprecht','Tammo'];$o0$ in d) = 0 then raise exception 'Patch npc_neu_namenlos(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'Gerlach','Henning','Ludger','Ruprecht','Tammo'];$o0$, $n0$'Gerlach','Henning','Ludger','Ruprecht','Tammo','Adalbert','Burkhard','Dankwart','Erchanger','Friedhelm','Gottschalk','Hademar','Isenbart','Kilian','Leuthold','Markward','Norbert','Ortwin','Pankraz','Reinhold','Sigmar','Theobald','Utz','Wolfhart','Gebhard','Heribert','Kasimir','Lutwin','Ekkehard','Rüdiger'];$n0$);
  end if;
  if position($n1$'Margret','Ricarda','Swanhild','Wendelgard','Alheit','Bilhild','Cäcilia','Dagmar','Emma','Friederun','Gerlinde','Hildegund','Ida','Kriemhild','Minna','Odilia','Petronella','Reinhild','Sieglinde','Tietburga','Wiltrud','Adela','Bertrada','Engelburg','Hadwig','Irmentrud','Landrada','Mathilde','Regelind'];$n1$ in d) = 0 then
    if position($o1$'Margret','Ricarda','Swanhild','Wendelgard'];$o1$ in d) = 0 then raise exception 'Patch npc_neu_namenlos(bigint,text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'Margret','Ricarda','Swanhild','Wendelgard'];$o1$, $n1$'Margret','Ricarda','Swanhild','Wendelgard','Alheit','Bilhild','Cäcilia','Dagmar','Emma','Friederun','Gerlinde','Hildegund','Ida','Kriemhild','Minna','Odilia','Petronella','Reinhild','Sieglinde','Tietburga','Wiltrud','Adela','Bertrada','Engelburg','Hadwig','Irmentrud','Landrada','Mathilde','Regelind'];$n1$);
  end if;
  execute d;
end $p$;


-- ───────────── Kriege zwischen KI-Reichen ─────────────
create table if not exists public.welt_kriege (
  id bigserial primary key,
  a_reich text not null references public.welt_reiche(id), b_reich text not null references public.welt_reiche(id),
  a_ort text not null references public.welt_orte(id), b_ort text not null references public.welt_orte(id),
  grund text, status text not null default 'aktiv' check (status in ('aktiv', 'frieden')),
  siege_a int not null default 0, siege_b int not null default 0, schlachten int not null default 0,
  beginn timestamptz not null default now(), ende timestamptz, letzte_schlacht timestamptz,
  ereignis_id bigint, beute text, ergebnis text
);
alter table public.welt_kriege enable row level security;
drop policy if exists welt_kriege_lesen on public.welt_kriege;
create policy welt_kriege_lesen on public.welt_kriege for select to authenticated using (true);
alter table public.schlachten add column if not exists krieg_id bigint references public.welt_kriege(id);
create index if not exists schlachten_krieg_idx on public.schlachten (krieg_id) where krieg_id is not null;

-- Lore der Kriegsgründe: aus den Rivalitäten der Welt (Orte gehören Reichen)
create or replace function public.krieg_reich_name(p text) returns text language sql stable security definer set search_path = public as $$
  select coalesce((select name from welt_reiche where id = p), p);
$$;

-- Einen Krieg beginnen (nur wenn keiner läuft)
create or replace function public.krieg_beginnen() returns bigint language plpgsql security definer set search_path = public as $$
declare r record; kid bigint; eid bigint; an text; bn text; txt text;
begin
  if exists (select 1 from welt_kriege where status = 'aktiv') then return null; end if;
  select w.grund, oa.reich ra, ob.reich rb into r
    from welt_beziehungen w join welt_orte oa on oa.id = w.a join welt_orte ob on ob.id = w.b
   where w.art = 'rivalitaet' and oa.reich <> ob.reich and oa.reich <> 'frei' and ob.reich <> 'frei'
     -- dasselbe Paar nicht zweimal hintereinander
     and not exists (select 1 from welt_kriege k where k.ende > now() - interval '20 days' and ((k.a_reich = oa.reich and k.b_reich = ob.reich) or (k.a_reich = ob.reich and k.b_reich = oa.reich)))
   order by random() limit 1;
  if r.ra is null then return null; end if;
  -- Sitz jedes Reichs: Großstadt > Stadt > Burg > Dorf
  insert into welt_kriege (a_reich, b_reich, a_ort, b_ort, grund)
  values (r.ra, r.rb,
    (select id from welt_orte where reich = r.ra order by case art when 'grossstadt' then 0 when 'stadt' then 1 when 'burg' then 2 else 3 end, random() limit 1),
    (select id from welt_orte where reich = r.rb order by case art when 'grossstadt' then 0 when 'stadt' then 1 when 'burg' then 2 else 3 end, random() limit 1),
    r.grund) returning id into kid;
  an := krieg_reich_name(r.ra); bn := krieg_reich_name(r.rb);
  txt := 'Krieg! ' || an || ' und ' || bn || ' greifen zu den Waffen – ' || coalesce(r.grund, 'alter Groll') || '. Wer sich einer Seite anschließt, macht sich Freunde und Feinde.';
  -- Kriegslinie auf der Karte (wird als Fehde gezeichnet; am Kriegsende erledigt, damit keine Fehde-Auflösung greift)
  insert into welt_ereignisse (ort, ziel, art, text, von, bis, ref)
    select a_ort, b_ort, 'fehde', txt, now(), now() + interval '15 days', 'krieg:' || kid from welt_kriege where id = kid returning id into eid;
  update welt_kriege set ereignis_id = eid where id = kid;
  perform welt_tat_neu('krieg', (select a_ort from welt_kriege where id = kid), 'Krieg zwischen ' || an || ' und ' || bn, txt,
                       'Man munkelt, ' || an || ' und ' || bn || ' rüsten zum Krieg.', 3, null, jsonb_build_object('krieg', kid));
  return kid;
end $$;

-- Nächste Schlacht eines Krieges: Angreifer ist eher, wer zurückliegt (Rache) – Ziel ist ein KI-Ort des Gegners nahe der Front
create or replace function public.krieg_schlacht(p_krieg bigint) returns bigint language plpgsql security definer set search_path = public as $$
declare k welt_kriege; ar text; vr text; sitz record; ziel record; an text; vn text; sid bigint; art text; grund text; stand text;
begin
  select * into k from welt_kriege where id = p_krieg and status = 'aktiv';
  if k.id is null then return null; end if;
  if random() < 0.5 + (k.siege_b - k.siege_a) * 0.15 then ar := k.a_reich; vr := k.b_reich; else ar := k.b_reich; vr := k.a_reich; end if;
  select id, x, y into sitz from welt_orte where id = case when ar = k.a_reich then k.a_ort else k.b_ort end;
  -- Ziel: nächstgelegener Ort des Gegners ohne Spielerdorf (Spielerdörfer werden nie zum Kriegsziel)
  select o.id, o.name, o.art into ziel from welt_orte o
   where o.reich = vr and o.village_id is null and o.art in ('dorf', 'burg', 'stadt', 'grossstadt')
     and not exists (select 1 from schlachten s where s.status <> 'vorbei' and (s.ort = o.id or s.v_ort = o.id))
   order by sqrt(power(o.x - sitz.x, 2) + power(o.y - sitz.y, 2)) * (0.7 + random() * 0.6), case when o.art = 'grossstadt' then 1 else 0 end limit 1;
  if ziel.id is null then return null; end if;
  an := krieg_reich_name(ar); vn := krieg_reich_name(vr);
  art := case when ziel.art in ('dorf', 'burg') or random() < 0.4 then 'belagerung' else 'feldschlacht' end;
  stand := krieg_reich_name(k.a_reich) || ' ' || k.siege_a || ' : ' || k.siege_b || ' ' || krieg_reich_name(k.b_reich);
  grund := (array[
      'Im Krieg zwischen ' || an || ' und ' || vn || ' rückt ein Heer gegen ' || ziel.name || ' vor.',
      an || ' will ' || ziel.name || ' als Faustpfand nehmen – ' || coalesce(k.grund, 'der alte Streit') || '.',
      'Späher melden Banner von ' || an || ' vor ' || ziel.name || '. Die Leute dort verrammeln die Tore.'])[1 + floor(random() * 3)::int]
    || ' Kriegsstand: ' || stand || '.';
  sid := sch_neu(art, ziel.id, an, vn, sitz.id, ziel.id,
                 round((dorf_staerke(sitz.id) * (0.75 + random() * 0.5))::numeric, 1), round((dorf_staerke(ziel.id) * (0.8 + random() * 0.4))::numeric, 1), grund, 'banditen', null, null);
  update schlachten set krieg_id = k.id where id = sid;
  update welt_kriege set schlachten = schlachten + 1, letzte_schlacht = now() where id = k.id;
  return sid;
end $$;

-- Nach jeder Kriegsschlacht: Siege zählen, ggf. Frieden schließen
create or replace function public.krieg_nach_schlacht(p_schlacht bigint) returns void language plpgsql security definer set search_path = public as $$
declare s schlachten; k welt_kriege; a_sieg boolean; sieger text; verlierer text; beute record; txt text; an text; bn text; sa int; sb int;
begin
  select * into s from schlachten where id = p_schlacht;
  if s.krieg_id is null or s.ergebnis is null then return; end if;
  select * into k from welt_kriege where id = s.krieg_id for update;
  if k.id is null or k.status <> 'aktiv' then return; end if;
  -- Wer hat gewonnen? Verteidiger gewinnt, wenn v_sieg; Angreiferseite = Reich von a_ort
  a_sieg := ((s.ergebnis->>'v_sieg')::boolean) = ((select reich from welt_orte where id = s.v_ort) = k.a_reich);
  if a_sieg then update welt_kriege set siege_a = siege_a + 1 where id = k.id; else update welt_kriege set siege_b = siege_b + 1 where id = k.id; end if;
  select siege_a, siege_b into sa, sb from welt_kriege where id = k.id;
  if greatest(sa, sb) >= 3 or k.schlachten >= 5 or k.beginn < now() - interval '14 days' then
    perform krieg_beenden(k.id);
  end if;
end $$;

create or replace function public.krieg_beenden(p_krieg bigint) returns void language plpgsql security definer set search_path = public as $$
declare k welt_kriege; sieger text; verlierer text; beute record; txt text; klar boolean;
begin
  select * into k from welt_kriege where id = p_krieg and status = 'aktiv' for update;
  if k.id is null then return; end if;
  if k.siege_a = k.siege_b then sieger := null;
  elsif k.siege_a > k.siege_b then sieger := k.a_reich; verlierer := k.b_reich;
  else sieger := k.b_reich; verlierer := k.a_reich; end if;
  klar := sieger is not null and greatest(k.siege_a, k.siege_b) >= 3 and least(k.siege_a, k.siege_b) <= 1;
  if sieger is null then
    txt := 'Frieden zwischen ' || krieg_reich_name(k.a_reich) || ' und ' || krieg_reich_name(k.b_reich) || '. Keiner konnte den anderen bezwingen – erschöpft schließt man einen Waffenstillstand.';
  else
    txt := krieg_reich_name(sieger) || ' gewinnt den Krieg gegen ' || krieg_reich_name(verlierer) || ' (' || greatest(k.siege_a, k.siege_b) || ' : ' || least(k.siege_a, k.siege_b) || '). '
           || krieg_reich_name(verlierer) || ' muss Silber und Vieh als Tribut zahlen.';
    if klar then
      -- Bei klarem Sieg: ein kleines KI-Dorf des Verlierers, um das gekämpft wurde, wechselt den Herrn (nie ein Spielerdorf)
      select o.id, o.name into beute from schlachten s join welt_orte o on o.id = s.v_ort
       where s.krieg_id = k.id and o.reich = verlierer and o.art = 'dorf' and o.village_id is null
       order by s.erstellt desc limit 1;
      if beute.id is not null then
        perform welt_ort_wechsel(beute.id, sieger);
        txt := txt || ' ' || beute.name || ' gehört fortan zu ' || krieg_reich_name(sieger) || '.';
        update welt_kriege set beute = beute.id where id = k.id;
      end if;
    end if;
  end if;
  update welt_kriege set status = 'frieden', ende = now(), ergebnis = txt where id = k.id;
  update welt_ereignisse set erledigt = true, bis = now() + interval '1 day', text = txt where id = k.ereignis_id;
  perform welt_tat_neu('frieden', coalesce(case when sieger = k.b_reich then k.b_ort end, k.a_ort), coalesce('Kriegsende: ' || krieg_reich_name(sieger) || ' siegt', 'Waffenstillstand'), txt,
                       'Man erzählt sich, der Krieg sei vorbei.', 3, null, jsonb_build_object('krieg', k.id));
end $$;

-- Stündlicher Kriegstakt (aus schlachten_pruefen(true))
create or replace function public.kriege_pruefen() returns void language plpgsql security definer set search_path = public as $$
declare k welt_kriege; letzter timestamptz;
begin
  select * into k from welt_kriege where status = 'aktiv' limit 1;
  if k.id is null then
    select max(ende) into letzter from welt_kriege;
    -- erster Krieg bald (≈ 2 Tage), danach frühestens 7 Tage Frieden und dann selten (≈ alle 10 Tage)
    if (letzter is null and random() < 0.02) or (letzter < now() - interval '7 days' and random() < 0.004) then perform krieg_beginnen(); end if;
    return;
  end if;
  if k.beginn < now() - interval '14 days' and not exists (select 1 from schlachten where krieg_id = k.id and status <> 'vorbei') then perform krieg_beenden(k.id); return; end if;
  -- Eine Schlacht zur Zeit, mindestens 20 Std. Pause, die erste Schlacht kommt in den ersten Stunden
  if not exists (select 1 from schlachten where krieg_id = k.id and status <> 'vorbei')
     and (k.letzte_schlacht is null and k.beginn < now() - interval '2 hours' or k.letzte_schlacht < now() - interval '20 hours')
     and random() < (case when k.letzte_schlacht is null then 0.5 else 0.1 end) then
    perform krieg_schlacht(k.id);
  end if;
end $$;

-- Kriegsübersicht für die Oberfläche
create or replace function public.krieg_status() returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', k.id, 'a', krieg_reich_name(k.a_reich), 'b', krieg_reich_name(k.b_reich), 'a_ort', k.a_ort, 'b_ort', k.b_ort,
           'grund', k.grund, 'status', k.status, 'siege_a', k.siege_a, 'siege_b', k.siege_b, 'schlachten', k.schlachten, 'beginn', k.beginn, 'ende', k.ende, 'ergebnis', k.ergebnis) order by k.beginn desc), '[]'::json)
  from (select * from welt_kriege where status = 'aktiv' or ende > now() - interval '3 days') k;
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$  if not p_ki then return; end if;  -- neue Kämpfe entstehen nur im stündlichen Takt
  perform kriege_pruefen();$n0$ in d) = 0 then
    if position($o0$  if not p_ki then return; end if;  -- neue Kämpfe entstehen nur im stündlichen Takt$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if not p_ki then return; end if;  -- neue Kämpfe entstehen nur im stündlichen Takt$o0$, $n0$  if not p_ki then return; end if;  -- neue Kämpfe entstehen nur im stündlichen Takt
  perform kriege_pruefen();$n0$);
  end if;
  if position($n1$  if not exists (select 1 from schlachten where art = 'feldschlacht' and status <> 'vorbei') and not exists (select 1 from welt_kriege where status = 'aktiv') and random() < 0.01 then$n1$ in d) = 0 then
    if position($o1$  if not exists (select 1 from schlachten where art = 'feldschlacht' and status <> 'vorbei') and random() < 0.01 then$o1$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  if not exists (select 1 from schlachten where art = 'feldschlacht' and status <> 'vorbei') and random() < 0.01 then$o1$, $n1$  if not exists (select 1 from schlachten where art = 'feldschlacht' and status <> 'vorbei') and not exists (select 1 from welt_kriege where status = 'aktiv') and random() < 0.01 then$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen(bigint)'::regprocedure);
  if position($n0$  for x in select village_id from welt_orte where id in (s.a_ort, s.v_ort) and village_id is not null loop
    perform eco_log(x.village_id, 'krise', txt, null, now());
  end loop;
  if s.krieg_id is not null then perform krieg_nach_schlacht(p_id); end if;$n0$ in d) = 0 then
    if position($o0$  for x in select village_id from welt_orte where id in (s.a_ort, s.v_ort) and village_id is not null loop
    perform eco_log(x.village_id, 'krise', txt, null, now());
  end loop;$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  for x in select village_id from welt_orte where id in (s.a_ort, s.v_ort) and village_id is not null loop
    perform eco_log(x.village_id, 'krise', txt, null, now());
  end loop;$o0$, $n0$  for x in select village_id from welt_orte where id in (s.a_ort, s.v_ort) and village_id is not null loop
    perform eco_log(x.village_id, 'krise', txt, null, now());
  end loop;
  if s.krieg_id is not null then perform krieg_nach_schlacht(p_id); end if;$n0$);
  end if;
  execute d;
end $p$;

revoke execute on function public.krieg_beginnen(), public.krieg_schlacht(bigint), public.krieg_nach_schlacht(bigint), public.krieg_beenden(bigint), public.kriege_pruefen(), public.krieg_reich_name(text) from public, anon, authenticated;
revoke execute on function public.krieg_status() from public, anon; grant execute on function public.krieg_status() to authenticated;