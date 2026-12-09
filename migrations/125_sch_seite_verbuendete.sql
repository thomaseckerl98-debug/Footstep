-- Kriegsschlachten: Seitenzuordnung, wenn ein verbündetes (fremdes) Reich angreift.
-- Vorher zählte z. B. Tannhöhe (eigenes Reich) bei einem Angriff auf Ostmark falsch:
-- ein Sieg zählte für niemanden, eine Niederlage für Moosherz.
CREATE OR REPLACE FUNCTION public.sch_seite_reich(p_s bigint, p_seite text)
 RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  select case when coalesce(s.krieg_id, s.krieg_beitrag) is null then (select reich from welt_orte where id = case when p_seite = 'V' then s.v_ort else s.a_ort end)
         else (select case
                 when r.ar in (k.a_reich, k.b_reich) then case when p_seite = 'A' then r.ar else case when r.ar = k.a_reich then k.b_reich else k.a_reich end end
                 when r.vr in (k.a_reich, k.b_reich) then case when p_seite = 'V' then r.vr else case when r.vr = k.a_reich then k.b_reich else k.a_reich end end
                 when p_seite = 'A' then r.ar
                 else case when k.a_reich = r.ar then k.b_reich else k.a_reich end end
               from welt_kriege k,
                    lateral (select (select reich from welt_orte where id = s.a_ort) ar, (select reich from welt_orte where id = s.v_ort) vr) r
               where k.id = coalesce(s.krieg_id, s.krieg_beitrag)) end
    from schlachten s where s.id = p_s $function$;
