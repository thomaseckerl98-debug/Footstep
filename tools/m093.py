# Erzeugt migrations/093_mehrspieler.sql
# Mehrspieler-Grundlagen (Entscheidungen von Thomas, 07.12.):
# 1) Alle bleiben, wo sie wohnen. Umziehen bleibt für alle möglich („Hier wohnen?“ vor Ort), neu mit Regeln:
#    - 14 Tage Sperre nach einem Umzug (auch nach dem Umzug zur Hochzeit)
#    - Zustimmung des Dorfmeisters, wenn ein Spieler das Amt hat; sonst entscheidet der Vorsteher selbst
#    - Hinreisen nötig (wie bisher: Einziehen geht nur vor Ort)
# 2) Neue Spieler gründen ein eigenes Dorf und wählen dafür eine von 5 Startregionen (je Reich),
#    jede mit eigener kurzer Auftaktgeschichte.
# 3) Die Wahl zum Dorfmeister bleibt unverändert.
import json, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '093_mehrspieler.sql'
_p.clear()
A = _p.append
q = lambda s: s.replace("'", "''")

A('''alter table profiles add column if not exists umgezogen_at timestamptz;
alter table profiles add column if not exists startregion text;
-- wer schon spielt, hat seine Heimat längst (keine Startregion-Wahl mehr)
update profiles set startregion = 'bestand' where startregion is null;
create table if not exists umzug_antraege (
  id bigserial primary key, player_id uuid not null references profiles(id), von_dorf bigint, nach_dorf bigint not null references villages(id),
  status text not null default 'offen', created_at timestamptz not null default now(), entschieden_at timestamptz, entschieden_von text);
alter table umzug_antraege enable row level security;
create index if not exists umzug_antraege_nach on umzug_antraege (nach_dorf, status);
alter table welt_plaetze add column if not exists reich text;
update welt_plaetze set reich = case id when 'p_seeufer2' then 'rabenfels' when 'p_klamm2' then 'rabenfels' when 'p_fjord2' then 'salzbund' else 'moosherz' end where reich is null;''')

PLAETZE = [
  ('p_mh_schilf', 'Schilfwiese', 'seeufer', 1573, 2514, 'moosherz'), ('p_mh_lerchen', 'Lerchenfeld', 'heide', 2483, 2006, 'moosherz'), ('p_mh_eichen', 'Eichengrund', 'urwald', 1286, 2337, 'moosherz'),
  ('p_rf_dunkel', 'Dunkeltann', 'urwald', 1860, 660, 'rabenfels'), ('p_rf_schlucht', 'Rabenschlucht', 'klamm', 1396, 607, 'rabenfels'), ('p_rf_fichten', 'Fichtenhalde', 'hochtal', 2126, 670, 'rabenfels'),
  ('p_sb_gischt', 'Gischtbucht', 'fjord', 516, 2013, 'salzbund'), ('p_sb_muschel', 'Muschelbucht', 'seeufer', 921, 2365, 'salzbund'), ('p_sb_hafer', 'Strandhafer', 'heide', 659, 1838, 'salzbund'),
  ('p_om_kreide', 'Kreidewand', 'klamm', 3613, 2052, 'ostmark'), ('p_om_reb', 'Rebhügel', 'heide', 3741, 1185, 'ostmark'), ('p_om_grau', 'Grauhang', 'hochtal', 3579, 784, 'ostmark'),
  ('p_nm_torf', 'Torfstich', 'heide', 3525, 2471, 'nebelmoor'), ('p_nm_erlen', 'Erlenmoor', 'urwald', 3163, 2565, 'nebelmoor'), ('p_nm_schilf', 'Schilfmoor', 'seeufer', 3048, 2801, 'nebelmoor'),
]
A('insert into welt_plaetze (id, name, landschaft, x, y, reich) values\n' + ',\n'.join(f"  ('{i}', '{q(n)}', '{l}', {x}, {y}, '{r}')" for i, n, l, x, y, r in PLAETZE) + '\non conflict (id) do nothing;')

# ---------- Ortsplatz für neue Dörfer: Reich des Platzes statt immer Moosherz
A(r'''CREATE OR REPLACE FUNCTION public.welt_ort_fuer_dorf(p_v bigint)
 RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
declare v villages; pl welt_plaetze; oid text := 'v' || p_v; nm text; rr welt_reiche;
begin
  if exists (select 1 from welt_orte where village_id = p_v) then return (select id from welt_orte where village_id = p_v); end if;
  select * into v from villages where id = p_v; if v.id is null then return null; end if;
  select * into pl from welt_plaetze where ort is null order by (coalesce(reich, 'moosherz') = 'moosherz') desc, (landschaft = coalesce(v.landschaft, '')) desc, id limit 1;
  if pl.id is null then return null; end if;
  select * into rr from welt_reiche where id = coalesce(pl.reich, 'moosherz');
  nm := case when coalesce(v.name, '') = '' or v.name like 'Dorf von %' then coalesce(pl.name, v.name) else v.name end;
  if nm is distinct from v.name then update villages set name = nm where id = p_v; end if;
  insert into welt_orte (id, name, art, reich, x, y, stil, spezial, haeuser, village_id, landschaft, text, existenz)
  values (oid, nm, 'dorf', coalesce(pl.reich, 'moosherz'), pl.x, pl.y, dorf_stil(v.landschaft), dorf_spezial(v.landschaft),
    0, p_v, v.landschaft, 'Ein junges Dorf – ' || coalesce(rr.name, 'Königreich Moosherz') || '.', 'Hier lebt ' || coalesce((select character_name from profiles where id = v.owner_id), 'jemand') || ' mit den Dorfleuten.')
  on conflict (id) do nothing;
  update welt_plaetze set ort = oid where id = pl.id;
  insert into welt_beziehungen (a, b, art, grund) values (oid, coalesce(rr.sitz, 'moosherz'), 'vasall', 'Untertan von ' || coalesce(rr.herrscher, 'König Ottokar')) on conflict do nothing;
  insert into welt_beziehungen (a, b, art, grund)
    select oid, o.id, 'nachbar', 'Nachbardorf' from welt_orte o where o.village_id is not null and o.id <> oid and sqrt(power(o.x - pl.x, 2) + power(o.y - pl.y, 2)) < 1000 on conflict do nothing;
  return oid;
end $function$;
create or replace function dorf_stil(l text) returns text language sql immutable as $$
  select case coalesce(l, '') when 'hochtal' then 'holz' when 'seeufer' then 'stroh' when 'klamm' then 'schiefer' when 'heide' then 'stroh' when 'urwald' then 'holz' when 'fjord' then 'ziegelrot' else 'stroh' end $$;
create or replace function dorf_spezial(l text) returns text[] language sql immutable as $$
  select case coalesce(l, '') when 'seeufer' then array['fischerei'] when 'fjord' then array['fischerei'] when 'klamm' then array['fels'] when 'hochtal' then array['weide'] when 'urwald' then array['holz'] when 'heide' then array['schafe'] else '{}'::text[] end $$;''')

# ---------- Startregion
REGION_TEXT = {
  'moosherz': 'Das Kernland von König Ottokar: fruchtbare Täler, sichere Straßen, aber die Krone will später den Zehnten. Ein guter Anfang für alle, die in Ruhe aufbauen wollen.',
  'rabenfels': 'Dunkle Tannen und kalte Bäche unter dem Graukamm. Graf Wulfhard ist alt, sein Burgvogt Ragnolf herrscht mit harter Hand, und das Fleckfieber geht um. Viel Holz, viel Gefahr.',
  'salzbund': 'Die Küste der Reeder: Möwen, Salz und Handelsschiffe. Kein König, sondern ein Rat, der vor allem offene Straßen will. Gut für Handel und Fischerei.',
  'ostmark': 'Weinberge und Grenzsteine im Osten. Markgräfin Ysolde schätzt fleißige Leute – doch die Erinnerung an den Grenzkrieg um Kammwacht ist hier lebendig.',
  'nebelmoor': 'Nebel, Schilf und Erlenbrüche im Südosten. Die Moorstämme folgen der Alten vom Moor und trauen Fremden nicht. Wer ihr Vertrauen gewinnt, hat starke Nachbarn.',
}
A('create or replace function startregion_text(r text) returns text language sql immutable as $$ select case r ' +
  ' '.join(f"when '{k}' then '{q(v)}'" for k, v in REGION_TEXT.items()) + ' end $$;')
A(r'''create or replace function startregion_info() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); p profiles;
begin
  if uid is null then return json_build_object('darf', false); end if;
  select * into p from profiles where id = uid;
  return json_build_object('darf', p.startregion is null and exists (select 1 from villages where owner_id = uid and id = mein_dorf(uid)),
    'regionen', (select coalesce(json_agg(json_build_object('reich', r.id, 'name', r.name, 'kurz', r.kurz, 'herrscher', r.herrscher, 'wappen', r.wappen, 'farbe', r.farbe,
        'text', startregion_text(r.id), 'frei', (select count(*) from welt_plaetze w where w.reich = r.id and w.ort is null))
        order by array_position(array['moosherz','rabenfels','salzbund','ostmark','nebelmoor'], r.id)), '[]'::json)
      from welt_reiche r where r.id in ('moosherz','rabenfels','salzbund','ostmark','nebelmoor') and r.aufgeloest is null));
end $$;
create or replace function startregion_waehlen(p_reich text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); p profiles; v villages; oid text; pl welt_plaetze; rr welt_reiche; nm text; altname text;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into p from profiles where id = uid for update;
  if p.startregion is not null then raise exception 'Deine Heimat steht schon fest.'; end if;
  select * into v from villages where owner_id = uid and id = mein_dorf(uid);
  if v.id is null then raise exception 'Du hast kein eigenes Dorf.'; end if;
  select * into rr from welt_reiche where id = p_reich and aufgeloest is null;
  if rr.id is null or p_reich not in ('moosherz','rabenfels','salzbund','ostmark','nebelmoor') then raise exception 'Diese Gegend gibt es nicht.'; end if;
  select * into pl from welt_plaetze where reich = p_reich and ort is null order by random() limit 1;
  if pl.id is null then raise exception 'In dieser Gegend ist gerade kein Platz mehr frei. Wähle eine andere.'; end if;
  oid := coalesce((select id from welt_orte where village_id = v.id), welt_ort_fuer_dorf(v.id));
  altname := (select name from welt_plaetze where ort = oid limit 1);
  update welt_plaetze set ort = null where ort = oid;
  update welt_plaetze set ort = oid where id = pl.id;
  nm := case when v.name like 'Dorf von %' or v.name = altname then pl.name else v.name end;
  update villages set name = nm, landschaft = pl.landschaft where id = v.id;
  update welt_orte set x = pl.x, y = pl.y, reich = p_reich, name = nm, landschaft = pl.landschaft, stil = dorf_stil(pl.landschaft), spezial = dorf_spezial(pl.landschaft),
    text = 'Ein junges Dorf – ' || rr.name || '.' where id = oid;
  update welt_beziehungen set b = rr.sitz, grund = 'Untertan von ' || rr.herrscher where a = oid and art = 'vasall';
  if not found then insert into welt_beziehungen (a, b, art, grund) values (oid, rr.sitz, 'vasall', 'Untertan von ' || rr.herrscher) on conflict do nothing; end if;
  insert into welt_beziehungen (a, b, art, grund)
    select oid, o.id, 'nachbar', 'Nachbardorf' from welt_orte o where o.id <> oid and o.art in ('dorf','stadt','burg','grossstadt') and sqrt(power(o.x - pl.x, 2) + power(o.y - pl.y, 2)) < 700 on conflict do nothing;
  update profiles set startregion = p_reich where id = uid;
  if not exists (select 1 from player_journal where player_id = uid and key = 'auftakt_' || p_reich) then
    insert into player_journal (player_id, kind, key, title, text, status) values (uid, 'auftrag', 'auftakt_' || p_reich, (select titel from quest_templates where id = 'auftakt_' || p_reich),
      'Unser neues Dorf ' || nm || ' liegt im Land von ' || rr.herrscher || '. Die ersten Tage werden zeigen, wie man uns hier aufnimmt.', 'offen');
  end if;
  return json_build_object('ok', true, 'dorf', nm, 'reich', rr.name, 'quest', 'auftakt_' || p_reich,
    'text', 'Eure Karren rollen nach ' || nm || ' – ' || rr.name || '. Hier beginnt eure Geschichte.');
end $$;
revoke all on function startregion_waehlen(text) from anon;
revoke all on function startregion_info() from anon;''')

# ---------- Umziehen: Info, Einziehen mit Regeln, Entscheidung des Dorfmeisters
A(r'''CREATE OR REPLACE FUNCTION public.dorf_einzug_info()
 RETURNS json LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
declare uid uuid := auth.uid(); l json; o welt_orte; p profiles; a dorf_amt; an umzug_antraege; zust text := 'vorsteher'; mname text;
begin
  l := spieler_lage(uid);
  if l->>'zustand' <> 'ort' then return json_build_object('kann', false); end if;
  select * into o from welt_orte where id = l->>'ort';
  if o.art <> 'dorf' then return json_build_object('kann', false, 'grund', 'In ' || o.name || ' kann man sich nicht einfach niederlassen – das geht nur in Dörfern.'); end if;
  select * into p from profiles where id = uid;
  if o.village_id is not null then select * into a from dorf_amt where village_id = o.village_id; end if;
  if a.meister_typ = 'spieler' and a.meister_player is not null and a.meister_player <> uid then
    mname := (select character_name from profiles where id = a.meister_player);
    select * into an from umzug_antraege where player_id = uid and nach_dorf = o.village_id and status in ('offen', 'angenommen', 'abgelehnt')
      and coalesce(entschieden_at, created_at) > now() - interval '7 days' order by id desc limit 1;
    zust := coalesce(an.status, 'noetig');
  end if;
  return json_build_object('kann', true, 'ort', o.id, 'name', o.name, 'jarl', amt_ist_meister(uid, mein_dorf(uid)),
    'spieler', (select coalesce(json_agg(pp.character_name), '[]'::json) from profiles pp where o.village_id is not null and pp.id in (select dorf_spieler(o.village_id)) and pp.id <> uid),
    'zurueck', exists (select 1 from dorf_ansehen da where da.player_id = uid and da.village_id = o.village_id),
    'sperre_bis', case when p.umgezogen_at > now() - interval '14 days' then p.umgezogen_at + interval '14 days' end,
    'zustimmung', zust, 'meister', mname);
end $function$;''')

A(r'''CREATE OR REPLACE FUNCTION public.dorf_einziehen()
 RETURNS json LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
declare uid uuid := auth.uid(); l json; o welt_orte; alt bigint; vid bigint; p profiles; altname text; a dorf_amt; an umzug_antraege; nid bigint; mname text;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  l := spieler_lage(uid);
  if l->>'zustand' <> 'ort' then raise exception 'Um einzuziehen, musst du vor Ort sein.'; end if;
  select * into o from welt_orte where id = l->>'ort';
  if o.art <> 'dorf' then raise exception 'Einziehen geht nur in Dörfer.'; end if;
  if exists (select 1 from beschaeftigung where player_id = uid and ende_at is null) then raise exception 'Du bist gerade beschäftigt.'; end if;
  select * into p from profiles where id = uid for update;
  alt := mein_dorf(uid); altname := (select name from villages where id = alt);
  if o.village_id is not null and o.village_id = alt then raise exception 'Hier wohnst du schon.'; end if;
  -- 14 Tage Sperre nach einem Umzug
  if p.umgezogen_at > now() - interval '14 days' then
    raise exception 'Du bist erst vor kurzem umgezogen. Wieder umziehen kannst du ab dem %.', to_char((p.umgezogen_at + interval '14 days') at time zone 'Europe/Berlin', 'DD.MM. "um" HH24:MI "Uhr"');
  end if;
  -- Zustimmung: Hat ein Spieler das Amt, entscheidet er; sonst der Vorsteher
  if o.village_id is not null then
    select * into a from dorf_amt where village_id = o.village_id;
    if a.meister_typ = 'spieler' and a.meister_player is not null and a.meister_player <> uid then
      mname := (select character_name from profiles where id = a.meister_player);
      select * into an from umzug_antraege where player_id = uid and nach_dorf = o.village_id and status = 'angenommen' and entschieden_at > now() - interval '7 days' order by id desc limit 1;
      if an.id is null then
        if exists (select 1 from umzug_antraege where player_id = uid and nach_dorf = o.village_id and status = 'abgelehnt' and entschieden_at > now() - interval '3 days') then
          raise exception '% hat deine Bitte vor kurzem abgelehnt. Frag in ein paar Tagen noch einmal.', mname;
        end if;
        select id into nid from umzug_antraege where player_id = uid and nach_dorf = o.village_id and status = 'offen' order by id desc limit 1;
        if nid is null then
          insert into umzug_antraege (player_id, von_dorf, nach_dorf) values (uid, alt, o.village_id) returning id into nid;
          perform hinweis_neu(a.meister_player, 'entscheide', p.character_name || ' möchte bei euch wohnen',
            p.character_name || ' ist in ' || o.name || ' und bittet darum, hier einziehen zu dürfen.' || case when altname is not null then ' Bisher wohnt ' || p.character_name || ' in ' || altname || '.' else '' end,
            jsonb_build_object('umzug', nid));
        end if;
        return json_build_object('ok', false, 'wartet', true, 'text', 'Du hast ' || mname || ' gebeten, hier wohnen zu dürfen. Sobald die Antwort da ist, kannst du einziehen – dafür musst du dann hier sein.');
      end if;
      update umzug_antraege set status = 'erledigt' where id = an.id;
    elsif coalesce((select ansehen from dorf_ansehen where player_id = uid and village_id = o.village_id), 0) < 0 then
      raise exception 'Der Vorsteher von % schüttelt den Kopf: „Wir erinnern uns an dich. Such dir ein anderes Dorf.“', o.name;
    end if;
  end if;
  vid := coalesce(o.village_id, dorf_anlegen(o.id));
  if vid = alt then raise exception 'Hier wohnst du schon.'; end if;
  if amt_ist_meister(uid, alt) then
    update dorf_amt set meister_typ = 'vorsteher', meister_player = null, seit = now() where village_id = alt;
    perform eco_log(alt, 'amt', p.character_name || ' hat das Amt des Dorfmeisters niedergelegt und ist fortgezogen.', null, now());
  end if;
  insert into dorf_ansehen (player_id, village_id, ansehen, bis) values (uid, alt, coalesce(p.ansehen, 0), now())
    on conflict (player_id, village_id) do update set ansehen = excluded.ansehen, bis = now();
  update profiles set dorf_id = vid, ansehen = coalesce((select ansehen from dorf_ansehen where player_id = uid and village_id = vid), 0),
    bewohner_seit = now(), umgezogen_at = now(), aufenthalt = null, weg_von = null, weg_ab = null, weg_bis = null, weg_pos = null, dorf_gesehen = now() where id = uid;
  update umzug_antraege set status = 'zurueckgezogen' where player_id = uid and status in ('offen', 'angenommen');
  perform eco_log(alt, 'zuzug', p.character_name || ' ist fortgezogen – nach ' || o.name || '.', null, now());
  perform eco_log(vid, 'zuzug', p.character_name || ' ist aus ' || coalesce(altname, 'der Fremde') || ' zugezogen. Noch kennt ihn hier kaum jemand.', null, now());
  perform amt_init(vid);
  return json_build_object('ok', true, 'dorf', o.name);
end $function$;''')

A(r'''create or replace function umzug_entscheiden(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); an umzug_antraege; nm text; dn text; wer text;
begin
  select * into an from umzug_antraege where id = p_id for update;
  if an.id is null or an.status <> 'offen' then raise exception 'Über diese Bitte ist schon entschieden.'; end if;
  if not amt_ist_meister(uid, an.nach_dorf) then raise exception 'Darüber entscheidet der Dorfmeister.'; end if;
  nm := (select character_name from profiles where id = uid); dn := (select name from villages where id = an.nach_dorf); wer := (select character_name from profiles where id = an.player_id);
  update umzug_antraege set status = case when p_ja then 'angenommen' else 'abgelehnt' end, entschieden_at = now(), entschieden_von = nm where id = an.id;
  perform hinweis_neu(an.player_id, 'info', case when p_ja then 'Du darfst nach ' || dn || ' ziehen' else nm || ' hat abgelehnt' end,
    case when p_ja then nm || ' heißt dich in ' || dn || ' willkommen. Reise hin (falls du nicht mehr dort bist) und zieh unter „Hier wohnen?“ ein. Die Zusage gilt 7 Tage.'
         else nm || ' möchte dich gerade nicht in ' || dn || ' aufnehmen. In ein paar Tagen kannst du noch einmal fragen.' end,
    jsonb_build_object('umzug_antwort', an.id));
  return json_build_object('ok', true, 'text', case when p_ja then wer || ' darf nach ' || dn || ' ziehen.' else 'Du hast ' || wer || ' abgewiesen.' end);
end $$;
create or replace function umzug_offen() returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', a.id, 'name', pp.character_name, 'von', (select name from villages where id = a.von_dorf), 'seit', a.created_at) order by a.id), '[]'::json)
    from umzug_antraege a join profiles pp on pp.id = a.player_id
   where a.status = 'offen' and a.created_at > now() - interval '7 days' and amt_ist_meister(auth.uid(), a.nach_dorf);
$$;
revoke all on function umzug_entscheiden(bigint, boolean) from anon;
revoke all on function umzug_offen() from anon;''')

patch('hochzeit_umzug(boolean)', [("bewohner_seit = now(), aufenthalt = null", "bewohner_seit = now(), umgezogen_at = now(), aufenthalt = null")])
patch('trg_quest_taten()', [("if ((t.art = 'brett' and coalesce(t.schwierigkeit, 1) >= 3) or t.art in ('haupt', 'welt'))",
                             "if ((t.art = 'brett' and coalesce(t.schwierigkeit, 1) >= 3) or (t.art in ('haupt', 'welt') and t.id not like 'auftakt\\_%'))")])

# ---------- Auftaktgeschichten (kurz, eine Entscheidung, kleine Startgaben)
def S(ort, text, opt=None, ende=False, folgen=None):
    d = {'ort': ort, 'text': text}
    if opt is not None: d['optionen'] = [{'text': t, 'weiter': w} for t, w in opt]
    if ende: d['ende'] = True
    if folgen: d['folgen'] = folgen
    return d
def J(key, titel, text): return [key, titel, text]

Q = {}
Q['auftakt_moosherz'] = ('Ein Brief mit dem Hirschsiegel', 'Ein Vogt des Königs bringt euch einen Siedlerbrief.', {
  'start': 'los', 'szenen': {
    'los': S('dorf', 'Die Karren stehen im Halbkreis, die Ochsen grasen am Bach. Euer neues Dorf ist noch kaum mehr als ein Langhaus und ein paar Zelte. Gegen Mittag reitet ein Mann heran, auf dem Mantel der goldene Hirsch: ein Vogt König Ottokars.', [('Ihn am Feuer empfangen', 'vogt')]),
    'vogt': S('dorf', 'Der Vogt entrollt ein Pergament. „Ein Siedlerbrief. Drei Jahre frei von Abgaben. Danach der Zehnte an die Krone – und eure Leute, wenn das Reich sie ruft.“ Hinter dir tuscheln die Siedler.',
              [('Den Brief annehmen und siegeln', 'ende_brief'), ('Um Saatgut und Bretter statt schöner Worte bitten', 'bitte'), ('Ihn freundlich, aber ohne Siegel ziehen lassen', 'ende_frei')]),
    'bitte': S('dorf', 'Der Vogt lacht kurz. „Ihr seid nicht die Ersten, die feilschen.“ Er lässt zwei Säcke Saatgut und einen Stapel Bretter abladen – gegen dein Wort, im Herbst zu zahlen.', [('Einschlagen', 'ende_saat')]),
    'ende_brief': S('dorf', 'Das Siegel trocknet in der Sonne. Ihr steht jetzt unter dem Schutz von Moosherz – mit allem, was dazugehört.', ende=True, folgen={
      'dorf': {'stimmung': 4}, 'chronik': ['auftakt', 'Wir haben den Siedlerbrief König Ottokars gesiegelt.'], 'journal': J('auftakt_moosherz', 'Ein Brief mit dem Hirschsiegel', 'Unser Dorf steht unter dem Schutz der Krone. In drei Jahren will Moosherz den Zehnten.')}),
    'ende_saat': S('dorf', 'Am Abend riecht es nach frischem Holz. Die Säcke stehen trocken im Langhaus.', ende=True, folgen={
      'dorf': {'holz': 30, 'nahrung': 40, 'stimmung': 1}, 'chronik': ['auftakt', 'Der Vogt des Königs hat uns Saatgut und Bretter überlassen.'], 'journal': J('auftakt_moosherz', 'Ein Brief mit dem Hirschsiegel', 'Der Vogt hat uns Saatgut und Bretter überlassen. Im Herbst will er bezahlt werden.')}),
    'ende_frei': S('dorf', 'Der Vogt reitet wortlos davon. Am Abend kommt eine Familie aus dem Nachbartal: „Wir haben gehört, hier redet niemand dem König nach dem Mund.“', ende=True, folgen={
      'dorf': {'stimmung': 2}, 'zuzug': True, 'chronik': ['auftakt', 'Wir haben den Siedlerbrief nicht gesiegelt.'], 'journal': J('auftakt_moosherz', 'Ein Brief mit dem Hirschsiegel', 'Wir haben dem Vogt kein Siegel gegeben. Die Krone wird sich daran erinnern.')}),
  }})
Q['auftakt_rabenfels'] = ('Im Schatten des Raben', 'Die Reiter des Burgvogts kommen, kaum dass die Zelte stehen.', {
  'start': 'los', 'szenen': {
    'los': S('wald', 'Dunkle Tannen, kalter Wind vom Graukamm. Kaum stehen die ersten Zelte, tauchen Reiter in grauen Mänteln auf, auf den Schilden der schwarze Rabe. Ihr Anführer nennt sich Hauptmann des Burgvogts Ragnolf.', [('Ihm entgegengehen', 'hauptmann')]),
    'hauptmann': S('wald', '„Der Graf duldet Siedler“, sagt der Hauptmann. „Aber im Land geht das Fleckfieber um. Wer Kranke versteckt, verliert sein Dorf.“ Er mustert euch. „Habt ihr Kranke dabei?“ Im letzten Karren hustet ein Kind.',
                   [('Die Wahrheit sagen', 'ende_wahr'), ('Ihn mit Gerede über Silberbäche ablenken', 'luege'), ('Ihm Holz für die Grenzwachen anbieten', 'ende_holz')]),
    'luege': S('wald', 'Du redest von Silber in den Bächen und schlechten Wegen. Der Hauptmann hört zu, dann reitet er weiter. Das Kind hustet die ganze Nacht.', [('Am Morgen nach dem Kind sehen', 'ende_luege')]),
    'ende_wahr': S('wald', 'Der Hauptmann nickt langsam. „Ehrlichkeit ist selten hier oben.“ Am nächsten Tag kommen Kräuter aus dem Kloster Morgenstern. Das Kind wird gesund.', ende=True, folgen={
      'dorf': {'stimmung': 5}, 'chronik': ['auftakt', 'Wir haben Ragnolfs Hauptmann die Wahrheit gesagt – und Hilfe bekommen.'], 'journal': J('auftakt_rabenfels', 'Im Schatten des Raben', 'Ragnolfs Hauptmann kennt uns als ehrliche Leute.')}),
    'ende_holz': S('wald', 'Die Reiter laden die Stämme auf. Der Hauptmann wirft dir beim Gehen etwas zu. „Für die Ehrlichkeit des Handels.“', ende=True, folgen={
      'dorf': {'holz': -10, 'stimmung': 2}, 'beute': {'text': 'Der Hauptmann lässt etwas zurück.', 'stufe': 1, 'chance': 0.8}, 'chronik': ['auftakt', 'Wir haben den Grenzwachen von Rabenfels Holz gegeben.'], 'journal': J('auftakt_rabenfels', 'Im Schatten des Raben', 'Die Grenzwachen des Grafen haben unser Holz genommen – und lassen uns in Ruhe.')}),
    'ende_luege': S('wald', 'Es war nur eine Erkältung. Diesmal ist es gut gegangen. Aber in Rabenfels vergisst man nichts.', ende=True, folgen={
      'dorf': {'stimmung': 1}, 'chronik': ['auftakt', 'Wir haben Ragnolfs Hauptmann belogen.'], 'journal': J('auftakt_rabenfels', 'Im Schatten des Raben', 'Wir haben dem Hauptmann nicht die Wahrheit gesagt. Hoffentlich erfährt er es nie.')}),
  }})
Q['auftakt_salzbund'] = ('Salz und Segel', 'Händler aus Salzwacht warten schon am Strand.', {
  'start': 'los', 'szenen': {
    'los': S('fluss', 'Salzluft, Möwen, der Wind zerrt an den Planen. Am Strand liegt ein Fischerboot kieloben. Zwei Händler aus Salzwacht warten schon, als hätten sie gewusst, dass ihr kommt.', [('Zu ihnen gehen', 'handel')]),
    'handel': S('fluss', '„Der Rat der Reeder will offene Straßen“, sagt die Ältere. „Wir bauen euch einen Steg und kaufen euren Fisch. Dafür nimmt bei euch nie ein Zöllner einen Pfennig von unseren Wagen.“',
                [('Einschlagen', 'ende_handel'), ('Einen besseren Preis verlangen', 'feilschen'), ('Lieber das Boot flicken und selbst fischen', 'ende_boot')]),
    'feilschen': S('fluss', 'Die Ältere lacht und rechnet mit den Fingern. „Gut. Ein Fass Salzfisch obendrauf – aber dann hält euer Wort.“', [('Abgemacht', 'ende_feilsch')]),
    'ende_handel': S('fluss', 'Schon am nächsten Morgen rammen Arbeiter aus Salzwacht die ersten Pfähle in den Sand.', ende=True, folgen={
      'dorf': {'waren': 15, 'stimmung': 2}, 'chronik': ['auftakt', 'Wir haben mit dem Salzbund offene Straßen vereinbart.'], 'journal': J('auftakt_salzbund', 'Salz und Segel', 'Salzwacht baut uns einen Steg. Dafür bleiben unsere Straßen zollfrei.')}),
    'ende_feilsch': S('fluss', 'Das Fass riecht streng, aber es füllt die Vorratskammer für Wochen.', ende=True, folgen={
      'dorf': {'nahrung': 50, 'waren': 8}, 'chronik': ['auftakt', 'Wir haben mit den Reedern gut verhandelt.'], 'journal': J('auftakt_salzbund', 'Salz und Segel', 'Die Reeder halten uns für zähe Händler. Das kann noch nützlich sein.')}),
    'ende_boot': S('fluss', 'Mit Pech und Brettern ist das Boot bald wieder dicht. Beim Umdrehen findet ihr etwas im Sand darunter.', ende=True, folgen={
      'dorf': {'holz': -5, 'nahrung': 30}, 'beute': {'text': 'Unter dem Boot lag etwas im Sand.', 'stufe': 1, 'chance': 0.6}, 'chronik': ['auftakt', 'Wir fischen selbst – ohne die Reeder.'], 'journal': J('auftakt_salzbund', 'Salz und Segel', 'Wir haben das alte Boot geflickt. Die Händler aus Salzwacht kommen bestimmt wieder.')}),
  }})
Q['auftakt_ostmark'] = ('Wein und Grenzsteine', 'Ein alter Winzer kommt mit einem Krug den Weg herauf.', {
  'start': 'los', 'szenen': {
    'los': S('feld', 'Sanfte Hügel, Rebstöcke an den Hängen, im Norden die grauen Zacken des Ostkamms. Ein alter Winzer kommt mit einem Krug den Weg herauf.', [('Ihn begrüßen', 'winzer')]),
    'winzer': S('feld', '„Willkommen in der Mark. Die Markgräfin mag fleißige Leute.“ Er schenkt ein. „Nur eins: Fragt hier niemanden nach Kammwacht. Die Moosherzer haben damals eine Scheune angezündet – mit Menschen darin.“',
                [('Zuhören, was damals geschah', 'erzaehlt'), ('Auf Markgräfin Ysolde anstoßen', 'ende_toast'), ('Um Rebstöcke für euer Dorf bitten', 'ende_reben')]),
    'erzaehlt': S('feld', 'Er erzählt lange und leise. Von seinem Bruder, der nicht heimkam, und von Soldaten, die nie darüber reden. Am Ende wischt er sich über die Augen. „Danke, dass ihr zugehört habt.“', [('Ihm die Hand reichen', 'ende_zuhoeren')]),
    'ende_toast': S('feld', 'Der Wein ist herb und gut. Der Alte lacht zum ersten Mal.', ende=True, folgen={
      'dorf': {'stimmung': 4}, 'chronik': ['auftakt', 'Wir haben in der Ostmark auf die Markgräfin angestoßen.'], 'journal': J('auftakt_ostmark', 'Wein und Grenzsteine', 'Die Leute in der Mark sind herzlich – solange niemand von Kammwacht spricht.')}),
    'ende_reben': S('feld', 'Am nächsten Tag bringt er einen Karren voller Setzlinge und Pfähle.', ende=True, folgen={
      'dorf': {'nahrung': 30, 'holz': 10}, 'chronik': ['auftakt', 'Ein alter Winzer hat uns Reben geschenkt.'], 'journal': J('auftakt_ostmark', 'Wein und Grenzsteine', 'Wir haben die ersten Reben gesetzt. In ein paar Jahren gibt es eigenen Wein.')}),
    'ende_zuhoeren': S('feld', 'Ein paar Tage später steht sein Enkel vor eurem Langhaus. „Großvater sagt, bei euch hört man einander zu.“', ende=True, folgen={
      'dorf': {'stimmung': 2}, 'zuzug': True, 'chronik': ['auftakt', 'Wir haben dem alten Winzer zugehört.'], 'journal': J('auftakt_ostmark', 'Wein und Grenzsteine', 'Der Winzer hat uns vom Grenzkrieg erzählt. Sein Enkel lebt jetzt bei uns.')}),
  }})
Q['auftakt_nebelmoor'] = ('Unter der Unke', 'Leute vom Moorstamm stehen schweigend zwischen den Erlen.', {
  'start': 'los', 'szenen': {
    'los': S('wald', 'Nebel liegt über dem Schilf, irgendwo ruft eine Unke. Kaum brennt das erste Feuer, stehen sie zwischen den Erlen: Leute vom Moorstamm, schweigend, die Speere in der Hand.', [('Langsam aufstehen', 'stamm')]),
    'stamm': S('wald', 'Eine junge Frau tritt vor. „Die Alte vom Moor will wissen, ob ihr Gäste seid oder Diebe. Gäste fragen, bevor sie Torf stechen.“',
               [('Um Erlaubnis bitten und Geschenke anbieten', 'ende_gast'), ('Erklären, dass ihr das Land rechtmäßig besiedelt', 'koenig'), ('Sie ans Feuer einladen', 'ende_feuer')]),
    'koenig': S('wald', 'Ihr Blick wird kalt. „Rechtmäßig? Wer hat euch das Moor gegeben? Kein König war je hier.“ Die Speere senken sich nicht. Dann verschwinden sie im Nebel.', [('Ihnen nachsehen', 'ende_koenig')]),
    'ende_gast': S('wald', 'Die Frau nimmt die Geschenke und nickt. „Ihr dürft Torf stechen – am Rand, nicht in der Mitte.“', ende=True, folgen={
      'dorf': {'holz': -5, 'stimmung': 3}, 'chronik': ['auftakt', 'Die Alte vom Moor duldet uns als Gäste.'], 'journal': J('auftakt_nebelmoor', 'Unter der Unke', 'Die Moorleute dulden uns als Gäste. Torf stechen wir nur am Rand.')}),
    'ende_feuer': S('wald', 'Sie zögert, dann setzt sie sich. Sie redet die halbe Nacht – und am Morgen ist sie immer noch da. „Bei euch ist es wärmer als bei der Alten.“', ende=True, folgen={
      'dorf': {'stimmung': 2}, 'zuzug': True, 'chronik': ['auftakt', 'Eine junge Frau vom Moorstamm ist bei uns geblieben.'], 'journal': J('auftakt_nebelmoor', 'Unter der Unke', 'Eine junge Frau vom Moorstamm lebt jetzt bei uns. Was sagt wohl die Alte dazu?')}),
    'ende_koenig': S('wald', 'Die Nacht bleibt still. Aber am Morgen fehlt ein Sack Gerste.', ende=True, folgen={
      'dorf': {'nahrung': -15}, 'chronik': ['auftakt', 'Die Moorleute misstrauen uns.'], 'journal': J('auftakt_nebelmoor', 'Unter der Unke', 'Die Moorleute halten uns für Landräuber. Das müssen wir ändern.')}),
  }})

vals = []
for qid, (titel, kurz, d) in Q.items():
    reich = qid.split('_', 1)[1]
    vals.append(f"('{qid}', 'haupt', '{q(titel)}', '{q(kurz)}', '{q(kurz)}', '{q(json.dumps(d, ensure_ascii=False))}'::jsonb, '{q(json.dumps({'wissen': qid}))}'::jsonb)")
A('insert into quest_templates (id, art, titel, beschreibung, kurz, def, voraussetzung) values\n' + ',\n'.join(vals) +
  '\non conflict (id) do update set art = excluded.art, titel = excluded.titel, beschreibung = excluded.beschreibung, kurz = excluded.kurz, def = excluded.def, voraussetzung = excluded.voraussetzung;')
OUT.write_text('-- 093: Mehrspieler-Grundlagen (erzeugt von tools/m093.py)\n' + '\n'.join(_p))
