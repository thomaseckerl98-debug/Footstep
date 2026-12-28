do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_aufgebot_tick()'::regprocedure);
  if position($n0$h.ref @> jsonb_build_object('aufgebot_fertig', x.schlacht_id)$n0$ in d) = 0 then
    if position($o0$h.ref = jsonb_build_object('aufgebot_fertig', x.schlacht_id)$o0$ in d) = 0 then raise exception 'Patch reich_aufgebot_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$h.ref = jsonb_build_object('aufgebot_fertig', x.schlacht_id)$o0$, $n0$h.ref @> jsonb_build_object('aufgebot_fertig', x.schlacht_id)$n0$);
  end if;
  if position($n1$from reich_aufgebot x join schlachten sx on sx.id = x.schlacht_id where x.von is not null and not x.gegenruf and sx.status <> 'vorbei' group by 1, 2, 3$n1$ in d) = 0 then
    if position($o1$from reich_aufgebot x where x.von is not null and not x.gegenruf group by 1, 2, 3$o1$ in d) = 0 then raise exception 'Patch reich_aufgebot_tick(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$from reich_aufgebot x where x.von is not null and not x.gegenruf group by 1, 2, 3$o1$, $n1$from reich_aufgebot x join schlachten sx on sx.id = x.schlacht_id where x.von is not null and not x.gegenruf and sx.status <> 'vorbei' group by 1, 2, 3$n1$);
  end if;
  execute d;
end $p$;


-- Veraltete offene Hinweise zu beendeten Schlachten erledigen (nur Markierung, nichts wird gelöscht)
update hinweise h set erledigt = true
  where not h.erledigt and h.ref ? 'aufgebot_fertig'
    and exists (select 1 from schlachten s where s.id = (h.ref->>'aufgebot_fertig')::bigint and s.status = 'vorbei');


create or replace function public.npc_handel_tick() returns int
language plpgsql security definer set search_path = public as $$
declare a welt_orte; b welt_orte; pa jsonb; pb jsonb; hid bigint; n int := 0;
begin
  -- Höchstens ein Abkommen pro Lauf, mit 1/3 Wahrscheinlichkeit (gleichmäßig über die Stunden verteilt)
  if random() > 1 / 3.0 then return 0; end if;
  for a in
    select o.* from welt_orte o
    where o.village_id is not null and o.herr is null
      and not exists (select 1 from profiles p where p.dorf_id = o.village_id)
      and handel_anzahl(o.id) < handel_max(o.village_id)
    order by random()
  loop
    for b in
      select o.* from welt_orte o
      where o.village_id is not null and o.herr is null and o.id <> a.id
        and not exists (select 1 from profiles p where p.dorf_id = o.village_id)
        and handel_anzahl(o.id) < handel_max(o.village_id)
        and reise_minuten(a.id, o.id) <= 240
        and not handel_krieg(a.id, o.id)
        and not exists (select 1 from handelsabkommen x where x.status in ('aktiv', 'angefragt') and ((x.a_ort = a.id and x.b_ort = o.id) or (x.a_ort = o.id and x.b_ort = a.id)))
        and not exists (select 1 from welt_beziehungen w where w.art in ('rivalitaet', 'furcht') and ((w.a = a.id and w.b = o.id) or (w.a = o.id and w.b = a.id)))
      order by random()
    loop
      pa := handel_profil(a.id); pb := handel_profil(b.id);
      continue when not (exists (select 1 from jsonb_array_elements_text(pa->'bietet') x where pb->'braucht' ? x.value)
                     and exists (select 1 from jsonb_array_elements_text(pb->'bietet') y where pa->'braucht' ? y.value));
      insert into handelsabkommen (a_ort, b_ort, von, status, seit, grund)
        values (a.id, b.id, null, 'aktiv', now(), 'NPC-Handel') returning id into hid;
      perform handel_aktiviert(hid);
      n := n + 1;
      return n;
    end loop;
  end loop;
  return n;
end $$;

do $c$ begin perform cron.unschedule('mossheart-npc-handel'); exception when others then null; end $c$;
select cron.schedule('mossheart-npc-handel', '37 * * * *', 'select public.npc_handel_tick()');

