# Erzeugt migrations/099_belagerung_nur_krieg.sql
# Belagerung heißt nur noch, was eine ist: Schlachten eines Krieges und Angriffe/Eroberungen, die Spieler planen.
# Alles andere (Räuber, Söldner, Plünderer, Fehde-Trupps, Aufständische) ist ein Überfall: kein Belagerungslager auf der Karte,
# nur eine kleine Bande am Ortsrand.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '099_belagerung_nur_krieg.sql'
_p.clear()
A = _p.append
A('''create or replace function sch_echt(s schlachten) returns boolean language sql stable as $$
  select s.art <> 'belagerung' or s.krieg_id is not null or s.a_spieler is not null or coalesce(s.erobern, false) $$;''')
patch('schlacht_status()', [
  ("select json_build_object('id', s.id, 'art', s.art, 'ort', s.ort,", "select json_build_object('id', s.id, 'art', s.art, 'echt', sch_echt(s), 'ort', s.ort,"),
])
patch('welt_unterwegs()', [
  ("         where s.status in ('angekuendigt', 'vorbereitung', 'kampf')\n        union all\n        select 'heerlager'",
   "         where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and sch_echt(s)\n        union all\n"
   "        select 'ueberfall', o.id, o.name, o.x, o.y, '#2a2420', s.status, s.a_name, greatest(1, round(s.a_basis))::int,\n"
   "               case s.status when 'kampf' then 'Überfall auf ' || o.name || ' – hier wird gekämpft!' else s.a_name || ' streifen um ' || o.name || '. Ein Überfall droht.' end, s.ende_bis, null::text\n"
   "          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)\n"
   "        union all\n        select 'heerlager'"),
])
# Texte bei neuen Kämpfen: kleine Angriffe heißen Überfall (Kriegsschlachten haben eine Stadt oder Burg als Angreifer)
klein = "(p_a_spieler is null and coalesce((select art from welt_orte where id = p_a_ort), 'dorf') not in ('stadt', 'grossstadt', 'burg'))"
patch('sch_neu(text,text,text,text,text,text,numeric,numeric,text,text,uuid,uuid)', [
  ("case p_art when 'belagerung' then 'Belagerung: ' when 'zweikampf'",
   f"case p_art when 'belagerung' then case when {klein} then 'Überfall: ' else 'Belagerung: ' end when 'zweikampf'"),
  ("case p_art when 'belagerung' then p_a_name || ' belagern ' || ort_name(p_ort) when 'zweikampf'",
   f"case p_art when 'belagerung' then p_a_name || case when {klein} then ' überfallen ' else ' belagern ' end || ort_name(p_ort) when 'zweikampf'"),
])
patch('sch_aufloesen(bigint)', [
  ("when 'belagerung' then case when vsieg then s.v_name || ' hält stand. Die Belagerung durch ' || s.a_name || ' ist gebrochen. '",
   "when 'belagerung' then case when vsieg then s.v_name || ' hält stand. ' || case when sch_echt(s) then 'Die Belagerung durch ' || s.a_name || ' ist gebrochen. ' else 'Der Überfall von ' || s.a_name || ' ist abgewehrt. ' end"),
  ("when 'belagerung' then case when vsieg then 'Belagerung abgewehrt' else 'Belagerung gewonnen' end",
   "when 'belagerung' then case when vsieg then case when sch_echt(s) then 'Belagerung abgewehrt' else 'Überfall abgewehrt' end else 'Belagerung gewonnen' end"),
])
OUT.write_text('-- 099: Belagerung nur im Krieg (erzeugt von tools/m099.py)\n' + '\n'.join(_p))
