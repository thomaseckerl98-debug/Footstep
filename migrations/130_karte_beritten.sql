-- 130: Spieler auf der Weltkarte wissen, ob sie beritten sind (Pferdestall im Heimatdorf)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n$welt_spieler(pl.id, o.id, pl.id = me)::jsonb || jsonb_build_object('beritten', reise_tempo(pl.id) > 1, 'tempo', reise_tempo(pl.id))$n$ in d) = 0 then
    if position($o$json_agg(welt_spieler(pl.id, o.id, pl.id = me))$o$ in d) = 0 then raise exception 'Patch welt_karte: Ziel fehlt'; end if;
    d := replace(d, $o$json_agg(welt_spieler(pl.id, o.id, pl.id = me))$o$, $n$json_agg(welt_spieler(pl.id, o.id, pl.id = me)::jsonb || jsonb_build_object('beritten', reise_tempo(pl.id) > 1, 'tempo', reise_tempo(pl.id)))$n$);
  end if;
  execute d;
end $p$;
