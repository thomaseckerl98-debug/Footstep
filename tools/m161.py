# Erzeugt migrations/161_beistand_marsch.sql
#  • Truppen verbündeter Höfe (Beistand, 159) marschieren auf der Karte von ihrer Hauptstadt zum Kampfort wie die
#    Heere des Gegners: Die Herkunft eines Teilnehmers wird jetzt als Ort-ID oder Ortsname erkannt.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '161_beistand_marsch.sql'
_p.clear()
patch('welt_unterwegs()', [(
  "coalesce((select w.id from welt_orte w where w.name = t.herkunft limit 1), heim_ort(t.player_id)) von",
  "coalesce((select w.id from welt_orte w where w.id = t.herkunft or w.name = t.herkunft order by (w.id = t.herkunft) desc limit 1), heim_ort(t.player_id)) von")])
OUT.write_text('\n'.join(_p))
print('161', len('\n'.join(_p)))
