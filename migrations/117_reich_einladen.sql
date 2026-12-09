-- 117: Reich einladen, Freundschaft mit Moosherz (erzeugt von tools/m117.py)
-- 1) Freundschaft statt Feindschaft mit Moosherz
update reich_beziehungen set aktiv = false, ende = now() where a = 'moosherz' and b = 'r_f2c706b2' and art = 'rivalitaet' and aktiv;
insert into reich_beziehungen (a, b, art, grund, aktiv, seit)
  select 'moosherz', 'r_f2c706b2', 'buendnis', 'Freundschaft mit der Krone', true, now()
  where not exists (select 1 from reich_beziehungen where a = 'moosherz' and b = 'r_f2c706b2' and art = 'buendnis' and aktiv);

-- 2) Einladungen ins eigene Reich
create table if not exists reich_einladung (
  id bigserial primary key, reich text not null references welt_reiche(id), ort text not null references welt_orte(id), von uuid not null references profiles(id) on delete cascade,
  status text not null default 'werben', ueberzeugung numeric not null default 0, erstellt timestamptz not null default now(),
  antwort_ab timestamptz, nochmal_ab timestamptz, gesandt_tag date, besuch_tag date, ergebnis jsonb, log jsonb not null default '[]');
create unique index if not exists reich_einladung_offen on reich_einladung (reich, ort) where status in ('werben', 'bedenkzeit');
alter table reich_einladung enable row level security;

-- Das Reich, das ein Spieler selbst gegründet hat und anführt
create or replace function reich_meins_gegruendet(p_uid uuid) returns text language sql stable security definer set search_path = public as $$
  select id from welt_reiche where gruender = p_uid and aufgeloest is null order by gegruendet desc limit 1; $$;

-- Abwägung eines Ortes: Faktoren mit Punkten, Summe, Schwelle 25
create or replace function reich_abwaegung(p_reich text, p_ort text, p_uid uuid) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare o welt_orte; r welt_reiche; f jsonb := '[]'; d numeric; n int; m numeric; mm numeric; dist numeric; sitz text; e reich_einladung; summe numeric := 0; x record;
begin
  select * into o from welt_orte where id = p_ort; select * into r from welt_reiche where id = p_reich;
  sitz := coalesce(r.sitz, heim_ort(p_uid));
  -- Beziehung zum Sitz des Reichs
  d := round(greatest(-30, least(30, dipl_punkte(sitz, p_ort) * 0.6)));
  f := f || jsonb_build_object('text', 'Beziehung zu ' || ort_name(sitz) || ' (' || dipl_name(dipl_stufe(dipl_punkte(sitz, p_ort)), false) || ')', 'pp', d);
  -- Handel mit Orten des Reichs
  n := (select count(*) from handelsabkommen h where h.status = 'aktiv' and ((h.a_ort = p_ort and h.b_ort in (select id from welt_orte where reich = p_reich)) or (h.b_ort = p_ort and h.a_ort in (select id from welt_orte where reich = p_reich))));
  if n > 0 then f := f || jsonb_build_object('text', n || case when n = 1 then ' Handelsabkommen' else ' Handelsabkommen' end || ' mit deinem Reich', 'pp', least(24, n * 12));
  else f := f || jsonb_build_object('text', 'Noch kein Handel mit deinem Reich', 'pp', 0); end if;
  -- Schutz: Macht des Reichs gegenüber dem bisherigen
  m := reich_macht(p_reich);
  if o.reich = 'frei' then f := f || jsonb_build_object('text', 'Schutz durch ein Reich (Macht ' || round(m) || ')', 'pp', least(20, round(m / 30)));
  else mm := reich_macht(o.reich); f := f || jsonb_build_object('text', 'Schutz: dein Reich ' || case when m >= mm then 'stärker' else 'schwächer' end || ' als ' || (select name from welt_reiche where id = o.reich), 'pp', greatest(-15, least(15, round((m - mm) / 40)))); end if;
  -- Nähe zum nächsten Ort des Reichs
  dist := (select min(sqrt(power(w.x - o.x, 2) + power(w.y - o.y, 2))) from welt_orte w where w.reich = p_reich and w.id <> o.id);
  f := f || jsonb_build_object('text', case when dist is null then 'Kein Ort deines Reichs in der Nähe' when dist <= 500 then 'Nah an deinem Reich' when dist <= 900 then 'Nicht weit von deinem Reich' when dist <= 1400 then 'Ein Stück entfernt' else 'Weit weg von deinem Reich' end,
    'pp', case when dist is null then -10 when dist <= 500 then 10 when dist <= 900 then 5 when dist <= 1400 then 0 else -10 end);
  -- Politik: Freunde und Feinde des Reichs
  for x in select case when b.a = p_reich then b.b else b.a end other, b.art from reich_beziehungen b where b.aktiv and p_reich in (b.a, b.b) loop
    f := f || jsonb_build_object('text', case when x.art = 'buendnis' then 'Befreundet mit ' else 'Verfeindet mit ' end || coalesce((select name from welt_reiche where id = x.other), x.other), 'pp', case when x.art = 'buendnis' then 4 else -4 end);
  end loop;
  -- Treue zum bisherigen Herrn
  if o.reich <> 'frei' and o.reich <> p_reich then
    f := f || jsonb_build_object('text', 'Treue zu ' || (select name from welt_reiche where id = o.reich) || case when reich_bez(o.reich, p_reich, 'buendnis') then ' (ein Freund deines Reichs)' else '' end, 'pp', case when reich_bez(o.reich, p_reich, 'buendnis') then -30 else -35 end);
  end if;
  if o.herr is not null and o.herr <> p_uid then f := f || jsonb_build_object('text', 'Hat schon einen Lehnsherrn', 'pp', -20); end if;
  -- Überzeugung durch Gesandte, Besuche und Aufträge
  select * into e from reich_einladung where reich = p_reich and ort = p_ort and status in ('werben', 'bedenkzeit');
  f := f || jsonb_build_object('text', 'Überzeugung (Gesandte, Besuche, Aufträge)', 'pp', least(40, round(coalesce(e.ueberzeugung, 0))));
  select coalesce(sum((v->>'pp')::numeric), 0) into summe from jsonb_array_elements(f) v;
  return jsonb_build_object('faktoren', f, 'summe', summe, 'schwelle', 25,
    'aussicht', case when summe >= 40 then 'sehr gut' when summe >= 25 then 'gut' when summe >= 12 then 'knapp' else 'schlecht' end);
end $$;

create or replace function reich_einladung_log(p_id bigint, p_text text) returns void language sql security definer set search_path = public as $$
  update reich_einladung set log = log || jsonb_build_array(jsonb_build_object('at', now(), 'text', p_text)) where id = p_id; $$;

-- Infos für einen Ort (Karte, Diplomatie)
create or replace function reich_einladung_info(p_ort text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); mr text := reich_meins_gegruendet(uid); o welt_orte; e reich_einladung; grund text; ab jsonb;
begin
  select * into o from welt_orte where id = p_ort; if o.id is null then raise exception 'Unbekannter Ort'; end if;
  if mr is null then grund := 'Nur wer ein eigenes Reich gegründet hat und es anführt, kann Orte einladen.';
  elsif o.reich = mr then grund := o.name || ' gehört schon zu deinem Reich.';
  elsif o.art not in ('dorf', 'kloster') then grund := 'Städte und Burgen lassen sich nicht einladen – höchstens erobern.';
  elsif o.village_id is not null and exists (select 1 from dorf_amt where village_id = o.village_id and meister_player is not null and meister_player <> uid) then grund := null; -- Spielerdorf: dessen Dorfmeister entscheidet
  end if;
  select * into e from reich_einladung where reich = mr and ort = p_ort order by id desc limit 1;
  if mr is not null and grund is null then ab := reich_abwaegung(mr, p_ort, uid); end if;
  return json_build_object('ok', grund is null, 'grund', grund, 'ort', o.id, 'ort_name', o.name, 'reich', mr, 'reich_name', (select name from welt_reiche where id = mr),
    'jetzt_reich', (select name from welt_reiche where id = o.reich), 'spielerdorf', o.village_id is not null and exists (select 1 from dorf_amt where village_id = o.village_id and meister_player is not null and meister_player <> uid),
    'abwaegung', ab, 'hier', spieler_ort_jetzt(uid) = p_ort,
    'einladung', case when e.id is not null then json_build_object('id', e.id, 'status', e.status, 'ueberzeugung', round(e.ueberzeugung), 'antwort_ab', e.antwort_ab, 'nochmal_ab', e.nochmal_ab,
       'gesandt_heute', e.gesandt_tag = berlin_day(), 'besuch_heute', e.besuch_tag = berlin_day(), 'ergebnis', e.ergebnis, 'log', e.log) end,
    'auftraege', (select count(*) from quest_templates t where t.fundort = p_ort and not exists (select 1 from quest_runs q where q.player_id = uid and q.quest_id = t.id and q.status = 'fertig')));
end $$;

-- Kandidaten in der Nähe des eigenen Reichs
create or replace function reich_einladen_kandidaten() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); mr text := reich_meins_gegruendet(uid);
begin
  if mr is null then return '[]'::json; end if;
  return (select coalesce(json_agg(json_build_object('ort', k.id, 'name', k.name, 'reich', k.rn, 'dist', round(k.dist), 'aussicht', reich_abwaegung(mr, k.id, uid)->>'aussicht', 'summe', reich_abwaegung(mr, k.id, uid)->'summe',
      'status', (select e.status from reich_einladung e where e.reich = mr and e.ort = k.id order by e.id desc limit 1)) order by k.dist), '[]'::json)
    from (select o.id, o.name, (select name from welt_reiche where id = o.reich) rn,
            (select min(sqrt(power(w.x - o.x, 2) + power(w.y - o.y, 2))) from welt_orte w where w.reich = mr) dist
          from welt_orte o where o.reich <> mr and o.art in ('dorf', 'kloster') order by 4 limit 12) k);
end $$;

-- Werben: starten, Gesandten schicken, besuchen, fragen, aufgeben
create or replace function reich_werben(p_ort text, p_art text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); mr text := reich_meins_gegruendet(uid); info json; e reich_einladung; hv bigint := mein_dorf(uid); ev village_eco; txt text; o welt_orte; meister uuid;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  info := reich_einladung_info(p_ort); if not (info->>'ok')::boolean then raise exception '%', info->>'grund'; end if;
  select * into o from welt_orte where id = p_ort;
  select * into e from reich_einladung where reich = mr and ort = p_ort and status in ('werben', 'bedenkzeit');
  if p_art = 'start' then
    if e.id is not null then return json_build_object('ok', true, 'text', 'Du wirbst schon um ' || o.name || '.'); end if;
    if exists (select 1 from reich_einladung where reich = mr and ort = p_ort and nochmal_ab > now()) then
      raise exception '% hat gerade erst abgelehnt. Frag ab % wieder.', o.name, zeit_lesbar((select max(nochmal_ab) from reich_einladung where reich = mr and ort = p_ort)); end if;
    insert into reich_einladung (reich, ort, von, ueberzeugung) values (mr, p_ort, uid,
      coalesce((select round(ueberzeugung * 0.6) from reich_einladung where reich = mr and ort = p_ort order by id desc limit 1), 0)) returning * into e;
    perform reich_einladung_log(e.id, 'Du beginnst, um ' || o.name || ' zu werben.');
    return json_build_object('ok', true, 'text', 'Du wirbst jetzt um ' || o.name || '. Gesandte, Besuche und Aufträge dort überzeugen sie.');
  end if;
  if e.id is null then raise exception 'Du wirbst gerade nicht um %.', o.name; end if;
  if p_art = 'aufgeben' then
    update reich_einladung set status = 'abgebrochen' where id = e.id; perform reich_einladung_log(e.id, 'Du hast das Werben aufgegeben.');
    return json_build_object('ok', true, 'text', 'Du lässt die Sache ruhen.');
  end if;
  if e.status <> 'werben' then raise exception '% denkt gerade über deine Einladung nach.', o.name; end if;
  if p_art = 'gesandter' then
    if e.gesandt_tag = berlin_day() then raise exception 'Heute war schon ein Gesandter dort.'; end if;
    select * into ev from village_eco where village_id = hv;
    if coalesce((ev.res->>'waren')::numeric, 0) < 15 then raise exception 'Für Gastgeschenke braucht dein Dorf mindestens 15 Waren (10 gehen mit).'; end if;
    perform eco_add(hv, '{"waren": -10}'::jsonb);
    update reich_einladung set ueberzeugung = least(60, ueberzeugung + 5), gesandt_tag = berlin_day() where id = e.id;
    perform dipl_aendern(heim_ort(uid), p_ort, 2);
    txt := 'Ein Gesandter bringt Gastgeschenke nach ' || o.name || ' und erzählt von ' || (select name from welt_reiche where id = mr) || '. (+5 Überzeugung)';
    perform reich_einladung_log(e.id, txt); return json_build_object('ok', true, 'text', txt);
  end if;
  if p_art = 'besuch' then
    if spieler_ort_jetzt(uid) is distinct from p_ort then raise exception 'Dafür musst du selbst in % sein.', o.name; end if;
    if e.besuch_tag = berlin_day() then raise exception 'Du hast heute schon mit den Leuten dort gesprochen.'; end if;
    update reich_einladung set ueberzeugung = least(60, ueberzeugung + 4), besuch_tag = berlin_day() where id = e.id;
    txt := 'Du sitzt mit den Leuten von ' || o.name || ' zusammen und hörst dir ihre Sorgen an. (+4 Überzeugung)';
    perform reich_einladung_log(e.id, txt); return json_build_object('ok', true, 'text', txt);
  end if;
  if p_art = 'fragen' then
    meister := (select meister_player from dorf_amt where village_id = o.village_id and meister_player is not null and meister_player <> uid);
    update reich_einladung set status = 'bedenkzeit', antwort_ab = now() + case when meister is not null then interval '3 days' else interval '3 hours' end where id = e.id;
    if meister is not null then
      perform hinweis_neu(meister, 'entscheide', 'Einladung in ' || (select name from welt_reiche where id = mr),
        (select character_name from profiles where id = uid) || ' lädt euer Dorf ' || o.name || ' in sein Reich ein. Du entscheidest als Dorfmeister.', jsonb_build_object('reich_einladung', e.id));
      txt := 'Die Einladung ist bei der Dorfmeisterin oder dem Dorfmeister von ' || o.name || '. Sie haben drei Tage Zeit.';
    else
      txt := 'Der Rat von ' || o.name || ' berät sich. In etwa drei Stunden kommt die Antwort.';
    end if;
    perform reich_einladung_log(e.id, txt); return json_build_object('ok', true, 'text', txt);
  end if;
  raise exception 'Unbekannte Handlung.';
end $$;

create or replace function reich_einladung_beitritt(p_id bigint) returns void language plpgsql security definer set search_path = public as $$
declare e reich_einladung; o welt_orte; alt text; rn text;
begin
  select * into e from reich_einladung where id = p_id for update; select * into o from welt_orte where id = e.ort; alt := o.reich; rn := (select name from welt_reiche where id = e.reich);
  update welt_orte set reich = e.reich where id = e.ort;
  update reich_einladung set status = 'beigetreten' where id = e.id;
  perform reich_einladung_log(e.id, o.name || ' ist deinem Reich beigetreten.');
  perform hinweis_neu(e.von, 'info', o.name || ' tritt ' || rn || ' bei', o.name || ' gehört jetzt zu deinem Reich. Streit verfliegt schneller, und bei Angriffen hilft man sich.', jsonb_build_object('reich_einladung', e.id, 'beigetreten', true));
  perform welt_tat_neu('reich', e.ort, o.name || ' tritt ' || rn || ' bei', o.name || ' hat sich ' || rn || ' angeschlossen' || case when alt <> 'frei' then ' und ' || coalesce((select name from welt_reiche where id = alt), 'seinem alten Herrn') || ' den Rücken gekehrt' else '' end || '.', null, 2, e.von, jsonb_build_object('reich', e.reich));
  if alt not in ('frei', e.reich) and mein_dorf(e.von) is not null then perform herrscher_gunst_add(mein_dorf(e.von), alt, -15); end if;
end $$;

-- Antwort eines Spieler-Dorfmeisters
create or replace function reich_einladung_antwort(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); e reich_einladung; o welt_orte;
begin
  select * into e from reich_einladung where id = p_id; select * into o from welt_orte where id = e.ort;
  if e.id is null or e.status <> 'bedenkzeit' then raise exception 'Diese Einladung ist nicht mehr offen.'; end if;
  if not exists (select 1 from dorf_amt where village_id = o.village_id and meister_player = uid) then raise exception 'Nur der Dorfmeister von % entscheidet das.', o.name; end if;
  if p_ja then perform reich_einladung_beitritt(e.id); return json_build_object('ok', true, 'text', o.name || ' gehört jetzt zu ' || (select name from welt_reiche where id = e.reich) || '.'); end if;
  update reich_einladung set status = 'abgelehnt', nochmal_ab = now() + interval '2 days', ergebnis = jsonb_build_object('spieler', true) where id = e.id;
  perform reich_einladung_log(e.id, 'Der Dorfmeister von ' || o.name || ' hat abgelehnt.');
  perform hinweis_neu(e.von, 'info', o.name || ' lehnt ab', 'Der Dorfmeister von ' || o.name || ' will nicht in dein Reich. Frag frühestens in zwei Tagen wieder.', jsonb_build_object('reich_einladung', e.id));
  return json_build_object('ok', true, 'text', 'Du hast abgelehnt.');
end $$;

-- Alle 15 Minuten: Räte entscheiden
create or replace function reich_einladung_tick() returns integer language plpgsql security definer set search_path = public as $$
declare e reich_einladung; ab jsonb; wurf numeric; n int := 0; o welt_orte; spieler boolean;
begin
  for e in select * from reich_einladung where status = 'bedenkzeit' and antwort_ab <= now() for update skip locked loop
    select * into o from welt_orte where id = e.ort;
    spieler := exists (select 1 from dorf_amt where village_id = o.village_id and meister_player is not null and meister_player <> e.von);
    if spieler then -- Dorfmeister hat nicht geantwortet
      update reich_einladung set status = 'abgelehnt', nochmal_ab = now() + interval '1 day', ergebnis = jsonb_build_object('keine_antwort', true) where id = e.id;
      perform hinweis_neu(e.von, 'info', 'Keine Antwort aus ' || o.name, 'Der Dorfmeister von ' || o.name || ' hat nicht geantwortet. Du kannst morgen wieder fragen.', jsonb_build_object('reich_einladung', e.id));
      continue;
    end if;
    ab := reich_abwaegung(e.reich, e.ort, e.von); wurf := round((random() * 16 - 8)::numeric, 1);
    if (ab->>'summe')::numeric + wurf >= 25 then
      update reich_einladung set ergebnis = jsonb_build_object('summe', ab->'summe', 'wurf', wurf) where id = e.id;
      perform reich_einladung_beitritt(e.id);
    else
      update reich_einladung set status = 'abgelehnt', nochmal_ab = now() + interval '2 days', ergebnis = jsonb_build_object('summe', ab->'summe', 'wurf', wurf) where id = e.id;
      perform reich_einladung_log(e.id, 'Der Rat von ' || o.name || ' hat abgelehnt (' || (ab->>'summe') || ' von 25 nötigen Punkten).');
      perform hinweis_neu(e.von, 'info', o.name || ' lehnt ab', 'Der Rat von ' || o.name || ' bleibt lieber für sich. Es fehlte an Überzeugung – mehr Handel, Gesandte oder Aufträge dort helfen. Frag frühestens in zwei Tagen wieder; ein Teil deiner Überzeugung bleibt.', jsonb_build_object('reich_einladung', e.id));
    end if;
    n := n + 1;
  end loop;
  return n;
end $$;

do $c$ begin
  if not exists (select 1 from cron.job where jobname = 'mossheart-reich-einladung') then
    perform cron.schedule('mossheart-reich-einladung', '*/15 * * * *', 'select public.reich_einladung_tick()');
  end if;
end $c$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.trg_quest_ansehen()'::regprocedure);
  if position($n0$    update reich_einladung set ueberzeugung = least(60, ueberzeugung + 8), log = log || jsonb_build_array(jsonb_build_object('at', now(), 'text', 'Auftrag „' || coalesce(t.titel, '…') || '“ erledigt (+8 Überzeugung).'))
      where von = new.player_id and status = 'werben' and ort in (t.fundort, new.flags->>'start_ort');
    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter
$n0$ in d) = 0 then
    if position($o0$    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter
$o0$ in d) = 0 then raise exception 'Patch trg_quest_ansehen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter
$o0$, $n0$    update reich_einladung set ueberzeugung = least(60, ueberzeugung + 8), log = log || jsonb_build_array(jsonb_build_object('at', now(), 'text', 'Auftrag „' || coalesce(t.titel, '…') || '“ erledigt (+8 Überzeugung).'))
      where von = new.player_id and status = 'werben' and ort in (t.fundort, new.flags->>'start_ort');
    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter
$n0$);
  end if;
  execute d;
end $p$;
