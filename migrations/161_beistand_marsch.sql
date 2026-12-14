do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$coalesce((select w.id from welt_orte w where w.id = t.herkunft or w.name = t.herkunft order by (w.id = t.herkunft) desc limit 1), heim_ort(t.player_id)) von$n0$ in d) = 0 then
    if position($o0$coalesce((select w.id from welt_orte w where w.name = t.herkunft limit 1), heim_ort(t.player_id)) von$o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$coalesce((select w.id from welt_orte w where w.name = t.herkunft limit 1), heim_ort(t.player_id)) von$o0$, $n0$coalesce((select w.id from welt_orte w where w.id = t.herkunft or w.name = t.herkunft order by (w.id = t.herkunft) desc limit 1), heim_ort(t.player_id)) von$n0$);
  end if;
  execute d;
end $p$;
