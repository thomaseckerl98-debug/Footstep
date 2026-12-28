# Erzeugt migrations/179_npc_handel_welt.sql
# NPC-Handel zwischen allen herrenlosen Orten (Dörfer, Städte, Burgen, Klöster, Großstädte), nicht nur Dörfern.
# Vorher: nur 3 Dörfer mit Dorf-Limit → 0 Abkommen. Jetzt: Orte ohne Herr und ohne Spielerdorf.
# Obergrenze pro Ort: Dorf-Limit (handel_max) oder 2 Abkommen für Orte ohne Dorf.
# Passung bleibt: A bietet, was B braucht, und umgekehrt. Krieg, Rivalität, Furcht und Reise > 240 Min. sperren.
import pathlib
from m036 import A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '179_npc_handel_welt.sql'
_p.clear()

A("""
create or replace function public.handel_npc_ort(o welt_orte) returns boolean
language sql stable security definer set search_path = public as $$
  select o.herr is null
    and (o.village_id is null or not exists (select 1 from profiles p where p.dorf_id = o.village_id))
    and o.art in ('dorf', 'stadt', 'burg', 'kloster', 'grossstadt');
$$;

create or replace function public.handel_npc_frei(o welt_orte) returns boolean
language sql stable security definer set search_path = public as $$
  select handel_anzahl(o.id) < case when o.village_id is null then 2 else coalesce(handel_max(o.village_id), 0) end;
$$;

create or replace function public.npc_handel_tick() returns int
language plpgsql security definer set search_path = public as $$
declare a welt_orte; b welt_orte; pa jsonb; pb jsonb; hid bigint; n int := 0;
begin
  -- Höchstens ein Abkommen pro Lauf, mit 1/3 Wahrscheinlichkeit
  if random() > 1 / 3.0 then return 0; end if;
  for a in
    select o.* from welt_orte o where handel_npc_ort(o) and handel_npc_frei(o) order by random()
  loop
    for b in
      select o.* from welt_orte o
      where o.id <> a.id and handel_npc_ort(o) and handel_npc_frei(o)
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
      return 1;
    end loop;
  end loop;
  return 0;
end $$;
""")

OUT.write_text('\n'.join(_p) + '\n')
