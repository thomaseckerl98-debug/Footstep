-- 122: Gäste, Aushang (erzeugt von tools/m122.py)
create table if not exists dorf_aushang (village_id bigint primary key references villages(id) on delete cascade, job text, bis timestamptz not null, von uuid references profiles(id) on delete set null);
alter table dorf_aushang enable row level security;

-- Aussicht, dass ein Gast bleibt, mit lesbaren Gründen (in Prozentpunkten)
create or replace function dorf_einladen_chance(p_uid uuid, p_v bigint, p_npc bigint) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare n npcs; e village_eco; sym numeric; arbeit boolean; bew int; wr int; meister boolean; g jsonb := '[]'; ch numeric; st numeric; ub numeric;
begin
  select * into n from npcs where id = p_npc; select * into e from village_eco where village_id = p_v;
  bew := (e.rates->>'bewohner')::int; wr := (e.rates->>'wohnraum')::int; meister := amt_ist_meister(p_uid, p_v);
  sym := coalesce((select sympathy from npc_relations where npc_id = p_npc and player_id = p_uid), 0);
  arbeit := exists (select 1 from eco_jobs j, villages vv where vv.id = p_v and j.job = n.job and exists (select 1 from jsonb_array_elements(coalesce(vv.layout, '[]'::jsonb)) lx where lx->>0 = j.gebaeude))
            and not exists (select 1 from npcs o where o.village_id = p_v and o.job = n.job and o.tot_at is null);
  st := round((coalesce(e.stimmung, 50) - 50) / 2); ub := round(fert_bonus(p_uid, 'ueberreden') * 5);
  g := g || jsonb_build_object('text', 'Grundlage', 'pp', 30);
  g := g || jsonb_build_object('text', case when sym >= 30 then 'mag dich' when sym > 0 then 'kennt dich ein wenig' else 'kennt dich noch nicht' end, 'pp', round(sym / 1.5));
  g := g || jsonb_build_object('text', 'Stimmung im Dorf ' || case when st >= 8 then 'gut' when st >= 0 then 'ordentlich' else 'gedrückt' end, 'pp', st);
  g := g || jsonb_build_object('text', case when arbeit then 'fände bei euch gleich Arbeit als ' || n.job else 'als ' || n.job || ' gerade keine eigene Arbeit bei euch' end, 'pp', case when arbeit then 15 else 0 end);
  if ub <> 0 then g := g || jsonb_build_object('text', 'deine Überredungskunst', 'pp', ub); end if;
  if meister then g := g || jsonb_build_object('text', 'du bist Dorfmeister', 'pp', 5); end if;
  if bew > wr then g := g || jsonb_build_object('text', 'es ist eng im Dorf', 'pp', -10); end if;
  select sum((x->>'pp')::numeric) into ch from jsonb_array_elements(g) x;
  return jsonb_build_object('chance', greatest(10, least(90, ch)), 'gruende', g, 'arbeit', arbeit);
end $$;

-- Aushang „Leute gesucht“: drei Tage, 10 Waren, bringt mehr Gäste und bevorzugt den gesuchten Beruf
create or replace function dorf_aushang_setzen(p_job text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); e village_eco; prof profiles;
begin
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  select * into prof from profiles where id = uid;
  if not amt_ist_meister(uid, vid) and coalesce(prof.ansehen, 0) < 70 then raise exception 'Einen Aushang macht der Dorfmeister – oder wer im Dorf sehr angesehen ist.'; end if;
  if p_job is not null and not exists (select 1 from eco_jobs where job = p_job) then raise exception 'Diesen Beruf gibt es nicht.'; end if;
  select * into e from village_eco where village_id = vid;
  if coalesce((e.res->>'waren')::numeric, 0) < 10 then raise exception 'Für den Aushang (Papier, Siegel, ein Bote in die Nachbarorte) braucht ihr 10 Waren.'; end if;
  perform eco_add(vid, '{"waren": -10}'::jsonb);
  insert into dorf_aushang (village_id, job, bis, von) values (vid, p_job, now() + interval '3 days', uid)
    on conflict (village_id) do update set job = excluded.job, bis = excluded.bis, von = excluded.von;
  perform eco_log(vid, 'bau', 'Am Brett hängt ein Aushang: ' || coalesce(p_job || ' gesucht', 'Leute gesucht') || '. Boten tragen ihn in die Nachbarorte.', null, now());
  return json_build_object('ok', true, 'text', 'Der Aushang hängt drei Tage. Es kommen mehr Gäste vorbei' || coalesce(' – wer als ' || p_job || ' Arbeit sucht, zuerst', '') || '.');
end $$;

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
    'unterwegs_berufe', (select coalesce(json_agg(distinct n.job order by n.job), '[]'::json) from npcs n where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.namenlos and not n.reserviert),
    'gaeste', (select coalesce(json_agg(json_build_object('id', w.id, 'name', w.name, 'job', w.job, 'nebenberufe', w.nebenberufe, 'look', w.look, 'wesen', npc_wesen(w.traits), 'stimmung', npc_stimmung(coalesce(w.sympathy, 0)),
        'arbeitsplatz', exists (select 1 from eco_jobs j, villages vv where vv.id = vid and j.job = w.job and exists (select 1 from jsonb_array_elements(coalesce(vv.layout, '[]'::jsonb)) lx where lx->>0 = j.gebaeude)),
        'aussicht', dorf_einladen_chance(uid, vid, w.id), 'gesucht', a.job is not null and w.job = a.job,
        'gefragt_ab', (select max(at) + interval '3 days' from dorf_einladungen d where d.player_id = uid and d.npc_id = w.id and d.at > now() - interval '3 days'))), '[]'::json)
      from (select n.id, n.name, n.job, n.nebenberufe, n.look, n.traits, r.sympathy from npcs n left join npc_relations r on r.npc_id = n.id and r.player_id = uid
            where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.namenlos and not n.reserviert
            order by (a.job is not null and n.job = a.job) desc, md5(n.id::text || berlin_day()::text || vid::text) limit anz) w));
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_einladen(bigint)'::regprocedure);
  if position($n0$  -- (seit 122: keine Namens-Grenze mehr – wer Platz hat, kann Leute aufnehmen)
$n0$ in d) = 0 then
    if position($o0$  select count(*) into named from npcs where village_id = vid and not namenlos and tot_at is null;
  if named >= npc_namen_cap(vid) + 2 then
    return json_build_object('ok', false, 'text', n.name || ' zögert. „So ein großes Dorf? Da kennt doch keiner keinen.“ (Das Dorf muss erst noch wachsen.)');
  end if;
$o0$ in d) = 0 then raise exception 'Patch dorf_einladen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  select count(*) into named from npcs where village_id = vid and not namenlos and tot_at is null;
  if named >= npc_namen_cap(vid) + 2 then
    return json_build_object('ok', false, 'text', n.name || ' zögert. „So ein großes Dorf? Da kennt doch keiner keinen.“ (Das Dorf muss erst noch wachsen.)');
  end if;
$o0$, $n0$  -- (seit 122: keine Namens-Grenze mehr – wer Platz hat, kann Leute aufnehmen)
$n0$);
  end if;
  if position($n1$  ch := (dorf_einladen_chance(uid, vid, p_npc)->>'chance')::numeric / 100.0;$n1$ in d) = 0 then
    if position($o1$  ch := 0.3 + coalesce(r.sympathy, 0) / 150.0 + (e.stimmung - 50) / 200.0 + case when arbeit then 0.15 else 0 end
        + fert_bonus(uid, 'ueberreden') * 0.05 + case when bew > wr then -0.1 else 0 end + case when meister then 0.05 else 0 end;
  ch := greatest(0.1, least(0.9, ch));$o1$ in d) = 0 then raise exception 'Patch dorf_einladen(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  ch := 0.3 + coalesce(r.sympathy, 0) / 150.0 + (e.stimmung - 50) / 200.0 + case when arbeit then 0.15 else 0 end
        + fert_bonus(uid, 'ueberreden') * 0.05 + case when bew > wr then -0.1 else 0 end + case when meister then 0.05 else 0 end;
  ch := greatest(0.1, least(0.9, ch));$o1$, $n1$  ch := (dorf_einladen_chance(uid, vid, p_npc)->>'chance')::numeric / 100.0;$n1$);
  end if;
  if position($n2$    return json_build_object('ok', false, 'text', n.name || ' lächelt. „Freundlich von dir. Aber '
      || case when not arbeit then 'als ' || n.job || ' hätte ich bei euch nichts zu tun' when coalesce(r.sympathy, 0) <= 0 then 'ich kenne euch doch noch gar nicht' else 'mich zieht es noch weiter' end
      || ' – vielleicht ein andermal.“ (Die Aussicht lag bei ' || round(ch * 100) || ' %. In drei Tagen kannst du wieder fragen, falls ' || n.name || ' noch in der Gegend ist. Mit ' || n.name || ' reden hebt die Aussicht.)');$n2$ in d) = 0 then
    if position($o2$    return json_build_object('ok', false, 'text', n.name || ' lächelt. „Freundlich von dir. Aber mich zieht es weiter – vielleicht ein andermal.“ (In drei Tagen kannst du wieder fragen, falls ' || n.name || ' noch in der Gegend ist.)');$o2$ in d) = 0 then raise exception 'Patch dorf_einladen(bigint): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$    return json_build_object('ok', false, 'text', n.name || ' lächelt. „Freundlich von dir. Aber mich zieht es weiter – vielleicht ein andermal.“ (In drei Tagen kannst du wieder fragen, falls ' || n.name || ' noch in der Gegend ist.)');$o2$, $n2$    return json_build_object('ok', false, 'text', n.name || ' lächelt. „Freundlich von dir. Aber '
      || case when not arbeit then 'als ' || n.job || ' hätte ich bei euch nichts zu tun' when coalesce(r.sympathy, 0) <= 0 then 'ich kenne euch doch noch gar nicht' else 'mich zieht es noch weiter' end
      || ' – vielleicht ein andermal.“ (Die Aussicht lag bei ' || round(ch * 100) || ' %. In drei Tagen kannst du wieder fragen, falls ' || n.name || ' noch in der Gegend ist. Mit ' || n.name || ' reden hebt die Aussicht.)');$n2$);
  end if;
  execute d;
end $p$;
