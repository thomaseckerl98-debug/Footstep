-- 063: Wahltag + kleines Brett (erzeugt von tools/m063.py)

-- Nächster Wahltermin, der nicht heute ist (nach einer Versammlung am Wahltag)
create or replace function public.wahltag_nach_heute() returns timestamptz language sql stable set search_path = public as $$
  select naechster_wahltag() + case when (naechster_wahltag() at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date then interval '7 days' else interval '0' end;
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.amt_status()'::regprocedure);
  if position($n0$    if a.meister_typ = 'spieler' then frei := false; grund := 'Du bist bereits Dorfmeister.';
    elsif a.naechste_wahl is not null and (a.naechste_wahl at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date and coalesce(a.wahl_ab, now()) <= now() then frei := true; grund := null;
    elsif not (weg->>'zeit_ok')::boolean then$n0$ in d) = 0 then
    if position($o0$    if a.meister_typ = 'spieler' then frei := false; grund := 'Du bist bereits Dorfmeister.';
    elsif not (weg->>'zeit_ok')::boolean then$o0$ in d) = 0 then raise exception 'Patch amt_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if a.meister_typ = 'spieler' then frei := false; grund := 'Du bist bereits Dorfmeister.';
    elsif not (weg->>'zeit_ok')::boolean then$o0$, $n0$    if a.meister_typ = 'spieler' then frei := false; grund := 'Du bist bereits Dorfmeister.';
    elsif a.naechste_wahl is not null and (a.naechste_wahl at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date and coalesce(a.wahl_ab, now()) <= now() then frei := true; grund := null;
    elsif not (weg->>'zeit_ok')::boolean then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.amt_wahl(quest_runs)'::regprocedure);
  if position($n0$  if ja > nein then
    update dorf_amt set naechste_wahl = wahltag_nach_heute() where village_id = v;
    perform eco_log(v, 'amt', 'Die Bürgerversammlung hat '$n0$ in d) = 0 then
    if position($o0$  if ja > nein then
    perform eco_log(v, 'amt', 'Die Bürgerversammlung hat '$o0$ in d) = 0 then raise exception 'Patch amt_wahl(quest_runs): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if ja > nein then
    perform eco_log(v, 'amt', 'Die Bürgerversammlung hat '$o0$, $n0$  if ja > nein then
    update dorf_amt set naechste_wahl = wahltag_nach_heute() where village_id = v;
    perform eco_log(v, 'amt', 'Die Bürgerversammlung hat '$n0$);
  end if;
  if position($n1$update dorf_amt set wahl_ab = now() + interval '4 days', naechste_wahl = wahltag_nach_heute() where village_id = v;$n1$ in d) = 0 then
    if position($o1$update dorf_amt set wahl_ab = now() + interval '4 days', naechste_wahl = naechster_wahltag() where village_id = v;$o1$ in d) = 0 then raise exception 'Patch amt_wahl(quest_runs): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$update dorf_amt set wahl_ab = now() + interval '4 days', naechste_wahl = naechster_wahltag() where village_id = v;$o1$, $n1$update dorf_amt set wahl_ab = now() + interval '4 days', naechste_wahl = wahltag_nach_heute() where village_id = v;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.amt_wahlen_pruefen()'::regprocedure);
  if position($n0$and not exists (select 1 from welt_orte w where w.village_id = a.village_id and w.herr is not null)
      and not exists (select 1 from quest_runs q where q.status = 'laeuft' and q.quest_id = 'chronik_3' and q.player_id in (select dorf_spieler(a.village_id))) loop$n0$ in d) = 0 then
    if position($o0$and not exists (select 1 from welt_orte w where w.village_id = a.village_id and w.herr is not null) loop$o0$ in d) = 0 then raise exception 'Patch amt_wahlen_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$and not exists (select 1 from welt_orte w where w.village_id = a.village_id and w.herr is not null) loop$o0$, $n0$and not exists (select 1 from welt_orte w where w.village_id = a.village_id and w.herr is not null)
      and not exists (select 1 from quest_runs q where q.status = 'laeuft' and q.quest_id = 'chronik_3' and q.player_id in (select dorf_spieler(a.village_id))) loop$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_board()'::regprocedure);
  if position($n0$and status = 'offen' and tag < d - 6 and slot not like 'folge%'$n0$ in d) = 0 then
    if position($o0$and status = 'offen' and tag < d - 2 and slot not like 'folge%'$o0$ in d) = 0 then raise exception 'Patch quest_board(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$and status = 'offen' and tag < d - 2 and slot not like 'folge%'$o0$, $n0$and status = 'offen' and tag < d - 6 and slot not like 'folge%'$n0$);
  end if;
  if position($n1$  foreach sl in array array['einfach', 'mittel', 'schwer'] loop
    continue when exists (select 1 from quest_offers o where o.player_id = uid and o.slot in (sl, sl || '2') and ((o.status in ('offen', 'angenommen') and o.tag >= d - 6) or (o.tag = d and o.status <> 'abgelaufen')
        or (o.status = 'erledigt' and exists (select 1 from quest_runs r where r.id = o.run_id and (r.updated_at at time zone 'Europe/Berlin')::date = d))));$n1$ in d) = 0 then
    if position($o1$  foreach sl in array array['einfach', 'einfach2', 'mittel', 'mittel2', 'schwer'] loop
    continue when exists (select 1 from quest_offers where player_id = uid and slot = sl and ((status in ('offen', 'angenommen') and tag >= d - 2) or (tag = d and status <> 'abgelaufen')));$o1$ in d) = 0 then raise exception 'Patch quest_board(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  foreach sl in array array['einfach', 'einfach2', 'mittel', 'mittel2', 'schwer'] loop
    continue when exists (select 1 from quest_offers where player_id = uid and slot = sl and ((status in ('offen', 'angenommen') and tag >= d - 2) or (tag = d and status <> 'abgelaufen')));$o1$, $n1$  foreach sl in array array['einfach', 'mittel', 'schwer'] loop
    continue when exists (select 1 from quest_offers o where o.player_id = uid and o.slot in (sl, sl || '2') and ((o.status in ('offen', 'angenommen') and o.tag >= d - 6) or (o.tag = d and o.status <> 'abgelaufen')
        or (o.status = 'erledigt' and exists (select 1 from quest_runs r where r.id = o.run_id and (r.updated_at at time zone 'Europe/Berlin')::date = d))));$n1$);
  end if;
  if position($n2$      and not exists (select 1 from quest_offers o where o.player_id = uid and o.template_id = q.id and o.status = 'offen')
      and not exists (select 1 from quest_offers o2 where o2.player_id = uid and o2.slot like 'folge%' and o2.status in ('offen', 'angenommen')) loop$n2$ in d) = 0 then
    if position($o2$      and not exists (select 1 from quest_offers o where o.player_id = uid and o.template_id = q.id and o.status = 'offen') loop$o2$ in d) = 0 then raise exception 'Patch quest_board(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$      and not exists (select 1 from quest_offers o where o.player_id = uid and o.template_id = q.id and o.status = 'offen') loop$o2$, $n2$      and not exists (select 1 from quest_offers o where o.player_id = uid and o.template_id = q.id and o.status = 'offen')
      and not exists (select 1 from quest_offers o2 where o2.player_id = uid and o2.slot like 'folge%' and o2.status in ('offen', 'angenommen')) loop$n2$);
  end if;
  if position($n3$    if rol is not null then insert into quest_offers (player_id, tag, slot, template_id, rollen) values (uid, d, 'folge_' || left(t.id, 40), t.id, rol) on conflict do nothing; exit; end if;$n3$ in d) = 0 then
    if position($o3$    if rol is not null then insert into quest_offers (player_id, tag, slot, template_id, rollen) values (uid, d, 'folge_' || left(t.id, 40), t.id, rol) on conflict do nothing; end if;$o3$ in d) = 0 then raise exception 'Patch quest_board(): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$    if rol is not null then insert into quest_offers (player_id, tag, slot, template_id, rollen) values (uid, d, 'folge_' || left(t.id, 40), t.id, rol) on conflict do nothing; end if;$o3$, $n3$    if rol is not null then insert into quest_offers (player_id, tag, slot, template_id, rollen) values (uid, d, 'folge_' || left(t.id, 40), t.id, rol) on conflict do nothing; exit; end if;$n3$);
  end if;
  if position($n4$else o.tag + 6 end$n4$ in d) = 0 then
    if position($o4$else o.tag + 2 end$o4$ in d) = 0 then raise exception 'Patch quest_board(): Ziel 4 fehlt'; end if;
    d := replace(d, $o4$else o.tag + 2 end$o4$, $n4$else o.tag + 6 end$n4$);
  end if;
  if position($n5$((o.status in ('offen', 'angenommen') and o.tag >= d - 6) or (o.status = 'erledigt' and o.tag = d))$n5$ in d) = 0 then
    if position($o5$((o.status in ('offen', 'angenommen') and o.tag >= d - 2) or (o.status = 'erledigt' and o.tag = d))$o5$ in d) = 0 then raise exception 'Patch quest_board(): Ziel 5 fehlt'; end if;
    d := replace(d, $o5$((o.status in ('offen', 'angenommen') and o.tag >= d - 2) or (o.status = 'erledigt' and o.tag = d))$o5$, $n5$((o.status in ('offen', 'angenommen') and o.tag >= d - 6) or (o.status = 'erledigt' and o.tag = d))$n5$);
  end if;
  execute d;
end $p$;


-- Jetzt schon verkleinern: hängt in einer Stufe ein zweiter offener Auftrag, wird er abgenommen
update public.quest_offers o set status = 'abgelaufen', tag = tag - 40
 where o.status = 'offen' and o.slot in ('einfach2', 'mittel2')
   and exists (select 1 from public.quest_offers b where b.player_id = o.player_id and b.slot = replace(o.slot, '2', '') and b.status in ('offen', 'angenommen') and b.tag >= public.berlin_day() - 6);
