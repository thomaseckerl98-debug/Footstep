-- 138: Alle Questorte lassen sich bereisen (vorher nur Klause, Markt, Köhlerei usw.).
--      So kann man vor Ort um sie werben. Das Ortsbild passt zur Landschaft des Questorts.
create or replace function public.besuchbar(p_id text) returns boolean language sql stable set search_path = public as $$
  select exists (select 1 from welt_orte o where o.id = p_id) $$;

create or replace function public.ort_bild(o public.welt_orte) returns text language sql immutable as $$
  select case when o.art in ('grossstadt', 'stadt') then 'stadt' when o.art = 'burg' then 'burg'
              when o.art <> 'sonder' then 'dorf'
              when o.spezial && array['mine', 'klamm'] then 'mine'
              when o.spezial && array['pass', 'alm', 'fels', 'grenzstein', 'turm'] then 'berg'
              when o.spezial && array['steg', 'wrack', 'faehre', 'hafen', 'leuchtturm', 'bruch', 'muehle'] then 'fluss'
              when o.spezial && array['grab', 'ruine', 'burgruine', 'steinkreis', 'kapelle', 'hohlweg'] then 'ruine'
              else 'wald' end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ort_besuch()'::regprocedure);
  if position('ort_bild(o)' in d) = 0 then
    if position($o$'bild', case when o.art in ('grossstadt', 'stadt') then 'stadt' when o.art = 'burg' then 'burg' else 'dorf' end,$o$ in d) = 0 then raise exception 'Patch ort_besuch: Ziel fehlt'; end if;
    d := replace(d, $o$'bild', case when o.art in ('grossstadt', 'stadt') then 'stadt' when o.art = 'burg' then 'burg' else 'dorf' end,$o$, $n$'bild', ort_bild(o),$n$);
  end if;
  execute d;
end $p$;
