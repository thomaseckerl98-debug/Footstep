-- 052: Überfall-Rundung (erzeugt von tools/m052.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$round((b * (0.8 + random() * 0.6))::numeric, 1)$n0$ in d) = 0 then
    if position($o0$round(b * (0.8 + random() * 0.6), 1)$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$round(b * (0.8 + random() * 0.6), 1)$o0$, $n0$round((b * (0.8 + random() * 0.6))::numeric, 1)$n0$);
  end if;
  if position($n1$round((b * (0.7 + random() * 0.6))::numeric, 1)$n1$ in d) = 0 then
    if position($o1$round(b * (0.7 + random() * 0.6), 1)$o1$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$round(b * (0.7 + random() * 0.6), 1)$o1$, $n1$round((b * (0.7 + random() * 0.6))::numeric, 1)$n1$);
  end if;
  execute d;
end $p$;
