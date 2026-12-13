-- 137: Lehen-Bedingungen – „Neutral“ zählt als „nicht feind“ (vorher fiel Stufe −1 „Neutral“ durch);
--      Entfernung und Beziehung stehen mit Zahlen in der Bedingung, damit klar ist, was fehlt.
do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_info(text)'::regprocedure);
  if position('Laufzeit ' in d) = 0 then
    if position($o$jsonb_build_object('text', 'Nachbarort (höchstens etwa einen halben Tagesmarsch entfernt)', 'ok', d <= 700),$o$ in d) = 0
       or position($o$jsonb_build_object('text', 'Man ist euch nicht feind', 'ok', dipl_stufe(dipl_punkte(heim, p_ort)) >= 0),$o$ in d) = 0 then raise exception 'Patch lehen_info: Ziel fehlt'; end if;
    d := replace(d, $o$jsonb_build_object('text', 'Nachbarort (höchstens etwa einen halben Tagesmarsch entfernt)', 'ok', d <= 700),$o$,
      $n$jsonb_build_object('text', 'Nachbarort (höchstens etwa einen halben Tagesmarsch entfernt)' || case when d > 700 then ' – ' || o.name || ' liegt ' || reise_minuten(heim, p_ort) || ' Min. zu Fuß entfernt, erlaubt sind etwa ' || round(700 / 4000.0 * 240) || ' Min. (Laufzeit ohne Pferd)' else '' end, 'ok', d <= 700),$n$);
    d := replace(d, $o$jsonb_build_object('text', 'Man ist euch nicht feind', 'ok', dipl_stufe(dipl_punkte(heim, p_ort)) >= 0),$o$,
      $n$jsonb_build_object('text', 'Man ist euch nicht feind (Beziehung: ' || dipl_name(dipl_stufe(dipl_punkte(heim, p_ort)), false) || case when dipl_stufe(dipl_punkte(heim, p_ort)) < -1 then ' – Geschenke, Handel und Aufträge dort verbessern sie' else '' end || ')', 'ok', dipl_stufe(dipl_punkte(heim, p_ort)) >= -1),$n$);
  end if;
  execute d;
end $p$;
