-- Durchreisende: auch namenlose freie Leute kommen vorbei; Berufe, die das Dorf braucht, kommen zuerst
create or replace function dorf_gaeste() returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); e village_eco; bew int; wr int; meister boolean; prof profiles; a dorf_aushang; gh boolean; anz int;
begin
  if vid is null then return '[]'::json; end if;
  select * into e from village_eco where village_id = vid; select * into prof from profiles where id = uid;
  bew := (e.rates->>'bewohner')::int; wr := (e.rates->>'wohnraum')::int; meister := amt_ist_meister(uid, vid);
  select * into a from dorf_aushang where village_id = vid and bis > now();
  gh := exists (select 1 from villages vv, jsonb_array_elements(coalesce(vv.layout, '[]'::jsonb)) lx where vv.id = vid and lx->>0 = 'gasthaus');
  anz := 3 + case when gh then 2 else 0 end + case when a.village_id is not null then 2 else 0 end;
  return json_build_object('darf', meister or coalesce(prof.ansehen, 0) >= 70, 'meister', meister, 'bewohner', bew, 'wohnraum', wr, 'platz', bew <= wr + 1,
    'gasthaus', gh, 'anzahl', anz, 'aushang', case when a.village_id is not null then json_build_object('job', a.job, 'bis', a.bis) end,
    'unterwegs_berufe', (select coalesce(json_agg(distinct n.job order by n.job), '[]'::json) from npcs n where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.reserviert),
    'gaeste', (select coalesce(json_agg(json_build_object('id', w.id, 'name', w.name, 'job', w.job, 'nebenberufe', w.nebenberufe, 'look', w.look, 'wesen', npc_wesen(w.traits), 'stimmung', npc_stimmung(coalesce(w.sympathy, 0)),
        'arbeitsplatz', exists (select 1 from eco_jobs j, villages vv where vv.id = vid and j.job = w.job and exists (select 1 from jsonb_array_elements(coalesce(vv.layout, '[]'::jsonb)) lx where lx->>0 = j.gebaeude)),
        'aussicht', dorf_einladen_chance(uid, vid, w.id), 'gesucht', a.job is not null and w.job = a.job,
        'gefragt_ab', (select max(at) + interval '3 days' from dorf_einladungen d where d.player_id = uid and d.npc_id = w.id and d.at > now() - interval '3 days'))), '[]'::json)
      from (select n.id, n.name, n.job, n.nebenberufe, n.look, n.traits, r.sympathy from npcs n left join npc_relations r on r.npc_id = n.id and r.player_id = uid
            where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.reserviert
            order by (a.job is not null and n.job = a.job) desc, (exists (select 1 from eco_jobs j, villages vv where vv.id = vid and j.job = n.job and exists (select 1 from jsonb_array_elements(coalesce(vv.layout, '[]'::jsonb)) lx where lx->>0 = j.gebaeude) and not exists (select 1 from npcs b where b.village_id = vid and b.job = n.job and b.tot_at is null))) desc, md5(n.id::text || berlin_day()::text || vid::text) limit anz) w));
end $$;
