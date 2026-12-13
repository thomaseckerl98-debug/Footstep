# Erzeugt migrations/145_strassennetz.sql – Straßen mit echter Wirkung
#  • welt_wege: Grundnetz (Reichsstraßen, Landwege, Pflaster um Städte, Pfade zu Questorten), Fähren,
#    vorberechnete Kandidaten für neue Wege
#  • Reisezeiten über das Netz (Floyd–Warshall → welt_reisezeit); querfeldein bleibt immer möglich
#  • Wer reist, tritt Wege aus: Kandidat → Trampelpfad → Landweg → bei Städten Pflaster; Ungenutztes wächst zu
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '145_strassennetz.sql'
_p.clear()
A(r"""
create table if not exists public.welt_wege (
  a text not null references public.welt_orte(id), b text not null references public.welt_orte(id),
  typ text not null check (typ in ('kandidat', 'pfad', 'land', 'haupt', 'stein', 'faehre')),
  herkunft text not null default 'grund', nutzung numeric not null default 0, laenge numeric not null, seit timestamptz not null default now(),
  primary key (a, b), check (a < b));
alter table public.welt_wege enable row level security;
create table if not exists public.welt_reisezeit (a text not null, b text not null, eff numeric not null, nach text, primary key (a, b));
alter table public.welt_reisezeit enable row level security;

-- Güte einer Straße: je näher an einer Stadt, desto besser gepflegt (1 = bei der Stadt, 0 = weit draußen)
create or replace function public.weg_guete(p_a text, p_b text) returns numeric language sql stable security definer set search_path = public as $$
  select greatest(0, least(1, 1 - (coalesce((select min(sqrt(power(c.x - (a.x + b.x) / 2.0, 2) + power(c.y - (a.y + b.y) / 2.0, 2))) from welt_orte c where c.art in ('stadt', 'grossstadt')), 9999) - 600) / 1400.0))
  from welt_orte a, welt_orte b where a.id = p_a and b.id = p_b $$;
-- Kosten eines Wegstücks in „Luftlinien-Einheiten“ (querfeldein = Entfernung × 1)
create or replace function public.weg_kosten(w welt_wege) returns float8 language sql stable security definer set search_path = public as $$
  select case w.typ when 'faehre' then w.laenge * 0.55 + 400
    else w.laenge * 1.05 * case w.typ when 'stein' then 0.72 when 'haupt' then 0.80 + 0.08 * (1 - g) when 'land' then 0.86 + 0.06 * (1 - g) when 'pfad' then 0.9 else 1.0 end end
  from (select weg_guete(w.a, w.b) g) z $$;
create or replace function public.weg_name(t text) returns text language sql immutable as $$
  select case t when 'stein' then 'gepflasterte Straße' when 'haupt' then 'Reichsstraße' when 'land' then 'Landweg' when 'pfad' then 'Trampelpfad' when 'faehre' then 'Fähre' else 'querfeldein' end $$;

-- Alle Reisezeiten neu rechnen (Floyd–Warshall über alle Orte; querfeldein bis 1800 Schritt direkt)
create or replace function public.wege_berechnen() returns int language plpgsql security definer set search_path = public as $$
declare ids text[]; xs float8[]; ys float8[]; n int; d float8[]; nx int[]; i int; j int; k int; dik float8; v float8; idx jsonb := '{}'; w record; ii int; jj int;
begin
  select array_agg(id order by id), array_agg(x::float8 order by id), array_agg(y::float8 order by id) into ids, xs, ys from welt_orte;
  n := array_length(ids, 1);
  for i in 1..n loop idx := idx || jsonb_build_object(ids[i], i); end loop;
  d := array_fill(1e12::float8, array[n * n]); nx := array_fill(0, array[n * n]);
  for i in 1..n loop for j in 1..n loop
    if i = j then d[(i - 1) * n + j] := 0; nx[(i - 1) * n + j] := j;
    else v := sqrt(power(xs[i] - xs[j], 2) + power(ys[i] - ys[j], 2)); if v <= 1800 then d[(i - 1) * n + j] := v; nx[(i - 1) * n + j] := j; end if; end if;
  end loop; end loop;
  for w in select ww.a, ww.b, weg_kosten(ww) c from welt_wege ww where ww.typ <> 'kandidat' loop
    ii := (idx->>w.a)::int; jj := (idx->>w.b)::int; continue when ii is null or jj is null;
    if w.c < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := w.c; d[(jj - 1) * n + ii] := w.c; nx[(ii - 1) * n + jj] := jj; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;
  for k in 1..n loop for i in 1..n loop
    dik := d[(i - 1) * n + k]; continue when dik >= 1e12 or i = k;
    for j in 1..n loop v := dik + d[(k - 1) * n + j]; if v < d[(i - 1) * n + j] then d[(i - 1) * n + j] := v; nx[(i - 1) * n + j] := nx[(i - 1) * n + k]; end if; end loop;
  end loop; end loop;
  insert into welt_reisezeit (a, b, eff, nach)
    select ids[gi], ids[gj], round(d[(gi - 1) * n + gj]::numeric, 1), ids[nx[(gi - 1) * n + gj]] from generate_series(1, n) gi, generate_series(1, n) gj where gi <> gj and d[(gi - 1) * n + gj] < 1e12
  on conflict (a, b) do update set eff = excluded.eff, nach = excluded.nach;
  return n;
end $$;

-- Reisezeit in Minuten zu Fuß: über Straßen, Fähren oder querfeldein – was schneller ist
create or replace function public.reise_minuten(p_von text, p_nach text) returns integer language sql stable security definer set search_path = public as $$
  select greatest(10, round(coalesce((select r.eff from welt_reisezeit r where r.a = p_von and r.b = p_nach), sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2))) / 4000.0 * 240))::int
  from welt_orte a, welt_orte b where a.id = p_von and b.id = p_nach $$;

-- Wer reist, nutzt die Wege – entlang des schnellsten Wegs wird jedes Stück ein wenig ausgetreten
create or replace function public.weg_nutzen(p_a text, p_b text, p_g numeric) returns void language plpgsql security definer set search_path = public as $$
declare x text := p_a; y text; i int := 0;
begin
  if p_a is null or p_b is null or p_a = p_b then return; end if;
  while x <> p_b and i < 25 loop
    select r.nach into y from welt_reisezeit r where r.a = x and r.b = p_b; y := coalesce(y, p_b);
    update welt_wege set nutzung = nutzung + p_g where a = least(x, y) and b = greatest(x, y);
    x := y; i := i + 1;
  end loop;
end $$;
revoke execute on function public.weg_nutzen(text, text, numeric), public.wege_berechnen() from public, anon, authenticated;

create or replace function public.weg_trg_reise() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.weg_ab is distinct from old.weg_ab and new.weg_von is not null and new.weg_pos is null then
    perform weg_nutzen(new.weg_von, coalesce(new.aufenthalt, heim_ort(new.id)), 1);
  end if;
  return new;
exception when others then return new;
end $$;
drop trigger if exists weg_reise on public.profiles;
create trigger weg_reise after update of weg_ab on public.profiles for each row execute function public.weg_trg_reise();
create or replace function public.weg_trg_zug() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.art = 'handelszug' and new.ort is not null and new.ziel is not null then perform weg_nutzen(new.ort, new.ziel, 0.25); end if;
  return new;
exception when others then return new;
end $$;
drop trigger if exists weg_zug on public.welt_ereignisse;
create trigger weg_zug after insert on public.welt_ereignisse for each row execute function public.weg_trg_zug();

-- Täglich: ausgetretene Wege werden zu Pfaden, Pfade zu Landwegen, viel befahrene Wege bei Städten gepflastert;
-- was keiner mehr geht, wächst wieder zu
create or replace function public.wege_tick() returns int language plpgsql security definer set search_path = public as $$
declare w welt_wege; n int := 0; txt text;
begin
  for w in select * from welt_wege where typ = 'kandidat' and nutzung >= 8 loop
    update welt_wege set typ = 'pfad', herkunft = 'nutzung', seit = now() where a = w.a and b = w.b;
    txt := 'Zwischen ' || ort_name(w.a) || ' und ' || ort_name(w.b) || ' ist ein Trampelpfad entstanden – so oft sind Leute dort querfeldein gegangen.';
    perform welt_ereignis(w.a, 'alltag', txt, interval '2 days'); n := n + 1;
  end loop;
  for w in select * from welt_wege where typ = 'pfad' and nutzung >= 30 loop
    update welt_wege set typ = 'land', seit = now() where a = w.a and b = w.b;
    perform welt_ereignis(w.a, 'alltag', 'Der Pfad zwischen ' || ort_name(w.a) || ' und ' || ort_name(w.b) || ' ist zum Landweg geworden. Karren kommen jetzt durch.', interval '2 days'); n := n + 1;
  end loop;
  for w in select * from welt_wege where typ in ('land', 'haupt') and nutzung >= 80 and weg_guete(a, b) >= 0.65 loop
    update welt_wege set typ = 'stein', seit = now() where a = w.a and b = w.b;
    perform welt_ereignis(w.a, 'alltag', 'Die Straße zwischen ' || ort_name(w.a) || ' und ' || ort_name(w.b) || ' wird gepflastert. Man kommt jetzt deutlich schneller voran.', interval '2 days'); n := n + 1;
  end loop;
  for w in select * from welt_wege where herkunft = 'nutzung' and typ = 'pfad' and nutzung < 1.5 and seit < now() - interval '7 days' loop
    update welt_wege set typ = 'kandidat', seit = now() where a = w.a and b = w.b; n := n + 1;
  end loop;
  update welt_wege set nutzung = round(nutzung * 0.93, 3) where nutzung > 0;
  if n > 0 then perform wege_berechnen(); end if;
  return n;
exception when others then
  insert into tick_fehler (wo, text) values ('wege_tick', sqlerrm); return -1;
end $$;
revoke execute on function public.wege_tick() from public, anon, authenticated;

-- ── Grundnetz einmalig anlegen ──
do $g$
declare gr text[]; drin text[]; best record; o record; si record;
begin
  if exists (select 1 from welt_wege) then return; end if;
  -- Reichsstraßen: minimaler Spannbaum der Städte und Burgen
  select array_agg(id order by id) into gr from welt_orte where art in ('grossstadt', 'stadt', 'burg');
  drin := array[gr[1]];
  while cardinality(drin) < cardinality(gr) loop
    select a.id ai, b.id bi, sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) d into best from welt_orte a, welt_orte b
      where a.id = any(drin) and b.id = any(gr) and not b.id = any(drin) order by 3 limit 1;
    exit when best is null;
    insert into welt_wege (a, b, typ, laenge) values (least(best.ai, best.bi), greatest(best.ai, best.bi), 'haupt', best.d) on conflict do nothing;
    drin := drin || best.bi;
  end loop;
  -- Landwege: Nachbarschaftsgraph der Siedlungen (kein dritter Ort liegt näher an beiden), bis 1500
  insert into welt_wege (a, b, typ, laenge)
    select a.id, b.id, 'land', sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) from welt_orte a, welt_orte b
    where a.id < b.id and a.art in ('grossstadt', 'stadt', 'burg', 'dorf', 'kloster') and b.art in ('grossstadt', 'stadt', 'burg', 'dorf', 'kloster')
      and sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) <= 1500
      and not exists (select 1 from welt_orte c where c.id not in (a.id, b.id) and c.art in ('grossstadt', 'stadt', 'burg', 'dorf', 'kloster')
        and greatest(sqrt(power(a.x - c.x, 2) + power(a.y - c.y, 2)), sqrt(power(b.x - c.x, 2) + power(b.y - c.y, 2))) < sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)))
  on conflict do nothing;
  -- Pfade: jeder Questort zur nächsten Siedlung
  for o in select * from welt_orte where art = 'sonder' loop
    select s.id, sqrt(power(s.x - o.x, 2) + power(s.y - o.y, 2)) d into si from welt_orte s where s.art <> 'sonder' order by 2 limit 1;
    if si.id is not null then insert into welt_wege (a, b, typ, laenge) values (least(o.id, si.id), greatest(o.id, si.id), 'pfad', si.d) on conflict do nothing; end if;
  end loop;
  -- Pflaster rund um Städte
  update welt_wege w set typ = 'stein' where typ in ('haupt', 'land') and laenge <= 1200
    and exists (select 1 from welt_orte c where c.id in (w.a, w.b) and c.art in ('stadt', 'grossstadt'));
  -- Fähren über Meer, Fluss und See
  insert into welt_wege (a, b, typ, herkunft, laenge)
    select least(p.a, p.b), greatest(p.a, p.b), 'faehre', 'faehre', sqrt(power(x1.x - x2.x, 2) + power(x1.y - x2.y, 2))
    from (values ('v71', 'moewenkap'), ('moewenkap', 'salzwacht'), ('salzwacht', 'leuchtturm'), ('leuchtturm', 'tangfurt'), ('tangfurt', 'reusenwinkel'),
                 ('reusenwinkel', 'faehrhaus'), ('faehrhaus', 'moosherz'), ('v3', 'russgrund')) p(a, b)
    join welt_orte x1 on x1.id = p.a join welt_orte x2 on x2.id = p.b
  on conflict (a, b) do update set typ = 'faehre', herkunft = 'faehre';
  -- Kandidaten: wo ein Weg entstehen könnte (Nachbarschaft über alle Orte und die drei nächsten Orte, bis 1300)
  insert into welt_wege (a, b, typ, laenge)
    select a.id, b.id, 'kandidat', sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) from welt_orte a, welt_orte b
    where a.id < b.id and sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) <= 1300
      and (not exists (select 1 from welt_orte c where c.id not in (a.id, b.id)
              and greatest(sqrt(power(a.x - c.x, 2) + power(a.y - c.y, 2)), sqrt(power(b.x - c.x, 2) + power(b.y - c.y, 2))) < sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)))
        or b.id in (select c.id from welt_orte c where c.id <> a.id order by sqrt(power(a.x - c.x, 2) + power(a.y - c.y, 2)) limit 3)
        or a.id in (select c.id from welt_orte c where c.id <> b.id order by sqrt(power(b.x - c.x, 2) + power(b.y - c.y, 2)) limit 3))
  on conflict do nothing;
  perform wege_berechnen();
end $g$;
""")
patch('welt_karte()', [
  ("    'spieler', (select coalesce(json_agg(welt_spieler(",
   "    'wege', (select coalesce(json_agg(json_build_object('a', w.a, 'b', w.b, 'typ', w.typ, 'n', round(w.nutzung, 1), 'neu', w.herkunft = 'nutzung')), '[]'::json) from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3),\n"
   "    'spieler', (select coalesce(json_agg(welt_spieler("),
])
A("""
select cron.unschedule('mossheart-wege') where exists (select 1 from cron.job where jobname = 'mossheart-wege');
select cron.schedule('mossheart-wege', '53 3 * * *', 'select public.wege_tick()');
""")
OUT.write_text('-- 145: Straßennetz mit Wirkung (erzeugt von tools/m145.py)\n' + '\n'.join(_p))
print(len(OUT.read_text()))
