
alter table public.villages add column if not exists gegend text;

-- Gegend je Ort (nur wo noch keine gesetzt ist)
update public.welt_orte o set landschaft = m.g from (values
  ('Moorhain', 'moor'), ('Unkenpfuhl', 'moor'), ('Binsenhain', 'moor'),
  ('Möwenkap', 'kueste'), ('Reusenwinkel', 'kueste'), ('Tangfurt', 'kueste'),
  ('Butterau', 'aue'), ('Hollerbrück', 'aue'), ('Goldacker', 'aue'), ('Föhrenbach', 'aue'),
  ('Traubenhang', 'weinhang'), ('Kalkgrube', 'kalk'), ('Krähenstieg', 'kalk'),
  ('Birkenrode', 'birken'), ('Ginsterhof', 'birken'), ('Wacholderhof', 'birken'),
  ('Hirtenrast', 'alm'), ('Lauterquell', 'alm'), ('Wolfsheim', 'alm'), ('Rußgrund', 'urwald'),
  ('Moosherz', 'flussstadt'), ('Furtenau', 'flussstadt'), ('Brandenstein', 'flussstadt'), ('Eisgrund', 'alm'), ('Salzwacht', 'hafen')
) m(n, g) where o.name = m.n and o.landschaft is null;

-- Funkenkap: Schmiedestadt auf Terrassen am Nordufer des Spiegelsees
insert into public.welt_orte (id, name, art, reich, x, y, stil, spezial, haeuser, mauer, tuerme, einwohner, wohlstand, wesen, landschaft, text, existenz)
values ('funkenkap', 'Funkenkap', 'stadt', 'frei', 2486, 1416, 'ziegelrot', array['kohle', 'markt', 'steg'], 30, 1, 2, 420, 60, 'fleissig', 'seestadt',
  'Auf Terrassen über dem Nordufer des Spiegelsees. In den Essen glüht Tag und Nacht Erz aus den Funkenhöhen, und der Rauch zieht über das Wasser.',
  'Die Schmiedestadt am Spiegelsee: Wer gutes Eisen braucht, fährt nach Funkenkap.')
on conflict (id) do nothing;
insert into public.welt_wege (a, b, typ, herkunft, laenge, umweg, halte)
select 'funkenkap', b, 'land', 'grund', sqrt(power(2486 - o.x, 2) + power(1416 - o.y, 2)), 1.25, '[]'::jsonb
  from (values ('v3'), ('kapelle')) w(b) join public.welt_orte o on o.id = w.b
 where not exists (select 1 from public.welt_wege x where (x.a = 'funkenkap' and x.b = w.b) or (x.b = 'funkenkap' and x.a = w.b));

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_my_village()'::regprocedure);
  if position($n0$'landschaft',     coalesce(v.gegend, v.landschaft),$n0$ in d) = 0 then
    if position($o0$'landschaft',     v.landschaft,$o0$ in d) = 0 then raise exception 'Patch get_my_village(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'landschaft',     v.landschaft,$o0$, $n0$'landschaft',     coalesce(v.gegend, v.landschaft),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_anlegen(text)'::regprocedure);
  if position($n0$insert into villages (owner_id, name, x, y, landschaft, gegend) values (null, o.name, floor(random() * 100)::int, floor(random() * 100)::int,
        case when o.landschaft in ('hochtal', 'seeufer', 'klamm', 'heide', 'urwald', 'fjord') then o.landschaft when o.landschaft in ('moor', 'aue', 'flussstadt', 'seestadt') then 'seeufer' when o.landschaft in ('kueste', 'hafen') then 'fjord' when o.landschaft = 'kalk' then 'klamm' when o.landschaft in ('birken', 'weinhang') then 'heide' else 'hochtal' end,
        o.landschaft) returning id into vid;$n0$ in d) = 0 then
    if position($o0$insert into villages (owner_id, name, x, y, landschaft) values (null, o.name, floor(random() * 100)::int, floor(random() * 100)::int, coalesce(o.landschaft, 'hochtal')) returning id into vid;$o0$ in d) = 0 then raise exception 'Patch dorf_anlegen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$insert into villages (owner_id, name, x, y, landschaft) values (null, o.name, floor(random() * 100)::int, floor(random() * 100)::int, coalesce(o.landschaft, 'hochtal')) returning id into vid;$o0$, $n0$insert into villages (owner_id, name, x, y, landschaft, gegend) values (null, o.name, floor(random() * 100)::int, floor(random() * 100)::int,
        case when o.landschaft in ('hochtal', 'seeufer', 'klamm', 'heide', 'urwald', 'fjord') then o.landschaft when o.landschaft in ('moor', 'aue', 'flussstadt', 'seestadt') then 'seeufer' when o.landschaft in ('kueste', 'hafen') then 'fjord' when o.landschaft = 'kalk' then 'klamm' when o.landschaft in ('birken', 'weinhang') then 'heide' else 'hochtal' end,
        o.landschaft) returning id into vid;$n0$);
  end if;
  if position($n1$order by tier, random() limit case when o.art in ('stadt', 'grossstadt') then 4 else 2 end for update skip locked loop$n1$ in d) = 0 then
    if position($o1$order by tier, random() limit 2 for update skip locked loop$o1$ in d) = 0 then raise exception 'Patch dorf_anlegen(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$order by tier, random() limit 2 for update skip locked loop$o1$, $n1$order by tier, random() limit case when o.art in ('stadt', 'grossstadt') then 4 else 2 end for update skip locked loop$n1$);
  end if;
  if position($n2$for i in 1 .. least(case when o.art in ('stadt', 'grossstadt') then 14 else 10 end, greatest(5, coalesce(o.einwohner, 10) / 3)) loop$n2$ in d) = 0 then
    if position($o2$for i in 1 .. least(10, greatest(5, coalesce(o.einwohner, 10) / 3)) loop$o2$ in d) = 0 then raise exception 'Patch dorf_anlegen(text): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$for i in 1 .. least(10, greatest(5, coalesce(o.einwohner, 10) / 3)) loop$o2$, $n2$for i in 1 .. least(case when o.art in ('stadt', 'grossstadt') then 14 else 10 end, greatest(5, coalesce(o.einwohner, 10) / 3)) loop$n2$);
  end if;
  if position($n3$  -- Wer in eine Stadt zieht, findet schon Grundgebäude und die Stadtstufe vor
  if o.art in ('stadt', 'grossstadt') then
    update villages set layout = '[["langhaus",1],["wohnhaus",3],["schmiede",4],["lagerhaus",5],["scheune",6],["wachturm",9],["gasthaus",10],["feld",13],["markt",16],["wohnhaus",21],["holzfaeller",23]]'::jsonb where id = vid;
    insert into siedlung (village_id, stufe, seit, stadtrecht) values (vid, case when o.art = 'grossstadt' then 3 else 2 end, now(), case when o.reich = 'moosherz' then 'koenig' else 'frei' end) on conflict (village_id) do nothing;
  end if;
  perform amt_init(vid);
  return vid;$n3$ in d) = 0 then
    if position($o3$  perform amt_init(vid);
  return vid;$o3$ in d) = 0 then raise exception 'Patch dorf_anlegen(text): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$  perform amt_init(vid);
  return vid;$o3$, $n3$  -- Wer in eine Stadt zieht, findet schon Grundgebäude und die Stadtstufe vor
  if o.art in ('stadt', 'grossstadt') then
    update villages set layout = '[["langhaus",1],["wohnhaus",3],["schmiede",4],["lagerhaus",5],["scheune",6],["wachturm",9],["gasthaus",10],["feld",13],["markt",16],["wohnhaus",21],["holzfaeller",23]]'::jsonb where id = vid;
    insert into siedlung (village_id, stufe, seit, stadtrecht) values (vid, case when o.art = 'grossstadt' then 3 else 2 end, now(), case when o.reich = 'moosherz' then 'koenig' else 'frei' end) on conflict (village_id) do nothing;
  end if;
  perform amt_init(vid);
  return vid;$n3$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_einziehen()'::regprocedure);
  if position($n0$if o.art not in ('dorf', 'stadt', 'grossstadt') then raise exception 'Einziehen geht nur in Dörfer und Städte.'; end if;$n0$ in d) = 0 then
    if position($o0$if o.art <> 'dorf' then raise exception 'Einziehen geht nur in Dörfer.'; end if;$o0$ in d) = 0 then raise exception 'Patch dorf_einziehen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if o.art <> 'dorf' then raise exception 'Einziehen geht nur in Dörfer.'; end if;$o0$, $n0$if o.art not in ('dorf', 'stadt', 'grossstadt') then raise exception 'Einziehen geht nur in Dörfer und Städte.'; end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_einzug_info()'::regprocedure);
  if position($n0$if o.art not in ('dorf', 'stadt', 'grossstadt') then return json_build_object('kann', false, 'grund', 'In ' || o.name || ' kann man sich nicht einfach niederlassen – das geht nur in Dörfern und Städten.'); end if;$n0$ in d) = 0 then
    if position($o0$if o.art <> 'dorf' then return json_build_object('kann', false, 'grund', 'In ' || o.name || ' kann man sich nicht einfach niederlassen – das geht nur in Dörfern.'); end if;$o0$ in d) = 0 then raise exception 'Patch dorf_einzug_info(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if o.art <> 'dorf' then return json_build_object('kann', false, 'grund', 'In ' || o.name || ' kann man sich nicht einfach niederlassen – das geht nur in Dörfern.'); end if;$o0$, $n0$if o.art not in ('dorf', 'stadt', 'grossstadt') then return json_build_object('kann', false, 'grund', 'In ' || o.name || ' kann man sich nicht einfach niederlassen – das geht nur in Dörfern und Städten.'); end if;$n0$);
  end if;
  execute d;
end $p$;

select public.wege_berechnen();