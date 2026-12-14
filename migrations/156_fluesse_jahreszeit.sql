
create table if not exists public.welt_flusswege (
  a text not null references public.welt_orte(id), b text not null references public.welt_orte(id),
  kab numeric not null, kba numeric not null, laenge numeric not null,
  primary key (a, b), check (a < b));
create table if not exists public.welt_querfeld (
  a text not null references public.welt_orte(id), b text not null references public.welt_orte(id),
  gewaesser text not null check (gewaesser in ('meer', 'see')), primary key (a, b), check (a < b));
create table if not exists public.welt_wege_stand (id int primary key default 1 check (id = 1), jz text, berechnet timestamptz);
alter table public.welt_flusswege enable row level security;
alter table public.welt_querfeld enable row level security;
alter table public.welt_wege_stand enable row level security;
alter table public.welt_wege add column if not exists friert boolean not null default false;
update public.welt_wege set friert = true where typ = 'faehre' and ((a, b) in (('russgrund', 'v3'), ('faehrhaus', 'moosherz')));

-- Jahreszeit wie im Spiel (Monat in Berlin): Dez–Feb Winter, Mär–Mai Frühling, Jun–Aug Sommer, Sep–Nov Herbst
create or replace function public.jahreszeit(p timestamptz default now()) returns text language sql stable as $$
  select case when m in (12, 1, 2) then 'winter' when m <= 5 then 'fruehling' when m <= 8 then 'sommer' else 'herbst' end
  from (select extract(month from p at time zone 'Europe/Berlin')::int m) z $$;

insert into public.welt_flusswege (a, b, kab, kba, laenge) values
('v10', 'v3', 1915.1, 1590.2, 2331.1),
('v10', 'v4', 1919.1, 1578.9, 2363.7),
('v10', 'wrack', 1217.1, 1237.9, 1595.6),
('v10', 'v2', 2328.6, 1777.9, 2811.7),
('faehrhaus', 'v10', 1194.7, 677.5, 1100.4),
('faehrhaus', 'v3', 1784.9, 942.9, 1791.5),
('faehrhaus', 'v4', 1788.9, 931.6, 1824.1),
('faehrhaus', 'wrack', 1087, 590.6, 1056),
('faehrhaus', 'v2', 2198.5, 1130.6, 2272.1),
('faehrhaus', 'muehle', 1612.4, 837.3, 1649.2),
('faehrhaus', 'steg', 1942.2, 967.9, 2072.9),
('faehrhaus', 'ginsterhof', 1293, 679.9, 1304.5),
('faehrhaus', 'hollerbrueck', 1439.9, 762.6, 1441.2),
('faehrhaus', 'moosherz', 681, 451.4, 488.7),
('faehrhaus', 'furtenau', 1332.7, 719.4, 1305),
('faehrhaus', 'morgenstern', 856.7, 494.1, 771.5),
('v3', 'v4', 1419.5, 1404.2, 1811.1),
('v3', 'wrack', 717.6, 1063.3, 1042.9),
('v4', 'wrack', 517.2, 878.2, 768.1),
('erlenbruch', 'v10', 1489.9, 1752.6, 2198.9),
('erlenbruch', 'faehrhaus', 842.6, 1622.5, 1659.3),
('erlenbruch', 'v3', 1315.2, 1253.1, 1646.2),
('erlenbruch', 'v4', 388.1, 310.6, 164.8),
('erlenbruch', 'wrack', 428.2, 711.7, 603.3),
('erlenbruch', 'v2', 983.7, 695.6, 915.3),
('erlenbruch', 'muehle', 1142.7, 1147.5, 1503.9),
('erlenbruch', 'steg', 727.4, 533, 716.1),
('erlenbruch', 'erzklamm', 501.2, 344.5, 333.4),
('erlenbruch', 'ginsterhof', 1588.3, 1755, 2403.1),
('erlenbruch', 'hollerbrueck', 970.2, 1072.8, 1295.9),
('erlenbruch', 'moosherz', 720.1, 1270.3, 1170.6),
('erlenbruch', 'furtenau', 367.7, 534.2, 354.3),
('erlenbruch', 'morgenstern', 1152, 1569.2, 1870.1),
('v2', 'v3', 1603.2, 1829.1, 2259.1),
('v2', 'v4', 862.1, 1072.6, 1080.1),
('v2', 'wrack', 716.1, 1287.7, 1216.1),
('muehle', 'v10', 1484.6, 1742.6, 2188.7),
('muehle', 'v3', 391.3, 324.4, 142.4),
('muehle', 'v4', 1313.9, 1231.7, 1668.7),
('muehle', 'wrack', 612, 890.8, 900.6),
('muehle', 'v2', 1723.5, 1430.7, 2116.7),
('muehle', 'steg', 1467.2, 1268, 1917.5),
('steg', 'v10', 1615.2, 2072.3, 2612.5),
('steg', 'v3', 1440.5, 1572.7, 2059.9),
('steg', 'v4', 699.4, 816.3, 880.9),
('steg', 'wrack', 553.5, 1031.4, 1016.9),
('steg', 'v2', 414.1, 320.5, 199.2),
('erzklamm', 'v10', 1612.8, 2032.2, 2532.3),
('erzklamm', 'faehrhaus', 965.5, 1902, 1992.7),
('erzklamm', 'v3', 1438.1, 1532.6, 1979.7),
('erzklamm', 'v4', 308.2, 387.4, 168.6),
('erzklamm', 'wrack', 551, 991.3, 936.7),
('erzklamm', 'v2', 1106.5, 975.2, 1248.7),
('erzklamm', 'muehle', 1265.6, 1427, 1837.3),
('erzklamm', 'steg', 850.2, 812.5, 1049.5),
('erzklamm', 'ginsterhof', 1711.1, 2034.5, 2736.5),
('erzklamm', 'hollerbrueck', 1093.1, 1352.3, 1629.3),
('erzklamm', 'moosherz', 842.9, 1549.8, 1504),
('erzklamm', 'furtenau', 490.5, 813.8, 687.7),
('erzklamm', 'morgenstern', 1274.8, 1848.8, 2203.5),
('brandenstein', 'v183', 393.9, 306.8, 185.3),
('brandenstein', 'traubenhang', 508.5, 765.7, 547.3),
('kraehenstieg', 'unkenpfuhl', 588.2, 439.8, 315.7),
('rabenfels', 'salzwacht', 725.5, 1224, 1060.6),
('ginsterhof', 'v10', 318.6, 414.6, 204.2),
('ginsterhof', 'v3', 1917.4, 1688.5, 2535.3),
('ginsterhof', 'v4', 1921.4, 1677.2, 2567.9),
('ginsterhof', 'wrack', 1219.5, 1336.3, 1799.8),
('ginsterhof', 'v2', 2331, 1876.2, 3015.9),
('ginsterhof', 'muehle', 1744.9, 1583, 2392.9),
('ginsterhof', 'steg', 2074.7, 1713.5, 2816.7),
('ginsterhof', 'hollerbrueck', 1572.4, 1508.2, 2184.9),
('ginsterhof', 'moosherz', 813.5, 1197, 1232.4),
('ginsterhof', 'morgenstern', 385.1, 635.7, 533),
('hollerbrueck', 'v10', 1409.9, 1570.1, 1980.7),
('hollerbrueck', 'v3', 572.4, 407.7, 350.4),
('hollerbrueck', 'v4', 1239.2, 1059.2, 1460.7),
('hollerbrueck', 'wrack', 537.2, 718.2, 692.6),
('hollerbrueck', 'v2', 1648.7, 1258.2, 1908.7),
('hollerbrueck', 'muehle', 399.9, 302.1, 208),
('hollerbrueck', 'steg', 1392.4, 1095.5, 1709.5),
('hollerbrueck', 'moosherz', 640, 1087.7, 952.5),
('hollerbrueck', 'morgenstern', 1071.9, 1386.7, 1651.9),
('moosherz', 'v10', 1098.7, 811.2, 1028.3),
('moosherz', 'v3', 1432.7, 820.4, 1302.8),
('moosherz', 'v4', 1436.7, 809, 1335.4),
('moosherz', 'wrack', 734.7, 468.1, 567.3),
('moosherz', 'v2', 1846.2, 1008, 1783.4),
('moosherz', 'muehle', 1260.2, 714.8, 1160.5),
('moosherz', 'steg', 1589.9, 845.3, 1584.2),
('moosherz', 'morgenstern', 760.7, 627.8, 699.4),
('furtenau', 'v10', 1366.7, 1462.9, 1844.6),
('furtenau', 'v3', 1192, 963.3, 1291.9),
('furtenau', 'v4', 700.7, 456.7, 519.1),
('furtenau', 'wrack', 305, 422, 249),
('furtenau', 'v2', 1110.2, 655.7, 967.1),
('furtenau', 'muehle', 1019.5, 857.7, 1149.6),
('furtenau', 'steg', 853.9, 493, 767.9),
('furtenau', 'ginsterhof', 1465, 1465.2, 2048.7),
('furtenau', 'hollerbrueck', 847, 783, 941.6),
('furtenau', 'moosherz', 596.8, 980.5, 816.3),
('furtenau', 'morgenstern', 1028.7, 1279.5, 1515.7),
('traubenhang', 'v183', 938.6, 594.3, 732.6),
('morgenstern', 'v10', 537.3, 382.8, 328.8),
('morgenstern', 'v3', 1731.7, 1252.3, 2002.3),
('morgenstern', 'v4', 1735.7, 1240.9, 2034.9),
('morgenstern', 'wrack', 1033.7, 900, 1266.8),
('morgenstern', 'v2', 2145.2, 1439.9, 2482.9),
('morgenstern', 'muehle', 1559.2, 1146.7, 1859.9),
('morgenstern', 'steg', 1888.9, 1277.2, 2283.7)
on conflict (a, b) do update set kab = excluded.kab, kba = excluded.kba, laenge = excluded.laenge;
insert into public.welt_querfeld (a, b, gewaesser) values
('einsiedelei', 'v10', 'see'),
('beerenhang', 'v10', 'see'),
('steinkreis', 'v10', 'see'),
('v10', 'v2', 'see'),
('erzklamm', 'v10', 'see'),
('kapelle', 'v10', 'see'),
('binsenhain', 'v10', 'see'),
('kalkgrube', 'v10', 'see'),
('einsiedelei', 'kreuzweg', 'see'),
('einsiedelei', 'v3', 'see'),
('einsiedelei', 'muehle', 'see'),
('einsiedelei', 'kraehenstieg', 'see'),
('einsiedelei', 'goldacker', 'see'),
('einsiedelei', 'ginsterhof', 'see'),
('einsiedelei', 'hollerbrueck', 'see'),
('einsiedelei', 'moosherz', 'see'),
('einsiedelei', 'morgenstern', 'see'),
('hexenkate', 'kreuzweg', 'see'),
('kreuzweg', 'v44', 'see'),
('kreuzweg', 'v183', 'see'),
('felsueberhang', 'kreuzweg', 'see'),
('beerenhang', 'kreuzweg', 'see'),
('kreuzweg', 'steinkreis', 'see'),
('adelheidsburg', 'kreuzweg', 'see'),
('kreuzweg', 'ostkammpass', 'see'),
('kapelle', 'kreuzweg', 'see'),
('koehlerei', 'v3', 'see'),
('hochalm', 'koehlerei', 'see'),
('steinbruch', 'v3', 'see'),
('hohler_baum', 'steinbruch', 'see'),
('russgrund', 'steinbruch', 'see'),
('eisgrund', 'v3', 'see'),
('eisgrund', 'hohler_baum', 'see'),
('adelheidsburg', 'eisgrund', 'see'),
('eisgrund', 'russgrund', 'see'),
('hexenkate', 'v3', 'see'),
('hexenkate', 'v4', 'see'),
('hexenkate', 'wrack', 'see'),
('hexenkate', 'steinkreis', 'see'),
('erlenbruch', 'hexenkate', 'see'),
('hexenkate', 'muehle', 'see'),
('hexenkate', 'kapelle', 'see'),
('hexenkate', 'hollerbrueck', 'see'),
('furtenau', 'hexenkate', 'see'),
('moorhain', 'v4', 'see'),
('moorhain', 'steinkreis', 'see'),
('erzklamm', 'moorhain', 'see'),
('kapelle', 'moorhain', 'see'),
('moorhain', 'traubenhang', 'see'),
('pilzlichtung', 'reusenwinkel', 'see'),
('v4', 'wachtturm', 'see'),
('erlenbruch', 'wachtturm', 'see'),
('steg', 'wachtturm', 'see'),
('erzklamm', 'wachtturm', 'see'),
('kapelle', 'wachtturm', 'see'),
('faehrhaus', 'pilzlichtung', 'see'),
('leuchtturm', 'v71', 'meer'),
('leuchtturm', 'wolfsheim', 'see'),
('leuchtturm', 'moewenkap', 'meer'),
('huegelgrab', 'weisser_pass', 'see'),
('huegelgrab', 'russgrund', 'see'),
('huegelgrab', 'kammwacht', 'see'),
('huegelgrab', 'salzwacht', 'see'),
('v3', 'v44', 'see'),
('v44', 'wrack', 'see'),
('hohlweg', 'v44', 'see'),
('muehle', 'v44', 'see'),
('kraehenstieg', 'v44', 'see'),
('goldacker', 'v44', 'see'),
('hollerbrueck', 'v44', 'see'),
('furtenau', 'v44', 'see'),
('v3', 'v4', 'see'),
('v183', 'v3', 'see'),
('felsueberhang', 'v3', 'see'),
('beerenhang', 'v3', 'see'),
('steinkreis', 'v3', 'see'),
('erlenbruch', 'v3', 'see'),
('hochalm', 'v3', 'see'),
('v2', 'v3', 'see'),
('steg', 'v3', 'see'),
('adelheidsburg', 'v3', 'see'),
('erzklamm', 'v3', 'see'),
('v3', 'weisser_pass', 'see'),
('ostkammpass', 'v3', 'see'),
('kapelle', 'v3', 'see'),
('brandenstein', 'v3', 'see'),
('russgrund', 'v3', 'see'),
('lauterquell', 'v3', 'see'),
('kalkgrube', 'v3', 'see'),
('rabenfels', 'v3', 'see'),
('v3', 'weisswacht', 'see'),
('v4', 'weisser_pass', 'see'),
('unkenpfuhl', 'v4', 'see'),
('binsenhain', 'v4', 'see'),
('russgrund', 'v4', 'see'),
('kraehenstieg', 'v4', 'see'),
('salzwacht', 'v4', 'see'),
('v4', 'wacholderhof', 'see'),
('traubenhang', 'v4', 'see'),
('muehle', 'v183', 'see'),
('felsueberhang', 'wrack', 'see'),
('felsueberhang', 'muehle', 'see'),
('felsueberhang', 'hollerbrueck', 'see'),
('felsueberhang', 'furtenau', 'see'),
('ostkammpass', 'wrack', 'see'),
('kapelle', 'wrack', 'see'),
('moewenkap', 'wrack', 'see'),
('beerenhang', 'ruine_hang', 'see'),
('beerenhang', 'muehle', 'see'),
('beerenhang', 'kraehenstieg', 'see'),
('beerenhang', 'goldacker', 'see'),
('beerenhang', 'ginsterhof', 'see'),
('beerenhang', 'hollerbrueck', 'see'),
('beerenhang', 'moosherz', 'see'),
('beerenhang', 'morgenstern', 'see'),
('muehle', 'steinkreis', 'see'),
('steinkreis', 'unkenpfuhl', 'see'),
('binsenhain', 'steinkreis', 'see'),
('kraehenstieg', 'steinkreis', 'see'),
('goldacker', 'steinkreis', 'see'),
('ginsterhof', 'steinkreis', 'see'),
('hollerbrueck', 'steinkreis', 'see'),
('steinkreis', 'wacholderhof', 'see'),
('moosherz', 'steinkreis', 'see'),
('morgenstern', 'steinkreis', 'see'),
('erlenbruch', 'weisser_pass', 'see'),
('binsenhain', 'erlenbruch', 'see'),
('erlenbruch', 'russgrund', 'see'),
('erlenbruch', 'kammwacht', 'see'),
('erlenbruch', 'salzwacht', 'see'),
('erlenbruch', 'traubenhang', 'see'),
('pilzlichtung', 'ruine_hang', 'see'),
('butterau', 'pilzlichtung', 'see'),
('hirtenrast', 'pilzlichtung', 'see'),
('moosherz', 'pilzlichtung', 'see'),
('morgenstern', 'pilzlichtung', 'see'),
('kapelle', 'ruine_hang', 'see'),
('foehrenbach', 'ruine_hang', 'see'),
('birkenrode', 'ruine_hang', 'see'),
('hohler_baum', 'wolfsheim', 'see'),
('hohler_baum', 'weisswacht', 'see'),
('adelheidsburg', 'hochalm', 'see'),
('ginsterhof', 'hochalm', 'see'),
('v2', 'weisser_pass', 'see'),
('unkenpfuhl', 'v2', 'see'),
('lauterquell', 'v2', 'see'),
('ginsterhof', 'v2', 'see'),
('hollerbrueck', 'v2', 'see'),
('v2', 'wacholderhof', 'see'),
('hohlweg', 'v71', 'see'),
('hohlweg', 'kapelle', 'see'),
('hohlweg', 'moewenkap', 'see'),
('adelheidsburg', 'muehle', 'see'),
('muehle', 'weisser_pass', 'see'),
('muehle', 'ostkammpass', 'see'),
('kapelle', 'muehle', 'see'),
('lauterquell', 'muehle', 'see'),
('steg', 'weisser_pass', 'see'),
('steg', 'unkenpfuhl', 'see'),
('russgrund', 'steg', 'see'),
('ginsterhof', 'steg', 'see'),
('steg', 'wacholderhof', 'see'),
('adelheidsburg', 'hollerbrueck', 'see'),
('erzklamm', 'weisser_pass', 'see'),
('erzklamm', 'unkenpfuhl', 'see'),
('binsenhain', 'erzklamm', 'see'),
('erzklamm', 'russgrund', 'see'),
('erzklamm', 'ginsterhof', 'see'),
('erzklamm', 'wacholderhof', 'see'),
('alte_mine', 'hirtenrast', 'see'),
('grenzstein', 'weisser_pass', 'see'),
('hollerbrueck', 'weisser_pass', 'see'),
('grenzstein', 'kapelle', 'see'),
('grenzstein', 'russgrund', 'see'),
('grenzstein', 'salzwacht', 'see'),
('furtenau', 'ostkammpass', 'see'),
('butterau', 'kapelle', 'see'),
('kapelle', 'unkenpfuhl', 'see'),
('binsenhain', 'kapelle', 'see'),
('kapelle', 'russgrund', 'see'),
('hirtenrast', 'kapelle', 'see'),
('kapelle', 'kraehenstieg', 'see'),
('goldacker', 'kapelle', 'see'),
('ginsterhof', 'kapelle', 'see'),
('hollerbrueck', 'kapelle', 'see'),
('kapelle', 'wacholderhof', 'see'),
('kapelle', 'moosherz', 'see'),
('furtenau', 'kapelle', 'see'),
('kapelle', 'traubenhang', 'see'),
('kapelle', 'morgenstern', 'see'),
('brandenstein', 'furtenau', 'see'),
('butterau', 'foehrenbach', 'see'),
('birkenrode', 'butterau', 'see'),
('russgrund', 'wolfsheim', 'see'),
('binsenhain', 'unkenpfuhl', 'see'),
('kalkgrube', 'unkenpfuhl', 'see'),
('binsenhain', 'goldacker', 'see'),
('binsenhain', 'ginsterhof', 'see'),
('binsenhain', 'wacholderhof', 'see'),
('binsenhain', 'moosherz', 'see'),
('binsenhain', 'morgenstern', 'see'),
('kraehenstieg', 'russgrund', 'see'),
('furtenau', 'russgrund', 'see'),
('foehrenbach', 'moosherz', 'see'),
('hirtenrast', 'rabenfels', 'see'),
('kalkgrube', 'lauterquell', 'see'),
('ginsterhof', 'kalkgrube', 'see'),
('hollerbrueck', 'kalkgrube', 'see'),
('kalkgrube', 'wacholderhof', 'see')
on conflict (a, b) do update set gewaesser = excluded.gewaesser;

create or replace function public.wege_berechnen()
 returns integer language plpgsql security definer set search_path to 'public' as $function$
declare ids text[]; xs float8[]; ys float8[]; n int; d float8[]; nx int[]; i int; j int; k int; dik float8; v float8; idx jsonb := '{}'; w record; ii int; jj int;
  jz text := jahreszeit(); winter boolean := jahreszeit() = 'winter'; sperr jsonb;
begin
  select array_agg(id order by id), array_agg(x::float8 order by id), array_agg(y::float8 order by id) into ids, xs, ys from welt_orte;
  n := array_length(ids, 1);
  for i in 1..n loop idx := idx || jsonb_build_object(ids[i], i); end loop;
  -- Querfeldein: Meer nie, Seen nur zugefroren
  select coalesce(jsonb_object_agg(q.a || '|' || q.b, true), '{}') into sperr from welt_querfeld q where q.gewaesser = 'meer' or not winter;
  d := array_fill(1e12::float8, array[n * n]); nx := array_fill(0, array[n * n]);
  for i in 1..n loop for j in 1..n loop
    if i = j then d[(i - 1) * n + j] := 0; nx[(i - 1) * n + j] := j;
    else v := sqrt(power(xs[i] - xs[j], 2) + power(ys[i] - ys[j], 2));
      if v <= 1800 and not (sperr ? (least(ids[i], ids[j]) || '|' || greatest(ids[i], ids[j]))) then d[(i - 1) * n + j] := v * 1.5; nx[(i - 1) * n + j] := j; end if; end if;
  end loop; end loop;
  for w in select ww.a, ww.b, weg_kosten(ww) c from welt_wege ww where ww.typ <> 'kandidat' and not (winter and ww.friert) loop
    ii := (idx->>w.a)::int; jj := (idx->>w.b)::int; continue when ii is null or jj is null;
    if w.c < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := w.c; nx[(ii - 1) * n + jj] := jj; end if;
    if w.c < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.c; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;
  -- Boote: flussab schneller als flussauf; im Winter liegen die Flüsse unter Eis
  if not winter then
    for w in select f.a, f.b, f.kab, f.kba from welt_flusswege f loop
      ii := (idx->>w.a)::int; jj := (idx->>w.b)::int; continue when ii is null or jj is null;
      if w.kab < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := w.kab; nx[(ii - 1) * n + jj] := jj; end if;
      if w.kba < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.kba; nx[(jj - 1) * n + ii] := ii; end if;
    end loop;
  end if;
  for k in 1..n loop for i in 1..n loop
    dik := d[(i - 1) * n + k]; continue when dik >= 1e12 or i = k;
    for j in 1..n loop v := dik + d[(k - 1) * n + j]; if v < d[(i - 1) * n + j] then d[(i - 1) * n + j] := v; nx[(i - 1) * n + j] := nx[(i - 1) * n + k]; end if; end loop;
  end loop; end loop;
  insert into welt_reisezeit (a, b, eff, nach)
    select ids[gi], ids[gj], round(d[(gi - 1) * n + gj]::numeric, 1), ids[nx[(gi - 1) * n + gj]] from generate_series(1, n) gi, generate_series(1, n) gj where gi <> gj and d[(gi - 1) * n + gj] < 1e12
  on conflict (a, b) do update set eff = excluded.eff, nach = excluded.nach;
  insert into welt_wege_stand (id, jz, berechnet) values (1, jz, now()) on conflict (id) do update set jz = excluded.jz, berechnet = excluded.berechnet;
  return n;
end $function$;

-- Jahreszeitenwechsel: Eis oder Tauwetter, dann Reisezeiten neu
create or replace function public.wege_jahreszeit() returns boolean language plpgsql security definer set search_path = public as $$
declare alt text := (select jz from welt_wege_stand where id = 1); neu text := jahreszeit();
begin
  if alt is not distinct from neu then return false; end if;
  perform wege_berechnen();
  if alt is null then return true; end if;
  if neu = 'winter' then
    perform welt_ereignis('v3', 'alltag', 'Der Spiegelsee ist zugefroren. Die Fähre liegt fest – man geht jetzt zu Fuß übers Eis. Auch die Flüsse tragen keine Boote mehr.', interval '3 days');
  elsif alt = 'winter' then
    perform welt_ereignis('v3', 'alltag', 'Tauwetter: Das Eis auf dem Spiegelsee bricht. Wer hinüber will, nimmt wieder die Fähre oder geht außen herum – und auf den Flüssen fahren wieder Boote.', interval '3 days');
  end if;
  return true;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.wege_tick()'::regprocedure);
  if position($n0$declare w welt_wege; n int := 0; txt text;
begin
  if wege_jahreszeit() then n := n + 1; end if;
$n0$ in d) = 0 then
    if position($o0$declare w welt_wege; n int := 0; txt text;
begin
$o0$ in d) = 0 then raise exception 'Patch wege_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare w welt_wege; n int := 0; txt text;
begin
$o0$, $n0$declare w welt_wege; n int := 0; txt text;
begin
  if wege_jahreszeit() then n := n + 1; end if;
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'neu', w.herkunft = 'nutzung', 'friert', w.friert)), '[]'::json) from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3),
    'jz', jahreszeit(),
    'fluesse', (select coalesce(json_agg(json_build_object('a', f.a, 'b', f.b, 'kab', f.kab, 'kba', f.kba)), '[]'::json) from welt_flusswege f where jahreszeit() <> 'winter'),
    'quer_gesperrt', (select coalesce(json_agg(json_build_array(q.a, q.b)), '[]'::json) from welt_querfeld q where q.gewaesser = 'meer' or jahreszeit() <> 'winter'),$n0$ in d) = 0 then
    if position($o0$'neu', w.herkunft = 'nutzung')), '[]'::json) from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3),$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'neu', w.herkunft = 'nutzung')), '[]'::json) from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3),$o0$, $n0$'neu', w.herkunft = 'nutzung', 'friert', w.friert)), '[]'::json) from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3),
    'jz', jahreszeit(),
    'fluesse', (select coalesce(json_agg(json_build_object('a', f.a, 'b', f.b, 'kab', f.kab, 'kba', f.kba)), '[]'::json) from welt_flusswege f where jahreszeit() <> 'winter'),
    'quer_gesperrt', (select coalesce(json_agg(json_build_array(q.a, q.b)), '[]'::json) from welt_querfeld q where q.gewaesser = 'meer' or jahreszeit() <> 'winter'),$n0$);
  end if;
  execute d;
end $p$;

select wege_berechnen();