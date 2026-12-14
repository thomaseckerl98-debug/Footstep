-- 147: KI-Kriegsschlachten nie aus Spieler-Reichen (erzeugt von tools/m147.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_schlacht(bigint)'::regprocedure);
  if position($n0$declare k welt_kriege; seite_a boolean; ar_l text[]; vr_l text[]; ar_ki text[];$n0$ in d) = 0 then
    if position($o0$declare k welt_kriege; seite_a boolean; ar_l text[]; vr_l text[];$o0$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare k welt_kriege; seite_a boolean; ar_l text[]; vr_l text[];$o0$, $n0$declare k welt_kriege; seite_a boolean; ar_l text[]; vr_l text[]; ar_ki text[];$n0$);
  end if;
  if position($n1$  vr_l := case when seite_a then k.b_reich || k.b_mit else k.a_reich || k.a_mit end;
  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an
  select coalesce(array_agg(id), '{}') into ar_ki from welt_reiche where id = any(ar_l) and gruender is null;
  if cardinality(ar_ki) = 0 then
    select vr_l, ar_l into ar_l, vr_l;
    select coalesce(array_agg(id), '{}') into ar_ki from welt_reiche where id = any(ar_l) and gruender is null;
    if cardinality(ar_ki) = 0 then return null; end if;
  end if;
$n1$ in d) = 0 then
    if position($o1$  vr_l := case when seite_a then k.b_reich || k.b_mit else k.a_reich || k.a_mit end;
$o1$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  vr_l := case when seite_a then k.b_reich || k.b_mit else k.a_reich || k.a_mit end;
$o1$, $n1$  vr_l := case when seite_a then k.b_reich || k.b_mit else k.a_reich || k.a_mit end;
  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an
  select coalesce(array_agg(id), '{}') into ar_ki from welt_reiche where id = any(ar_l) and gruender is null;
  if cardinality(ar_ki) = 0 then
    select vr_l, ar_l into ar_l, vr_l;
    select coalesce(array_agg(id), '{}') into ar_ki from welt_reiche where id = any(ar_l) and gruender is null;
    if cardinality(ar_ki) = 0 then return null; end if;
  end if;
$n1$);
  end if;
  if position($n2$from welt_reiche r2 join welt_orte so on so.id = r2.sitz where r2.id = any(ar_ki) order by 2 limit 1) d$n2$ in d) = 0 then
    if position($o2$from welt_reiche r2 join welt_orte so on so.id = r2.sitz where r2.id = any(ar_l) order by 2 limit 1) d$o2$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$from welt_reiche r2 join welt_orte so on so.id = r2.sitz where r2.id = any(ar_l) order by 2 limit 1) d$o2$, $n2$from welt_reiche r2 join welt_orte so on so.id = r2.sitz where r2.id = any(ar_ki) order by 2 limit 1) d$n2$);
  end if;
  execute d;
end $p$;
