# Erzeugt migrations/174_dorf_layout_speichern.sql
# Dorfmeister oder Herr dürfen Gebäude auf andere Plätze stellen. Keine Gebäude werden hinzugefügt oder entfernt.
import pathlib
from m036 import A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '174_dorf_layout_speichern.sql'
_p.clear()

A("""
create or replace function public.dorf_layout_speichern(p_layout jsonb) returns json
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); cur jsonb; n int; x jsonb; ok boolean;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  ok := amt_ist_meister(uid, vid) or exists (select 1 from welt_orte o where o.village_id = vid and o.herr = uid);
  if not ok then raise exception 'Die Plätze bestimmt nur der Dorfmeister oder der Herr des Ortes.'; end if;
  select layout into cur from villages where id = vid;
  if cur is null or jsonb_typeof(p_layout) <> 'array' then raise exception 'Ungültige Anordnung.'; end if;
  -- Gleiche Gebäude wie bisher, nur anders verteilt
  if (select jsonb_agg(e->>0 order by e->>0) from jsonb_array_elements(cur) e) is distinct from
     (select jsonb_agg(e->>0 order by e->>0) from jsonb_array_elements(p_layout) e) then
    raise exception 'Gebäude lassen sich hier nur umstellen, nicht hinzufügen oder entfernen.';
  end if;
  -- Jeder Platz nur einmal, Nummern im bekannten Bereich
  for x in select * from jsonb_array_elements(p_layout) loop
    if jsonb_array_length(x) <> 2 or jsonb_typeof(x->1) <> 'number' or (x->>1)::numeric <> trunc((x->>1)::numeric)
       or (x->>1)::int < 1 or (x->>1)::int > 89 then
      raise exception 'Ungültiger Platz in der Anordnung.';
    end if;
  end loop;
  select count(distinct e->>1) into n from jsonb_array_elements(p_layout) e;
  if n <> jsonb_array_length(p_layout) then raise exception 'Ein Platz ist doppelt belegt.'; end if;
  update villages set layout = p_layout where id = vid;
  return json_build_object('ok', true, 'text', 'Die Anordnung ist gespeichert.');
end $$;
revoke execute on function public.dorf_layout_speichern(jsonb) from public, anon;
grant execute on function public.dorf_layout_speichern(jsonb) to authenticated;
""")

OUT.write_text('\n'.join(_p))
print('174', OUT.stat().st_size)
