-- 146: Krieg erklären (erzeugt von tools/m146.py)

alter table public.welt_kriege add column if not exists a_mit text[] not null default '{}', add column if not exists b_mit text[] not null default '{}',
  add column if not exists ziel text, add column if not exists ziel_ort text, add column if not exists erklaert_von uuid;

-- Auf welcher Seite steht ein Reich in einem Krieg? 'a', 'b' oder null
create or replace function public.krieg_seite(k welt_kriege, p_reich text) returns text language sql stable as $$
  select case when p_reich is null then null when p_reich = k.a_reich or p_reich = any(k.a_mit) then 'a' when p_reich = k.b_reich or p_reich = any(k.b_mit) then 'b' end $$;
-- Laufender Krieg, in dem zwei Reiche Gegner sind
create or replace function public.krieg_zwischen(p_r1 text, p_r2 text) returns bigint language sql stable security definer set search_path = public as $$
  select k.id from welt_kriege k where k.status = 'aktiv' and krieg_seite(k, p_r1) is not null and krieg_seite(k, p_r2) is not null and krieg_seite(k, p_r1) <> krieg_seite(k, p_r2) limit 1 $$;
create or replace function public.krieg_reich_im_krieg(p_r text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from welt_kriege k where k.status = 'aktiv' and krieg_seite(k, p_r) is not null) $$;

-- Seite einer Schlacht → führendes Reich der Kriegspartei (Verbündete zählen für ihre Seite)
create or replace function public.sch_seite_reich(p_s bigint, p_seite text) returns text language sql stable security definer set search_path = public as $$
  select case when coalesce(s.krieg_id, s.krieg_beitrag) is null then (select reich from welt_orte where id = case when p_seite = 'V' then s.v_ort else s.a_ort end)
    else (select case
        when krieg_seite(k, r.ar) is not null then case when (p_seite = 'A') = (krieg_seite(k, r.ar) = 'a') then k.a_reich else k.b_reich end
        when krieg_seite(k, r.vr) is not null then case when (p_seite = 'V') = (krieg_seite(k, r.vr) = 'a') then k.a_reich else k.b_reich end
        when p_seite = 'A' then r.ar
        else case when k.a_reich = r.ar then k.b_reich else k.a_reich end end
      from welt_kriege k, lateral (select (select reich from welt_orte where id = s.a_ort) ar, (select reich from welt_orte where id = s.v_ort) vr) r
      where k.id = coalesce(s.krieg_id, s.krieg_beitrag)) end
  from schlachten s where s.id = p_s $$;

-- Kriegsschlachten: Angreifer aus irgendeinem Reich der Seite, Ziel in irgendeinem Reich der Gegenseite
create or replace function public.krieg_schlacht(p_krieg bigint) returns bigint language plpgsql security definer set search_path = public as $$
declare k welt_kriege; seite_a boolean; ar_l text[]; vr_l text[]; ar text; vr text; sitz record; ziel record; an text; vn text; sid bigint; art text; grund text; stand text;
begin
  select * into k from welt_kriege where id = p_krieg and status = 'aktiv';
  if k.id is null then return null; end if;
  seite_a := random() < 0.5 + (k.siege_b - k.siege_a) * 0.15;
  ar_l := case when seite_a then k.a_reich || k.a_mit else k.b_reich || k.b_mit end;
  vr_l := case when seite_a then k.b_reich || k.b_mit else k.a_reich || k.a_mit end;
  -- Ziel: ein Ort der Gegenseite ohne Spielerdorf, nicht schon umkämpft; nah an einem Sitz der eigenen Seite
  select o.id, o.name, o.art, o.reich, d.sid sitz_id into ziel from welt_orte o
    cross join lateral (select r2.sitz sid, sqrt(power(o.x - so.x, 2) + power(o.y - so.y, 2)) dd from welt_reiche r2 join welt_orte so on so.id = r2.sitz where r2.id = any(ar_l) order by 2 limit 1) d
   where o.reich = any(vr_l) and o.village_id is null and o.art in ('dorf', 'burg', 'stadt', 'grossstadt')
     and not exists (select 1 from schlachten s where s.status <> 'vorbei' and (s.ort = o.id or s.v_ort = o.id))
   order by d.dd * (0.7 + random() * 0.6), case when o.art = 'grossstadt' then 1 else 0 end limit 1;
  if ziel.id is null then return null; end if;
  select id, x, y, reich into sitz from welt_orte where id = ziel.sitz_id;
  ar := sitz.reich; vr := ziel.reich;
  an := krieg_reich_name(ar); vn := krieg_reich_name(vr);
  art := case when ziel.art in ('dorf', 'burg') or random() < 0.4 then 'belagerung' else 'feldschlacht' end;
  stand := krieg_reich_name(k.a_reich) || ' ' || k.siege_a || ' : ' || k.siege_b || ' ' || krieg_reich_name(k.b_reich);
  grund := (array[
      'Im Krieg zwischen ' || krieg_reich_name(k.a_reich) || ' und ' || krieg_reich_name(k.b_reich) || ' rückt ein Heer von ' || an || ' gegen ' || ziel.name || ' vor.',
      an || ' will ' || ziel.name || ' als Faustpfand nehmen – ' || coalesce(k.grund, 'der alte Streit') || '.',
      'Späher melden Banner von ' || an || ' vor ' || ziel.name || '. Die Leute dort verrammeln die Tore.'])[1 + floor(random() * 3)::int]
    || ' Kriegsstand: ' || stand || '.';
  sid := sch_neu(art, ziel.id, an, vn, sitz.id, ziel.id,
                 round((dorf_staerke(sitz.id) * (0.75 + random() * 0.5))::numeric, 1), round((dorf_staerke(ziel.id) * (0.8 + random() * 0.4))::numeric, 1), grund, 'banditen', null, null);
  update schlachten set krieg_id = k.id where id = sid;
  update welt_kriege set schlachten = schlachten + 1, letzte_schlacht = now() where id = k.id;
  perform hinweis_neu(p.id, 'info', 'Krieg in der Nähe', an || ' greift ' || ziel.name || ' an. Wer will, kann sich einer Seite anschließen.', jsonb_build_object('schlacht', sid))
    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90;
  -- Wer den Krieg erklärt hat, erfährt es immer
  if k.erklaert_von is not null then
    perform hinweis_neu(k.erklaert_von, 'entscheide', 'Dein Krieg: Kampf um ' || ziel.name, an || ' gegen ' || vn || ' bei ' || ziel.name || '. Kämpfe mit, um den Krieg zu entscheiden. ' || stand || '.', jsonb_build_object('schlacht', sid))
      where not exists (select 1 from hinweise h where h.player_id = k.erklaert_von and h.ref->>'schlacht' = sid::text);
  end if;
  return sid;
end $$;

-- Kriegsgründe, Verbündete und mögliche Ziele für eine Kriegserklärung des eigenen Reichs
create or replace function public.krieg_erklaeren_info(p_reich text) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); mr text := reich_meins_gegruendet(uid); heim text := heim_ort(uid); r welt_reiche; gr jsonb := '[]'; mit jsonb := '[]'; gmit jsonb := '[]';
  sperre text; x record; st int; n int; ziele jsonb;
begin
  select * into r from welt_reiche where id = p_reich;
  if mr is null then sperre := 'Krieg erklären kann nur, wer ein eigenes Reich gegründet hat und es anführt.';
  elsif r.id is null or r.id = 'frei' or r.aufgeloest is not null then sperre := 'Das ist kein Reich, dem man den Krieg erklären kann.';
  elsif r.id = mr then sperre := 'Das ist dein eigenes Reich.';
  elsif reich_bez(mr, p_reich, 'buendnis') then sperre := 'Mit ' || r.name || ' seid ihr verbündet. Erst muss das Bündnis enden.';
  elsif krieg_zwischen(mr, p_reich) is not null then sperre := 'Ihr liegt mit ' || r.name || ' schon im Krieg.';
  elsif krieg_reich_im_krieg(mr) then sperre := 'Dein Reich führt schon einen Krieg. Einer zur Zeit.';
  elsif krieg_reich_im_krieg(p_reich) then sperre := r.name || ' führt gerade schon einen Krieg. Warte, bis er vorbei ist.';
  elsif (select count(*) from welt_kriege where status = 'aktiv') >= 2 then sperre := 'Im Land toben schon zwei Kriege. Mehr erträgt das Moosland gerade nicht.';
  end if;
  -- Kriegsgründe
  for x in select case when b.a = mr then b.b else b.a end v from reich_beziehungen b where b.aktiv and b.art = 'buendnis' and mr in (b.a, b.b) loop
    if reich_bez(x.v, p_reich, 'rivalitaet') then gr := gr || jsonb_build_object('id', 'treue', 'text', 'Bündnistreue: Euer Verbündeter ' || krieg_reich_name(x.v) || ' ist mit ' || r.name || ' verfeindet. Du ziehst an seiner Seite in den Krieg.'); end if;
  end loop;
  st := (select min(dipl_stufe(dipl_punkte(h.id, o.id))) from welt_orte h, welt_orte o where h.reich = mr and h.art <> 'sonder' and o.reich = p_reich and o.art <> 'sonder');
  if st <= -4 then gr := gr || jsonb_build_object('id', 'feind', 'text', 'Offene Feindschaft zwischen Orten eurer Reiche (' || dipl_name(st, false) || ').'); end if;
  n := (select count(*) from schlachten s join welt_orte a on a.id = s.a_ort join welt_orte v on v.id = s.v_ort where a.reich = p_reich and v.reich = mr and s.erstellt > now() - interval '14 days');
  if n > 0 then gr := gr || jsonb_build_object('id', 'ueberfall', 'text', r.name || ' hat Orte deines Reichs überfallen (' || n || ' Mal in den letzten zwei Wochen).'); end if;
  if reich_bez(mr, p_reich, 'rivalitaet') then gr := gr || jsonb_build_object('id', 'rivalitaet', 'text', 'Eure Reiche sind seit Langem verfeindet.'); end if;
  -- Wer zieht mit? Verbündete, die selbst mit dem Gegner verfeindet sind oder um deren Willen du kämpfst
  for x in select case when b.a = mr then b.b else b.a end v from reich_beziehungen b where b.aktiv and b.art = 'buendnis' and mr in (b.a, b.b) loop
    mit := mit || jsonb_build_object('id', x.v, 'name', krieg_reich_name(x.v), 'kommt', reich_bez(x.v, p_reich, 'rivalitaet') and not reich_bez(x.v, p_reich, 'buendnis') and not krieg_reich_im_krieg(x.v),
      'warum', case when reich_bez(x.v, p_reich, 'buendnis') then 'ist auch mit ' || r.name || ' verbündet und hält sich heraus' when krieg_reich_im_krieg(x.v) then 'führt schon einen anderen Krieg'
                    when reich_bez(x.v, p_reich, 'rivalitaet') then 'ist selbst mit ' || r.name || ' verfeindet und zieht mit' else 'hat keinen Streit mit ' || r.name || ' und hält sich heraus' end);
  end loop;
  for x in select case when b.a = p_reich then b.b else b.a end v from reich_beziehungen b where b.aktiv and b.art = 'buendnis' and p_reich in (b.a, b.b) loop
    gmit := gmit || jsonb_build_object('id', x.v, 'name', krieg_reich_name(x.v), 'kommt', not reich_bez(x.v, mr, 'buendnis') and x.v <> mr and not krieg_reich_im_krieg(x.v)
      and not exists (select 1 from jsonb_array_elements(mit) m where (m->>'kommt')::boolean and (m->>'id' = x.v or reich_bez(x.v, m->>'id', 'buendnis'))),
      'warum', case when reich_bez(x.v, mr, 'buendnis') then 'ist auch mit euch verbündet und hält sich heraus'
                    when exists (select 1 from jsonb_array_elements(mit) m where (m->>'kommt')::boolean and reich_bez(x.v, m->>'id', 'buendnis')) then 'ist auch mit euren Verbündeten verbündet und hält sich heraus' when krieg_reich_im_krieg(x.v) then 'führt schon einen anderen Krieg' else 'steht seinem Verbündeten bei' end);
  end loop;
  -- Ziele: Orte des Gegners, die man im Frieden behalten könnte (Dörfer und Burgen ohne Spieler, die nächsten zuerst)
  select coalesce(jsonb_agg(jsonb_build_object('id', o.id, 'name', o.name, 'art', o.art, 'min', reise_minuten(heim, o.id)) order by reise_minuten(heim, o.id)), '[]') into ziele
    from (select * from welt_orte o where o.reich = p_reich and o.village_id is null and o.art in ('dorf', 'burg', 'kloster') order by reise_minuten(heim, o.id) limit 6) o;
  return json_build_object('ok', sperre is null and jsonb_array_length(gr) > 0, 'sperre', coalesce(sperre, case when jsonb_array_length(gr) = 0 then 'Euch fehlt ein Kriegsgrund. Ohne Grund folgt euch niemand in den Krieg.' end),
    'reich', r.id, 'reich_name', r.name, 'mein', mr, 'mein_name', krieg_reich_name(mr), 'gruende', gr, 'mit', mit, 'gegner_mit', gmit, 'ziele_orte', ziele,
    'macht', json_build_object('wir', round(reich_macht(mr) + coalesce((select sum(reich_macht(m->>'id')) from jsonb_array_elements(mit) m where (m->>'kommt')::boolean), 0)),
                               'sie', round(reich_macht(p_reich) + coalesce((select sum(reich_macht(m->>'id')) from jsonb_array_elements(gmit) m where (m->>'kommt')::boolean), 0))));
end $$;

create or replace function public.krieg_erklaeren(p_reich text, p_grund text, p_ziel text, p_ziel_ort text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); i jsonb; mr text; kid bigint; eid bigint; txt text; nm text; amit text[]; bmit text[]; g jsonb; zieltext text; x text;
begin
  i := krieg_erklaeren_info(p_reich)::jsonb;
  if not coalesce((i->>'ok')::boolean, false) then raise exception '%', coalesce(i->>'sperre', 'Das geht gerade nicht.'); end if;
  select e into g from jsonb_array_elements(i->'gruende') e where e->>'id' = p_grund;
  if g is null then raise exception 'Wähle einen Kriegsgrund.'; end if;
  if p_ziel not in ('erobern', 'tribut', 'ehre') then raise exception 'Wähle ein Kriegsziel.'; end if;
  if p_ziel = 'erobern' and not exists (select 1 from jsonb_array_elements(i->'ziele_orte') z where z->>'id' = p_ziel_ort) then raise exception 'Wähle den Ort, den du erobern willst.'; end if;
  mr := i->>'mein'; select character_name into nm from profiles where id = uid;
  select coalesce(array_agg(m->>'id'), '{}') into amit from jsonb_array_elements(i->'mit') m where (m->>'kommt')::boolean;
  select coalesce(array_agg(m->>'id'), '{}') into bmit from jsonb_array_elements(i->'gegner_mit') m where (m->>'kommt')::boolean;
  zieltext := case p_ziel when 'erobern' then ort_name(p_ziel_ort) || ' erobern' when 'tribut' then 'Tribut erzwingen' else 'Ehre und Rache' end;
  insert into welt_kriege (a_reich, b_reich, a_ort, b_ort, grund, a_mit, b_mit, ziel, ziel_ort, erklaert_von)
    values (mr, p_reich, (select sitz from welt_reiche where id = mr), (select sitz from welt_reiche where id = p_reich),
            case p_grund when 'treue' then 'Bündnistreue' when 'feind' then 'offene Feindschaft' when 'ueberfall' then 'Rache für einen Überfall' else 'alte Feindschaft' end || ' – Ziel: ' || zieltext,
            amit, bmit, p_ziel, case when p_ziel = 'erobern' then p_ziel_ort end, uid) returning id into kid;
  if not reich_bez(mr, p_reich, 'rivalitaet') then insert into reich_beziehungen (a, b, art, grund) values (least(mr, p_reich), greatest(mr, p_reich), 'rivalitaet', 'Krieg'); end if;
  txt := nm || ' erklärt im Namen von ' || krieg_reich_name(mr) || ' den Krieg gegen ' || krieg_reich_name(p_reich) || ' – ' || (g->>'text') || ' Kriegsziel: ' || zieltext || '.'
      || case when cardinality(amit) > 0 then ' An ihrer Seite: ' || (select string_agg(krieg_reich_name(v), ', ') from unnest(amit) v) || '.' else '' end
      || case when cardinality(bmit) > 0 then ' ' || krieg_reich_name(p_reich) || ' ruft ' || (select string_agg(krieg_reich_name(v), ', ') from unnest(bmit) v) || ' zu Hilfe.' else '' end;
  insert into welt_ereignisse (ort, ziel, art, text, von, bis, ref)
    select a_ort, b_ort, 'fehde', txt, now(), now() + interval '15 days', 'krieg:' || kid from welt_kriege where id = kid returning id into eid;
  update welt_kriege set ereignis_id = eid where id = kid;
  perform welt_tat_neu('krieg', (select a_ort from welt_kriege where id = kid), 'Kriegserklärung an ' || krieg_reich_name(p_reich), txt,
    'Man munkelt, ' || nm || ' habe ' || krieg_reich_name(p_reich) || ' den Krieg erklärt.', 3, uid, jsonb_build_object('krieg', kid));
  -- Bündnistreue zahlt sich beim Verbündeten aus
  if p_grund = 'treue' and 'moosherz' = any(amit) then update dorf_amt set koenig_gunst = least(100, koenig_gunst + 5) where village_id = mein_dorf(uid); end if;
  return json_build_object('ok', true, 'id', kid, 'text', txt);
end $$;
revoke execute on function public.krieg_erklaeren_info(text), public.krieg_erklaeren(text, text, text, text) from public, anon;
grant execute on function public.krieg_erklaeren_info(text), public.krieg_erklaeren(text, text, text, text) to authenticated;

-- Kriegsziel einlösen (nur bei Kriegen, die ein Spieler erklärt hat)
create or replace function public.krieg_ziel_einloesen(p_krieg bigint, p_sieger text) returns text language plpgsql security definer set search_path = public as $$
declare k welt_kriege; hv bigint; txt text := ''; uid uuid;
begin
  select * into k from welt_kriege where id = p_krieg; uid := k.erklaert_von;
  if uid is null then return ''; end if;
  hv := mein_dorf(uid);
  if p_sieger = k.a_reich then
    update profiles set ruhm = coalesce(ruhm, 0) + 12 where id = uid;
    if k.ziel = 'erobern' and k.ziel_ort is not null and krieg_seite(k, (select reich from welt_orte where id = k.ziel_ort)) = 'b' then
      perform welt_ort_wechsel(k.ziel_ort, k.a_reich);
      update welt_orte set herr = uid, statthalter_npc = null, statthalter_spieler = null, haltung = 'friedlich', unruhe = 40, erobert = now(), abgaben = 10 where id = k.ziel_ort
        and (select count(*) from welt_orte where herr = uid) < nebendorf_max(uid);
      txt := ' ' || ort_name(k.ziel_ort) || ' wird an ' || krieg_reich_name(k.a_reich) || ' abgetreten.';
    elsif k.ziel = 'tribut' then
      if hv is not null then perform eco_add(hv, '{"holz": 120, "stein": 80, "waren": 25, "nahrung": 150}'::jsonb); end if;
      txt := ' ' || krieg_reich_name(k.b_reich) || ' zahlt Tribut: 120 Holz, 80 Stein, 25 Waren und 150 Nahrung.';
    else
      perform ansehen_add(uid, 20, 'Ehrenvoller Sieg gegen ' || krieg_reich_name(k.b_reich));
      update profiles set ruhm = coalesce(ruhm, 0) + 10 where id = uid;
      txt := ' Der Name ' || (select character_name from profiles where id = uid) || ' wird in allen Schenken genannt.';
    end if;
    if 'moosherz' = any(k.a_mit) and hv is not null then update dorf_amt set koenig_gunst = least(100, koenig_gunst + 15) where village_id = hv; txt := txt || ' König Ottokar dankt für die Treue.'; end if;
    perform hinweis_neu(uid, 'info', 'Sieg!', 'Dein Krieg gegen ' || krieg_reich_name(k.b_reich) || ' ist gewonnen.' || txt);
  elsif p_sieger = k.b_reich then
    perform ansehen_add(uid, -10, 'Verlorener Krieg gegen ' || krieg_reich_name(k.b_reich));
    if hv is not null then perform eco_add(hv, '{"holz": -60, "stein": -40, "nahrung": -60}'::jsonb); end if;
    txt := ' ' || krieg_reich_name(k.a_reich) || ' muss Tribut zahlen.';
    perform hinweis_neu(uid, 'info', 'Niederlage', 'Dein Krieg gegen ' || krieg_reich_name(k.b_reich) || ' ist verloren. Dein Dorf zahlt Tribut.');
  else
    perform hinweis_neu(uid, 'info', 'Waffenstillstand', 'Dein Krieg gegen ' || krieg_reich_name(k.b_reich) || ' endet ohne Sieger.');
  end if;
  return txt;
end $$;
revoke execute on function public.krieg_ziel_einloesen(bigint, text) from public, anon, authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_beenden(bigint)'::regprocedure);
  if position($n0$  perform krieg_lohn(k.id, sieger, klar);
  if k.erklaert_von is not null then txt := txt || krieg_ziel_einloesen(k.id, sieger); end if;$n0$ in d) = 0 then
    if position($o0$  perform krieg_lohn(k.id, sieger, klar);$o0$ in d) = 0 then raise exception 'Patch krieg_beenden(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  perform krieg_lohn(k.id, sieger, klar);$o0$, $n0$  perform krieg_lohn(k.id, sieger, klar);
  if k.erklaert_von is not null then txt := txt || krieg_ziel_einloesen(k.id, sieger); end if;$n0$);
  end if;
  if position($n1$select o.id, o.name into beute from schlachten s join welt_orte o on o.id = s.v_ort
       where s.krieg_id = k.id and o.reich = verlierer and o.id is distinct from k.ziel_ort$n1$ in d) = 0 then
    if position($o1$select o.id, o.name into beute from schlachten s join welt_orte o on o.id = s.v_ort
       where s.krieg_id = k.id and o.reich = verlierer$o1$ in d) = 0 then raise exception 'Patch krieg_beenden(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$select o.id, o.name into beute from schlachten s join welt_orte o on o.id = s.v_ort
       where s.krieg_id = k.id and o.reich = verlierer$o1$, $n1$select o.id, o.name into beute from schlachten s join welt_orte o on o.id = s.v_ort
       where s.krieg_id = k.id and o.reich = verlierer and o.id is distinct from k.ziel_ort$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_starten(text,text,text)'::regprocedure);
  if position($n0$if krieg_reich_im_krieg(p_a) or krieg_reich_im_krieg(p_b) then return null; end if;$n0$ in d) = 0 then
    if position($o0$if exists (select 1 from welt_kriege k where k.status = 'aktiv' and (p_a in (k.a_reich, k.b_reich) or p_b in (k.a_reich, k.b_reich))) then return null; end if;$o0$ in d) = 0 then raise exception 'Patch krieg_starten(text,text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if exists (select 1 from welt_kriege k where k.status = 'aktiv' and (p_a in (k.a_reich, k.b_reich) or p_b in (k.a_reich, k.b_reich))) then return null; end if;$o0$, $n0$if krieg_reich_im_krieg(p_a) or krieg_reich_im_krieg(p_b) then return null; end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.erobern_info(text)'::regprocedure);
  if position($n0$  im_krieg := krieg_zwischen(h.reich, o.reich) is not null;$n0$ in d) = 0 then
    if position($o0$  im_krieg := exists (select 1 from welt_kriege k where k.status = 'aktiv' and ((k.a_reich = h.reich and k.b_reich = o.reich) or (k.a_reich = o.reich and k.b_reich = h.reich)));$o0$ in d) = 0 then raise exception 'Patch erobern_info(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  im_krieg := exists (select 1 from welt_kriege k where k.status = 'aktiv' and ((k.a_reich = h.reich and k.b_reich = o.reich) or (k.a_reich = o.reich and k.b_reich = h.reich)));$o0$, $n0$  im_krieg := krieg_zwischen(h.reich, o.reich) is not null;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_angriff_planen(text)'::regprocedure);
  if position($n0$  update schlachten set krieg_beitrag = krieg_zwischen((select reich from welt_orte where id = heim), (select reich from welt_orte where id = p_ziel)) where id = sid;$n0$ in d) = 0 then
    if position($o0$  update schlachten set krieg_beitrag = (select k.id from welt_kriege k, welt_orte a, welt_orte b where a.id = heim and b.id = p_ziel and k.status = 'aktiv'
    and ((k.a_reich = a.reich and k.b_reich = b.reich) or (k.a_reich = b.reich and k.b_reich = a.reich)) limit 1) where id = sid;$o0$ in d) = 0 then raise exception 'Patch schlacht_angriff_planen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  update schlachten set krieg_beitrag = (select k.id from welt_kriege k, welt_orte a, welt_orte b where a.id = heim and b.id = p_ziel and k.status = 'aktiv'
    and ((k.a_reich = a.reich and k.b_reich = b.reich) or (k.a_reich = b.reich and k.b_reich = a.reich)) limit 1) where id = sid;$o0$, $n0$  update schlachten set krieg_beitrag = krieg_zwischen((select reich from welt_orte where id = heim), (select reich from welt_orte where id = p_ziel)) where id = sid;$n0$);
  end if;
  execute d;
end $p$;
