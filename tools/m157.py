# Erzeugt migrations/157_wege_umweg_winter.sql
#  • Jeder Weg hat seine echte Länge (umweg = gezeichnete Weglänge / Luftlinie, aus game/strassen.js):
#    kurvige Bergwege kosten mehr Zeit als gerade Straßen. Normiert je Wegart, damit die Reisezeiten im Schnitt bleiben.
#  • Die Karte meldet geänderte Längen selbst (wege_umweg_melden), z. B. wenn ein neuer Pfad entsteht oder gepflastert wird
#  • Winter: Schnee auf Pfaden (+15 %), Landwegen (+5 %) und querfeldein (+15 %); Pflaster und Reichsstraßen sind geräumt
#  • welt_karte liefert die Kosten je Weg mit, damit die Karte genau wie der Server rechnet
# Daten: node tools/strassen_vorrechnen.mjs <orte.json> <wege.txt>
import pathlib, sys, json
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '157_wege_umweg_winter.sql'
_p.clear()
W = json.load(open(sys.argv[1]))

A(r"""
alter table public.welt_wege add column if not exists umweg numeric;

create or replace function public.weg_kosten(w welt_wege)
 returns double precision language sql stable security definer set search_path to 'public' as $function$
  select case w.typ when 'faehre' then w.laenge * 0.55 * coalesce(least(w.umweg, 6) / 1.37, 1) + 400
    else w.laenge * 1.05
      * case w.typ when 'stein' then 0.72 when 'haupt' then 0.80 + 0.08 * (1 - g) when 'land' then 0.86 + 0.06 * (1 - g) when 'pfad' then 0.9 else 1.0 end
      * coalesce(least(w.umweg, 6) / case w.typ when 'stein' then 1.07 when 'haupt' then 1.05 when 'land' then 1.25 when 'pfad' then 1.4 else 1.3 end, 1)
      * case when jahreszeit() = 'winter' then case w.typ when 'pfad' then 1.15 when 'land' then 1.05 when 'kandidat' then 1.15 else 1 end else 1 end
    end
  from (select weg_guete(w.a, w.b) g) z $function$;

create or replace function public.wege_umweg_melden(p jsonb) returns integer language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null or jsonb_typeof(p) <> 'array' or jsonb_array_length(p) > 400 then return 0; end if;
  update welt_wege w set umweg = round(least(6, greatest(1, (x->>'umweg')::numeric)), 3)
    from jsonb_array_elements(p) x
    where w.a = least(x->>'a', x->>'b') and w.b = greatest(x->>'a', x->>'b') and w.typ = x->>'typ'
      and (x->>'umweg') ~ '^[0-9.]+$' and (w.umweg is null or abs(w.umweg - (x->>'umweg')::numeric) > 0.02);
  get diagnostics n = row_count;
  if n > 0 then perform wege_berechnen(); end if;
  return n;
end $$;
grant execute on function public.wege_umweg_melden(jsonb) to authenticated;
""")
A("update public.welt_wege w set umweg = v.u from (values\n" + ",\n".join(
    f"('{min(x['a'], x['b'])}', '{max(x['a'], x['b'])}', '{x['typ']}', {x['umweg']})" for x in W if x['typ'] != 'trampel') +
  "\n) v(a, b, typ, u) where w.a = v.a and w.b = v.b and w.typ = v.typ;")

# Querfeldein im Schnee langsamer
patch('wege_berechnen()', [
  ("jz text := jahreszeit(); winter boolean := jahreszeit() = 'winter'; sperr jsonb;",
   "jz text := jahreszeit(); winter boolean := jahreszeit() = 'winter'; sperr jsonb; qf float8 := case when jahreszeit() = 'winter' then 1.725 else 1.5 end;"),
  ("d[(i - 1) * n + j] := v * 1.5;", "d[(i - 1) * n + j] := v * qf;")])
patch('welt_karte()', [(
  "'neu', w.herkunft = 'nutzung', 'friert', w.friert)),",
  "'neu', w.herkunft = 'nutzung', 'friert', w.friert, 'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg)),")])
A("select wege_berechnen();")

OUT.write_text('\n'.join(_p))
print('157', len('\n'.join(_p)))
