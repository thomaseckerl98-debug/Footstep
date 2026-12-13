-- 140: Waffenhilfe – Tabellen-Aliase kollidierten mit der Schleifenvariable x in sch_faktoren (sofort nach 139 behoben)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  d := replace(d, $o$select count(*) into vid from welt_orte x, welt_orte v where v.id = s.v_ort and x.reich = v.reich and x.id <> v.id and x.art <> 'sonder'
       and x.id is distinct from s.a_ort and sqrt(power(x.x - v.x, 2) + power(x.y - v.y, 2)) <= 1500;$o$,
    $n$select count(*) into vid from welt_orte ro, welt_orte vo where vo.id = s.v_ort and ro.reich = vo.reich and ro.id <> vo.id and ro.art <> 'sonder'
       and ro.id is distinct from s.a_ort and sqrt(power(ro.x - vo.x, 2) + power(ro.y - vo.y, 2)) <= 1500;$n$);
  execute d;
end $p$;
