do $p$ declare d text; begin
  d := pg_get_functiondef('public.friedensbitte_antwort(bigint,boolean)'::regprocedure);
  if position($n0$declare uid uuid := auth.uid(); f friedensbitten; k welt_kriege; txt text; sch record;$n0$ in d) = 0 then
    if position($o0$declare uid uuid := auth.uid(); f friedensbitten; k welt_kriege; txt text;$o0$ in d) = 0 then raise exception 'Patch friedensbitte_antwort(bigint,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare uid uuid := auth.uid(); f friedensbitten; k welt_kriege; txt text;$o0$, $n0$declare uid uuid := auth.uid(); f friedensbitten; k welt_kriege; txt text; sch record;$n0$);
  end if;
  if position($n1$  -- Mit dem Frieden ziehen alle Heere dieses Kriegs ab
  for sch in select * from schlachten where coalesce(krieg_id, krieg_beitrag) = k.id and status <> 'vorbei' loop
    update schlachten set status = 'vorbei', ergebnis = jsonb_build_object('abgesagt', true, 'text',
      'Frieden: ' || sch.a_name || ' ruft die Leute vor ' || ort_name(sch.ort) || ' zurück, bevor es zum Kampf kommt. Alle gehen heim.') where id = sch.id;
    update welt_ereignisse set erledigt = true, text = 'Abgeblasen: Mit dem Frieden ziehen die Truppen von ' || ort_name(sch.ort) || ' ab.' where id = sch.ereignis_id;
    update hinweise set erledigt = true where ref->>'schlacht' = sch.id::text and not erledigt;
  end loop;
  perform krieg_beenden(k.id);
$n1$ in d) = 0 then
    if position($o1$  perform krieg_beenden(k.id);
$o1$ in d) = 0 then raise exception 'Patch friedensbitte_antwort(bigint,boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  perform krieg_beenden(k.id);
$o1$, $n1$  -- Mit dem Frieden ziehen alle Heere dieses Kriegs ab
  for sch in select * from schlachten where coalesce(krieg_id, krieg_beitrag) = k.id and status <> 'vorbei' loop
    update schlachten set status = 'vorbei', ergebnis = jsonb_build_object('abgesagt', true, 'text',
      'Frieden: ' || sch.a_name || ' ruft die Leute vor ' || ort_name(sch.ort) || ' zurück, bevor es zum Kampf kommt. Alle gehen heim.') where id = sch.id;
    update welt_ereignisse set erledigt = true, text = 'Abgeblasen: Mit dem Frieden ziehen die Truppen von ' || ort_name(sch.ort) || ' ab.' where id = sch.ereignis_id;
    update hinweise set erledigt = true where ref->>'schlacht' = sch.id::text and not erledigt;
  end loop;
  perform krieg_beenden(k.id);
$n1$);
  end if;
  execute d;
end $p$;
