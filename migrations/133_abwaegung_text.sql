-- 133: Abwägung nennt die neuen Wege der Überzeugung
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_abwaegung(text,text,uuid)'::regprocedure);
  d := replace(d, $o$'Überzeugung (Gesandte, Besuche, Aufträge)'$o$, $n$'Überzeugung (Geschenke, Missionen, Besuche, Aufträge)'$n$);
  execute d;
end $p$;
