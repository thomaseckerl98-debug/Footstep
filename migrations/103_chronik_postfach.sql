-- 103: Chronik und Postfach (erzeugt von tools/m103.py)
create table if not exists story_kapitel (nr int primary key, akt int not null, titel text not null, text text not null, dauer_tage numeric not null default 4, effekte jsonb not null default '[]');
create table if not exists story_stand (id int primary key default 1, kapitel int not null default 0, seit timestamptz, flags jsonb not null default '{}');
create table if not exists story_log (kapitel int primary key, at timestamptz not null default now(), text text);
create table if not exists story_stimmen (player_id uuid not null, kapitel int not null, wahl text not null, at timestamptz not null default now(), primary key (player_id, kapitel));
create table if not exists spiel_updates (id bigserial primary key, at timestamptz not null default now(), titel text not null, text text not null);
create table if not exists news_gelesen (player_id uuid not null, key text not null, at timestamptz not null default now(), primary key (player_id, key));
create table if not exists news_leser (player_id uuid primary key, start_at timestamptz not null);
alter table story_kapitel enable row level security; alter table story_stand enable row level security; alter table story_log enable row level security;
alter table story_stimmen enable row level security; alter table spiel_updates enable row level security; alter table news_gelesen enable row level security; alter table news_leser enable row level security;
alter table schlachten add column if not exists krieg_beitrag bigint;
alter table schlachten add column if not exists story int;
insert into story_stand (id, kapitel, seit) values (1, 0, null) on conflict (id) do nothing;
insert into story_kapitel (nr, akt, titel, text, dauer_tage, effekte) values
(1, 1, 'Der Silberhirsch', 'Im ersten Frost sahen zwei Jäger aus Hollerbrück an der Furt von Furtenau einen weißen Hirsch. Er trank, hob den Kopf, sah sie an – und war fort, ehe einer den Bogen spannte. Die Alten in den Schenken wissen, was das heißt: Der Silberhirsch zeigt sich nur, wenn sich das Land wendet.

In derselben Woche erzählt man in Moosherz hinter vorgehaltener Hand, König Ottokar habe beim Morgengebet Blut in sein Tuch gehustet. Der Hof schweigt.

Und im Hügelland finden Dorfmeister wieder Briefe unter der Tür, versiegelt mit einem schwarzen Raben. Niemand weiß, wer sie bringt.', 4, '[{"typ": "reise", "name": "Hirte Tönnies", "von": "hollerbrueck", "nach": "furtenau", "stunden": 10, "text": "Tönnies will dem Fährmann Gerwin erzählen, was die Jäger an der Furt gesehen haben."}, {"typ": "marke", "art": "spuren", "ort": "furtenau", "stunden": 96, "text": "Hufspuren eines Hirsches im Ufereis bei Furtenau. Niemand hat sie zertreten."}]'::jsonb),
(2, 1, 'Das Siegel im Wachs', 'Die Schreiberin Irmentrud hält zwei Briefe gegen das Licht der Kanzlei: einen Rabenbrief aus dem Hügelland und eine alte Urkunde aus Rabenfels. Im Wachs beider Siegel ist dieselbe Kerbe – ein Sprung im Ring, so fein wie ein Haar.

Es ist nicht der Ring des Grafen. Es ist der Ring des Burgvogts Ragnolf. Wulfhard der Graue, alt und müde, weiß womöglich nichts davon, was in seinem Namen geschrieben wird. Die Kanzlerin lässt die Briefe einschließen und sagt niemandem etwas – nicht einmal dem König.

In der Nacht verlässt Kaplan Severin Rabenfels durch eine Pforte, die eigentlich vermauert ist. Er trägt etwas bei sich, das er nach Kloster Morgenstern bringen will, bevor Ragnolf es merkt.', 4, '[{"typ": "beziehung", "a": "rabenfels", "b": "moosherz", "art": "rivalitaet", "grund": "Rabenbriefe im Hügelland"}, {"typ": "reise", "name": "Kaplan Severin", "von": "rabenfels", "nach": "morgenstern", "stunden": 16, "text": "Kaplan Severin flieht mit einem versiegelten Brief nach Kloster Morgenstern."}]'::jsonb),
(3, 1, 'Fieber hinter dem Tor', 'Severin erreicht das Kloster mit Fieber im Leib und einem Brief des Grafen an seine Tochter. Gerlinde liest ihn im Kreuzgang und wird bleich: Ihr Vater ist krank, und er schreibt, sie solle kommen, „ehe der Vogt die Tore für immer schließt“.

Sie bricht noch am selben Abend auf. Doch an der Grenzfeste Weißwacht stehen Ragnolfs Leute mit Fackeln. „Das Fleckfieber“, sagt der Hauptmann. „Niemand kommt hinein, niemand hinaus.“ Hinter ihm auf der Mauer hängen zwei Deserteure im Wind.

Gerlinde wartet drei Tage im Schnee vor dem Tor. Dann reitet sie fort – nicht zurück zum Kloster, sondern nach Süden, Richtung Krähenstieg, wo die Männer in den grauen Mänteln für jeden arbeiten, der zahlt.', 4, '[{"typ": "ereignis", "art": "seuche", "ort": "rabenfels", "tage": 6, "text": "Das Fleckfieber wütet in Rabenfels. Die Grenze ist geschlossen."}, {"typ": "reise", "name": "Gerlinde von Rabenfels", "von": "morgenstern", "nach": "weisswacht", "stunden": 18, "text": "Gerlinde reitet zu ihrem kranken Vater – doch die Grenze ist dicht."}, {"typ": "marke", "art": "wache", "ort": "weisswacht", "stunden": 120, "text": "Ragnolfs Wachen vor Weißwacht. Niemand kommt durch."}]'::jsonb),
(4, 1, 'Der Tod des Grafen', 'Die Glocken von Rabenfels läuten in einer Nacht ohne Mond: Wulfhard der Graue ist tot. Am Morgen tritt Burgvogt Ragnolf auf den Burghof, den Ring des Grafen am Finger, und verkündet: Die Erbin Gerlinde sei auf dem Weg durch das Fiebergebiet gestorben. Er führe die Grafschaft „bis zur Klärung“.

Niemand widerspricht. Wer dreißig Jahre lang seine Befehle ausgeführt hat, widerspricht nicht.

Doch in Krähenstieg, in einer Stube über der Schmiede, sitzt eine Frau in grauem Mantel und hört dem Boten zu. Sie lacht nicht und weint nicht. Sie legt einen Lederbeutel auf den Tisch und sagt zu den Graumänteln: „Das Silber aus Eisgrund gehört mir. Wer mir hilft, es zu holen, bekommt ein Zehntel.“', 4, '[{"typ": "herrscher", "reich": "rabenfels", "name": "Burgvogt Ragnolf"}, {"typ": "ereignis", "art": "trauer", "ort": "rabenfels", "tage": 4, "text": "Rabenfels trauert um Graf Wulfhard den Grauen."}, {"typ": "marke", "art": "lager", "ort": "kraehenstieg", "stunden": 240, "text": "In Krähenstieg sammeln sich Graumäntel um eine Frau, die man für tot hält."}]'::jsonb),
(5, 2, 'Der Ruf der Krone', 'König Ottokar lässt sich auf den Thron tragen, weil er nicht mehr stehen kann. Vor dem versammelten Hof zerreißt er einen Rabenbrief und wirft die Fetzen ins Feuer. „Ein Vogt, der Briefe in meine Täler schickt, ist kein Graf, sondern ein Dieb.“

Er ruft alle Orte des Königreichs zur Huldigung – auch das Hügelland, das seit Hartmuts Zeiten kaum Abgaben zahlt. Wer dem König Truppen stellt, wird belohnt. Wer sich weigert, steht „nicht mehr unter dem Schutz der Krone“.

Damit beginnt, was die Chronisten später den Kronenkrieg nennen. Die Reiche erheben Anspruch auf jedes Dorf. Wer in einem Reich lebt, das Krieg führt, darf jetzt auch die Dörfer des Feindes erobern – selbst jene, in denen andere Abenteurer wohnen.', 5, '[{"typ": "flag", "name": "kronenkrieg"}, {"typ": "krieg", "a": "moosherz", "b": "rabenfels", "grund": "Rabenbriefe und ein falscher Graf"}]'::jsonb),
(6, 2, 'Die Brücke von Hollerbrück', 'In der Nacht kommen sie über den Fluss: dreißig Männer in grauen Mänteln, Pech in Krügen, die Ruder mit Lumpen umwickelt. Kordula, die Brückenwächterin von Hollerbrück, sieht die Fackeln zu spät. Mit drei Knechten hält sie die Brücke, bis das Holz unter ihren Füßen brennt. Am Morgen treibt nur noch ihr Schild den Fluss hinunter.

Der Müller Anselm findet am Ufer einen toten Angreifer. Unter dem grauen Mantel trägt er das Wams der Moosherzer Stadtwache. Hauptmann Bruno schwört, keiner seiner Männer fehle.

Aber Anselm hat das Wams aufgehoben und in seiner Mühle versteckt. Wer bezahlt Graumäntel, um eine Brücke des eigenen Königs zu verbrennen?', 4, '[{"typ": "marke", "art": "ruinen", "ort": "hollerbrueck", "stunden": 120, "text": "Die Brücke von Hollerbrück ist verbrannt. Kordula hielt sie bis zuletzt."}, {"typ": "tat", "ort": "hollerbrueck", "titel": "Kordulas letzte Wacht", "text": "Die Brückenwächterin Kordula fiel, als Graumäntel die Brücke von Hollerbrück anzündeten.", "geruecht": "Man sagt, einer der Angreifer habe das Wams der Moosherzer Stadtwache getragen."}]'::jsonb),
(7, 2, 'Herzog Ansgars Spiel', 'Irmentrud kann nicht mehr schlafen. Seit der Sache mit dem Siegel liest sie jede Urkunde zweimal. In dieser Nacht findet sie im Schreibpult des Herzogs Ansgar einen Entwurf in seiner Handschrift, an Markgräfin Ysolde gerichtet: „Kammwacht soll Euch gehören, wenn Ihr mir zur Krone verhelft, sobald der Alte stirbt.“

Darunter ein Zeichen, das Irmentrud kennt: ein kleiner Ring mit einem Raben. Ansgar, Ragnolf und die Graumäntel – sie alle zahlen in dieselbe Kasse.

Irmentrud steckt den Brief nicht ein. Sie schreibt ihn ab, Wort für Wort, und legt das Original zurück. Dann bittet sie die Einzigen um Rat, denen am Hof niemand etwas schuldet: die Leute aus dem Hügelland.', 4, '[{"typ": "wahl", "frage": "Irmentrud hat eine Abschrift von Herzog Ansgars Verrat. Was rätst du ihr?", "optionen": [["kanzlei", "Bring die Abschrift zur Kanzlerin"], ["schweigen", "Schweig und warte ab – es ist zu gefährlich"]]}, {"typ": "marke", "art": "wache", "ort": "moosherz", "stunden": 96, "text": "Am Hof von Moosherz traut keiner mehr dem anderen."}]'::jsonb),
(8, 2, 'Die Nacht der offenen Tore', 'Ginsterhof schläft, als die Riegel zurückgeschoben werden. Der Dorfvogt, ein Vetter des Herzogs Ansgar, steht selbst am Tor und hält die Laterne. Die Reiter der Ostmark kommen ohne einen Schwertstreich herein.

Am Morgen weht über Ginsterhof die rote Traube von Brandenstein, und der Vogt sitzt mit neuem Mantel beim Frühstück.

In Moosherz tobt der König, bis er Blut hustet. Herzog Ansgar ist der Erste, der Strafe für die Verräter fordert – lauter als alle anderen. Irmentrud steht hinten im Saal und beißt sich auf die Lippe.', 4, '[{"typ": "ort_wechsel", "ort": "ginsterhof", "reich": "ostmark"}, {"typ": "marke", "art": "fahnen", "ort": "ginsterhof", "stunden": 120, "text": "Über Ginsterhof weht die Fahne der Ostmark. Kein Schwert wurde gezogen."}, {"typ": "tat", "ort": "ginsterhof", "titel": "Ginsterhof fällt kampflos", "text": "Der Vogt von Ginsterhof öffnete den Reitern der Ostmark die Tore.", "geruecht": "Der Vogt soll ein Vetter des Herzogs Ansgar sein."}]'::jsonb),
(9, 2, 'Gerlindes Rückkehr', 'Sie reiten an einem klaren Morgen aus Krähenstieg: vierzig Graumäntel und an ihrer Spitze eine Frau, die man in Rabenfels längst begraben hat. Gerlinde trägt den grauen Mantel offen, darunter das Wappen ihres Vaters.

Ihr Ziel ist Weißwacht, die Grenzfeste, vor der sie im Schnee gewartet hat. Ragnolf lässt die Tore schließen und die Mauern besetzen. „Eine Tote kann keine Burg fordern“, sagt er.

Wer im Moosland ein Schwert führt, kann sich jetzt entscheiden, auf welcher Seite er vor Weißwacht steht. Gewinnt Gerlinde die Feste, schwört ihr der Norden der Grafschaft die Treue. Verliert sie, ist sie wirklich tot – diesmal für alle.', 5, '[{"typ": "reise", "name": "Gerlinde und die Graumäntel", "art": "heer", "von": "kraehenstieg", "nach": "weisswacht", "stunden": 12, "anzahl": 40, "farbe": "#6a6a70", "text": "Gerlinde zieht mit vierzig Graumänteln gegen Weißwacht."}, {"typ": "schlacht", "ort": "weisswacht", "a_name": "Gerlinde und die Graumäntel", "v_name": "Burgvogt Ragnolf", "a_ort": "kraehenstieg", "v_ort": "weisswacht", "faktor": 0.95, "grund": "Gerlinde von Rabenfels fordert ihr Erbe zurück. Weißwacht ist der Schlüssel zum Norden der Grafschaft."}]'::jsonb),
(10, 3, 'Der König ist tot', 'Am Morgen des ersten Schnees stirbt König Ottokar, ohne Kammwacht zurückgewonnen zu haben. Noch vor der Totenmesse streiten sich die Mächtigen im Dom.

Herzog Ansgar beansprucht die Krone für sich: Das Reich brauche jetzt einen Mann, der ein Schwert halten könne. Die Kanzlerin hält dagegen ein Pergament hoch, das der König drei Tage vor seinem Tod gesiegelt hat: Seine Enkelin Adela, sechzehn Jahre alt, soll Königin werden – mit der Kanzlerin als Vormund, bis sie volljährig ist.

Ansgar nennt das Pergament eine Fälschung. Die Kanzlerin nennt Ansgar einen Verräter, aber beweisen kann sie es nicht – noch nicht. Beide Seiten schicken Boten in alle Dörfer. Jeder, der im Moosland einen Namen hat, soll sich erklären.', 5, '[{"typ": "herrscher", "reich": "moosherz", "name": "Der Thronrat"}, {"typ": "ereignis", "art": "trauer", "ort": "moosherz", "tage": 5, "text": "Moosherz trauert um König Ottokar."}, {"typ": "wahl", "frage": "Wer soll Moosherz regieren?", "optionen": [["adela", "Für Adela und die Kanzlerin"], ["ansgar", "Für Herzog Ansgar"]]}]'::jsonb),
(11, 3, 'Silber aus Eisgrund', 'Die Silbermine von Eisgrund liegt still. Wer sie hält, hält den Krieg im Norden am Leben, und jeder weiß es.

Ragnolf schickt einen Boten nach Moosherz, nicht zum Thronrat, sondern direkt zu Herzog Ansgar: Silber für ein Bündnis, sobald Ansgar König ist. Der Salzbund erfährt davon über seine Händler. Der Rat der Reeder lässt ausrichten, er werde jedem den Handel sperren, der zuerst Blut am Hof vergießt.

Im Hügelland zählt man die Tage bis zur Entscheidung. Und in der Mühle von Hollerbrück hängt noch immer ein Wams der Moosherzer Stadtwache, an dem ein Rabenring eingenäht ist.', 4, '[{"typ": "zwischenstand"}, {"typ": "beziehung", "a": "salzbund", "b": "rabenfels", "art": "rivalitaet", "grund": "Silber aus Eisgrund"}]'::jsonb),
(12, 3, 'Wer die Krone trägt', 'Die Entscheidung fällt nicht in einer Schlacht, sondern im Dom von Moosherz, vor allen Fahnen des Landes.', 30, '[{"typ": "finale"}]'::jsonb)
on conflict (nr) do update set akt = excluded.akt, titel = excluded.titel, text = excluded.text, dauer_tage = excluded.dauer_tage, effekte = excluded.effekte;
create or replace function sch_echt(s schlachten) returns boolean language sql stable as $$
  select s.art <> 'belagerung' or s.krieg_id is not null or s.krieg_beitrag is not null or s.story is not null or s.a_spieler is not null or coalesce(s.erobern, false) $$;

create or replace function story_flag(p_name text) returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select (flags->>p_name)::boolean from story_stand where id = 1), false) $$;

-- Krieg zwischen zwei bestimmten Reichen beginnen (für die Hauptstory); hält die Regeln: höchstens zwei Kriege, kein Reich doppelt
create or replace function krieg_starten(p_a text, p_b text, p_grund text) returns bigint language plpgsql security definer set search_path = public as $$
declare kid bigint; eid bigint; an text; bn text; txt text;
begin
  if (select count(*) from welt_kriege where status = 'aktiv') >= 2 then return null; end if;
  if exists (select 1 from welt_kriege k where k.status = 'aktiv' and (p_a in (k.a_reich, k.b_reich) or p_b in (k.a_reich, k.b_reich))) then return null; end if;
  insert into welt_kriege (a_reich, b_reich, a_ort, b_ort, grund)
  values (p_a, p_b, (select sitz from welt_reiche where id = p_a), (select sitz from welt_reiche where id = p_b), p_grund) returning id into kid;
  an := krieg_reich_name(p_a); bn := krieg_reich_name(p_b);
  txt := 'Krieg! ' || an || ' und ' || bn || ' greifen zu den Waffen – ' || p_grund || '. Wer sich einer Seite anschließt, macht sich Freunde und Feinde.';
  insert into welt_ereignisse (ort, ziel, art, text, von, bis, ref)
    select a_ort, b_ort, 'fehde', txt, now(), now() + interval '15 days', 'krieg:' || kid from welt_kriege where id = kid returning id into eid;
  update welt_kriege set ereignis_id = eid where id = kid;
  perform welt_tat_neu('krieg', (select a_ort from welt_kriege where id = kid), 'Krieg zwischen ' || an || ' und ' || bn, txt, 'Man munkelt, ' || an || ' und ' || bn || ' rüsten zum Krieg.', 3, null, jsonb_build_object('krieg', kid));
  return kid;
end $$;

create or replace function story_reise(p_name text, p_art text, p_von text, p_nach text, p_stunden numeric, p_text text, p_anzahl int default 1, p_farbe text default null) returns void language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from welt_orte where id = p_von) or not exists (select 1 from welt_orte where id = p_nach) then return; end if;
  insert into welt_reisende (art, name, text, von, nach, ab, bis, anzahl, farbe)
  values (coalesce(p_art, 'npc'), p_name, p_text, p_von, p_nach, now(), now() + make_interval(mins => round(p_stunden * 60)::int), coalesce(p_anzahl, 1), coalesce(p_farbe, '#7a4a8a'));
end $$;

-- Ergebnis der Schlacht um Weißwacht (Kapitel 9): Hat Gerlinde gesiegt?
create or replace function story_gerlinde_sieg() returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select not (s.ergebnis->>'v_sieg')::boolean from schlachten s where s.story = 9 and s.status = 'vorbei' and s.ergebnis ? 'v_sieg' order by s.id desc limit 1), false) $$;

create or replace function story_finale() returns text language plpgsql security definer set search_path = public as $$
declare adela int; ansgar int; kanzlei int; schweig int; gerl boolean := story_gerlinde_sieg(); txt text := ''; sieger_m text;
begin
  adela := (select count(*) from story_stimmen where kapitel = 10 and wahl = 'adela');
  ansgar := (select count(*) from story_stimmen where kapitel = 10 and wahl = 'ansgar');
  kanzlei := (select count(*) from story_stimmen where kapitel = 7 and wahl = 'kanzlei');
  schweig := (select count(*) from story_stimmen where kapitel = 7 and wahl = 'schweigen');
  -- Irmentruds Abschrift wiegt schwer, wenn man ihr geraten hat, sie zu zeigen
  if kanzlei > schweig then adela := adela + 2; end if;
  if adela >= ansgar then
    sieger_m := 'adela';
    update welt_reiche set herrscher = 'Königin Adela' where id = 'moosherz';
    txt := 'Als Herzog Ansgar im Dom die Hand nach der Krone ausstreckt, tritt Irmentrud vor. Sie liest seine Abschrift laut vor, Wort für Wort, vor allen Fahnen des Landes. Danach ist es sehr still. Ansgar flieht noch in derselben Nacht nach Brandenstein, und Adela wird mit sechzehn Jahren gekrönt. Die Kanzlerin steht hinter ihr – und niemand weiß, wer von beiden in Zukunft wirklich regiert.';
    if exists (select 1 from welt_beziehungen where art = 'rivalitaet' and ((a = 'moosherz' and b = 'brandenstein') or (a = 'brandenstein' and b = 'moosherz'))) then
      update welt_beziehungen set grund = 'Brandenstein gewährt dem Verräter Ansgar Zuflucht' where art = 'rivalitaet' and ((a = 'moosherz' and b = 'brandenstein') or (a = 'brandenstein' and b = 'moosherz'));
    else insert into welt_beziehungen (a, b, art, grund) values ('moosherz', 'brandenstein', 'rivalitaet', 'Brandenstein gewährt dem Verräter Ansgar Zuflucht'); end if;
  else
    sieger_m := 'ansgar';
    update welt_reiche set herrscher = 'König Ansgar' where id = 'moosherz';
    if exists (select 1 from welt_orte where id = 'kammwacht' and village_id is null and herr is null) then perform welt_ort_wechsel('kammwacht', 'ostmark'); end if;
    txt := 'Die Kanzlerin hält ihr Pergament hoch, doch die Ritter im Dom schauen auf Herzog Ansgar, nicht auf sie. Ansgar setzt sich die Krone selbst auf. Am nächsten Morgen übergibt er Kammwacht an die Ostmark, „als Zeichen des Friedens“. Adela verschwindet mit der Kanzlerin aus der Stadt. Manche sagen, nach Salzwacht. Manche sagen, nach Kloster Morgenstern.';
  end if;
  if gerl then
    update welt_reiche set herrscher = 'Gräfin Gerlinde' where id = 'rabenfels';
    txt := txt || E'\n\nIm Norden zieht Gerlinde nach dem Sieg bei Weißwacht in Rabenfels ein. Ragnolf ergibt sich ohne Kampf, als seine eigenen Leute ihm den Ring vom Finger ziehen. Gerlinde lässt ihn nicht hängen. Sie lässt ihn in den Kerker werfen, in dem ihr Vater früher die Deserteure warten ließ.';
  else
    update welt_reiche set herrscher = 'Graf Ragnolf' where id = 'rabenfels';
    txt := txt || E'\n\nIm Norden bleibt Ragnolf Herr von Rabenfels. Seit der Niederlage bei Weißwacht hat niemand Gerlinde gesehen. Die Graumäntel in Krähenstieg tragen seither einen neuen Ring – und schweigen, wenn man nach ihr fragt.';
  end if;
  txt := txt || E'\n\nDer Silberhirsch wurde seitdem nicht mehr gesehen. Doch an der Furt von Furtenau sagen die Alten, das Land habe sich nur ein erstes Mal gewendet.';
  update story_stand set flags = flags || jsonb_build_object('finale', sieger_m, 'gerlinde', gerl) where id = 1;
  return txt;
end $$;

create or replace function story_kapitel_ausfuehren(p_nr int) returns void language plpgsql security definer set search_path = public as $$
declare k story_kapitel; e jsonb; extra text := ''; sid bigint; uid uuid; o welt_orte;
begin
  select * into k from story_kapitel where nr = p_nr; if k.nr is null then return; end if;
  update story_stand set kapitel = p_nr, seit = now() where id = 1;
  for e in select * from jsonb_array_elements(k.effekte) loop
    begin
      case e->>'typ'
        when 'flag' then update story_stand set flags = flags || jsonb_build_object(e->>'name', true) where id = 1;
        when 'krieg' then
          if krieg_starten(e->>'a', e->>'b', e->>'grund') is null then
            update story_stand set flags = flags || jsonb_build_object('krieg_wartet', e) where id = 1;
            extra := extra || E'\n\nNoch stehen die Heere anderswo im Feld – doch der Krieg zwischen ' || krieg_reich_name(e->>'a') || ' und ' || krieg_reich_name(e->>'b') || ' wird kommen, sobald sie frei sind.';
          end if;
        when 'beziehung' then
          if not exists (select 1 from welt_beziehungen w where w.art = e->>'art' and ((w.a = (select sitz from welt_reiche where id = e->>'a') and w.b = (select sitz from welt_reiche where id = e->>'b')) or (w.b = (select sitz from welt_reiche where id = e->>'a') and w.a = (select sitz from welt_reiche where id = e->>'b')))) then
            insert into welt_beziehungen (a, b, art, grund) values ((select sitz from welt_reiche where id = e->>'a'), (select sitz from welt_reiche where id = e->>'b'), e->>'art', e->>'grund');
          end if;
        when 'herrscher' then update welt_reiche set herrscher = e->>'name' where id = e->>'reich';
        when 'ereignis' then insert into welt_ereignisse (ort, art, text, von, bis) values (e->>'ort', e->>'art', e->>'text', now(), now() + make_interval(days => (e->>'tage')::int));
        when 'marke' then perform welt_marke_setzen(e->>'art', e->>'ort', (e->>'stunden')::numeric, e->>'text', 'story:' || p_nr);
        when 'reise' then perform story_reise(e->>'name', coalesce(e->>'art', 'npc'), e->>'von', e->>'nach', (e->>'stunden')::numeric, e->>'text', coalesce((e->>'anzahl')::int, 1), e->>'farbe');
        when 'ort_wechsel' then
          select * into o from welt_orte where id = e->>'ort';
          if o.id is not null and o.village_id is null and o.herr is null then perform welt_ort_wechsel(o.id, e->>'reich'); end if;
        when 'tat' then perform welt_tat_neu('story', e->>'ort', e->>'titel', e->>'text', e->>'geruecht', 3, null, jsonb_build_object('kapitel', p_nr));
        when 'schlacht' then
          sid := sch_neu('belagerung', e->>'ort', e->>'a_name', e->>'v_name', e->>'a_ort', e->>'v_ort',
                         round(dorf_staerke(e->>'v_ort') * coalesce((e->>'faktor')::numeric, 1), 1), dorf_staerke(e->>'v_ort'), e->>'grund', 'banditen', null, null);
          update schlachten set story = p_nr where id = sid;
        when 'wahl' then
          for uid in select id from profiles where character_name is not null loop
            perform hinweis_neu(uid, 'entscheide', 'Kapitel ' || p_nr || ': ' || (e->>'frage'), 'Deine Stimme zählt – das Ende der Geschichte hängt davon ab, wie die Abenteurer im Moosland sich entscheiden.',
              jsonb_build_object('story_wahl', p_nr, 'optionen', e->'optionen'));
          end loop;
        when 'zwischenstand' then
          if story_gerlinde_sieg() then
            perform welt_ort_wechsel('weisswacht', 'frei'); perform welt_ort_wechsel('foehrenbach', 'frei');
            perform welt_marke_setzen('fahnen', 'weisswacht', 240, 'Weißwacht und Föhrenbach haben Gerlinde die Treue geschworen.', 'story:' || p_nr);
            extra := extra || E'\n\nNach ihrem Sieg bei Weißwacht schwören Weißwacht und Föhrenbach Gerlinde die Treue. Ragnolf hält nur noch Rabenfels und die Mine von Eisgrund.';
          else
            extra := extra || E'\n\nVor Weißwacht ist Gerlindes Sturm gescheitert. Die Graumäntel haben sich zurückgezogen, und von Gerlinde fehlt jede Spur.';
          end if;
        when 'finale' then extra := extra || E'\n\n' || story_finale();
        else null;
      end case;
    exception when others then perform tick_fehler_merken('story ' || p_nr || ' ' || (e->>'typ'), sqlerrm);
    end;
  end loop;
  insert into story_log (kapitel, at, text) values (p_nr, now(), k.text || extra) on conflict (kapitel) do update set at = now(), text = excluded.text;
end $$;

-- Takt der Hauptstory (stündlich): das nächste Kapitel kommt, wenn das aktuelle seine Zeit hatte
create or replace function story_tick() returns int language plpgsql security definer set search_path = public as $$
declare s story_stand; d numeric; w jsonb;
begin
  select * into s from story_stand where id = 1;
  -- ein verschobener Krieg aus der Story beginnt, sobald es die Lage zulässt
  w := s.flags->'krieg_wartet';
  if w is not null and krieg_starten(w->>'a', w->>'b', w->>'grund') is not null then update story_stand set flags = flags - 'krieg_wartet' where id = 1; end if;
  if s.kapitel = 0 then perform story_kapitel_ausfuehren(1); return 1; end if;
  d := (select dauer_tage from story_kapitel where nr = s.kapitel);
  if s.seit is not null and now() >= s.seit + make_interval(mins => round(coalesce(d, 4) * 1440)::int) and exists (select 1 from story_kapitel where nr = s.kapitel + 1) then
    perform story_kapitel_ausfuehren(s.kapitel + 1); return s.kapitel + 1;
  end if;
  return 0;
end $$;

create or replace function story_waehlen(p_kapitel int, p_wahl text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); opt jsonb; txt text;
begin
  opt := (select e->'optionen' from story_kapitel k, jsonb_array_elements(k.effekte) e where k.nr = p_kapitel and e->>'typ' = 'wahl' limit 1);
  if opt is null or not exists (select 1 from jsonb_array_elements(opt) o where o->>0 = p_wahl) then raise exception 'Diese Wahl gibt es nicht.'; end if;
  if (select kapitel from story_stand where id = 1) > p_kapitel + 1 then raise exception 'Dafür ist es zu spät – die Geschichte ist weitergegangen.'; end if;
  insert into story_stimmen (player_id, kapitel, wahl) values (uid, p_kapitel, p_wahl) on conflict (player_id, kapitel) do update set wahl = excluded.wahl, at = now();
  update hinweise set erledigt = true where player_id = uid and ref->>'story_wahl' = p_kapitel::text;
  txt := (select o->>1 from jsonb_array_elements(opt) o where o->>0 = p_wahl);
  return json_build_object('ok', true, 'text', 'Deine Stimme ist gezählt: „' || txt || '“. Bis zum nächsten Kapitel kannst du sie noch ändern.');
end $$;

-- Eigene Angriffe gegen einen Kriegsgegner zählen für den Krieg
create or replace function krieg_beitrag_werten(p_id bigint, p_vsieg boolean) returns void language plpgsql security definer set search_path = public as $$
declare s schlachten; k welt_kriege; sieger text; sa int; sb int;
begin
  select * into s from schlachten where id = p_id; if s.krieg_beitrag is null then return; end if;
  select * into k from welt_kriege where id = s.krieg_beitrag and status = 'aktiv' for update; if k.id is null then return; end if;
  sieger := sch_seite_reich(p_id, case when p_vsieg then 'V' else 'A' end);
  if sieger = k.a_reich then update welt_kriege set siege_a = siege_a + 1 where id = k.id;
  elsif sieger = k.b_reich then update welt_kriege set siege_b = siege_b + 1 where id = k.id; else return; end if;
  perform welt_marke_setzen('schlachtfeld', s.ort, 24 * 14, 'Schlachtfeld: ' || s.a_name || ' gegen ' || s.v_name || '. ' || case when p_vsieg then s.v_name || ' hielt stand.' else s.a_name || ' siegte.' end, 'schlacht:' || p_id);
  select siege_a, siege_b into sa, sb from welt_kriege where id = k.id;
  if greatest(sa, sb) >= 3 then perform krieg_beenden(k.id); end if;
end $$;

-- Ruhm für die Anzeige im Charakter
create or replace function ruhm_info() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); r int; n int; mx int;
begin
  r := coalesce((select ruhm from profiles where id = uid), 0); n := (select count(*) from welt_orte where herr = uid); mx := nebendorf_max(uid);
  return json_build_object('ruhm', r, 'nebendoerfer', n, 'max', mx, 'naechstes_bei', mx * 120, 'erobern_ab', 60, 'erobern_krieg_ab', 30,
    'quellen', json_build_array('Schlachten gewinnen (bis +12)', 'Bewaffnete zu Kämpfen schicken (+2 bis +6)', 'Am Ende eines Krieges (+5 bis +30)', 'Gildenaufträge mit gutem Ausgang'));
end $$;
create or replace function erobern_info(p_ziel text) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); heim text := heim_ort(uid); o welt_orte; ruhm int; st int; kr numeric; bed int; n int; mx int; befreien boolean; h welt_orte; im_krieg boolean; ruhm_bed int;
        spielerdorf boolean; gross boolean; story_ok boolean; l jsonb;
begin
  select * into o from welt_orte where id = p_ziel;
  if o.id is null or heim is null then return json_build_object('ok', false, 'grund', 'Kein Ziel.'); end if;
  if o.herr = uid then return json_build_object('ok', false, 'grund', 'Gehört dir schon.'); end if;
  befreien := o.id = heim and o.herr is not null;
  if befreien then
    return json_build_object('ok', not exists (select 1 from schlachten where status <> 'vorbei' and (a_ort = p_ziel or v_ort = p_ziel or ort = p_ziel)), 'befreien', true,
      'text', 'Erhebt euch gegen ' || (select character_name from profiles where id = o.herr) || ' und holt euch euer Dorf zurück.');
  end if;
  select * into h from welt_orte where id = heim;
  im_krieg := exists (select 1 from welt_kriege k where k.status = 'aktiv' and ((k.a_reich = h.reich and k.b_reich = o.reich) or (k.a_reich = o.reich and k.b_reich = h.reich)));
  ruhm := coalesce((select p.ruhm from profiles p where p.id = uid), 0); ruhm_bed := case when im_krieg then 30 else 60 end;
  st := dipl_stufe(dipl_punkte(heim, p_ziel)); kr := round(herr_staerke(uid)); bed := erobern_bedarf(o.art);
  n := (select count(*) from welt_orte where herr = uid); mx := nebendorf_max(uid);
  spielerdorf := o.village_id is not null; gross := o.art in ('stadt', 'grossstadt', 'burg');
  story_ok := (not spielerdorf or (story_flag('kronenkrieg') and im_krieg)) and (not gross or im_krieg);
  l := jsonb_build_array(
    jsonb_build_object('text', 'Ruhm ' || ruhm || ' von ' || ruhm_bed || case when im_krieg then ' (im Krieg reicht weniger)' else '' end, 'ok', ruhm >= ruhm_bed),
    jsonb_build_object('text', case when im_krieg then 'Kriegsgegner: ' || krieg_reich_name(o.reich) || ' liegt mit deinem Reich im Krieg' else 'Feindschaft: ' || dipl_name(st, true) || ' (' || st || ', nötig ≤ −4)' end, 'ok', im_krieg or st <= -4),
    jsonb_build_object('text', 'Kämpfer: etwa ' || kr || ' von ' || bed, 'ok', kr >= bed),
    jsonb_build_object('text', 'Nebendörfer: ' || n || ' von ' || mx || ' (das nächste ab ' || (mx * 120) || ' Ruhm)', 'ok', n < mx));
  if spielerdorf then l := l || jsonb_build_array(jsonb_build_object('text', 'Spielerdörfer nur im Kronenkrieg der Hauptstory und nur gegen ein Reich im Krieg', 'ok', story_flag('kronenkrieg') and im_krieg)); end if;
  if gross then l := l || jsonb_build_array(jsonb_build_object('text', 'Städte und Burgen nur gegen ein Reich, mit dem deines im Krieg liegt', 'ok', im_krieg)); end if;
  return json_build_object('ok', ruhm >= ruhm_bed and (im_krieg or st <= -4) and kr >= bed and n < mx and o.id <> heim and story_ok, 'befreien', false, 'im_krieg', im_krieg, 'bedingungen', l::json);
end $$;
create or replace function sch_seite_reich(p_s bigint, p_seite text) returns text language sql stable security definer set search_path = public as $$
  select case when coalesce(s.krieg_id, s.krieg_beitrag) is null then (select reich from welt_orte where id = case when p_seite = 'V' then s.v_ort else s.a_ort end)
              when p_seite = 'A' then (select reich from welt_orte where id = s.a_ort)
              else (select case when k.a_reich = (select reich from welt_orte where id = s.a_ort) then k.b_reich else k.a_reich end from welt_kriege k where k.id = coalesce(s.krieg_id, s.krieg_beitrag)) end
    from schlachten s where s.id = p_s $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_angriff_planen(text)'::regprocedure);
  if position($n0$'banditen', uid, null);
  -- Gegen einen Kriegsgegner zählt der Angriff für den Krieg
  update schlachten set krieg_beitrag = (select k.id from welt_kriege k, welt_orte a, welt_orte b where a.id = heim and b.id = p_ziel and k.status = 'aktiv'
    and ((k.a_reich = a.reich and k.b_reich = b.reich) or (k.a_reich = b.reich and k.b_reich = a.reich)) limit 1) where id = sid;
  if (select krieg_beitrag from schlachten where id = sid) is not null then st := -9; end if;$n0$ in d) = 0 then
    if position($o0$'banditen', uid, null);$o0$ in d) = 0 then raise exception 'Patch schlacht_angriff_planen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'banditen', uid, null);$o0$, $n0$'banditen', uid, null);
  -- Gegen einen Kriegsgegner zählt der Angriff für den Krieg
  update schlachten set krieg_beitrag = (select k.id from welt_kriege k, welt_orte a, welt_orte b where a.id = heim and b.id = p_ziel and k.status = 'aktiv'
    and ((k.a_reich = a.reich and k.b_reich = b.reich) or (k.a_reich = b.reich and k.b_reich = a.reich)) limit 1) where id = sid;
  if (select krieg_beitrag from schlachten where id = sid) is not null then st := -9; end if;$n0$);
  end if;
  if position($n1$'Der Angriff auf ' || o.name || ' ist beschlossen. ' || case when st = -9 then 'Er zählt für den Krieg deines Reiches.' when st >= 0$n1$ in d) = 0 then
    if position($o1$'Der Angriff auf ' || o.name || ' ist beschlossen. ' || case when st >= 0$o1$ in d) = 0 then raise exception 'Patch schlacht_angriff_planen(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'Der Angriff auf ' || o.name || ' ist beschlossen. ' || case when st >= 0$o1$, $n1$'Der Angriff auf ' || o.name || ' ist beschlossen. ' || case when st = -9 then 'Er zählt für den Krieg deines Reiches.' when st >= 0$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen(bigint)'::regprocedure);
  if position($n0$  begin perform schlacht_kartenfolgen(p_id, vsieg); exception when others then perform tick_fehler_merken('kartenfolgen ' || p_id, sqlerrm); end;
  begin perform krieg_beitrag_werten(p_id, vsieg); exception when others then perform tick_fehler_merken('krieg_beitrag ' || p_id, sqlerrm); end;$n0$ in d) = 0 then
    if position($o0$  begin perform schlacht_kartenfolgen(p_id, vsieg); exception when others then perform tick_fehler_merken('kartenfolgen ' || p_id, sqlerrm); end;$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  begin perform schlacht_kartenfolgen(p_id, vsieg); exception when others then perform tick_fehler_merken('kartenfolgen ' || p_id, sqlerrm); end;$o0$, $n0$  begin perform schlacht_kartenfolgen(p_id, vsieg); exception when others then perform tick_fehler_merken('kartenfolgen ' || p_id, sqlerrm); end;
  begin perform krieg_beitrag_werten(p_id, vsieg); exception when others then perform tick_fehler_merken('krieg_beitrag ' || p_id, sqlerrm); end;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_uebersicht()'::regprocedure);
  if position($n0$coalesce(s.krieg_id, s.krieg_beitrag) = k.id$n0$ in d) = 0 then
    if position($o0$s.krieg_id = k.id$o0$ in d) = 0 then raise exception 'Patch krieg_uebersicht(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$s.krieg_id = k.id$o0$, $n0$coalesce(s.krieg_id, s.krieg_beitrag) = k.id$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_lohn(bigint,text,boolean)'::regprocedure);
  if position($n0$coalesce(s.krieg_id, s.krieg_beitrag) = k.id$n0$ in d) = 0 then
    if position($o0$s.krieg_id = k.id$o0$ in d) = 0 then raise exception 'Patch krieg_lohn(bigint,text,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$s.krieg_id = k.id$o0$, $n0$coalesce(s.krieg_id, s.krieg_beitrag) = k.id$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_held(bigint,text)'::regprocedure);
  if position($n0$coalesce(s.krieg_id, s.krieg_beitrag) = p_krieg$n0$ in d) = 0 then
    if position($o0$s.krieg_id = p_krieg$o0$ in d) = 0 then raise exception 'Patch krieg_held(bigint,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$s.krieg_id = p_krieg$o0$, $n0$coalesce(s.krieg_id, s.krieg_beitrag) = p_krieg$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.kriege_pruefen()'::regprocedure);
  if position($n0$  begin perform welt_reisende_tick(); exception when others then perform tick_fehler_merken('welt_reisende_tick', sqlerrm); end;
  begin perform story_tick(); exception when others then perform tick_fehler_merken('story_tick', sqlerrm); end;$n0$ in d) = 0 then
    if position($o0$  begin perform welt_reisende_tick(); exception when others then perform tick_fehler_merken('welt_reisende_tick', sqlerrm); end;$o0$ in d) = 0 then raise exception 'Patch kriege_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  begin perform welt_reisende_tick(); exception when others then perform tick_fehler_merken('welt_reisende_tick', sqlerrm); end;$o0$, $n0$  begin perform welt_reisende_tick(); exception when others then perform tick_fehler_merken('welt_reisende_tick', sqlerrm); end;
  begin perform story_tick(); exception when others then perform tick_fehler_merken('story_tick', sqlerrm); end;$n0$);
  end if;
  execute d;
end $p$;

insert into spiel_updates (titel, text, at) select v.t, v.x, now() - (v.n || ' minutes')::interval from (values ('Handel neu', 'Eure Händler kaufen jetzt selbst, was knapp wird, und verkaufen, was überläuft. Packesel tragen die Waren 10–20 Stunden über die Karte. Mehr Abkommen gibt es mit höherer Siedlungsstufe und einem Handelskontor.', 6), ('Siedlungsstufen', 'Aus dem Dorf wird ein Marktflecken, eine Stadt, eine Großstadt – mit Vorstadt, höheren Gebäuden und mehr Vorrat. Im Dorf-Fenster steht, was noch fehlt.', 5), ('Krieg und Intrigen', 'Höchstens zwei Kriege gleichzeitig, dafür mit Wendungen, Verrat und Hochzeiten mit Hintergedanken. Wer unterstützt, bekommt Dank, Ruhm, Erinnerungsstücke und seine eigene Geschichte.', 4), ('Die Welt lebt', 'Händler, Pilger, Boten, Ritter und bekannte Gesichter ziehen über die Karte. Banden sieht man kommen, bevor sie zuschlagen. Schlachtfelder und Ruinen bleiben eine Weile sichtbar.', 3), ('Gefährten', 'Nimm Mitspieler auf deine Quest mit: +2 auf jede Probe, und alle bekommen etwas davon. Einladen über die Figur im Dorf oder Diplomatie → Freunde.', 2), ('Die Chronik beginnt', 'Die Hauptgeschichte „Die Krone des Mooslands“ läuft jetzt für alle gleichzeitig – ein neues Kapitel alle vier bis fünf Tage. Wer eine Woche fehlt, liest einfach nach. Alles Neue steht ab jetzt hier im Tagebuch.', 1)) v(t, x, n) where not exists (select 1 from spiel_updates s where s.titel = v.t);
create or replace function news_postfach() returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := mein_dorf(uid); gid bigint := gilde_von(uid); start timestamptz;
begin
  if uid is null then return null; end if;
  insert into news_leser (player_id, start_at) values (uid, now() - interval '2 days') on conflict (player_id) do nothing;
  start := (select start_at from news_leser where player_id = uid);
  return (with items as (
      select 'charakter'::text kat, 'h:' || h.id key, h.titel, coalesce(h.text, '') text, h.erstellt at, (h.typ = 'entscheide' and not h.erledigt) aktion, h.ref
        from hinweise h where h.player_id = uid and h.erstellt > now() - interval '21 days'
      union all
      select 'dorf', 'v:' || l.id, case l.art when 'bau' then 'Auf der Baustelle' when 'amt' then 'Aus dem Dorfrat' when 'zuzug' then 'Neue Gesichter' when 'kampf' then 'Kampf um das Dorf'
                                                when 'krise' then 'Unruhe im Dorf' when 'gruendung' then 'Ein neuer Anfang' when 'gut' then 'Gute Nachricht' else 'Aus dem Dorf' end, l.text, l.at, false, null::jsonb
        from village_log l where l.village_id = vid and l.art not in ('handel', 'plan', 'hilfe') and l.at > now() - interval '14 days'
      union all
      select 'gilde', 'g:' || m.id, coalesce(gk_vorlagen()->m.vorlage->>'titel', 'Ein Gildenauftrag'), coalesce(m.ergebnis->>'text', ''), m.ende, false, null
        from gilde_missionen m where gid is not null and m.gilde_id = gid and m.status = 'fertig' and m.ende > now() - interval '21 days'
      union all
      select 'chronik', 's:' || sl.kapitel, 'Kapitel ' || k.nr || ' · ' || k.titel, coalesce(sl.text, k.text), sl.at, false, jsonb_build_object('akt', k.akt)
        from story_log sl join story_kapitel k on k.nr = sl.kapitel
      union all
      select 'welt', 't:' || t.id, t.titel, t.text || coalesce(E'\n\n' || t.geruecht, ''), t.at, false, null
        from welt_taten t where t.at > now() - interval '21 days' and t.art <> 'story' and (t.gross >= 2 or t.player_id = uid or t.art in ('intrige', 'krieg', 'frieden'))
      union all
      select 'updates', 'u:' || u.id, u.titel, u.text, u.at, false, null from spiel_updates u where u.at > now() - interval '60 days'
    ), mit as (
      select i.*, (i.at < start and i.kat <> 'chronik') or exists (select 1 from news_gelesen g where g.player_id = uid and g.key = i.key) gelesen,
             row_number() over (partition by i.kat order by i.at desc) rn from items i
    )
    select json_build_object(
      'zaehler', (select coalesce(json_object_agg(kat, n), '{}'::json) from (select kat, count(*) filter (where not gelesen and rn <= 40) n from mit group by kat) z),
      'offen', (select count(*) from hinweise h where h.player_id = uid and h.typ = 'entscheide' and not h.erledigt),
      'kapitel', (select json_build_object('nr', s.kapitel, 'titel', k.titel, 'naechstes', s.seit + make_interval(mins => round(k.dauer_tage * 1440)::int)) from story_stand s left join story_kapitel k on k.nr = s.kapitel where s.id = 1),
      'items', (select coalesce(json_agg(json_build_object('kat', kat, 'key', key, 'titel', titel, 'text', text, 'at', at, 'gelesen', gelesen, 'aktion', aktion, 'ref', ref) order by at desc), '[]'::json) from mit where rn <= 40)));
end $$;

create or replace function news_lesen(p_keys text[]) returns void language sql security definer set search_path = public as $$
  insert into news_gelesen (player_id, key) select auth.uid(), k from unnest(p_keys) k where auth.uid() is not null on conflict do nothing $$;
revoke all on function news_postfach(), news_lesen(text[]), story_waehlen(int, text), ruhm_info() from anon;