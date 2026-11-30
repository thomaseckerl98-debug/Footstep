# Erzeugt migrations/063_wahltag_kleines_brett.sql – Versammlung am Wahltag direkt startbar; kleineres Brett, neue Aufträge erst nach Erledigtem
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '063_wahltag_kleines_brett.sql'
_p.clear()
A = _p.append
A(r'''
-- Nächster Wahltermin, der nicht heute ist (nach einer Versammlung am Wahltag)
create or replace function public.wahltag_nach_heute() returns timestamptz language sql stable set search_path = public as $$
  select naechster_wahltag() + case when (naechster_wahltag() at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date then interval '7 days' else interval '0' end;
$$;
''')
# Am Wahltag kann jeder, der noch nicht Dorfmeister ist, zur Versammlung (Kapitel 3) – ohne Wartezeit, Vorschlag oder Lagerfeuer
patch('amt_status()', [
  ("    if a.meister_typ = 'spieler' then frei := false; grund := 'Du bist bereits Dorfmeister.';\n    elsif not (weg->>'zeit_ok')::boolean then",
   "    if a.meister_typ = 'spieler' then frei := false; grund := 'Du bist bereits Dorfmeister.';\n"
   "    elsif a.naechste_wahl is not null and (a.naechste_wahl at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date and coalesce(a.wahl_ab, now()) <= now() then frei := true; grund := null;\n"
   "    elsif not (weg->>'zeit_ok')::boolean then"),
])
# Nach der Versammlung am Wahltag: der nächste Termin ist nächste Woche (sonst wählt der Stundentakt um 18 Uhr gleich noch einmal)
patch('amt_wahl(quest_runs)', [
  ("  if ja > nein then\n    perform eco_log(v, 'amt', 'Die Bürgerversammlung hat '",
   "  if ja > nein then\n    update dorf_amt set naechste_wahl = wahltag_nach_heute() where village_id = v;\n    perform eco_log(v, 'amt', 'Die Bürgerversammlung hat '"),
  ("update dorf_amt set wahl_ab = now() + interval '4 days', naechste_wahl = naechster_wahltag() where village_id = v;",
   "update dorf_amt set wahl_ab = now() + interval '4 days', naechste_wahl = wahltag_nach_heute() where village_id = v;"),
])
# Wer gerade in der Versammlung steckt, wird nicht von der automatischen Wahl überholt
patch('amt_wahlen_pruefen()', [
  ("and not exists (select 1 from welt_orte w where w.village_id = a.village_id and w.herr is not null) loop",
   "and not exists (select 1 from welt_orte w where w.village_id = a.village_id and w.herr is not null)\n"
   "      and not exists (select 1 from quest_runs q where q.status = 'laeuft' and q.quest_id = 'chronik_3' and q.player_id in (select dorf_spieler(a.village_id))) loop"),
])
# Kleineres Brett: ein Auftrag je Stufe. Ein neuer kommt erst am Tag, nachdem der alte erledigt ist; was eine Woche keiner nimmt, wird abgenommen.
patch('quest_board()', [
  ("and status = 'offen' and tag < d - 2 and slot not like 'folge%'", "and status = 'offen' and tag < d - 6 and slot not like 'folge%'"),
  ("  foreach sl in array array['einfach', 'einfach2', 'mittel', 'mittel2', 'schwer'] loop\n    continue when exists (select 1 from quest_offers where player_id = uid and slot = sl and ((status in ('offen', 'angenommen') and tag >= d - 2) or (tag = d and status <> 'abgelaufen')));",
   "  foreach sl in array array['einfach', 'mittel', 'schwer'] loop\n"
   "    continue when exists (select 1 from quest_offers o where o.player_id = uid and o.slot in (sl, sl || '2') and ((o.status in ('offen', 'angenommen') and o.tag >= d - 6) or (o.tag = d and o.status <> 'abgelaufen')\n"
   "        or (o.status = 'erledigt' and exists (select 1 from quest_runs r where r.id = o.run_id and (r.updated_at at time zone 'Europe/Berlin')::date = d))));"),
  ("      and not exists (select 1 from quest_offers o where o.player_id = uid and o.template_id = q.id and o.status = 'offen') loop",
   "      and not exists (select 1 from quest_offers o where o.player_id = uid and o.template_id = q.id and o.status = 'offen')\n"
   "      and not exists (select 1 from quest_offers o2 where o2.player_id = uid and o2.slot like 'folge%' and o2.status in ('offen', 'angenommen')) loop"),
  ("    if rol is not null then insert into quest_offers (player_id, tag, slot, template_id, rollen) values (uid, d, 'folge_' || left(t.id, 40), t.id, rol) on conflict do nothing; end if;",
   "    if rol is not null then insert into quest_offers (player_id, tag, slot, template_id, rollen) values (uid, d, 'folge_' || left(t.id, 40), t.id, rol) on conflict do nothing; exit; end if;"),
  ("else o.tag + 2 end", "else o.tag + 6 end"),
  ("((o.status in ('offen', 'angenommen') and o.tag >= d - 2) or (o.status = 'erledigt' and o.tag = d))", "((o.status in ('offen', 'angenommen') and o.tag >= d - 6) or (o.status = 'erledigt' and o.tag = d))"),
])
A(r'''
-- Jetzt schon verkleinern: hängt in einer Stufe ein zweiter offener Auftrag, wird er abgenommen
update public.quest_offers o set status = 'abgelaufen', tag = tag - 40
 where o.status = 'offen' and o.slot in ('einfach2', 'mittel2')
   and exists (select 1 from public.quest_offers b where b.player_id = o.player_id and b.slot = replace(o.slot, '2', '') and b.status in ('offen', 'angenommen') and b.tag >= public.berlin_day() - 6);
''')
OUT.write_text('-- 063: Wahltag + kleines Brett (erzeugt von tools/m063.py)\n' + '\n'.join(_p))
print(OUT)
