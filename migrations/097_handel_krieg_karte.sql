-- 097: Handel, Krieg auf der Karte, Geheimauftrag, Mitspieler im Dorf (erzeugt von tools/m097.py)
create table if not exists handel_kasse (village_id bigint primary key references villages(id), guthaben numeric not null default 0,
  gesperrt boolean not null default false, gesperrt_at timestamptz, umsatz numeric not null default 0);
alter table handel_kasse enable row level security;
create table if not exists handel_transporte (id bigserial primary key, abkommen_id bigint, von_ort text not null, an_ort text not null, res text not null,
  menge numeric not null, wert numeric not null, art text not null, start timestamptz not null default now(), ankunft timestamptz not null, angekommen boolean not null default false);
alter table handel_transporte enable row level security;
create index if not exists handel_transporte_offen on handel_transporte (ankunft) where not angekommen;

-- alte gegenseitige Schuldkonten in die gemeinsame Kasse übernehmen (konto > 0: a schuldet b)
do $mig$ declare h record; va bigint; vb bigint; begin
  for h in select * from handelsabkommen where status = 'aktiv' and abs(konto) >= 1 loop
    va := (select village_id from welt_orte where id = h.a_ort); vb := (select village_id from welt_orte where id = h.b_ort);
    if va is not null then insert into handel_kasse (village_id, guthaben) values (va, -h.konto) on conflict (village_id) do update set guthaben = handel_kasse.guthaben - h.konto; end if;
    if vb is not null then insert into handel_kasse (village_id, guthaben) values (vb, h.konto) on conflict (village_id) do update set guthaben = handel_kasse.guthaben + h.konto; end if;
    update handelsabkommen set konto = 0, schuld_seit = null where id = h.id;
  end loop;
  -- Neustart: alte Schulden aus dem früheren System werden erlassen, Guthaben bleibt
  update handel_kasse set guthaben = greatest(guthaben, 0);
end $mig$;

create or replace function handel_max(p_v bigint) returns int language sql stable security definer set search_path = public as $$
  select (array[3, 4, 5, 7])[siedlung_stufe(p_v) + 1]
    + case when exists (select 1 from villages v, jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) el where v.id = p_v and el->>0 = 'kontor') then 2 else 0 end $$;
create or replace function handel_anzahl(p_ort text) returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from handelsabkommen where status = 'aktiv' and p_ort in (a_ort, b_ort) $$;
-- Kreditrahmen: so tief darf die Kasse ins Minus (Warenwert)
create or replace function handel_kredit(p_ort text) returns numeric language sql stable security definer set search_path = public as $$
  select 25 + 15 * handel_anzahl(p_ort)::numeric $$;
-- Krieg zwischen zwei Orten? (Reiche im Krieg, laufende Schlacht gegeneinander, Fehde)
create or replace function handel_krieg(p_a text, p_b text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from welt_kriege k, welt_orte a, welt_orte b where a.id = p_a and b.id = p_b and k.status = 'aktiv'
                   and ((k.a_reich = a.reich and k.b_reich = b.reich) or (k.a_reich = b.reich and k.b_reich = a.reich)))
      or exists (select 1 from schlachten s where s.status <> 'vorbei' and ((s.a_ort = p_a and s.v_ort = p_b) or (s.a_ort = p_b and s.v_ort = p_a)))
      or exists (select 1 from welt_ereignisse e where e.art = 'fehde' and not coalesce(e.erledigt, false) and (e.bis is null or e.bis > now())
                   and ((e.ort = p_a and e.ziel = p_b) or (e.ort = p_b and e.ziel = p_a))) $$;
-- Packesel brauchen 10 bis 20 Stunden, je nach Weg
create or replace function handel_dauer(p_a text, p_b text) returns interval language sql stable security definer set search_path = public as $$
  select make_interval(mins => round(600 + 600 * least(1, greatest(0, coalesce(reise_minuten(p_a, p_b), 120)) / 240.0))::int) $$;
create or replace function handel_kasse_add(p_v bigint, p_wert numeric) returns void language plpgsql security definer set search_path = public as $$
begin
  insert into handel_kasse (village_id, guthaben, umsatz) values (p_v, p_wert, abs(p_wert))
    on conflict (village_id) do update set guthaben = handel_kasse.guthaben + p_wert, umsatz = handel_kasse.umsatz + abs(p_wert),
      gesperrt = case when p_wert > 0 then false else handel_kasse.gesperrt end, gesperrt_at = case when p_wert > 0 then null else handel_kasse.gesperrt_at end;
end $$;

-- Ankunft der Packesel (läuft alle 10 Minuten und im stündlichen Takt)
create or replace function handel_ankunft() returns int language plpgsql security definer set search_path = public as $$
declare t handel_transporte; vid bigint; n int := 0; h handelsabkommen;
begin
  for t in select * from handel_transporte where not angekommen and ankunft <= now() order by ankunft for update skip locked loop
    vid := (select village_id from welt_orte where id = t.an_ort);
    if vid is not null then
      perform eco_add(vid, jsonb_build_object(t.res, t.menge));
      perform eco_log(vid, 'handel', 'Packesel aus ' || ort_name(t.von_ort) || ' sind angekommen: ' || t.menge || ' ' || eco_res_name(t.res) || '.', null, now());
    end if;
    update handel_transporte set angekommen = true where id = t.id;
    select * into h from handelsabkommen where id = t.abkommen_id;
    if h.id is not null and (h.bindung_at is null or h.bindung_at < now() - interval '6 hours') then
      perform dipl_aendern(h.a_ort, h.b_ort, 0.5); update handelsabkommen set bindung_at = now() where id = h.id;
    end if;
    n := n + 1;
  end loop;
  delete from handel_transporte where angekommen and ankunft < now() - interval '7 days';
  return n;
end $$;

create or replace function handel_letzte(p_id bigint, p_eintrag jsonb) returns void language sql security definer set search_path = public as $$
  update handelsabkommen set letzte = (select coalesce(jsonb_agg(e), '[]') from (select e from jsonb_array_elements(jsonb_build_array(p_eintrag) || coalesce(letzte, '[]'::jsonb)) e limit 8) q) where id = p_id $$;

-- Der stündliche Handel: kaufen, was fehlt; verkaufen, was überläuft
create or replace function handel_tick() returns void language plpgsql security definer set search_path = public as $$
declare v record; h record; e village_eco; pe village_eco; k text; cap numeric; hat numeric; unterw numeric; prog numeric; need numeric; amt numeric;
        kg numeric; kredit numeric; preis numeric; preisf numeric; pv bigint; pcap numeric; phat numeric; pguth numeric; profil jsonb; mmax numeric;
        plan village_projects; fehlt numeric; dauer interval; ai welt_orte; hid bigint; sperre boolean; std int;
begin
  update handelsabkommen set status = 'abgelehnt', ende = now() where status = 'angefragt' and frist < now();
  perform handel_ankunft();
  for v in select distinct wo.village_id vid, wo.id ort from welt_orte wo join handelsabkommen ha on ha.status = 'aktiv' and wo.id in (ha.a_ort, ha.b_ort) where wo.village_id is not null loop
    insert into handel_kasse (village_id) values (v.vid) on conflict (village_id) do nothing;
    select hk.guthaben into kg from handel_kasse hk where hk.village_id = v.vid;
    select * into e from village_eco where village_id = v.vid; continue when e.village_id is null;
    kredit := handel_kredit(v.ort); sperre := false;
    select * into plan from village_projects where village_id = v.vid and status = 'geplant' order by reihe nulls last, id limit 1;
    -- 1) Kaufen: unter 10 % (mit Blick auf die nächsten 15 Std.), bei Hunger, oder wenn dem nächsten Bau etwas fehlt
    foreach k in array array['nahrung', 'holz', 'stein', 'waren'] loop
      cap := greatest(1, coalesce((e.rates->'cap'->>k)::numeric, 1)); hat := coalesce((e.res->>k)::numeric, 0);
      unterw := coalesce((select sum(t.menge) from handel_transporte t where not t.angekommen and t.an_ort = v.ort and t.res = k), 0);
      prog := hat + unterw + least(0, coalesce((e.trend->>k)::numeric, 0)) * 15;
      need := 0;
      if prog < 0.10 * cap or (k = 'nahrung' and coalesce(e.hunger_h, 0) > 0) then need := 0.30 * cap - (hat + unterw); end if;
      if plan.id is not null and plan.kosten ? k and hat < 0.5 * cap and (plan.kosten->>k)::numeric <= cap then
        fehlt := (plan.kosten->>k)::numeric - (hat + unterw); if fehlt > 0 then need := greatest(need, least(fehlt, 0.30 * cap)); end if;
      end if;
      mmax := round(10 + 0.08 * cap); need := floor(least(need, mmax));
      continue when need < 3;
      for h in select ha.*, case when ha.a_ort = v.ort then ha.b_ort else ha.a_ort end p from handelsabkommen ha where ha.status = 'aktiv' and v.ort in (ha.a_ort, ha.b_ort) order by random() loop
        continue when (select count(*) from handel_transporte t where t.abkommen_id = h.id and not t.angekommen) >= 2;
        pv := (select village_id from welt_orte where id = h.p);
        if pv is not null then
          select * into pe from village_eco where village_id = pv;
          pcap := greatest(1, coalesce((pe.rates->'cap'->>k)::numeric, 1)); phat := coalesce((pe.res->>k)::numeric, 0);
          amt := least(need, greatest(0, phat - 0.6 * pcap)); preisf := 1;
        else
          profil := handel_profil(h.p);
          amt := case when profil->'braucht' ? k then 0 else need end; preisf := case when profil->'bietet' ? k then 1 else 1.25 end;
        end if;
        amt := floor(amt); continue when amt < 3;
        preis := round(amt * handel_wert(k) * preisf, 1);
        if kg - preis < -kredit then
          amt := floor((kg + kredit) / (handel_wert(k) * preisf));
          if amt < 3 then sperre := true; exit; end if;
          preis := round(amt * handel_wert(k) * preisf, 1);
        end if;
        dauer := handel_dauer(h.p, v.ort); std := round(extract(epoch from dauer) / 3600);
        if pv is not null then
          perform eco_add(pv, jsonb_build_object(k, -amt)); perform handel_kasse_add(pv, preis);
          perform eco_log(pv, 'handel', amt || ' ' || eco_res_name(k) || ' gehen per Packesel nach ' || ort_name(v.ort) || ' (+' || preis || ' Warenwert für eure Handelskasse).', null, now());
        end if;
        insert into handel_transporte (abkommen_id, von_ort, an_ort, res, menge, wert, art, ankunft) values (h.id, h.p, v.ort, k, amt, preis, 'kauf', now() + dauer);
        perform handel_kasse_add(v.vid, -preis); kg := kg - preis;
        update handelsabkommen set geliefert_a = geliefert_a + case when h.a_ort = h.p then preis else 0 end, geliefert_b = geliefert_b + case when h.b_ort = h.p then preis else 0 end where id = h.id;
        perform handel_letzte(h.id, jsonb_build_object('an', v.ort, 'res', k, 'menge', amt, 'at', now(), 'art', 'kauf', 'wert', preis));
        perform eco_log(v.vid, 'handel', 'Eingekauft in ' || ort_name(h.p) || ': ' || amt || ' ' || eco_res_name(k) || ' für ' || preis || ' Warenwert. Die Packesel brauchen etwa ' || std || ' Std.', null, now());
        exit;
      end loop;
    end loop;
    -- 2) Verkaufen: über 90 % auf 80 % herunter, bevor die Leute umsonst arbeiten
    foreach k in array array['waren', 'stein', 'holz', 'nahrung'] loop
      select * into e from village_eco where village_id = v.vid;
      cap := greatest(1, coalesce((e.rates->'cap'->>k)::numeric, 1)); hat := coalesce((e.res->>k)::numeric, 0);
      continue when hat <= 0.90 * cap;
      mmax := round(10 + 0.08 * cap); need := floor(least(hat - 0.80 * cap, mmax));
      continue when need < 3;
      for h in select ha.*, case when ha.a_ort = v.ort then ha.b_ort else ha.a_ort end p from handelsabkommen ha where ha.status = 'aktiv' and v.ort in (ha.a_ort, ha.b_ort) order by random() loop
        continue when (select count(*) from handel_transporte t where t.abkommen_id = h.id and not t.angekommen) >= 2;
        pv := (select village_id from welt_orte where id = h.p);
        if pv is not null then
          select * into pe from village_eco where village_id = pv;
          pcap := greatest(1, coalesce((pe.rates->'cap'->>k)::numeric, 1)); phat := coalesce((pe.res->>k)::numeric, 0)
            + coalesce((select sum(t.menge) from handel_transporte t where not t.angekommen and t.an_ort = h.p and t.res = k), 0);
          amt := least(need, greatest(0, 0.7 * pcap - phat)); preisf := 1;
          pguth := coalesce((select hk.guthaben from handel_kasse hk where hk.village_id = pv), 0);
          amt := least(amt, floor((pguth + handel_kredit(h.p)) / handel_wert(k)));
        else
          profil := handel_profil(h.p);
          amt := need; preisf := case when profil->'braucht' ? k then 1 when profil->'bietet' ? k then 0.6 else 0.8 end;
        end if;
        amt := floor(amt); continue when amt < 3;
        preis := round(amt * handel_wert(k) * preisf, 1);
        dauer := handel_dauer(v.ort, h.p);
        perform eco_add(v.vid, jsonb_build_object(k, -amt)); perform handel_kasse_add(v.vid, preis); kg := kg + preis; sperre := false;
        if pv is not null then perform handel_kasse_add(pv, -preis); end if;
        insert into handel_transporte (abkommen_id, von_ort, an_ort, res, menge, wert, art, ankunft) values (h.id, v.ort, h.p, k, amt, preis, 'verkauf', now() + dauer);
        update handelsabkommen set geliefert_a = geliefert_a + case when h.a_ort = v.ort then preis else 0 end, geliefert_b = geliefert_b + case when h.b_ort = v.ort then preis else 0 end where id = h.id;
        perform handel_letzte(h.id, jsonb_build_object('an', h.p, 'res', k, 'menge', amt, 'at', now(), 'art', 'verkauf', 'wert', preis));
        perform eco_log(v.vid, 'handel', 'Verkauft nach ' || ort_name(h.p) || ': ' || amt || ' ' || eco_res_name(k) || ' für ' || preis || ' Warenwert – das Lager lief fast über.', null, now());
        exit;
      end loop;
    end loop;
    update handel_kasse set gesperrt = sperre, gesperrt_at = case when sperre then coalesce(gesperrt_at, now()) else null end where village_id = v.vid;
  end loop;
  -- 3) Selten: ein Händler bietet von sich aus ein Abkommen an (Entscheidung des Dorfmeisters)
  for v in select wo.id ort, wo.village_id vid from welt_orte wo join dorf_amt a on a.village_id = wo.village_id and a.meister_typ = 'spieler' where wo.village_id is not null loop
    continue when random() > 1 / 120.0;
    continue when handel_anzahl(v.ort) >= handel_max(v.vid);
    continue when exists (select 1 from handelsabkommen where status = 'angefragt' and v.ort in (a_ort, b_ort));
    select o.* into ai from welt_orte o where o.village_id is null and o.herr is null and o.art in ('dorf', 'stadt', 'burg', 'kloster', 'grossstadt') and o.id <> v.ort
      and not exists (select 1 from handelsabkommen x where x.status in ('aktiv', 'angefragt') and ((x.a_ort = o.id and x.b_ort = v.ort) or (x.a_ort = v.ort and x.b_ort = o.id)))
      and reise_minuten(v.ort, o.id) <= 240 and not handel_krieg(v.ort, o.id) order by random() limit 1;
    continue when ai.id is null;
    insert into handelsabkommen (a_ort, b_ort, von, status, frist, grund) values (ai.id, v.ort, null, 'angefragt', now() + interval '24 hours', 'Angebot') returning id into hid;
    profil := handel_profil(ai.id);
    perform hinweis_neu(x, 'entscheide', 'Handelsangebot aus ' || ai.name,
      'Ein Händler aus ' || ai.name || ' steht am Tor. Sie hätten ' || coalesce((select string_agg(value, ', ') from jsonb_array_elements_text(profil->'bietet_name')), 'allerlei') || ' übrig und suchen ' || coalesce((select string_agg(value, ', ') from jsonb_array_elements_text(profil->'braucht_name')), 'gute Geschäfte') || '. Ein festes Abkommen? Das Angebot gilt einen Tag.',
      jsonb_build_object('handel', hid)) from dorf_entscheider(v.ort) x;
  end loop;
end $$;

create or replace function handel_anfragen(p_ziel text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); heim text := heim_ort(uid); o welt_orte; st int; m int; pz jsonb; ph jsonb; match int := 0; score numeric; hid bigint; x uuid; nm text; mx int;
begin
  if heim is null then raise exception 'Du hast kein Dorf.'; end if;
  if not exists (select 1 from dorf_entscheider(heim) e where e = uid) then raise exception 'Über Handelsabkommen entscheidet bei euch der Dorfmeister.'; end if;
  select * into o from welt_orte where id = p_ziel;
  if o.id is null or o.id = heim or o.art = 'sonder' then raise exception 'Mit diesem Ort geht das nicht.'; end if;
  m := reise_minuten(heim, p_ziel);
  if m > 240 then raise exception '% ist zu weit weg für einen Handelsweg (höchstens 4 Std.).', o.name; end if;
  if handel_krieg(heim, p_ziel) then raise exception 'Mit % liegt ihr im Streit mit Waffen. Solange gekämpft wird, handelt niemand.', o.name; end if;
  if exists (select 1 from handelsabkommen where status in ('aktiv', 'angefragt') and ((a_ort = heim and b_ort = p_ziel) or (a_ort = p_ziel and b_ort = heim))) then raise exception 'Mit % gibt es schon ein Abkommen oder eine Anfrage.', o.name; end if;
  mx := handel_max(mein_dorf(uid));
  if handel_anzahl(heim) >= mx then raise exception 'Mehr als % Handelsabkommen kann dein Dorf nicht pflegen. Mehr gehen mit einer höheren Siedlungsstufe oder einem Handelskontor.', mx; end if;
  if exists (select 1 from handelsabkommen where status = 'abgelehnt' and a_ort = heim and b_ort = p_ziel and ende > now() - interval '2 days') then raise exception '% hat erst kürzlich abgelehnt. Lass etwas Zeit vergehen.', o.name; end if;
  st := dipl_stufe(dipl_punkte(heim, p_ziel)); nm := (select character_name from profiles where id = uid);
  if o.village_id is null and o.herr is null then
    -- KI-Ort entscheidet selbst: Nutzen zählt mehr als Freundschaft – auch Verfeindete handeln, wenn es sich lohnt
    pz := handel_profil(p_ziel); ph := handel_profil(heim);
    select count(*) into match from jsonb_array_elements_text(pz->'bietet') a where ph->'braucht' ? a;
    match := match + (select count(*) from jsonb_array_elements_text(pz->'braucht') a where ph->'bietet' ? a);
    score := st * 8 + 30 + match * 14 - m / 12.0 + random() * 25;
    if score < 35 then
      insert into handelsabkommen (a_ort, b_ort, von, status, ende) values (heim, p_ziel, uid, 'abgelehnt', now());
      return json_build_object('ok', false, 'text', case when st <= -2 then o.name || ' traut euch nicht. Mit etwas mehr gegenseitigem Nutzen oder besserer Beziehung klappt es vielleicht.' when match = 0 then o.name || ' sieht keinen Nutzen: Ihr habt nichts, was sie brauchen.' else o.name || ' zögert noch. Eine bessere Beziehung würde helfen.' end);
    end if;
    insert into handelsabkommen (a_ort, b_ort, von, status, seit, grund) values (heim, p_ziel, uid, 'aktiv', now(), 'Handelsabkommen') returning id into hid;
    perform handel_aktiviert(hid);
    return json_build_object('ok', true, 'text', o.name || ' schlägt ein! Ab jetzt kaufen und verkaufen eure Händler automatisch, wenn etwas knapp wird oder überläuft.' || case when st <= -2 then ' Das Geschäft wird auch eure Beziehung verbessern.' else '' end);
  end if;
  insert into handelsabkommen (a_ort, b_ort, von, status, frist) values (heim, p_ziel, uid, 'angefragt', now() + interval '48 hours') returning id into hid;
  for x in select * from dorf_entscheider(p_ziel) loop
    perform hinweis_neu(x, 'entscheide', 'Handelsangebot aus ' || ort_name(heim), nm || ' aus ' || ort_name(heim) || ' bietet ein Handelsabkommen an: Eure Händler kaufen und verkaufen dann automatisch miteinander.', jsonb_build_object('handel', hid));
  end loop;
  return json_build_object('ok', true, 'text', 'Eine Brieftaube fliegt nach ' || o.name || '. Dort wird innerhalb von 48 Std. entschieden.');
end $$;

create or replace function handel_antwort(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); h handelsabkommen; mx int;
begin
  select * into h from handelsabkommen where id = p_id and status = 'angefragt' for update;
  if h.id is null then raise exception 'Dieses Angebot gibt es nicht mehr.'; end if;
  if not exists (select 1 from dorf_entscheider(h.b_ort) e where e = uid) then raise exception 'Darüber entscheidet bei euch jemand anderes.'; end if;
  update hinweise set erledigt = true where ref = jsonb_build_object('handel', p_id);
  if p_ja then
    if handel_krieg(h.a_ort, h.b_ort) then raise exception 'Solange zwischen euch gekämpft wird, geht das nicht.'; end if;
    mx := handel_max((select village_id from welt_orte where id = h.b_ort));
    if handel_anzahl(h.b_ort) >= mx then raise exception 'Dein Dorf pflegt schon % Handelsabkommen – mehr geht gerade nicht.', mx; end if;
    update handelsabkommen set status = 'aktiv', seit = now(), grund = 'Handelsabkommen' where id = p_id;
    perform handel_aktiviert(p_id);
    if h.von is not null then perform hinweis_neu(h.von, 'info', ort_name(h.b_ort) || ' nimmt an', 'Das Handelsabkommen mit ' || ort_name(h.b_ort) || ' gilt ab sofort.', jsonb_build_object('handel_ok', p_id)); end if;
    return json_build_object('ok', true, 'text', 'Abgemacht. Der Handelsweg nach ' || ort_name(h.a_ort) || ' ist offen – die ersten Packesel kommen, sobald etwas knapp wird oder überläuft.');
  end if;
  update handelsabkommen set status = 'abgelehnt', ende = now() where id = p_id;
  if h.von is not null then perform hinweis_neu(h.von, 'info', ort_name(h.b_ort) || ' lehnt ab', ort_name(h.b_ort) || ' möchte kein Handelsabkommen.', jsonb_build_object('handel_nein', p_id)); end if;
  return json_build_object('ok', true, 'text', 'Abgelehnt.');
end $$;

create or replace function handel_beenden(p_id bigint) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); h handelsabkommen; mein text;
begin
  select * into h from handelsabkommen where id = p_id and status in ('aktiv', 'angefragt') for update;
  if h.id is null then raise exception 'Dieses Abkommen gibt es nicht mehr.'; end if;
  if exists (select 1 from dorf_entscheider(h.a_ort) e where e = uid) then mein := h.a_ort; elsif exists (select 1 from dorf_entscheider(h.b_ort) e where e = uid) then mein := h.b_ort; else raise exception 'Darüber entscheidest du nicht.'; end if;
  update handelsabkommen set status = 'beendet', ende = now() where id = p_id;
  update welt_beziehungen set art = 'handel_alt' where art = 'handel' and grund = 'Handelsabkommen' and ((a = h.a_ort and b = h.b_ort) or (a = h.b_ort and b = h.a_ort));
  update hinweise set erledigt = true where ref = jsonb_build_object('handel', p_id);
  if h.status = 'aktiv' then
    perform dipl_aendern(h.a_ort, h.b_ort, -1);
    perform hinweis_neu(x, 'info', 'Handelsabkommen beendet', ort_name(mein) || ' hat das Handelsabkommen aufgekündigt. Packesel, die schon unterwegs sind, kommen noch an.', jsonb_build_object('handel_ende', p_id))
      from dorf_entscheider(case when mein = h.a_ort then h.b_ort else h.a_ort end) x;
  end if;
  return json_build_object('ok', true, 'text', 'Abkommen beendet. Was schon unterwegs ist, kommt noch an.');
end $$;

create or replace function handel_status() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); heim text := heim_ort(uid); vid bigint := mein_dorf(uid); k handel_kasse;
begin
  if heim is null then return json_build_object('abkommen', '[]'::json); end if;
  select * into k from handel_kasse where village_id = vid;
  return json_build_object('heim', heim, 'darf', exists (select 1 from dorf_entscheider(heim) e where e = uid),
    'profil', handel_profil(heim), 'max', handel_max(vid), 'anzahl', handel_anzahl(heim), 'stufe', siedlung_name(siedlung_stufe(vid)),
    'kontor', exists (select 1 from villages v, jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) el where v.id = vid and el->>0 = 'kontor'),
    'kasse', json_build_object('guthaben', round(coalesce(k.guthaben, 0), 1), 'kredit', handel_kredit(heim), 'gesperrt', coalesce(k.gesperrt, false), 'umsatz', round(coalesce(k.umsatz, 0))),
    'unterwegs', (select coalesce(json_agg(json_build_object('von', t.von_ort, 'von_name', ort_name(t.von_ort), 'an', t.an_ort, 'an_name', ort_name(t.an_ort), 'res', t.res, 'menge', t.menge, 'wert', t.wert, 'art', t.art, 'ankunft', t.ankunft) order by t.ankunft), '[]'::json)
      from handel_transporte t where not t.angekommen and heim in (t.von_ort, t.an_ort)),
    'abkommen', (select coalesce(json_agg(json_build_object('id', h.id, 'status', h.status, 'partner', p.id, 'partner_name', p.name, 'partner_art', p.art,
        'ki', p.village_id is null and p.herr is null, 'eingehend', h.b_ort = heim and h.status = 'angefragt', 'angebot', h.von is null,
        'bekommen', round(case when h.a_ort = heim then h.geliefert_b else h.geliefert_a end), 'gegeben', round(case when h.a_ort = heim then h.geliefert_a else h.geliefert_b end),
        'beziehung', dipl_stufe(dipl_punkte(heim, p.id)), 'esel', (select count(*) from handel_transporte t where t.abkommen_id = h.id and not t.angekommen),
        'profil', handel_profil(p.id), 'seit', h.seit, 'frist', h.frist, 'ende', h.ende, 'letzte', h.letzte,
        'darf_antworten', h.b_ort = heim and h.status = 'angefragt' and exists (select 1 from dorf_entscheider(heim) e where e = uid)) order by h.status = 'angefragt' desc, h.seit desc nulls last), '[]'::json)
      from handelsabkommen h join welt_orte p on p.id = case when h.a_ort = heim then h.b_ort else h.a_ort end
      where heim in (h.a_ort, h.b_ort) and (h.status in ('aktiv', 'angefragt') or h.ende > now() - interval '2 days')));
end $$;
create table if not exists welt_marken (id bigserial primary key, art text not null, ort text, x numeric, y numeric, text text,
  von timestamptz not null default now(), bis timestamptz not null, quelle text);
alter table welt_marken enable row level security;
create index if not exists welt_marken_bis on welt_marken (bis);
-- Für Quests und Ereignisse: eine Spur auf der Karte (nur Bild, sperrt nichts). Arten: lager, rauch, fahnen, wache, spuren, fest
create or replace function welt_marke_setzen(p_art text, p_ort text, p_stunden numeric, p_text text, p_quelle text default null) returns bigint language plpgsql security definer set search_path = public as $$
declare mid bigint;
begin
  if p_art not in ('lager', 'rauch', 'fahnen', 'wache', 'spuren', 'fest') then return null; end if;
  delete from welt_marken where bis < now() - interval '1 day';
  insert into welt_marken (art, ort, text, bis, quelle) values (p_art, p_ort, left(p_text, 300), now() + make_interval(mins => round(greatest(1, p_stunden) * 60)::int), p_quelle) returning id into mid;
  return mid;
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_tat_neu(text,text,text,text,text,integer,uuid,jsonb)'::regprocedure);
  if position($n0$  insert into welt_ereignisse (ort, art, text, von, bis, erledigt, ref) values (p_ort, 'tat', left(p_text, 600), now(), now() + interval '14 days', true, 'tat:' || tid);
  -- Taten hinterlassen eine sichtbare Spur auf der Karte
  perform welt_marke_setzen(case p_art when 'kampf' then 'rauch' when 'schlacht' then 'rauch' when 'amt' then 'fahnen' when 'buendnis' then 'fahnen' when 'krieg' then 'lager' when 'gilde' then 'spuren' when 'rettung' then 'fest' when 'fest' then 'fest' else null end,
    p_ort, case when p_art = 'krieg' then 72 else 24 + 12 * greatest(1, least(3, coalesce(p_gross, 1))) end, p_titel, 'tat:' || tid);$n0$ in d) = 0 then
    if position($o0$  insert into welt_ereignisse (ort, art, text, von, bis, erledigt, ref) values (p_ort, 'tat', left(p_text, 600), now(), now() + interval '14 days', true, 'tat:' || tid);$o0$ in d) = 0 then raise exception 'Patch welt_tat_neu(text,text,text,text,text,integer,uuid,jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  insert into welt_ereignisse (ort, art, text, von, bis, erledigt, ref) values (p_ort, 'tat', left(p_text, 600), now(), now() + interval '14 days', true, 'tat:' || tid);$o0$, $n0$  insert into welt_ereignisse (ort, art, text, von, bis, erledigt, ref) values (p_ort, 'tat', left(p_text, 600), now(), now() + interval '14 days', true, 'tat:' || tid);
  -- Taten hinterlassen eine sichtbare Spur auf der Karte
  perform welt_marke_setzen(case p_art when 'kampf' then 'rauch' when 'schlacht' then 'rauch' when 'amt' then 'fahnen' when 'buendnis' then 'fahnen' when 'krieg' then 'lager' when 'gilde' then 'spuren' when 'rettung' then 'fest' when 'fest' then 'fest' else null end,
    p_ort, case when p_art = 'krieg' then 72 else 24 + 12 * greatest(1, least(3, coalesce(p_gross, 1))) end, p_titel, 'tat:' || tid);$n0$);
  end if;
  execute d;
end $p$;

create or replace function welt_unterwegs() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); meine bigint := gilde_von(uid); heim text := heim_ort(uid);
begin
  return json_build_object(
    'karren', (select coalesce(json_agg(json_build_object('id', l.id, 'von', l.von_ort, 'nach', l.an_ort, 'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y),
        'ab', l.erstellt, 'bis', l.ankunft, 'von_name', pv.character_name, 'an_name', pa.character_name, 'ich', l.von = uid or l.an = uid)), '[]'::json)
      from hilfe_lieferungen l join welt_orte a on a.id = l.von_ort join welt_orte b on b.id = l.an_ort left join profiles pv on pv.id = l.von left join profiles pa on pa.id = l.an
      where not l.angekommen and l.ankunft > now() - interval '1 minute'),
    'trupps', (select coalesce(json_agg(json_build_object('id', m.id, 'heim', h.id, 'heim_pos', json_build_object('x', h.x, 'y', h.y), 'ort', o.id, 'ort_name', o.name, 'ort_pos', json_build_object('x', o.x, 'y', o.y),
        'start', m.start, 'ende', m.ende, 'reise_min', least(extract(epoch from (m.ende - m.start)) / 60 * 0.35, greatest(10, reise_minuten(h.id, o.id))),
        'gilde', g.name, 'farbe', g.farbe, 'zeichen', gilde_zeichen_name(g.zeichen), 'geheim', g.geheim or m.vorlage = 'geheimauftrag', 'eigene', m.gilde_id = meine, 'anzahl', array_length(m.mitglieder, 1),
        'titel', gk_vorlagen()->m.vorlage->>'titel',
        'namen', (select string_agg(coalesce(p.character_name, x.name), ', ') from gilde_mitglieder gm left join profiles p on p.id = gm.player_id left join npcs x on x.id = gm.npc_id where gm.id = any(m.mitglieder)))), '[]'::json)
      from gilde_missionen m join gilden g on g.id = m.gilde_id join welt_orte o on o.id = m.ort join welt_orte h on h.id = coalesce(heim_ort(m.von), m.ort)
      where m.status = 'laeuft' and ((not g.geheim and m.vorlage <> 'geheimauftrag') or m.gilde_id = meine)),
    -- Bewaffnete auf dem Marsch: Helfer zu einer Schlacht und angreifende Heere
    'heere', (select coalesce(json_agg(json_build_object('id', z.typ || z.id, 'von', a.id, 'nach', b.id, 'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y),
        'ab', z.ab, 'bis', z.bis, 'anzahl', z.anzahl, 'name', z.name, 'seite', z.seite, 'ziel_name', b.name, 'von_name', a.name, 'farbe', coalesce(z.farbe, r.farbe, '#5a4a3a'), 'ich', z.ich)), '[]'::json)
      from (select t.id::text id, 'tn' typ, coalesce((select w.id from welt_orte w where w.name = t.herkunft limit 1), heim_ort(t.player_id)) von, s.ort nach,
                   t.erstellt ab, t.ankunft bis, t.kaempfer anzahl, t.name, t.seite, null::text farbe, coalesce(t.player_id = uid, false) ich
              from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
             where s.status <> 'vorbei' and t.ankunft is not null and t.ankunft > now() - interval '1 minute' and t.erstellt is not null
            union all
            select s.id::text, 'sa', s.a_ort, s.ort, coalesce(s.prep_ab, s.erstellt), coalesce(s.prep_bis, s.erstellt + interval '60 hours'), greatest(1, round(s.a_basis))::int, s.a_name, 'A', null, false
              from schlachten s where s.status in ('angekuendigt', 'vorbereitung') and s.a_ort is not null and s.a_ort <> s.ort) z
      join welt_orte a on a.id = z.von join welt_orte b on b.id = z.nach left join welt_reiche r on r.id = a.reich where z.von <> z.nach),
    -- Heerlager: vor bevorstehenden Schlachten, bei laufenden Kriegen und Spuren danach
    'lager', (select coalesce(json_agg(l), '[]'::json) from (
        select 'belagerer' art, o.id ort, o.name ort_name, o.x, o.y, coalesce(r.farbe, '#2a2420') farbe, s.status, s.a_name name, greatest(1, round(s.a_basis))::int staerke,
               case s.status when 'kampf' then 'Hier wird gekämpft!' else s.a_name || ' lagert vor ' || o.name || '.' end text, s.ende_bis bis
          from schlachten s join welt_orte o on o.id = s.ort left join welt_orte ao on ao.id = s.a_ort left join welt_reiche r on r.id = ao.reich
         where s.status in ('angekuendigt', 'vorbereitung', 'kampf')
        union all
        select 'heerlager', o.id, o.name, o.x, o.y, coalesce(r.farbe, '#5a4a3a'), 'krieg', r.name, 20,
               coalesce(r.name, o.name) || ' sammelt sein Heer – Krieg mit ' || coalesce((select r2.name from welt_reiche r2 where r2.id = case when k.a_reich = o.reich then k.b_reich else k.a_reich end), 'dem Feind') || '.', null
          from welt_kriege k join welt_orte o on o.id in (k.a_ort, k.b_ort) left join welt_reiche r on r.id = o.reich where k.status = 'aktiv'
        union all
        select 'nachwirkung', o.id, o.name, o.x, o.y, '#3a3430', 'vorbei', s.a_name, 0,
               'Hier wurde vor Kurzem gekämpft: ' || s.a_name || ' gegen ' || s.v_name || '.', coalesce(s.ende_bis, s.erstellt) + interval '36 hours'
          from schlachten s join welt_orte o on o.id = s.ort where s.status = 'vorbei' and coalesce(s.ende_bis, s.erstellt) > now() - interval '36 hours') l),
    -- Packesel der Handelsabkommen
    'esel', (select coalesce(json_agg(json_build_object('id', t.id, 'von', t.von_ort, 'nach', t.an_ort, 'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y),
        'ab', t.start, 'bis', t.ankunft, 'res', t.res, 'menge', t.menge, 'von_name', a.name, 'an_name', b.name, 'ich', heim in (t.von_ort, t.an_ort))), '[]'::json)
      from handel_transporte t join welt_orte a on a.id = t.von_ort join welt_orte b on b.id = t.an_ort where not t.angekommen),
    'marken', (select coalesce(json_agg(json_build_object('id', m.id, 'art', m.art, 'ort', m.ort, 'x', coalesce(m.x, o.x), 'y', coalesce(m.y, o.y), 'text', m.text, 'bis', m.bis)), '[]'::json)
      from welt_marken m left join welt_orte o on o.id = m.ort where m.bis > now() and coalesce(m.x, o.x) is not null));
end $$;
alter table gilde_angebote add column if not exists daten jsonb;
do $r$ begin
  if not exists (select 1 from pg_proc where proname = 'gk_vorlagen_basis') then alter function gk_vorlagen() rename to gk_vorlagen_basis; end if;
end $r$;
create or replace function gk_vorlagen() returns jsonb language sql immutable as $$
  select gk_vorlagen_basis() || '{"geheimauftrag": {"h": 20, "w": {"schleichen": 0.6, "menschenkenntnis": 0.5, "spuren": 0.4}, "art": "neutral", "risiko": 0.12, "lohn": {"waren": 25},
    "titel": "Ein Auftrag im Verborgenen",
    "text": "Ein Bote ohne Wappen bringt einen Auftrag nach {O}. Wer ihn annimmt, stellt keine Fragen – und ist zwanzig Stunden fort.",
    "ok": "{N} [kam|kamen] nach zwanzig Stunden aus {O} zurück. Was dort geschah, steht in keinem Buch – aber der Auftraggeber zahlte in Waren und Schweigen.",
    "teil": "{N} [kam|kamen] aus {O} zurück, aber nicht alles lief glatt. Der Auftraggeber zahlte nur einen Teil – und vergisst so etwas nicht.",
    "fehl": "In {O} wartete man schon auf {N}. Mit Mühe [kam|kamen] [er|sie] davon. Bezahlt wird für so etwas nicht."}}'::jsonb $$;

create or replace function gilde_geheim_antwort(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); an gilde_angebote; gid bigint := gilde_von(uid); mit bigint[]; me gilde_mitglieder; l json; ch numeric; ende timestamptz; nm text; sp uuid; x uuid;
begin
  select * into an from gilde_angebote where id = p_id and gilde_id = gid and status = 'offen' for update;
  if an.id is null then raise exception 'Dieses Angebot gilt nicht mehr.'; end if;
  select * into me from gilde_mitglieder where player_id = uid;
  if me.rang <> 'gildenmeister' then raise exception 'Das entscheidet der Gildenmeister.'; end if;
  update hinweise set erledigt = true where ref = jsonb_build_object('gilde_angebot', p_id);
  if an.erstellt < now() - interval '24 hours' then update gilde_angebote set status = 'abgelaufen' where id = an.id; raise exception 'Der Bote ist schon weitergezogen.'; end if;
  if not p_ja then
    update gilde_angebote set status = 'abgelehnt' where id = an.id;
    return json_build_object('ok', true, 'text', 'Der Bote nickt nur und verschwindet in der Menge.');
  end if;
  -- alle, die da und gesund sind: die NPC-Mitglieder und der Gildenmeister selbst
  select coalesce(array_agg(m.id), '{}') into mit from gilde_mitglieder m
   where m.gilde_id = gid and m.npc_id is not null and coalesce(m.verletzt_bis, now() - interval '1 second') < now() and not gk_unterwegs(m.id)
     and not exists (select 1 from npcs n where n.id = m.npc_id and n.tot_at is not null)
     and not exists (select 1 from quest_runs q where q.status = 'laeuft' and m.npc_id = any(q.begleiter));
  l := spieler_lage(uid);
  if l->>'zustand' in ('daheim', 'ort') and not gk_unterwegs(me.id) and coalesce(me.verletzt_bis, now() - interval '1 second') < now() then mit := mit || me.id; sp := uid; end if;
  if coalesce(array_length(mit, 1), 0) < 1 then raise exception 'Gerade ist niemand frei für so einen Auftrag.'; end if;
  ch := least(0.9, greatest(0.5, gk_chance('geheimauftrag', 8, mit) + 0.15));
  ende := now() + interval '20 hours';
  update gilde_angebote set status = 'angenommen' where id = an.id;
  insert into gilde_missionen (gilde_id, kontrakt_id, vorlage, ort, stufe, lohn, mitglieder, spieler, von, chance, ende)
    values (gid, null, 'geheimauftrag', an.ort, 8, '{"waren": 25}', mit, sp, uid, ch, ende);
  select string_agg(coalesce(p.character_name, n.name), ', ') into nm from gilde_mitglieder gm left join profiles p on p.id = gm.player_id left join npcs n on n.id = gm.npc_id where gm.id = any(mit);
  for x in select gm.player_id from gilde_mitglieder gm where gm.gilde_id = gid and gm.player_id is not null and gm.player_id <> uid loop
    perform hinweis_neu(x, 'info', 'Die Gilde ist auf einem Geheimauftrag', nm || ' sind für zwanzig Stunden fort. Wohin? Das bleibt unter euch.', jsonb_build_object('gilde_geheim', an.id));
  end loop;
  return json_build_object('ok', true, 'text', nm || ' brechen auf – zwanzig Stunden, kein Wort zu niemandem. Ihre Chance steht gut' || case when ch < 0.65 then ', aber nicht sicher' else '' end || '.');
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_angebot_antwort(bigint,boolean)'::regprocedure);
  if position($n0$begin if (select art from gilde_angebote where id = p_id) in ('schutz', 'anwaerter') then return gilde_schatten_antwort(p_id, p_ja); end if;
  if (select art from gilde_angebote where id = p_id) = 'geheimauftrag' then return gilde_geheim_antwort(p_id, p_ja); end if;$n0$ in d) = 0 then
    if position($o0$begin if (select art from gilde_angebote where id = p_id) in ('schutz', 'anwaerter') then return gilde_schatten_antwort(p_id, p_ja); end if;$o0$ in d) = 0 then raise exception 'Patch gilde_angebot_antwort(bigint,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$begin if (select art from gilde_angebote where id = p_id) in ('schutz', 'anwaerter') then return gilde_schatten_antwort(p_id, p_ja); end if;$o0$, $n0$begin if (select art from gilde_angebote where id = p_id) in ('schutz', 'anwaerter') then return gilde_schatten_antwort(p_id, p_ja); end if;
  if (select art from gilde_angebote where id = p_id) = 'geheimauftrag' then return gilde_geheim_antwort(p_id, p_ja); end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_pruefen()'::regprocedure);
  if position($n0$  update gilde_einladungen set status = 'abgelaufen' where status = 'offen' and bis < now();
  -- Geheimaufträge: etwa einmal pro Woche ein Bote für Gilden mit mindestens zwei Mitgliedern
  update gilde_angebote set status = 'abgelaufen' where art = 'geheimauftrag' and status = 'offen' and erstellt < now() - interval '24 hours';
  for g in select gl.* from gilden gl where (select count(*) from gilde_mitglieder m where m.gilde_id = gl.id) >= 2
           and not exists (select 1 from gilde_angebote x where x.gilde_id = gl.id and x.art = 'geheimauftrag' and (x.status = 'offen' or x.erstellt > now() - interval '5 days'))
           and not exists (select 1 from gilde_missionen x where x.gilde_id = gl.id and x.vorlage = 'geheimauftrag' and x.status = 'laeuft') loop
    continue when random() > 1 / 168.0;
    select o.id, o.name into r from welt_orte o where o.art in ('stadt', 'burg', 'grossstadt', 'kloster') order by random() limit 1;
    if r.id is not null then
      insert into gilde_angebote (gilde_id, ort, art, text, daten) values (g.id, r.id, 'geheimauftrag',
        (array['Ein Bote ohne Wappen wartet in der Schenke. In ' || r.name || ' soll etwas verschwinden, ohne dass es jemand merkt. Der Lohn ist hoch – aber die ganze Gilde wäre zwanzig Stunden fort.',
               'Eine verschleierte Frau legt ein Siegel auf den Tisch. In ' || r.name || ' gibt es jemanden, der zu viel weiß. Zwanzig Stunden, alle Mann, kein Wort zu niemandem.',
               'Ein Brief ohne Absender: Man braucht in ' || r.name || ' Leute, die unsichtbar bleiben. Viel Erfahrung, gute Bezahlung – und zwanzig Stunden, in denen die Gilde nichts anderes tun kann.'])[1 + floor(random() * 3)::int],
        jsonb_build_object('stunden', 20)) returning id into t;
      perform hinweis_neu(m.player_id, 'entscheide', 'Ein Geheimauftrag für die Gilde', 'Ein Bote ohne Wappen sucht den Gildenmeister. Entscheide im Reiter Gilde – das Angebot gilt einen Tag.', jsonb_build_object('gilde_angebot', t.id))
        from gilde_mitglieder m where m.gilde_id = g.id and m.rang = 'gildenmeister' and m.player_id is not null;
    end if;
  end loop;$n0$ in d) = 0 then
    if position($o0$  update gilde_einladungen set status = 'abgelaufen' where status = 'offen' and bis < now();$o0$ in d) = 0 then raise exception 'Patch gilde_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  update gilde_einladungen set status = 'abgelaufen' where status = 'offen' and bis < now();$o0$, $n0$  update gilde_einladungen set status = 'abgelaufen' where status = 'offen' and bis < now();
  -- Geheimaufträge: etwa einmal pro Woche ein Bote für Gilden mit mindestens zwei Mitgliedern
  update gilde_angebote set status = 'abgelaufen' where art = 'geheimauftrag' and status = 'offen' and erstellt < now() - interval '24 hours';
  for g in select gl.* from gilden gl where (select count(*) from gilde_mitglieder m where m.gilde_id = gl.id) >= 2
           and not exists (select 1 from gilde_angebote x where x.gilde_id = gl.id and x.art = 'geheimauftrag' and (x.status = 'offen' or x.erstellt > now() - interval '5 days'))
           and not exists (select 1 from gilde_missionen x where x.gilde_id = gl.id and x.vorlage = 'geheimauftrag' and x.status = 'laeuft') loop
    continue when random() > 1 / 168.0;
    select o.id, o.name into r from welt_orte o where o.art in ('stadt', 'burg', 'grossstadt', 'kloster') order by random() limit 1;
    if r.id is not null then
      insert into gilde_angebote (gilde_id, ort, art, text, daten) values (g.id, r.id, 'geheimauftrag',
        (array['Ein Bote ohne Wappen wartet in der Schenke. In ' || r.name || ' soll etwas verschwinden, ohne dass es jemand merkt. Der Lohn ist hoch – aber die ganze Gilde wäre zwanzig Stunden fort.',
               'Eine verschleierte Frau legt ein Siegel auf den Tisch. In ' || r.name || ' gibt es jemanden, der zu viel weiß. Zwanzig Stunden, alle Mann, kein Wort zu niemandem.',
               'Ein Brief ohne Absender: Man braucht in ' || r.name || ' Leute, die unsichtbar bleiben. Viel Erfahrung, gute Bezahlung – und zwanzig Stunden, in denen die Gilde nichts anderes tun kann.'])[1 + floor(random() * 3)::int],
        jsonb_build_object('stunden', 20)) returning id into t;
      perform hinweis_neu(m.player_id, 'entscheide', 'Ein Geheimauftrag für die Gilde', 'Ein Bote ohne Wappen sucht den Gildenmeister. Entscheide im Reiter Gilde – das Angebot gilt einen Tag.', jsonb_build_object('gilde_angebot', t.id))
        from gilde_mitglieder m where m.gilde_id = g.id and m.rang = 'gildenmeister' and m.player_id is not null;
    end if;
  end loop;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_my_residents()'::regprocedure);
  if position($n0$    'spieler', coalesce((select json_agg(json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause', heim_ort(p.id) = heim_ort(auth.uid())))
      from profiles p where p.id <> auth.uid() and p.look is not null and p.character_name is not null
        and (select l->>'zustand' in ('daheim', 'ort') and l->>'ort' = heim_ort(auth.uid()) from spieler_lage(p.id) l)), '[]'::json),
    'wanderer', coalesce((
      select json_agg($n0$ in d) = 0 then
    if position($o0$    'wanderer', coalesce((
      select json_agg($o0$ in d) = 0 then raise exception 'Patch get_my_residents(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    'wanderer', coalesce((
      select json_agg($o0$, $n0$    'spieler', coalesce((select json_agg(json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause', heim_ort(p.id) = heim_ort(auth.uid())))
      from profiles p where p.id <> auth.uid() and p.look is not null and p.character_name is not null
        and (select l->>'zustand' in ('daheim', 'ort') and l->>'ort' = heim_ort(auth.uid()) from spieler_lage(p.id) l)), '[]'::json),
    'wanderer', coalesce((
      select json_agg($n0$);
  end if;
  execute d;
end $p$;

do $c$ begin perform cron.schedule('mossheart-handel', '*/10 * * * *', 'select public.handel_ankunft()'); exception when others then raise notice 'cron: %', sqlerrm; end $c$;