# Erzeugt migrations/152_begrenzter_krieg.sql
#  • Erklärte Kriege mit begrenztem Ziel: nur die beiden Kriegsführer greifen an, und nur Orte des anderen.
#    Verbündete ziehen nicht selbst los, sie schicken Hilfstruppen in die Schlachten ihrer Seite.
#  • Gegenangriffe ergeben Sinn: Wer ein Dorf verlieren soll, nimmt ein Faustpfand, um es zu halten.
#  • Aufräumen: Belagerung von Kalkgrube durch Rabenfels (Schlacht 46) abgeblasen
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '152_begrenzter_krieg.sql'
_p.clear()

patch('krieg_schlacht(bigint)', [
  ("  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an\n",
   "  -- Begrenzter Krieg (erklärt, mit Kriegsziel): nur die Kriegsführer kämpfen gegeneinander; Verbündete schicken nur Hilfstruppen\n"
   "  if k.ziel is not null then\n"
   "    ar_l := array[case when seite_a then k.a_reich else k.b_reich end]; vr_l := array[case when seite_a then k.b_reich else k.a_reich end];\n"
   "  end if;\n"
   "  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an\n"),
  ("  grund := (array[\n",
   "  grund := case when k.ziel = 'erobern' and k.ziel_ort is not null and (select reich from welt_orte where id = k.ziel_ort) = ar then\n"
   "      an || ' will ' || ziel.name || ' als Faustpfand nehmen – wer ' || ort_name(k.ziel_ort) || ' will, soll dafür bezahlen.'\n"
   "    when k.ziel is not null then\n"
   "      an || ' schlägt zurück und zieht gegen ' || ziel.name || '.'\n"
   "    else (array[\n"),
  ("'Späher melden Banner von ' || an || ' vor ' || ziel.name || '. Die Leute dort verrammeln die Tore.'])[1 + floor(random() * 3)::int]\n",
   "'Späher melden Banner von ' || an || ' vor ' || ziel.name || '. Die Leute dort verrammeln die Tore.'])[1 + floor(random() * 3)::int] end\n"),
])

# Hilfstruppen der Verbündeten in Schlachten eines Krieges
patch('sch_faktoren(bigint)', [
  ("  -- Militärgebäude beider Seiten\n",
   "  -- Hilfstruppen: Verbündete eines Kriegsführers ziehen nicht selbst los, schicken aber Leute in die Schlachten ihrer Seite\n"
   "  if s.art <> 'zweikampf' and coalesce(s.krieg_id, s.krieg_beitrag) is not null then\n"
   "    for x in select q.seite, q.r from (select 'A' seite, coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) r\n"
   "                                         union all select 'V', (select reich from welt_orte where id = s.v_ort)) q where q.r is not null loop\n"
   "      select count(*), string_agg(w.name, ', ') into n_l, nm_l from welt_kriege k, welt_reiche w\n"
   "       where k.id = coalesce(s.krieg_id, s.krieg_beitrag) and w.gruender is null and w.aufgeloest is null\n"
   "         and w.id = any(case when x.r = k.a_reich then coalesce(k.a_mit, '{}') when x.r = k.b_reich then coalesce(k.b_mit, '{}') else '{}'::text[] end);\n"
   "      if n_l > 0 then f := f || jsonb_build_object('text', 'Hilfstruppen aus ' || nm_l, 'pp', case when x.seite = 'V' then 1 else -1 end * least(4, 2 * n_l)); end if;\n"
   "    end loop;\n"
   "  end if;\n"
   "  -- Militärgebäude beider Seiten\n"),
])

A(r"""
-- Schlacht 46: Rabenfels zieht nicht wegen Traubenhang allein in den Krieg
update schlachten set status = 'vorbei', krieg_id = null,
  ergebnis = jsonb_build_object('abgesagt', true, 'text', 'Graf Wulfhard ruft seine Leute vor Kalkgrube zurück. Für ein einzelnes Dorf der Ostmark riskiert Rabenfels keinen eigenen Feldzug – er schickt Markgräfin Ysolde nur Hilfstruppen.')
 where id = 46 and status <> 'vorbei';
update welt_kriege set schlachten = greatest(0, schlachten - 1), letzte_schlacht = null where id = 6 and status = 'aktiv';
update welt_ereignisse set erledigt = true, text = 'Abgeblasen: Graf Wulfhard ruft seine Leute vor Kalkgrube zurück. Rabenfels schickt der Ostmark nur Hilfstruppen.' where id = 18486;
update hinweise set erledigt = true where ref->>'schlacht' = '46' and not erledigt;
update welt_taten set titel = 'Rabenfels zögert', text = 'Kurz sah es aus, als zöge Graf Wulfhard gegen Kalkgrube. Dann kehrten seine Leute um: Für ein einzelnes Dorf der Ostmark riskiert Rabenfels keinen eigenen Feldzug. Er schickt Markgräfin Ysolde nur Hilfstruppen.',
  geruecht = 'Man sagt, Wulfhard lasse sich seine Treue gut bezahlen.', gross = 1 where id = 210;
""")

OUT.write_text('\n'.join(_p))
print('152', len('\n'.join(_p)))
