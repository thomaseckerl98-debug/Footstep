-- Namen im neuen Dorf

-- Gibt Bewohnern Namen, bis die Zahl für die Dorfgröße erreicht ist (npc_namen_cap); bunte Berufe zuerst
create or replace function public.npc_benennen(p_v bigint) returns integer language plpgsql security definer set search_path to 'public' as $f$
declare n int;
begin
  with frei as (
    select x.id, row_number() over (order by x.rang, x.bitte desc, random()) nr from (
      select n.id, row_number() over (partition by n.job order by random()) + (select count(*) from npcs o where o.village_id = p_v and o.tot_at is null and not o.namenlos and o.job = n.job) rang,
             exists (select 1 from tagwerk_arten a where n.job = any(a.jobs)) bitte
        from npcs n where n.village_id = p_v and n.tot_at is null and n.namenlos) x)
  update npcs set namenlos = false where id in (select id from frei where nr <= npc_namen_cap(p_v) - (select count(*) from npcs where village_id = p_v and tot_at is null and not namenlos));
  get diagnostics n = row_count; return n;
end $f$;
revoke execute on function public.npc_benennen(bigint) from public, anon, authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.on_village_created()'::regprocedure);
  if position($n0$  perform assign_start_residents(new.id);
  perform npc_benennen(new.id);
$n0$ in d) = 0 then
    if position($o0$  perform assign_start_residents(new.id);
$o0$ in d) = 0 then raise exception 'Patch on_village_created(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  perform assign_start_residents(new.id);
$o0$, $n0$  perform assign_start_residents(new.id);
  perform npc_benennen(new.id);
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.tagwerk_fertig(bigint, boolean)'::regprocedure);
  if position($n0$  -- Wer geholfen bekommt, stellt sich vor (höchstens zwei über der üblichen Zahl)
  if p_erfolg and n.namenlos and n.village_id = vid and (select count(*) from npcs x where x.village_id = vid and x.tot_at is null and not x.namenlos) < npc_namen_cap(vid) + 2 then
    update npcs set namenlos = false where id = n.id;
    extra := trim(extra || ' „Ich bin übrigens ' || n.name || '.“ Ab jetzt könnt ihr miteinander reden.');
  end if;
  if p_erfolg and random() < 0.08 then
$n0$ in d) = 0 then
    if position($o0$  if p_erfolg and random() < 0.08 then
$o0$ in d) = 0 then raise exception 'Patch tagwerk_fertig(bigint, boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if p_erfolg and random() < 0.08 then
$o0$, $n0$  -- Wer geholfen bekommt, stellt sich vor (höchstens zwei über der üblichen Zahl)
  if p_erfolg and n.namenlos and n.village_id = vid and (select count(*) from npcs x where x.village_id = vid and x.tot_at is null and not x.namenlos) < npc_namen_cap(vid) + 2 then
    update npcs set namenlos = false where id = n.id;
    extra := trim(extra || ' „Ich bin übrigens ' || n.name || '.“ Ab jetzt könnt ihr miteinander reden.');
  end if;
  if p_erfolg and random() < 0.08 then
$n0$);
  end if;
  execute d;
end $p$;

select npc_benennen(id) from public.villages;
