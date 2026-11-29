-- 060: Brett 2 – Punkte/Chronik in Quests, neue Rotation, Folgeaufträge (erzeugt von tools/m060.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_cond(quest_runs,jsonb)'::regprocedure);
  if position($n0$  if w ? 'punkte_min' then for k in select jsonb_object_keys(w->'punkte_min') loop if coalesce((p_run.flags->'punkte'->>k)::numeric, 0) < (w->'punkte_min'->>k)::numeric then return false; end if; end loop; end if;
  if w ? 'punkte_max' then for k in select jsonb_object_keys(w->'punkte_max') loop if coalesce((p_run.flags->'punkte'->>k)::numeric, 0) > (w->'punkte_max'->>k)::numeric then return false; end if; end loop; end if;
  if w ? 'flag_eines' and not exists (select 1 from jsonb_array_elements_text(w->'flag_eines') x where p_run.flags ? x) then return false; end if;
  if w ? 'chronik' and not exists (select 1 from chronicle c where c.player_id = p_run.player_id and c.key = w->>'chronik') then return false; end if;
  if w ? 'nicht_chronik' and exists (select 1 from chronicle c where c.player_id = p_run.player_id and c.key = w->>'nicht_chronik') then return false; end if;
  if w ? 'attr' then$n0$ in d) = 0 then
    if position($o0$  if w ? 'attr' then$o0$ in d) = 0 then raise exception 'Patch q_cond(quest_runs,jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if w ? 'attr' then$o0$, $n0$  if w ? 'punkte_min' then for k in select jsonb_object_keys(w->'punkte_min') loop if coalesce((p_run.flags->'punkte'->>k)::numeric, 0) < (w->'punkte_min'->>k)::numeric then return false; end if; end loop; end if;
  if w ? 'punkte_max' then for k in select jsonb_object_keys(w->'punkte_max') loop if coalesce((p_run.flags->'punkte'->>k)::numeric, 0) > (w->'punkte_max'->>k)::numeric then return false; end if; end loop; end if;
  if w ? 'flag_eines' and not exists (select 1 from jsonb_array_elements_text(w->'flag_eines') x where p_run.flags ? x) then return false; end if;
  if w ? 'chronik' and not exists (select 1 from chronicle c where c.player_id = p_run.player_id and c.key = w->>'chronik') then return false; end if;
  if w ? 'nicht_chronik' and exists (select 1 from chronicle c where c.player_id = p_run.player_id and c.key = w->>'nicht_chronik') then return false; end if;
  if w ? 'attr' then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_apply(bigint,jsonb)'::regprocedure);
  if position($n0$  if f ? 'punkte' then update quest_runs q set flags = jsonb_set(q.flags, '{punkte}', coalesce(q.flags->'punkte', '{}'::jsonb) || (select jsonb_object_agg(x.key, coalesce((q.flags->'punkte'->>x.key)::numeric, 0) + x.value::numeric) from jsonb_each_text(f->'punkte') x)) where q.id = r.id; end if;
  if f ? 'item_plus' then$n0$ in d) = 0 then
    if position($o0$  if f ? 'item_plus' then$o0$ in d) = 0 then raise exception 'Patch q_apply(bigint,jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if f ? 'item_plus' then$o0$, $n0$  if f ? 'punkte' then update quest_runs q set flags = jsonb_set(q.flags, '{punkte}', coalesce(q.flags->'punkte', '{}'::jsonb) || (select jsonb_object_agg(x.key, coalesce((q.flags->'punkte'->>x.key)::numeric, 0) + x.value::numeric) from jsonb_each_text(f->'punkte') x)) where q.id = r.id; end if;
  if f ? 'item_plus' then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_dauer(text)'::regprocedure);
  if position($n0$'kampf', case when t.def ? 'anzeige' then q_kampf(t.def) end, 'anzeige', t.def->>'anzeige');$n0$ in d) = 0 then
    if position($o0$'kampf', q_kampf(t.def));$o0$ in d) = 0 then raise exception 'Patch quest_dauer(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'kampf', q_kampf(t.def));$o0$, $n0$'kampf', case when t.def ? 'anzeige' then q_kampf(t.def) end, 'anzeige', t.def->>'anzeige');$n0$);
  end if;
  execute d;
end $p$;


-- Neue Plätze und der Status „abgelaufen“ (Regel ersetzt mit Zustimmung des Nutzers)
alter table public.quest_offers drop constraint if exists quest_offers_slot_check;
alter table public.quest_offers add constraint quest_offers_slot_check check (slot in ('einfach', 'einfach2', 'mittel', 'mittel2', 'schwer', 'individuell') or slot like 'folge\_%');
alter table public.quest_offers drop constraint if exists quest_offers_status_check;
alter table public.quest_offers add constraint quest_offers_status_check check (status in ('offen', 'angenommen', 'erledigt', 'wird_geschrieben', 'fehlgeschlagen', 'abgelaufen'));
create index if not exists quest_offers_spieler_vorlage on public.quest_offers (player_id, template_id, tag);
-- Einmal aufräumen: alte, nie genommene Aushänge und solche zu Geschichten, die man im letzten Monat schon gespielt hat
update public.quest_offers o set status = 'abgelaufen' where o.status = 'offen' and o.slot <> 'individuell'
  and (o.tag < berlin_day() or exists (select 1 from quest_runs r where r.player_id = o.player_id and r.quest_id = o.template_id and r.status = 'fertig' and r.started_at > now() - interval '30 days'));

-- Das Brett: 5 Aufträge (2 leicht, 2 mittel, 1 schwer). Ein Auftrag hängt bis zu 3 Tage, bis ihn jemand nimmt.
-- Dieselbe Geschichte erscheint frühestens nach 30 Tagen wieder (erst wenn der Vorrat erschöpft ist, nach 10 Tagen – aber nie, wenn man sie in den letzten 30 Tagen gespielt hat).
-- Folgeaufträge erscheinen, sobald die Chronik es erlaubt – mit denselben Leuten wie im ersten Teil, solange sie leben.
create or replace function public.quest_board() returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); d date := berlin_day(); sl text; st int; t quest_templates; rol jsonb; stufe int; alt jsonb; k text; ok boolean;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  -- Abgelaufene Aushänge abnehmen
  update quest_offers set status = 'abgelaufen' where player_id = uid and status = 'offen' and tag < d - 2 and slot not like 'folge%' and slot <> 'individuell';
  foreach sl in array array['einfach', 'einfach2', 'mittel', 'mittel2', 'schwer'] loop
    continue when exists (select 1 from quest_offers where player_id = uid and slot = sl and ((status in ('offen', 'angenommen') and tag >= d - 2) or tag = d));
    st := case when sl like 'einfach%' then 1 when sl like 'mittel%' then 2 else 3 end;
    for stufe in 1..2 loop
      ok := false;
      for t in select q.* from quest_templates q
          where q.art = 'brett' and q.schwierigkeit = st and not (q.def ? 'voraus')
            and not exists (select 1 from quest_offers o where o.player_id = uid and o.template_id = q.id and (o.status in ('offen', 'angenommen') or o.tag > d - case when stufe = 1 then 30 else 10 end))
            and not exists (select 1 from quest_runs r where r.player_id = uid and r.quest_id = q.id and (r.status = 'laeuft' or (r.status = 'fertig' and r.started_at > now() - interval '30 days')))
          order by (select max(o.tag) from quest_offers o where o.player_id = uid and o.template_id = q.id) nulls first, random() loop
        rol := q_cast(uid, t.rollen);
        if rol is not null then insert into quest_offers (player_id, tag, slot, template_id, rollen) values (uid, d, sl, t.id, rol) on conflict do nothing; ok := true; exit; end if;
      end loop;
      exit when ok;
    end loop;
  end loop;
  -- Folgeaufträge: wenn die Chronik einen der Schlüssel enthält (von einem früheren Tag) und der Auftrag noch nie zu Ende gespielt wurde
  for t in select q.* from quest_templates q where q.art = 'brett' and q.def ? 'voraus'
      and exists (select 1 from chronicle c where c.player_id = uid and c.key in (select jsonb_array_elements_text(q.def->'voraus'->'chronik')) and (c.created_at at time zone 'Europe/Berlin')::date < d)
      and not exists (select 1 from quest_runs r where r.player_id = uid and r.quest_id = q.id and r.status in ('fertig', 'laeuft'))
      and not exists (select 1 from quest_offers o where o.player_id = uid and o.template_id = q.id and o.status = 'offen') loop
    -- dieselben Leute wie im Teil davor, wenn sie noch leben
    select r.rollen into alt from quest_runs r where r.player_id = uid and r.quest_id = t.def->'voraus'->>'von' and r.status = 'fertig' order by r.updated_at desc limit 1;
    rol := null;
    if alt is not null and not exists (select 1 from jsonb_object_keys(coalesce(t.rollen, '{}'::jsonb)) x where not alt ? x
                                       or not exists (select 1 from npcs n where n.id = (alt->x->>'id')::bigint and n.tot_at is null)) then
      select coalesce(jsonb_object_agg(x, alt->x), '{}'::jsonb) into rol from jsonb_object_keys(coalesce(t.rollen, '{}'::jsonb)) x;
    end if;
    rol := coalesce(rol, q_cast(uid, t.rollen));
    if rol is not null then insert into quest_offers (player_id, tag, slot, template_id, rollen) values (uid, d, 'folge_' || left(t.id, 40), t.id, rol) on conflict do nothing; end if;
  end loop;
  return json_build_object('tag', d, 'neu_ab', berlin_midnight(),
    'angebote', (select coalesce(json_agg(json_build_object('id', o.id, 'slot', o.slot, 'status', o.status, 'run', o.run_id, 'ziel', o.ziel, 'tag', o.tag,
        'bis', case when o.slot like 'folge%' or o.slot = 'individuell' then null else o.tag + 2 end,
        'titel', coalesce(tp.titel, 'Eigenes Abenteuer'), 'template', o.template_id, 'schwierigkeit', tp.schwierigkeit,
        'folge', o.slot like 'folge%', 'anzeige', tp.def->>'anzeige', 'kampf', case when tp.def ? 'anzeige' then q_kampf(tp.def) end,
        'dauer', case when tp.id is not null then quest_dauer(tp.id) end, 'szenen', (select count(*) from jsonb_object_keys(coalesce(tp.def->'szenen', '{}'::jsonb))),
        'kurz', q_fill(coalesce(tp.kurz, o.ziel, ''), (select coalesce(jsonb_object_agg(key, value->>'name'), '{}'::jsonb) from jsonb_each(o.rollen))),
        'rollen', (select coalesce(json_agg(json_build_object('rolle', tp.rollen->>key, 'id', (value->>'id')::bigint, 'name', value->>'name', 'beruf', value->>'beruf')), '[]'::json) from jsonb_each(o.rollen) where value ? 'id'))
      order by (o.slot like 'folge%') desc, coalesce(tp.schwierigkeit, 9), o.slot), '[]'::json)
      from quest_offers o left join quest_templates tp on tp.id = o.template_id
      where o.player_id = uid and (
        (o.slot = 'individuell' and o.tag = d)
        or (o.slot like 'folge%' and (o.status in ('offen', 'angenommen') or o.tag = d))
        or (o.slot not like 'folge%' and o.slot <> 'individuell' and ((o.status in ('offen', 'angenommen') and o.tag >= d - 2) or (o.status = 'erledigt' and o.tag = d))))
  ));
end $$;
