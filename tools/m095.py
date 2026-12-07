# Erzeugt migrations/095_siedlung_im_dorfbild.sql: Siedlungsstufe für das Dorfbild (Vorstadt) mitliefern
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '095_siedlung_im_dorfbild.sql'
_p.clear()
patch('get_village_state()', [
  ("    'layout', v.layout, 'holz', village_wood(v), 'dorf', eco_view(v.id, auth.uid()),",
   "    'layout', v.layout, 'siedlung', siedlung_stufe(v.id), 'holz', village_wood(v), 'dorf', eco_view(v.id, auth.uid()),"),
])
OUT.write_text('-- 095: Siedlungsstufe im Dorfbild (erzeugt von tools/m095.py)\n' + '\n'.join(_p))
