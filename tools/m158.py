# Erzeugt migrations/158_haltestellen.sql
#  • Führt eine Straße durch einen Ort, ist er eine Haltestelle: man kann dort auf die Straße und wieder herunter
#    (z. B. Reichsstraße Kammwacht–Furtenau durch Rußgrund und Seewinkel). welt_wege.halte = [{ort, t}] mit t = Anteil der Weglänge
#  • wege_berechnen legt die Teilstrecken zwischen den Haltestellen anteilig ins Netz; die Karte meldet Änderungen mit
# Daten: node tools/strassen_vorrechnen.mjs <orte.json> <wege.txt>
import pathlib, sys, json
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '158_haltestellen.sql'
_p.clear()
W = json.load(open(sys.argv[1]))

A("alter table public.welt_wege add column if not exists halte jsonb;")
A("update public.welt_wege w set halte = v.h::jsonb from (values\n" + ",\n".join(
    f"('{min(x['a'], x['b'])}', '{max(x['a'], x['b'])}', '{x['typ']}', '{json.dumps(x['halte'] if x['a'] < x['b'] else [dict(h, t=round(1 - h['t'], 3)) for h in reversed(x['halte'])])}')"
    for x in W if x['typ'] != 'trampel') + "\n) v(a, b, typ, h) where w.a = v.a and w.b = v.b and w.typ = v.typ;")

# Melden: auch Haltestellen (in Richtung a→b, a < b)
A(r"""
create or replace function public.wege_umweg_melden(p jsonb) returns integer language plpgsql security definer set search_path = public as $$
declare n int; x jsonb; h jsonb; dreh boolean;
begin
  if auth.uid() is null or jsonb_typeof(p) <> 'array' or jsonb_array_length(p) > 400 then return 0; end if;
  n := 0;
  for x in select * from jsonb_array_elements(p) loop
    continue when (x->>'umweg') !~ '^[0-9.]+$';
    dreh := (x->>'a') > (x->>'b');
    h := coalesce((select jsonb_agg(jsonb_build_object('ort', e->>'ort', 't', round(case when dreh then 1 - (e->>'t')::numeric else (e->>'t')::numeric end, 3)) order by case when dreh then 1 - (e->>'t')::numeric else (e->>'t')::numeric end)
      from jsonb_array_elements(case when jsonb_typeof(x->'halte') = 'array' then x->'halte' else '[]' end) e
      where (e->>'t') ~ '^[0-9.]+$' and exists (select 1 from welt_orte o where o.id = e->>'ort')), '[]');
    update welt_wege w set umweg = round(least(6, greatest(1, (x->>'umweg')::numeric)), 3), halte = h
      where w.a = least(x->>'a', x->>'b') and w.b = greatest(x->>'a', x->>'b') and w.typ = x->>'typ'
        and (w.umweg is null or abs(w.umweg - (x->>'umweg')::numeric) > 0.02
             or coalesce((select jsonb_agg(e->>'ort') from jsonb_array_elements(w.halte) e), '[]') <> coalesce((select jsonb_agg(e->>'ort') from jsonb_array_elements(h) e), '[]'));
    if found then n := n + 1; end if;
  end loop;
  if n > 0 then perform wege_berechnen(); end if;
  return n;
end $$;
grant execute on function public.wege_umweg_melden(jsonb) to authenticated;
""")
patch('wege_berechnen()', [(
  """    if w.c < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.c; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;""",
  """    if w.c < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.c; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;
  -- Haltestellen: Teilstrecken zwischen den Orten, durch die eine Straße führt (anteilig)
  for w in select ww.a, ww.b, weg_kosten(ww) c, ww.halte from welt_wege ww where ww.typ <> 'kandidat' and jsonb_typeof(ww.halte) = 'array' and jsonb_array_length(ww.halte) > 0 and not (winter and ww.friert) loop
    declare st record; vort text := w.a; vt float8 := 0;
    begin
      for st in select e->>'ort' ort, (e->>'t')::float8 t from jsonb_array_elements(w.halte) e union all select w.b, 1.0 order by 2 loop
        ii := (idx->>vort)::int; jj := (idx->>st.ort)::int;
        if ii is not null and jj is not null and ii <> jj then
          v := w.c * greatest(0, st.t - vt);
          if v < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := v; nx[(ii - 1) * n + jj] := jj; end if;
          if v < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := v; nx[(jj - 1) * n + ii] := ii; end if;
        end if;
        vort := st.ort; vt := st.t;
      end loop;
    end;
  end loop;""")])
patch('welt_karte()', [(
  "'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg)),",
  "'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg, 'halte', w.halte)),")])
A("select wege_berechnen();")
OUT.write_text('\n'.join(_p))
print('158', len('\n'.join(_p)))
