-- 064: Höchstens zwei Geschichten gleichzeitig, immer mindestens eine spielbare.
-- Reihenfolge: laufende Geschichte, dann noch nicht erlebte (für dich geschriebene zuerst, dann die ältesten),
-- dann noch verschlossene (Andeutung), zuletzt schon erlebte. Ist keine der beiden spielbar, rückt eine schon erlebte nach.
create or replace function public.quest_list() returns json language plpgsql stable security definer set search_path = public as $$
declare v villages; uid uuid := auth.uid(); lauf text; r record; auswahl jsonb := '[]'::jsonb; spielbar boolean := false; anz int := 0;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into v from villages where id = mein_dorf(uid);
  select q.quest_id into lauf from quest_runs q where q.player_id = uid and q.status = 'laeuft' and not q_nebenbei(q.quest_id) order by q.id desc limit 1;
  for r in
    with k as (
      select t.id, t.titel, t.beschreibung, t.owner_id, t.erstellt_at,
             not (t.voraussetzung ? 'wissen') or exists (select 1 from player_journal j where j.player_id = uid and j.key = t.voraussetzung->>'wissen') offen,
             exists (select 1 from quest_runs q where q.player_id = uid and q.quest_id = t.id and q.status = 'fertig') erledigt,
             (select string_agg(n.name, ', ') from npcs n join npc_profiles p on p.npc_id = n.id where n.village_id = v.id and not n.namenlos and (t.voraussetzung->>'wissen') = any(p.wissen)) hinweis
        from quest_templates t
       where t.art = 'haupt' and t.fundort is null and (t.owner_id is null or t.owner_id = uid) and q_welt_ok(t.voraussetzung))
    select k.*, case when k.id = lauf then 0 when k.offen and not k.erledigt then 1 when not k.erledigt then 2 else 3 end prio from k
     order by prio, (k.owner_id is not null) desc, k.erstellt_at nulls last, k.id
  loop
    exit when anz >= 2;
    -- der zweite Platz darf nicht auch noch verschlossen sein, wenn sonst nichts spielbar wäre
    continue when anz = 1 and not spielbar and not r.offen;
    auswahl := auswahl || jsonb_build_object('id', r.id, 'titel', r.titel, 'beschreibung', r.beschreibung, 'offen', r.offen, 'erledigt', r.erledigt, 'hinweis', r.hinweis);
    spielbar := spielbar or r.offen; anz := anz + 1;
  end loop;
  return json_build_object(
    'laufend', (select json_build_object('run', q.id, 'quest', q.quest_id, 'titel', t.titel) from quest_runs q join quest_templates t on t.id = q.quest_id where q.player_id = uid and q.status = 'laeuft' and not q_nebenbei(q.quest_id) order by q.id desc limit 1),
    'quests', auswahl::json,
    'welt', welt_quests(),
    'nachschub', quest_nachschub_bedarf(uid),
    'begleiter', (select coalesce(json_agg(json_build_object('id', n.id, 'name', n.name, 'beruf', n.job,
        'bereit', coalesce(r2.sympathy, 0) >= 0 and n.zustand = 'gesund', 'zustand', n.zustand, 'stimmung', npc_stimmung(coalesce(r2.sympathy, 0))) order by n.name), '[]'::json)
       from npcs n left join npc_relations r2 on r2.npc_id = n.id and r2.player_id = uid where n.village_id = v.id and not n.namenlos and n.tot_at is null)
  );
end $$;
