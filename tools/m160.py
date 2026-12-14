# Erzeugt migrations/160_frieden_bricht_schlachten_ab.sql
#  • Wird eine Friedensbitte angenommen, ziehen alle Heere dieses Kriegs ab: offene Schlachten werden abgeblasen
#    (wie bei Schlacht 46), Meldungen und Hinweise dazu erledigt. Vorher lief eine angekündigte Belagerung trotz Frieden weiter.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '160_frieden_bricht_schlachten_ab.sql'
_p.clear()
patch('friedensbitte_antwort(bigint,boolean)', [
  ("declare uid uuid := auth.uid(); f friedensbitten; k welt_kriege; txt text;",
   "declare uid uuid := auth.uid(); f friedensbitten; k welt_kriege; txt text; sch record;"),
  ("  perform krieg_beenden(k.id);\n",
   """  -- Mit dem Frieden ziehen alle Heere dieses Kriegs ab
  for sch in select * from schlachten where coalesce(krieg_id, krieg_beitrag) = k.id and status <> 'vorbei' loop
    update schlachten set status = 'vorbei', ergebnis = jsonb_build_object('abgesagt', true, 'text',
      'Frieden: ' || sch.a_name || ' ruft die Leute vor ' || ort_name(sch.ort) || ' zurück, bevor es zum Kampf kommt. Alle gehen heim.') where id = sch.id;
    update welt_ereignisse set erledigt = true, text = 'Abgeblasen: Mit dem Frieden ziehen die Truppen von ' || ort_name(sch.ort) || ' ab.' where id = sch.ereignis_id;
    update hinweise set erledigt = true where ref->>'schlacht' = sch.id::text and not erledigt;
  end loop;
  perform krieg_beenden(k.id);
""")])
OUT.write_text('\n'.join(_p))
print('160', len('\n'.join(_p)))
