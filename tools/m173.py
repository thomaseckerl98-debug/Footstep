# Erzeugt migrations/173_koenig_reich_funkenkap.sql
# 1) Funkenkap gehört dem Bund der welligen Geselligen, Tommi ist Herr und Dorfmeister dort.
# 2) Umziehen nimmt einem Reichsgründer das Dorfmeister-Amt am alten Ort nicht weg.
import pathlib
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '173_koenig_reich_funkenkap.sql'
_p.clear()

A("""
-- Funkenkap wird Teil des Reiches, Tommi wird Herr des Ortes
update public.welt_orte set reich = 'r_f2c706b2', herr = '8adc8132-d453-4265-b29b-1598cc4cd295', haltung = 'friedlich', unruhe = 0
 where id = 'funkenkap' and herr is null;

-- Dorf anlegen (falls noch nicht geschehen) und Tommi als Dorfmeister eintragen
do $$
declare vid bigint;
begin
  select village_id into vid from public.welt_orte where id = 'funkenkap';
  if vid is null then
    vid := dorf_anlegen('funkenkap');
  end if;
  select village_id into vid from public.welt_orte where id = 'funkenkap';
  if vid is null then raise exception 'Funkenkap hat nach dorf_anlegen keine village_id.'; end if;
  update public.dorf_amt set meister_typ = 'spieler', meister_player = '8adc8132-d453-4265-b29b-1598cc4cd295', seit = now() where village_id = vid;
  if not found then raise exception 'Kein Amt für Funkenkap (village %) gefunden.', vid; end if;
end $$;
""")

patch('dorf_einziehen()', [(
    "  if amt_ist_meister(uid, alt) then",
    "  if amt_ist_meister(uid, alt) and not (reich_meins_gegruendet(uid) is not null and exists (select 1 from welt_orte o2 where o2.village_id = alt and o2.reich = reich_meins_gegruendet(uid))) then")])

OUT.write_text('\n'.join(_p))
print('173', OUT.stat().st_size)
