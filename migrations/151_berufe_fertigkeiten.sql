
alter table public.profiles add column if not exists beruf text references public.eco_jobs(job);
alter table public.profiles add column if not exists beruf_seit timestamptz;

-- Die zwei Fertigkeiten eines Berufs (aus den passenden Übungen, sonst nach dem, was der Beruf erzeugt)
create or replace function public.beruf_fert(p_job text) returns text[] language sql stable security definer set search_path = public as $$
  select case when p_job is null then '{}'::text[] else coalesce(
    (select array_agg(f order by w desc, s) from (
       select f, sum(case when o = 1 then 2 else 1 end) w, min(a.sort) s
         from beschaeftigung_arten a, unnest(a.fert) with ordinality u(f, o)
        where p_job = any(a.jobs) and f <> 'kampf' group by f order by 2 desc, 3 limit 2) x),
    (select case j.res when 'holz' then array['anpacken', 'flink'] when 'stein' then array['anpacken', 'altes_wissen'] when 'nahrung' then array['anpacken', 'spuren']
                       when 'waren' then array['feilschen', 'altes_wissen'] when 'schutz' then array['einschuechtern', 'anpacken'] else array['menschenkenntnis', 'beruhigen'] end
       from eco_jobs j where j.job = p_job), '{}'::text[]) end $$;

create or replace function public.beruf_uebungen(p_job text) returns text[] language sql stable security definer set search_path = public as $$
  select case when p_job is null then '{}'::text[] else coalesce(
    (select array_agg(a.id order by a.sort) from beschaeftigung_arten a where p_job = any(a.jobs)),
    (select array[a.id] from beschaeftigung_arten a where a.fert[1] = (beruf_fert(p_job))[1] order by a.sort limit 1), '{}'::text[]) end $$;
create or replace function public.fert_name(p_id text) returns text language sql immutable as $$
  select case p_id when 'anpacken' then 'Anpacken' when 'flink' then 'Flink' when 'spuren' then 'Spuren lesen' when 'heilkunde' then 'Heilkunde' when 'ueberreden' then 'Überreden'
    when 'einschuechtern' then 'Einschüchtern' when 'beruhigen' then 'Beruhigen' when 'feilschen' then 'Feilschen' when 'menschenkenntnis' then 'Menschenkenntnis'
    when 'altes_wissen' then 'Altes Wissen' when 'kampf' then 'Waffenübung' else p_id end $$;

create or replace function public.fert_stufen(p_uid uuid) returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_object_agg(k, fert_stufe(coalesce((select xp from fertigkeiten where player_id = p_uid and id = k), 0)))
    from unnest(array['anpacken', 'flink', 'spuren', 'heilkunde', 'ueberreden', 'einschuechtern', 'beruhigen', 'feilschen', 'menschenkenntnis', 'altes_wissen', 'kampf']) k $$;

-- Werte für Kampf und Erzähler, die aus den Fertigkeiten folgen (2 + beste passende Stufe, höchstens 6)
create or replace function public.fert_werte(p_uid uuid) returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'staerke', least(6, 2 + greatest((f->>'anpacken')::int, (f->>'einschuechtern')::int, (f->>'kampf')::int)),
    'geschick', least(6, 2 + (f->>'flink')::int),
    'sinne', least(6, 2 + greatest((f->>'spuren')::int, (f->>'menschenkenntnis')::int)),
    'charme', least(6, 2 + greatest((f->>'ueberreden')::int, (f->>'feilschen')::int)),
    'wissen', least(6, 2 + greatest((f->>'altes_wissen')::int, (f->>'heilkunde')::int)),
    'wille', least(6, 2 + (f->>'beruhigen')::int)) from (select fert_stufen(p_uid) f) x $$;

create or replace function public.fert_mindestens(p_uid uuid, p_id text, p_stufe int) returns void language sql security definer set search_path = public as $$
  insert into fertigkeiten (player_id, id, xp) values (p_uid, p_id, (array[0, 40, 120, 260, 480, 800, 1400])[least(6, greatest(0, p_stufe)) + 1])
  on conflict (player_id, id) do update set xp = greatest(fertigkeiten.xp, excluded.xp) $$;

create or replace function public.berufe_liste() returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('job', j.job, 'res', j.res, 'gebaeude', j.gebaeude, 'gebaeude_name', (select name from eco_buildings where id = j.gebaeude),
    'fert', beruf_fert(j.job), 'uebung', (select coalesce(json_agg(a.name order by a.sort), '[]'::json) from beschaeftigung_arten a where a.id = any(beruf_uebungen(j.job)))) order by j.res, j.job), '[]'::json)
  from eco_jobs j $$;

create or replace function public.beruf_waehlen(p_job text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); p profiles; f text; j eco_jobs;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into j from eco_jobs where job = p_job; if j.job is null then raise exception 'Diesen Beruf gibt es nicht.'; end if;
  select * into p from profiles where id = uid for update;
  if p.beruf = p_job then return json_build_object('text', 'Das ist schon dein Beruf.', 'beruf', p_job); end if;
  if p.beruf is not null and p.beruf_seit is not null and p.beruf_seit > now() - interval '7 days' then
    raise exception 'Umlernen braucht Zeit – den Beruf kannst du erst wieder ab % Uhr wechseln.', to_char((p.beruf_seit + interval '7 days') at time zone 'Europe/Berlin', 'DD.MM. HH24:MI');
  end if;
  update profiles set beruf = p_job, beruf_seit = now() where id = uid;
  foreach f in array beruf_fert(p_job) loop perform fert_mindestens(uid, f, 1); end loop;
  if mein_dorf(uid) is not null then
    perform eco_log(mein_dorf(uid), 'hilfe', coalesce(p.character_name, 'Jemand') || ' arbeitet jetzt als ' || p_job
      || coalesce(case when layout_plot((select layout from villages where id = mein_dorf(uid)), j.gebaeude) is not null then ' im ' || (select name from eco_buildings where id = j.gebaeude) end, '') || '.', null);
  end if;
  return json_build_object('text', 'Du arbeitest jetzt als ' || p_job || '. ' ||
    case when j.gebaeude is null then 'Dafür braucht es keine Werkstatt.'
         when layout_plot((select layout from villages where id = mein_dorf(uid)), j.gebaeude) is null then 'Euch fehlt noch ' || coalesce((select name from eco_buildings where id = j.gebaeude), 'die Werkstatt') || ' – bis dahin hilfst du mit halber Kraft.'
         else 'Du arbeitest und wohnst im ' || (select name from eco_buildings where id = j.gebaeude) || '.' end
    || ' Üben im eigenen Beruf (' || coalesce((select string_agg(a.name, ', ' order by a.sort) from beschaeftigung_arten a where a.id = any(beruf_uebungen(p_job))), '–') || ') bringt doppelte Erfahrung und Wirkung; bei ' || array_to_string(array(select fert_name(x) from unnest(beruf_fert(p_job)) x), ' und ') || ' würfelst du mit +2.', 'beruf', p_job);
end $$;
grant execute on function public.beruf_waehlen(text), public.berufe_liste() to authenticated;
-- auch im Charakter: welche Übungen zum Beruf gehören
revoke execute on function public.beruf_waehlen(text), public.berufe_liste() from public, anon;
revoke execute on function public.fert_mindestens(uuid, text, int) from public, anon, authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.talk_check(bigint,text,text)'::regprocedure);
  if position($n0$select race, coalesce(herkunft, 'waldlaeufer') as herkunft, character_name, beruf into me from profiles where id = v_uid;$n0$ in d) = 0 then
    if position($o0$select race, coalesce(herkunft, 'waldlaeufer') as herkunft, character_name into me from profiles where id = v_uid;$o0$ in d) = 0 then raise exception 'Patch talk_check(bigint,text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select race, coalesce(herkunft, 'waldlaeufer') as herkunft, character_name into me from profiles where id = v_uid;$o0$, $n0$select race, coalesce(herkunft, 'waldlaeufer') as herkunft, character_name, beruf into me from profiles where id = v_uid;$n0$);
  end if;
  if position($n1$md := fert_stufe(coalesce((select xp from fertigkeiten where player_id = v_uid and id = p_check), 0)); bonus := case when p_check = any(beruf_fert(me.beruf)) then 2 else 0 end;$n1$ in d) = 0 then
    if position($o1$md := (a->>skill)::int - 2; bonus := case when me.herkunft = fav then 2 else 0 end;$o1$ in d) = 0 then raise exception 'Patch talk_check(bigint,text,text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$md := (a->>skill)::int - 2; bonus := case when me.herkunft = fav then 2 else 0 end;$o1$, $n1$md := fert_stufe(coalesce((select xp from fertigkeiten where player_id = v_uid and id = p_check), 0)); bonus := case when p_check = any(beruf_fert(me.beruf)) then 2 else 0 end;$n1$);
  end if;
  if position($n2$'eigenschaft', p_check, 'beruf', me.beruf, 'reaktion'$n2$ in d) = 0 then
    if position($o2$'eigenschaft', skill, 'reaktion'$o2$ in d) = 0 then raise exception 'Patch talk_check(bigint,text,text): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'eigenschaft', skill, 'reaktion'$o2$, $n2$'eigenschaft', p_check, 'beruf', me.beruf, 'reaktion'$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_mods(quest_runs,jsonb)'::regprocedure);
  if position($n0$select race, coalesce(herkunft, 'waldlaeufer') herkunft, zustand, zustand_bis, beruf into me$n0$ in d) = 0 then
    if position($o0$select race, coalesce(herkunft, 'waldlaeufer') herkunft, zustand, zustand_bis into me$o0$ in d) = 0 then raise exception 'Patch q_mods(quest_runs,jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select race, coalesce(herkunft, 'waldlaeufer') herkunft, zustand, zustand_bis into me$o0$, $n0$select race, coalesce(herkunft, 'waldlaeufer') herkunft, zustand, zustand_bis, beruf into me$n0$);
  end if;
  if position($n1$md := fert_stufe(coalesce((select xp from fertigkeiten where player_id = p_run.player_id and id = pr->>'id'), 0)); bonus := case when (pr->>'id') = any(beruf_fert(me.beruf)) then 2 else 0 end;$n1$ in d) = 0 then
    if position($o1$md := (a->>skill)::int - 2; bonus := case when me.herkunft = fav then 2 else 0 end;$o1$ in d) = 0 then raise exception 'Patch q_mods(quest_runs,jsonb): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$md := (a->>skill)::int - 2; bonus := case when me.herkunft = fav then 2 else 0 end;$o1$, $n1$md := fert_stufe(coalesce((select xp from fertigkeiten where player_id = p_run.player_id and id = pr->>'id'), 0)); bonus := case when (pr->>'id') = any(beruf_fert(me.beruf)) then 2 else 0 end;$n1$);
  end if;
  if position($n2$'eigenschaft', pr->>'id', 'beruf', me.beruf,$n2$ in d) = 0 then
    if position($o2$'eigenschaft', skill,$o2$ in d) = 0 then raise exception 'Patch q_mods(quest_runs,jsonb): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'eigenschaft', skill,$o2$, $n2$'eigenschaft', pr->>'id', 'beruf', me.beruf,$n2$);
  end if;
  if position($n3$'uebung', 0, $n3$ in d) = 0 then
    if position($o3$'uebung', fert_bonus(p_run.player_id, pr->>'id'), $o3$ in d) = 0 then raise exception 'Patch q_mods(quest_runs,jsonb): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$'uebung', fert_bonus(p_run.player_id, pr->>'id'), $o3$, $n3$'uebung', 0, $n3$);
  end if;
  if position($n4$'summe', md + bonus + items_b + beg + wund);$n4$ in d) = 0 then
    if position($o4$'summe', md + bonus + items_b + beg + wund + fert_bonus(p_run.player_id, pr->>'id'));$o4$ in d) = 0 then raise exception 'Patch q_mods(quest_runs,jsonb): Ziel 4 fehlt'; end if;
    d := replace(d, $o4$'summe', md + bonus + items_b + beg + wund + fert_bonus(p_run.player_id, pr->>'id'));$o4$, $n4$'summe', md + bonus + items_b + beg + wund);$n4$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.q_cond(quest_runs,jsonb)'::regprocedure);
  if position($n0$a := fert_werte(p_run.player_id);$n0$ in d) = 0 then
    if position($o0$a := char_attrs(me.race, me.herkunft);$o0$ in d) = 0 then raise exception 'Patch q_cond(quest_runs,jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$a := char_attrs(me.race, me.herkunft);$o0$, $n0$a := fert_werte(p_run.player_id);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.kampf_werte()'::regprocedure);
  if position($n0$'attrs', fert_werte(uid),$n0$ in d) = 0 then
    if position($o0$'attrs', (select char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')) from profiles p where p.id = uid),$o0$ in d) = 0 then raise exception 'Patch kampf_werte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'attrs', (select char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')) from profiles p where p.id = uid),$o0$, $n0$'attrs', fert_werte(uid),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_my_character()'::regprocedure);
  if position($n0$'attrs', fert_werte(p.id), 'fert', fert_stufen(p.id), 'beruf', p.beruf, 'beruf_fert', beruf_fert(p.beruf), 'beruf_uebungen', beruf_uebungen(p.beruf), 'beruf_ab', case when p.beruf is not null and p.beruf_seit is not null then p.beruf_seit + interval '7 days' end,$n0$ in d) = 0 then
    if position($o0$'attrs', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')),$o0$ in d) = 0 then raise exception 'Patch get_my_character(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'attrs', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')),$o0$, $n0$'attrs', fert_werte(p.id), 'fert', fert_stufen(p.id), 'beruf', p.beruf, 'beruf_fert', beruf_fert(p.beruf), 'beruf_uebungen', beruf_uebungen(p.beruf), 'beruf_ab', case when p.beruf is not null and p.beruf_seit is not null then p.beruf_seit + interval '7 days' end,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_npc_context(bigint)'::regprocedure);
  if position($n0$'eigenschaften', fert_werte(v_uid), 'beruf', p.beruf, 'fertigkeiten', fert_stufen(v_uid),$n0$ in d) = 0 then
    if position($o0$'eigenschaften', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')),$o0$ in d) = 0 then raise exception 'Patch get_npc_context(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'eigenschaften', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')),$o0$, $n0$'eigenschaften', fert_werte(v_uid), 'beruf', p.beruf, 'fertigkeiten', fert_stufen(v_uid),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_custom_context(text,bigint)'::regprocedure);
  if position($n0$'eigenschaften', fert_werte(auth.uid()), 'beruf', (select beruf from profiles where id = auth.uid()), 'fertigkeiten', fert_stufen(auth.uid()))$n0$ in d) = 0 then
    if position($o0$'eigenschaften', char_attrs(me.race, me.herkunft))$o0$ in d) = 0 then raise exception 'Patch quest_custom_context(text,bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'eigenschaften', char_attrs(me.race, me.herkunft))$o0$, $n0$'eigenschaften', fert_werte(auth.uid()), 'beruf', (select beruf from profiles where id = auth.uid()), 'fertigkeiten', fert_stufen(auth.uid()))$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_nachschub_context(text)'::regprocedure);
  if position($n0$'eigenschaften', fert_werte(uid), 'beruf', (select beruf from profiles where id = uid), 'fertigkeiten', fert_stufen(uid))$n0$ in d) = 0 then
    if position($o0$'eigenschaften', char_attrs(me.race, me.herkunft))$o0$ in d) = 0 then raise exception 'Patch quest_nachschub_context(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'eigenschaften', char_attrs(me.race, me.herkunft))$o0$, $n0$'eigenschaften', fert_werte(uid), 'beruf', (select beruf from profiles where id = uid), 'fertigkeiten', fert_stufen(uid))$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.beschaeftigung_abschluss(uuid,boolean)'::regprocedure);
  if position($n0$pr village_projects; nids bigint[]; nm text; sym int; res jsonb; prof profiles; bf numeric := 1;$n0$ in d) = 0 then
    if position($o0$pr village_projects; nids bigint[]; nm text; sym int; res jsonb; prof profiles;$o0$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$pr village_projects; nids bigint[]; nm text; sym int; res jsonb; prof profiles;$o0$, $n0$pr village_projects; nids bigint[]; nm text; sym int; res jsonb; prof profiles; bf numeric := 1;$n0$);
  end if;
  if position($n1$  select * into prof from profiles where id = p_uid;
  if a.id = any(beruf_uebungen(prof.beruf)) then bf := 2; end if;
$n1$ in d) = 0 then
    if position($o1$  select * into prof from profiles where id = p_uid;
$o1$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  select * into prof from profiles where id = p_uid;
$o1$, $n1$  select * into prof from profiles where id = p_uid;
  if a.id = any(beruf_uebungen(prof.beruf)) then bf := 2; end if;
$n1$);
  end if;
  if position($n2$perform fert_xp_roh(p_uid, f, h * bf * case when i = 1 then 0.6 else 0.3 end);$n2$ in d) = 0 then
    if position($o2$perform fert_xp_roh(p_uid, f, h * case when i = 1 then 0.6 else 0.3 end);$o2$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$perform fert_xp_roh(p_uid, f, h * case when i = 1 then 0.6 else 0.3 end);$o2$, $n2$perform fert_xp_roh(p_uid, f, h * bf * case when i = 1 then 0.6 else 0.3 end);$n2$);
  end if;
  if position($n3$(1 + 0.15 * fert_bonus(p_uid, a.fert[1])) * bf$n3$ in d) = 0 then
    if position($o3$(1 + 0.15 * fert_bonus(p_uid, a.fert[1]))$o3$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$(1 + 0.15 * fert_bonus(p_uid, a.fert[1]))$o3$, $n3$(1 + 0.15 * fert_bonus(p_uid, a.fert[1])) * bf$n3$);
  end if;
  if position($n4$round(h * 3600 * bf * (a.ertrag->>'heilen')::numeric)$n4$ in d) = 0 then
    if position($o4$round(h * 3600 * (a.ertrag->>'heilen')::numeric)$o4$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 4 fehlt'; end if;
    d := replace(d, $o4$round(h * 3600 * (a.ertrag->>'heilen')::numeric)$o4$, $n4$round(h * 3600 * bf * (a.ertrag->>'heilen')::numeric)$n4$);
  end if;
  if position($n5$stimmung + (a.ertrag->>'stimmung')::numeric * h * bf)$n5$ in d) = 0 then
    if position($o5$stimmung + (a.ertrag->>'stimmung')::numeric * h)$o5$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 5 fehlt'; end if;
    d := replace(d, $o5$stimmung + (a.ertrag->>'stimmung')::numeric * h)$o5$, $n5$stimmung + (a.ertrag->>'stimmung')::numeric * h * bf)$n5$);
  end if;
  if position($n6$'fertigkeiten', fl, 'ertrag', eff, 'mit', nm, 'beruf_x2', bf = 2);$n6$ in d) = 0 then
    if position($o6$'fertigkeiten', fl, 'ertrag', eff, 'mit', nm);$o6$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 6 fehlt'; end if;
    d := replace(d, $o6$'fertigkeiten', fl, 'ertrag', eff, 'mit', nm);$o6$, $n6$'fertigkeiten', fl, 'ertrag', eff, 'mit', nm, 'beruf_x2', bf = 2);$n6$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.beschaeftigung_status()'::regprocedure);
  if position($n0$json_build_object('id', a.id, 'beruf_x2', a.id = any(beruf_uebungen((select beruf from profiles where id = uid))), 'name', a.name, 'text', a.text,$n0$ in d) = 0 then
    if position($o0$json_build_object('id', a.id, 'name', a.name, 'text', a.text,$o0$ in d) = 0 then raise exception 'Patch beschaeftigung_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$json_build_object('id', a.id, 'name', a.name, 'text', a.text,$o0$, $n0$json_build_object('id', a.id, 'beruf_x2', a.id = any(beruf_uebungen((select beruf from profiles where id = uid))), 'name', a.name, 'text', a.text,$n0$);
  end if;
  if position($n1$'segen', fert_segen_liste(uid), 'beruf', (select beruf from profiles where id = uid),$n1$ in d) = 0 then
    if position($o1$'segen', fert_segen_liste(uid),$o1$ in d) = 0 then raise exception 'Patch beschaeftigung_status(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'segen', fert_segen_liste(uid),$o1$, $n1$'segen', fert_segen_liste(uid), 'beruf', (select beruf from profiles where id = uid),$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_rates(bigint,text)'::regprocedure);
  if position($n0$declare spl jsonb := '[]'::jsonb; v villages; e village_eco;$n0$ in d) = 0 then
    if position($o0$declare v villages; e village_eco;$o0$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare v villages; e village_eco;$o0$, $n0$declare spl jsonb := '[]'::jsonb; v villages; e village_eco;$n0$);
  end if;
  if position($n1$  -- Spieler mit Beruf arbeiten wie Bewohner an ihrem Arbeitsplatz (ohne eigenen Arbeitsplatz mit halber Kraft)
  for n in select p.character_name as name, p.beruf as job from profiles p where p.beruf is not null and p.dorf_id = p_v and mein_dorf(p.id) = p_v loop
    select * into j from eco_jobs where job = n.job; continue when j.job is null;
    pl := layout_plot(v.layout, j.gebaeude);
    fac := case when j.gebaeude is null then 0.8 when pl is null then 0.5 else 1 + 0.15 * (eco_lvl(e.stufen, pl) - 1) end;
    amt := j.rate * fac * eco_sfak(j.saison, p_season) * (1 + coalesce((bon->>j.res)::numeric, 0));
    if j.res = 'holz' then if j.bau >= 0.5 then bh := bh + amt; else ph := ph + amt; end if;
    elsif j.res = 'stein' then if j.bau >= 0.5 then bs := bs + amt; else ps := ps + amt; end if;
    elsif j.res = 'nahrung' then if j.bau >= 0.5 then bn := bn + amt; else pn := pn + amt; end if;
    elsif j.res = 'waren' then if j.bau >= 0.5 then bw := bw + amt; else pw := pw + amt; end if;
    elsif j.res = 'stimmung' then stim := stim + 3 * j.rate * fac;
    elsif j.res = 'schutz' then schutz := schutz + 3 * j.rate * fac; end if;
    ph := ph - j.holz_verbrauch; bau := bau + j.bau;
    spl := spl || jsonb_build_object('name', n.name, 'beruf', n.job, 'gebaeude', case when pl is not null then (select name from eco_buildings where id = j.gebaeude) end, 'kraft', round(fac, 2));
  end loop;
  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop
    select * into b from eco_buildings where id = lay.typ;$n1$ in d) = 0 then
    if position($o1$  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop
    select * into b from eco_buildings where id = lay.typ;$o1$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop
    select * into b from eco_buildings where id = lay.typ;$o1$, $n1$  -- Spieler mit Beruf arbeiten wie Bewohner an ihrem Arbeitsplatz (ohne eigenen Arbeitsplatz mit halber Kraft)
  for n in select p.character_name as name, p.beruf as job from profiles p where p.beruf is not null and p.dorf_id = p_v and mein_dorf(p.id) = p_v loop
    select * into j from eco_jobs where job = n.job; continue when j.job is null;
    pl := layout_plot(v.layout, j.gebaeude);
    fac := case when j.gebaeude is null then 0.8 when pl is null then 0.5 else 1 + 0.15 * (eco_lvl(e.stufen, pl) - 1) end;
    amt := j.rate * fac * eco_sfak(j.saison, p_season) * (1 + coalesce((bon->>j.res)::numeric, 0));
    if j.res = 'holz' then if j.bau >= 0.5 then bh := bh + amt; else ph := ph + amt; end if;
    elsif j.res = 'stein' then if j.bau >= 0.5 then bs := bs + amt; else ps := ps + amt; end if;
    elsif j.res = 'nahrung' then if j.bau >= 0.5 then bn := bn + amt; else pn := pn + amt; end if;
    elsif j.res = 'waren' then if j.bau >= 0.5 then bw := bw + amt; else pw := pw + amt; end if;
    elsif j.res = 'stimmung' then stim := stim + 3 * j.rate * fac;
    elsif j.res = 'schutz' then schutz := schutz + 3 * j.rate * fac; end if;
    ph := ph - j.holz_verbrauch; bau := bau + j.bau;
    spl := spl || jsonb_build_object('name', n.name, 'beruf', n.job, 'gebaeude', case when pl is not null then (select name from eco_buildings where id = j.gebaeude) end, 'kraft', round(fac, 2));
  end loop;
  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop
    select * into b from eco_buildings where id = lay.typ;$n1$);
  end if;
  if position($n2$'helfer', helfer, 'spieler_berufe', spl);$n2$ in d) = 0 then
    if position($o2$'helfer', helfer);$o2$ in d) = 0 then raise exception 'Patch eco_rates(bigint,text): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'helfer', helfer);$o2$, $n2$'helfer', helfer, 'spieler_berufe', spl);$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_my_residents()'::regprocedure);
  if position($n0$json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'beruf', p.beruf, 'zuhause',$n0$ in d) = 0 then
    if position($o0$json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause',$o0$ in d) = 0 then raise exception 'Patch get_my_residents(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause',$o0$, $n0$json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'beruf', p.beruf, 'zuhause',$n0$);
  end if;
  execute d;
end $p$;


-- Bestehende Figuren: was eine Eigenschaft bisher brachte, wird zur Fertigkeitsstufe (niemand wird schwächer)
do $m$ declare p record; a jsonb; c record; begin
  for p in select id, race, coalesce(herkunft, 'waldlaeufer') herkunft from profiles where character_name is not null loop
    a := char_attrs(p.race, p.herkunft);
    for c in select * from (values ('spuren', 'sinne'), ('menschenkenntnis', 'sinne'), ('ueberreden', 'charme'), ('einschuechtern', 'staerke'), ('altes_wissen', 'wissen'),
                                   ('flink', 'geschick'), ('beruhigen', 'wille'), ('feilschen', 'charme'), ('heilkunde', 'wissen'), ('anpacken', 'staerke')) x(id, attr) loop
      if (a->>c.attr)::int > 2 then perform fert_mindestens(p.id, c.id, least(4, (a->>c.attr)::int - 2)); end if;
    end loop;
  end loop;
end $m$;

-- Emmi ist Heilerin (erster Wechsel bleibt frei)
update profiles set beruf = 'Heilerin', beruf_seit = null where id = '8026be7b-aa41-4c7f-aea8-60d21a01c882' and beruf is null;
select fert_mindestens('8026be7b-aa41-4c7f-aea8-60d21a01c882', x, 1) from unnest(beruf_fert('Heilerin')) x;
