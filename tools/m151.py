# Erzeugt migrations/151_berufe_fertigkeiten.sql
#  • Beruf statt Klasse: jeder Spieler wählt frei einen Dorfberuf (Wechsel alle 7 Tage)
#  • Der Beruf wirkt wie bei Bewohnern: Arbeit am passenden Arbeitsplatz zählt in der Dorfwirtschaft
#  • Üben im eigenen Beruf: doppelte Erfahrung und doppelte Wirkung
#  • Eigenschaften abgeschafft: Würfe (Gespräche, Quests) nutzen die Fertigkeitsstufe (+2 im eigenen Beruf);
#    Kampf und Erzähler bekommen Werte, die aus den Fertigkeiten folgen
#  • Bestehende Figuren verlieren nichts: alte Eigenschaftsboni werden zu Fertigkeitsstufen
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '151_berufe_fertigkeiten.sql'
_p.clear()

A(r"""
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
""")

# ── Würfe ohne Eigenschaften ──
patch('talk_check(bigint,text,text)', [
  ("select race, coalesce(herkunft, 'waldlaeufer') as herkunft, character_name into me from profiles where id = v_uid;",
   "select race, coalesce(herkunft, 'waldlaeufer') as herkunft, character_name, beruf into me from profiles where id = v_uid;"),
  ("md := (a->>skill)::int - 2; bonus := case when me.herkunft = fav then 2 else 0 end;",
   "md := fert_stufe(coalesce((select xp from fertigkeiten where player_id = v_uid and id = p_check), 0)); bonus := case when p_check = any(beruf_fert(me.beruf)) then 2 else 0 end;"),
  ("'eigenschaft', skill, 'reaktion'", "'eigenschaft', p_check, 'beruf', me.beruf, 'reaktion'"),
])
patch('q_mods(quest_runs,jsonb)', [
  ("select race, coalesce(herkunft, 'waldlaeufer') herkunft, zustand, zustand_bis into me",
   "select race, coalesce(herkunft, 'waldlaeufer') herkunft, zustand, zustand_bis, beruf into me"),
  ("md := (a->>skill)::int - 2; bonus := case when me.herkunft = fav then 2 else 0 end;",
   "md := fert_stufe(coalesce((select xp from fertigkeiten where player_id = p_run.player_id and id = pr->>'id'), 0)); bonus := case when (pr->>'id') = any(beruf_fert(me.beruf)) then 2 else 0 end;"),
  ("'eigenschaft', skill,", "'eigenschaft', pr->>'id', 'beruf', me.beruf,"),
  ("'uebung', fert_bonus(p_run.player_id, pr->>'id'), ", "'uebung', 0, "),
  ("'summe', md + bonus + items_b + beg + wund + fert_bonus(p_run.player_id, pr->>'id'));", "'summe', md + bonus + items_b + beg + wund);"),
])
patch('q_cond(quest_runs,jsonb)', [
  ("a := char_attrs(me.race, me.herkunft);", "a := fert_werte(p_run.player_id);"),
])
patch('kampf_werte()', [
  ("'attrs', (select char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')) from profiles p where p.id = uid),", "'attrs', fert_werte(uid),"),
])
patch('get_my_character()', [
  ("'attrs', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')),",
   "'attrs', fert_werte(p.id), 'fert', fert_stufen(p.id), 'beruf', p.beruf, 'beruf_fert', beruf_fert(p.beruf), 'beruf_uebungen', beruf_uebungen(p.beruf), 'beruf_ab', case when p.beruf is not null and p.beruf_seit is not null then p.beruf_seit + interval '7 days' end,"),
])
patch('get_npc_context(bigint)', [
  ("'eigenschaften', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')),", "'eigenschaften', fert_werte(v_uid), 'beruf', p.beruf, 'fertigkeiten', fert_stufen(v_uid),"),
])
patch('quest_custom_context(text,bigint)', [
  ("'eigenschaften', char_attrs(me.race, me.herkunft))", "'eigenschaften', fert_werte(auth.uid()), 'beruf', (select beruf from profiles where id = auth.uid()), 'fertigkeiten', fert_stufen(auth.uid()))"),
])
patch('quest_nachschub_context(text)', [
  ("'eigenschaften', char_attrs(me.race, me.herkunft))", "'eigenschaften', fert_werte(uid), 'beruf', (select beruf from profiles where id = uid), 'fertigkeiten', fert_stufen(uid))"),
])

# ── Üben im eigenen Beruf: doppelt ──
patch('beschaeftigung_abschluss(uuid,boolean)', [
  ("pr village_projects; nids bigint[]; nm text; sym int; res jsonb; prof profiles;", "pr village_projects; nids bigint[]; nm text; sym int; res jsonb; prof profiles; bf numeric := 1;"),
  ("  select * into prof from profiles where id = p_uid;\n",
   "  select * into prof from profiles where id = p_uid;\n  if a.id = any(beruf_uebungen(prof.beruf)) then bf := 2; end if;\n"),
  ("perform fert_xp_roh(p_uid, f, h * case when i = 1 then 0.6 else 0.3 end);", "perform fert_xp_roh(p_uid, f, h * bf * case when i = 1 then 0.6 else 0.3 end);"),
  ("(1 + 0.15 * fert_bonus(p_uid, a.fert[1]))", "(1 + 0.15 * fert_bonus(p_uid, a.fert[1])) * bf"),
  ("round(h * 3600 * (a.ertrag->>'heilen')::numeric)", "round(h * 3600 * bf * (a.ertrag->>'heilen')::numeric)"),
  ("stimmung + (a.ertrag->>'stimmung')::numeric * h)", "stimmung + (a.ertrag->>'stimmung')::numeric * h * bf)"),
  ("'fertigkeiten', fl, 'ertrag', eff, 'mit', nm);", "'fertigkeiten', fl, 'ertrag', eff, 'mit', nm, 'beruf_x2', bf = 2);"),
])
patch('beschaeftigung_status()', [
  ("json_build_object('id', a.id, 'name', a.name, 'text', a.text,",
   "json_build_object('id', a.id, 'beruf_x2', a.id = any(beruf_uebungen((select beruf from profiles where id = uid))), 'name', a.name, 'text', a.text,"),
  ("'segen', fert_segen_liste(uid),", "'segen', fert_segen_liste(uid), 'beruf', (select beruf from profiles where id = uid),"),
])

# ── Der Beruf wirkt im Dorf wie bei Bewohnern ──
patch('eco_rates(bigint,text)', [
  ("declare v villages; e village_eco;", "declare spl jsonb := '[]'::jsonb; v villages; e village_eco;"),
  ("  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop\n    select * into b from eco_buildings where id = lay.typ;",
   "  -- Spieler mit Beruf arbeiten wie Bewohner an ihrem Arbeitsplatz (ohne eigenen Arbeitsplatz mit halber Kraft)\n"
   "  for n in select p.character_name as name, p.beruf as job from profiles p where p.beruf is not null and p.dorf_id = p_v and mein_dorf(p.id) = p_v loop\n"
   "    select * into j from eco_jobs where job = n.job; continue when j.job is null;\n"
   "    pl := layout_plot(v.layout, j.gebaeude);\n"
   "    fac := case when j.gebaeude is null then 0.8 when pl is null then 0.5 else 1 + 0.15 * (eco_lvl(e.stufen, pl) - 1) end;\n"
   "    amt := j.rate * fac * eco_sfak(j.saison, p_season) * (1 + coalesce((bon->>j.res)::numeric, 0));\n"
   "    if j.res = 'holz' then if j.bau >= 0.5 then bh := bh + amt; else ph := ph + amt; end if;\n"
   "    elsif j.res = 'stein' then if j.bau >= 0.5 then bs := bs + amt; else ps := ps + amt; end if;\n"
   "    elsif j.res = 'nahrung' then if j.bau >= 0.5 then bn := bn + amt; else pn := pn + amt; end if;\n"
   "    elsif j.res = 'waren' then if j.bau >= 0.5 then bw := bw + amt; else pw := pw + amt; end if;\n"
   "    elsif j.res = 'stimmung' then stim := stim + 3 * j.rate * fac;\n"
   "    elsif j.res = 'schutz' then schutz := schutz + 3 * j.rate * fac; end if;\n"
   "    ph := ph - j.holz_verbrauch; bau := bau + j.bau;\n"
   "    spl := spl || jsonb_build_object('name', n.name, 'beruf', n.job, 'gebaeude', case when pl is not null then (select name from eco_buildings where id = j.gebaeude) end, 'kraft', round(fac, 2));\n"
   "  end loop;\n"
   "  for lay in select e2->>0 as typ, (e2->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) e2 loop\n    select * into b from eco_buildings where id = lay.typ;"),
  ("'helfer', helfer);", "'helfer', helfer, 'spieler_berufe', spl);"),
])

# Mitspieler im Dorf: Beruf mitschicken (Arbeitsplatz und Wohnung im Dorfbild)
patch('get_my_residents()', [
  ("json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause',", "json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'beruf', p.beruf, 'zuhause',"),
])

A(r"""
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
""")

OUT.write_text('\n'.join(_p))
print('151', len('\n'.join(_p)))
