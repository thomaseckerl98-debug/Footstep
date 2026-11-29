-- 059: Reiche (erzeugt von tools/m059.py)

alter table public.welt_reiche add column if not exists sitz text references public.welt_orte(id);
alter table public.welt_reiche add column if not exists aufgeloest timestamptz;
alter table public.welt_reiche add column if not exists gegruendet timestamptz not null default now();
alter table public.welt_reiche add column if not exists herkunft text not null default 'alt';   -- alt | spieler | abtruennig
alter table public.welt_reiche add column if not exists gruender uuid references public.profiles(id) on delete set null;

-- Beziehungen zwischen Reichen (welt_beziehungen kennt nur Orte)
create table if not exists public.reich_beziehungen (
  id bigserial primary key, a text not null references public.welt_reiche(id), b text not null references public.welt_reiche(id),
  art text not null check (art in ('buendnis', 'rivalitaet')), grund text, gegen text references public.welt_reiche(id),
  aktiv boolean not null default true, seit timestamptz not null default now(), ende timestamptz, check (a < b)
);
create unique index if not exists reich_bez_aktiv on public.reich_beziehungen (a, b, art) where aktiv;
alter table public.reich_beziehungen enable row level security;
drop policy if exists reich_bez_lesen on public.reich_beziehungen;
create policy reich_bez_lesen on public.reich_beziehungen for select to authenticated using (true);

-- Sitz eines Reichs: Großstadt > Stadt > Burg > Dorf, dann die größte
create or replace function public.reich_sitz_finden(p_reich text) returns text language sql stable security definer set search_path = public as $$
  select id from welt_orte where reich = p_reich and art <> 'sonder'
   order by case art when 'grossstadt' then 0 when 'stadt' then 1 when 'burg' then 2 when 'kloster' then 4 else 3 end, einwohner desc, id limit 1;
$$;
update public.welt_reiche set sitz = reich_sitz_finden(id) where sitz is null and id <> 'frei';

-- Startbeziehungen der Reiche aus den alten Rivalitäten und Bündnissen ihrer Orte
insert into public.reich_beziehungen (a, b, art, grund)
select distinct least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), w.art, 'alte ' || case w.art when 'buendnis' then 'Freundschaft' else 'Feindschaft' end
  from welt_beziehungen w join welt_orte oa on oa.id = w.a join welt_orte ob on ob.id = w.b
 where oa.reich <> ob.reich and oa.reich <> 'frei' and ob.reich <> 'frei' and w.art in ('buendnis', 'rivalitaet')
on conflict do nothing;

create or replace function public.reich_bez(p_a text, p_b text, p_art text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from reich_beziehungen where aktiv and art = p_art and a = least(p_a, p_b) and b = greatest(p_a, p_b));
$$;
create or replace function public.reich_von(p_uid uuid) returns text language sql stable security definer set search_path = public as $$
  select reich from welt_orte where id = heim_ort(p_uid);
$$;
-- Macht eines Reichs: Einwohner + Gewicht je Ort
create or replace function public.reich_macht(p_reich text) returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(sum(einwohner + 30), 0) from welt_orte where reich = p_reich and art <> 'sonder';
$$;

-- Neue Farbe für ein neues Reich
create or replace function public.reich_farbe_frei() returns text language sql stable security definer set search_path = public as $$
  select f from unnest(array['#a84a8a', '#c86a3a', '#6a5aa8', '#4a8a4a', '#3a7a8a', '#9a3a3a', '#a8a83a', '#8a6a3a', '#5a8ac8', '#c84a6a']) f
   where f not in (select coalesce(farbe, '') from welt_reiche where aufgeloest is null) limit 1;
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dipl_start(text,text)'::regprocedure);
  if position($n0$if x.reich is not null and x.reich = y.reich and x.reich <> 'frei' then s := s + 2.5; elsif x.reich = y.reich then s := s + 0.5; else s := s - 1; end if;
  if reich_bez(x.reich, y.reich, 'buendnis') then s := s + 1; end if;
  if reich_bez(x.reich, y.reich, 'rivalitaet') then s := s - 1.5; end if;$n0$ in d) = 0 then
    if position($o0$if x.reich is not null and x.reich = y.reich then s := s + 1.5; else s := s - 1; end if;$o0$ in d) = 0 then raise exception 'Patch dipl_start(text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if x.reich is not null and x.reich = y.reich then s := s + 1.5; else s := s - 1; end if;$o0$, $n0$if x.reich is not null and x.reich = y.reich and x.reich <> 'frei' then s := s + 2.5; elsif x.reich = y.reich then s := s + 0.5; else s := s - 1; end if;
  if reich_bez(x.reich, y.reich, 'buendnis') then s := s + 1; end if;
  if reich_bez(x.reich, y.reich, 'rivalitaet') then s := s - 1.5; end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dipl_aendern(text,text,numeric)'::regprocedure);
  if position($n0$  -- Im selben Reich verfliegt Streit schneller und Freundschaft wächst leichter
  if exists (select 1 from welt_orte x join welt_orte y on y.id = p_b where x.id = p_a and x.reich = y.reich and x.reich <> 'frei') then p_delta := p_delta * case when p_delta < 0 then 0.6 else 1.25 end; end if;
  cur := dipl_punkte(p_a, p_b);
  neu :=$n0$ in d) = 0 then
    if position($o0$  cur := dipl_punkte(p_a, p_b);
  neu :=$o0$ in d) = 0 then raise exception 'Patch dipl_aendern(text,text,numeric): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  cur := dipl_punkte(p_a, p_b);
  neu :=$o0$, $n0$  -- Im selben Reich verfliegt Streit schneller und Freundschaft wächst leichter
  if exists (select 1 from welt_orte x join welt_orte y on y.id = p_b where x.id = p_a and x.reich = y.reich and x.reich <> 'frei') then p_delta := p_delta * case when p_delta < 0 then 0.6 else 1.25 end; end if;
  cur := dipl_punkte(p_a, p_b);
  neu :=$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufgaben_pruefen()'::regprocedure);
  if position($n0$               and (dipl_stufe(dipl_punkte(coalesce(case when a.seite = 'V' then s.v_ort else s.a_ort end, heim_ort(a.player_id)), o.id)) >= 4
                    or (o.reich <> 'frei' and o.reich = (select reich from welt_orte where id = coalesce(case when a.seite = 'V' then s.v_ort else s.a_ort end, heim_ort(a.player_id)))
                        and dipl_stufe(dipl_punkte(coalesce(case when a.seite = 'V' then s.v_ort else s.a_ort end, heim_ort(a.player_id)), o.id)) >= 1)) loop
        -- Orte desselben Reichs kommen eher
        if random() < (case when o.reich = (select reich from welt_orte where id = coalesce((case when a.seite = 'V' then s.v_ort else s.a_ort end), heim_ort(a.player_id))) and o.reich <> 'frei' then 0.75 else 0.55 end) then$n0$ in d) = 0 then
    if position($o0$               and dipl_stufe(dipl_punkte(coalesce(case when a.seite = 'V' then s.v_ort else s.a_ort end, heim_ort(a.player_id)), o.id)) >= 4 loop
        if random() < 0.55 then$o0$ in d) = 0 then raise exception 'Patch sch_aufgaben_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$               and dipl_stufe(dipl_punkte(coalesce(case when a.seite = 'V' then s.v_ort else s.a_ort end, heim_ort(a.player_id)), o.id)) >= 4 loop
        if random() < 0.55 then$o0$, $n0$               and (dipl_stufe(dipl_punkte(coalesce(case when a.seite = 'V' then s.v_ort else s.a_ort end, heim_ort(a.player_id)), o.id)) >= 4
                    or (o.reich <> 'frei' and o.reich = (select reich from welt_orte where id = coalesce(case when a.seite = 'V' then s.v_ort else s.a_ort end, heim_ort(a.player_id)))
                        and dipl_stufe(dipl_punkte(coalesce(case when a.seite = 'V' then s.v_ort else s.a_ort end, heim_ort(a.player_id)), o.id)) >= 1)) loop
        -- Orte desselben Reichs kommen eher
        if random() < (case when o.reich = (select reich from welt_orte where id = coalesce((case when a.seite = 'V' then s.v_ort else s.a_ort end), heim_ort(a.player_id))) and o.reich <> 'frei' then 0.75 else 0.55 end) then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_pruefen()'::regprocedure);
  if position($n0$from welt_reiche w where w.id <> 'frei' and w.aufgeloest is null order by random() limit 1) x;$n0$ in d) = 0 then
    if position($o0$from welt_reiche w where w.id <> 'frei' order by random() limit 1) x;$o0$ in d) = 0 then raise exception 'Patch gilde_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from welt_reiche w where w.id <> 'frei' order by random() limit 1) x;$o0$, $n0$from welt_reiche w where w.id <> 'frei' and w.aufgeloest is null order by random() limit 1) x;$n0$);
  end if;
  execute d;
end $p$;


-- ───────── Ganze Reiche übernehmen ─────────
-- Kontrolle: Orte eines Reichs, über die ein Spieler herrscht. „wir“ = alle Spieler, deren Heimatdorf im selben Reich liegt.
create or replace function public.reich_kontrolle(p_reich text, p_uid uuid, p_wir boolean) returns json language plpgsql stable security definer set search_path = public as $$
declare meins text := reich_von(p_uid); w welt_reiche; ges int; hab int; sitz_ok boolean;
begin
  select * into w from welt_reiche where id = p_reich;
  select count(*) into ges from welt_orte where reich = p_reich and art <> 'sonder';
  select count(*) into hab from welt_orte o where o.reich = p_reich and o.art <> 'sonder' and o.herr is not null
     and (o.herr = p_uid or (p_wir and meins <> 'frei' and reich_von(o.herr) = meins));
  select o.herr is not null and (o.herr = p_uid or (p_wir and meins <> 'frei' and reich_von(o.herr) = meins)) into sitz_ok from welt_orte o where o.id = w.sitz;
  return json_build_object('gesamt', ges, 'gehalten', hab, 'sitz', coalesce(sitz_ok, false), 'ok', coalesce(sitz_ok, false) and ges > 0 and hab * 2 > ges);
end $$;

create or replace function public.reiche_status() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); meins text := reich_von(uid);
begin
  return json_build_object('mein_reich', meins, 'mein_name', (select name from welt_reiche where id = meins),
    'reiche', (select coalesce(json_agg(json_build_object('id', w.id, 'name', w.name, 'kurz', w.kurz, 'herrscher', w.herrscher, 'farbe', w.farbe, 'herkunft', w.herkunft, 'gegruendet', w.gegruendet,
        'sitz', w.sitz, 'sitz_name', ort_name(w.sitz), 'orte', (select count(*) from welt_orte where reich = w.id and art <> 'sonder'),
        'spielerdoerfer', (select count(*) from welt_orte where reich = w.id and village_id is not null),
        'macht', reich_macht(w.id), 'mein', w.id = meins,
        'buendnis', reich_bez(w.id, meins, 'buendnis'), 'rivalitaet', reich_bez(w.id, meins, 'rivalitaet'),
        'bund_gegen', (select string_agg(distinct (select name from welt_reiche where id = rb.gegen), ', ') from reich_beziehungen rb where rb.aktiv and rb.gegen is not null and w.id in (rb.a, rb.b)),
        'wir', case when w.id <> meins and meins <> 'frei' then reich_kontrolle(w.id, uid, true) end,
        'ich', case when w.id <> meins then reich_kontrolle(w.id, uid, false) end) order by reich_macht(w.id) desc), '[]'::json)
      from welt_reiche w where w.aufgeloest is null and w.id <> 'frei' and exists (select 1 from welt_orte where reich = w.id)),
    'farbe_frei', reich_farbe_frei());
end $$;

-- p_modus: 'eingliedern' (ins eigene Reich, gemeinsam mit den Mitspielern des Reichs) oder 'gruenden' (eigenes Reich, nur wer selbst die Mehrheit hält)
create or replace function public.reich_uebernehmen(p_reich text, p_modus text, p_name text, p_heim boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); meins text := reich_von(uid); w welt_reiche; k json; nm text; v_neu text; ziel text; txt text; n int; fb text;
begin
  select * into w from welt_reiche where id = p_reich and aufgeloest is null for update;
  if w.id is null or w.id = 'frei' then raise exception 'Dieses Reich gibt es nicht (mehr).'; end if;
  if w.id = meins then raise exception 'Das ist dein eigenes Reich.'; end if;
  select character_name into nm from profiles where id = uid;
  if p_modus = 'eingliedern' then
    if meins is null or meins = 'frei' then raise exception 'Dein Dorf gehört zu keinem Reich – du kannst nur ein eigenes ausrufen.'; end if;
    k := reich_kontrolle(w.id, uid, true);
    if not (k->>'ok')::boolean then raise exception 'Dazu müsst ihr den Sitz (%) und mehr als die Hälfte der Orte halten (% von %).', ort_name(w.sitz), k->>'gehalten', k->>'gesamt'; end if;
    ziel := meins;
    txt := 'Das Reich „' || w.name || '“ ist nicht mehr. Seine Orte gehören fortan zu ' || (select name from welt_reiche where id = meins) || ' – ' || nm || ' und die Seinen haben es vollbracht.';
  elsif p_modus = 'gruenden' then
    k := reich_kontrolle(w.id, uid, false);
    if not (k->>'ok')::boolean then raise exception 'Ein eigenes Reich kann nur ausrufen, wer selbst den Sitz (%) und mehr als die Hälfte der Orte hält (% von %).', ort_name(w.sitz), k->>'gehalten', k->>'gesamt'; end if;
    p_name := btrim(coalesce(p_name, ''));
    if length(p_name) < 3 or length(p_name) > 40 then raise exception 'Der Name des Reichs braucht 3 bis 40 Zeichen.'; end if;
    if exists (select 1 from welt_reiche where lower(name) = lower(p_name) and aufgeloest is null) then raise exception 'So heißt schon ein Reich.'; end if;
    v_neu := 'r_' || substr(md5(random()::text || clock_timestamp()::text), 1, 8); fb := coalesce(reich_farbe_frei(), '#a84a8a');
    insert into welt_reiche (id, name, kurz, herrscher, farbe, wappen, sitz, herkunft, gruender)
      values (v_neu, p_name, split_part(regexp_replace(p_name, '^(Königreich|Reich|Grafschaft|Mark|Bund|Herzogtum|Fürstentum)\s+', '', 'i'), ' ', 1), nm, fb, null, w.sitz, 'spieler', uid);
    ziel := v_neu;
    txt := nm || ' ruft ein neues Reich aus: ' || p_name || '. Das Reich „' || w.name || '“ ist nicht mehr; seine Orte schwören dem neuen Herrscher die Treue.';
  else raise exception 'Ungültige Wahl.'; end if;
  update welt_orte set reich = ziel where reich = w.id;
  get diagnostics n = row_count;
  if p_modus = 'gruenden' and p_heim then update welt_orte set reich = ziel where id = heim_ort(uid); end if;
  update welt_reiche set aufgeloest = now() where id = w.id;
  update reich_beziehungen set aktiv = false, ende = now() where aktiv and w.id in (a, b);
  if p_modus = 'gruenden' then
    -- Der alte Groll geht auf das neue Reich über
    insert into reich_beziehungen (a, b, art, grund) select least(v_neu, x.id), greatest(v_neu, x.id), 'rivalitaet', 'Erbe des alten Reichs' from welt_reiche x
      where x.aufgeloest is null and x.id not in ('frei', v_neu) and exists (select 1 from reich_beziehungen r where r.art = 'rivalitaet' and r.ende = now() and w.id in (r.a, r.b) and x.id in (r.a, r.b)) on conflict do nothing;
  end if;
  insert into welt_herrscher_hist (reich, alt, neu, grund, player_id) values (w.id, w.herrscher, nm, txt, uid);
  perform welt_ereignis(w.sitz, 'aufstieg', txt, interval '3 days');
  perform welt_tat_neu('reich', w.sitz, case when p_modus = 'gruenden' then 'Ein neues Reich: ' || p_name else w.name || ' fällt an ' || (select name from welt_reiche where id = meins) end, txt,
                       'Man sagt, ' || w.name || ' habe keinen Herrscher mehr.', 3, uid, jsonb_build_object('reich', ziel, 'alt', w.id));
  perform ansehen_add(uid, 25, txt);
  return json_build_object('ok', true, 'reich', ziel, 'orte', n, 'text', txt);
end $$;

-- ───────── Gleichgewicht: Aufstände und Bündnisse gegen den Stärksten (stündlich) ─────────
create or replace function public.reiche_tick() returns void language plpgsql security definer set search_path = public as $$
declare r record; kern record; s record; v_neu text; nm text; txt text; zweit numeric; m1 text; m2 text; folger text; ids text[];
begin
  -- 1) Aufstand: Je mehr KI-Orte ein Reich hat, desto eher spaltet sich ein ferner Teil ab. Nie Spielerdörfer, nie Orte unter Spielerherrschaft.
  if not exists (select 1 from welt_reiche where herkunft = 'abtruennig' and gegruendet > now() - interval '14 days') then
    for r in select w.id, w.name, w.sitz, (select count(*) from welt_orte o where o.reich = w.id and o.art <> 'sonder' and o.village_id is null and o.herr is null) n
               from welt_reiche w where w.aufgeloest is null and w.id <> 'frei' loop
      continue when r.n < 8 or random() >= 0.0015 * (r.n - 7);
      select o.* into kern from welt_orte o, welt_orte z where z.id = r.sitz and o.reich = r.id and o.id <> r.sitz and o.art in ('stadt', 'burg', 'dorf') and o.village_id is null and o.herr is null
        order by sqrt(power(o.x - z.x, 2) + power(o.y - z.y, 2)) * (0.6 + random() * 0.8) desc limit 1;
      continue when kern.id is null;
      v_neu := 'r_' || substr(md5(random()::text || clock_timestamp()::text), 1, 8);
      nm := case kern.art when 'stadt' then 'Freistadt ' || kern.name when 'burg' then 'Herrschaft ' || kern.name else 'Bund von ' || kern.name end;
      insert into welt_reiche (id, name, kurz, herrscher, farbe, sitz, herkunft)
        values (v_neu, nm, kern.name, (array['Der Rat von ', 'Vogt Ulrich von ', 'Die Ältesten von ', 'Hauptmann Gerold von '])[1 + floor(random() * 4)::int] || kern.name, coalesce(reich_farbe_frei(), '#c86a3a'), kern.id, 'abtruennig');
      update welt_orte set reich = v_neu where id = kern.id;
      -- Nachbarn schließen sich an (höchstens zwei, nahe am Kern, nicht der Sitz)
      select array_agg(f.id), string_agg(f.name, ' und ') into ids, folger from (select o.id, o.name from welt_orte o where o.reich = r.id and o.id <> r.sitz and o.art in ('dorf', 'burg') and o.village_id is null and o.herr is null
          and sqrt(power(o.x - kern.x, 2) + power(o.y - kern.y, 2)) < 450 order by random() limit 2) f;
      if ids is not null then update welt_orte set reich = v_neu where id = any(ids); end if;
      insert into reich_beziehungen (a, b, art, grund) values (least(v_neu, r.id), greatest(v_neu, r.id), 'rivalitaet', 'Abspaltung') on conflict do nothing;
      insert into welt_beziehungen (a, b, art, grund) values (kern.id, r.sitz, 'rivalitaet', 'Abspaltung von ' || r.name) on conflict do nothing;
      txt := kern.name || ' sagt sich von ' || r.name || ' los' || coalesce(', mit ihm ' || folger, '') || '. Man will keinem fernen Herrn mehr zahlen. So entsteht die ' || nm || '.';
      perform welt_ereignis(kern.id, 'aufstieg', txt, interval '3 days');
      perform welt_tat_neu('aufstand', kern.id, 'Aufstand: ' || nm, txt, 'In ' || kern.name || ' wird gegen ' || r.name || ' gemurrt.', 3, null, jsonb_build_object('reich', v_neu, 'von', r.id));
      exit;
    end loop;
  end if;
  -- 2) Bündnis gegen den Stärksten: wenn ein Reich viel mächtiger ist als das zweite (Spielerreiche entscheiden selbst, sie werden nicht hineingezogen)
  select id, reich_macht(id) m into s from welt_reiche where aufgeloest is null and id <> 'frei' and exists (select 1 from welt_orte where reich = welt_reiche.id) order by reich_macht(id) desc limit 1;
  select reich_macht(id) into zweit from welt_reiche where aufgeloest is null and id not in ('frei', s.id) order by reich_macht(id) desc limit 1;
  -- Bestehende Bünde lösen sich, wenn der Stärkste nicht mehr übermächtig ist
  update reich_beziehungen set aktiv = false, ende = now() where aktiv and gegen is not null and (gegen <> s.id or s.m < coalesce(zweit, 0) * 1.3);
  if s.id is not null and s.m > coalesce(zweit, 0) * 1.6 and not exists (select 1 from reich_beziehungen where aktiv and gegen = s.id) and random() < 0.01 then
    select x.id into m1 from welt_reiche x where x.aufgeloest is null and x.herkunft <> 'spieler' and x.id not in ('frei', s.id) and not reich_bez(x.id, s.id, 'buendnis') and exists (select 1 from welt_orte where reich = x.id)
      order by reich_macht(x.id) desc limit 1;
    select x.id into m2 from welt_reiche x where x.aufgeloest is null and x.herkunft <> 'spieler' and x.id not in ('frei', s.id, coalesce(m1, '')) and not reich_bez(x.id, s.id, 'buendnis') and not reich_bez(x.id, m1, 'rivalitaet') and exists (select 1 from welt_orte where reich = x.id)
      order by reich_macht(x.id) desc limit 1;
    if m1 is not null and m2 is not null then
      insert into reich_beziehungen (a, b, art, grund, gegen) values (least(m1, m2), greatest(m1, m2), 'buendnis', 'Bund gegen ' || (select name from welt_reiche where id = s.id), s.id) on conflict do nothing;
      insert into reich_beziehungen (a, b, art, grund) values (least(m1, s.id), greatest(m1, s.id), 'rivalitaet', 'Furcht vor der Übermacht'), (least(m2, s.id), greatest(m2, s.id), 'rivalitaet', 'Furcht vor der Übermacht') on conflict do nothing;
      -- Damit die KI-Kriege das aufgreifen: Feindschaft zwischen den Sitzen
      insert into welt_beziehungen (a, b, art, grund) select (select sitz from welt_reiche where id = s.id), x.sitz, 'rivalitaet', 'Bund gegen die Übermacht' from welt_reiche x where x.id in (m1, m2) and x.sitz is not null on conflict do nothing;
      txt := (select name from welt_reiche where id = m1) || ' und ' || (select name from welt_reiche where id = m2) || ' schließen einen Bund – gegen die wachsende Macht von ' || (select name from welt_reiche where id = s.id) || '.';
      perform welt_ereignis((select sitz from welt_reiche where id = m1), 'abkommen', txt, interval '2 days', (select sitz from welt_reiche where id = m2));
      perform welt_tat_neu('buendnis', (select sitz from welt_reiche where id = m1), 'Bund gegen ' || (select name from welt_reiche where id = s.id), txt, 'Boten reiten zwischen ' || (select name from welt_reiche where id = m1) || ' und ' || (select name from welt_reiche where id = m2) || '.', 3, null, jsonb_build_object('gegen', s.id));
    end if;
  end if;
  -- 3) Reiche ohne Orte gehen unter; ein neuer Sitz, wenn der alte verloren ist
  update welt_reiche w set aufgeloest = now() where aufgeloest is null and id <> 'frei' and not exists (select 1 from welt_orte where reich = w.id);
  update welt_reiche w set sitz = reich_sitz_finden(w.id) where aufgeloest is null and id <> 'frei' and (sitz is null or not exists (select 1 from welt_orte where id = w.sitz and reich = w.id));
end $$;

revoke execute on function public.reich_sitz_finden(text), public.reich_bez(text, text, text), public.reich_von(uuid), public.reich_macht(text), public.reich_farbe_frei(), public.reich_kontrolle(text, uuid, boolean), public.reiche_tick() from public, anon, authenticated;
grant execute on function public.reiche_status(), public.reich_uebernehmen(text, text, text, boolean) to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$  perform kriege_pruefen();
  perform reiche_tick();
$n0$ in d) = 0 then
    if position($o0$  perform kriege_pruefen();
$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  perform kriege_pruefen();
$o0$, $n0$  perform kriege_pruefen();
  perform reiche_tick();
$n0$);
  end if;
  execute d;
end $p$;
