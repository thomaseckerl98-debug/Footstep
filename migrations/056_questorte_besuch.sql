-- 056: Quest-Orte nur über ihre Geschichte (erzeugt von tools/m056.py)

create or replace function public.besuchbar(p_id text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from welt_orte o where o.id = p_id
                 and (o.art <> 'sonder' or o.spezial[1] = any(array['klause', 'markt', 'koehlerei', 'steinbruch', 'hexe', 'turm', 'faehre', 'leuchtturm'])));
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ort_besuch()'::regprocedure);
  if position($n0$'stil', o.stil, 'spezial', o.spezial,$n0$ in d) = 0 then
    if position($o0$'stil', o.stil,$o0$ in d) = 0 then raise exception 'Patch ort_besuch(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'stil', o.stil,$o0$, $n0$'stil', o.stil, 'spezial', o.spezial,$n0$);
  end if;
  execute d;
end $p$;
