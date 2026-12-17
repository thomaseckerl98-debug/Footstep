
create table if not exists public.spieler_logbuch (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  at timestamptz not null,
  bereich text not null,
  art text not null,
  quelle text not null,
  quelle_id text not null,
  npc_id bigint references public.npcs(id) on delete set null,
  ort text,
  tier text,
  wertung smallint not null default 0,
  gewicht smallint not null default 2,
  text text not null,
  daten jsonb not null default '{}',
  echo_at timestamptz,
  unique (player_id, quelle, quelle_id)
);
create index if not exists spieler_logbuch_p_idx on public.spieler_logbuch (player_id, at desc);
alter table public.spieler_logbuch enable row level security;
revoke all on public.spieler_logbuch from anon, authenticated;

create table if not exists public.logbuch_echo (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  woche date not null,
  eintrag_id bigint references public.spieler_logbuch(id) on delete set null,
  weg text not null default 'ki',
  status text not null default 'ki_offen',
  tid text,
  angebot_id bigint,
  erstellt timestamptz not null default now(),
  unique (player_id, woche)
);
alter table public.logbuch_echo enable row level security;
revoke all on public.logbuch_echo from anon, authenticated;

create table if not exists public.quest_brett_stand (
  player_id uuid primary key references public.profiles(id) on delete cascade,
  naechste_at timestamptz not null default now()
);
alter table public.quest_brett_stand enable row level security;
revoke all on public.quest_brett_stand from anon, authenticated;

-- Tiere im Text erkennen (Wortgrenzen, damit z. B. Rabenfels kein Rabe ist)
create or replace function public.lb_tier(p text) returns text language sql immutable set search_path = public as $$
  select k from (values
    ('hund', '\m(Hund|Hunde|Hundes|Hündin|Welpe|Welpen)\M'), ('wolf', '\m(Wolf|Wölfe|Wölfin|Wolfes)\M'), ('ziege', '\m(Ziege|Ziegen|Geiß)\M'),
    ('schaf', '\m(Schaf|Schafe|Lamm|Lämmer)\M'), ('fohlen', '\m(Fohlen)\M'), ('pferd', '\m(Pferd|Pferde|Stute)\M'), ('kauz', '\m(Kauz|Waldkauz|Käuzchen)\M'),
    ('eule', '\m(Eule|Eulen)\M'), ('fuchs', '\m(Fuchs|Füchse|Füchsin)\M'), ('hirsch', '\m(Hirsch|Hirsche)\M'), ('reh', '\m(Reh|Rehe|Rehkitz)\M'),
    ('baer', '\m(Bär|Bären|Bärin)\M'), ('eber', '\m(Eber|Wildschwein|Keiler|Bache)\M'), ('rabe', '\m(Rabe|Raben)\M'), ('kraehe', '\m(Krähe|Krähen)\M'),
    ('katze', '\m(Katze|Kater|Katzen)\M'), ('kuh', '\m(Kuh|Kühe|Kalb)\M'), ('huhn', '\m(Huhn|Hühner|Henne)\M'), ('esel', '\m(Esel)\M'),
    ('falke', '\m(Falke|Falken)\M'), ('biber', '\m(Biber)\M'), ('dachs', '\m(Dachs)\M'), ('hase', '\m(Hase|Hasen)\M'), ('gans', '\m(Gans|Gänse)\M')
  ) v(k, re) where coalesce(p, '') ~ v.re limit 1 $$;

create or replace function public.lb_tier_form(k text) returns jsonb language sql immutable as $$
  select jsonb_build_object('T', n, 'TA', a) from (values
    ('hund', 'der Hund', 'den Hund'), ('wolf', 'der Wolf', 'den Wolf'), ('ziege', 'die Ziege', 'die Ziege'), ('schaf', 'das Schaf', 'das Schaf'),
    ('fohlen', 'das Fohlen', 'das Fohlen'), ('pferd', 'das Pferd', 'das Pferd'), ('kauz', 'der Kauz', 'den Kauz'), ('eule', 'die Eule', 'die Eule'),
    ('fuchs', 'der Fuchs', 'den Fuchs'), ('hirsch', 'der Hirsch', 'den Hirsch'), ('reh', 'das Reh', 'das Reh'), ('baer', 'der Bär', 'den Bären'),
    ('eber', 'der Eber', 'den Eber'), ('rabe', 'der Rabe', 'den Raben'), ('kraehe', 'die Krähe', 'die Krähe'), ('katze', 'die Katze', 'die Katze'),
    ('kuh', 'die Kuh', 'die Kuh'), ('huhn', 'das Huhn', 'das Huhn'), ('esel', 'der Esel', 'den Esel'), ('falke', 'der Falke', 'den Falken'),
    ('biber', 'der Biber', 'den Biber'), ('dachs', 'der Dachs', 'den Dachs'), ('hase', 'der Hase', 'den Hasen'), ('gans', 'die Gans', 'die Gans')
  ) v(key, n, a) where v.key = k $$;

create or replace function public.lb_ort_in(p text) returns text language sql stable set search_path = public as $$
  select o.id from welt_orte o where length(o.name) >= 4 and position(o.name in coalesce(p, '')) > 0 order by length(o.name) desc limit 1 $$;

create or replace function public.lb_heim_ort(p_uid uuid) returns text language sql stable set search_path = public as $$
  select o.id from welt_orte o where o.village_id = mein_dorf(p_uid) limit 1 $$;

-- Ort (Name) einer Figur: ihr Dorf oder ihr Ort auf der Karte
create or replace function public.lb_npc_ort(p_npc bigint) returns text language sql stable set search_path = public as $$
  select coalesce((select v.name from villages v where v.id = n.village_id), (select o.name from welt_orte o where o.id = n.welt_ort)) from npcs n where n.id = p_npc $$;

create or replace function public.lb_wertung(p_key text, p_text text) returns smallint language sql immutable as $$
  select (case
    when coalesce(p_key, '') ~ '(_flut|_tot|_schlecht|_boese|_verloren|_flucht|_brand)$' or coalesce(p_text, '') ~* '(überflutet|gestorben|verloren|gescheitert|nicht genug|spaltung|verbrannt|im stich|verraten|bloßgestellt|getötet|erschlagen)' then -1
    when coalesce(p_key, '') ~ '(_gut|_gerettet|_frieden|_einigung|_beweis|_hilfe)$' or coalesce(p_text, '') ~* '(gerettet|geholfen|geschlichtet|gesund|befreit|geteilt|aufgedeckt|entlarvt|verhindert|bewahrt|beschützt|versöhnt)' then 1
    else 0 end)::smallint $$;

create or replace function public.lb_neu(p_uid uuid, p_at timestamptz, p_bereich text, p_art text, p_quelle text, p_qid text, p_npc bigint, p_ort text, p_tier text,
    p_wertung int, p_gewicht int, p_text text, p_daten jsonb default '{}') returns void language sql security definer set search_path = public as $$
  insert into spieler_logbuch (player_id, at, bereich, art, quelle, quelle_id, npc_id, ort, tier, wertung, gewicht, text, daten)
  values (p_uid, coalesce(p_at, now()), p_bereich, p_art, p_quelle, p_qid, p_npc, p_ort, p_tier, greatest(-2, least(2, coalesce(p_wertung, 0))), greatest(1, least(5, coalesce(p_gewicht, 2))), left(coalesce(p_text, ''), 400), coalesce(p_daten, '{}'))
  on conflict (player_id, quelle, quelle_id) do nothing $$;


-- Sammelt Spuren aus allen Quellen (idempotent, rückwirkend mit großem Fenster)
create or replace function public.logbuch_sammeln(p_seit interval default interval '3 hours') returns int language plpgsql security definer set search_path = public as $$
declare ab timestamptz := now() - p_seit; r record; rol jsonb; nid bigint; k text; tr text; o text; n0 int; n1 int; tz text; bz text;
begin
  select count(*) into n0 from spieler_logbuch;
  -- Chronik: die Sätze, die der Held selbst über seine Taten sagt
  for r in select c.* from chronicle c where c.created_at > ab loop
    rol := (select q.rollen from quest_runs q where q.player_id = r.player_id and q.updated_at between r.created_at - interval '15 seconds' and r.created_at + interval '15 seconds' order by abs(extract(epoch from q.updated_at - r.created_at)) limit 1);
    nid := null;
    if rol is not null then
      for k in select x from jsonb_object_keys(rol) x order by x loop
        if (rol->k ? 'id') and position((rol->k->>'name') in r.text) > 0 then nid := (rol->k->>'id')::bigint; exit; end if;
      end loop;
      if nid is null and rol ? 'A' then nid := (rol->'A'->>'id')::bigint; end if;
    end if;
    tr := lb_tier(r.text); o := lb_ort_in(r.text);
    if o = lb_heim_ort(r.player_id) then o := null; end if;
    bz := case when tr is not null then 'tiere'
               when r.text ~* '\m(König|Königs|Reich|Krieg|Frieden|Lehen|Herzog|Markgr\w*|Dorfmeister|Amt|Tribut|Hof|Krone)\M' then 'politik'
               when o is not null then 'orte' else 'menschen' end;
    perform lb_neu(r.player_id, r.created_at, bz, 'chronik', 'chronik', r.id::text, nid, o, tr, lb_wertung(r.key, r.text), case when r.key like 'ki\_%' then 3 else 4 end, r.text, jsonb_build_object('key', r.key));
  end loop;
  -- Abgeschlossene Aufträge mit allen Beteiligten
  for r in select q.*, t.titel, t.kurz, t.def ? 'echo' echo from quest_runs q join quest_templates t on t.id = q.quest_id
            where q.status = 'fertig' and q.updated_at > ab and t.art in ('brett', 'haupt', 'ki', 'chronik', 'welt', 'erkundung') loop
    tr := lb_tier(r.titel || ' ' || coalesce(r.kurz, ''));
    perform lb_neu(r.player_id, r.updated_at, case when tr is not null then 'tiere' else 'menschen' end, 'quest', 'quest', r.id::text,
      (r.rollen->'A'->>'id')::bigint, null, tr, 0, case when r.echo then 1 else 2 end,
      'Auftrag „' || r.titel || '“' || coalesce(' mit ' || (select string_agg((v->>'name') || ' (' || coalesce(v->>'beruf', '') || ')', ', ') from jsonb_each(coalesce(r.rollen, '{}')) e(kk, v) where v ? 'id'), '')
        || coalesce('. Zuletzt: ' || (select string_agg(x, ' → ') from (select x from jsonb_array_elements_text(coalesce(r.flags->'wege', '[]')) with ordinality w(x, nn) order by nn desc limit 2) y), ''),
      jsonb_build_object('quest', r.quest_id, 'rollen', r.rollen, 'echo', r.echo));
  end loop;
  -- Was Figuren sich über den Helden merken (nur Bedeutsames)
  for r in select m.*, n.name from npc_memories m join npcs n on n.id = m.npc_id
            where m.created_at > ab and (m.kind = 'ki' or abs(coalesce(m.sympathy_delta, 0)) >= 3) loop
    tr := lb_tier(r.text);
    perform lb_neu(r.player_id, r.created_at, case when tr is not null then 'tiere' else 'menschen' end, 'erinnerung', 'erinnerung', r.id::text, r.npc_id, null, tr,
      sign(coalesce(r.sympathy_delta, 0))::int * case when abs(coalesce(r.sympathy_delta, 0)) >= 6 then 2 else 1 end, case when r.kind = 'ki' then 3 else 2 end, r.name || ' denkt: ' || r.text);
  end loop;
  -- Lebensretter
  for r in select rel.*, n.name from npc_relations rel join npcs n on n.id = rel.npc_id where rel.lebensretter and rel.updated_at > ab loop
    perform lb_neu(r.player_id, r.updated_at, 'menschen', 'lebensretter', 'lebensretter', r.npc_id::text, r.npc_id, null, null, 2, 5, 'Hat ' || r.name || ' das Leben gerettet.');
  end loop;
  -- Welt-Taten (Politik, Kampf, Handel, Orte)
  for r in select w.* from welt_taten w where w.player_id is not null and w.at > ab loop
    bz := case when r.art in ('reich', 'krieg', 'frieden', 'lehen', 'eroberung', 'amt', 'herrscher', 'kapitel') then 'politik'
               when r.art in ('kampf', 'schlacht') then 'kampf' when r.art = 'handel' then 'handel' else 'orte' end;
    perform lb_neu(r.player_id, r.at, bz, 'welt_' || r.art, 'welt', r.id::text, null, r.ort, null, lb_wertung(null, r.text),
      case when r.art = 'reich' and r.titel like '%tritt%bei%' then 2 else least(5, 3 + coalesce(r.gross, 0) / 2) end, r.titel || ': ' || coalesce(r.text, ''));
  end loop;
  -- Taten im eigenen Dorf
  for r in select t.* from dorf_taten t where t.at > ab loop
    perform lb_neu(r.player_id, r.at, 'orte', 'dorf_' || r.art, 'dorf', r.id::text, null, (select o2.id from welt_orte o2 where o2.village_id = r.village_id limit 1), null, 1, 2, 'Im Dorf: ' || r.titel);
  end loop;
  -- Schlachten
  for r in select s.*, b.ort b_ort, b.a_name, b.v_name from schlacht_teilnehmer s join schlachten b on b.id = s.schlacht_id where s.player_id is not null and s.erstellt > ab loop
    perform lb_neu(r.player_id, r.erstellt, 'kampf', 'schlacht', 'schlacht', r.schlacht_id::text, null, r.b_ort, null, 0, 3,
      'Kämpfte bei ' || coalesce(ort_name(r.b_ort), 'einer Schlacht') || ' (' || coalesce(r.a_name, '?') || ' gegen ' || coalesce(r.v_name, '?') || ') auf der Seite ' || case when r.seite = 'a' then coalesce(r.a_name, 'der Angreifer') else coalesce(r.v_name, 'der Verteidiger') end || '.');
  end loop;
  -- Entscheidungen als Lehnsherr
  for r in select l.* from lehen_anliegen l where l.entschieden > ab and l.durch = 'herr' and l.wahl is not null loop
    perform lb_neu(r.herr, r.entschieden, 'politik', 'lehen', 'lehen', r.id::text, null, r.orte[1], null, 0, 3,
      r.titel || ' – entschieden: ' || coalesce(r.optionen->(r.wahl)->>'text', '?'));
  end loop;
  -- Beruf
  for r in select p.id, p.beruf, p.beruf_seit from profiles p where p.beruf is not null and coalesce(p.beruf_seit, p.created_at) > ab loop
    perform lb_neu(r.id, coalesce(r.beruf_seit, now()), 'selbst', 'beruf', 'beruf', r.beruf || ':' || coalesce(r.beruf_seit::date::text, ''), null, null, null, 0, 2,
      'Arbeitet als ' || r.beruf || '.');
  end loop;
  -- Zeitvertreib: was jemand oft tut (Schwellen 3/10/25/50)
  for r in select b.player_id, b.art, max(b.ergebnis->>'name') name, count(*) n, max(b.ende_at) bis, max(b.ergebnis->>'mit') mit
             from beschaeftigung b where b.ende_at is not null and coalesce((b.ergebnis->>'stunden')::numeric, 1) >= 0.5
             group by 1, 2 having max(b.ende_at) > ab loop
    foreach n1 in array array[3, 10, 25, 50] loop
      exit when r.n < n1;
      perform lb_neu(r.player_id, r.bis, 'zeitvertreib', 'zeit', 'zeit', r.art || ':' || n1, null, null, lb_tier(r.name), 0, case when n1 >= 25 then 3 else 2 end,
        'Macht oft: ' || coalesce(r.name, r.art) || ' (' || n1 || '-mal und mehr)' || coalesce(', zuletzt mit ' || r.mit, '') || '.', jsonb_build_object('art', r.art, 'name', r.name, 'anzahl', r.n));
    end loop;
  end loop;
  -- Hochzeiten
  for r in select h.* from hochzeiten h where h.status in ('fertig', 'gefeiert', 'vorbei') and coalesce(h.ende, h.am) > ab loop
    perform lb_neu(r.a, coalesce(r.ende, r.am), 'menschen', 'hochzeit', 'hochzeit', r.id::text, null, r.ort, null, 2, 5, 'Hat geheiratet.');
    perform lb_neu(r.b, coalesce(r.ende, r.am), 'menschen', 'hochzeit', 'hochzeit', r.id::text, null, r.ort, null, 2, 5, 'Hat geheiratet.');
  end loop;
  -- Echo-Wochen nachführen
  update logbuch_echo e set status = case when o.status = 'erledigt' then 'gespielt' when o.status = 'abgelaufen' then 'abgelaufen' else e.status end
    from quest_offers o where o.id = e.angebot_id and e.status = 'angeboten' and o.status in ('erledigt', 'abgelaufen');
  select count(*) into n1 from spieler_logbuch;
  return n1 - n0;
end $$;

create or replace function public.logbuch_tick() returns void language plpgsql security definer set search_path = public as $$
begin
  perform logbuch_sammeln(interval '3 hours');
exception when others then
  insert into tick_fehler (wo, text) values ('logbuch_tick', sqlerrm);
end $$;


-- ───────────── Echo: welcher Eintrag, wann ─────────────
create or replace function public.echo_woche() returns date language sql stable as $$ select date_trunc('week', now() at time zone 'Europe/Berlin')::date $$;

create or replace function public.echo_faellig(p_uid uuid) returns boolean language sql stable security definer set search_path = public as $$
  select not exists (select 1 from logbuch_echo e where e.player_id = p_uid and e.woche = echo_woche())
     and berlin_day() >= echo_woche() + (abs(hashtext(p_uid::text || echo_woche()::text)) % 4)
     and (select count(*) from spieler_logbuch l where l.player_id = p_uid and l.gewicht >= 2) >= 5
     and mein_dorf(p_uid) is not null $$;

create or replace function public.echo_waehlen(p_uid uuid) returns bigint language sql stable security definer set search_path = public as $$
  with alt as (select l.bereich, l.npc_id, l.ort, l.tier, row_number() over (order by e.woche desc) nr
                 from logbuch_echo e join spieler_logbuch l on l.id = e.eintrag_id where e.player_id = p_uid)
  select l.id from spieler_logbuch l
   where l.player_id = p_uid and l.echo_at is null and l.gewicht >= 2 and l.at < now() - interval '2 days' and l.at > now() - interval '90 days'
     and not coalesce((l.daten->>'echo')::boolean, false)
     and (l.npc_id is null or exists (select 1 from npcs n where n.id = l.npc_id and n.tot_at is null))
     and (l.bereich not in ('menschen') or l.npc_id is not null)
   order by l.gewicht * 2 + abs(l.wertung) * 1.5 + case when l.at > now() - interval '21 days' then 2 else 0 end
     - case when l.bereich in (select bereich from alt where nr <= 2) then 4 else 0 end
     - case when l.npc_id in (select npc_id from alt where nr <= 4) or l.ort in (select ort from alt where nr <= 4) or l.tier in (select tier from alt where nr <= 4) then 6 else 0 end
     + random() * 4 desc
   limit 1 $$;

-- Verwandte Einträge (gleiche Figur, gleicher Ort, gleiches Tier) als Hintergrund
create or replace function public.echo_verwandt(p_id bigint) returns text language sql stable security definer set search_path = public as $$
  select string_agg(to_char(x.at at time zone 'Europe/Berlin', 'DD.MM.') || ': ' || x.text, ' | ' order by x.at desc) from (
    select v.* from spieler_logbuch l join spieler_logbuch v on v.player_id = l.player_id and v.id <> l.id
      and ((l.npc_id is not null and v.npc_id = l.npc_id) or (l.ort is not null and v.ort = l.ort) or (l.tier is not null and v.tier = l.tier))
     where l.id = p_id order by v.gewicht desc, v.at desc limit 4) x $$;

-- Aufhänger (wird Brett-Text und erste Szene) und Schwerpunkt für die KI
create or replace function public.echo_thema(p_id bigint) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare l spieler_logbuch; nn text; nb text; o text; h text; tf jsonb; th text; art text := 'ueberzeugen'; z int := floor(random() * 2)::int;
begin
  select * into l from spieler_logbuch where id = p_id;
  select n.name, n.job into nn, nb from npcs n where n.id = l.npc_id;
  o := coalesce(ort_name(l.ort), lb_npc_ort(l.npc_id));
  h := (select name from villages where id = mein_dorf(l.player_id));
  tf := lb_tier_form(l.tier);
  if o = h then o := null; end if;
  if l.bereich = 'tiere' and tf is not null then
    art := 'denken';
    th := case when l.wertung >= 0 then
        (array['Seit ein paar Tagen zeigt sich ' || (tf->>'T') || ' am Rand von ' || h || ', jeden Abend ein Stück näher. Die Leute werden unruhig, und einer schärft schon den Speer.',
               'Ein Kind aus ' || h || ' schwört, ' || (tf->>'T') || ' habe es bis an den Bach geführt. Dort liegt etwas im Schilf, das jemand verstecken wollte.'])[case when l.tier in ('hund', 'katze', 'ziege', 'pferd', 'fohlen', 'esel', 'gans', 'schaf') then z + 1 else 1 end]
      else 'Im Wald um ' || h || ' wird ' || (tf->>'T') || ' gesehen, mager und scheu. Manche sagen, man habe es sich mit den Tieren dort verdorben, und jetzt fehlt nachts etwas aus den Ställen.' end;
  elsif nn is not null and l.bereich in ('menschen', 'tiere', 'zeitvertreib', 'selbst') then
    th := case when l.wertung >= 0 then
        (array[nn || coalesce(' aus ' || o, '') || ' lässt dir ausrichten, dass ' || nn || ' dich sprechen muss, nur dich. Seit damals traut ' || nn || ' kaum jemandem so wie dir.',
               'Ein Fuhrmann bringt eine Nachricht von ' || nn || ' (' || coalesce(nb, '') || '). Die Schrift ist zittrig, die Bitte kurz: Komm, sobald du kannst.'])[z + 1]
      else (array['Vor deiner Tür lag heute ein Stein mit einem Zettel. Im Dorf heißt es, ' || nn || ' rede seit einer Weile schlecht über dich.',
                  nn || coalesce(' aus ' || o, '') || ' verlangt vor Zeugen eine Aussprache mit dir. Was damals war, ist für ' || nn || ' noch nicht vorbei.'])[z + 1] end;
  elsif l.bereich = 'kampf' then
    art := 'kampf';
    th := 'Ein Fremder mit verbundenem Arm fragt in ' || h || ' nach dir. Er war bei ' || coalesce(o, 'der Schlacht') || ' dabei – auf welcher Seite, sagt er nicht.';
  elsif l.bereich = 'politik' then
    th := case when o is not null then 'Aus ' || o || ' kommt eine kleine Abordnung. Was dort entschieden wurde, hat Folgen, die erst jetzt jemand laut ausspricht – und man will sie dir ins Gesicht sagen.'
               else 'Am Brunnen von ' || h || ' redet man über eine Entscheidung, die du getroffen hast. Heute steht jemand vor deiner Tür, der davon betroffen ist.' end;
  elsif l.bereich in ('orte', 'handel') and o is not null then
    th := case when l.wertung >= 0 then 'Ein Bote aus ' || o || ' fragt in ' || h || ' nach dir. In ' || o || ' gibt es Streit, und dein Name ist dabei gefallen.'
               else 'Händler aus ' || o || ' machen neuerdings einen Bogen um ' || h || '. Am Markt heißt es, das habe mit dir zu tun.' end;
  elsif l.bereich = 'zeitvertreib' then
    art := 'denken';
    th := 'In ' || h || ' weiß jeder, womit du deine Zeit verbringst: „' || coalesce(l.daten->>'name', 'deine Arbeit') || '“. Genau deshalb kommt heute jemand zu dir, der dabei etwas gesehen hat, was sonst keiner sieht.';
  else
    th := 'In ' || h || ' fragt jemand nach dir. Es geht um etwas, das du getan hast, und es ist noch nicht ausgestanden.';
  end if;
  return jsonb_build_object('thema', left(th, 400), 'art', art, 'npc', l.npc_id, 'ort', o, 'heim', h);
end $$;

-- Ersatz: Vorlage mit den Namen und Orten aus dem Logbuch anbieten
create or replace function public.echo_slot(p_uid uuid) returns text language sql stable security definer set search_path = public as $$
  select x from unnest(array['mittel2', 'mittel', 'einfach2', 'einfach', 'schwer']) with ordinality u(x, n)
   where not exists (select 1 from quest_offers o where o.player_id = p_uid and o.tag = berlin_day() and o.slot = u.x) order by n limit 1 $$;

create or replace function public.echo_vorlage(p_echo bigint) returns boolean language plpgsql security definer set search_path = public as $$
declare e logbuch_echo; l spieler_logbuch; v_tid text; rol jsonb := '{}'; n npcs; o text; b jsonb; oid bigint; h text;
begin
  select * into e from logbuch_echo where id = p_echo for update;
  select * into l from spieler_logbuch where id = e.eintrag_id;
  h := (select name from villages where id = mein_dorf(e.player_id));
  o := coalesce(ort_name(l.ort), lb_npc_ort(l.npc_id));
  select * into n from npcs where id = l.npc_id and tot_at is null;
  if l.tier is not null and lb_tier_form(l.tier) is not null then
    v_tid := 'e_tier'; rol := lb_tier_form(l.tier);
  elsif l.bereich in ('orte', 'politik', 'handel', 'kampf') and o is not null and o <> h then
    v_tid := 'e_ort'; rol := jsonb_build_object('O', jsonb_build_object('name', o));
  elsif n.id is not null then
    v_tid := case when l.wertung < 0 then 'e_menschen_schlecht' else 'e_menschen_gut' end;
    rol := jsonb_build_object('A', jsonb_build_object('id', n.id, 'name', n.name, 'beruf', n.job), 'O', jsonb_build_object('name', coalesce(lb_npc_ort(n.id), h)));
  else
    -- ohne passende Figur: die Figur, zu der der Held die stärkste Bindung hat
    select * into n from npcs x where x.tot_at is null and not x.namenlos and exists (select 1 from npc_relations r where r.npc_id = x.id and r.player_id = e.player_id)
      order by (select abs(r.sympathy) from npc_relations r where r.npc_id = x.id and r.player_id = e.player_id) desc limit 1;
    if n.id is null then update logbuch_echo set status = 'ohne' where id = e.id; return false; end if;
    v_tid := 'e_menschen_gut';
    rol := jsonb_build_object('A', jsonb_build_object('id', n.id, 'name', n.name, 'beruf', n.job), 'O', jsonb_build_object('name', coalesce(lb_npc_ort(n.id), h)));
  end if;
  if v_tid in ('e_tier', 'e_menschen_schlecht') then
    b := q_cast(e.player_id, '{"B": "x"}'::jsonb);
    if b is null or (rol ? 'A' and (b->'B'->>'id') = (rol->'A'->>'id')) then b := q_cast(e.player_id, '{"B": "x"}'::jsonb); end if;
    if b is null then update logbuch_echo set status = 'ohne' where id = e.id; return false; end if;
    rol := rol || b;
  end if;
  rol := rol || jsonb_build_object('H', jsonb_build_object('name', h));
  if echo_slot(e.player_id) is null then return false; end if;
  insert into quest_offers (player_id, tag, slot, template_id, rollen) values (e.player_id, berlin_day(), echo_slot(e.player_id), v_tid, rol)
    on conflict (player_id, tag, slot) do nothing returning id into oid;
  if oid is null then return false; end if;
  update logbuch_echo set weg = 'vorlage', status = 'angeboten', tid = v_tid, angebot_id = oid where id = e.id;
  update spieler_logbuch set echo_at = now() where id = l.id;
  return true;
end $$;

-- Startet die Echo-Woche (KI schreibt). Gibt true zurück, wenn dafür ein Platz am Brett reserviert wurde.
create or replace function public.echo_starten(p_uid uuid) returns boolean language plpgsql security definer set search_path = public as $$
declare eid bigint; lid bigint;
begin
  if not echo_faellig(p_uid) then return false; end if;
  lid := echo_waehlen(p_uid);
  insert into logbuch_echo (player_id, woche, eintrag_id, status) values (p_uid, echo_woche(), lid, case when lid is null then 'ohne' else 'ki_offen' end)
    on conflict do nothing returning id into eid;
  return eid is not null and lid is not null;
end $$;

-- Hängt die KI zu lange, kommt die Vorlage
create or replace function public.echo_pflege(p_uid uuid) returns void language plpgsql security definer set search_path = public as $$
declare e logbuch_echo;
begin
  for e in select * from logbuch_echo where player_id = p_uid and status in ('ki_offen', 'ki_schreibt') and erstellt < now() - interval '15 minutes' loop
    if e.tid is not null then update quest_templates set art = 'verworfen' where id = e.tid and art = 'entwurf'; end if;
    perform echo_vorlage(e.id);
  end loop;
end $$;


-- ───────────── KI-Weg über den bestehenden Nachschub (quest-weaver bleibt unverändert) ─────────────
create or replace function public.echo_ki_kontext(p_uid uuid) returns json language plpgsql security definer set search_path = public as $$
declare e logbuch_echo; l spieler_logbuch; th jsonb; v_tid text; v villages; me record; bew json; hint text;
begin
  select * into e from logbuch_echo where player_id = p_uid and status = 'ki_offen' order by id desc limit 1 for update;
  select * into l from spieler_logbuch where id = e.eintrag_id;
  th := echo_thema(l.id);
  v_tid := 'n_' || substr(md5(p_uid::text || clock_timestamp()::text), 1, 12);
  insert into quest_templates (id, titel, beschreibung, kurz, art, schwierigkeit, rollen, def, owner_id)
    values (v_tid, 'Eine neue Geschichte', th->>'thema', th->>'thema', 'entwurf', 2, '{}', jsonb_build_object('echo', l.bereich), p_uid);
  update logbuch_echo set status = 'ki_schreibt', tid = v_tid, erstellt = now() where id = e.id;
  update spieler_logbuch set echo_at = now() where id = l.id;
  select * into v from villages where id = mein_dorf(p_uid);
  select character_name, race, coalesce(herkunft, 'waldlaeufer') herkunft into me from profiles where id = p_uid;
  select coalesce(json_agg(x), '[]'::json) into bew from (
    select json_build_object('id', n.id, 'name', n.name, 'beruf', n.job, 'wohnt_in', lb_npc_ort(n.id), 'stimmung_zum_helden', npc_stimmung(coalesce(rel.sympathy, 0)),
        'ziel', pr.ziel, 'angst', pr.angst, 'eigenart', pr.eigenart, 'staerken', pr.staerken, 'schwaechen', pr.schwaechen) x
      from npcs n left join npc_profiles pr on pr.npc_id = n.id left join npc_relations rel on rel.npc_id = n.id and rel.player_id = p_uid
     where n.tot_at is null and not n.namenlos and (n.village_id = v.id or n.id = l.npc_id)
     order by (n.id = l.npc_id) desc) y;
  hint := ' VORGESCHICHTE DIESER GESCHICHTE (nur für dich als Erzählerin): Sie knüpft an eine frühere Tat des Helden an: „' || l.text || '“ (' || to_char(l.at at time zone 'Europe/Berlin', 'DD.MM.') || ').'
    || coalesce(' Dazu passt: ' || echo_verwandt(l.id) || '.', '')
    || ' Zeige, dass diese Tat Folgen hatte, glaubwürdig und im Maß, gute oder schwierige. Figuren dürfen ganz natürlich darauf anspielen, wie Menschen es tun, aber kennzeichne nichts als Rückblick oder Erinnerung und erwähne nie ein Logbuch.'
    || case when l.npc_id is not null then ' Besetze Rolle A mit npc_id ' || l.npc_id || '.' else '' end
    || coalesce(' Der Ort ' || (th->>'ort') || ' spielt eine Rolle.', '')
    || ' Der erste Absatz der Geschichte ist schon geschrieben: „' || (th->>'thema') || '“ – setze genau dort fort.';
  return json_build_object('tid', v_tid, 'art', th->>'art', 'thema', th->>'thema',
    'held', json_build_object('name', me.character_name, 'volk', me.race, 'herkunft', me.herkunft, 'eigenschaften', fert_werte(p_uid), 'beruf', (select beruf from profiles where id = p_uid), 'fertigkeiten', fert_stufen(p_uid)),
    'dorf', v.name || ' im Hügelland. WELT-KANON (unbedingt beachten, nie widersprechen, die Geschichte bleibt persönlich und verändert keine Herrscher oder Grenzen): ' || welt_lore_kurz() || hint,
    'bewohner', bew,
    'chronik', (select coalesce(json_agg(c.text), '[]'::json) from (select text from chronicle where player_id = p_uid order by created_at desc limit 10) c),
    'tagebuch', (select coalesce(json_agg(j.title), '[]'::json) from (select title from player_journal where player_id = p_uid order by created_at desc limit 12) j),
    'bisher', (select coalesce(json_agg(t.titel), '[]'::json) from quest_templates t where t.owner_id = p_uid and t.art in ('haupt', 'brett')));
end $$;

create or replace function public.echo_ki_install(p_uid uuid, p_tid text, p_titel text, p_def jsonb, p_rollen jsonb, p_rollen_namen jsonb) returns json language plpgsql security definer set search_path = public as $$
declare e logbuch_echo; l spieler_logbuch; k text; val jsonb; rol jsonb := '{}'::jsonb; vid bigint := mein_dorf(p_uid); oid bigint;
begin
  select * into e from logbuch_echo where player_id = p_uid and tid = p_tid for update;
  select * into l from spieler_logbuch where id = e.eintrag_id;
  for k, val in select * from jsonb_each(coalesce(p_rollen, '{}'::jsonb)) loop
    if k in ('A', 'B', 'C') then
      select rol || jsonb_build_object(k, jsonb_build_object('id', n.id, 'name', n.name, 'beruf', n.job)) into rol from npcs n
       where n.id = (val #>> '{}')::bigint and n.tot_at is null and (n.village_id = vid or n.id = l.npc_id);
    end if;
  end loop;
  update quest_templates set titel = left(coalesce(nullif(p_titel, ''), 'Eine neue Geschichte'), 80), art = 'brett', schwierigkeit = 2,
    rollen = coalesce(p_rollen_namen, '{}'::jsonb), def = p_def || jsonb_build_object('echo', coalesce(l.bereich, 'menschen')) where id = p_tid;
  insert into quest_offers (player_id, tag, slot, template_id, rollen) values (p_uid, berlin_day(), echo_slot(p_uid), p_tid, rol)
    on conflict (player_id, tag, slot) do nothing returning id into oid;
  update logbuch_echo set status = 'angeboten', angebot_id = oid where id = e.id;
  return json_build_object('ok', true, 'id', p_tid);
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_nachschub_context(text)'::regprocedure);
  if position($n0$if not fn_token_ok(p_token) then raise exception 'Nicht erlaubt'; end if;
  if exists (select 1 from logbuch_echo e where e.player_id = uid and e.status = 'ki_offen') then return echo_ki_kontext(uid); end if;$n0$ in d) = 0 then
    if position($o0$if not fn_token_ok(p_token) then raise exception 'Nicht erlaubt'; end if;$o0$ in d) = 0 then raise exception 'Patch quest_nachschub_context(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if not fn_token_ok(p_token) then raise exception 'Nicht erlaubt'; end if;$o0$, $n0$if not fn_token_ok(p_token) then raise exception 'Nicht erlaubt'; end if;
  if exists (select 1 from logbuch_echo e where e.player_id = uid and e.status = 'ki_offen') then return echo_ki_kontext(uid); end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_nachschub_install(text,text,text,text,jsonb,jsonb,jsonb)'::regprocedure);
  if position($n0$raise exception 'Unbekannter Entwurf'; end if;
  if exists (select 1 from logbuch_echo e where e.player_id = uid and e.tid = p_tid) then return echo_ki_install(uid, p_tid, p_titel, p_def, p_rollen, p_rollen_namen); end if;$n0$ in d) = 0 then
    if position($o0$raise exception 'Unbekannter Entwurf'; end if;$o0$ in d) = 0 then raise exception 'Patch quest_nachschub_install(text,text,text,text,jsonb,jsonb,jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$raise exception 'Unbekannter Entwurf'; end if;$o0$, $n0$raise exception 'Unbekannter Entwurf'; end if;
  if exists (select 1 from logbuch_echo e where e.player_id = uid and e.tid = p_tid) then return echo_ki_install(uid, p_tid, p_titel, p_def, p_rollen, p_rollen_namen); end if;$n0$);
  end if;
  execute d;
end $p$;


create or replace function public.quest_nachschub_fail(p_token text, p_tid text) returns void language plpgsql security definer set search_path = public as $$
declare e logbuch_echo;
begin
  if not fn_token_ok(p_token) then return; end if;
  update quest_templates set art = 'verworfen' where id = p_tid and owner_id = auth.uid() and art = 'entwurf';
  select * into e from logbuch_echo where player_id = auth.uid() and tid = p_tid and status = 'ki_schreibt';
  if e.id is not null then perform echo_vorlage(e.id); end if;
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_nachschub_bedarf(uuid)'::regprocedure);
  if position($n0$select exists (select 1 from quest_templates where owner_id = p_uid and not (def ? 'echo') and erstellt_at >=$n0$ in d) = 0 then
    if position($o0$select exists (select 1 from quest_templates where owner_id = p_uid and erstellt_at >=$o0$ in d) = 0 then raise exception 'Patch quest_nachschub_bedarf(uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select exists (select 1 from quest_templates where owner_id = p_uid and erstellt_at >=$o0$, $n0$select exists (select 1 from quest_templates where owner_id = p_uid and not (def ? 'echo') and erstellt_at >=$n0$);
  end if;
  if position($n1$select count(*) into n from quest_templates where owner_id = p_uid and not (def ? 'echo');$n1$ in d) = 0 then
    if position($o1$select count(*) into n from quest_templates where owner_id = p_uid;$o1$ in d) = 0 then raise exception 'Patch quest_nachschub_bedarf(uuid): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$select count(*) into n from quest_templates where owner_id = p_uid;$o1$, $n1$select count(*) into n from quest_templates where owner_id = p_uid and not (def ? 'echo');$n1$);
  end if;
  if position($n2$exists (select 1 from quest_templates where owner_id = p_uid and art = 'entwurf' and not (def ? 'echo') and erstellt_at > now() - interval '10 minutes')$n2$ in d) = 0 then
    if position($o2$exists (select 1 from quest_templates where owner_id = p_uid and art = 'entwurf' and erstellt_at > now() - interval '10 minutes')$o2$ in d) = 0 then raise exception 'Patch quest_nachschub_bedarf(uuid): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$exists (select 1 from quest_templates where owner_id = p_uid and art = 'entwurf' and erstellt_at > now() - interval '10 minutes')$o2$, $n2$exists (select 1 from quest_templates where owner_id = p_uid and art = 'entwurf' and not (def ? 'echo') and erstellt_at > now() - interval '10 minutes')$n2$);
  end if;
  execute d;
end $p$;


-- ───────────── Quest-Brett: höchstens 5 Aushänge, ein neuer alle 3–5 Std. ─────────────
create or replace function public.brett_belegt(p_uid uuid) returns int language sql stable security definer set search_path = public as $$
  select (select count(*) from quest_offers o where o.player_id = p_uid and o.slot <> 'individuell' and o.status in ('offen', 'angenommen')
            and (o.slot like 'folge%' or o.tag >= berlin_day() - 6))::int
       + (select count(*) from logbuch_echo e where e.player_id = p_uid and e.status in ('ki_offen', 'ki_schreibt'))::int $$;

create or replace function public.brett_folge_neu(p_uid uuid) returns boolean language plpgsql security definer set search_path = public as $$
declare d date := berlin_day(); t quest_templates; alt jsonb; rol jsonb;
begin
  for t in select q.* from quest_templates q where q.art = 'brett' and q.def ? 'voraus'
      and exists (select 1 from chronicle c where c.player_id = p_uid and c.key in (select jsonb_array_elements_text(q.def->'voraus'->'chronik')) and (c.created_at at time zone 'Europe/Berlin')::date < d)
      and not exists (select 1 from quest_runs r where r.player_id = p_uid and r.quest_id = q.id and r.status in ('fertig', 'laeuft'))
      and not exists (select 1 from quest_offers o where o.player_id = p_uid and o.template_id = q.id and o.status in ('offen', 'angenommen')) loop
    select r.rollen into alt from quest_runs r where r.player_id = p_uid and r.quest_id = t.def->'voraus'->>'von' and r.status = 'fertig' order by r.updated_at desc limit 1;
    rol := null;
    if alt is not null and not exists (select 1 from jsonb_object_keys(coalesce(t.rollen, '{}'::jsonb)) x where not alt ? x
                                       or not exists (select 1 from npcs n where n.id = (alt->x->>'id')::bigint and n.tot_at is null)) then
      select coalesce(jsonb_object_agg(x, alt->x), '{}'::jsonb) into rol from jsonb_object_keys(coalesce(t.rollen, '{}'::jsonb)) x;
    end if;
    rol := coalesce(rol, q_cast(p_uid, t.rollen));
    if rol is not null then
      insert into quest_offers (player_id, tag, slot, template_id, rollen) values (p_uid, d, 'folge_' || left(t.id, 40), t.id, rol) on conflict do nothing;
      if found then return true; end if;
    end if;
  end loop;
  return false;
end $$;

-- Bunt gemischt: Ziel am Brett 2 leichte, 2 mittlere, 1 schwerer; gewählt wird die Stufe, die am meisten fehlt
create or replace function public.brett_zufall_neu(p_uid uuid) returns boolean language plpgsql security definer set search_path = public as $$
declare d date := berlin_day(); st int; runde int; t quest_templates; rol jsonb; sl text;
begin
  for st in select s from (values (1, 2), (2, 2), (3, 1)) v(s, ziel)
      order by ziel - (select count(*) from quest_offers o join quest_templates q on q.id = o.template_id where o.player_id = p_uid and o.status in ('offen', 'angenommen')
                        and o.slot <> 'individuell' and (o.slot like 'folge%' or o.tag >= d - 6) and coalesce(q.schwierigkeit, 2) = v.s) desc, random() loop
    -- erlaubte Namen je Stufe und Tag (Tabellenregel): leicht 2, mittel 2, schwer 1
    sl := (select x from unnest(case st when 1 then array['einfach', 'einfach2'] when 2 then array['mittel', 'mittel2'] else array['schwer'] end) x
            where not exists (select 1 from quest_offers o where o.player_id = p_uid and o.tag = d and o.slot = x) limit 1);
    continue when sl is null;
    for runde in 1..3 loop
      for t in select q.* from quest_templates q
          where q.art = 'brett' and q.schwierigkeit = st and not (q.def ? 'voraus') and not (q.def ? 'echo') and q.owner_id is null and q_welt_ok(q.voraussetzung)
            and not exists (select 1 from quest_offers o where o.player_id = p_uid and o.template_id = q.id and (o.status in ('offen', 'angenommen') or (runde < 3 and o.tag > d - case when runde = 1 then 30 else 10 end)))
            and not exists (select 1 from quest_runs r where r.player_id = p_uid and r.quest_id = q.id and (r.status = 'laeuft' or (runde < 3 and r.status = 'fertig' and r.started_at > now() - interval '30 days')))
          order by (select max(o.tag) from quest_offers o where o.player_id = p_uid and o.template_id = q.id) nulls first, random() loop
        rol := q_cast(p_uid, t.rollen);
        continue when rol is null;
        insert into quest_offers (player_id, tag, slot, template_id, rollen) values (p_uid, d, sl, t.id, rol) on conflict do nothing;
        if found then return true; end if;
      end loop;
    end loop;
  end loop;
  return false;
end $$;

create or replace function public.quest_board() returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); d date := berlin_day(); st quest_brett_stand; erst boolean; ok boolean; neu int := 0;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  -- Was eine Woche niemand nimmt, wird abgenommen
  update quest_offers set status = 'abgelaufen' where player_id = uid and status = 'offen' and tag < d - 6 and slot not like 'folge%' and slot <> 'individuell';
  perform echo_pflege(uid);
  select * into st from quest_brett_stand where player_id = uid;
  erst := st.player_id is null;
  if erst then insert into quest_brett_stand (player_id, naechste_at) values (uid, now()) returning * into st; end if;
  loop
    exit when brett_belegt(uid) >= 5 or neu >= 5;
    exit when not erst and st.naechste_at > now();
    ok := echo_starten(uid);
    if not ok then ok := brett_folge_neu(uid); end if;
    if not ok then ok := brett_zufall_neu(uid); end if;
    exit when not ok;
    neu := neu + 1;
    update quest_brett_stand set naechste_at = greatest(st.naechste_at, now() - interval '5 hours') + make_interval(mins => 180 + floor(random() * 121)::int)
      where player_id = uid returning * into st;
  end loop;
  -- Brett voll: der nächste Aushang kommt, sobald wieder Platz ist (aber nicht rückwirkend mehrere)
  if brett_belegt(uid) >= 5 and st.naechste_at < now() then update quest_brett_stand set naechste_at = now() where player_id = uid returning * into st; end if;
  return json_build_object('tag', d, 'max', 5, 'belegt', brett_belegt(uid),
    'neu_ab', case when brett_belegt(uid) < 5 then greatest(st.naechste_at, now()) end,
    'nachladen', exists (select 1 from logbuch_echo e where e.player_id = uid and e.status = 'ki_offen'),
    'angebote', (select coalesce(json_agg(json_build_object('id', o.id, 'slot', o.slot, 'status', o.status, 'run', o.run_id, 'ziel', o.ziel, 'tag', o.tag,
        'bis', case when o.slot like 'folge%' or o.slot = 'individuell' then null else o.tag + 6 end,
        'titel', coalesce(tp.titel, 'Eigenes Abenteuer'), 'template', o.template_id, 'schwierigkeit', tp.schwierigkeit,
        'folge', o.slot like 'folge%', 'anzeige', tp.def->>'anzeige', 'kampf', case when tp.def ? 'anzeige' then q_kampf(tp.def) end,
        'dauer', case when tp.id is not null then quest_dauer(tp.id) end, 'szenen', (select count(*) from jsonb_object_keys(coalesce(tp.def->'szenen', '{}'::jsonb))),
        'kurz', q_fill(coalesce(tp.kurz, o.ziel, ''), (select coalesce(jsonb_object_agg(key, value->>'name'), '{}'::jsonb) from jsonb_each(o.rollen))),
        'rollen', (select coalesce(json_agg(json_build_object('rolle', tp.rollen->>key, 'id', (value->>'id')::bigint, 'name', value->>'name', 'beruf', value->>'beruf')), '[]'::json) from jsonb_each(o.rollen) where value ? 'id'))
      order by (o.slot like 'folge%') desc, coalesce(tp.schwierigkeit, 9), o.created_at), '[]'::json)
      from quest_offers o left join quest_templates tp on tp.id = o.template_id
      where o.player_id = uid and (
        (o.slot = 'individuell' and o.tag = d)
        or (o.slot like 'folge%' and (o.status in ('offen', 'angenommen') or o.tag = d))
        or (o.slot not like 'folge%' and o.slot <> 'individuell' and ((o.status in ('offen', 'angenommen') and o.tag >= d - 6) or (o.status = 'erledigt' and o.tag = d))))
  ));
end $$;


-- Ersatz-Vorlagen (nur über das Logbuch, nie zufällig am Brett)
insert into public.quest_templates (id, titel, beschreibung, kurz, art, schwierigkeit, rollen, def)
select e->>'id', e->>'titel', e->>'kurz', e->>'kurz', 'brett', 2, e->'rollen', jsonb_build_object('start', e->>'start', 'szenen', e->'szenen', 'echo', e->>'bereich')
  from jsonb_array_elements($q$[{"id":"e_menschen_gut","titel":"Eine Bitte unter vier Augen","kurz":"Ein Fuhrmann richtet dir aus, dass {A} aus {O} dich sprechen will. Es eile, und es gehe um etwas, das man nicht jedem erzählt.","rollen":{"A":"Bittet um Hilfe"},"start":"auftrag","szenen":{"auftrag":{"ort":"dorf","text":"Der Fuhrmann kaut auf einem Halm. „{A} schickt mich. Sagte, du würdest kommen – nach allem, was war.“ Mehr weiß er nicht. Oder er sagt es nicht.","optionen":[{"text":"Gleich aufbrechen","weiter":"weg"},{"text":"„Was genau hat {A} gesagt?“","tag":"[Menschenkenntnis]","probe":{"id":"menschenkenntnis","dc":11},"erfolg":{"text":"Er zögert, dann senkt er die Stimme: „Hatte Angst. Einer will Geld, das nicht geschuldet ist.“","weiter":"weg","folgen":{"flag":["gewarnt"]}},"misserfolg":{"text":"Er zuckt die Schultern und treibt seine Ochsen an.","weiter":"weg"}}]},"weg":{"ort":"wald","text":"Du gehst los. Der Weg ist matschig, die Hecken tropfen.","reise":{"minuten":1,"weiter":"treffen"}},"treffen":{"ort":"dorf","text":"{A} wartet hinter der Scheune, nicht in der Stube. „Du hast mir einmal geholfen, ohne zu fragen, was es dir bringt. Darum frage ich dich und nicht den Rat.“ Ein Händler hat {A} Saatgut auf Pump gegeben, zu einem Zins, der jede Woche wächst. Morgen kommt er mit zwei Knechten.","optionen":[{"text":"Den Schuldschein genau lesen","tag":"[Altes Wissen]","probe":{"id":"altes_wissen","dc":12},"erfolg":{"text":"Das Siegel ist echt, die Zahl nicht: Jemand hat aus einer Drei eine Acht gemacht. Die Tinte ist frischer.","weiter":"haendler","folgen":{"flag":["betrug"]}},"misserfolg":{"text":"Für dich sieht alles ordentlich aus. Das macht es nicht besser.","weiter":"haendler"}},{"text":"„Wir reden mit ihm, wenn er kommt.“","weiter":"haendler"}]},"haendler":{"ort":"dorf","gefahr":true,"text":"Der Händler kommt pünktlich, freundlich wie ein Messer. Seine Knechte bleiben am Tor stehen und schauen sich die Ställe an.","optionen":[{"text":"Ihm die geänderte Zahl zeigen","wenn":{"flag":"betrug"},"weiter":"ende_gut","ergebnis":"Er sieht lange auf den Schein. Dann reißt er ihn in zwei Teile. „Ein Schreiberfehler. Die Drei gilt.“"},{"text":"„Du nimmst, was geschuldet ist. Keinen Pfennig mehr.“","tag":"[Einschüchtern]","probe":{"id":"einschuechtern","dc":12},"erfolg":{"text":"Du stellst dich zwischen ihn und die Scheune. Er rechnet nach, laut und schnell, und kommt plötzlich auf eine viel kleinere Zahl.","weiter":"ende_gut"},"misserfolg":{"text":"Er lacht. Am Ende zahlt {A} – und du legst etwas dazu, damit er geht.","weiter":"ende_teuer"}},{"text":"Einen Teil aus deinem Dorf beisteuern","weiter":"ende_teuer"}]},"ende_gut":{"ort":"dorf","ende":true,"text":"{A} lehnt lange am Zaun, als der Händler fort ist. „Zweimal jetzt“, sagt {A} nur. Das reicht.","folgen":{"sym":{"A":6},"merkt":{"A":"{held} ist wieder für mich eingestanden, als der Händler mich ausnehmen wollte."},"chronik":["echo_handel","Ich habe {A} vor einem betrügerischen Händler bewahrt."],"beute":{"stufe":1,"chance":0.6,"text":"{A} drückt dir etwas in die Hand, das lange in einer Truhe lag."}}},"ende_teuer":{"ort":"dorf","ende":true,"text":"Der Händler zieht ab, zufrieden. {A} schämt sich und dankt dir trotzdem. Dein Dorf merkt es an den Vorräten.","folgen":{"sym":{"A":4},"merkt":{"A":"{held} hat mir mit eigenem Gut aus der Klemme geholfen."},"dorf":{"waren":-2}}}},"bereich":"menschen_gut"},{"id":"e_menschen_schlecht","titel":"Ein Stein vor der Tür","kurz":"Heute Morgen lag ein Stein mit einem Zettel vor deiner Tür. Im Dorf heißt es, {A} rede seit einer Weile schlecht über dich.","rollen":{"A":"Trägt dir etwas nach","B":"Hat es gehört"},"start":"auftrag","szenen":{"auftrag":{"ort":"dorf","text":"Auf dem Zettel steht nur: „Manche vergessen nicht.“ {B} tritt verlegen von einem Fuß auf den anderen. „{A} erzählt überall, du hättest damals nur an dich gedacht. Die Leute hören zu.“","optionen":[{"text":"Gleich zu {A} gehen","weiter":"gegenueber"},{"text":"Erst herumhören, was dahintersteckt","tag":"[Menschenkenntnis]","probe":{"id":"menschenkenntnis","dc":11},"erfolg":{"text":"Nach und nach kommt es heraus: Seit damals ist bei {A} einiges schiefgegangen. Nicht alles davon war deine Schuld, aber manches.","weiter":"gegenueber","folgen":{"flag":["grund"]}},"misserfolg":{"text":"Du hörst nur Gerede, jedes anders.","weiter":"gegenueber"}}]},"gegenueber":{"ort":"dorf","text":"{A} sieht dich kommen und bleibt sitzen. „Du schon wieder.“","optionen":[{"text":"Ansprechen, was seitdem bei {A} schiefging","wenn":{"flag":"grund"},"weiter":"versoehnung","ergebnis":"{A} schweigt lange. „Du weißt es also.“ Die Schultern sinken ein Stück."},{"text":"„Ich habe damals Fehler gemacht. Was kann ich tun?“","tag":"[Beruhigen]","probe":{"id":"beruhigen","dc":11},"erfolg":{"text":"{A} mustert dich, als suche er die Lüge in deinem Gesicht. Er findet keine.","weiter":"versoehnung"},"misserfolg":{"text":"„Jetzt? Jetzt kommst du?“ {A} steht auf und geht ins Haus.","weiter":"ende_kalt"}},{"text":"„Wenn du ein Problem mit mir hast, sag es mir ins Gesicht.“","tag":"[Einschüchtern]","probe":{"id":"einschuechtern","dc":12},"erfolg":{"text":"{A} wird blass und nickt knapp. Das Gerede wird aufhören. Freunde werdet ihr keine.","weiter":"ende_ruhe"},"misserfolg":{"text":"{A} lacht dir ins Gesicht. Ein paar Leute haben zugesehen.","weiter":"ende_kalt"}}]},"versoehnung":{"ort":"dorf","text":"„Das Dach über dem Stall ist eingebrochen. Allein schaffe ich das nicht vor dem nächsten Regen.“","optionen":[{"text":"Mit anpacken","tag":"[Anpacken]","probe":{"id":"anpacken","dc":10},"erfolg":{"text":"Bis zum Abend liegen neue Schindeln. Ihr redet kaum, aber es ist ein gutes Schweigen.","weiter":"ende_gut"},"misserfolg":{"text":"Du rutschst ab und schürfst dir den Arm auf. Ihr macht trotzdem weiter, bis es dunkel wird.","weiter":"ende_gut"}}]},"ende_gut":{"ort":"dorf","ende":true,"text":"Am nächsten Tag liegt kein Stein vor deiner Tür, sondern ein Laib Brot. Ohne Zettel.","folgen":{"sym":{"A":6,"B":1},"merkt":{"A":"{held} ist zu mir gekommen und hat mit angepackt, statt sich zu rechtfertigen."},"chronik":["echo_versoehnt","Ich habe mich mit {A} ausgesprochen."],"dorf":{"stimmung":1}}},"ende_ruhe":{"ort":"dorf","ende":true,"text":"Das Gerede verstummt. Wenn {A} dir begegnet, schaut {A} weg.","folgen":{"sym":{"A":-3},"merkt":{"A":"{held} hat mir gedroht."}}},"ende_kalt":{"ort":"dorf","ende":true,"text":"Es bleibt, wie es war. Manche im Dorf grüßen dich eine Spur kühler.","folgen":{"sym":{"A":-2},"merkt":{"A":"{held} kam, aber mit leeren Worten."}}}},"bereich":"menschen_schlecht"},{"id":"e_tier","titel":"Am Waldrand","kurz":"Seit Tagen zeigt sich {T} am Waldrand, jeden Abend ein Stück näher an den Ställen. {B} will dem mit dem Speer ein Ende machen.","rollen":{"B":"Will den Speer nehmen"},"start":"auftrag","szenen":{"auftrag":{"ort":"dorf","text":"{B} hält den Speer schon in der Hand. „Jeden Abend kommt {T} näher an die Ställe. Ich warte nicht, bis etwas passiert.“","optionen":[{"text":"„Lass mich erst nachsehen.“","weiter":"rand"},{"text":"„Mach, was du für richtig hältst.“","weiter":"ende_speer"}]},"rand":{"ort":"wald","text":"Am Waldrand findest du Spuren und schließlich {TA} selbst: mager, vorsichtig, ein Lauf zieht nach. Das ist kein Tier, das jagt. Es hat Hunger.","optionen":[{"text":"Den Spuren zurück in den Wald folgen","tag":"[Spuren lesen]","probe":{"id":"spuren","dc":11},"erfolg":{"text":"Die Spur endet an einer Drahtschlinge voller Haare und Blut. Jemand aus dem Dorf hat sie gelegt und vergessen.","weiter":"entscheidung","folgen":{"flag":["schlinge"]}},"misserfolg":{"text":"Im Laub verlierst du die Spur.","weiter":"entscheidung"}},{"text":"Langsam näher gehen","tag":"[Beruhigen]","probe":{"id":"beruhigen","dc":12},"erfolg":{"text":"Du bleibst stehen, gehst in die Hocke, wartest. Das Tier flieht nicht. Für einen Atemzug seht ihr euch an.","weiter":"entscheidung","folgen":{"flag":["ruhig"]}},"misserfolg":{"text":"Ein Ast knackt, und das Tier ist im Unterholz verschwunden.","weiter":"entscheidung"}}]},"entscheidung":{"ort":"wald","text":"Die Sonne steht schon tief. Im Dorf wartet {B} mit dem Speer.","optionen":[{"text":"{B} die Schlinge zeigen","wenn":{"flag":"schlinge"},"weiter":"ende_gut","ergebnis":"{B} dreht den Draht in den Händen. „Die ist von uns. Ich hole die anderen auch raus.“"},{"text":"Abfälle weit weg vom Dorf auslegen, damit das Tier dort frisst","weiter":"ende_gut","ergebnis":"Du schleppst Knochen und Schalen bis zur alten Lichtung. Am Morgen sind sie fort, die Ställe unberührt."},{"text":"{B} gewähren lassen","weiter":"ende_speer"}]},"ende_gut":{"ort":"dorf","ende":true,"text":"{T} kommt nicht mehr an die Ställe. Manchmal, in der Dämmerung, bewegt sich etwas am Saum und verschwindet wieder.","folgen":{"sym":{"B":2},"merkt":{"B":"{held} hat mich vom Speer abgehalten. Vielleicht war das gut so."},"chronik":["echo_tier_waldrand","Ich habe {TA} am Waldrand vor dem Speer bewahrt."],"dorf":{"stimmung":1}}},"ende_speer":{"ort":"dorf","ende":true,"text":"Am nächsten Morgen ist Ruhe am Waldrand. {B} spricht nicht darüber, und du fragst nicht.","folgen":{"sym":{"B":1}}}},"bereich":"tiere"},{"id":"e_ort","titel":"Ein Bote mit Nachricht","kurz":"Ein Bote aus {O} fragt in {H} nach dir. In {O} gibt es Streit, und dein Name ist dabei gefallen.","rollen":{},"start":"auftrag","szenen":{"auftrag":{"ort":"dorf","text":"Der Bote ist jung und außer Atem. „In {O} streiten sie, wer das Holz aus dem Gemeindewald bekommt. Einer hat gesagt: Holt den aus {H}, der kennt uns schon.“","optionen":[{"text":"Nach {O} gehen","weiter":"weg"},{"text":"„Und was habe ich davon?“","weiter":"weg","ergebnis":"Der Bote grinst schief. „Ein warmes Essen. Und dass man in {O} deinen Namen gut ausspricht.“"}]},"weg":{"ort":"wald","text":"Der Weg nach {O} führt durch kahlen Wald. Der Bote redet die ganze Zeit.","reise":{"minuten":1,"weiter":"platz"}},"platz":{"ort":"dorf","text":"Auf dem Platz von {O} stehen sich zwei Familien gegenüber. Die einen haben viele Herde und wenig Land, die anderen das Land und das Recht auf ihrer Seite. Alle schauen auf dich.","optionen":[{"text":"Eine Teilung nach Herdstellen vorschlagen","tag":"[Feilschen]","probe":{"id":"feilschen","dc":11},"erfolg":{"text":"Du rechnest es vor, Herd für Herd. Am Ende murren beide – und schlagen ein.","weiter":"ende_gut"},"misserfolg":{"text":"Die Zahlen verwirren mehr, als sie helfen. Man geht ohne Einigung auseinander.","weiter":"ende_streit"}},{"text":"An das erinnern, was beide verbindet","tag":"[Überreden]","probe":{"id":"ueberreden","dc":12},"erfolg":{"text":"Du sprichst vom letzten Winter und von den Kindern beider Familien. Es wird still auf dem Platz. Dann reicht einer die Hand.","weiter":"ende_gut"},"misserfolg":{"text":"Ein Zwischenruf, Gelächter, und der Moment ist vorbei.","weiter":"ende_streit"}},{"text":"Für die Ärmeren Partei ergreifen","weiter":"ende_partei"}]},"ende_gut":{"ort":"dorf","ende":true,"text":"Abends sitzt du mit beiden Familien am selben Tisch. Man spricht in {O} noch lange davon.","folgen":{"ansehen":2,"chronik":["echo_ort_einigung","Ich habe in {O} den Streit um den Gemeindewald geschlichtet."],"beute":{"stufe":1,"chance":0.5,"text":"Zum Abschied gibt man dir etwas aus der Gemeindetruhe."}}},"ende_streit":{"ort":"dorf","ende":true,"text":"Du gehst ohne Einigung. Der Bote begleitet dich ein Stück und sagt nichts mehr.","folgen":{}},"ende_partei":{"ort":"dorf","ende":true,"text":"Die eine Hälfte von {O} liebt dich jetzt. Die andere schließt die Fensterläden, wenn du vorbeigehst.","folgen":{"chronik":["echo_ort_partei","Ich habe in {O} für die Ärmeren Partei ergriffen."],"dorf":{"stimmung":1}}}},"bereich":"orte"}]$q$::jsonb) e
on conflict (id) do update set titel = excluded.titel, beschreibung = excluded.beschreibung, kurz = excluded.kurz, art = excluded.art, schwierigkeit = excluded.schwierigkeit, rollen = excluded.rollen, def = excluded.def;

-- Rückwirkend füllen und Takt
select public.logbuch_sammeln(interval '100 years');
select cron.schedule('mossheart-logbuch', '*/20 * * * *', 'select public.logbuch_tick()');
