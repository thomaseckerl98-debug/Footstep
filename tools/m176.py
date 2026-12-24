# Erzeugt migrations/176_handel_bestehende_beziehung.sql
# Fix: Handelsabkommen scheiterte, wenn aus der Story schon eine Handelsbeziehung bestand (z.B. Tannhoehe-Furtenau).
import pathlib
from m036 import A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '176_handel_bestehende_beziehung.sql'
_p.clear()

A("""
create or replace function public.handel_aktiviert(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare h handelsabkommen;
begin
  select * into h from handelsabkommen where id = p_id;
  -- Bestehende Handelsbeziehung (auch umgekehrt herum) weiterverwenden statt doppelt anlegen
  update welt_beziehungen set grund = 'Handelsabkommen', seit = now()
   where art = 'handel' and ((a = h.a_ort and b = h.b_ort) or (a = h.b_ort and b = h.a_ort));
  if not found then
    insert into welt_beziehungen (a, b, art, grund) values (h.a_ort, h.b_ort, 'handel', 'Handelsabkommen')
      on conflict (a, b, art) do update set grund = excluded.grund, seit = now();
  end if;
  perform dipl_aendern(h.a_ort, h.b_ort, 2);
  perform welt_tat_neu('handel', h.a_ort, 'Handelsweg zwischen ' || ort_name(h.a_ort) || ' und ' || ort_name(h.b_ort), ort_name(h.a_ort) || ' und ' || ort_name(h.b_ort) || ' helfen sich ab jetzt mit Vorräten aus.', 'Man sagt, zwischen ' || ort_name(h.a_ort) || ' und ' || ort_name(h.b_ort) || ' fahren jetzt Händler.', 1, h.von, jsonb_build_object('handel', p_id));
end $$;
""")
OUT.write_text('\n'.join(_p) + '\n')
