-- 112: Heer marschiert in der ersten Hälfte der Vorbereitung (erzeugt von tools/m112.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$               case when s.status = 'kampf' then 'Hier wird gekämpft!' when now() < s.prep_ab + (s.prep_bis - s.prep_ab) / 2 then s.a_name || ' zieht gegen ' || o.name || '.' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen,
               case when s.status <> 'kampf' then s.prep_ab end marsch_ab, case when s.status <> 'kampf' then s.prep_ab + (s.prep_bis - s.prep_ab) / 2 end marsch_an, ao.x von_x, ao.y von_y
$n0$ in d) = 0 then
    if position($o0$               case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen
$o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$               case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen
$o0$, $n0$               case when s.status = 'kampf' then 'Hier wird gekämpft!' when now() < s.prep_ab + (s.prep_bis - s.prep_ab) / 2 then s.a_name || ' zieht gegen ' || o.name || '.' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis, s.a_ort gegen,
               case when s.status <> 'kampf' then s.prep_ab end marsch_ab, case when s.status <> 'kampf' then s.prep_ab + (s.prep_bis - s.prep_ab) / 2 end marsch_an, ao.x von_x, ao.y von_y
$n0$);
  end if;
  if position($n1$s.ende_bis, null::text, null::timestamptz, null::timestamptz, null::int, null::int
          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)$n1$ in d) = 0 then
    if position($o1$s.ende_bis, null::text
          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)$o1$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$s.ende_bis, null::text
          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)$o1$, $n1$s.ende_bis, null::text, null::timestamptz, null::timestamptz, null::int, null::int
          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)$n1$);
  end if;
  if position($n2$else k.a_ort end, null::timestamptz, null::timestamptz, null::int, null::int
          from welt_kriege k$n2$ in d) = 0 then
    if position($o2$else k.a_ort end
          from welt_kriege k$o2$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$else k.a_ort end
          from welt_kriege k$o2$, $n2$else k.a_ort end, null::timestamptz, null::timestamptz, null::int, null::int
          from welt_kriege k$n2$);
  end if;
  if position($n3$+ interval '36 hours', null::text, null::timestamptz, null::timestamptz, null::int, null::int
$n3$ in d) = 0 then
    if position($o3$+ interval '36 hours', null::text
$o3$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$+ interval '36 hours', null::text
$o3$, $n3$+ interval '36 hours', null::text, null::timestamptz, null::timestamptz, null::int, null::int
$n3$);
  end if;
  execute d;
end $p$;
