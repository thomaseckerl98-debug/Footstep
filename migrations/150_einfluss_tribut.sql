
alter table public.welt_reiche add column if not exists einfluss int;

-- Gewicht der Orte → Stufe
create or replace function public.einfluss_punkte(p_reich text) returns int language sql stable security definer set search_path = public as $$
  select coalesce(sum(case art when 'grossstadt' then 6 when 'stadt' then 4 when 'burg' then 3 when 'sonder' then 1 else 2 end + case when village_id is not null then 1 else 0 end), 0)::int
    from welt_orte where reich = p_reich and p_reich <> 'frei' $$;
create or replace function public.einfluss_stufe(p_reich text) returns int language sql stable security definer set search_path = public as $$
  select case when p >= 32 then 3 when p >= 20 then 2 when p >= 12 then 1 else 0 end from (select einfluss_punkte(p_reich) p) x $$;
create or replace function public.einfluss_name(s int) returns text language sql immutable as $$
  select (array['Bund', 'Herrschaft', 'Fürstentum', 'Königreich'])[least(3, greatest(0, s)) + 1] $$;
create or replace function public.reich_einfluss(p_reich text) returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object('punkte', p, 'stufe', s, 'name', einfluss_name(s),
    'naechste', case s when 0 then 12 when 1 then 20 when 2 then 32 end, 'naechste_name', case when s < 3 then einfluss_name(s + 1) end,
    'vorteile', jsonb_build_object('abgaben', 25 * s, 'kampf', 2 * s, 'beitritt', 3 * s))
  from (select einfluss_punkte(p_reich) p, einfluss_stufe(p_reich) s) x $$;

-- Was ein Ort als Abgabe schickt – nach Art des Orts
create or replace function public.reich_abgabe2(o public.welt_orte) returns jsonb language sql stable set search_path = public as $$
  select case
    when o.art = 'sonder' then case when o.spezial && array['steinbruch', 'holz', 'harz', 'kohle', 'torf', 'salz', 'salzgarten', 'silber', 'wolle', 'pelz', 'markt', 'heiler']
                                    then (select jsonb_object_agg(key, greatest(1, round(value::numeric / 2))) from jsonb_each_text(reich_abgabe_von(o)))
                                    else jsonb_build_object('waren', 1) end
    when o.art = 'grossstadt' then (select jsonb_object_agg(key, value::numeric * 2) from jsonb_each_text(reich_abgabe_von(o))) || jsonb_build_object('waren', 3)
    when o.art = 'stadt' then (select jsonb_object_agg(key, round(value::numeric * 1.5)) from jsonb_each_text(reich_abgabe_von(o))) || jsonb_build_object('waren', 2)
    when o.art = 'burg' then jsonb_build_object('stein', 3, 'nahrung', 2)
    else reich_abgabe_von(o) end $$;

-- Friedensbitten mit Tribut
create table if not exists public.friedensbitten (
  id bigserial primary key,
  krieg_id bigint references public.welt_kriege(id),
  von_reich text not null references public.welt_reiche(id),
  an_reich text not null references public.welt_reiche(id),
  an_uid uuid references public.profiles(id) on delete set null,
  tribut jsonb not null,
  text text,
  status text not null default 'offen' check (status in ('offen', 'abgelehnt', 'verfallen', 'aktiv', 'gebrochen', 'beendet')),
  erstellt timestamptz not null default now(),
  seit timestamptz, ende timestamptz, letzte_zahlung date
);
alter table public.friedensbitten enable row level security;
revoke all on public.friedensbitten from anon, authenticated;

create or replace function public.tribut_text(t jsonb) returns text language sql stable set search_path = public as $$
  select string_agg(value || ' ' || eco_res_name(key), ', ' order by key) from jsonb_each_text(t) $$;

create or replace function public.friedensbitte_pruefen(p_k bigint) returns bigint language plpgsql security definer set search_path = public as $$
declare k welt_kriege; pr text; ai text; ps int; ais int; pa text[]; aa text[]; m1 numeric; m2 numeric; uid uuid; t jsonb; pkt int; fid bigint; ar welt_reiche; gefallen boolean; txt text;
begin
  select * into k from welt_kriege where id = p_k and status = 'aktiv'; if k.id is null then return null; end if;
  if (select gruender from welt_reiche where id = k.a_reich) is not null and (select gruender from welt_reiche where id = k.b_reich) is null then
    pr := k.a_reich; ai := k.b_reich; ps := k.siege_a; ais := k.siege_b; pa := k.a_reich || coalesce(k.a_mit, '{}'); aa := k.b_reich || coalesce(k.b_mit, '{}');
  elsif (select gruender from welt_reiche where id = k.b_reich) is not null and (select gruender from welt_reiche where id = k.a_reich) is null then
    pr := k.b_reich; ai := k.a_reich; ps := k.siege_b; ais := k.siege_a; pa := k.b_reich || coalesce(k.b_mit, '{}'); aa := k.a_reich || coalesce(k.a_mit, '{}');
  else return null; end if;
  -- Nur wer verliert, bittet – und nur, wenn das Spielerreich nicht hoffnungslos unterlegen ist
  if ps <= ais then return null; end if;
  if exists (select 1 from friedensbitten where krieg_id = k.id and (status in ('offen', 'aktiv') or erstellt > now() - interval '48 hours')) then return null; end if;
  select coalesce(sum(reich_macht(x)), 0) into m1 from unnest(pa) x; select coalesce(sum(reich_macht(x)), 0) into m2 from unnest(aa) x;
  if m1 < m2 * 0.6 and einfluss_stufe(pr) < einfluss_stufe(ai) then return null; end if;
  uid := coalesce(k.erklaert_von, (select gruender from welt_reiche where id = pr)); if uid is null then return null; end if;
  pkt := einfluss_punkte(ai);
  t := jsonb_build_object('holz', 2 + pkt / 3, 'stein', 1 + pkt / 6, 'waren', 1 + pkt / 8, 'nahrung', 3 + pkt / 3);
  gefallen := k.ziel_ort is not null and (select reich from welt_orte where id = k.ziel_ort) = pr;
  select * into ar from welt_reiche where id = ai;
  txt := ar.herrscher || ' schickt Gesandte nach ' || ort_name((select sitz from welt_reiche where id = pr)) || '. '
      || case when gefallen then 'Seit ' || ort_name(k.ziel_ort) || ' an euch gefallen ist, weiß man in ' else 'Nach ' || case when ps = 1 then 'einer verlorenen Schlacht' else ps || ' verlorenen Schlachten' end || ' weiß man in ' end
      || ort_name(ar.sitz) || ', dass ' || krieg_reich_name(pr) || ' stärker wird. ' || krieg_reich_name(ai) || ' bittet um Frieden'
      || case when k.ziel = 'erobern' and k.ziel_ort is not null and not gefallen then ', überlässt euch ' || ort_name(k.ziel_ort) else '' end
      || ' und zahlt jeden Tag ' || tribut_text(t) || ' – solange Frieden herrscht. Greift dein Reich ' || krieg_reich_name(ai) || ' danach an, endet der Tribut, und euer Wort gilt weniger.';
  insert into friedensbitten (krieg_id, von_reich, an_reich, an_uid, tribut, text) values (k.id, ai, pr, uid, t, txt) returning id into fid;
  perform hinweis_neu(uid, 'entscheide', 'Friedensbitte von ' || krieg_reich_name(ai), txt,
    jsonb_build_object('friedensbitte', fid, 'optionen', jsonb_build_array(jsonb_build_array('ja', 'Frieden mit Tribut annehmen'), jsonb_build_array('nein', 'Weiterkämpfen'))));
  perform welt_tat_neu('krieg', ar.sitz, krieg_reich_name(ai) || ' bittet um Frieden', ar.herrscher || ' schickt Gesandte zu ' || krieg_reich_name(pr) || ' und bietet Frieden gegen Tribut.',
    'Man sagt, ' || ar.herrscher || ' fürchte ' || krieg_reich_name(pr) || '.', 2, uid, jsonb_build_object('friedensbitte', fid));
  return fid;
end $$;

create or replace function public.tribut_zahlen(p_id bigint) returns void language plpgsql security definer set search_path = public as $$
declare f friedensbitten; v bigint;
begin
  select * into f from friedensbitten where id = p_id and status = 'aktiv' for update;
  if f.id is null or coalesce(f.letzte_zahlung, '2000-01-01') >= berlin_day() then return; end if;
  update friedensbitten set letzte_zahlung = berlin_day() where id = f.id;
  v := mein_dorf(f.an_uid); if v is null then return; end if;
  perform eco_add(v, f.tribut);
  perform eco_log(v, 'handel', 'Tribut aus ' || krieg_reich_name(f.von_reich) || ': ' || tribut_text(f.tribut) || '.', null, now());
end $$;

create or replace function public.friedensbitte_antwort(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); f friedensbitten; k welt_kriege; txt text;
begin
  select * into f from friedensbitten where id = p_id for update;
  if f.id is null or (f.an_uid is distinct from uid and (select gruender from welt_reiche where id = f.an_reich) is distinct from uid) then raise exception 'Diese Friedensbitte ist nicht an dich gerichtet.'; end if;
  update hinweise set erledigt = true where ref->>'friedensbitte' = p_id::text;
  if f.status <> 'offen' then raise exception 'Über diese Friedensbitte ist schon entschieden.'; end if;
  if not p_ja then
    update friedensbitten set status = 'abgelehnt', ende = now() where id = f.id;
    return json_build_object('text', 'Du schickst die Gesandten von ' || krieg_reich_name(f.von_reich) || ' heim. Der Krieg geht weiter – frühestens in zwei Tagen bitten sie wieder.');
  end if;
  select * into k from welt_kriege where id = f.krieg_id;
  if k.id is null or k.status <> 'aktiv' then update friedensbitten set status = 'verfallen', ende = now() where id = f.id; raise exception 'Der Krieg ist schon vorbei.'; end if;
  perform krieg_beenden(k.id);
  update reich_beziehungen set aktiv = false, ende = now() where aktiv and art = 'rivalitaet' and a = least(f.von_reich, f.an_reich) and b = greatest(f.von_reich, f.an_reich) and grund = 'Krieg';
  update friedensbitten set status = 'aktiv', seit = now() where id = f.id;
  perform tribut_zahlen(f.id);
  perform ansehen_add(uid, 3, 'Frieden mit ' || krieg_reich_name(f.von_reich));
  txt := krieg_reich_name(f.von_reich) || ' und ' || krieg_reich_name(f.an_reich) || ' schließen Frieden. ' || krieg_reich_name(f.von_reich) || ' zahlt jeden Tag ' || tribut_text(f.tribut) || ', solange der Friede hält.';
  perform welt_tat_neu('frieden', (select sitz from welt_reiche where id = f.an_reich), 'Friede mit Tribut', txt, 'Man sagt, die Wagen mit dem Tribut seien schwer beladen.', 2, uid, jsonb_build_object('friedensbitte', f.id));
  return json_build_object('text', txt || ' Die erste Lieferung ist schon da.');
end $$;

-- Wer angreift, bricht den Frieden: der Tribut endet
create or replace function public.frieden_brechen(p_angreifer text, p_ziel text, p_wie text) returns void language plpgsql security definer set search_path = public as $$
declare f friedensbitten;
begin
  if p_angreifer is null or p_ziel is null or p_angreifer = p_ziel then return; end if;
  for f in select * from friedensbitten where status = 'aktiv' and ((an_reich = p_angreifer and von_reich = p_ziel) or (an_reich = p_ziel and von_reich = p_angreifer)) for update loop
    update friedensbitten set status = 'gebrochen', ende = now() where id = f.id;
    if f.an_reich = p_angreifer then
      if f.an_uid is not null then
        perform ansehen_add(f.an_uid, -10, 'Frieden mit ' || krieg_reich_name(f.von_reich) || ' gebrochen');
        perform hinweis_neu(f.an_uid, 'info', 'Der Friede mit ' || krieg_reich_name(f.von_reich) || ' ist gebrochen',
          'Dein Reich ' || p_wie || '. Damit endet der Tribut aus ' || krieg_reich_name(f.von_reich) || ', und dein Wort gilt an den Höfen weniger (−10 Ansehen).', jsonb_build_object('tribut', f.id));
      end if;
      perform welt_tat_neu('krieg', (select sitz from welt_reiche where id = f.von_reich), 'Friedensbruch', krieg_reich_name(f.an_reich) || ' bricht den Frieden mit ' || krieg_reich_name(f.von_reich) || '. Der Tribut endet.', 'Man sagt, auf das Wort von ' || krieg_reich_name(f.an_reich) || ' sei kein Verlass.', 2, f.an_uid, '{}'::jsonb);
    else
      if f.an_uid is not null then
        perform hinweis_neu(f.an_uid, 'info', krieg_reich_name(f.von_reich) || ' bricht den Frieden',
          krieg_reich_name(f.von_reich) || ' ' || p_wie || '. Der Tribut endet – ihr seid im Recht, wenn ihr euch wehrt.', jsonb_build_object('tribut', f.id));
      end if;
      perform welt_tat_neu('krieg', (select sitz from welt_reiche where id = f.von_reich), 'Friedensbruch', krieg_reich_name(f.von_reich) || ' bricht den Frieden mit ' || krieg_reich_name(f.an_reich) || ' und zahlt keinen Tribut mehr.', null, 2, null, '{}'::jsonb);
    end if;
  end loop;
end $$;

create or replace function public.frieden_trig_schlacht() returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform frieden_brechen(coalesce((select reich from welt_orte where id = new.a_ort), reich_von(new.a_spieler)), (select reich from welt_orte where id = new.v_ort),
    'greift ' || coalesce(ort_name(new.v_ort), 'einen Ort') || ' an');
  return new;
end $$;
create or replace trigger frieden_schlacht after insert on public.schlachten for each row execute function public.frieden_trig_schlacht();

create or replace function public.frieden_trig_krieg() returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform frieden_brechen(new.a_reich, new.b_reich, 'erklärt den Krieg');
  return new;
end $$;
create or replace trigger frieden_krieg after insert on public.welt_kriege for each row execute function public.frieden_trig_krieg();

-- Täglich: Tribut zahlen, offene Bitten verfallen nach einem Tag
create or replace function public.tribut_tick() returns int language plpgsql security definer set search_path = public as $$
declare f friedensbitten; n int := 0;
begin
  for f in select * from friedensbitten where status = 'offen' and erstellt < now() - interval '24 hours' loop
    update friedensbitten set status = 'verfallen', ende = now() where id = f.id;
    update hinweise set erledigt = true where ref->>'friedensbitte' = f.id::text;
  end loop;
  update friedensbitten set status = 'beendet', ende = now() where status = 'aktiv'
     and ((select aufgeloest from welt_reiche where id = von_reich) is not null or (select aufgeloest from welt_reiche where id = an_reich) is not null);
  for f in select * from friedensbitten where status = 'aktiv' and coalesce(letzte_zahlung, '2000-01-01') < berlin_day() loop
    perform tribut_zahlen(f.id); n := n + 1;
  end loop;
  return n;
end $$;

-- Auf- und Abstieg der Reiche
create or replace function public.einfluss_tick() returns int language plpgsql security definer set search_path = public as $$
declare r welt_reiche; s int; n int := 0; v bigint; gab text := ''; x record; art text; ges jsonb;
begin
  for r in select * from welt_reiche where aufgeloest is null and id <> 'frei' for update skip locked loop
    s := einfluss_stufe(r.id);
    if r.einfluss is null then update welt_reiche set einfluss = s where id = r.id; continue; end if;
    continue when s = r.einfluss;
    update welt_reiche set einfluss = s where id = r.id; n := n + 1;
    art := case s when 1 then 'eine Herrschaft' when 2 then 'ein Fürstentum' when 3 then 'ein Königreich' else 'ein Bund' end;
    if s > r.einfluss then
      perform welt_tat_neu('reich', r.sitz, r.name || ' wird ' || art, r.name || ' ist gewachsen und gilt nun als ' || einfluss_name(s) || '. ' || r.herrscher || ' spricht an den Höfen mit mehr Gewicht.',
        'Man sagt, ' || r.herrscher || ' habe Großes vor.', 2, r.gruender, jsonb_build_object('einfluss', s));
      if r.gruender is not null then
        v := mein_dorf(r.gruender); gab := '';
        -- Verbündete Höfe gratulieren und schicken Geschenke
        for x in select w.* from welt_reiche w where w.gruender is null and w.aufgeloest is null and w.id <> 'frei' and reich_bez(w.id, r.id, 'buendnis') loop
          ges := jsonb_build_object('waren', 2 * s, 'nahrung', 4 * s);
          if v is not null then perform eco_add(v, ges); end if;
          gab := gab || ' ' || x.herrscher || ' schickt Glückwünsche, ' || tribut_text(ges) || ': „' || x.name || ' grüßt ' || r.name || ' von gleich zu gleich.“';
        end loop;
        perform hinweis_neu(r.gruender, 'info', 'Dein Reich steigt auf: ' || einfluss_name(s),
          r.name || ' ist jetzt ' || art || '. Das bringt: Abgaben der Reichsorte +' || 25 * s || ' %, Gewicht in Schlachten +' || 2 * s
          || ', Orte treten leichter bei (+' || 3 * s || '), und unterlegene Gegner bitten eher um Frieden.' || gab, jsonb_build_object('einfluss', s));
      end if;
    else
      perform welt_tat_neu('reich', r.sitz, r.name || ' verliert an Gewicht', r.name || ' ist geschrumpft und gilt nur noch als ' || einfluss_name(s) || '.', null, 1, r.gruender, jsonb_build_object('einfluss', s));
      if r.gruender is not null then perform hinweis_neu(r.gruender, 'info', 'Dein Reich verliert an Gewicht', r.name || ' gilt nur noch als ' || einfluss_name(s) || '. Abgaben und Gewicht in Schlachten sinken entsprechend.', jsonb_build_object('einfluss', s)); end if;
    end if;
  end loop;
  return n;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_vorteile_tick()'::regprocedure);
  if position($n0$for o in select * from welt_orte where reich = r.id and village_id is null and herr is null and art in ('dorf', 'kloster', 'burg', 'stadt', 'grossstadt', 'sonder') loop$n0$ in d) = 0 then
    if position($o0$for o in select * from welt_orte where reich = r.id and village_id is null and herr is null and art in ('dorf', 'kloster') loop$o0$ in d) = 0 then raise exception 'Patch reich_vorteile_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$for o in select * from welt_orte where reich = r.id and village_id is null and herr is null and art in ('dorf', 'kloster') loop$o0$, $n0$for o in select * from welt_orte where reich = r.id and village_id is null and herr is null and art in ('dorf', 'kloster', 'burg', 'stadt', 'grossstadt', 'sonder') loop$n0$);
  end if;
  if position($n1$        for k in select jsonb_object_keys(reich_abgabe2(o)) loop
          summe := summe || jsonb_build_object(k, coalesce((summe->>k)::numeric, 0) + round((reich_abgabe2(o)->>k)::numeric * (0.5 + coalesce(o.wohlstand, 50) / 100.0) * (1 + 0.25 * einfluss_stufe(r.id))));$n1$ in d) = 0 then
    if position($o1$        for k in select jsonb_object_keys(reich_abgabe_von(o)) loop
          summe := summe || jsonb_build_object(k, coalesce((summe->>k)::numeric, 0) + round((reich_abgabe_von(o)->>k)::numeric * (0.5 + o.wohlstand / 100.0)));$o1$ in d) = 0 then raise exception 'Patch reich_vorteile_tick(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$        for k in select jsonb_object_keys(reich_abgabe_von(o)) loop
          summe := summe || jsonb_build_object(k, coalesce((summe->>k)::numeric, 0) + round((reich_abgabe_von(o)->>k)::numeric * (0.5 + o.wohlstand / 100.0)));$o1$, $n1$        for k in select jsonb_object_keys(reich_abgabe2(o)) loop
          summe := summe || jsonb_build_object(k, coalesce((summe->>k)::numeric, 0) + round((reich_abgabe2(o)->>k)::numeric * (0.5 + coalesce(o.wohlstand, 50) / 100.0) * (1 + 0.25 * einfluss_stufe(r.id))));$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladung_tick()'::regprocedure);
  if position($n0$  begin perform einfluss_tick(); exception when others then perform tick_fehler_merken('einfluss_tick', sqlerrm); end;
  begin perform tribut_tick(); exception when others then perform tick_fehler_merken('tribut_tick', sqlerrm); end;
  begin perform reich_vorteile_tick();$n0$ in d) = 0 then
    if position($o0$  begin perform reich_vorteile_tick();$o0$ in d) = 0 then raise exception 'Patch reich_einladung_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  begin perform reich_vorteile_tick();$o0$, $n0$  begin perform einfluss_tick(); exception when others then perform tick_fehler_merken('einfluss_tick', sqlerrm); end;
  begin perform tribut_tick(); exception when others then perform tick_fehler_merken('tribut_tick', sqlerrm); end;
  begin perform reich_vorteile_tick();$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.kriege_pruefen()'::regprocedure);
  if position($n0$    -- Unterlegene KI-Reiche bitten Spielerreiche um Frieden
    if random() < 0.25 then begin perform friedensbitte_pruefen(k.id); exception when others then perform tick_fehler_merken('friedensbitte ' || k.id, sqlerrm); end; end if;
    -- Wendungen: etwa alle ein bis zwei Tage$n0$ in d) = 0 then
    if position($o0$    -- Wendungen: etwa alle ein bis zwei Tage$o0$ in d) = 0 then raise exception 'Patch kriege_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    -- Wendungen: etwa alle ein bis zwei Tage$o0$, $n0$    -- Unterlegene KI-Reiche bitten Spielerreiche um Frieden
    if random() < 0.25 then begin perform friedensbitte_pruefen(k.id); exception when others then perform tick_fehler_merken('friedensbitte ' || k.id, sqlerrm); end; end if;
    -- Wendungen: etwa alle ein bis zwei Tage$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$  -- Gewicht des Reichs: größere Reiche bringen mehr Bewaffnete auf (je Stufe 2)
  if s.art <> 'zweikampf' then
    for x in select q.seite, q.r from (select 'A' seite, coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) r union all select 'V', (select reich from welt_orte where id = s.v_ort)) q
              where q.r is not null and q.r <> 'frei' and einfluss_stufe(q.r) > 0
                and q.r is distinct from (case when q.seite = 'A' then (select reich from welt_orte where id = s.v_ort) else coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) end) loop
      f := f || jsonb_build_object('text', 'Gewicht des Reichs: ' || krieg_reich_name(x.r) || ' (' || einfluss_name(einfluss_stufe(x.r)) || ')', 'pp', case when x.seite = 'V' then 1 else -1 end * 2 * einfluss_stufe(x.r));
    end loop;
  end if;
  -- Militärgebäude beider Seiten
$n0$ in d) = 0 then
    if position($o0$  -- Militärgebäude beider Seiten
$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Militärgebäude beider Seiten
$o0$, $n0$  -- Gewicht des Reichs: größere Reiche bringen mehr Bewaffnete auf (je Stufe 2)
  if s.art <> 'zweikampf' then
    for x in select q.seite, q.r from (select 'A' seite, coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) r union all select 'V', (select reich from welt_orte where id = s.v_ort)) q
              where q.r is not null and q.r <> 'frei' and einfluss_stufe(q.r) > 0
                and q.r is distinct from (case when q.seite = 'A' then (select reich from welt_orte where id = s.v_ort) else coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) end) loop
      f := f || jsonb_build_object('text', 'Gewicht des Reichs: ' || krieg_reich_name(x.r) || ' (' || einfluss_name(einfluss_stufe(x.r)) || ')', 'pp', case when x.seite = 'V' then 1 else -1 end * 2 * einfluss_stufe(x.r));
    end loop;
  end if;
  -- Militärgebäude beider Seiten
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_abwaegung(text,text,uuid)'::regprocedure);
  if position($n0$  if einfluss_stufe(p_reich) > 0 then f := f || jsonb_build_object('text', 'Ansehen deines Reichs (' || einfluss_name(einfluss_stufe(p_reich)) || ')', 'pp', 3 * einfluss_stufe(p_reich)); end if;
  -- Nähe zum nächsten Ort des Reichs
$n0$ in d) = 0 then
    if position($o0$  -- Nähe zum nächsten Ort des Reichs
$o0$ in d) = 0 then raise exception 'Patch reich_abwaegung(text,text,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Nähe zum nächsten Ort des Reichs
$o0$, $n0$  if einfluss_stufe(p_reich) > 0 then f := f || jsonb_build_object('text', 'Ansehen deines Reichs (' || einfluss_name(einfluss_stufe(p_reich)) || ')', 'pp', 3 * einfluss_stufe(p_reich)); end if;
  -- Nähe zum nächsten Ort des Reichs
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reiche_status()'::regprocedure);
  if position($n0$'macht', reich_macht(w.id), 'einfluss', reich_einfluss(w.id), 'mein'$n0$ in d) = 0 then
    if position($o0$'macht', reich_macht(w.id), 'mein'$o0$ in d) = 0 then raise exception 'Patch reiche_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'macht', reich_macht(w.id), 'mein'$o0$, $n0$'macht', reich_macht(w.id), 'einfluss', reich_einfluss(w.id), 'mein'$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'wappen', wappen, 'stufe', einfluss_stufe(id), 'sitz', sitz)) from welt_reiche)$n0$ in d) = 0 then
    if position($o0$'wappen', wappen)) from welt_reiche)$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'wappen', wappen)) from welt_reiche)$o0$, $n0$'wappen', wappen, 'stufe', einfluss_stufe(id), 'sitz', sitz)) from welt_reiche)$n0$);
  end if;
  execute d;
end $p$;


grant execute on function public.friedensbitte_antwort(bigint, boolean) to authenticated;
revoke execute on function public.friedensbitte_antwort(bigint, boolean) from public, anon;
revoke execute on function public.friedensbitte_pruefen(bigint), public.tribut_tick(), public.einfluss_tick(), public.tribut_zahlen(bigint), public.frieden_brechen(text, text, text) from public, anon, authenticated;

-- Lage: mit Stufen und Tributen
create or replace function public.politische_lage() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); meins text := reich_von(uid);
begin
  return json_build_object(
    'mein_reich', meins, 'mein_name', krieg_reich_name(meins),
    'reiche', (select coalesce(json_agg(json_build_object('id', w.id, 'name', w.name, 'herrscher', w.herrscher, 'farbe', w.farbe, 'sitz_name', ort_name(w.sitz),
        'macht', reich_macht(w.id), 'orte', (select count(*) from welt_orte o where o.reich = w.id and o.art <> 'sonder'),
        'spieler', w.gruender is not null, 'einfluss', reich_einfluss(w.id),
        'wesen', case when w.gruender is null then herrscher_worte(herrscher_wesen(w.id)) end) order by einfluss_punkte(w.id) desc, reich_macht(w.id) desc), '[]'::json)
      from welt_reiche w where w.aufgeloest is null and w.id <> 'frei' and exists (select 1 from welt_orte where reich = w.id)),
    'beziehungen', (select coalesce(json_agg(x order by x.offiziell desc, x.art, x.seit), '[]'::json) from (
        select rb.a, rb.b, rb.art, rb.grund, rb.seit, krieg_reich_name(rb.gegen) gegen, true offiziell
          from reich_beziehungen rb join welt_reiche r1 on r1.id = rb.a and r1.aufgeloest is null join welt_reiche r2 on r2.id = rb.b and r2.aufgeloest is null
         where rb.aktiv
        union all
        select * from (select distinct on (least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), wb.art)
               least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), case wb.art when 'buendnis' then 'annaeherung' else 'spannung' end, wb.grund, wb.seit, null, false
          from welt_beziehungen wb join welt_orte oa on oa.id = wb.a join welt_orte ob on ob.id = wb.b
          join welt_reiche r1 on r1.id = oa.reich and r1.aufgeloest is null join welt_reiche r2 on r2.id = ob.reich and r2.aufgeloest is null
         where wb.art in ('buendnis', 'rivalitaet') and oa.reich <> ob.reich and 'frei' not in (oa.reich, ob.reich)
           and (oa.id in (r1.sitz, r2.sitz) or ob.id in (r1.sitz, r2.sitz))
           and not reich_bez(oa.reich, ob.reich, 'buendnis') and not reich_bez(oa.reich, ob.reich, 'rivalitaet')
         order by least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), wb.art, wb.seit desc) inf) x),
    'kriege', (select coalesce(json_agg(json_build_object('id', k.id, 'a', k.a_reich, 'b', k.b_reich,
        'a_mit', coalesce(k.a_mit, '{}'), 'b_mit', coalesce(k.b_mit, '{}'), 'grund', k.grund, 'ziel', k.ziel, 'ziel_ort', ort_name(k.ziel_ort),
        'siege_a', k.siege_a, 'siege_b', k.siege_b, 'schlachten', k.schlachten, 'beginn', k.beginn,
        'erklaert_von', (select character_name from profiles where id = k.erklaert_von),
        'seite', case when meins = k.a_reich or meins = any(coalesce(k.a_mit, '{}')) then 'a' when meins = k.b_reich or meins = any(coalesce(k.b_mit, '{}')) then 'b' end) order by k.beginn), '[]'::json)
      from welt_kriege k where k.status = 'aktiv'),
    'tribute', (select coalesce(json_agg(json_build_object('von', f.von_reich, 'an', f.an_reich, 'tribut', f.tribut, 'text', tribut_text(f.tribut), 'seit', f.seit) order by f.seit), '[]'::json)
      from friedensbitten f where f.status = 'aktiv'),
    'meldungen', (select coalesce(json_agg(json_build_object('art', t.art, 'titel', t.titel, 'text', t.text, 'geruecht', t.geruecht, 'at', t.at) order by t.at desc), '[]'::json)
      from (select * from welt_taten where art in ('krieg', 'frieden', 'buendnis', 'intrige', 'herrscher', 'reich', 'aufstand') and at > now() - interval '21 days' order by at desc limit 30) t));
end $$;

-- Sitz des Bunds der welligen Geselligen ist Tannhöhe; das Misstrauen des Salzbunds gilt dem Sitz
update welt_reiche set sitz = 'v2' where id = 'r_f2c706b2' and sitz = 'kalkgrube' and (select reich from welt_orte where id = 'v2') = 'r_f2c706b2';
update welt_beziehungen set b = 'v2', grund = 'Der Rat der Reeder misstraut dem neuen Bund aus Tannhöhe – er fürchtet um den Handel mit der Ostmark'
 where id = 144 and b = 'kalkgrube' and not exists (select 1 from welt_beziehungen x where x.a = 'salzwacht' and x.b = 'v2' and x.art = 'rivalitaet');

-- Stufen still setzen (Ereignisse gibt es erst beim nächsten Auf- oder Abstieg)
update welt_reiche set einfluss = einfluss_stufe(id) where einfluss is null and aufgeloest is null and id <> 'frei';
