-- 134: reich_bedarf – Textliterale beim Anhängen an text[] ausdrücklich als text
create or replace function public.reich_bedarf(p_ort text) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare o welt_orte; b text[] := '{}'; g text[] := '{}'; ev village_eco; k text;
begin
  select * into o from welt_orte where id = p_ort;
  if o.village_id is not null then
    select * into ev from village_eco where village_id = o.village_id;
    foreach k in array array['holz','stein','nahrung','waren'] loop
      if coalesce((ev.res->>k)::numeric, 0) < coalesce((ev.rates->'cap'->>k)::numeric, 100) * 0.2 then b := b || k; end if;
    end loop;
    if array_length(b, 1) > 0 then g := g || 'Das Lager ist knapp'::text; end if;
  else
    if o.vorhaben is not null then b := b || array['holz','stein']; g := g || ('Sie bauen gerade ' || (o.vorhaben->>'name')); end if;
    if o.wohlstand < 45 or exists (select 1 from welt_ereignisse e where e.ort = o.id and e.art in ('brand','seuche','ueberfall','duerre','krise') and e.von > now() - interval '7 days') then
      b := b || 'nahrung'::text; g := g || 'Harte Zeiten – es fehlt an Essen'::text;
    end if;
    if 'weiler' = any(o.spezial) then b := b || 'waren'::text; g := g || 'Ein kleiner Weiler braucht Werkzeug'::text; end if;
  end if;
  return jsonb_build_object('res', to_jsonb(b), 'gruende', to_jsonb(g),
    'krise', exists (select 1 from welt_ereignisse e where e.ort = p_ort and e.art in ('brand','seuche','ueberfall','krise') and e.von > now() - interval '7 days'),
    'vorhaben', case when o.village_id is null then o.vorhaben->>'name' end);
end $$;
