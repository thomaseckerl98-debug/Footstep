# Erzeugt migrations/178_hinweis_fix_npc_handel.sql
# 1) Hinweis „Das Reich hat geantwortet“: Duplikat-Prüfung war jsonb-Gleichheit, der Hinweis hat aber
#    zusätzlich den Schlüssel „schlacht“ → Prüfung schlug immer fehl, alle 5 Min. neue Hinweise.
#    Jetzt: Enthaltensein (@>) und beendete Schlachten werden übersprungen. Veraltete offene Hinweise erledigt.
# 2) NPC-Handel: reine NPC-Dörfer (ohne Spielerherr, ohne Spielerdorf) schließen Handelsabkommen,
#    wenn ihre Bedarfe zueinander passen, nicht im Krieg / Rivalität / Furcht, Reise <= 240 Min.,
#    Dorf-Limit (handel_max) nicht erreicht. Stündlich höchstens ein neues Abkommen, mit 1/3 Wahrscheinlichkeit.
import pathlib
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '178_hinweis_fix_npc_handel.sql'
_p.clear()

patch('reich_aufgebot_tick()', [
    ("h.ref = jsonb_build_object('aufgebot_fertig', x.schlacht_id)",
     "h.ref @> jsonb_build_object('aufgebot_fertig', x.schlacht_id)"),
    ("from reich_aufgebot x where x.von is not null and not x.gegenruf group by 1, 2, 3",
     "from reich_aufgebot x join schlachten sx on sx.id = x.schlacht_id where x.von is not null and not x.gegenruf and sx.status <> 'vorbei' group by 1, 2, 3"),
])

A("""
-- Veraltete offene Hinweise zu beendeten Schlachten erledigen (nur Markierung, nichts wird gelöscht)
update hinweise h set erledigt = true
  where not h.erledigt and h.ref ? 'aufgebot_fertig'
    and exists (select 1 from schlachten s where s.id = (h.ref->>'aufgebot_fertig')::bigint and s.status = 'vorbei');
""")

A("""
create or replace function public.npc_handel_tick() returns int
language plpgsql security definer set search_path = public as $$
declare a welt_orte; b welt_orte; pa jsonb; pb jsonb; hid bigint; n int := 0;
begin
  -- Höchstens ein Abkommen pro Lauf, mit 1/3 Wahrscheinlichkeit (gleichmäßig über die Stunden verteilt)
  if random() > 1 / 3.0 then return 0; end if;
  for a in
    select o.* from welt_orte o
    where o.village_id is not null and o.herr is null
      and not exists (select 1 from profiles p where p.dorf_id = o.village_id)
      and handel_anzahl(o.id) < handel_max(o.village_id)
    order by random()
  loop
    for b in
      select o.* from welt_orte o
      where o.village_id is not null and o.herr is null and o.id <> a.id
        and not exists (select 1 from profiles p where p.dorf_id = o.village_id)
        and handel_anzahl(o.id) < handel_max(o.village_id)
        and reise_minuten(a.id, o.id) <= 240
        and not handel_krieg(a.id, o.id)
        and not exists (select 1 from handelsabkommen x where x.status in ('aktiv', 'angefragt') and ((x.a_ort = a.id and x.b_ort = o.id) or (x.a_ort = o.id and x.b_ort = a.id)))
        and not exists (select 1 from welt_beziehungen w where w.art in ('rivalitaet', 'furcht') and ((w.a = a.id and w.b = o.id) or (w.a = o.id and w.b = a.id)))
      order by random()
    loop
      pa := handel_profil(a.id); pb := handel_profil(b.id);
      continue when not (exists (select 1 from jsonb_array_elements_text(pa->'bietet') x where pb->'braucht' ? x.value)
                     and exists (select 1 from jsonb_array_elements_text(pb->'bietet') y where pa->'braucht' ? y.value));
      insert into handelsabkommen (a_ort, b_ort, von, status, seit, grund)
        values (a.id, b.id, null, 'aktiv', now(), 'NPC-Handel') returning id into hid;
      perform handel_aktiviert(hid);
      n := n + 1;
      return n;
    end loop;
  end loop;
  return n;
end $$;

do $c$ begin perform cron.unschedule('mossheart-npc-handel'); exception when others then null; end $c$;
select cron.schedule('mossheart-npc-handel', '37 * * * *', 'select public.npc_handel_tick()');
""")

OUT.write_text('\n'.join(_p) + '\n')
