-- 088: Gildenbrett nach Teamstärke (erzeugt von tools/m088.py)

alter table public.gilde_kontrakte add column if not exists rolle text;
alter table public.gilde_kontrakte add column if not exists mod numeric not null default 0;

create or replace function public.gk_brettgroesse(p_ruf integer) returns integer language sql immutable as $$ select 6; $$;

-- Stärke der besten Leute für eine Auftragsart (beste ×1, zweite ×0,6, dritte ×0,4)
create or replace function public.gk_team_tot(p_gid bigint, p_vorlage text, p_anzahl int default 3) returns numeric language plpgsql stable security definer set search_path = public as $$
declare w jsonb := gk_vorlagen()->p_vorlage->'w'; s numeric; tot numeric := 0; i int := 0;
begin
  for s in select (select coalesce(sum(coalesce((gilde_fert(m.id)->>k)::numeric, 0) * (w->>k)::numeric), 0) from jsonb_object_keys(w) k) sc
           from gilde_mitglieder m left join npcs x on x.id = m.npc_id
           where m.gilde_id = p_gid and (m.npc_id is null or x.tot_at is null) order by 1 desc limit p_anzahl loop
    tot := tot + s * (array[1, 0.6, 0.4])[i + 1]; i := i + 1;
  end loop;
  return tot;
end $$;

create or replace function public.gk_chance_tot(p_tot numeric, p_stufe int, p_mod numeric) returns numeric language sql immutable as $$
  select round(least(0.97, greatest(0.05, 0.5 + (p_tot - (1 + p_stufe * 1.5) + coalesce(p_mod, 0)) / 8)), 2);
$$;

-- Chance mit Schwierigkeits-Anpassung des Auftrags
create or replace function public.gk_chance(p_vorlage text, p_stufe integer, p_mitglieder bigint[], p_mod numeric) returns numeric language plpgsql stable security definer set search_path = public as $$
declare w jsonb := gk_vorlagen()->p_vorlage->'w'; sc numeric[] := '{}'; x bigint; f jsonb; s numeric; tot numeric := 0; i int := 0; k text;
begin
  foreach x in array coalesce(p_mitglieder, '{}') loop
    f := gilde_fert(x); s := 0;
    for k in select jsonb_object_keys(w) loop s := s + coalesce((f->>k)::numeric, 0) * (w->>k)::numeric; end loop;
    sc := sc || s;
  end loop;
  for s in select v from unnest(sc) v order by v desc loop tot := tot + s * (array[1, 0.6, 0.4])[least(3, i + 1)]; i := i + 1; end loop;
  return gk_chance_tot(tot, p_stufe, p_mod);
end $$;
create or replace function public.gk_chance(p_vorlage text, p_stufe integer, p_mitglieder bigint[]) returns numeric language sql stable security definer set search_path = public as $$
  select gk_chance(p_vorlage, p_stufe, p_mitglieder, 0);
$$;

-- Brett füllen: erst fehlende Pflicht-Rollen (leicht, mittel, riskant), dann Zusätze bis 6
create or replace function public.gk_brett_fuellen(p_gid bigint) returns void language plpgsql security definer set search_path = public as $$
declare g gilden; n int; soll int; vk text; o text; heim text; v jsonb; dauer int; rl text; ziel numeric; tot numeric; st int; md numeric; fak numeric; r numeric; zaehl int := 0;
begin
  select * into g from gilden where id = p_gid; if g.id is null then return; end if;
  update gilde_kontrakte set status = 'abgelaufen' where gilde_id = p_gid and status = 'offen' and bis < now();
  soll := gk_brettgroesse(g.ruf);
  heim := coalesce(heim_ort(g.gruender), (select heim_ort(player_id) from gilde_mitglieder where gilde_id = p_gid and player_id is not null limit 1));
  loop
    select count(*) into n from gilde_kontrakte where gilde_id = p_gid and status = 'offen';
    exit when n >= soll or zaehl > 12; zaehl := zaehl + 1;
    -- welche Rolle fehlt?
    select x into rl from unnest(array['leicht', 'mittel', 'riskant']) x
      where not exists (select 1 from gilde_kontrakte where gilde_id = p_gid and status = 'offen' and gilde_kontrakte.rolle = x) limit 1;
    if rl is null then
      r := random();
      rl := case when r < 0.25 then 'leicht' when r < 0.5 then 'mittel' when r < 0.65 then 'riskant' when r < 0.8 then 'geschenkt' else 'meisterstueck' end;
      if rl in ('geschenkt', 'meisterstueck') and exists (select 1 from gilde_kontrakte where gilde_id = p_gid and status = 'offen' and gilde_kontrakte.rolle = rl) then rl := 'mittel'; end if;
    end if;
    -- Auftragsart: für das Meisterstück die, für die es echte Spezialisten gibt; sonst zufällig
    if rl = 'meisterstueck' then
      select k into vk from jsonb_object_keys(gk_vorlagen()) k
        where k not in (select vorlage from gilde_kontrakte where gilde_id = p_gid and status = 'offen') order by gk_team_tot(p_gid, k, 2) desc, random() limit 1;
    else
      select k into vk from jsonb_object_keys(gk_vorlagen()) k
        where k not in (select vorlage from gilde_kontrakte where gilde_id = p_gid and status = 'offen') order by random() limit 1;
    end if;
    select wo.id into o from welt_orte wo, welt_orte h where h.id = heim and wo.id <> heim and coalesce(wo.art, '') <> 'sonder' and wo.village_id is null
      and sqrt(power(wo.x - h.x, 2) + power(wo.y - h.y, 2)) <= 900 order by random() limit 1;
    if vk is null or o is null then exit; end if;
    v := gk_vorlagen()->vk;
    -- Zielchance: leicht/geschenkt schon mit den besten zwei, die anderen mit den besten drei
    ziel := case rl when 'geschenkt' then 0.95 when 'leicht' then 0.84 when 'mittel' then 0.65 when 'riskant' then 0.40 else 0.50 end + (random() - 0.5) * 0.06;
    tot := gk_team_tot(p_gid, vk, case when rl in ('leicht', 'geschenkt') then 2 when rl = 'meisterstueck' then 2 else 3 end);
    st := greatest(1, least(5, round((tot - 1 - (ziel - 0.5) * 8) / 1.5)::int));
    if rl = 'meisterstueck' then st := greatest(st, 3); end if;
    if rl = 'geschenkt' then st := least(st, 2); end if;
    md := greatest(-4, least(4, round((ziel - 0.5) * 8 - tot + 1 + 1.5 * st, 2)));
    fak := greatest(0.6, least(1.4, 1 - 0.05 * md)) * case rl when 'geschenkt' then 0.6 when 'meisterstueck' then 1.3 else 1 end;
    dauer := round(((v->>'h')::numeric * (1 + 0.15 * (st - 1))) * 60);
    insert into gilde_kontrakte (gilde_id, vorlage, ort, stufe, dauer_min, lohn, bis, rolle, mod)
      values (p_gid, vk, o, st, dauer, (select jsonb_object_agg(key, greatest(1, ceil(value::numeric * st * fak))) from jsonb_each_text(v->'lohn')),
              now() + interval '36 hours' + make_interval(mins => floor(random() * 360)::int), rl, md);
  end loop;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_mission_start(bigint,bigint[])'::regprocedure);
  if position($n0$  ch := gk_chance(k.vorlage, k.stufe, p_mitglieder, k.mod);$n0$ in d) = 0 then
    if position($o0$  ch := gk_chance(k.vorlage, k.stufe, p_mitglieder);$o0$ in d) = 0 then raise exception 'Patch gilde_mission_start(bigint,bigint[]): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  ch := gk_chance(k.vorlage, k.stufe, p_mitglieder);$o0$, $n0$  ch := gk_chance(k.vorlage, k.stufe, p_mitglieder, k.mod);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_mission_vorschau(bigint,bigint[])'::regprocedure);
  if position($n0$gk_chance(k.vorlage, k.stufe, p_mitglieder, k.mod)$n0$ in d) = 0 then
    if position($o0$gk_chance(k.vorlage, k.stufe, p_mitglieder)$o0$ in d) = 0 then raise exception 'Patch gilde_mission_vorschau(bigint,bigint[]): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$gk_chance(k.vorlage, k.stufe, p_mitglieder)$o0$, $n0$gk_chance(k.vorlage, k.stufe, p_mitglieder, k.mod)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_brett()'::regprocedure);
  if position($n0$'ruf', 1 + k.stufe * 2, 'bis', k.bis, 'rolle', k.rolle, 'beste', round(gk_chance_tot(gk_team_tot(gid, k.vorlage), k.stufe, k.mod) * 100))
          order by array_position(array['geschenkt', 'leicht', 'mittel', 'riskant', 'meisterstueck'], k.rolle), k.stufe, k.id)$n0$ in d) = 0 then
    if position($o0$'ruf', 1 + k.stufe * 2, 'bis', k.bis) order by k.stufe, k.id)$o0$ in d) = 0 then raise exception 'Patch gilde_brett(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'ruf', 1 + k.stufe * 2, 'bis', k.bis) order by k.stufe, k.id)$o0$, $n0$'ruf', 1 + k.stufe * 2, 'bis', k.bis, 'rolle', k.rolle, 'beste', round(gk_chance_tot(gk_team_tot(gid, k.vorlage), k.stufe, k.mod) * 100))
          order by array_position(array['geschenkt', 'leicht', 'mittel', 'riskant', 'meisterstueck'], k.rolle), k.stufe, k.id)$n0$);
  end if;
  execute d;
end $p$;


-- Alte (zu schwere) Aushänge abhängen und das Brett neu füllen; laufende Missionen bleiben unberührt
update public.gilde_kontrakte set status = 'abgelaufen' where status = 'offen' and rolle is null;
do $f$ declare g record; begin for g in select id from public.gilden loop perform public.gk_brett_fuellen(g.id); end loop; end $f$;
