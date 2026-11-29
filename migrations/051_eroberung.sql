-- 051: Phase 5 – Eroberung, Nebendörfer, Statthalter, Hinweise (erzeugt von tools/m051.py)

alter table public.welt_orte add column if not exists statthalter_npc bigint references public.npcs(id) on delete set null;
alter table public.welt_orte add column if not exists statthalter_spieler uuid references public.profiles(id) on delete set null;
alter table public.welt_orte add column if not exists haltung text not null default 'friedlich';
alter table public.welt_orte add column if not exists abgaben int not null default 10;
alter table public.welt_orte add column if not exists erobert timestamptz;
alter table public.welt_orte add column if not exists unruhe numeric not null default 0;
alter table public.welt_orte add column if not exists unruhe_hinweis_at timestamptz;
alter table public.welt_orte add column if not exists abgabe_log_at timestamptz;
alter table public.welt_orte add column if not exists abgabe_summe jsonb not null default '{}';
do $c$ begin
  if not exists (select 1 from pg_constraint where conname = 'welt_orte_haltung_chk') then
    alter table public.welt_orte add constraint welt_orte_haltung_chk check (haltung in ('friedlich', 'wehrhaft', 'angriffslustig'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'welt_orte_abgaben_chk') then
    alter table public.welt_orte add constraint welt_orte_abgaben_chk check (abgaben between 0 and 30);
  end if;
end $c$;
alter table public.schlachten add column if not exists erobern boolean not null default false;

-- Wie viele Kämpfer braucht man mindestens, um einen Ort erobern zu wollen?
create or replace function public.erobern_bedarf(p_art text) returns int language sql immutable as $$
  select case p_art when 'dorf' then 15 when 'kloster' then 10 when 'burg' then 40 when 'stadt' then 60 when 'grossstadt' then 150 else 999 end;
$$;
-- Streitmacht eines Herrn: Hauptdorf + die Hälfte jedes Nebendorfs (angriffslustige Nebendörfer stellen mehr Leute)
create or replace function public.herr_staerke(p_uid uuid) returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(dorf_staerke(heim_ort(p_uid)), 0)
       + coalesce((select sum(dorf_staerke(o.id) * case o.haltung when 'angriffslustig' then 0.8 else 0.5 end) from welt_orte o where o.herr = p_uid and o.id <> coalesce(heim_ort(p_uid), '')), 0);
$$;
create or replace function public.nebendorf_max(p_uid uuid) returns int language sql stable security definer set search_path = public as $$
  select 1 + floor(coalesce((select ruhm from profiles where id = p_uid), 0) / 120.0)::int;
$$;

-- Voraussetzungen prüfen (auch für die Anzeige im Menü)
create or replace function public.erobern_info(p_ziel text) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); heim text := heim_ort(uid); o welt_orte; ruhm int; st int; kr numeric; bed int; n int; mx int; befreien boolean;
begin
  select * into o from welt_orte where id = p_ziel;
  if o.id is null or heim is null then return json_build_object('ok', false, 'grund', 'Kein Ziel.'); end if;
  if o.herr = uid then return json_build_object('ok', false, 'grund', 'Gehört dir schon.'); end if;
  -- Befreiung: das eigene Dorf, das ein anderer beherrscht
  befreien := o.id = heim and o.herr is not null;
  ruhm := coalesce((select p.ruhm from profiles p where p.id = uid), 0);
  st := dipl_stufe(dipl_punkte(heim, p_ziel)); kr := round(herr_staerke(uid)); bed := erobern_bedarf(o.art);
  n := (select count(*) from welt_orte where herr = uid); mx := nebendorf_max(uid);
  if befreien then
    return json_build_object('ok', not exists (select 1 from schlachten where status <> 'vorbei' and (a_ort = p_ziel or v_ort = p_ziel or ort = p_ziel)), 'befreien', true,
      'text', 'Erhebt euch gegen ' || (select character_name from profiles where id = o.herr) || ' und holt euch euer Dorf zurück.');
  end if;
  return json_build_object('ok', ruhm >= 60 and st <= -4 and kr >= bed and n < mx and o.id <> heim, 'befreien', false,
    'bedingungen', json_build_array(
      json_build_object('text', 'Ruhm ' || ruhm || ' von 60', 'ok', ruhm >= 60),
      json_build_object('text', 'Feindschaft: ' || dipl_name(st, true) || ' (' || st || ', nötig ≤ −4)', 'ok', st <= -4),
      json_build_object('text', 'Kämpfer: etwa ' || kr || ' von ' || bed, 'ok', kr >= bed),
      json_build_object('text', 'Nebendörfer: ' || n || ' von ' || mx || ' (mehr mit Ruhm)', 'ok', n < mx)));
end $$;

-- Eroberung planen: eine Belagerung mit dem Ziel „Erobern“ (12 Std. Vorbereitung für beide Seiten)
create or replace function public.schlacht_erobern_planen(p_ziel text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); info json; r json; sid bigint; o welt_orte; nm text; herrname text;
begin
  info := erobern_info(p_ziel);
  if not (info->>'ok')::boolean then raise exception 'Die Voraussetzungen für eine Eroberung fehlen noch.'; end if;
  select * into o from welt_orte where id = p_ziel; nm := (select character_name from profiles where id = uid);
  if (info->>'befreien')::boolean then
    perform pruefe_frei();
    herrname := (select character_name from profiles where id = o.herr);
    sid := sch_neu('belagerung', o.id, 'Die Leute von ' || o.name || ' um ' || nm, 'die Statthalter von ' || herrname, null, o.id,
                   round(dorf_staerke(o.id) * 0.7, 1), round(greatest(5, herr_staerke(o.herr) * 0.35), 1),
                   nm || ' ruft die Leute von ' || o.name || ' auf, sich gegen ' || herrname || ' zu erheben.', 'banditen', uid, o.herr);
    update schlachten set erobern = true where id = sid;
    perform hinweis_neu(o.herr, 'entscheide', 'Aufstand in ' || o.name, nm || ' will ' || o.name || ' von dir befreien. Schick Hilfe oder verliere das Nebendorf.', jsonb_build_object('schlacht', sid));
    return json_build_object('ok', true, 'id', sid, 'text', 'Der Aufstand ist beschlossen. In 12 Stunden wird gekämpft.');
  end if;
  r := schlacht_angriff_planen(p_ziel); sid := (r->>'id')::bigint;
  update schlachten set erobern = true, a_basis = round(herr_staerke(uid) * 0.7, 1), grund = grund || ' Ziel: ' || o.name || ' erobern.' where id = sid;
  return json_build_object('ok', true, 'id', sid, 'text', 'Der Feldzug gegen ' || o.name || ' ist beschlossen – siegt ihr, gehört ' || o.name || ' dir. Beide Seiten haben 12 Stunden zur Vorbereitung.');
end $$;

-- Folgen einer Eroberungsschlacht
create or replace function public.eroberung_folgen(p_id bigint, p_vsieg boolean) returns void language plpgsql security definer set search_path = public as $$
declare s schlachten; o welt_orte; alt uuid; neu uuid; nm text; x uuid; befreit boolean;
begin
  select * into s from schlachten where id = p_id; if not s.erobern or p_vsieg then return; end if;
  select * into o from welt_orte where id = s.v_ort for update; if o.id is null then return; end if;
  alt := o.herr;
  befreit := s.a_spieler is null or (alt is not null and o.village_id is not null and s.a_spieler in (select dorf_spieler(o.village_id)));
  if befreit then
    update welt_orte set herr = null, statthalter_npc = null, statthalter_spieler = null, unruhe = 0, haltung = 'friedlich', erobert = null where id = o.id;
    perform hinweis_neu(alt, 'info', o.name || ' ist frei', 'Die Leute von ' || o.name || ' haben sich erhoben und deine Herrschaft abgeschüttelt.', jsonb_build_object('befreit', o.id, 'schlacht', p_id));
    perform welt_tat_neu('eroberung', o.id, o.name || ' ist wieder frei', 'Die Leute von ' || o.name || ' haben ihre Herren vertrieben.', 'Man erzählt sich, ' || o.name || ' habe sich befreit.', 2, s.a_spieler, jsonb_build_object('schlacht', p_id));
    if o.village_id is not null then update dorf_amt set naechste_wahl = coalesce(naechste_wahl, naechster_sonntag()) where village_id = o.village_id; end if;
    return;
  end if;
  neu := s.a_spieler; nm := (select character_name from profiles where id = neu);
  update welt_orte set herr = neu, statthalter_npc = null, statthalter_spieler = null, haltung = 'friedlich', abgaben = 10, erobert = now(), unruhe = 25 where id = o.id;
  -- Spielerdorf: der bisherige Dorfmeister verliert sein Amt, alle bleiben Bewohner
  if o.village_id is not null then
    update dorf_amt set meister_typ = 'vorsteher', meister_player = null where village_id = o.village_id;
    for x in select dorf_spieler(o.village_id) loop
      perform hinweis_neu(x, 'info', o.name || ' wurde erobert', nm || ' herrscht jetzt über euer Dorf. Ihr bleibt Bewohner, aber ohne Amt. Ihr könnt euch zurückkämpfen (Rechtsklick auf euer Dorf → Befreien) oder umziehen.', jsonb_build_object('erobert', o.id, 'schlacht', p_id));
    end loop;
  end if;
  perform hinweis_neu(alt, 'info', o.name || ' verloren', nm || ' hat dir ' || o.name || ' abgenommen.', jsonb_build_object('verloren', o.id, 'schlacht', p_id));
  perform hinweis_neu(neu, 'entscheide', o.name || ' gehört dir', 'Setze einen Statthalter ein und lege Haltung und Abgaben fest – sonst wächst die Unruhe. Reiter Diplomatie → Herrschaft.', jsonb_build_object('nebendorf', o.id));
  -- Das Reich des Ortes nimmt es übel
  if o.village_id is null then perform dipl_aendern(heim_ort(neu), w.id, -2) from welt_orte w where w.reich = o.reich and w.id <> o.id and w.reich <> 'frei'; end if;
  perform welt_tat_neu('eroberung', o.id, nm || ' erobert ' || o.name, nm || ' hat ' || o.name || ' erobert. Wer dort lebt, muss jetzt Abgaben zahlen.', 'Man sagt, ' || o.name || ' habe einen neuen Herrn.', 3, neu, jsonb_build_object('schlacht', p_id));
end $$;

-- Nebendorf verwalten: Statthalter (NPC ≥ +7 oder ein Spieler), Haltung, Abgaben
create or replace function public.nebendorf_setzen(p_ort text, p_npc bigint, p_spieler uuid, p_haltung text, p_abgaben int) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); o welt_orte; st int;
begin
  select * into o from welt_orte where id = p_ort for update;
  if o.id is null or o.herr is distinct from uid then raise exception 'Das ist nicht dein Nebendorf.'; end if;
  if p_haltung not in ('friedlich', 'wehrhaft', 'angriffslustig') then raise exception 'Unbekannte Haltung.'; end if;
  if p_abgaben not between 0 and 30 then raise exception 'Abgaben zwischen 0 und 30 %%.'; end if;
  if p_npc is not null then
    st := dipl_stufe(coalesce((select r.sympathy from npc_relations r join npcs n on n.id = r.npc_id where r.npc_id = p_npc and r.player_id = uid and n.tot_at is null), -99));
    if st < 7 then raise exception 'Als Statthalter taugt nur, wer dir sehr vertraut (+7 oder mehr).'; end if;
  end if;
  if p_spieler is not null and (p_spieler = uid or not exists (select 1 from profiles where id = p_spieler)) then raise exception 'Diesen Spieler kannst du nicht einsetzen.'; end if;
  update welt_orte set statthalter_npc = p_npc, statthalter_spieler = case when p_npc is null then p_spieler end, haltung = p_haltung, abgaben = p_abgaben where id = p_ort;
  if o.village_id is not null then
    if p_npc is not null and exists (select 1 from npcs where id = p_npc and village_id = o.village_id) then update dorf_amt set meister_typ = 'vorsteher', vorsteher_npc = p_npc, meister_player = null where village_id = o.village_id;
    elsif p_spieler is not null and p_spieler in (select dorf_spieler(o.village_id)) then update dorf_amt set meister_typ = 'spieler', meister_player = p_spieler where village_id = o.village_id; end if;
  end if;
  if p_spieler is not null and p_spieler is distinct from o.statthalter_spieler then
    perform hinweis_neu(p_spieler, 'info', 'Statthalter von ' || o.name, (select character_name from profiles where id = uid) || ' hat dich als Statthalter von ' || o.name || ' eingesetzt.', jsonb_build_object('statthalter', o.id));
  end if;
  update hinweise set erledigt = true where player_id = uid and ref = jsonb_build_object('nebendorf', p_ort);
  return json_build_object('ok', true, 'text', 'Für ' || o.name || ' ist entschieden.');
end $$;

-- Übersicht der eigenen Herrschaft
create or replace function public.herrschaft_status() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  return json_build_object(
    'max', nebendorf_max(uid), 'staerke', round(herr_staerke(uid)),
    'nebendoerfer', (select coalesce(json_agg(json_build_object('id', o.id, 'name', o.name, 'art', o.art, 'spielerdorf', o.village_id is not null,
        'statthalter_npc', o.statthalter_npc, 'statthalter_spieler', o.statthalter_spieler,
        'statthalter', coalesce((select name from npcs where id = o.statthalter_npc), (select character_name from profiles where id = o.statthalter_spieler)),
        'haltung', o.haltung, 'abgaben', o.abgaben, 'unruhe', round(o.unruhe), 'erobert', o.erobert, 'ertrag', o.abgabe_summe,
        'unruhe_wort', case when o.unruhe >= 85 then 'Aufruhr droht' when o.unruhe >= 60 then 'es gärt' when o.unruhe >= 30 then 'Murren' else 'ruhig' end) order by o.erobert), '[]'::json)
      from welt_orte o where o.herr = uid),
    'kandidaten', (select coalesce(json_agg(json_build_object('id', n.id, 'name', n.name, 'beruf', n.job, 'stufe', dipl_stufe(r.sympathy)) order by r.sympathy desc), '[]'::json)
      from npc_relations r join npcs n on n.id = r.npc_id where r.player_id = uid and n.tot_at is null and dipl_stufe(r.sympathy) >= 7),
    'spieler', (select coalesce(json_agg(json_build_object('id', p.id, 'name', p.character_name) order by p.character_name), '[]'::json) from profiles p where p.id <> uid and p.character_name is not null));
end $$;

-- Stündlich: Abgaben, Unruhe, Aufstände
create or replace function public.nebendoerfer_tick() returns void language plpgsql security definer set search_path = public as $$
declare o welt_orte; hv bigint; e village_eco; k text; c numeric; hh numeric; amt numeric; wert numeric; pr jsonb; nb int; d jsonb; delta numeric; sid bigint; herrname text; summe jsonb;
begin
  for o in select * from welt_orte where herr is not null for update loop
    hv := mein_dorf(o.herr); d := '{}';
    -- Abgaben
    if hv is not null and o.abgaben > 0 then
      if o.village_id is null then
        pr := handel_profil(o.id); nb := greatest(1, jsonb_array_length(pr->'bietet'));
        wert := least(12, sqrt(greatest(1, coalesce(o.einwohner, 50))) / 4 * o.abgaben / 10.0) * case o.haltung when 'angriffslustig' then 1.3 when 'wehrhaft' then 0.8 else 1 end;
        for k in select jsonb_array_elements_text(pr->'bietet') loop d := d || jsonb_build_object(k, round(wert / nb / handel_wert(k), 2)); end loop;
      else
        select * into e from village_eco where village_id = o.village_id;
        foreach k in array array['nahrung', 'holz', 'stein', 'waren'] loop
          c := greatest(1, coalesce((e.rates->'cap'->>k)::numeric, 1)); hh := coalesce((e.res->>k)::numeric, 0);
          if hh > 0.5 * c then d := d || jsonb_build_object(k, round((hh - 0.5 * c) * o.abgaben / 100.0 * 0.15, 2)); end if;
        end loop;
        if d <> '{}' then perform eco_add(o.village_id, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(d))); end if;
      end if;
      if d <> '{}' then
        perform eco_add(hv, d);
        summe := o.abgabe_summe;
        for k in select jsonb_object_keys(d) loop summe := jsonb_set(summe, array[k], to_jsonb(round(coalesce((summe->>k)::numeric, 0) + (d->>k)::numeric, 1))); end loop;
        update welt_orte set abgabe_summe = summe where id = o.id;
        if o.abgabe_log_at is null or o.abgabe_log_at < now() - interval '12 hours' then
          perform eco_log(hv, 'handel', 'Abgaben aus ' || o.name || ' treffen ein.', null, now());
          update welt_orte set abgabe_log_at = now() where id = o.id;
        end if;
      end if;
    end if;
    -- Unruhe: Abgaben treiben sie, ein vertrauter Statthalter und eine friedliche Haltung beruhigen
    delta := o.abgaben / 20.0
           + case when o.statthalter_npc is null and o.statthalter_spieler is null then 0.4 else -0.3 end
           + case o.haltung when 'friedlich' then -0.5 when 'angriffslustig' then 0.4 else -0.1 end;
    update welt_orte set unruhe = greatest(0, least(100, unruhe + delta)) where id = o.id returning * into o;
    herrname := (select character_name from profiles where id = o.herr);
    if o.unruhe >= 70 and (o.unruhe_hinweis_at is null or o.unruhe_hinweis_at < now() - interval '24 hours') then
      perform hinweis_neu(o.herr, 'loese', 'Unruhe in ' || o.name, 'In ' || o.name || ' gärt es. Senke die Abgaben, wähle eine friedliche Haltung oder setze einen beliebten Statthalter ein – sonst erheben sich die Leute.', jsonb_build_object('unruhe', o.id, 'tag', current_date));
      update welt_orte set unruhe_hinweis_at = now() where id = o.id;
    end if;
    if o.unruhe >= 100 and not exists (select 1 from schlachten where status <> 'vorbei' and (ort = o.id or v_ort = o.id)) then
      sid := sch_neu('belagerung', o.id, 'Aufständische in ' || o.name, 'die Statthalter von ' || herrname, null, o.id,
                     round(dorf_staerke(o.id) * 0.75, 1), round(greatest(5, dorf_staerke(o.id) * 0.4 * case o.haltung when 'wehrhaft' then 1.6 else 1 end), 1),
                     'Die Leute von ' || o.name || ' haben genug von den Abgaben an ' || herrname || '.', 'banditen', null, o.herr);
      update schlachten set erobern = true where id = sid;
      update welt_orte set unruhe = 60 where id = o.id;
      perform hinweis_neu(o.herr, 'entscheide', 'Aufstand in ' || o.name, 'Die Leute von ' || o.name || ' erheben sich gegen dich. Verteidige dein Nebendorf, sonst ist es verloren.', jsonb_build_object('schlacht', sid));
    end if;
  end loop;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_angriff_planen(text)'::regprocedure);
  if position($n0$if o.art not in ('dorf', 'burg', 'stadt', 'grossstadt', 'kloster') then$n0$ in d) = 0 then
    if position($o0$if o.art not in ('dorf', 'burg', 'stadt') then$o0$ in d) = 0 then raise exception 'Patch schlacht_angriff_planen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if o.art not in ('dorf', 'burg', 'stadt') then$o0$, $n0$if o.art not in ('dorf', 'burg', 'stadt', 'grossstadt', 'kloster') then$n0$);
  end if;
  if position($n1$round(herr_staerke(uid) * 0.7, 1)$n1$ in d) = 0 then
    if position($o1$round(dorf_staerke(heim) * 0.7, 1)$o1$ in d) = 0 then raise exception 'Patch schlacht_angriff_planen(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$round(dorf_staerke(heim) * 0.7, 1)$o1$, $n1$round(herr_staerke(uid) * 0.7, 1)$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_staerke(text)'::regprocedure);
  if position($n0$  if o.herr is not null then f := f * case o.haltung when 'wehrhaft' then 1.3 when 'angriffslustig' then 1.1 else 1 end; end if;
  f := f * (1 - least(0.6,$n0$ in d) = 0 then
    if position($o0$  f := f * (1 - least(0.6,$o0$ in d) = 0 then raise exception 'Patch dorf_staerke(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  f := f * (1 - least(0.6,$o0$, $n0$  if o.herr is not null then f := f * case o.haltung when 'wehrhaft' then 1.3 when 'angriffslustig' then 1.1 else 1 end; end if;
  f := f * (1 - least(0.6,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen(bigint)'::regprocedure);
  if position($n0$  if s.krieg_id is not null then perform krieg_nach_schlacht(p_id); end if;
  if s.erobern then perform eroberung_folgen(p_id, vsieg); end if;$n0$ in d) = 0 then
    if position($o0$  if s.krieg_id is not null then perform krieg_nach_schlacht(p_id); end if;$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if s.krieg_id is not null then perform krieg_nach_schlacht(p_id); end if;$o0$, $n0$  if s.krieg_id is not null then perform krieg_nach_schlacht(p_id); end if;
  if s.erobern then perform eroberung_folgen(p_id, vsieg); end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_neu(text,text,text,text,text,text,numeric,numeric,text,text,uuid,uuid)'::regprocedure);
  if position($n0$  if p_art = 'belagerung' and p_v_ort is not null then
    perform hinweis_neu(x, 'entscheide', 'Angriff auf ' || ort_name(p_v_ort), p_a_name || ' ziehen gegen ' || ort_name(p_v_ort) || '. Bereitet euch vor – 12 Stunden bleiben.', jsonb_build_object('schlacht', sid))
      from (select dorf_spieler(w.village_id) x from welt_orte w where w.id = p_v_ort and w.village_id is not null union select w.herr from welt_orte w where w.id = p_v_ort and w.herr is not null) q where x is distinct from p_a_spieler;
  end if;
  return sid;
end$n0$ in d) = 0 then
    if position($o0$  return sid;
end$o0$ in d) = 0 then raise exception 'Patch sch_neu(text,text,text,text,text,text,numeric,numeric,text,text,uuid,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  return sid;
end$o0$, $n0$  if p_art = 'belagerung' and p_v_ort is not null then
    perform hinweis_neu(x, 'entscheide', 'Angriff auf ' || ort_name(p_v_ort), p_a_name || ' ziehen gegen ' || ort_name(p_v_ort) || '. Bereitet euch vor – 12 Stunden bleiben.', jsonb_build_object('schlacht', sid))
      from (select dorf_spieler(w.village_id) x from welt_orte w where w.id = p_v_ort and w.village_id is not null union select w.herr from welt_orte w where w.id = p_v_ort and w.herr is not null) q where x is distinct from p_a_spieler;
  end if;
  return sid;
end$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_schlacht(bigint)'::regprocedure);
  if position($n0$  update welt_kriege set schlachten = schlachten + 1, letzte_schlacht = now() where id = k.id;
  perform hinweis_neu(p.id, 'info', 'Krieg in der Nähe', an || ' greift ' || ziel.name || ' an. Wer will, kann sich einer Seite anschließen.', jsonb_build_object('schlacht', sid))
    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90;$n0$ in d) = 0 then
    if position($o0$  update welt_kriege set schlachten = schlachten + 1, letzte_schlacht = now() where id = k.id;$o0$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  update welt_kriege set schlachten = schlachten + 1, letzte_schlacht = now() where id = k.id;$o0$, $n0$  update welt_kriege set schlachten = schlachten + 1, letzte_schlacht = now() where id = k.id;
  perform hinweis_neu(p.id, 'info', 'Krieg in der Nähe', an || ' greift ' || ziel.name || ' an. Wer will, kann sich einer Seite anschließen.', jsonb_build_object('schlacht', sid))
    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$  perform handel_tick();
  perform nebendoerfer_tick();$n0$ in d) = 0 then
    if position($o0$  perform handel_tick();$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  perform handel_tick();$o0$, $n0$  perform handel_tick();
  perform nebendoerfer_tick();$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.amt_wahlen_pruefen()'::regprocedure);
  if position($n0$and exists (select 1 from dorf_spieler(a.village_id)) and not exists (select 1 from welt_orte w where w.village_id = a.village_id and w.herr is not null) loop$n0$ in d) = 0 then
    if position($o0$and exists (select 1 from dorf_spieler(a.village_id)) loop$o0$ in d) = 0 then raise exception 'Patch amt_wahlen_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$and exists (select 1 from dorf_spieler(a.village_id)) loop$o0$, $n0$and exists (select 1 from dorf_spieler(a.village_id)) and not exists (select 1 from welt_orte w where w.village_id = a.village_id and w.herr is not null) loop$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'landschaft', o.landschaft, 'herr', (select character_name from profiles where id = o.herr), 'herr_ich', o.herr = me,$n0$ in d) = 0 then
    if position($o0$'landschaft', o.landschaft,$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'landschaft', o.landschaft,$o0$, $n0$'landschaft', o.landschaft, 'herr', (select character_name from profiles where id = o.herr), 'herr_ich', o.herr = me,$n0$);
  end if;
  execute d;
end $p$;

revoke execute on function public.erobern_bedarf(text), public.herr_staerke(uuid), public.nebendorf_max(uuid), public.eroberung_folgen(bigint, boolean), public.nebendoerfer_tick() from public, anon, authenticated;
revoke execute on function public.erobern_info(text), public.schlacht_erobern_planen(text), public.nebendorf_setzen(text, bigint, uuid, text, int), public.herrschaft_status() from public, anon;
grant execute on function public.erobern_info(text), public.schlacht_erobern_planen(text), public.nebendorf_setzen(text, bigint, uuid, text, int), public.herrschaft_status() to authenticated;