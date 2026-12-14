# Erzeugt migrations/147_krieg_kein_ki_angriff_aus_spielerreich.sql
# Kriegsschlachten der KI starten nie aus einem Spieler-Reich (der Spieler entscheidet selbst, wann und wo er angreift).
# Hat eine Seite nur Spieler-Reiche, greift in dieser Runde die andere Seite an.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '147_krieg_kein_ki_angriff_aus_spielerreich.sql'
_p.clear()
patch('krieg_schlacht(bigint)', [
  ("declare k welt_kriege; seite_a boolean; ar_l text[]; vr_l text[];", "declare k welt_kriege; seite_a boolean; ar_l text[]; vr_l text[]; ar_ki text[];"),
  ("  vr_l := case when seite_a then k.b_reich || k.b_mit else k.a_reich || k.a_mit end;\n",
   "  vr_l := case when seite_a then k.b_reich || k.b_mit else k.a_reich || k.a_mit end;\n"
   "  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an\n"
   "  select coalesce(array_agg(id), '{}') into ar_ki from welt_reiche where id = any(ar_l) and gruender is null;\n"
   "  if cardinality(ar_ki) = 0 then\n"
   "    select vr_l, ar_l into ar_l, vr_l;\n"
   "    select coalesce(array_agg(id), '{}') into ar_ki from welt_reiche where id = any(ar_l) and gruender is null;\n"
   "    if cardinality(ar_ki) = 0 then return null; end if;\n"
   "  end if;\n"),
  ("from welt_reiche r2 join welt_orte so on so.id = r2.sitz where r2.id = any(ar_l) order by 2 limit 1) d",
   "from welt_reiche r2 join welt_orte so on so.id = r2.sitz where r2.id = any(ar_ki) order by 2 limit 1) d"),
])
OUT.write_text('-- 147: KI-Kriegsschlachten nie aus Spieler-Reichen (erzeugt von tools/m147.py)\n' + '\n'.join(_p))
print(len(OUT.read_text()))
