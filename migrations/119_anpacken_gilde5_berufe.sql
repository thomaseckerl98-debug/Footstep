-- 119: Anpacken, Gilde bis fünf, Berufe-Hilfe (erzeugt von tools/m119.py)
-- Arbeit, die eine Stunde Mitanpacken bringt: dreimal so viel wie das ganze Dorf in einer Stunde schafft (mind. 12)
create or replace function bau_hilfe_stunde(p_v bigint) returns numeric language sql stable security definer set search_path = public as $$
  select greatest(12, coalesce((eco_rates(p_v, eco_season(now()))->>'bau')::numeric, 0) * 3); $$;

update beschaeftigung_arten set text = 'Balken tragen, Lehm stampfen, Steine setzen. Jede Stunde, die du mitarbeitest, spart dem Bau etwa drei Stunden.' where id = 'bau';

-- Berufe: wo sie wirken, ob das Gebäude im eigenen Dorf steht und wie viele Bewohner ihn haben
create or replace function beruf_hilfe() returns json language plpgsql stable security definer set search_path = public as $$
declare v bigint := mein_dorf(auth.uid()); lay jsonb;
begin
  select layout into lay from villages where id = v;
  return (select coalesce(json_agg(json_build_object('job', j.job, 'gebaeude', j.gebaeude, 'gebaeude_name', b.name, 'res', j.res, 'saison', j.saison,
      'im_dorf', exists (select 1 from jsonb_array_elements(coalesce(lay, '[]')) e where e->>0 = j.gebaeude),
      'bewohner', (select count(*) from npcs n where n.village_id = v and n.tot_at is null and n.job = j.job),
      'kann_auch', (select count(*) from npcs n where n.village_id = v and n.tot_at is null and j.job = any(coalesce(n.nebenberufe, '{}'))))), '[]'::json)
    from eco_jobs j left join eco_buildings b on b.id = j.gebaeude);
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.beschaeftigung_abschluss(uuid,boolean)'::regprocedure);
  if position($n0$perform siedlung_arbeit(vid, bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), p_uid);$n0$ in d) = 0 then
    if position($o0$perform siedlung_arbeit(vid, (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), p_uid);$o0$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$perform siedlung_arbeit(vid, (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), p_uid);$o0$, $n0$perform siedlung_arbeit(vid, bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])), p_uid);$n0$);
  end if;
  if position($n1$update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1]))) where id = pr.id returning * into pr;$n1$ in d) = 0 then
    if position($o1$update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1]))) where id = pr.id returning * into pr;$o1$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + (a.ertrag->>'bau')::numeric * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1]))) where id = pr.id returning * into pr;$o1$, $n1$update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1]))) where id = pr.id returning * into pr;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_mission_start(bigint,bigint[])'::regprocedure);
  if position($n0$array_length(p_mitglieder, 1) > 5 then raise exception 'Schick eine bis fünf Personen.';$n0$ in d) = 0 then
    if position($o0$array_length(p_mitglieder, 1) > 3 then raise exception 'Schick eine bis drei Personen.';$o0$ in d) = 0 then raise exception 'Patch gilde_mission_start(bigint,bigint[]): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$array_length(p_mitglieder, 1) > 3 then raise exception 'Schick eine bis drei Personen.';$o0$, $n0$array_length(p_mitglieder, 1) > 5 then raise exception 'Schick eine bis fünf Personen.';$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gk_chance(text,integer,bigint[],numeric)'::regprocedure);
  if position($n0$tot := tot + s * (array[1, 0.6, 0.4, 0.3, 0.25])[least(5, i + 1)];$n0$ in d) = 0 then
    if position($o0$tot := tot + s * (array[1, 0.6, 0.4])[least(3, i + 1)];$o0$ in d) = 0 then raise exception 'Patch gk_chance(text,integer,bigint[],numeric): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$tot := tot + s * (array[1, 0.6, 0.4])[least(3, i + 1)];$o0$, $n0$tot := tot + s * (array[1, 0.6, 0.4, 0.3, 0.25])[least(5, i + 1)];$n0$);
  end if;
  execute d;
end $p$;
