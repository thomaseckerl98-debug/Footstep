# Erzeugt migrations/050_handel_hinweise.sql
# 1) Hinweise: kleine Nachrichten an Spieler – „entscheide mit“, „löse“, „nur zur Info“.
# 2) Handelsabkommen zwischen Dörfern (Spieler und KI-Orte) mit Ausgleichskonto:
#    Hat ein Dorf Mangel, liefert der Partner aus seinem Überschuss; zurückgezahlt wird später mit eigenem Überschuss.
#    Wer lange in der Schuld steht, schadet der Beziehung. Lieferungen stärken die Bindung.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '050_handel_hinweise.sql'
_p.clear(); A = _p.append
A(r"""
-- ───────────── Hinweise ─────────────
create table if not exists public.hinweise (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  typ text not null check (typ in ('entscheide', 'loese', 'info')),
  titel text not null, text text, ref jsonb not null default '{}',
  erstellt timestamptz not null default now(), erledigt boolean not null default false
);
create index if not exists hinweise_offen_idx on public.hinweise (player_id) where not erledigt;
alter table public.hinweise enable row level security;
drop policy if exists hinweise_eigene on public.hinweise;
create policy hinweise_eigene on public.hinweise for select to authenticated using (player_id = auth.uid());

create or replace function public.hinweis_neu(p_uid uuid, p_typ text, p_titel text, p_text text, p_ref jsonb default '{}') returns void language plpgsql security definer set search_path = public as $$
begin
  if p_uid is null then return; end if;
  -- derselbe Anlass nicht doppelt
  if p_ref <> '{}'::jsonb and exists (select 1 from hinweise where player_id = p_uid and ref = p_ref and not erledigt) then return; end if;
  insert into hinweise (player_id, typ, titel, text, ref) values (p_uid, p_typ, p_titel, p_text, p_ref);
end $$;
create or replace function public.hinweise_status() returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', id, 'typ', typ, 'titel', titel, 'text', text, 'ref', ref, 'erstellt', erstellt) order by erstellt desc), '[]'::json)
  from (select * from hinweise where player_id = auth.uid() and not erledigt order by erstellt desc limit 30) h;
$$;
create or replace function public.hinweis_erledigt(p_id bigint) returns void language sql security definer set search_path = public as $$
  update hinweise set erledigt = true where id = p_id and player_id = auth.uid();
$$;

-- Wer darf für ein Dorf entscheiden? Der Herr (bei Nebendörfern), sonst der Dorfmeister – gibt es keinen Spieler-Meister, jeder Bewohner.
alter table public.welt_orte add column if not exists herr uuid references public.profiles(id) on delete set null;
create or replace function public.dorf_entscheider(p_ort text) returns setof uuid language plpgsql stable security definer set search_path = public as $$
declare o welt_orte; a dorf_amt;
begin
  select * into o from welt_orte where id = p_ort; if o.id is null then return; end if;
  if o.herr is not null then return next o.herr; return; end if;
  if o.village_id is null then return; end if;
  select * into a from dorf_amt where village_id = o.village_id;
  if a.meister_typ = 'spieler' and a.meister_player is not null then return next a.meister_player; return; end if;
  return query select dorf_spieler(o.village_id);
end $$;

-- ───────────── Handel ─────────────
create table if not exists public.handelsabkommen (
  id bigserial primary key,
  a_ort text not null references public.welt_orte(id), b_ort text not null references public.welt_orte(id),
  von uuid references public.profiles(id) on delete set null,
  status text not null default 'angefragt' check (status in ('angefragt', 'aktiv', 'abgelehnt', 'beendet')),
  konto numeric not null default 0,              -- > 0: a steht bei b in der Schuld, < 0: b bei a (in Warenwert)
  geliefert_a numeric not null default 0, geliefert_b numeric not null default 0,
  erstellt timestamptz not null default now(), seit timestamptz, ende timestamptz, frist timestamptz,
  bindung_at timestamptz, schuld_seit timestamptz, mahnung_at timestamptz, letzte jsonb not null default '[]', grund text
);
create index if not exists handel_aktiv_idx on public.handelsabkommen (status) where status in ('aktiv', 'angefragt');
alter table public.handelsabkommen enable row level security;
drop policy if exists handel_lesen on public.handelsabkommen;
create policy handel_lesen on public.handelsabkommen for select to authenticated using (true);

create or replace function public.handel_wert(k text) returns numeric language sql immutable as $$
  select case k when 'holz' then 1.2 when 'stein' then 1.5 when 'waren' then 3 else 1 end;
$$;
-- Was ein Ort anbietet und braucht: Spielerdörfer nach Vorrat, KI-Orte nach ihrer Art
create or replace function public.handel_profil(p_ort text) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare o welt_orte; e village_eco; k text; b text[] := '{}'; n text[] := '{}'; c numeric; h numeric;
begin
  select * into o from welt_orte where id = p_ort; if o.id is null then return null; end if;
  if o.village_id is not null then
    select * into e from village_eco where village_id = o.village_id;
    foreach k in array array['nahrung', 'holz', 'stein', 'waren'] loop
      c := greatest(1, coalesce((e.rates->'cap'->>k)::numeric, 1)); h := coalesce((e.res->>k)::numeric, 0);
      if h > 0.6 * c then b := b || k; elsif h < 0.3 * c then n := n || k; end if;
    end loop;
  else
    b := case o.art when 'dorf' then array['nahrung', 'holz'] when 'burg' then array['stein'] when 'kloster' then array['waren', 'nahrung'] else array['waren', 'stein'] end;
    n := case o.art when 'dorf' then array['waren', 'stein'] when 'burg' then array['nahrung', 'holz'] when 'kloster' then array['holz'] else array['nahrung', 'holz'] end;
  end if;
  return jsonb_build_object('bietet', to_jsonb(b), 'braucht', to_jsonb(n),
    'bietet_name', (select coalesce(jsonb_agg(eco_res_name(x)), '[]') from unnest(b) x), 'braucht_name', (select coalesce(jsonb_agg(eco_res_name(x)), '[]') from unnest(n) x));
end $$;

create or replace function public.handel_anfragen(p_ziel text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); heim text := heim_ort(uid); o welt_orte; st int; m int; pz jsonb; ph jsonb; match int := 0; score numeric; hid bigint; x uuid; nm text;
begin
  if heim is null then raise exception 'Du hast kein Dorf.'; end if;
  if not exists (select 1 from dorf_entscheider(heim) e where e = uid) then raise exception 'Über Handelsabkommen entscheidet bei euch der Dorfmeister.'; end if;
  select * into o from welt_orte where id = p_ziel;
  if o.id is null or o.id = heim then raise exception 'Mit diesem Ort geht das nicht.'; end if;
  m := reise_minuten(heim, p_ziel);
  if m > 240 then raise exception '% ist zu weit weg für einen Handelsweg (höchstens 4 Std.).', o.name; end if;
  if exists (select 1 from handelsabkommen where status in ('aktiv', 'angefragt') and ((a_ort = heim and b_ort = p_ziel) or (a_ort = p_ziel and b_ort = heim))) then raise exception 'Mit % gibt es schon ein Abkommen oder eine Anfrage.', o.name; end if;
  if (select count(*) from handelsabkommen where status = 'aktiv' and heim in (a_ort, b_ort)) >= 3 then raise exception 'Mehr als drei Handelsabkommen kann dein Dorf nicht pflegen.'; end if;
  if exists (select 1 from handelsabkommen where status = 'abgelehnt' and a_ort = heim and b_ort = p_ziel and ende > now() - interval '2 days') then raise exception '% hat erst kürzlich abgelehnt. Lass etwas Zeit vergehen.', o.name; end if;
  st := dipl_stufe(dipl_punkte(heim, p_ziel)); nm := (select character_name from profiles where id = uid);
  if o.village_id is null and o.herr is null then
    -- KI-Ort entscheidet selbst: Beziehung, gegenseitiger Nutzen, Entfernung
    pz := handel_profil(p_ziel); ph := handel_profil(heim);
    select count(*) into match from jsonb_array_elements_text(pz->'bietet') a where ph->'braucht' ? a;
    match := match + (select count(*) from jsonb_array_elements_text(pz->'braucht') a where ph->'bietet' ? a);
    score := st * 12 + 25 + match * 12 - m / 12.0 + random() * 20;
    if st <= -2 or score < 40 then
      insert into handelsabkommen (a_ort, b_ort, von, status, ende) values (heim, p_ziel, uid, 'abgelehnt', now());
      return json_build_object('ok', false, 'text', case when st <= -2 then o.name || ' will mit euch nichts zu tun haben.' when match = 0 then o.name || ' sieht keinen Nutzen: Ihr habt nichts, was sie brauchen.' else o.name || ' zögert noch. Eine bessere Beziehung würde helfen.' end);
    end if;
    insert into handelsabkommen (a_ort, b_ort, von, status, seit, grund) values (heim, p_ziel, uid, 'aktiv', now(), 'Handelsabkommen') returning id into hid;
    perform handel_aktiviert(hid);
    return json_build_object('ok', true, 'text', o.name || ' schlägt ein! Ab jetzt helft ihr euch gegenseitig aus, wenn etwas knapp wird – gegen Ausgleich.');
  end if;
  -- Spielerdorf oder Nebendorf: der Entscheider dort muss zustimmen (Brieftaube)
  insert into handelsabkommen (a_ort, b_ort, von, status, frist) values (heim, p_ziel, uid, 'angefragt', now() + interval '48 hours') returning id into hid;
  for x in select * from dorf_entscheider(p_ziel) loop
    perform hinweis_neu(x, 'entscheide', 'Handelsangebot aus ' || ort_name(heim), nm || ' aus ' || ort_name(heim) || ' bietet ein Handelsabkommen an: Wer Mangel hat, bekommt vom anderen – und zahlt später fair zurück. Antwort im Reiter Diplomatie.', jsonb_build_object('handel', hid));
  end loop;
  return json_build_object('ok', true, 'text', 'Eine Brieftaube fliegt nach ' || o.name || '. Dort wird innerhalb von 48 Std. entschieden.');
end $$;

create or replace function public.handel_aktiviert(p_id bigint) returns void language plpgsql security definer set search_path = public as $$
declare h handelsabkommen;
begin
  select * into h from handelsabkommen where id = p_id;
  insert into welt_beziehungen (a, b, art, grund) values (h.a_ort, h.b_ort, 'handel', 'Handelsabkommen');
  perform dipl_aendern(h.a_ort, h.b_ort, 2);
  perform welt_tat_neu('handel', h.a_ort, 'Handelsweg zwischen ' || ort_name(h.a_ort) || ' und ' || ort_name(h.b_ort), ort_name(h.a_ort) || ' und ' || ort_name(h.b_ort) || ' helfen sich ab jetzt mit Vorräten aus.', 'Man sagt, zwischen ' || ort_name(h.a_ort) || ' und ' || ort_name(h.b_ort) || ' fahren jetzt Händler.', 1, h.von, jsonb_build_object('handel', p_id));
end $$;

create or replace function public.handel_antwort(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); h handelsabkommen;
begin
  select * into h from handelsabkommen where id = p_id and status = 'angefragt' for update;
  if h.id is null then raise exception 'Dieses Angebot gibt es nicht mehr.'; end if;
  if not exists (select 1 from dorf_entscheider(h.b_ort) e where e = uid) then raise exception 'Darüber entscheidet bei euch jemand anderes.'; end if;
  update hinweise set erledigt = true where ref = jsonb_build_object('handel', p_id);
  if p_ja then
    if (select count(*) from handelsabkommen where status = 'aktiv' and h.b_ort in (a_ort, b_ort)) >= 3 then raise exception 'Dein Dorf pflegt schon drei Handelsabkommen.'; end if;
    update handelsabkommen set status = 'aktiv', seit = now(), grund = 'Handelsabkommen' where id = p_id;
    perform handel_aktiviert(p_id);
    perform hinweis_neu(h.von, 'info', ort_name(h.b_ort) || ' nimmt an', 'Das Handelsabkommen mit ' || ort_name(h.b_ort) || ' gilt ab sofort.', jsonb_build_object('handel_ok', p_id));
    return json_build_object('ok', true, 'text', 'Abgemacht. Der Handelsweg nach ' || ort_name(h.a_ort) || ' ist offen.');
  end if;
  update handelsabkommen set status = 'abgelehnt', ende = now() where id = p_id;
  perform hinweis_neu(h.von, 'info', ort_name(h.b_ort) || ' lehnt ab', ort_name(h.b_ort) || ' möchte kein Handelsabkommen.', jsonb_build_object('handel_nein', p_id));
  return json_build_object('ok', true, 'text', 'Abgelehnt.');
end $$;

create or replace function public.handel_beenden(p_id bigint) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); h handelsabkommen; mein text; schuld boolean;
begin
  select * into h from handelsabkommen where id = p_id and status in ('aktiv', 'angefragt') for update;
  if h.id is null then raise exception 'Dieses Abkommen gibt es nicht mehr.'; end if;
  if exists (select 1 from dorf_entscheider(h.a_ort) e where e = uid) then mein := h.a_ort; elsif exists (select 1 from dorf_entscheider(h.b_ort) e where e = uid) then mein := h.b_ort; else raise exception 'Darüber entscheidest du nicht.'; end if;
  schuld := (mein = h.a_ort and h.konto > 5) or (mein = h.b_ort and h.konto < -5);
  update handelsabkommen set status = 'beendet', ende = now() where id = p_id;
  update welt_beziehungen set art = 'handel_alt' where art = 'handel' and grund = 'Handelsabkommen' and ((a = h.a_ort and b = h.b_ort) or (a = h.b_ort and b = h.a_ort));
  update hinweise set erledigt = true where ref = jsonb_build_object('handel', p_id);
  if h.status = 'aktiv' then
    perform dipl_aendern(h.a_ort, h.b_ort, case when schuld then -4 else -1 end);
    if schuld then perform ansehen_add(uid, -3, 'Handelsabkommen mit Schulden aufgekündigt'); end if;
    perform hinweis_neu(x, 'info', 'Handelsabkommen beendet', ort_name(mein) || ' hat das Handelsabkommen aufgekündigt.' || case when schuld then ' Offene Schulden bleiben unbezahlt – das vergisst man nicht.' else '' end, jsonb_build_object('handel_ende', p_id))
      from dorf_entscheider(case when mein = h.a_ort then h.b_ort else h.a_ort end) x;
  end if;
  return json_build_object('ok', true, 'text', case when schuld then 'Abkommen beendet – mit offenen Schulden. Das nimmt man euch übel.' else 'Abkommen beendet.' end);
end $$;

-- Stündlich: Mangel ausgleichen, Schulden zurückzahlen, Bindung und Mahnungen
create or replace function public.handel_tick() returns void language plpgsql security definer set search_path = public as $$
declare h record; r int; ox text; oy text; vx bigint; vy bigint; ex village_eco; ey village_eco; k text; capx numeric; hx numeric; capy numeric; hy numeric;
        need numeric; amt numeric; sg int; bewegt boolean; py jsonb; einw numeric; schuldner text; glaeubiger text; vd bigint; vc bigint; ed village_eco; ec village_eco; pay numeric; txt text; log jsonb;
begin
  update handelsabkommen set status = 'abgelehnt', ende = now() where status = 'angefragt' and frist < now();
  for h in select * from handelsabkommen where status = 'aktiv' order by id loop
    bewegt := false; log := '[]';
    -- 1) Mangel: beide Richtungen
    for r in 1..2 loop
      if r = 1 then ox := h.a_ort; oy := h.b_ort; sg := 1; else ox := h.b_ort; oy := h.a_ort; sg := -1; end if;
      vx := (select village_id from welt_orte where id = ox); vy := (select village_id from welt_orte where id = oy);
      if vx is null then continue; end if;
      -- Kredit erschöpft? Wer schon tief in der Schuld steht, bekommt nichts mehr
      if sg * h.konto > 150 then continue; end if;
      select * into ex from village_eco where village_id = vx; if ex.village_id is null then continue; end if;
      if vy is not null then select * into ey from village_eco where village_id = vy; end if;
      py := handel_profil(oy); einw := coalesce((select einwohner from welt_orte where id = oy), 50);
      foreach k in array array['nahrung', 'holz', 'stein', 'waren'] loop
        capx := greatest(1, coalesce((ex.rates->'cap'->>k)::numeric, 1)); hx := coalesce((ex.res->>k)::numeric, 0);
        if hx >= 0.25 * capx then continue; end if;
        need := least(0.3 * capx - hx, greatest(3, 0.15 * capx));
        if vy is not null then
          capy := greatest(1, coalesce((ey.rates->'cap'->>k)::numeric, 1)); hy := coalesce((ey.res->>k)::numeric, 0);
          amt := least(need, greatest(0, hy - 0.6 * capy) * 0.5);
        elsif py->'bietet' ? k then amt := least(need, 6 + einw / 20.0);
        else amt := 0; end if;
        amt := round(amt, 1);
        if amt >= 1 then
          perform eco_add(vx, jsonb_build_object(k, amt));
          if vy is not null then perform eco_add(vy, jsonb_build_object(k, -amt)); end if;
          update handelsabkommen set konto = konto + sg * amt * handel_wert(k),
                 geliefert_a = geliefert_a + case when sg = -1 then amt * handel_wert(k) else 0 end, geliefert_b = geliefert_b + case when sg = 1 then amt * handel_wert(k) else 0 end where id = h.id;
          h.konto := h.konto + sg * amt * handel_wert(k);
          perform eco_log(vx, 'handel', 'Händler aus ' || ort_name(oy) || ' bringen ' || amt || ' ' || eco_res_name(k) || ' – das wird später ausgeglichen.', null, now());
          if vy is not null then perform eco_log(vy, 'handel', amt || ' ' || eco_res_name(k) || ' gehen an ' || ort_name(ox) || ', die knapp dran sind. Sie stehen dafür in eurer Schuld.', null, now()); end if;
          log := log || jsonb_build_object('an', ox, 'res', k, 'menge', amt, 'at', now(), 'art', 'hilfe');
          bewegt := true;
        end if;
      end loop;
    end loop;
    -- 2) Rückzahlung aus eigenem Überschuss
    if abs(h.konto) >= 1 then
      if h.konto > 0 then schuldner := h.a_ort; glaeubiger := h.b_ort; sg := 1; else schuldner := h.b_ort; glaeubiger := h.a_ort; sg := -1; end if;
      vd := (select village_id from welt_orte where id = schuldner); vc := (select village_id from welt_orte where id = glaeubiger);
      if vd is not null then select * into ed from village_eco where village_id = vd; end if;
      if vc is not null then select * into ec from village_eco where village_id = vc; end if;
      foreach k in array array['waren', 'stein', 'holz', 'nahrung'] loop
        exit when abs(h.konto) < 1;
        pay := 0;
        if vd is not null then
          capx := greatest(1, coalesce((ed.rates->'cap'->>k)::numeric, 1)); hx := coalesce((ed.res->>k)::numeric, 0);
          if hx > 0.6 * capx and ((vc is not null and coalesce((ec.res->>k)::numeric, 0) < 0.7 * greatest(1, coalesce((ec.rates->'cap'->>k)::numeric, 1))) or (vc is null and handel_profil(glaeubiger)->'braucht' ? k)) then
            pay := least((hx - 0.6 * capx) * 0.4, abs(h.konto) / handel_wert(k), 0.1 * capx);
          end if;
        elsif vc is not null and handel_profil(schuldner)->'bietet' ? k then
          capy := greatest(1, coalesce((ec.rates->'cap'->>k)::numeric, 1)); hy := coalesce((ec.res->>k)::numeric, 0);
          if hy < 0.8 * capy then pay := least(abs(h.konto) / handel_wert(k), 8, 0.8 * capy - hy); end if;
        end if;
        pay := round(pay, 1);
        if pay >= 1 then
          if vd is not null then perform eco_add(vd, jsonb_build_object(k, -pay)); end if;
          if vc is not null then perform eco_add(vc, jsonb_build_object(k, pay)); end if;
          update handelsabkommen set konto = konto - sg * pay * handel_wert(k), schuld_seit = null where id = h.id;
          h.konto := h.konto - sg * pay * handel_wert(k);
          if vd is not null then perform eco_log(vd, 'handel', pay || ' ' || eco_res_name(k) || ' gehen als Ausgleich nach ' || ort_name(glaeubiger) || '.', null, now()); end if;
          if vc is not null then perform eco_log(vc, 'handel', ort_name(schuldner) || ' zahlt zurück: ' || pay || ' ' || eco_res_name(k) || '.', null, now()); end if;
          log := log || jsonb_build_object('an', glaeubiger, 'res', k, 'menge', pay, 'at', now(), 'art', 'ausgleich');
          bewegt := true;
        end if;
      end loop;
    end if;
    if jsonb_array_length(log) > 0 then update handelsabkommen set letzte = (select coalesce(jsonb_agg(e), '[]') from (select e from jsonb_array_elements(log || letzte) e limit 8) q) where id = h.id; end if;
    -- 3) Bindung: wer sich hilft, wächst zusammen (höchstens alle 6 Std.)
    if bewegt and (h.bindung_at is null or h.bindung_at < now() - interval '6 hours') then
      perform dipl_aendern(h.a_ort, h.b_ort, 0.4); update handelsabkommen set bindung_at = now() where id = h.id;
    end if;
    -- 4) Schulden: über 40 Warenwert länger als 3 Tage ohne Ausgleich → Ärger
    if abs(h.konto) > 40 then
      schuldner := case when h.konto > 0 then h.a_ort else h.b_ort end;
      if h.schuld_seit is null then update handelsabkommen set schuld_seit = now() where id = h.id;
      elsif h.schuld_seit < now() - interval '72 hours' and (h.mahnung_at is null or h.mahnung_at < now() - interval '24 hours') then
        perform dipl_aendern(h.a_ort, h.b_ort, -1); update handelsabkommen set mahnung_at = now() where id = h.id;
        perform hinweis_neu(x, 'loese', 'Schulden bei ' || ort_name(case when h.konto > 0 then h.b_ort else h.a_ort end), 'Dein Dorf steht seit Tagen in der Schuld (' || round(abs(h.konto)) || ' Warenwert). Die Beziehung leidet. Lagert Überschüsse ein – dann wird automatisch zurückgezahlt – oder beendet das Abkommen.', jsonb_build_object('schuld', h.id, 'tag', current_date))
          from dorf_entscheider(schuldner) x;
      end if;
    end if;
  end loop;
end $$;

create or replace function public.handel_status() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); heim text := heim_ort(uid);
begin
  if heim is null then return json_build_object('abkommen', '[]'::json); end if;
  return json_build_object('heim', heim, 'darf', exists (select 1 from dorf_entscheider(heim) e where e = uid),
    'profil', handel_profil(heim),
    'abkommen', (select coalesce(json_agg(json_build_object('id', h.id, 'status', h.status, 'partner', p.id, 'partner_name', p.name, 'partner_art', p.art,
        'ki', p.village_id is null and p.herr is null, 'eingehend', h.b_ort = heim and h.status = 'angefragt',
        'schuld', round(case when h.a_ort = heim then h.konto else -h.konto end, 1),   -- > 0: wir schulden, < 0: man schuldet uns
        'bekommen', round(case when h.a_ort = heim then h.geliefert_b else h.geliefert_a end), 'gegeben', round(case when h.a_ort = heim then h.geliefert_a else h.geliefert_b end),
        'profil', handel_profil(p.id), 'seit', h.seit, 'frist', h.frist, 'ende', h.ende, 'letzte', h.letzte,
        'darf_antworten', h.b_ort = heim and h.status = 'angefragt' and exists (select 1 from dorf_entscheider(heim) e where e = uid)) order by h.status = 'angefragt' desc, h.seit desc nulls last), '[]'::json)
      from handelsabkommen h join welt_orte p on p.id = case when h.a_ort = heim then h.b_ort else h.a_ort end
      where heim in (h.a_ort, h.b_ort) and (h.status in ('aktiv', 'angefragt') or h.ende > now() - interval '2 days')));
end $$;
""")
patch('schlachten_pruefen(boolean)', [
    ("  perform kriege_pruefen();", "  perform kriege_pruefen();\n  perform handel_tick();"),
])
A("""revoke execute on function public.hinweis_neu(uuid, text, text, text, jsonb), public.dorf_entscheider(text), public.handel_profil(text), public.handel_aktiviert(bigint), public.handel_tick(), public.handel_wert(text) from public, anon, authenticated;
revoke execute on function public.hinweise_status(), public.hinweis_erledigt(bigint), public.handel_anfragen(text), public.handel_antwort(bigint, boolean), public.handel_beenden(bigint), public.handel_status() from public, anon;
grant execute on function public.hinweise_status(), public.hinweis_erledigt(bigint), public.handel_anfragen(text), public.handel_antwort(bigint, boolean), public.handel_beenden(bigint), public.handel_status() to authenticated;""")
OUT.write_text('-- 050: Hinweise und Handelsabkommen (erzeugt von tools/m050.py)\n' + '\n'.join(_p))
print(OUT, OUT.stat().st_size)
