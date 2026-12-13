# Erzeugt migrations/144_lehen_ferne_reichsvorteile.sql
#  1. Lehenseid auch für fernere Orte (bis etwa 100 Min.): Nachbarn haben es leichter, Ferne macht es schwerer
#     (Rat skeptischer, mehr Stärke nötig, Gemeinde zögert, ferne Lehen werden schneller unruhig)
#  2. Freie Dörfer sehen die Vorteile eines Reichs (Rastrecht, Handel, Waffenhilfe) – bedächtige und
#     zerstrittene Dörfer zögern trotzdem
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '144_lehen_ferne_reichsvorteile.sql'
_p.clear()

patch('lehen_info(text)', [
  ("jsonb_build_object('text', 'Nachbarort (höchstens etwa einen halben Tagesmarsch entfernt)' || case when d > 700 then ' – ' || o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt, erlaubt sind etwa ' || round(700 / 4000.0 * 240) || ' Min. (Laufzeit ohne Pferd)' else '' end, 'ok', d <= 700),",
   "jsonb_build_object('text', case when d <= 700 then 'Nachbarort (' || reise_minuten(heim, p_ort) || ' Min. zu Fuß) – das hilft beim Werben'"
   " when d <= 1700 then o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt: möglich, aber der Rat ist skeptischer, dein Dorf muss stärker sein und ein fernes Lehen wird schneller unruhig'"
   " else o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt – zu weit für einen Lehenseid (höchstens etwa ' || round(1700 / 4000.0 * 240) || ' Min.). Bleibt die Eroberung.' end, 'ok', d <= 1700, 'warn', d > 700 and d <= 1700),"),
])
patch('lehen_passiv(lehen_werbung)', [
  ("gruende jsonb := '[]'::jsonb;", "gruende jsonb := '[]'::jsonb; dd numeric;"),
  ("  return r || jsonb_build_object('gruende', gruende);",
   "  select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) into dd from welt_orte a, welt_orte b where a.id = p_w.heim and b.id = p_w.ort;\n"
   "  if dd <= 700 then r := jsonb_set(r, '{schutz}', to_jsonb((r->>'schutz')::int + 1)); gruende := gruende || to_jsonb('Ihr seid Nachbarn – Hilfe wäre schnell da'::text);\n"
   "  elsif dd > 1100 then r := jsonb_set(r, '{schutz}', to_jsonb((r->>'schutz')::int - 1)); gruende := gruende || to_jsonb('Ihr seid weit weg – wer hilft im Ernstfall?'::text); end if;\n"
   "  return r || jsonb_build_object('gruende', gruende);"),
])
patch('lehen_status()', [
  ("rat jsonb := '[]'::jsonb; z int; fr jsonb;", "rat jsonb := '[]'::jsonb; z int; fr jsonb; dd numeric; sf numeric;"),
  ("  kg := coalesce((select koenig_gunst from dorf_amt where village_id = mein_dorf(uid)), 50);",
   "  kg := coalesce((select koenig_gunst from dorf_amt where village_id = mein_dorf(uid)), 50);\n"
   "  select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) into dd from welt_orte a, welt_orte b where a.id = w.heim and b.id = w.ort;\n"
   "  sf := 1.3 + greatest(0, coalesce(dd, 0) - 700) / 2500.0;"),
  ("jsonb_build_object('text', 'Dein Dorf ist stark genug, um sie zu schützen', 'ok', kr >= ks * 1.3),",
   "jsonb_build_object('text', 'Dein Dorf ist stark genug, um sie zu schützen' || case when sf > 1.31 then ' (weil ihr weit weg seid, braucht es mehr: etwa ' || round(ks * sf) || ', ihr habt ' || round(kr) || ')' else '' end, 'ok', kr >= ks * sf),"),
])
patch('lehen_huldigung(text)', [
  ("dp := dipl_punkte(w.heim, w.ort); pr := greatest(0.1, least(0.95, 0.2 + dp / 60.0));",
   "dp := dipl_punkte(w.heim, w.ort); pr := greatest(0.1, least(0.95, 0.2 + dp / 60.0\n"
   "    - greatest(0, coalesce((select sqrt(power(a.x - b.x, 2) + power(a.y - b.y, 2)) from welt_orte a, welt_orte b where a.id = w.heim and b.id = w.ort), 0) - 700) / 5000.0));"),
])
patch('nebendoerfer_tick()', [
  ("           + case when o.geadelt is not null then -0.6 else 0 end;",
   "           + case when o.geadelt is not null then -0.6 else 0 end\n"
   "           -- Ferne Lehen: der Herr ist weit, die Leute fühlen sich allein gelassen\n"
   "           + greatest(0, coalesce((select sqrt(power(hh2.x - o.x, 2) + power(hh2.y - o.y, 2)) from welt_orte hh2 where hh2.id = heim_ort(o.herr)), 0) - 700) / 5000.0;"),
])
patch('reich_abwaegung(text,text,uuid)', [
  ("  -- Nähe zum nächsten Ort des Reichs",
   "  -- Freie Orte sehen, was ein Reich bringt (Rastrecht, Handel ohne Wartezeit, Waffenhilfe) – je mehr Siedlungen, desto mehr\n"
   "  if o.reich = 'frei' then\n"
   "    n := (select count(*) from welt_orte w where w.reich = p_reich and w.id <> o.id and w.art in ('dorf', 'kloster', 'stadt', 'grossstadt', 'burg'));\n"
   "    f := f || jsonb_build_object('text', 'Was ein Reich bietet: Rastrecht, Handel ohne Wartezeit, Waffenhilfe' || case when n > 0 then ' (' || n || case when n = 1 then ' Siedlung' else ' Siedlungen' end || ' gehören schon dazu)' else '' end, 'pp', least(9, 1 + 2 * n));\n"
   "    if o.wesen = 'bedaechtig' then f := f || jsonb_build_object('text', 'Man ist bedächtig und bindet sich nicht gern', 'pp', -4);\n"
   "    elsif o.wesen = 'zerstritten' then f := f || jsonb_build_object('text', 'Im Ort ist man sich uneins', 'pp', -3); end if;\n"
   "  end if;\n"
   "  -- Nähe zum nächsten Ort des Reichs"),
])
OUT.write_text('-- 144: Lehenseid für fernere Orte, Reichsvorteile für freie Orte (erzeugt von tools/m144.py)\n' + '\n'.join(_p))
print(len(OUT.read_text()))
