# Erzeugt migrations/118_reich_gruender.sql – kleine Helfer für die Einladungs-Oberfläche
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '118_reich_gruender.sql'
_p.clear()
_p.append(r'''create or replace function mein_gegruendetes_reich() returns text language sql stable security definer set search_path = public as $$ select reich_meins_gegruendet(auth.uid()); $$;''')
patch('reiche_status()', [("        'macht', reich_macht(w.id), 'mein', w.id = meins,", "        'macht', reich_macht(w.id), 'mein', w.id = meins, 'ich_gruender', w.gruender is not null and w.gruender = uid,")])
OUT.write_text('-- 118: Gründer-Helfer (erzeugt von tools/m118.py)\n' + '\n'.join(_p))
