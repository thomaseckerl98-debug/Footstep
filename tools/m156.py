# Erzeugt migrations/156_fluesse_jahreszeit.sql
#  • Querfeldein kostet das 1,5-Fache der Luftlinie: man bleibt auf den Straßen, solange es nicht viel länger dauert
#  • Querfeldein nicht übers Meer und nur im Winter über zugefrorene Seen (welt_querfeld, vorgerechnet aus dem Gelände)
#  • Boote auf den Flüssen (welt_flusswege, flussab schneller als flussauf); im Winter frieren Flüsse,
#    Flussfähre und die Fähre über den Spiegelsee ein – Meeresfähren fahren immer
#  • Wechselt die Jahreszeit, rechnet wege_tick die Reisezeiten neu und meldet Eis bzw. Tauwetter
# Daten: node tools/flusswege.mjs <orte.json> (Anleger, Bootswege, Sperren)
import pathlib, sys, json
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '156_fluesse_jahreszeit.sql'
_p.clear()
D = json.load(open(sys.argv[1]))

A(r"""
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
""")

A("insert into public.welt_flusswege (a, b, kab, kba, laenge) values\n" + ",\n".join(
    f"('{w['a']}', '{w['b']}', {w['kab']}, {w['kba']}, {w['laenge']})" for w in D['flusswege']) +
  "\non conflict (a, b) do update set kab = excluded.kab, kba = excluded.kba, laenge = excluded.laenge;")
A("insert into public.welt_querfeld (a, b, gewaesser) values\n" + ",\n".join(
    f"('{s['a']}', '{s['b']}', '{s['gewaesser']}')" for s in D['sperren']) +
  "\non conflict (a, b) do update set gewaesser = excluded.gewaesser;")

A(r"""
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
""")

patch('wege_tick()', [(
  "declare w welt_wege; n int := 0; txt text;\nbegin\n",
  "declare w welt_wege; n int := 0; txt text;\nbegin\n  if wege_jahreszeit() then n := n + 1; end if;\n")])
# Die Karte bekommt Bootswege, eingefrorene Fähren und gesperrte Abkürzungen der aktuellen Jahreszeit
patch('welt_karte()', [(
  "'neu', w.herkunft = 'nutzung')), '[]'::json) from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3),",
  "'neu', w.herkunft = 'nutzung', 'friert', w.friert)), '[]'::json) from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3),\n"
  "    'jz', jahreszeit(),\n"
  "    'fluesse', (select coalesce(json_agg(json_build_object('a', f.a, 'b', f.b, 'kab', f.kab, 'kba', f.kba)), '[]'::json) from welt_flusswege f where jahreszeit() <> 'winter'),\n"
  "    'quer_gesperrt', (select coalesce(json_agg(json_build_array(q.a, q.b)), '[]'::json) from welt_querfeld q where q.gewaesser = 'meer' or jahreszeit() <> 'winter'),")])
A("select wege_berechnen();")

OUT.write_text('\n'.join(_p))
print('156', len('\n'.join(_p)))
