# Erzeugt migrations/109_ki_herrscher.sql
# KI-Herrscher: Jeder Herrscher eines KI-Reichs hat ein Wesen (Ehrgeiz, Ehre, Gier, Vorsicht, Misstrauen) und trifft
# etwa einmal am Tag selbst eine Entscheidung: Forderungen an Spielerdörfer (Antwort per Knopf), Lohn für Treue,
# Strafe für Verweigerung, Edikte für das ganze Reich, Bündnisse, Rivalitäten, selten Krieg, Frieden wenn es schlecht läuft.
# Spielerdörfer haben bei jedem Herrscher eine Gunst (Moosherz: die bekannte Königsgunst).
# Fassung 2 (08.12. nachmittags, Wunsch von Thomas): Herrscher kümmern sich kaum um kleine Dörfer. Sie handeln nur alle
# 2–4 Tage und melden sich bei einem Dorf höchstens alle 14 Tage – und nur, wenn es ihnen auffällt (Kriegshilfe, Ruhm)
# oder wenn ein Spieler ihnen einen Ort erobert hat (dann eine persönliche Drohung).
import json, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '109_ki_herrscher.sql'
_p.clear()
A = _p.append

def q(s): return "'" + s.replace("'", "''") + "'"
PERSONAS = [
 # name, ehrgeiz, ehre, gier, vorsicht, misstrauen, wesen
 ('König Ottokar', .55, .8, .35, .55, .7, 'Alt, krank und stolz. Will Kammwacht zurück, bevor er stirbt, und traut Rabenfels kein Wort.'),
 ('Der Thronrat', .3, .5, .5, .8, .6, 'Zerstritten und vorsichtig. Keiner will der Erste sein, der einen Fehler macht.'),
 ('Königin Adela', .45, .8, .25, .6, .5, 'Jung und gerecht. Die Kanzlerin flüstert ihr jede Antwort ein.'),
 ('König Ansgar', .9, .2, .7, .3, .7, 'Ehrgeizig, gierig und ohne Skrupel. Wer ihm nützt, steigt auf; wer nicht, verschwindet.'),
 ('Graf Wulfhard der Graue', .3, .6, .4, .7, .8, 'Alt und müde. Hinter geschlossenen Grenzen wartet er auf das Ende des Fiebers.'),
 ('Burgvogt Ragnolf', .9, .15, .6, .4, .9, 'Kalt, ehrgeizig und misstrauisch. Er regiert mit Silber und Angst.'),
 ('Graf Ragnolf', .9, .15, .6, .4, .9, 'Kalt, ehrgeizig und misstrauisch. Er regiert mit Silber und Angst.'),
 ('Ragnolf der Rabe', .9, .15, .6, .4, .9, 'Kalt, ehrgeizig und misstrauisch. Er regiert mit Silber und Angst.'),
 ('Gräfin Gerlinde', .5, .85, .3, .5, .5, 'Entschlossen und gerecht – und hart gegen jeden, der sie einmal verraten hat.'),
 ('Markgräfin Ysolde', .7, .5, .55, .5, .6, 'Klug, berechnend und geduldig. Sie vergisst weder Freunde noch Feinde.'),
 ('Der Rat der Reeder', .3, .5, .85, .8, .5, 'Will offene Straßen und volle Kassen. Krieg ist schlecht fürs Geschäft.'),
 ('Die Alte vom Moor', .2, .6, .3, .75, .9, 'Verschlossen und misstrauisch gegen alles, was nicht aus dem Moor kommt.'),
]

A(r'''create table if not exists herrscher_personas (name text primary key, ehrgeiz numeric not null, ehre numeric not null, gier numeric not null, vorsicht numeric not null, misstrauen numeric not null, wesen text);
create table if not exists herrscher_stand (reich text primary key, name text, naechste_tat timestamptz, letzte_tat timestamptz, letzte_art text);
create table if not exists herrscher_gunst (village_id bigint not null, reich text not null, wert int not null default 50, primary key (village_id, reich));
create table if not exists herrscher_anliegen (id bigserial primary key, reich text not null, herrscher text, village_id bigint not null, art text not null, titel text not null, text text not null,
  optionen jsonb not null, status text not null default 'offen', wahl text, wer uuid, at timestamptz not null default now(), bis timestamptz not null, ergebnis text);
create table if not exists herrscher_taten (id bigserial primary key, reich text not null, herrscher text, art text not null, text text not null, at timestamptz not null default now());
alter table herrscher_personas enable row level security; alter table herrscher_stand enable row level security; alter table herrscher_gunst enable row level security;
alter table herrscher_anliegen enable row level security; alter table herrscher_taten enable row level security;
create index if not exists herrscher_anliegen_offen on herrscher_anliegen (status, bis);
alter table herrscher_anliegen add column if not exists ziel_player uuid;
alter table herrscher_anliegen add column if not exists ort text;
create table if not exists herrscher_kontakt (village_id bigint primary key, at timestamptz not null);
alter table herrscher_kontakt enable row level security;''')
A('insert into herrscher_personas (name, ehrgeiz, ehre, gier, vorsicht, misstrauen, wesen) values\n' + ',\n'.join(
  f"({q(n)}, {a}, {b}, {c}, {d}, {e}, {q(w)})" for n, a, b, c, d, e, w in PERSONAS) +
  '\non conflict (name) do update set ehrgeiz = excluded.ehrgeiz, ehre = excluded.ehre, gier = excluded.gier, vorsicht = excluded.vorsicht, misstrauen = excluded.misstrauen, wesen = excluded.wesen;')

A(r'''-- Wesen eines Herrschers (bekannte Figuren aus dem Kanon, sonst aus dem Namen abgeleitet)
create or replace function herrscher_wesen(p_reich text) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare nm text; pe herrscher_personas; h text;
begin
  nm := (select herrscher from welt_reiche where id = p_reich);
  select * into pe from herrscher_personas where name = nm;
  if pe.name is not null then
    return jsonb_build_object('name', nm, 'ehrgeiz', pe.ehrgeiz, 'ehre', pe.ehre, 'gier', pe.gier, 'vorsicht', pe.vorsicht, 'misstrauen', pe.misstrauen, 'wesen', pe.wesen);
  end if;
  h := md5(coalesce(nm, p_reich));
  return jsonb_build_object('name', nm,
    'ehrgeiz', round((0.25 + ('x' || substr(h, 1, 2))::bit(8)::int / 255.0 * 0.6)::numeric, 2), 'ehre', round((0.25 + ('x' || substr(h, 3, 2))::bit(8)::int / 255.0 * 0.6)::numeric, 2),
    'gier', round((0.25 + ('x' || substr(h, 5, 2))::bit(8)::int / 255.0 * 0.6)::numeric, 2), 'vorsicht', round((0.25 + ('x' || substr(h, 7, 2))::bit(8)::int / 255.0 * 0.6)::numeric, 2),
    'misstrauen', round((0.25 + ('x' || substr(h, 9, 2))::bit(8)::int / 255.0 * 0.6)::numeric, 2), 'wesen', null);
end $$;

create or replace function herrscher_worte(w jsonb) returns text language sql immutable as $$
  select coalesce(nullif(concat_ws(', ',
    case when (w->>'ehrgeiz')::numeric >= 0.7 then 'ehrgeizig' when (w->>'ehrgeiz')::numeric <= 0.3 then 'wenig ehrgeizig' end,
    case when (w->>'ehre')::numeric >= 0.7 then 'ehrenhaft' when (w->>'ehre')::numeric <= 0.3 then 'skrupellos' end,
    case when (w->>'gier')::numeric >= 0.7 then 'habgierig' end,
    case when (w->>'vorsicht')::numeric >= 0.7 then 'vorsichtig' when (w->>'vorsicht')::numeric <= 0.35 then 'kühn' end,
    case when (w->>'misstrauen')::numeric >= 0.75 then 'misstrauisch' end), ''), 'schwer zu durchschauen') $$;

create or replace function herrscher_gunst_wert(p_v bigint, p_reich text) returns int language sql stable security definer set search_path = public as $$
  select case when p_reich = 'moosherz' then coalesce((select koenig_gunst from dorf_amt where village_id = p_v), 50)
              else coalesce((select wert from herrscher_gunst where village_id = p_v and reich = p_reich), 50) end $$;

create or replace function herrscher_gunst_add(p_v bigint, p_reich text, p_d int) returns void language plpgsql security definer set search_path = public as $$
begin
  if coalesce(p_d, 0) = 0 then return; end if;
  if p_reich = 'moosherz' then perform amt_init(p_v); update dorf_amt set koenig_gunst = greatest(0, least(100, koenig_gunst + p_d)) where village_id = p_v;
  else insert into herrscher_gunst (village_id, reich, wert) values (p_v, p_reich, greatest(0, least(100, 50 + p_d)))
       on conflict (village_id, reich) do update set wert = greatest(0, least(100, herrscher_gunst.wert + p_d)); end if;
end $$;

create or replace function herrscher_haltung(p_g int, p_name text) returns text language sql immutable as $$
  select coalesce(p_name, 'Der Herrscher') || case when p_g >= 80 then ' hält große Stücke auf euch' when p_g >= 60 then ' ist euch gewogen' when p_g >= 40 then ' beobachtet euch'
    when p_g >= 20 then ' ist verstimmt' else ' ist erzürnt' end $$;

-- Wer im Dorf antwortet: der Dorfmeister, sonst alle Spieler des Dorfes
create or replace function herrscher_empfaenger(p_v bigint) returns setof uuid language sql stable security definer set search_path = public as $$
  select x from dorf_spieler(p_v) x where x = (select meister_player from dorf_amt where village_id = p_v and meister_typ = 'spieler')
  union all
  select x from dorf_spieler(p_v) x where not exists (select 1 from dorf_amt a where a.village_id = p_v and a.meister_typ = 'spieler' and a.meister_player in (select dorf_spieler(p_v))) $$;

create or replace function herrscher_bote(p_reich text) returns text language sql stable security definer set search_path = public as $$
  select case p_reich when 'moosherz' then 'Ein Reiter in Grün und Gold bringt einen Brief mit dem goldenen Hirsch.'
    when 'rabenfels' then 'Ein Bote mit schwarzem Wachs und Rabensiegel steht am Tor.'
    when 'ostmark' then 'Ein Gesandter mit der roten Traube von Brandenstein hält vor dem Langhaus.'
    when 'salzbund' then 'Ein Schreiber des Reederrats kommt mit einem Wagen voller Salzfässer – und einer Rechnung.'
    when 'nebelmoor' then 'Eine verhüllte Frau aus dem Moor steht plötzlich am Brunnen.'
    else 'Ein Bote von ' || krieg_reich_name(p_reich) || ' bringt einen Brief.' end $$;

create or replace function herrscher_tat(p_reich text, p_art text, p_text text, p_gross int default 0, p_ort text default null) returns void language plpgsql security definer set search_path = public as $$
begin
  insert into herrscher_taten (reich, herrscher, art, text) values (p_reich, (select herrscher from welt_reiche where id = p_reich), p_art, p_text);
  if p_gross > 0 then
    perform welt_tat_neu('herrscher', coalesce(p_ort, (select sitz from welt_reiche where id = p_reich)), split_part(p_text, '. ', 1), p_text, null, p_gross, null, jsonb_build_object('reich', p_reich, 'art', p_art));
  end if;
end $$;

-- Meldet sich ein Herrscher, ist für 14 Tage Ruhe (gilt für alle Herrscher zusammen)
create or replace function herrscher_kontakt_frei(p_v bigint) returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select at from herrscher_kontakt where village_id = p_v), '-infinity') < now() - interval '14 days' $$;
create or replace function herrscher_kontakt_setzen(p_v bigint) returns void language sql security definer set search_path = public as $$
  insert into herrscher_kontakt (village_id, at) values (p_v, now()) on conflict (village_id) do update set at = now() $$;

-- Fällt ein Dorf dem Herrscher auf? Kriegshilfe der letzten 21 Tage (eigene Leute oder geschickte Bewaffnete) und Ruhm
create or replace function herrscher_bedeutung(p_v bigint, p_reich text) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare kh int; rm int; vn text := (select name from villages where id = p_v);
begin
  kh := (select count(distinct s.id) from schlachten s join schlacht_teilnehmer t on t.schlacht_id = s.id
          where coalesce(s.krieg_id, s.krieg_beitrag) is not null and s.erstellt > now() - interval '21 days' and t.abgezogen is null
            and (t.player_id in (select dorf_spieler(p_v)) or (t.typ = 'ort' and t.herkunft = vn)) and sch_seite_reich(s.id, t.seite) = p_reich);
  rm := coalesce((select max(p.ruhm) from profiles p where p.id in (select dorf_spieler(p_v))), 0);
  return jsonb_build_object('kriegshilfe', kh, 'ruhm', rm, 'wert', kh * 10 + rm / 2);
end $$;

-- Persönliche Drohung an den Spieler, der dem Herrscher einen Ort genommen hat
create or replace function herrscher_drohung(p_reich text, p_ort text, w jsonb) returns bigint language plpgsql security definer set search_path = public as $$
declare hn text := w->>'name'; o welt_orte; vid bigint; v_titel text; txt text; opt jsonb; aid bigint;
begin
  select * into o from welt_orte where id = p_ort; if o.herr is null then return null; end if;
  vid := mein_dorf(o.herr); if vid is null then return null; end if;
  v_titel := hn || ' will ' || o.name || ' zurück';
  txt := herrscher_bote(p_reich) || ' Der Brief ist an dich persönlich gerichtet: „' || o.name || ' gehört zu ' || krieg_reich_name(p_reich) || '. Ihr habt es mit dem Schwert genommen. Zahlt Tribut – oder das Land wird euch nie gehorchen.“';
  opt := jsonb_build_array(
    jsonb_build_array('ja', 'Tribut zahlen (6 Waren, 10 Vorräte) – das beruhigt ' || o.name, jsonb_build_object('res', jsonb_build_object('waren', -6, 'nahrung', -10), 'gunst', 10, 'unruhe', jsonb_build_object('ort', o.id, 'd', -10))),
    jsonb_build_array('halb', 'Verhandeln (3 Waren)', jsonb_build_object('res', jsonb_build_object('waren', -3), 'gunst', 3)),
    jsonb_build_array('nein', 'Trotzen – ' || o.name || ' bleibt meins', jsonb_build_object('gunst', -15, 'unruhe', jsonb_build_object('ort', o.id, 'd', 15))));
  insert into herrscher_anliegen (reich, herrscher, village_id, art, titel, text, optionen, bis, ziel_player, ort)
  values (p_reich, hn, vid, 'drohung', v_titel, txt, opt, now() + interval '2 days', o.herr, o.id) returning id into aid;
  perform hinweis_neu(o.herr, 'entscheide', v_titel, txt || ' Antwort bis ' || to_char((now() + interval '2 days') at time zone 'Europe/Berlin', 'DD.MM., HH24:MI') || ' Uhr – wer schweigt, trotzt.',
    jsonb_build_object('herrscher', aid, 'optionen', (select jsonb_agg(jsonb_build_array(x->>0, x->>1)) from jsonb_array_elements(opt) x)));
  perform herrscher_tat(p_reich, 'drohung', hn || ' verlangt Tribut für ' || o.name || '.');
  return aid;
end $$;

-- Eine Forderung an ein Spielerdorf
create or replace function herrscher_forderung(p_reich text, p_v bigint, w jsonb) returns bigint language plpgsql security definer set search_path = public as $$
declare hn text := w->>'name'; bew int; fak numeric; feind text; was text; n int; v_titel text; txt text; opt jsonb; aid bigint; u uuid;
begin
  bew := coalesce((select (rates->>'bewohner')::int from village_eco where village_id = p_v), 10);
  fak := 1 + ((w->>'gier')::numeric - 0.5) * 0.6 - ((w->>'ehre')::numeric - 0.5) * 0.3;
  feind := (select case when k.a_reich = p_reich then krieg_reich_name(k.b_reich) else krieg_reich_name(k.a_reich) end from welt_kriege k where k.status = 'aktiv' and p_reich in (k.a_reich, k.b_reich) limit 1);
  perform herrscher_kontakt_setzen(p_v);
  was := case when feind is not null and ((herrscher_bedeutung(p_v, p_reich)->>'kriegshilfe')::int >= 1 or random() < 0.3) then 'leute' else (array['korn', 'holz', 'waren', 'huldigung'])[1 + floor(random() * 4)::int] end;
  if was = 'korn' then
    n := greatest(6, round((6 + bew * 0.5) * fak)::int); v_titel := 'Korn für die Speicher';
    txt := herrscher_bote(p_reich) || ' ' || hn || ' verlangt ' || n || ' Vorräte für die Speicher des Reichs. „Der Winter wird lang, und wer gibt, dem wird gegeben.“';
    opt := jsonb_build_array(jsonb_build_array('ja', 'Zahlen (' || n || ' Vorräte)', jsonb_build_object('res', jsonb_build_object('nahrung', -n), 'gunst', 8)),
                             jsonb_build_array('halb', 'Verhandeln – die Hälfte', jsonb_build_object('res', jsonb_build_object('nahrung', -(n / 2)), 'gunst', 2)),
                             jsonb_build_array('nein', 'Ablehnen', jsonb_build_object('gunst', -10)));
  elsif was = 'holz' then
    n := greatest(8, round((8 + bew * 0.6) * fak)::int); v_titel := 'Holz für die Wehr';
    txt := herrscher_bote(p_reich) || ' ' || hn || ' lässt Palisaden und Wachtürme an den Grenzen verstärken. Euer Dorf soll ' || n || ' Holz liefern.';
    opt := jsonb_build_array(jsonb_build_array('ja', 'Liefern (' || n || ' Holz)', jsonb_build_object('res', jsonb_build_object('holz', -n), 'gunst', 8)),
                             jsonb_build_array('halb', 'Verhandeln – die Hälfte', jsonb_build_object('res', jsonb_build_object('holz', -(n / 2)), 'gunst', 2)),
                             jsonb_build_array('nein', 'Ablehnen', jsonb_build_object('gunst', -10)));
  elsif was = 'waren' then
    n := greatest(3, round((3 + bew * 0.2) * fak)::int); v_titel := 'Die Steuer';
    txt := herrscher_bote(p_reich) || ' ' || hn || ' erhebt eine Steuer: ' || n || ' Waren – „für Straßen, Brücken und den Frieden, den ihr genießt“.';
    opt := jsonb_build_array(jsonb_build_array('ja', 'Zahlen (' || n || ' Waren)', jsonb_build_object('res', jsonb_build_object('waren', -n), 'gunst', 8)),
                             jsonb_build_array('halb', 'Verhandeln – die Hälfte', jsonb_build_object('res', jsonb_build_object('waren', -greatest(1, n / 2)), 'gunst', 2)),
                             jsonb_build_array('nein', 'Ablehnen', jsonb_build_object('gunst', -10)));
  elsif was = 'leute' then
    v_titel := 'Waffen für den Krieg';
    txt := herrscher_bote(p_reich) || ' ' || hn || ' führt Krieg gegen ' || feind || '. Jedes Dorf soll Bewaffnete stellen und Proviant mitgeben.';
    opt := jsonb_build_array(jsonb_build_array('ja', 'Bewaffnete schicken (6 Vorräte, die Leute murren)', jsonb_build_object('res', jsonb_build_object('nahrung', -6, 'stimmung', -2), 'gunst', 12)),
                             jsonb_build_array('halb', 'Nur Proviant schicken (4 Vorräte)', jsonb_build_object('res', jsonb_build_object('nahrung', -4), 'gunst', 4)),
                             jsonb_build_array('nein', 'Ablehnen – unsere Leute bleiben daheim', jsonb_build_object('gunst', -12, 'res', jsonb_build_object('stimmung', 1))));
  else
    v_titel := 'Ein Geschenk zur Huldigung';
    txt := herrscher_bote(p_reich) || ' ' || hn || ' feiert einen Festtag bei Hofe. Wer dem Reich treu ist, schickt ein Geschenk.';
    opt := jsonb_build_array(jsonb_build_array('ja', 'Ein Geschenk schicken (3 Waren)', jsonb_build_object('res', jsonb_build_object('waren', -3), 'gunst', 6)),
                             jsonb_build_array('halb', 'Einen Brief voller schöner Worte schicken', jsonb_build_object('gunst', 1)),
                             jsonb_build_array('nein', 'Nichts schicken', jsonb_build_object('gunst', -5)));
  end if;
  insert into herrscher_anliegen (reich, herrscher, village_id, art, titel, text, optionen, bis)
  values (p_reich, hn, p_v, was, v_titel, txt, opt, now() + interval '2 days') returning id into aid;
  for u in select herrscher_empfaenger(p_v) loop
    perform hinweis_neu(u, 'entscheide', v_titel, txt || ' Antwort bis ' || to_char((now() + interval '2 days') at time zone 'Europe/Berlin', 'DD.MM., HH24:MI') || ' Uhr – wer schweigt, hat abgelehnt.',
      jsonb_build_object('herrscher', aid, 'optionen', (select jsonb_agg(jsonb_build_array(o->>0, o->>1)) from jsonb_array_elements(opt) o)));
  end loop;
  perform herrscher_tat(p_reich, 'forderung', hn || ' fordert von ' || (select name from villages where id = p_v) || ': ' || v_titel || '.');
  return aid;
end $$;

-- Antwort auf eine Forderung anwenden (auch beim Verfallen)
create or replace function herrscher_anwenden(p_id bigint, p_wahl text, p_wer uuid, p_verfallen boolean) returns text language plpgsql security definer set search_path = public as $$
declare a herrscher_anliegen; o jsonb; f jsonb; txt text; g int;
begin
  select * into a from herrscher_anliegen where id = p_id for update;
  if a.id is null or a.status <> 'offen' then return null; end if;
  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1); if o is null then raise exception 'Diese Antwort gibt es nicht.'; end if;
  f := o->2;
  if f ? 'res' then perform eco_add(a.village_id, f->'res'); end if;
  perform herrscher_gunst_add(a.village_id, a.reich, coalesce((f->>'gunst')::int, 0));
  if f ? 'unruhe' then update welt_orte set unruhe = greatest(0, least(100, coalesce(unruhe, 0) + (f->'unruhe'->>'d')::int)) where id = f->'unruhe'->>'ort'; end if;
  g := herrscher_gunst_wert(a.village_id, a.reich);
  txt := case when p_verfallen then 'Niemand hat geantwortet – am Hof gilt das als Absage. '
              when p_wahl = 'ja' then 'Der Bote reitet zufrieden ab. '
              when p_wahl = 'halb' then 'Der Bote verzieht das Gesicht, nimmt aber, was er bekommt. '
              else 'Der Bote notiert die Absage mit spitzer Feder. Das wird man sich am Hof merken. ' end || herrscher_haltung(g, a.herrscher) || '.';
  update herrscher_anliegen set status = case when p_verfallen then 'verfallen' else 'beantwortet' end, wahl = p_wahl, wer = p_wer, ergebnis = txt where id = p_id;
  update hinweise set erledigt = true where ref->>'herrscher' = p_id::text;
  perform eco_log(a.village_id, 'amt', a.titel || ': ' || case when p_verfallen then 'unbeantwortet' else (o->>1) end || '. ' || txt);
  return txt;
end $$;

create or replace function herrscher_antwort(p_id bigint, p_wahl text) returns json language plpgsql security definer set search_path = public as $$
declare ich uuid := auth.uid(); a herrscher_anliegen; txt text;
begin
  select * into a from herrscher_anliegen where id = p_id;
  if a.id is null then raise exception 'Dieses Anliegen gibt es nicht.'; end if;
  if a.status <> 'offen' then raise exception 'Darauf hat schon jemand geantwortet.'; end if;
  if a.ziel_player is not null and a.ziel_player <> ich then raise exception 'Dieser Brief ist nicht an dich gerichtet.'; end if;
  if a.ziel_player is null and not exists (select 1 from herrscher_empfaenger(a.village_id) x where x = ich) then raise exception 'Darauf antwortet der Dorfmeister.'; end if;
  txt := herrscher_anwenden(p_id, p_wahl, ich, false);
  return json_build_object('ok', true, 'text', txt);
end $$;

-- Eine Entscheidung eines Herrschers
create or replace function herrscher_handeln(p_reich text) returns text language plpgsql security definer set search_path = public as $$
declare w jsonb := herrscher_wesen(p_reich); hn text; sitz_r text; kandidaten text[] := '{}'; gewichte numeric[] := '{}'; summe numeric := 0; z numeric; i int; wahl text;
        v_ziel bigint; v_lohn bigint; v_strafe bigint; v_drohort text; partner text; rivale text; feind_k welt_kriege; im_krieg boolean; verliert boolean; txt text; nvs bigint[];
begin
  hn := w->>'name'; sitz_r := (select sitz from welt_reiche where id = p_reich);
  if sitz_r is null then return null; end if;
  nvs := array(select o.village_id from welt_orte o where o.reich = p_reich and o.village_id is not null and exists (select 1 from dorf_spieler(o.village_id)));
  select * into feind_k from welt_kriege k where k.status = 'aktiv' and p_reich in (k.a_reich, k.b_reich) limit 1;
  im_krieg := feind_k.id is not null;
  verliert := im_krieg and ((feind_k.a_reich = p_reich and feind_k.siege_a < feind_k.siege_b) or (feind_k.b_reich = p_reich and feind_k.siege_b < feind_k.siege_a) or feind_k.beginn < now() - interval '8 days');
  -- Kleine Dörfer interessieren einen Herrscher kaum: Er meldet sich nur bei Dörfern, die ihm auffallen, und höchstens alle 14 Tage
  v_ziel := (select x from unnest(nvs) x where herrscher_kontakt_frei(x) and (herrscher_bedeutung(x, p_reich)->>'wert')::int >= 20
              and not exists (select 1 from herrscher_anliegen h where h.village_id = x and h.status = 'offen') order by random() limit 1);
  if v_ziel is not null then kandidaten := array_append(kandidaten, 'forderung'::text); gewichte := gewichte || (0.3 + 0.7 * (w->>'gier')::numeric + case when im_krieg then 0.5 else 0 end); end if;
  v_lohn := (select x from unnest(nvs) x where herrscher_kontakt_frei(x) and (herrscher_bedeutung(x, p_reich)->>'wert')::int >= 20
              and ((herrscher_bedeutung(x, p_reich)->>'kriegshilfe')::int >= 2 or herrscher_gunst_wert(x, p_reich) >= 75) order by random() limit 1);
  if v_lohn is not null then kandidaten := array_append(kandidaten, 'lohn'::text); gewichte := gewichte || (0.8 + (w->>'ehre')::numeric); end if;
  v_strafe := (select x from unnest(nvs) x where herrscher_kontakt_frei(x) and herrscher_gunst_wert(x, p_reich) <= 25 order by random() limit 1);
  if v_strafe is not null then kandidaten := array_append(kandidaten, 'strafe'::text); gewichte := gewichte || (0.4 + (w->>'misstrauen')::numeric); end if;
  -- Wer dem Herrscher einen Ort genommen hat, hört von ihm – das hat Vorrang
  v_drohort := (select o.id from welt_orte o where o.reich = p_reich and o.herr is not null and o.erobert > now() - interval '21 days'
                  and coalesce((select reich from welt_orte where id = heim_ort(o.herr)), '') <> p_reich
                  and not exists (select 1 from herrscher_anliegen h where h.ort = o.id and h.art = 'drohung' and h.at > now() - interval '7 days') order by o.erobert desc limit 1);
  if v_drohort is not null then kandidaten := array_append(kandidaten, 'drohung'::text); gewichte := gewichte || (2 + (w->>'misstrauen')::numeric); end if;
  -- Edikte betreffen das ganze Reich still (nur in der Dorfchronik), höchstens alle 10 Tage
  if array_length(nvs, 1) > 0 and not exists (select 1 from herrscher_taten t where t.reich = p_reich and t.art like 'edikt%' and t.at > now() - interval '10 days') then
    kandidaten := array_append(kandidaten, 'edikt_gut'::text); gewichte := gewichte || (0.4 * (w->>'ehre')::numeric);
    kandidaten := array_append(kandidaten, 'edikt_steuer'::text); gewichte := gewichte || (0.4 * (w->>'gier')::numeric);
  end if;
  -- Bündnis: mit einem Reich, das denselben Rivalen hat (oder für offene Straßen), höchstens zwei Bündnisse
  partner := (select r2.id from welt_reiche r2 where r2.id not in (p_reich, 'frei') and r2.aufgeloest is null and r2.sitz is not null
     and not exists (select 1 from welt_beziehungen b where (b.a = sitz_r and b.b = r2.sitz) or (b.b = sitz_r and b.a = r2.sitz))
     and not exists (select 1 from welt_kriege k where k.status = 'aktiv' and ((k.a_reich = p_reich and k.b_reich = r2.id) or (k.b_reich = p_reich and k.a_reich = r2.id)))
     order by exists (select 1 from welt_beziehungen b1, welt_beziehungen b2 where b1.art = 'rivalitaet' and b2.art = 'rivalitaet'
                        and sitz_r in (b1.a, b1.b) and r2.sitz in (b2.a, b2.b) and (case when b1.a = sitz_r then b1.b else b1.a end) = (case when b2.a = r2.sitz then b2.b else b2.a end)) desc, random() limit 1);
  if partner is not null and (select count(*) from welt_beziehungen b where b.art = 'buendnis' and sitz_r in (b.a, b.b) and (select reich from welt_orte where id = case when b.a = sitz_r then b.b else b.a end) in (select id from welt_reiche)) < 2 then
    kandidaten := array_append(kandidaten, 'buendnis'::text); gewichte := gewichte || (0.8 * (w->>'vorsicht')::numeric); end if;
  -- Rivalität: ein Reich ohne Beziehung, höchstens drei Rivalen
  if partner is not null and (select count(*) from welt_beziehungen b where b.art = 'rivalitaet' and sitz_r in (b.a, b.b)) < 3 then
    kandidaten := array_append(kandidaten, 'rivalitaet'::text); gewichte := gewichte || (0.5 * (w->>'misstrauen')::numeric * (w->>'ehrgeiz')::numeric); end if;
  -- Krieg: selten, nur wer ehrgeizig ist, einen Rivalen hat und nicht schwächer ist
  rivale := (select r2.id from welt_reiche r2 join welt_beziehungen b on b.art = 'rivalitaet' and ((b.a = sitz_r and b.b = r2.sitz) or (b.b = sitz_r and b.a = r2.sitz))
     where r2.id not in (p_reich, 'frei') and r2.aufgeloest is null and reich_macht(p_reich) >= reich_macht(r2.id) * 0.9 order by random() limit 1);
  if rivale is not null and not im_krieg and (w->>'ehrgeiz')::numeric > 0.6 and (select count(*) from welt_kriege where status = 'aktiv') < 2
     and coalesce((select max(ende) from welt_kriege where p_reich in (a_reich, b_reich)), now() - interval '30 days') < now() - interval '5 days' then
    kandidaten := array_append(kandidaten, 'krieg'::text); gewichte := gewichte || (((w->>'ehrgeiz')::numeric - 0.5) * 1.2); end if;
  if verliert and not exists (select 1 from schlachten sx where sx.krieg_id = feind_k.id and sx.status <> 'vorbei') then kandidaten := array_append(kandidaten, 'frieden'::text); gewichte := gewichte || (1.5 * (w->>'vorsicht')::numeric + 0.5); end if;

  if coalesce(array_length(kandidaten, 1), 0) = 0 then return null; end if;
  for i in 1..array_length(gewichte, 1) loop summe := summe + greatest(0, gewichte[i]); end loop;
  z := random() * summe;
  for i in 1..array_length(gewichte, 1) loop z := z - greatest(0, gewichte[i]); if z <= 0 then wahl := kandidaten[i]; exit; end if; end loop;
  wahl := coalesce(wahl, kandidaten[1]);

  if wahl = 'forderung' then perform herrscher_forderung(p_reich, v_ziel, w);
  elsif wahl = 'drohung' then perform herrscher_drohung(p_reich, v_drohort, w);
  elsif wahl = 'lohn' then
    perform eco_add(v_lohn, '{"waren": 4, "nahrung": 6}'); perform herrscher_kontakt_setzen(v_lohn);
    txt := herrscher_bote(p_reich) || ' ' || hn || ' hat von ' || (select name from villages where id = v_lohn) || ' gehört' ||
      case when (herrscher_bedeutung(v_lohn, p_reich)->>'kriegshilfe')::int >= 2 then ' – von euren Leuten in den Schlachten des Krieges' else ' – ein Dorf, das treu zum Reich steht' end ||
      '. Zum Dank kommen Tuch, Salz und ein Fass Wein.';
    perform eco_log(v_lohn, 'gut', txt);
    perform ansehen_add(x, 3, 'Dank von ' || hn) from herrscher_empfaenger(v_lohn) x;
    perform hinweis_neu(x, 'info', 'Dank von ' || hn, txt || ' (+4 Waren, +6 Vorräte, +3 Ansehen)', jsonb_build_object('herrscher_lohn', v_lohn, 'at', now())) from herrscher_empfaenger(v_lohn) x;
    perform herrscher_tat(p_reich, 'lohn', txt);
  elsif wahl = 'strafe' then
    perform eco_add(v_strafe, '{"waren": -3, "nahrung": -5, "stimmung": -2}'); perform herrscher_kontakt_setzen(v_strafe);
    perform herrscher_gunst_add(v_strafe, p_reich, 6);
    txt := 'Steuereintreiber von ' || hn || ' kommen mit Spießen nach ' || (select name from villages where id = v_strafe) || ' und nehmen, was sie finden. „Wer dem Reich nicht gibt, dem nimmt das Reich.“';
    perform eco_log(v_strafe, 'krise', txt);
    perform hinweis_neu(x, 'info', 'Der Zorn von ' || hn, txt || ' (−3 Waren, −5 Vorräte, die Stimmung sinkt)', jsonb_build_object('herrscher_strafe', v_strafe, 'at', now())) from herrscher_empfaenger(v_strafe) x;
    perform herrscher_tat(p_reich, 'strafe', txt);
  elsif wahl = 'edikt_gut' then
    txt := hn || ' öffnet die Speicher des Reichs: Jedes Dorf von ' || krieg_reich_name(p_reich) || ' bekommt Korn für schwere Zeiten.';
    perform eco_add(x, '{"nahrung": 6}'), herrscher_gunst_add(x, p_reich, 2), eco_log(x, 'gut', txt || ' (+6 Vorräte)') from unnest(nvs) x;
    perform herrscher_tat(p_reich, 'edikt_gut', txt, 2);
  elsif wahl = 'edikt_steuer' then
    txt := hn || ' erhebt einen neuen Wegezoll in ' || krieg_reich_name(p_reich) || '. Die Händler fluchen, die Kassen des Reichs füllen sich.';
    perform eco_add(x, '{"waren": -2}'), eco_log(x, 'amt', txt || ' (−2 Waren)') from unnest(nvs) x;
    perform herrscher_tat(p_reich, 'edikt_steuer', txt, 2);
  elsif wahl = 'buendnis' then
    insert into welt_beziehungen (a, b, art, grund) values (sitz_r, (select sitz from welt_reiche where id = partner), 'buendnis', hn || ' und ' || (select herrscher from welt_reiche where id = partner) || ' schließen einen Bund');
    txt := hn || ' und ' || (select herrscher from welt_reiche where id = partner) || ' schließen ein Bündnis. Gesandte reiten zwischen ' || ort_name(sitz_r) || ' und ' || ort_name((select sitz from welt_reiche where id = partner)) || ' hin und her.';
    perform herrscher_tat(p_reich, 'buendnis', txt, 2);
  elsif wahl = 'rivalitaet' then
    insert into welt_beziehungen (a, b, art, grund) values (sitz_r, (select sitz from welt_reiche where id = partner), 'rivalitaet', hn || ' traut ' || krieg_reich_name(partner) || ' nicht mehr');
    txt := hn || ' weist die Gesandten von ' || krieg_reich_name(partner) || ' ab. Man spricht von Verrat, Grenzsteinen und alten Schulden.';
    perform herrscher_tat(p_reich, 'rivalitaet', txt, 2);
  elsif wahl = 'krieg' then
    if krieg_starten(p_reich, rivale, hn || ' hat lange genug gewartet') is not null then
      perform herrscher_tat(p_reich, 'krieg', hn || ' erklärt ' || krieg_reich_name(rivale) || ' den Krieg.');
    end if;
  elsif wahl = 'frieden' then
    txt := hn || ' schickt Gesandte mit weißen Fahnen. Der Krieg zwischen ' || krieg_reich_name(feind_k.a_reich) || ' und ' || krieg_reich_name(feind_k.b_reich) || ' soll enden.';
    perform herrscher_tat(p_reich, 'frieden', txt, 2);
    perform krieg_beenden(feind_k.id);
  end if;
  return wahl;
end $$;

-- Takt (stündlich über kriege_pruefen): verfallene Forderungen, dann je Reich höchstens eine Entscheidung, wenn ihre Zeit da ist
create or replace function herrscher_tick() returns int language plpgsql security definer set search_path = public as $$
declare a herrscher_anliegen; r welt_reiche; st herrscher_stand; w jsonb; n int := 0; gem text;
begin
  for a in select * from herrscher_anliegen where status = 'offen' and bis < now() loop
    perform herrscher_anwenden(a.id, 'nein', null, true);
  end loop;
  for r in select * from welt_reiche where aufgeloest is null and id <> 'frei' and coalesce(herkunft, 'alt') <> 'spieler' and sitz is not null loop
    select * into st from herrscher_stand where reich = r.id;
    if st.reich is null then
      insert into herrscher_stand (reich, name, naechste_tat) values (r.id, r.herrscher, now() + make_interval(mins => (720 + floor(random() * 2880))::int)); continue;
    end if;
    if st.name is distinct from r.herrscher then update herrscher_stand set name = r.herrscher where reich = r.id; end if;
    continue when st.naechste_tat > now();
    begin
      gem := herrscher_handeln(r.id);
    exception when others then perform tick_fehler_merken('herrscher ' || r.id, sqlerrm); gem := null;
    end;
    w := herrscher_wesen(r.id);
    update herrscher_stand set letzte_tat = now(), letzte_art = gem,
      naechste_tat = now() + make_interval(mins => round((40 + 40 * (w->>'vorsicht')::numeric + random() * 24) * 60)::int) where reich = r.id;
    n := n + 1;
  end loop;
  return n;
end $$;

-- Für den Diplomatie-Reiter: Wesen, Haltung zum eigenen Dorf, letzte Entscheidungen
create or replace function herrscher_info() returns json language plpgsql stable security definer set search_path = public as $$
declare ich uuid := auth.uid(); vid bigint := mein_dorf(ich);
begin
  return (select coalesce(json_agg(json_build_object('reich', r.id, 'herrscher', r.herrscher, 'wesen', herrscher_wesen(r.id)->>'wesen', 'worte', herrscher_worte(herrscher_wesen(r.id)),
      'haltung', case when vid is not null and (select reich from welt_orte where village_id = vid) = r.id then herrscher_haltung(herrscher_gunst_wert(vid, r.id), r.herrscher) end,
      'taten', (select coalesce(json_agg(json_build_object('text', t.text, 'at', t.at) order by t.at desc), '[]'::json) from (select * from herrscher_taten t where t.reich = r.id order by t.at desc limit 3) t))), '[]'::json)
    from welt_reiche r where r.aufgeloest is null and r.id <> 'frei' and coalesce(r.herkunft, 'alt') <> 'spieler');
end $$;
revoke all on function herrscher_antwort(bigint, text), herrscher_info() from anon;''')

patch('kriege_pruefen()', [
  ("  begin perform story_tick(); exception when others then perform tick_fehler_merken('story_tick', sqlerrm); end;",
   "  begin perform story_tick(); exception when others then perform tick_fehler_merken('story_tick', sqlerrm); end;\n"
   "  begin perform herrscher_tick(); exception when others then perform tick_fehler_merken('herrscher_tick', sqlerrm); end;"),
])
A(r'''insert into spiel_updates (titel, text) select 'Herrscher entscheiden selbst', 'Könige, Grafen und Räte haben jetzt ein eigenes Wesen und entscheiden alle paar Tage selbst: Bündnisse, Rivalitäten, Edikte, Krieg und Frieden. Um kleine Dörfer kümmern sie sich kaum – melden sie sich doch einmal bei dir, dann weil du ihrem Reich im Krieg hilfst, weil dein Dorf aufstrebt oder weil du ihnen einen Ort genommen hast. Antworten kannst du über die Glocke oder im Tagebuch. Wie dein Herrscher tickt, steht unter Diplomatie → Reiche.'
where not exists (select 1 from spiel_updates where titel = 'Herrscher entscheiden selbst');
update spiel_updates set text = 'Könige, Grafen und Räte haben jetzt ein eigenes Wesen und entscheiden alle paar Tage selbst: Bündnisse, Rivalitäten, Edikte, Krieg und Frieden. Um kleine Dörfer kümmern sie sich kaum – melden sie sich doch einmal bei dir, dann weil du ihrem Reich im Krieg hilfst, weil dein Dorf aufstrebt oder weil du ihnen einen Ort genommen hast. Antworten kannst du über die Glocke oder im Tagebuch.' where titel = 'Herrscher entscheiden selbst';
insert into spiel_updates (titel, text) select 'Kapitel 5 der Dorfchronik', 'Für Dorfmeister, die Kapitel 4 abgeschlossen haben: „Der Sprung im Ring“. Eine Schreiberin aus der Kanzlei bittet heimlich um Hilfe – und was du findest, passt zur Hauptgeschichte. Nebendörfer gibt es jetzt alle 80 Ruhm.'
where not exists (select 1 from spiel_updates where titel = 'Kapitel 5 der Dorfchronik');''')
OUT.write_text('-- 109: KI-Herrscher (erzeugt von tools/m109.py)\n' + '\n'.join(_p))
