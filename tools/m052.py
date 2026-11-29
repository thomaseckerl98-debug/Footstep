# Erzeugt migrations/052_fix_ueberfall_round.sql
# Fehler: KI-Überfälle rechneten round(double, int) – das gibt es in Postgres nicht. Wurde ein Überfall ausgewürfelt,
# brach der ganze stündliche Takt ab. Jetzt mit numeric gerechnet.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '052_fix_ueberfall_round.sql'
_p.clear(); A = _p.append
patch('schlachten_pruefen(boolean)', [
    ("round(b * (0.8 + random() * 0.6), 1)", "round((b * (0.8 + random() * 0.6))::numeric, 1)"),
    ("round(b * (0.7 + random() * 0.6), 1)", "round((b * (0.7 + random() * 0.6))::numeric, 1)"),
])
OUT.write_text('-- 052: Überfall-Rundung (erzeugt von tools/m052.py)\n' + '\n'.join(_p))
print(OUT, OUT.stat().st_size)
