-- 062: Wahl montags 18 Uhr (erzeugt von tools/m062.py)

-- Nächster Montag 18:00 Berliner Zeit, der noch in der Zukunft liegt
create or replace function public.naechster_wahltag() returns timestamptz language sql stable set search_path = public as $$
  select (s + case when s <= (now() at time zone 'Europe/Berlin') then interval '7 days' else interval '0' end) at time zone 'Europe/Berlin'
  from (select date_trunc('week', now() at time zone 'Europe/Berlin') + interval '18 hours' s) x;
$$;
-- Alter Name bleibt für bestehende Aufrufer, zeigt jetzt auf Montag
create or replace function public.naechster_sonntag() returns timestamptz language sql stable set search_path = public as $$ select naechster_wahltag(); $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.amt_wahl(quest_runs)'::regprocedure);
  if position($n0$naechste_wahl = naechster_wahltag() where village_id = v;$n0$ in d) = 0 then
    if position($o0$naechste_wahl = now() + interval '7 days' where village_id = v;$o0$ in d) = 0 then raise exception 'Patch amt_wahl(quest_runs): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$naechste_wahl = now() + interval '7 days' where village_id = v;$o0$, $n0$naechste_wahl = naechster_wahltag() where village_id = v;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.amt_auto_wahl(bigint,uuid)'::regprocedure);
  if position($n0$update dorf_amt set naechste_wahl = naechster_wahltag() where village_id = p_v;$n0$ in d) = 0 then
    if position($o0$update dorf_amt set naechste_wahl = now() + interval '7 days' where village_id = p_v;$o0$ in d) = 0 then raise exception 'Patch amt_auto_wahl(bigint,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$update dorf_amt set naechste_wahl = now() + interval '7 days' where village_id = p_v;$o0$, $n0$update dorf_amt set naechste_wahl = naechster_wahltag() where village_id = p_v;$n0$);
  end if;
  execute d;
end $p$;


-- Laufende Termine auf den nächsten Montag 18 Uhr legen
update public.dorf_amt set naechste_wahl = naechster_wahltag() where naechste_wahl is not null;
