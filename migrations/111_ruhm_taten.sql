-- 111: Ruhm aus allen ruhmreichen Taten (erzeugt von tools/m111.py)
-- Ruhm je abgeschlossenem Abenteuer: nach Art und Schwere
create or replace function quest_ruhm(p_art text, p_schwer integer) returns integer language sql immutable set search_path = public as $$
  select case p_art
    when 'brett' then (array[1, 2, 4])[least(3, greatest(1, coalesce(p_schwer, 1)))]
    when 'haupt' then (array[2, 4, 6])[least(3, greatest(1, coalesce(p_schwer, 1)))]
    when 'chronik' then (array[5, 8, 12])[least(3, greatest(1, coalesce(p_schwer, 1)))]
    when 'ki' then least(3, greatest(1, coalesce(p_schwer, 1)))
    when 'erkundung' then 1 when 'ort' then 2 when 'welt' then 15 else 0 end; $$;

-- Wer schon Abenteuer erledigt hat, bekommt den Ruhm einmalig nachgezahlt (Weltgeschichten gaben schon vorher 15)
create table if not exists ruhm_nachzahlung (player_id uuid primary key references profiles(id) on delete cascade, ruhm integer not null, am timestamptz not null default now());
alter table ruhm_nachzahlung enable row level security;
with summe as (
  select q.player_id, sum(quest_ruhm(t.art, t.schwierigkeit))::int r
  from quest_runs q join quest_templates t on t.id = q.quest_id
  where q.status = 'fertig' and t.art <> 'welt' group by q.player_id),
neu as (insert into ruhm_nachzahlung (player_id, ruhm) select player_id, r from summe where r > 0 on conflict (player_id) do nothing returning player_id, ruhm)
update profiles p set ruhm = coalesce(p.ruhm, 0) + n.ruhm from neu n where p.id = n.player_id;
do $n$ declare x record; begin
  for x in select n.player_id, n.ruhm from ruhm_nachzahlung n where n.am > now() - interval '1 minute' loop
    perform hinweis_neu(x.player_id, 'info', 'Ruhm für deine Abenteuer: +' || x.ruhm,
      'Ab jetzt bringen alle ruhmreichen Taten Ruhm – nicht nur Kriege. Für die Abenteuer, die du schon bestanden hast, bekommst du ' || x.ruhm || ' Ruhm nachgezahlt.',
      jsonb_build_object('ruhm_nachzahlung', true));
  end loop;
end $n$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.trg_quest_ansehen()'::regprocedure);
  if position($n0$    if quest_ruhm(t.art, t.schwierigkeit) > 0 then update profiles set ruhm = coalesce(ruhm, 0) + quest_ruhm(t.art, t.schwierigkeit) where id = new.player_id; end if;$n0$ in d) = 0 then
    if position($o0$    if t.art = 'welt' then update profiles set ruhm = ruhm + 15 where id = new.player_id; end if;$o0$ in d) = 0 then raise exception 'Patch trg_quest_ansehen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if t.art = 'welt' then update profiles set ruhm = ruhm + 15 where id = new.player_id; end if;$o0$, $n0$    if quest_ruhm(t.art, t.schwierigkeit) > 0 then update profiles set ruhm = coalesce(ruhm, 0) + quest_ruhm(t.art, t.schwierigkeit) where id = new.player_id; end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_kampf_ende(bigint,boolean)'::regprocedure);
  if position($n0$    perform ansehen_add(uid, 6, 'Für ' || ort_name(fuer) || ' gekämpft'); update profiles set ruhm = coalesce(ruhm, 0) + 2 where id = uid;$n0$ in d) = 0 then
    if position($o0$    perform ansehen_add(uid, 6, 'Für ' || ort_name(fuer) || ' gekämpft');$o0$ in d) = 0 then raise exception 'Patch welt_kampf_ende(bigint,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    perform ansehen_add(uid, 6, 'Für ' || ort_name(fuer) || ' gekämpft');$o0$, $n0$    perform ansehen_add(uid, 6, 'Für ' || ort_name(fuer) || ' gekämpft'); update profiles set ruhm = coalesce(ruhm, 0) + 2 where id = uid;$n0$);
  end if;
  if position($n1$  perform ansehen_add(uid, 6, 'Gekämpft: ' || e.text); update profiles set ruhm = coalesce(ruhm, 0) + 1 where id = uid;$n1$ in d) = 0 then
    if position($o1$  perform ansehen_add(uid, 6, 'Gekämpft: ' || e.text);$o1$ in d) = 0 then raise exception 'Patch welt_kampf_ende(bigint,boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  perform ansehen_add(uid, 6, 'Gekämpft: ' || e.text);$o1$, $n1$  perform ansehen_add(uid, 6, 'Gekämpft: ' || e.text); update profiles set ruhm = coalesce(ruhm, 0) + 1 where id = uid;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.siedlung_abschluss(bigint)'::regprocedure);
  if position($n0$    update profiles set ruhm = coalesce(ruhm, 0) + case when r.u in (select dorf_spieler(pj.village_id)) then 10 else 3 end where id = r.u;
    perform fert_segen_geben(r.u, 'aufstieg', 'Stadtgründer',$n0$ in d) = 0 then
    if position($o0$    perform fert_segen_geben(r.u, 'aufstieg', 'Stadtgründer',$o0$ in d) = 0 then raise exception 'Patch siedlung_abschluss(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    perform fert_segen_geben(r.u, 'aufstieg', 'Stadtgründer',$o0$, $n0$    update profiles set ruhm = coalesce(ruhm, 0) + case when r.u in (select dorf_spieler(pj.village_id)) then 10 else 3 end where id = r.u;
    perform fert_segen_geben(r.u, 'aufstieg', 'Stadtgründer',$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_ausfuehren(bigint)'::regprocedure);
  if position($n0$  if rufp > 0 and ausg <> 'fehl' then update profiles set ruhm = coalesce(ruhm, 0) + case when g.geheim then greatest(1, rufp / 3) else greatest(1, rufp / 2) end where id in$n0$ in d) = 0 then
    if position($o0$  if not g.geheim and rufp > 0 then update profiles set ruhm = ruhm + greatest(1, rufp / 2) where id in$o0$ in d) = 0 then raise exception 'Patch gilde_ausfuehren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if not g.geheim and rufp > 0 then update profiles set ruhm = ruhm + greatest(1, rufp / 2) where id in$o0$, $n0$  if rufp > 0 and ausg <> 'fehl' then update profiles set ruhm = coalesce(ruhm, 0) + case when g.geheim then greatest(1, rufp / 3) else greatest(1, rufp / 2) end where id in$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ruhm_info()'::regprocedure);
  if position($n0$'quellen', json_build_array('Abenteuer bestehen (Brett +1 bis +4, Story +2 bis +6, Chronik +5 bis +12, Weltgeschichten +15)', 'Kämpfe auf der Karte (+1, Fehden +2)', 'Den Ort zur Stadt ausbauen (+10)', 'Gildenaufträge mit gutem Ausgang', 'Schlachten gewinnen (bis +12)', 'Bewaffnete zu Kämpfen schicken (+2 bis +6)', 'Am Ende eines Krieges (+5 bis +30)')$n0$ in d) = 0 then
    if position($o0$'quellen', json_build_array('Schlachten gewinnen (bis +12)', 'Bewaffnete zu Kämpfen schicken (+2 bis +6)', 'Am Ende eines Krieges (+5 bis +30)', 'Gildenaufträge mit gutem Ausgang')$o0$ in d) = 0 then raise exception 'Patch ruhm_info(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'quellen', json_build_array('Schlachten gewinnen (bis +12)', 'Bewaffnete zu Kämpfen schicken (+2 bis +6)', 'Am Ende eines Krieges (+5 bis +30)', 'Gildenaufträge mit gutem Ausgang')$o0$, $n0$'quellen', json_build_array('Abenteuer bestehen (Brett +1 bis +4, Story +2 bis +6, Chronik +5 bis +12, Weltgeschichten +15)', 'Kämpfe auf der Karte (+1, Fehden +2)', 'Den Ort zur Stadt ausbauen (+10)', 'Gildenaufträge mit gutem Ausgang', 'Schlachten gewinnen (bis +12)', 'Bewaffnete zu Kämpfen schicken (+2 bis +6)', 'Am Ende eines Krieges (+5 bis +30)')$n0$);
  end if;
  execute d;
end $p$;
