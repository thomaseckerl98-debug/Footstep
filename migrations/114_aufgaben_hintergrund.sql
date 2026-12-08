-- 114: Vorbereitungsaufgaben blockieren nichts mehr (erzeugt von tools/m114.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.pruefe_frei()'::regprocedure);
  if position($n0$  -- (seit 114: Vorbereitungsaufgaben laufen im Hintergrund weiter)
$n0$ in d) = 0 then
    if position($o0$  if exists (select 1 from schlacht_aufgaben where player_id = auth.uid() and not fertig and bis > now()) then raise exception 'Du bist gerade mit der Kampfvorbereitung beschäftigt.'; end if;
$o0$ in d) = 0 then raise exception 'Patch pruefe_frei(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if exists (select 1 from schlacht_aufgaben where player_id = auth.uid() and not fertig and bis > now()) then raise exception 'Du bist gerade mit der Kampfvorbereitung beschäftigt.'; end if;
$o0$, $n0$  -- (seit 114: Vorbereitungsaufgaben laufen im Hintergrund weiter)
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_autoreise_tick()'::regprocedure);
  if position($n0$$n0$ in d) = 0 then
    if position($o0$    if exists (select 1 from schlacht_aufgaben where player_id = r.uid and not fertig and bis > now()) then continue; end if;
$o0$ in d) = 0 then raise exception 'Patch schlacht_autoreise_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if exists (select 1 from schlacht_aufgaben where player_id = r.uid and not fertig and bis > now()) then continue; end if;
$o0$, $n0$$n0$);
  end if;
  execute d;
end $p$;
