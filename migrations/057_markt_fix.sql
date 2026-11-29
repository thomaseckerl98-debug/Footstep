-- 057: Markt-Fix (erzeugt von tools/m057.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sonder_aktion(text,text)'::regprocedure);
  if position($n0$select a.x into d from jsonb_array_elements(markt_angebote(p_ort)) a(x) where a.x->>'id' = p_wahl;$n0$ in d) = 0 then
    if position($o0$select * into d from jsonb_array_elements(markt_angebote(p_ort)) a(d) where d->>'id' = p_wahl;$o0$ in d) = 0 then raise exception 'Patch sonder_aktion(text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select * into d from jsonb_array_elements(markt_angebote(p_ort)) a(d) where d->>'id' = p_wahl;$o0$, $n0$select a.x into d from jsonb_array_elements(markt_angebote(p_ort)) a(x) where a.x->>'id' = p_wahl;$n0$);
  end if;
  execute d;
end $p$;
