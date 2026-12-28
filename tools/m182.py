# Erzeugt migrations/182_bevoelkerung_wachstum.sql
# Schritt 2 des Umbaus „Zähler pro Dorf“:
# 1) eco_rates: unbenannte Bewohner (dorf_bevoelkerung.masse) zählen als Bewohner, mit denselben Pro-Kopf-Werten
#    wie eine Zeile (Essen, Holz, Wohnraum, Stimmung). Damit folgen Verbrauch und Wohnraumgrenze automatisch.
# 2) eco_zuzug: Ein unbenannter Zuzug erhöht die Masse statt eine neue Zeile anzulegen. Rückgabe 0 (kein Name).
# 3) eco_tick: Muss jemand wegen Hunger gehen und ist keine benannte Person da, sinkt die Masse um 1.
import pathlib
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '182_bevoelkerung_wachstum.sql'
_p.clear()

patch('eco_rates(bigint,text)', [
    ("  essen := cnt * 0.3 * (1 - (bon->>'essen')::numeric);",
     "  cnt := cnt + coalesce((select round(masse)::int from dorf_bevoelkerung where village_id = p_v), 0);\n"
     "  ph := ph + 0.02 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);\n"
     "  pn := pn + 0.08 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);\n"
     "  pw := pw - 0.006 * coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0);\n"
     "  essen := cnt * 0.3 * (1 - (bon->>'essen')::numeric);"),
])

patch('eco_zuzug(bigint,timestamptz,bigint)', [
    ("      nid := npc_neu_namenlos(p_v);\n"
     "      update village_eco set zuzug_at = p_at where village_id = p_v;\n"
     "      perform eco_log(p_v, 'zuzug', npc_label(nid, true) || ' ist ins Dorf gezogen.', nid, p_at);\n"
     "      return nid;",
     "      insert into dorf_bevoelkerung (village_id, masse) values (p_v, 1)\n"
     "        on conflict (village_id) do update set masse = dorf_bevoelkerung.masse + 1;\n"
     "      update village_eco set zuzug_at = p_at where village_id = p_v;\n"
     "      perform eco_log(p_v, 'zuzug', 'Ein Neuankömmling ist ins Dorf gezogen.', null, p_at);\n"
     "      return 0;"),
])

patch('eco_tick(bigint)', [
    ("      hunger := 0; weg := true;",
     "      if w.id is null then\n"
     "        update dorf_bevoelkerung set masse = greatest(0, masse - 1) where village_id = p_v;\n"
     "        perform eco_log(p_v, 'wegzug', 'Ein Bewohner hat das Dorf vor dem Hunger verlassen.', null, t);\n"
     "      end if;\n"
     "      hunger := 0; weg := true;"),
])

OUT.write_text('\n'.join(_p) + '\n')
