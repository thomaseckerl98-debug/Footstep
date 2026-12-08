# Erzeugt migrations/104_vorrat_stimmung.sql
# Der Takt (eco_tick) rechnet die Erzeugung mit dem Stimmungsfaktor (0,7 + 0,6 · Stimmung/100) und bei Hunger mit 0,85.
# Die Aushilfe (eco_rates) und die Bauvorschläge (eco_candidates) rechneten ohne diesen Faktor. Bei guter Stimmung
# meldeten sie deshalb „Es wird mehr gegessen, als hereinkommt“, obwohl die Vorräte wuchsen, und die Aushilfe
# bremste den Bau unnötig.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '104_vorrat_stimmung.sql'
_p.clear()

patch('eco_rates(bigint,text)', [
  ("netto := pn + bn - essen;",
   "netto := (pn + bn) * (0.7 + 0.6 * coalesce(e.stimmung, 50) / 100) * case when coalesce(e.hunger_h, 0) > 0 then 0.85 else 1 end - essen;"),
])
patch('eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer)', [
  ("netto_n numeric := (r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - essen - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0);",
   "netto_n numeric := ((r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0))"
   " * (0.7 + 0.6 * coalesce(stim, 50) / 100) * case when coalesce(hunger, 0) > 0 then 0.85 else 1 end - essen;"),
  # Grund richtig benennen: Defizit oder nur ein kleines Polster
  ("'Es wird mehr gegessen, als hereinkommt.'",
   "case when netto_n < 0 or hunger > 0 then 'Es wird mehr gegessen, als hereinkommt.' else 'Es kommt mehr herein, als gegessen wird – aber die Vorräte reichen nur für etwa ' || greatest(1, round(tage))::int || case when round(tage) <= 1 then ' Tag' else ' Tage' end || '. Ein Polster für den Winter schadet nicht.' end"),
])
OUT.write_text('-- 104: Vorrat und Stimmung gleich rechnen (erzeugt von tools/m104.py)\n' + '\n'.join(_p))
