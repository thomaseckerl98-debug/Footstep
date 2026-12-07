-- 098: Lagerrichtung (erzeugt von tools/m098.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen$n0$ in d) = 0 then
    if position($o0$case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis$o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis$o0$, $n0$case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen$n0$);
  end if;
  if position($n1$'dem Feind') || '.', null, case when o.id = k.a_ort then k.b_ort else k.a_ort end
$n1$ in d) = 0 then
    if position($o1$'dem Feind') || '.', null
$o1$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'dem Feind') || '.', null
$o1$, $n1$'dem Feind') || '.', null, case when o.id = k.a_ort then k.b_ort else k.a_ort end
$n1$);
  end if;
  if position($n2$'Hier wurde vor Kurzem gekämpft: ' || s.a_name || ' gegen ' || s.v_name || '.', coalesce(s.ende_bis, s.erstellt) + interval '36 hours', null::text$n2$ in d) = 0 then
    if position($o2$'Hier wurde vor Kurzem gekämpft: ' || s.a_name || ' gegen ' || s.v_name || '.', coalesce(s.ende_bis, s.erstellt) + interval '36 hours'$o2$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'Hier wurde vor Kurzem gekämpft: ' || s.a_name || ' gegen ' || s.v_name || '.', coalesce(s.ende_bis, s.erstellt) + interval '36 hours'$o2$, $n2$'Hier wurde vor Kurzem gekämpft: ' || s.a_name || ' gegen ' || s.v_name || '.', coalesce(s.ende_bis, s.erstellt) + interval '36 hours', null::text$n2$);
  end if;
  execute d;
end $p$;
