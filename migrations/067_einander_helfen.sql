-- 067: Einander helfen (erzeugt von tools/m067.py)

create table if not exists public.hilfe_lieferungen (
  id bigserial primary key,
  von uuid not null references public.profiles(id) on delete cascade,
  an uuid not null references public.profiles(id) on delete cascade,
  von_ort text not null, an_ort text not null,
  gueter jsonb not null default '{}'::jsonb,
  items jsonb not null default '[]'::jsonb,
  gear bigint[] not null default '{}',
  nachricht text,
  erstellt timestamptz not null default now(), ankunft timestamptz not null, angekommen boolean not null default false
);
create index if not exists hilfe_offen on public.hilfe_lieferungen (ankunft) where not angekommen;
create index if not exists hilfe_von on public.hilfe_lieferungen (von, erstellt);
alter table public.hilfe_lieferungen enable row level security;
drop policy if exists hilfe_eigene on public.hilfe_lieferungen;
create policy hilfe_eigene on public.hilfe_lieferungen for select to authenticated using (von = auth.uid() or an = auth.uid());

-- Darf ich Güter aus dem Dorflager verschenken? Wer allein im Dorf lebt oder Dorfmeister ist.
create or replace function public.hilfe_darf_lager(p_uid uuid) returns boolean language sql stable security definer set search_path = public as $$
  select mein_dorf(p_uid) is not null and (
    (select count(*) from dorf_spieler(mein_dorf(p_uid))) <= 1
    or exists (select 1 from dorf_entscheider(heim_ort(p_uid)) e where e = p_uid));
$$;

create or replace function public.hilfe_max_kaempfer(p_uid uuid) returns int language sql stable security definer set search_path = public as $$
  select least(6, greatest(1, floor(coalesce(dorf_staerke(heim_ort(p_uid)), 0) / 5)::int));
$$;

-- Freunde und ihre offenen Kämpfe
create or replace function public.hilfe_freunde() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); heim text := heim_ort(uid); r json;
begin
  select coalesce(json_agg(x order by x->>'name'), '[]'::json) into r from (
    select json_build_object('id', p.id, 'name', p.character_name, 'dorf', ort_name(heim_ort(p.id)), 'ort', heim_ort(p.id),
      'minuten', case when heim is null or heim_ort(p.id) is null then null else greatest(10, reise_minuten(heim, heim_ort(p.id))) end,
      'kaempfe', (select coalesce(json_agg(json_build_object('id', s.id, 'titel', s.a_name || ' gegen ' || s.v_name, 'ort_name', ort_name(s.ort), 'seite', sch_seite(s.id, p.id),
                    'fuer', case when sch_seite(s.id, p.id) = 'A' then s.a_name else s.v_name end, 'bis', s.prep_bis,
                    'minuten', case when heim is null then null else reise_minuten(heim, s.ort) end,
                    'geschickt', exists (select 1 from schlacht_teilnehmer t where t.schlacht_id = s.id and t.typ = 'ort' and t.herkunft = ort_name(heim)),
                    'gegner', sch_seite(s.id, uid) is not null and sch_seite(s.id, uid) <> sch_seite(s.id, p.id)) order by s.prep_bis), '[]'::json)
                  from schlachten s where s.status in ('angekuendigt', 'vorbereitung') and s.art <> 'zweikampf' and sch_seite(s.id, p.id) is not null)) x
    from profiles p where p.id <> uid and heim_ort(p.id) is not null and p.character_name is not null) q;
  return r;
end $$;

-- Was kann ich schicken?
create or replace function public.hilfe_info() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); hv bigint := mein_dorf(uid); heute int;
begin
  select count(*) into heute from hilfe_lieferungen where von = uid and erstellt >= (berlin_day()::timestamp at time zone 'Europe/Berlin');
  return json_build_object(
    'lager', hilfe_darf_lager(uid), 'res', (select res from village_eco where village_id = hv),
    'max', json_build_object('holz', 40, 'stein', 40, 'waren', 25, 'nahrung', 150),
    'heute', heute, 'pro_tag', 2,
    'items', (select coalesce(json_agg(json_build_object('id', i.id, 'name', i.name, 'art', i.art, 'menge', pi.menge) order by i.art, i.name), '[]'::json)
              from player_items pi join items i on i.id = pi.item_id where pi.player_id = uid and pi.menge > 0 and i.id <> 'ring_des_koenigs'),
    'gear', (select coalesce(json_agg(json_build_object('id', g.id, 'name', g.name, 'seltenheit', g.seltenheit, 'art', g.art) order by g.id desc), '[]'::json)
             from player_gear g where g.player_id = uid and g.status = 'besitz'),
    'kaempfer_max', hilfe_max_kaempfer(uid), 'kaempfer_kosten', 15, 'freunde', hilfe_freunde());
end $$;

create or replace function public.hilfe_senden(p_an uuid, p_gueter jsonb, p_items jsonb, p_gear bigint[], p_nachricht text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); hv bigint := mein_dorf(uid); v_von text := heim_ort(uid); v_nach text := heim_ort(p_an); e village_eco; k text; m numeric; mx jsonb := '{"holz": 40, "stein": 40, "waren": 25, "nahrung": 150}'::jsonb;
        g jsonb := '{}'::jsonb; it jsonb := '[]'::jsonb; x jsonb; hat int; gr bigint[] := '{}'; min int; nm text; an_nm text; teile text[] := '{}'; n int := 0;
begin
  if p_an is null or p_an = uid then raise exception 'An wen soll es gehen?'; end if;
  if v_von is null or v_nach is null then raise exception 'Nur zwischen zwei Dörfern kann man etwas schicken.'; end if;
  if (select count(*) from hilfe_lieferungen where hilfe_lieferungen.von = uid and erstellt >= (berlin_day()::timestamp at time zone 'Europe/Berlin')) >= 2 then
    raise exception 'Heute sind schon zwei Karren aus deinem Dorf unterwegs. Morgen wieder.'; end if;
  select character_name into nm from profiles where id = uid; select character_name into an_nm from profiles where id = p_an;
  -- Güter aus dem Dorflager
  for k, m in select key, round(coalesce(value::numeric, 0)) from jsonb_each_text(coalesce(p_gueter, '{}'::jsonb)) loop
    if m <= 0 then continue; end if;
    if not (mx ? k) then raise exception 'Das kann man nicht verschicken.'; end if;
    if m > (mx->>k)::numeric then raise exception 'Höchstens % % pro Karren.', mx->>k, case k when 'nahrung' then 'Vorräte' else initcap(k) end; end if;
    g := g || jsonb_build_object(k, m);
  end loop;
  if g <> '{}'::jsonb then
    if not hilfe_darf_lager(uid) then raise exception 'Über das Dorflager entscheidet der Dorfmeister.'; end if;
    select * into e from village_eco where village_id = hv for update;
    for k in select jsonb_object_keys(g) loop
      if coalesce((e.res->>k)::numeric, 0) < (g->>k)::numeric then raise exception 'So viel % habt ihr nicht im Lager.', case k when 'nahrung' then 'Vorräte' else initcap(k) end; end if;
    end loop;
    perform eco_add(hv, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(g)));
    teile := teile || (select string_agg(value || ' ' || case key when 'nahrung' then 'Vorräte' else initcap(key) end, ', ') from jsonb_each_text(g));
  end if;
  -- Gegenstände
  for x in select * from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) loop
    m := greatest(0, coalesce((x->>'menge')::int, 1)); if m = 0 then continue; end if;
    if x->>'id' = 'ring_des_koenigs' then raise exception 'Den Ring gibt man nicht aus der Hand.'; end if;
    select menge into hat from player_items where player_id = uid and item_id = x->>'id' for update;
    if coalesce(hat, 0) < m then raise exception 'Das hast du nicht (mehr).'; end if;
    if hat = m then delete from player_items where player_id = uid and item_id = x->>'id'; else update player_items set menge = menge - m where player_id = uid and item_id = x->>'id'; end if;
    it := it || jsonb_build_array(jsonb_build_object('id', x->>'id', 'menge', m, 'name', (select name from items where id = x->>'id')));
    teile := teile || ((select name from items where id = x->>'id') || case when m > 1 then ' ×' || m else '' end);
  end loop;
  if jsonb_array_length(it) > 0 and not exists (select 1 from player_items where player_id = uid) then raise exception 'Etwas musst du selbst behalten.'; end if;
  -- Ausrüstung
  if coalesce(array_length(p_gear, 1), 0) > 0 then
    update player_gear set status = 'abgelegt', player_id = p_an where id = any(p_gear) and player_id = uid and status = 'besitz';
    select array_agg(id) into gr from player_gear where id = any(p_gear) and player_id = p_an and status = 'abgelegt';
    if coalesce(array_length(gr, 1), 0) <> array_length(p_gear, 1) then raise exception 'Ein Ausrüstungsstück gehört dir nicht (mehr).'; end if;
    teile := teile || (select array_agg(name) from player_gear where id = any(gr));
  end if;
  if coalesce(array_length(teile, 1), 0) = 0 then raise exception 'Der Karren ist leer.'; end if;
  min := greatest(10, reise_minuten(v_von, v_nach));
  insert into hilfe_lieferungen (von, an, von_ort, an_ort, gueter, items, gear, nachricht, ankunft)
    values (uid, p_an, v_von, v_nach, g, it, coalesce(gr, '{}'), nullif(left(trim(coalesce(p_nachricht, '')), 200), ''), now() + make_interval(mins => min));
  if hv is not null then perform eco_log(hv, 'handel', 'Ein Karren geht an ' || an_nm || ' nach ' || ort_name(v_nach) || ': ' || array_to_string(teile, ', ') || '.', null, now()); end if;
  return json_build_object('ok', true, 'minuten', min, 'text', 'Der Karren rollt los: ' || array_to_string(teile, ', ') || '. In etwa ' || case when min >= 90 then round(min / 60.0) || ' Stunden' else min || ' Minuten' end || ' ist er bei ' || an_nm || ' in ' || ort_name(v_nach) || '.');
end $$;

-- Angekommene Karren abladen (Takt alle paar Minuten)
create or replace function public.hilfe_tick() returns int language plpgsql security definer set search_path = public as $$
declare l hilfe_lieferungen; x jsonb; n int := 0; nm text; teile text; v bigint;
begin
  for l in select * from hilfe_lieferungen where not angekommen and ankunft <= now() order by ankunft for update skip locked loop
    v := mein_dorf(l.an);
    if l.gueter <> '{}'::jsonb and v is not null then perform eco_add(v, l.gueter); end if;
    for x in select * from jsonb_array_elements(l.items) loop
      insert into player_items (player_id, item_id, menge) values (l.an, x->>'id', (x->>'menge')::int)
        on conflict (player_id, item_id) do update set menge = player_items.menge + excluded.menge;
    end loop;
    update player_gear set status = 'besitz' where id = any(l.gear) and player_id = l.an and status = 'abgelegt';
    select character_name into nm from profiles where id = l.von;
    teile := array_to_string(array_remove(array[
      (select string_agg(value || ' ' || case key when 'nahrung' then 'Vorräte' else initcap(key) end, ', ') from jsonb_each_text(l.gueter)),
      (select string_agg((y->>'name') || case when (y->>'menge')::int > 1 then ' ×' || (y->>'menge') else '' end, ', ') from jsonb_array_elements(l.items) y),
      (select string_agg(name, ', ') from player_gear where id = any(l.gear))], null), ', ');
    perform hinweis_neu(l.an, 'info', 'Ein Karren von ' || nm, 'Aus ' || ort_name(l.von_ort) || ' ist angekommen: ' || teile || '.' || coalesce(' Dazu ein Zettel: „' || l.nachricht || '“', ''), jsonb_build_object('hilfe', l.id));
    if v is not null then perform eco_log(v, 'handel', nm || ' aus ' || ort_name(l.von_ort) || ' schickt einen Karren: ' || teile || '.', null, now()); end if;
    update hilfe_lieferungen set angekommen = true where id = l.id;
    n := n + 1;
  end loop;
  return n;
end $$;

-- Bewaffnete in die Schlacht eines Freundes schicken
create or replace function public.hilfe_kaempfer(p_schlacht bigint, p_an uuid, p_anzahl int) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); s schlachten; sd text; heim text := heim_ort(uid); hv bigint := mein_dorf(uid); mx int; m int; v_an timestamptz; e village_eco; an_nm text; hn text;
begin
  select * into s from schlachten where id = p_schlacht for update;
  if s.id is null or s.status not in ('angekuendigt', 'vorbereitung') then raise exception 'Dieser Kampf ist schon entschieden oder in vollem Gange.'; end if;
  if s.art = 'zweikampf' then raise exception 'In einen Zweikampf mischt man sich nicht ein.'; end if;
  sd := sch_seite(p_schlacht, p_an); if sd is null then raise exception 'Dein Freund kämpft hier gar nicht mit.'; end if;
  if sch_seite(p_schlacht, uid) is not null and sch_seite(p_schlacht, uid) <> sd then raise exception 'Du stehst auf der anderen Seite.'; end if;
  if heim is null or hv is null then raise exception 'Ohne Dorf keine Bewaffneten.'; end if;
  if not hilfe_darf_lager(uid) then raise exception 'Bewaffnete schickt nur der Dorfmeister.'; end if;
  hn := ort_name(heim);
  if exists (select 1 from schlacht_teilnehmer where schlacht_id = p_schlacht and typ = 'ort' and herkunft = hn) then raise exception 'Aus deinem Dorf sind schon Leute auf dem Weg.'; end if;
  mx := hilfe_max_kaempfer(uid);
  if p_anzahl < 1 or p_anzahl > mx then raise exception 'Dein Dorf kann höchstens % Bewaffnete entbehren.', mx; end if;
  select * into e from village_eco where village_id = hv for update;
  if coalesce((e.res->>'nahrung')::numeric, 0) < p_anzahl * 15 then raise exception 'Für den Marsch braucht ihr % Vorräte.', p_anzahl * 15; end if;
  m := reise_minuten(heim, s.ort); v_an := now() + make_interval(mins => m);
  if v_an > coalesce(s.prep_bis, now() + interval '12 hours') then raise exception 'Sie kämen zu spät – bis % sind es ca. % Minuten.', ort_name(s.ort), m; end if;
  perform eco_add(hv, jsonb_build_object('nahrung', -p_anzahl * 15));
  select character_name into an_nm from profiles where id = p_an;
  insert into schlacht_teilnehmer (schlacht_id, seite, typ, name, herkunft, kaempfer, modus, ankunft)
    values (p_schlacht, sd, 'ort', 'Bewaffnete aus ' || hn, hn, p_anzahl, 'offen', v_an);
  perform dipl_aendern(heim, case when sd = 'V' then s.a_ort else s.v_ort end, -2);
  perform hinweis_neu(p_an, 'info', 'Verstärkung aus ' || hn, (select character_name from profiles where id = uid) || ' schickt dir ' || p_anzahl || ' Bewaffnete für den Kampf in ' || ort_name(s.ort) || '. Sie sind gegen ' || to_char(v_an at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr dort.', jsonb_build_object('schlacht', p_schlacht));
  perform eco_log(hv, 'kampf', p_anzahl || ' Bewaffnete ziehen los, um ' || an_nm || ' in ' || ort_name(s.ort) || ' beizustehen.', null, now());
  return json_build_object('ok', true, 'text', p_anzahl || ' Leute aus ' || hn || ' greifen zu Speer und Schild und marschieren nach ' || ort_name(s.ort) || '. In etwa ' || m || ' Minuten stehen sie an der Seite von ' || an_nm || '.');
end $$;

revoke execute on function public.hilfe_darf_lager(uuid), public.hilfe_max_kaempfer(uuid), public.hilfe_tick() from public, anon, authenticated;
grant execute on function public.hilfe_freunde(), public.hilfe_info(), public.hilfe_senden(uuid, jsonb, jsonb, bigint[], text), public.hilfe_kaempfer(bigint, uuid, int) to authenticated;
select cron.schedule('mossheart-hilfe', '*/5 * * * *', 'select public.hilfe_tick()');

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_status()'::regprocedure);
  if position($n0$'braucht', handel_profil(w.ort)->'braucht_name', 'geschenk_heute', w.geschenk_tag = heute,$n0$ in d) = 0 then
    if position($o0$'geschenk_heute', w.geschenk_tag = heute,$o0$ in d) = 0 then raise exception 'Patch lehen_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'geschenk_heute', w.geschenk_tag = heute,$o0$, $n0$'braucht', handel_profil(w.ort)->'braucht_name', 'geschenk_heute', w.geschenk_tag = heute,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.herrschaft_status()'::regprocedure);
  if position($n0$'erobert', o.erobert, 'geadelt', o.geadelt,$n0$ in d) = 0 then
    if position($o0$'erobert', o.erobert,$o0$ in d) = 0 then raise exception 'Patch herrschaft_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'erobert', o.erobert,$o0$, $n0$'erobert', o.erobert, 'geadelt', o.geadelt,$n0$);
  end if;
  execute d;
end $p$;
