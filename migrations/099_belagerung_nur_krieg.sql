-- 099: Belagerung nur im Krieg (erzeugt von tools/m099.py)
create or replace function sch_echt(s schlachten) returns boolean language sql stable as $$
  select s.art <> 'belagerung' or s.krieg_id is not null or s.a_spieler is not null or coalesce(s.erobern, false) $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_status()'::regprocedure);
  if position($n0$select json_build_object('id', s.id, 'art', s.art, 'echt', sch_echt(s), 'ort', s.ort,$n0$ in d) = 0 then
    if position($o0$select json_build_object('id', s.id, 'art', s.art, 'ort', s.ort,$o0$ in d) = 0 then raise exception 'Patch schlacht_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select json_build_object('id', s.id, 'art', s.art, 'ort', s.ort,$o0$, $n0$select json_build_object('id', s.id, 'art', s.art, 'echt', sch_echt(s), 'ort', s.ort,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$         where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and sch_echt(s)
        union all
        select 'ueberfall', o.id, o.name, o.x, o.y, '#2a2420', s.status, s.a_name, greatest(1, round(s.a_basis))::int,
               case s.status when 'kampf' then 'Überfall auf ' || o.name || ' – hier wird gekämpft!' else s.a_name || ' streifen um ' || o.name || '. Ein Überfall droht.' end, s.ende_bis, null::text
          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)
        union all
        select 'heerlager'$n0$ in d) = 0 then
    if position($o0$         where s.status in ('angekuendigt', 'vorbereitung', 'kampf')
        union all
        select 'heerlager'$o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$         where s.status in ('angekuendigt', 'vorbereitung', 'kampf')
        union all
        select 'heerlager'$o0$, $n0$         where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and sch_echt(s)
        union all
        select 'ueberfall', o.id, o.name, o.x, o.y, '#2a2420', s.status, s.a_name, greatest(1, round(s.a_basis))::int,
               case s.status when 'kampf' then 'Überfall auf ' || o.name || ' – hier wird gekämpft!' else s.a_name || ' streifen um ' || o.name || '. Ein Überfall droht.' end, s.ende_bis, null::text
          from schlachten s join welt_orte o on o.id = s.ort where s.status in ('angekuendigt', 'vorbereitung', 'kampf') and not sch_echt(s)
        union all
        select 'heerlager'$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_neu(text,text,text,text,text,text,numeric,numeric,text,text,uuid,uuid)'::regprocedure);
  if position($n0$case p_art when 'belagerung' then case when (p_a_spieler is null and coalesce((select art from welt_orte where id = p_a_ort), 'dorf') not in ('stadt', 'grossstadt', 'burg')) then 'Überfall: ' else 'Belagerung: ' end when 'zweikampf'$n0$ in d) = 0 then
    if position($o0$case p_art when 'belagerung' then 'Belagerung: ' when 'zweikampf'$o0$ in d) = 0 then raise exception 'Patch sch_neu(text,text,text,text,text,text,numeric,numeric,text,text,uuid,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$case p_art when 'belagerung' then 'Belagerung: ' when 'zweikampf'$o0$, $n0$case p_art when 'belagerung' then case when (p_a_spieler is null and coalesce((select art from welt_orte where id = p_a_ort), 'dorf') not in ('stadt', 'grossstadt', 'burg')) then 'Überfall: ' else 'Belagerung: ' end when 'zweikampf'$n0$);
  end if;
  if position($n1$case p_art when 'belagerung' then p_a_name || case when (p_a_spieler is null and coalesce((select art from welt_orte where id = p_a_ort), 'dorf') not in ('stadt', 'grossstadt', 'burg')) then ' überfallen ' else ' belagern ' end || ort_name(p_ort) when 'zweikampf'$n1$ in d) = 0 then
    if position($o1$case p_art when 'belagerung' then p_a_name || ' belagern ' || ort_name(p_ort) when 'zweikampf'$o1$ in d) = 0 then raise exception 'Patch sch_neu(text,text,text,text,text,text,numeric,numeric,text,text,uuid,uuid): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$case p_art when 'belagerung' then p_a_name || ' belagern ' || ort_name(p_ort) when 'zweikampf'$o1$, $n1$case p_art when 'belagerung' then p_a_name || case when (p_a_spieler is null and coalesce((select art from welt_orte where id = p_a_ort), 'dorf') not in ('stadt', 'grossstadt', 'burg')) then ' überfallen ' else ' belagern ' end || ort_name(p_ort) when 'zweikampf'$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen(bigint)'::regprocedure);
  if position($n0$when 'belagerung' then case when vsieg then s.v_name || ' hält stand. ' || case when sch_echt(s) then 'Die Belagerung durch ' || s.a_name || ' ist gebrochen. ' else 'Der Überfall von ' || s.a_name || ' ist abgewehrt. ' end$n0$ in d) = 0 then
    if position($o0$when 'belagerung' then case when vsieg then s.v_name || ' hält stand. Die Belagerung durch ' || s.a_name || ' ist gebrochen. '$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$when 'belagerung' then case when vsieg then s.v_name || ' hält stand. Die Belagerung durch ' || s.a_name || ' ist gebrochen. '$o0$, $n0$when 'belagerung' then case when vsieg then s.v_name || ' hält stand. ' || case when sch_echt(s) then 'Die Belagerung durch ' || s.a_name || ' ist gebrochen. ' else 'Der Überfall von ' || s.a_name || ' ist abgewehrt. ' end$n0$);
  end if;
  if position($n1$when 'belagerung' then case when vsieg then case when sch_echt(s) then 'Belagerung abgewehrt' else 'Überfall abgewehrt' end else 'Belagerung gewonnen' end$n1$ in d) = 0 then
    if position($o1$when 'belagerung' then case when vsieg then 'Belagerung abgewehrt' else 'Belagerung gewonnen' end$o1$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$when 'belagerung' then case when vsieg then 'Belagerung abgewehrt' else 'Belagerung gewonnen' end$o1$, $n1$when 'belagerung' then case when vsieg then case when sch_echt(s) then 'Belagerung abgewehrt' else 'Überfall abgewehrt' end else 'Belagerung gewonnen' end$n1$);
  end if;
  execute d;
end $p$;
