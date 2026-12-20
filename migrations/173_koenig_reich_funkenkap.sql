
-- Funkenkap wird Teil des Reiches, Tommi wird Herr des Ortes
update public.welt_orte set reich = 'r_f2c706b2', herr = '8adc8132-d453-4265-b29b-1598cc4cd295', haltung = 'friedlich', unruhe = 0
 where id = 'funkenkap' and herr is null;

-- Dorf anlegen (falls noch nicht geschehen) und Tommi als Dorfmeister eintragen
do $$
declare vid bigint;
begin
  select village_id into vid from public.welt_orte where id = 'funkenkap';
  if vid is null then
    vid := dorf_anlegen('funkenkap');
  end if;
  select village_id into vid from public.welt_orte where id = 'funkenkap';
  if vid is null then raise exception 'Funkenkap hat nach dorf_anlegen keine village_id.'; end if;
  update public.dorf_amt set meister_typ = 'spieler', meister_player = '8adc8132-d453-4265-b29b-1598cc4cd295', seit = now() where village_id = vid;
  if not found then raise exception 'Kein Amt für Funkenkap (village %) gefunden.', vid; end if;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_einziehen()'::regprocedure);
  if position($n0$  if amt_ist_meister(uid, alt) and not (reich_meins_gegruendet(uid) is not null and exists (select 1 from welt_orte o2 where o2.village_id = alt and o2.reich = reich_meins_gegruendet(uid))) then$n0$ in d) = 0 then
    if position($o0$  if amt_ist_meister(uid, alt) then$o0$ in d) = 0 then raise exception 'Patch dorf_einziehen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if amt_ist_meister(uid, alt) then$o0$, $n0$  if amt_ist_meister(uid, alt) and not (reich_meins_gegruendet(uid) is not null and exists (select 1 from welt_orte o2 where o2.village_id = alt and o2.reich = reich_meins_gegruendet(uid))) then$n0$);
  end if;
  execute d;
end $p$;
