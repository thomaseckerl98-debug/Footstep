-- Umplanen unterwegs: immer vom aktuellen Punkt weiter
-- Der gezeichnete Weg eines Reisenden (Straßen, Flüsse, Kurs übers Meer). Die Karte rechnet ihn und meldet ihn einmal je Reise;
-- pts = [[x, y, Anteil am Weg 0..1, 0 Land | 1 Fluss | 2 Meer], …]. Ohne Meldung gilt wie früher die gerade Linie.
create table if not exists public.reise_strecken (player_id uuid primary key references public.profiles(id) on delete cascade, x0 numeric not null, y0 numeric not null, x1 numeric not null, y1 numeric not null, pts jsonb not null, at timestamptz not null default now());
alter table public.reise_strecken enable row level security;
revoke all on public.reise_strecken from anon, authenticated;
-- Orte mit kurzem Weg ans Meer (Inseln und Küste); neue Küstenorte hier mit anlegen
alter table public.welt_orte add column if not exists am_meer boolean not null default false;
update public.welt_orte set am_meer = true where id in ('faehrhaus', 'leuchtturm', 'moewenkap', 'reusenwinkel', 'salzwacht', 'tangfurt', 'v71', 'heuhagen', 'wehrhaven', 'morgendeich', 'salzwiesen', 'moewenwarft', 'teerhafen', 'sonnhafen', 'nebelterrassen', 'mandelgrund', 'zitronenbucht', 'aschreben', 'purpurstrand', 'lorbeerhain', 'klippennest', 'hakenbucht', 'rumpfheim', 'schlupfloch', 'teerfass', 'salzauge', 'duenenruh', 'heisse_quellen', 'goldstrand', 'bunter_markt', 'lavaroehre', 'kraterrand', 'schwarzer_strand', 'alter_lorbeer', 'gallionsfigur');

create or replace function public.reise_strecke(p_von jsonb, p_nach jsonb, p_pts jsonb) returns boolean language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); n int; x0 numeric; y0 numeric; x1 numeric; y1 numeric; lang numeric; luft numeric; q jsonb;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if jsonb_typeof(p_pts) is distinct from 'array' or jsonb_typeof(p_von) is distinct from 'array' or jsonb_typeof(p_nach) is distinct from 'array' then return false; end if;
  n := jsonb_array_length(p_pts); if n < 2 or n > 260 then return false; end if;
  x0 := (p_von->>0)::numeric; y0 := (p_von->>1)::numeric; x1 := (p_nach->>0)::numeric; y1 := (p_nach->>1)::numeric; luft := sqrt(power(x1 - x0, 2) + power(y1 - y0, 2));
  -- Anfang und Ende müssen stimmen, die Anteile steigen, und der Weg darf kein beliebiger Umweg sein
  if exists (select 1 from (select (e->>0)::numeric x, (e->>1)::numeric y, (e->>2)::numeric t, (e->>3)::int k, lag((e->>2)::numeric) over (order by i) vt, i from jsonb_array_elements(p_pts) with ordinality z(e, i)) s
     where s.x is null or s.y is null or s.t is null or s.k is null or s.k not in (0, 1, 2) or s.t < coalesce(s.vt, 0) or s.t > 1 or (s.i = 1 and (abs(s.x - x0) > 40 or abs(s.y - y0) > 40 or s.t > 0.001)) or (s.i = n and (abs(s.x - x1) > 40 or abs(s.y - y1) > 40 or s.t < 0.999))) then return false; end if;
  select sum(sqrt(power(s.x - s.vx, 2) + power(s.y - s.vy, 2))) into lang from (select (e->>0)::numeric x, (e->>1)::numeric y, lag((e->>0)::numeric) over (order by i) vx, lag((e->>1)::numeric) over (order by i) vy from jsonb_array_elements(p_pts) with ordinality z(e, i)) s;
  if lang > luft * 4 + 3000 then return false; end if;
  insert into reise_strecken (player_id, x0, y0, x1, y1, pts, at) values (uid, x0, y0, x1, y1, p_pts, now())
    on conflict (player_id) do update set x0 = excluded.x0, y0 = excluded.y0, x1 = excluded.x1, y1 = excluded.y1, pts = excluded.pts, at = excluded.at;
  return true;
exception when invalid_text_representation or numeric_value_out_of_range then return false;
end $f$;
revoke all on function public.reise_strecke(jsonb, jsonb, jsonb) from public, anon; grant execute on function public.reise_strecke(jsonb, jsonb, jsonb) to authenticated;

-- Wo steht man nach dem Anteil p_t auf dem Weg von (x0,y0) nach (x1,y1)? k = 0 Land, 1 Fluss, 2 Meer; ohne gemeldeten Weg die gerade Linie
create or replace function public.strecke_punkt(p_uid uuid, p_x0 numeric, p_y0 numeric, p_x1 numeric, p_y1 numeric, p_t numeric) returns jsonb language plpgsql stable security definer set search_path to 'public' as $f$
declare s reise_strecken; a record; ft numeric := least(1, greatest(0, coalesce(p_t, 0))); u numeric;
begin
  select * into s from reise_strecken r where r.player_id = p_uid and abs(r.x0 - p_x0) < 3 and abs(r.y0 - p_y0) < 3 and abs(r.x1 - p_x1) < 3 and abs(r.y1 - p_y1) < 3;
  if s.player_id is not null then
    select * into a from (select (e->>0)::numeric x, (e->>1)::numeric y, (e->>2)::numeric t, (e->>3)::int k, lead((e->>0)::numeric) over (order by i) nx, lead((e->>1)::numeric) over (order by i) ny, lead((e->>2)::numeric) over (order by i) nt from jsonb_array_elements(s.pts) with ordinality z(e, i)) q
      where q.nt is not null and q.nt >= ft order by q.t limit 1;
    if a.x is not null then u := case when a.nt > a.t then greatest(0, least(1, (ft - a.t) / (a.nt - a.t))) else 0 end;
      return jsonb_build_object('x', round(a.x + (a.nx - a.x) * u), 'y', round(a.y + (a.ny - a.y) * u), 'k', a.k); end if;
  end if;
  return jsonb_build_object('x', round(p_x0 + (p_x1 - p_x0) * ft), 'y', round(p_y0 + (p_y1 - p_y0) * ft));
end $f$;
revoke all on function public.strecke_punkt(uuid, numeric, numeric, numeric, numeric, numeric) from public, anon, authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_jetzt_pos(uuid)'::regprocedure);
  if position($n0$  return strecke_punkt(p_uid, sx, sy, b.x, b.y, f);$n0$ in d) = 0 then
    if position($o0$  return jsonb_build_object('x', round(sx + (b.x - sx) * f), 'y', round(sy + (b.y - sy) * f));$o0$ in d) = 0 then raise exception 'Patch reise_jetzt_pos(uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  return jsonb_build_object('x', round(sx + (b.x - sx) * f), 'y', round(sy + (b.y - sy) * f));$o0$, $n0$  return strecke_punkt(p_uid, sx, sy, b.x, b.y, f);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.spieler_kartenpos(uuid)'::regprocedure);
  if position($n0$    return strecke_punkt(p_uid, a.x, a.y, b.x, b.y, f);$n0$ in d) = 0 then
    if position($o0$    return jsonb_build_object('x', round(a.x + (b.x - a.x) * f), 'y', round(a.y + (b.y - a.y) * f));$o0$ in d) = 0 then raise exception 'Patch spieler_kartenpos(uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    return jsonb_build_object('x', round(a.x + (b.x - a.x) * f), 'y', round(a.y + (b.y - a.y) * f));$o0$, $n0$    return strecke_punkt(p_uid, a.x, a.y, b.x, b.y, f);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_jetzt_pos(bigint)'::regprocedure);
  if position($n0$  return strecke_punkt((select player_id from quest_runs where id = p_run), (l->>'ax')::numeric, (l->>'ay')::numeric, (l->>'zx')::numeric, (l->>'zy')::numeric, u);$n0$ in d) = 0 then
    if position($o0$  return q_lage_pos(l, u);$o0$ in d) = 0 then raise exception 'Patch q_jetzt_pos(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  return q_lage_pos(l, u);$o0$, $n0$  return strecke_punkt((select player_id from quest_runs where id = p_run), (l->>'ax')::numeric, (l->>'ay')::numeric, (l->>'zx')::numeric, (l->>'zy')::numeric, u);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.anwerbung_lage(bigint)'::regprocedure);
  if position($n0$'pos', strecke_punkt(a.player_id, round(px), round(py), po.x, po.y, t)$n0$ in d) = 0 then
    if position($o0$'pos', jsonb_build_object('x', round(px + (po.x - px) * t), 'y', round(py + (po.y - py) * t))$o0$ in d) = 0 then raise exception 'Patch anwerbung_lage(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'pos', jsonb_build_object('x', round(px + (po.x - px) * t), 'y', round(py + (po.y - py) * t))$o0$, $n0$'pos', strecke_punkt(a.player_id, round(px), round(py), po.x, po.y, t)$n0$);
  end if;
  if position($n1$'pos', strecke_punkt(a.player_id, round(px), round(py), hx.x, hx.y, t)$n1$ in d) = 0 then
    if position($o1$'pos', jsonb_build_object('x', round(px + (hx.x - px) * t), 'y', round(py + (hx.y - py) * t))$o1$ in d) = 0 then raise exception 'Patch anwerbung_lage(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'pos', jsonb_build_object('x', round(px + (hx.x - px) * t), 'y', round(py + (hx.y - py) * t))$o1$, $n1$'pos', strecke_punkt(a.player_id, round(px), round(py), hx.x, hx.y, t)$n1$);
  end if;
  execute d;
end $p$;

-- Reisezeit von der jetzigen Stelle zu jedem Ort (eine Rechnung für alle Ziele)
create or replace function public.reise_umleiten_alle(p_uid uuid) returns table(ziel text, m integer) language plpgsql stable security definer set search_path to 'public' as $f$
#variable_conflict use_column
declare p profiles; heim text := heim_ort(p_uid); nach welt_orte; vo welt_orte; pos jsonb; px numeric; py numeric; k int; f numeric; voll numeric; fac numeric; w boolean := jahreszeit() = 'winter'; linie jsonb;
begin
  select * into p from profiles where id = p_uid;
  if p.weg_bis is null or p.weg_bis <= now() then return; end if;
  select * into nach from welt_orte where id = coalesce(p.aufenthalt, heim); select * into vo from welt_orte where id = p.weg_von;
  pos := reise_jetzt_pos(p_uid); px := (pos->>'x')::numeric; py := (pos->>'y')::numeric; k := coalesce((pos->>'k')::int, 0); if px is null then return; end if;
  f := least(1, greatest(0, extract(epoch from (now() - p.weg_ab)) / greatest(1, extract(epoch from (p.weg_bis - p.weg_ab)))));
  voll := greatest(1, extract(epoch from (p.weg_bis - p.weg_ab)) / 60) * case when nach.id = heim then 2 else 1 end; -- heimwärts zählt jeder Weg halb
  fac := rt_min(p_uid, 1000) / 1000.0 * 0.06; -- Minuten je Wegekosten, mit Reittier und Wetter
  linie := (select r.pts from reise_strecken r where r.player_id = p_uid and abs(r.x1 - nach.x) < 3 and abs(r.y1 - nach.y) < 3);
  return query
  with an as ( -- von hier zu einem ersten Ort
    select nach.id o, (1 - f) * voll c
    union all select vo.id, f * voll where p.weg_pos is null and vo.id is not null
    union all (select w1.id, sqrt(power(w1.x - px, 2) + power(w1.y - py, 2)) * (case when w then 1.35 else 1.2 end) * fac from welt_orte w1
      where k <> 2 and w1.x is not null and (w1.x < 0) = (px < 0) order by 2 limit 6)
    union all select w1.id, (sqrt(power(w1.x - px, 2) + power(w1.y - py, 2)) * 0.56 + 60) * fac from welt_orte w1 where k = 2 and w1.am_meer
    union all select w1.id, min(((e->>2)::numeric - f) * voll + sqrt(power(w1.x - (e->>0)::numeric, 2) + power(w1.y - (e->>1)::numeric, 2)) * 1.5 * fac) -- Orte, an denen das Boot noch vorbeikommt
      from jsonb_array_elements(linie) e, welt_orte w1 where k = 1 and (e->>2)::numeric >= f and (e->>3)::int = 1 and abs(w1.x - (e->>0)::numeric) < 170 and abs(w1.y - (e->>1)::numeric) < 170 group by w1.id
  ), best as (select an.o, min(an.c) c from an group by an.o),
  z as (
    select r.b zb, min(best.c + r.eff * fac) c from best join welt_reisezeit r on r.a = best.o group by r.b
    union all select best.o, best.c from best
    -- Noch an Land oder auf dem Fluss und beide Ziele liegen über See: der Weg bis ans Meer ist derselbe
    union all select q.zb, greatest(q.c * fac - f * voll, sqrt(power(o.x - px, 2) + power(o.y - py, 2)) * 0.5 * fac) from (
        select case when g.a = vo.id then g.b else g.a end zb, case when g.a = vo.id then g.kab else g.kba end c from welt_seewege g where g.winter = w and vo.id in (g.a, g.b)) q join welt_orte o on o.id = q.zb
      where k <> 2 and linie is not null and p.weg_pos is null and exists (select 1 from welt_seewege g where g.winter = w and g.a = least(vo.id, nach.id) and g.b = greatest(vo.id, nach.id))
  )
  select z.zb, greatest(1, round(min(z.c) * case when z.zb = heim then 0.5 else 1 end))::int from z group by z.zb;
end $f$;
revoke all on function public.reise_umleiten_alle(uuid) from public, anon, authenticated;
create or replace function public.reise_umleiten_min(p_uid uuid, p_ziel text) returns integer language sql stable security definer set search_path to 'public' as $f$
  select u.m from reise_umleiten_alle(p_uid) u where u.ziel = p_ziel $f$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_ziele()'::regprocedure);
  if position($n0$declare l json; von text; heim text; weg boolean; um jsonb;$n0$ in d) = 0 then
    if position($o0$declare l json; von text; heim text; weg boolean;$o0$ in d) = 0 then raise exception 'Patch reise_ziele(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare l json; von text; heim text; weg boolean;$o0$, $n0$declare l json; von text; heim text; weg boolean; um jsonb;$n0$);
  end if;
  if position($n1$  if weg then select jsonb_object_agg(u.ziel, u.m) into um from reise_umleiten_alle(auth.uid()) u; end if;
  return json_build_object('zustand', l->>'zustand', 'von', von,$n1$ in d) = 0 then
    if position($o1$  return json_build_object('zustand', l->>'zustand', 'von', von,$o1$ in d) = 0 then raise exception 'Patch reise_ziele(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  return json_build_object('zustand', l->>'zustand', 'von', von,$o1$, $n1$  if weg then select jsonb_object_agg(u.ziel, u.m) into um from reise_umleiten_alle(auth.uid()) u; end if;
  return json_build_object('zustand', l->>'zustand', 'von', von,$n1$);
  end if;
  if position($n2$'minuten', case when weg then (um->>o.id)::int$n2$ in d) = 0 then
    if position($o2$'minuten', case when weg then reise_umleiten_min(auth.uid(), o.id)$o2$ in d) = 0 then raise exception 'Patch reise_ziele(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'minuten', case when weg then reise_umleiten_min(auth.uid(), o.id)$o2$, $n2$'minuten', case when weg then (um->>o.id)::int$n2$);
  end if;
  if position($n3$case when weg then (um->>o.id)::int when von is null then 0$n3$ in d) = 0 then
    if position($o3$case when weg then reise_umleiten_min(auth.uid(), o.id) when von is null then 0$o3$ in d) = 0 then raise exception 'Patch reise_ziele(): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$case when weg then reise_umleiten_min(auth.uid(), o.id) when von is null then 0$o3$, $n3$case when weg then (um->>o.id)::int when von is null then 0$n3$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_start(text)'::regprocedure);
  if position($n0$    m := reise_umleiten_min(uid, ziel); pos := reise_jetzt_pos(uid); von := l->>'von';
    if m is null or pos is null then raise exception 'Dorthin führt von hier kein Weg.'; end if;$n0$ in d) = 0 then
    if position($o0$    m := reise_umleiten_min(uid, ziel); pos := reise_jetzt_pos(uid); von := l->>'von';$o0$ in d) = 0 then raise exception 'Patch reise_start(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    m := reise_umleiten_min(uid, ziel); pos := reise_jetzt_pos(uid); von := l->>'von';$o0$, $n0$    m := reise_umleiten_min(uid, ziel); pos := reise_jetzt_pos(uid); von := l->>'von';
    if m is null or pos is null then raise exception 'Dorthin führt von hier kein Weg.'; end if;$n0$);
  end if;
  execute d;
end $p$;
