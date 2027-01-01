-- Wetter: Gegenden, Vorhersage, Wirkung auf Arbeit, Bau und Reisen; kein Schiff bei Sturm
-- Was welches Wetter bewirkt (Faktor auf die Arbeit je Stunde; im Mittel jeder Jahreszeit etwa 1, siehe Doku)
create table if not exists public.wetter_wirkung (art text primary key, name text not null, nahrung numeric not null, holz numeric not null, stein numeric not null, waren numeric not null, bau numeric not null, stimmung numeric not null, heizen numeric not null, reise numeric not null, sturm boolean not null, text text not null);
insert into public.wetter_wirkung values
('sonne', 'Sonnig', 1.10, 1.06, 1.06, 1.00, 1.08, 2, 0.9, 1, false, 'Auf den Feldern geht es gut voran, und alle sind ein bisschen netter zueinander.'),
('heiter', 'Heiter', 1.03, 1.03, 1.03, 1.00, 1.04, 1, 1, 1, false, 'Ein paar Wolken, sonst nichts auszusetzen.'),
('wolkig', 'Wolkig', 1.00, 1.00, 1.00, 1.00, 1.00, 0, 1, 1, false, 'Grau, aber trocken. Gutes Arbeitswetter.'),
('regen', 'Regen', 0.98, 0.90, 0.90, 1.06, 0.85, -1, 1, 1, false, 'Draußen geht es langsamer. In den Werkstätten wird dafür mehr geschafft.'),
('gewitter', 'Gewitter', 0.80, 0.75, 0.75, 1.05, 0.60, -2, 1, 1.1, true, 'Alle sind drinnen und zählen die Sekunden bis zum Donner.'),
('sturm', 'Sturm', 0.75, 0.65, 0.70, 1.05, 0.45, -3, 1.1, 1.1, true, 'Fensterläden zu. Auf dem Gerüst steht heute niemand, und kein Schiff läuft aus.'),
('nebel', 'Nebel', 0.95, 0.94, 0.96, 1.02, 0.95, -1, 1, 1, false, 'Man hört mehr, als man sieht.'),
('schnee', 'Schneefall', 0.94, 0.92, 0.92, 1.05, 0.88, 1, 1.1, 1, false, 'Die Kinder freut es. Wer draußen arbeitet, stapft.'),
('schneesturm', 'Schneesturm', 0.55, 0.35, 0.40, 1.10, 0.20, -3, 1.4, 1.2, true, 'Kaum jemand geht vor die Tür, höchstens bis ins Gasthaus. Es wird mehr Holz verheizt.'),
('hitze', 'Hitze', 0.92, 0.92, 0.90, 0.96, 0.90, 1, 1, 1, false, 'Mittags ruht das ganze Dorf im Schatten.')
on conflict (art) do update set name = excluded.name, nahrung = excluded.nahrung, holz = excluded.holz, stein = excluded.stein, waren = excluded.waren, bau = excluded.bau, stimmung = excluded.stimmung, heizen = excluded.heizen, reise = excluded.reise, sturm = excluded.sturm, text = excluded.text;
-- Das Wetter je Gegend und Stunde, drei Tage im Voraus. „front“ ist die Wetterlage, die von Westen nach Osten zieht
create table if not exists public.welt_wetter (zone text not null, std timestamptz not null, art text not null references public.wetter_wirkung(art), primary key (zone, std));
alter table public.welt_wetter enable row level security; alter table public.wetter_wirkung enable row level security;
revoke all on public.welt_wetter, public.wetter_wirkung from anon, authenticated;
create or replace function public.wetter_zone(p_x numeric, p_y numeric) returns text language sql immutable as $f$
  select case when p_x < 0 then 'inseln' when p_x > 3900 then 'osten' when p_y < 750 then 'norden' when p_y > 2000 then 'sueden' else 'mitte' end $f$;
create or replace function public.wetter_tick() returns integer language plpgsql security definer set search_path to 'public' as $f$
declare t timestamptz; bis timestamptz := date_trunc('hour', now()) + interval '84 hours'; a text; d int; jz text; st timestamptz; z record; za text; n int := 0; r numeric;
begin
  t := coalesce((select max(std) + interval '1 hour' from welt_wetter where zone = 'front'), date_trunc('hour', now()) - interval '24 hours');
  while t < bis loop
    jz := jahreszeit(t);
    select coalesce(max(w.std), '-infinity') into st from welt_wetter w join wetter_wirkung x on x.art = w.art where w.zone = 'front' and x.sturm;
    -- Zwischen zwei Stürmen liegt mindestens ein ganzer Tag, und kein Sturm dauert länger als sechs Stunden
    select q.art, q.lo + floor(random() * (q.hi - q.lo + 1))::int into a, d from (values
      ('winter', 'sonne', 20, 6, 14), ('winter', 'heiter', 18, 6, 12), ('winter', 'wolkig', 26, 5, 12), ('winter', 'schnee', 24, 4, 9), ('winter', 'nebel', 9, 3, 7), ('winter', 'schneesturm', 12, 3, 6), ('winter', 'regen', 4, 3, 6),
      ('fruehling', 'sonne', 24, 6, 14), ('fruehling', 'heiter', 24, 6, 12), ('fruehling', 'wolkig', 20, 4, 10), ('fruehling', 'regen', 23, 3, 8), ('fruehling', 'nebel', 7, 3, 6), ('fruehling', 'gewitter', 9, 2, 4),
      ('sommer', 'sonne', 36, 8, 16), ('sommer', 'heiter', 24, 6, 12), ('sommer', 'wolkig', 12, 4, 8), ('sommer', 'regen', 13, 3, 7), ('sommer', 'gewitter', 12, 2, 4), ('sommer', 'hitze', 7, 6, 10),
      ('herbst', 'sonne', 18, 6, 12), ('herbst', 'heiter', 20, 6, 12), ('herbst', 'wolkig', 22, 5, 11), ('herbst', 'regen', 22, 4, 9), ('herbst', 'nebel', 13, 3, 8), ('herbst', 'sturm', 14, 3, 6)) q(jz, art, w, lo, hi)
      where q.jz = wetter_tick.jz and not (q.art in ('schneesturm', 'gewitter', 'sturm') and st > t - interval '25 hours') order by -ln(1 - random()) / q.w limit 1;
    r := random();
    for z in select * from (values ('front', 0), ('inseln', -4), ('meer', -3), ('norden', 0), ('mitte', 0), ('sueden', 2), ('osten', 5)) v(zone, versatz) loop
      za := case
        when z.zone = 'norden' and a = 'regen' and (jz = 'winter' or (jz <> 'sommer' and r < 0.35)) then 'schnee'
        when z.zone = 'sueden' and a = 'schneesturm' then 'schnee' when z.zone = 'sueden' and a = 'wolkig' and r < 0.4 then 'heiter' when z.zone = 'sueden' and a = 'schnee' and r < 0.3 then 'wolkig'
        when z.zone = 'osten' and a = 'nebel' and r < 0.5 then 'wolkig' when z.zone = 'osten' and a = 'heiter' and r < 0.3 then 'sonne'
        when z.zone = 'meer' then case a when 'schneesturm' then 'sturm' when 'gewitter' then 'sturm' when 'schnee' then 'regen' when 'hitze' then 'sonne' else a end
        when z.zone = 'inseln' then case when a in ('schneesturm', 'sturm') then 'sturm' when a in ('schnee', 'regen') then case when r < 0.5 then 'regen' else 'wolkig' end when a = 'wolkig' then 'heiter' when a = 'gewitter' then 'gewitter' when r < 0.2 and a = 'nebel' then 'nebel' else 'sonne' end
        else a end;
      insert into welt_wetter (zone, std, art) select z.zone, t + make_interval(hours => k + z.versatz), za from generate_series(0, d - 1) k on conflict do nothing;
    end loop;
    t := t + make_interval(hours => d); n := n + d;
  end loop;
  return n;
end $f$;
create or replace function public.wetter_am(p_zone text, p_t timestamptz default now()) returns wetter_wirkung language sql stable security definer set search_path to 'public' as $f$
  select x.* from wetter_wirkung x where x.art = coalesce((select w.art from welt_wetter w where w.zone = p_zone and w.std = date_trunc('hour', p_t)), 'wolkig') $f$;
create or replace function public.wetter_zone_dorf(p_v bigint) returns text language sql stable security definer set search_path to 'public' as $f$
  select coalesce((select wetter_zone(o.x, o.y) from welt_orte o where o.village_id = p_v and o.x is not null limit 1), 'mitte') $f$;
-- ── Sturm auf See ──
alter table public.welt_reisezeit add column if not exists see boolean not null default false;
create or replace function public.see_kennzeichnen() returns void language plpgsql security definer set search_path to 'public' as $f$
declare w boolean := jahreszeit() = 'winter'; n int;
begin
  update welt_reisezeit r set see = (r.nach = r.b and exists (select 1 from welt_seewege f where f.winter = w and ((f.a = r.a and f.b = r.b and abs(f.kab - r.eff) < 1) or (f.a = r.b and f.b = r.a and abs(f.kba - r.eff) < 1))))
    where r.see or r.nach = r.b;
  loop
    update welt_reisezeit r set see = true from welt_reisezeit e, welt_reisezeit q
      where not r.see and r.nach <> r.b and e.a = r.a and e.b = r.nach and q.a = r.nach and q.b = r.b and (e.see or q.see);
    get diagnostics n = row_count; exit when n = 0;
  end loop;
end $f$;
create or replace function public.reise_see(p_a text, p_b text) returns boolean language sql stable security definer set search_path to 'public' as $f$
  select coalesce((select see from welt_reisezeit where a = p_a and b = p_b), false) $f$;
-- Früheste Abfahrt, bei der die ganze Überfahrt ohne Sturm bleibt
create or replace function public.see_frei_ab(p_ab timestamptz, p_min integer) returns timestamptz language plpgsql stable security definer set search_path to 'public' as $f$
declare t timestamptz := p_ab; s timestamptz; m interval := make_interval(mins => least(360, greatest(1, p_min)));
begin
  for s in select w.std from welt_wetter w join wetter_wirkung x on x.art = w.art where w.zone = 'meer' and x.sturm and w.std > p_ab - interval '1 hour' order by w.std loop
    if s < t + m and s + interval '1 hour' > t then t := s + interval '1 hour'; end if;
  end loop;
  return t;
end $f$;
-- Späteste Abfahrt vor einem Termin, bei der die Überfahrt ohne Sturm bleibt
create or replace function public.see_los_vor(p_los timestamptz, p_min integer) returns timestamptz language plpgsql stable security definer set search_path to 'public' as $f$
declare t timestamptz := p_los; s timestamptz; m interval := make_interval(mins => least(360, greatest(1, p_min)));
begin
  for s in select w.std from welt_wetter w join wetter_wirkung x on x.art = w.art where w.zone = 'meer' and x.sturm and w.std < p_los + m and w.std > p_los - interval '30 hours' order by w.std desc loop
    if s < t + m and s + interval '1 hour' > t then t := s - m; end if;
  end loop;
  return t;
end $f$;
create or replace function public.sturm_warten(p_a text, p_b text, p_min integer) returns integer language sql stable security definer set search_path to 'public' as $f$
  select case when reise_see(p_a, p_b) then ceil(extract(epoch from (see_frei_ab(now(), p_min) - now())) / 60)::int else 0 end $f$;
revoke all on function public.wetter_tick(), public.see_kennzeichnen(), public.wetter_am(text, timestamptz), public.wetter_zone_dorf(bigint), public.reise_see(text, text), public.see_frei_ab(timestamptz, integer), public.see_los_vor(timestamptz, integer), public.sturm_warten(text, text, integer) from public, anon, authenticated;
-- ── Anzeige: Wetter aller Gegenden als Abschnitte, dazu die Wirkung ──
create or replace function public.wetter_info() returns json language plpgsql stable security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); z text;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  z := wetter_zone_dorf(mein_dorf(uid));
  return json_build_object('zone', z, 'jetzt', now(),
    'arten', (select json_object_agg(x.art, json_build_object('name', x.name, 'text', x.text, 'nahrung', x.nahrung, 'holz', x.holz, 'stein', x.stein, 'waren', x.waren, 'bau', x.bau, 'stimmung', x.stimmung, 'heizen', x.heizen, 'reise', x.reise, 'sturm', x.sturm)) from wetter_wirkung x),
    'zonen', (select json_object_agg(y.zone, y.l) from (select g.zone, json_agg(json_build_array(g.art, g.von, g.bis) order by g.von) l from (
        select e.zone, e.art, min(e.std) von, max(e.std) + interval '1 hour' bis from (
          select w.zone, w.art, w.std, w.std - make_interval(hours => (row_number() over (partition by w.zone, w.art order by w.std))::int) gr from welt_wetter w
           where w.zone <> 'front' and w.std >= date_trunc('hour', now()) - interval '12 hours' and w.std < now() + interval '72 hours') e group by e.zone, e.art, e.gr) g group by g.zone) y));
end $f$;
revoke all on function public.wetter_info() from public, anon;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_tick(bigint)'::regprocedure);
  if position($n0$fz numeric := 1; meister boolean; wh wetter_wirkung; wz text; wv text;$n0$ in d) = 0 then
    if position($o0$fz numeric := 1; meister boolean;$o0$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$fz numeric := 1; meister boolean;$o0$, $n0$fz numeric := 1; meister boolean; wh wetter_wirkung; wz text; wv text;$n0$);
  end if;
  if position($n1$  start_at := e.tick_at; wz := wetter_zone_dorf(p_v); wv := (wetter_am(wz, e.tick_at)).art;
$n1$ in d) = 0 then
    if position($o1$  start_at := e.tick_at;
$o1$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  start_at := e.tick_at;
$o1$, $n1$  start_at := e.tick_at; wz := wetter_zone_dorf(p_v); wv := (wetter_am(wz, e.tick_at)).art;
$n1$);
  end if;
  if position($n2$    t := start_at + make_interval(hours => i);
    -- Wetter dieser Stunde: wirkt auf die Arbeit, das Heizen, den Bau und die Laune
    wh := wetter_am(wz, t);
    if wh.art is distinct from wv and wh.art in ('schneesturm', 'sturm') and t > now() - interval '12 hours' then
      perform eco_log(p_v, 'alltag', case when wh.art = 'schneesturm' then (array['Ein Schneesturm fegt über das Dorf. Kaum jemand geht vor die Tür, nur im Gasthaus brennt Licht.', 'Schneesturm! Die Läden sind zu, die Suppe steht auf dem Feuer, und die Arbeit muss warten.'])[1 + floor(random() * 2)::int]
        else (array['Ein Sturm rüttelt an den Läden. Auf dem Gerüst steht heute niemand.', 'Sturm! Zwei Hüte und ein Eimer sind schon unterwegs ins Nachbardorf.'])[1 + floor(random() * 2)::int] end, null, t);
    end if;
    wv := wh.art;
$n2$ in d) = 0 then
    if position($o2$    t := start_at + make_interval(hours => i);
$o2$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$    t := start_at + make_interval(hours => i);
$o2$, $n2$    t := start_at + make_interval(hours => i);
    -- Wetter dieser Stunde: wirkt auf die Arbeit, das Heizen, den Bau und die Laune
    wh := wetter_am(wz, t);
    if wh.art is distinct from wv and wh.art in ('schneesturm', 'sturm') and t > now() - interval '12 hours' then
      perform eco_log(p_v, 'alltag', case when wh.art = 'schneesturm' then (array['Ein Schneesturm fegt über das Dorf. Kaum jemand geht vor die Tür, nur im Gasthaus brennt Licht.', 'Schneesturm! Die Läden sind zu, die Suppe steht auf dem Feuer, und die Arbeit muss warten.'])[1 + floor(random() * 2)::int]
        else (array['Ein Sturm rüttelt an den Läden. Auf dem Gerüst steht heute niemand.', 'Sturm! Zwei Hüte und ein Eimer sind schon unterwegs ins Nachbardorf.'])[1 + floor(random() * 2)::int] end, null, t);
    end if;
    wv := wh.art;
$n2$);
  end if;
  if position($n3$* f * lf * fh * wh.holz - (r->>'heizen')::numeric * wh.heizen;$n3$ in d) = 0 then
    if position($o3$* f * lf * fh - (r->>'heizen')::numeric;$o3$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$* f * lf * fh - (r->>'heizen')::numeric;$o3$, $n3$* f * lf * fh * wh.holz - (r->>'heizen')::numeric * wh.heizen;$n3$);
  end if;
  if position($n4$* f * lf * fs * wh.stein;$n4$ in d) = 0 then
    if position($o4$* f * lf * fs;$o4$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 4 fehlt'; end if;
    d := replace(d, $o4$* f * lf * fs;$o4$, $n4$* f * lf * fs * wh.stein;$n4$);
  end if;
  if position($n5$* f * fn * wh.nahrung - (r->>'essen')::numeric$n5$ in d) = 0 then
    if position($o5$* f * fn - (r->>'essen')::numeric$o5$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 5 fehlt'; end if;
    d := replace(d, $o5$* f * fn - (r->>'essen')::numeric$o5$, $n5$* f * fn * wh.nahrung - (r->>'essen')::numeric$n5$);
  end if;
  if position($n6$* f * lf * fw * wh.waren;$n6$ in d) = 0 then
    if position($o6$* f * lf * fw;$o6$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 6 fehlt'; end if;
    d := replace(d, $o6$* f * lf * fw;$o6$, $n6$* f * lf * fw * wh.waren;$n6$);
  end if;
  if position($n7$(r->>'bau')::numeric * f * lf * wh.bau * case when siedlung_baustelle(p_v)$n7$ in d) = 0 then
    if position($o7$(r->>'bau')::numeric * f * lf * case when siedlung_baustelle(p_v)$o7$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 7 fehlt'; end if;
    d := replace(d, $o7$(r->>'bau')::numeric * f * lf * case when siedlung_baustelle(p_v)$o7$, $n7$(r->>'bau')::numeric * f * lf * wh.bau * case when siedlung_baustelle(p_v)$n7$);
  end if;
  if position($n8$else 0 end + bonus + wh.stimmung;
    target := greatest$n8$ in d) = 0 then
    if position($o8$else 0 end + bonus;
    target := greatest$o8$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 8 fehlt'; end if;
    d := replace(d, $o8$else 0 end + bonus;
    target := greatest$o8$, $n8$else 0 end + bonus + wh.stimmung;
    target := greatest$n8$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.wege_berechnen()'::regprocedure);
  if position($n0$  perform see_kennzeichnen();
  insert into welt_wege_stand (id, jz, berechnet)$n0$ in d) = 0 then
    if position($o0$  insert into welt_wege_stand (id, jz, berechnet)$o0$ in d) = 0 then raise exception 'Patch wege_berechnen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  insert into welt_wege_stand (id, jz, berechnet)$o0$, $n0$  perform see_kennzeichnen();
  insert into welt_wege_stand (id, jz, berechnet)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.rt_min(uuid, integer)'::regprocedure);
  if position($n0$greatest(1, ceil(p_m / reise_tempo(p_uid) * (wetter_am(wetter_zone_dorf(mein_dorf(p_uid)))).reise))::int end$n0$ in d) = 0 then
    if position($o0$greatest(1, ceil(p_m / reise_tempo(p_uid)))::int end$o0$ in d) = 0 then raise exception 'Patch rt_min(uuid, integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$greatest(1, ceil(p_m / reise_tempo(p_uid)))::int end$o0$, $n0$greatest(1, ceil(p_m / reise_tempo(p_uid) * (wetter_am(wetter_zone_dorf(mein_dorf(p_uid)))).reise))::int end$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_start(text)'::regprocedure);
  if position($n0$    if reise_see(l->>'von', ziel) and reise_see(l->>'nach', ziel) and sturm_warten(l->>'nach', ziel, 180) > 0 then raise exception 'Auf See zieht ein Sturm auf. Bei dem Wetter dreht kein Seemann den Kurs. Frühestens ab % Uhr geht das wieder.', to_char((now() + make_interval(mins => sturm_warten(l->>'nach', ziel, 180))) at time zone 'Europe/Berlin', 'HH24:MI'); end if;
    m := reise_umleiten_min(uid, ziel); pos$n0$ in d) = 0 then
    if position($o0$    m := reise_umleiten_min(uid, ziel); pos$o0$ in d) = 0 then raise exception 'Patch reise_start(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    m := reise_umleiten_min(uid, ziel); pos$o0$, $n0$    if reise_see(l->>'von', ziel) and reise_see(l->>'nach', ziel) and sturm_warten(l->>'nach', ziel, 180) > 0 then raise exception 'Auf See zieht ein Sturm auf. Bei dem Wetter dreht kein Seemann den Kurs. Frühestens ab % Uhr geht das wieder.', to_char((now() + make_interval(mins => sturm_warten(l->>'nach', ziel, 180))) at time zone 'Europe/Berlin', 'HH24:MI'); end if;
    m := reise_umleiten_min(uid, ziel); pos$n0$);
  end if;
  if position($n1$m := rt_min(uid, m);
    if sturm_warten(von, ziel, m) > 0 then raise exception 'Kein Seemann fährt bei Sturm. Die Schiffe liegen fest. Nächste ruhige Abfahrt: %.', to_char((now() + make_interval(mins => sturm_warten(von, ziel, m))) at time zone 'Europe/Berlin', case when (now() + make_interval(mins => sturm_warten(von, ziel, m))) at time zone 'Europe/Berlin' >= (date_trunc('day', now() at time zone 'Europe/Berlin') + interval '1 day') then '"morgen um" HH24:MI "Uhr"' else '"heute um" HH24:MI "Uhr"' end); end if;
    m := reise_rast(uid, von, ziel, m);
$n1$ in d) = 0 then
    if position($o1$m := rt_min(uid, m); m := reise_rast(uid, von, ziel, m);
$o1$ in d) = 0 then raise exception 'Patch reise_start(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$m := rt_min(uid, m); m := reise_rast(uid, von, ziel, m);
$o1$, $n1$m := rt_min(uid, m);
    if sturm_warten(von, ziel, m) > 0 then raise exception 'Kein Seemann fährt bei Sturm. Die Schiffe liegen fest. Nächste ruhige Abfahrt: %.', to_char((now() + make_interval(mins => sturm_warten(von, ziel, m))) at time zone 'Europe/Berlin', case when (now() + make_interval(mins => sturm_warten(von, ziel, m))) at time zone 'Europe/Berlin' >= (date_trunc('day', now() at time zone 'Europe/Berlin') + interval '1 day') then '"morgen um" HH24:MI "Uhr"' else '"heute um" HH24:MI "Uhr"' end); end if;
    m := reise_rast(uid, von, ziel, m);
$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_ziele()'::regprocedure);
  if position($n0$json_build_object('id', o.id, 'name', o.name, 'art', o.art, 'see', reise_see(coalesce(von, l->>'nach'), o.id), 'sturm_ab', case when von is not null and reise_see(von, o.id) and sturm_warten(von, o.id, reise_minuten(von, o.id)) > 0 then see_frei_ab(now(), reise_minuten(von, o.id)) end,$n0$ in d) = 0 then
    if position($o0$json_build_object('id', o.id, 'name', o.name, 'art', o.art,$o0$ in d) = 0 then raise exception 'Patch reise_ziele(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$json_build_object('id', o.id, 'name', o.name, 'art', o.art,$o0$, $n0$json_build_object('id', o.id, 'name', o.name, 'art', o.art, 'see', reise_see(coalesce(von, l->>'nach'), o.id), 'sturm_ab', case when von is not null and reise_see(von, o.id) and sturm_warten(von, o.id, reise_minuten(von, o.id)) > 0 then see_frei_ab(now(), reise_minuten(von, o.id)) end,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_autoreise_tick()'::regprocedure);
  if position($n0$los := r.prep_bis - make_interval(mins => m + 10);
      -- Geht es übers Meer, wird vor dem Sturm abgelegt
      if reise_see(coalesce(l->>'ort', l->>'nach', heim_ort(r.uid)), r.ort) then los := see_los_vor(los, m); end if;
      hq$n0$ in d) = 0 then
    if position($o0$los := r.prep_bis - make_interval(mins => m + 10); hq$o0$ in d) = 0 then raise exception 'Patch schlacht_autoreise_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$los := r.prep_bis - make_interval(mins => m + 10); hq$o0$, $n0$los := r.prep_bis - make_interval(mins => m + 10);
      -- Geht es übers Meer, wird vor dem Sturm abgelegt
      if reise_see(coalesce(l->>'ort', l->>'nach', heim_ort(r.uid)), r.ort) then los := see_los_vor(los, m); end if;
      hq$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.handel_dauer(text, text)'::regprocedure);
  if position($n0$  -- Bei Sturm warten die Schiffe im Hafen
  select make_interval(hours => case when reise_see(p_a, p_b) then (select count(*)::int from welt_wetter w join wetter_wirkung x on x.art = w.art where w.zone = 'meer' and x.sturm and w.std between now() - interval '1 hour' and now() + interval '14 hours') else 0 end) + make_interval(mins => round($n0$ in d) = 0 then
    if position($o0$  select make_interval(mins => round($o0$ in d) = 0 then raise exception 'Patch handel_dauer(text, text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  select make_interval(mins => round($o0$, $n0$  -- Bei Sturm warten die Schiffe im Hafen
  select make_interval(hours => case when reise_see(p_a, p_b) then (select count(*)::int from welt_wetter w join wetter_wirkung x on x.art = w.art where w.zone = 'meer' and x.sturm and w.std between now() - interval '1 hour' and now() + interval '14 hours') else 0 end) + make_interval(mins => round($n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.hilfe_senden(uuid, jsonb, jsonb, bigint[], text)'::regprocedure);
  if position($n0$min := greatest(10, rt_min(uid, reise_minuten(v_von, v_nach))); min := min + sturm_warten(v_von, v_nach, min);$n0$ in d) = 0 then
    if position($o0$min := greatest(10, rt_min(uid, reise_minuten(v_von, v_nach)));$o0$ in d) = 0 then raise exception 'Patch hilfe_senden(uuid, jsonb, jsonb, bigint[], text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$min := greatest(10, rt_min(uid, reise_minuten(v_von, v_nach)));$o0$, $n0$min := greatest(10, rt_min(uid, reise_minuten(v_von, v_nach))); min := min + sturm_warten(v_von, v_nach, min);$n0$);
  end if;
  execute d;
end $p$;

do $n$ begin
  perform wetter_tick(); perform see_kennzeichnen();
  if not exists (select 1 from cron.job where jobname = 'mossheart-wetter') then perform cron.schedule('mossheart-wetter', '2 * * * *', 'select public.wetter_tick()'); end if;
end $n$;