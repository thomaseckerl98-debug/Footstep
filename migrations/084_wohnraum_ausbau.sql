-- 084: Ausbau von Wohnhäusern bringt mehr Platz (erzeugt von tools/m084.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_rates(bigint,text)'::regprocedure);
  if position($n0$wohn := wohn + floor(b.wohnraum * (1 + 0.75 * (lv - 1)));$n0$ in d) = 0 then
    if position($o0$wohn := wohn + floor(b.wohnraum * (1 + 0.5 * (lv - 1)));$o0$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$wohn := wohn + floor(b.wohnraum * (1 + 0.5 * (lv - 1)));$o0$, $n0$wohn := wohn + floor(b.wohnraum * (1 + 0.75 * (lv - 1)));$n0$);
  end if;
  execute d;
end $p$;


create or replace function public.dv_wirkung(b eco_buildings, p_stufe int) returns text language sql stable security definer set search_path = public as $$
  select case when b.wohnraum > 0 and coalesce(p_stufe, 1) > 1 then
    replace(dv_wirkung(b), '+' || b.wohnraum || ' Wohnraum',
      '+' || (floor(b.wohnraum * (1 + 0.75 * (p_stufe - 1))) - floor(b.wohnraum * (1 + 0.75 * (p_stufe - 2))))::int || ' Wohnraum')
  else dv_wirkung(b) end;
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.fert_segen_geben(uuid,text,text,text[],numeric,numeric,text,text)'::regprocedure);
  if position($n0$txt := 'Sofort +' || replace(trim_scale(ein)::text, '.', ',')$n0$ in d) = 0 then
    if position($o0$txt := 'Sofort +' || replace(ein::text, '.', ',')$o0$ in d) = 0 then raise exception 'Patch fert_segen_geben(uuid,text,text,text[],numeric,numeric,text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$txt := 'Sofort +' || replace(ein::text, '.', ',')$o0$, $n0$txt := 'Sofort +' || replace(trim_scale(ein)::text, '.', ',')$n0$);
  end if;
  execute d;
end $p$;
