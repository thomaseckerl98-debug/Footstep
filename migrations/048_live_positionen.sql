-- 048: Live-Positionen auf der Weltkarte (erzeugt von tools/m048.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_spieler(uuid,text,boolean)'::regprocedure);
  if position($n0$declare q record; t numeric; d numeric; de numeric; hx jsonb;$n0$ in d) = 0 then
    if position($o0$declare q record; t numeric; d numeric;$o0$ in d) = 0 then raise exception 'Patch welt_spieler(uuid,text,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare q record; t numeric; d numeric;$o0$, $n0$declare q record; t numeric; d numeric; de numeric; hx jsonb;$n0$);
  end if;
  if position($n1$'art', 'weg', 'reist', true, 'bis', l->>'bis', 'ab', l->>'ab', 't', round(t, 3),
      'von_pos', json_build_object('x', coalesce((pos->>'x')::numeric, a.x), 'y', coalesce((pos->>'y')::numeric, a.y)), 'nach_pos', json_build_object('x', b.x, 'y', b.y),$n1$ in d) = 0 then
    if position($o1$'art', 'weg', 'reist', true, 'bis', l->>'bis', 't', round(t, 3),$o1$ in d) = 0 then raise exception 'Patch welt_spieler(uuid,text,boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'art', 'weg', 'reist', true, 'bis', l->>'bis', 't', round(t, 3),$o1$, $n1$'art', 'weg', 'reist', true, 'bis', l->>'bis', 'ab', l->>'ab', 't', round(t, 3),
      'von_pos', json_build_object('x', coalesce((pos->>'x')::numeric, a.x), 'y', coalesce((pos->>'y')::numeric, a.y)), 'nach_pos', json_build_object('x', b.x, 'y', b.y),$n1$);
  end if;
  if position($n2$  d := q_draussen(q.id); de := d; t := 1;
  hx := (select jsonb_build_object('x', x, 'y', y) from welt_orte where id = p_ort);$n2$ in d) = 0 then
    if position($o2$  d := q_draussen(q.id); t := 1;$o2$ in d) = 0 then raise exception 'Patch welt_spieler(uuid,text,boolean): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$  d := q_draussen(q.id); t := 1;$o2$, $n2$  d := q_draussen(q.id); de := d; t := 1;
  hx := (select jsonb_build_object('x', x, 'y', y) from welt_orte where id = p_ort);$n2$);
  end if;
  if position($n3$'unterwegs', json_build_object('von_pos', case when q.warte_bis is not null and q.warte_bis > now() and q.flags ? 'pos_von' then (case when (q.flags->>'pos_von')::numeric >= 1 then q_pos(q.id, (q.flags->>'pos_von')::numeric) else hx end) end,
      'nach_pos', case when q.warte_bis is not null and q.warte_bis > now() and q.flags ? 'pos_von' then (case when de >= 1 then q_pos(q.id, de) else hx end) end, 'ab', q.updated_at,
      'titel', q.titel, 'art', q.art, 'ziel_art'$n3$ in d) = 0 then
    if position($o3$'unterwegs', json_build_object('titel', q.titel, 'art', q.art, 'ziel_art'$o3$ in d) = 0 then raise exception 'Patch welt_spieler(uuid,text,boolean): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$'unterwegs', json_build_object('titel', q.titel, 'art', q.art, 'ziel_art'$o3$, $n3$'unterwegs', json_build_object('von_pos', case when q.warte_bis is not null and q.warte_bis > now() and q.flags ? 'pos_von' then (case when (q.flags->>'pos_von')::numeric >= 1 then q_pos(q.id, (q.flags->>'pos_von')::numeric) else hx end) end,
      'nach_pos', case when q.warte_bis is not null and q.warte_bis > now() and q.flags ? 'pos_von' then (case when de >= 1 then q_pos(q.id, de) else hx end) end, 'ab', q.updated_at,
      'titel', q.titel, 'art', q.art, 'ziel_art'$n3$);
  end if;
  execute d;
end $p$;
