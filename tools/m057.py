# Erzeugt migrations/057_markt_fix.sql – Kreuzweg-Markt: mehrdeutiger Spaltenname
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '057_markt_fix.sql'
_p.clear()
patch('sonder_aktion(text,text)', [("select * into d from jsonb_array_elements(markt_angebote(p_ort)) a(d) where d->>'id' = p_wahl;",
                                    "select a.x into d from jsonb_array_elements(markt_angebote(p_ort)) a(x) where a.x->>'id' = p_wahl;")])
OUT.write_text('-- 057: Markt-Fix (erzeugt von tools/m057.py)\n' + '\n'.join(_p))
print(OUT)
