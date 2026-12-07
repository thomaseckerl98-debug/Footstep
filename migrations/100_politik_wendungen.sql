-- 100: Politik, Wendungen, Dank, weniger Konflikte (erzeugt von tools/m100.py)
create or replace function welt_marke_setzen(p_art text, p_ort text, p_stunden numeric, p_text text, p_quelle text default null) returns bigint language plpgsql security definer set search_path = public as $$
declare mid bigint;
begin
  if p_art is null or p_art not in ('lager', 'rauch', 'fahnen', 'wache', 'spuren', 'fest') or p_ort is null then return null; end if;
  delete from welt_marken where bis < now() - interval '1 day';
  insert into welt_marken (art, ort, text, bis, quelle) values (p_art, p_ort, left(p_text, 300), now() + make_interval(mins => round(greatest(1, p_stunden) * 60)::int), p_quelle) returning id into mid;
  return mid;
end $$;
alter table welt_kriege add column if not exists wendung_at timestamptz;
alter table welt_kriege add column if not exists wendungen int not null default 0;
alter table welt_kriege add column if not exists chronik jsonb not null default '[]';

-- ───────── Dank für Unterstützer ─────────
create or replace function schlacht_dank(p_id bigint, p_vsieg boolean) returns void language plpgsql security definer set search_path = public as $$
declare s schlachten; x record; gew boolean; ot text; feind text; rx text; sitz_x text; sitz_f text; hn text; rn text; txt text; vid bigint; heim text; ans int;
begin
  select * into s from schlachten where id = p_id; if s.id is null then return; end if;
  for x in select distinct on (t.player_id) t.player_id uid, t.seite, t.typ from schlacht_teilnehmer t
            where t.schlacht_id = p_id and t.player_id is not null and t.seite in ('A', 'V') order by t.player_id, (t.typ = 'spieler') desc loop
    gew := (x.seite = 'V') = p_vsieg;
    ot := case when x.seite = 'V' then s.v_ort else s.a_ort end;
    feind := case when x.seite = 'V' then s.a_ort else s.v_ort end;
    heim := heim_ort(x.uid);
    continue when ot is null or heim is not distinct from ot;   -- wer das eigene Dorf verteidigt, bekommt den Lohn schon in der Schlacht
    if s.krieg_id is not null then
      rx := (select reich from welt_orte where id = ot);
      select r.sitz, r.herrscher, r.name into sitz_x, hn, rn from welt_reiche r where r.id = rx;
      sitz_f := (select r.sitz from welt_reiche r where r.id = (select reich from welt_orte where id = feind));
      ans := case when gew then 5 else 2 end;
      if heim is not null then
        perform dipl_aendern(heim, coalesce(sitz_x, ot), case when gew then 6 else 3 end);
        if sitz_f is not null then perform dipl_aendern(heim, sitz_f, -3); end if;
      end if;
      perform ansehen_add(x.uid, ans, 'Für ' || coalesce(rn, ort_name(ot)) || ' gekämpft');
      if x.typ <> 'spieler' then update profiles set ruhm = coalesce(ruhm, 0) + case when gew then 6 else 2 end where id = x.uid; end if;
      txt := case when gew then coalesce(hn, 'Der Herrscher') || ' lässt ausrichten: ' || coalesce(rn, 'Das Reich') || ' vergisst nicht, wer an seiner Seite stand, als es zählte. Am Hof wird dein Name genannt.'
                  else 'Die Schlacht bei ' || ort_name(s.ort) || ' ging verloren. Doch ' || coalesce(hn, 'der Herrscher') || ' weiß, dass du gekommen bist, als andere zögerten – ' || coalesce(rn, 'das Reich') || ' steht in deiner Schuld.' end;
      perform hinweis_neu(x.uid, 'info', case when gew then 'Dank aus ' || ort_name(coalesce(sitz_x, ot)) else 'Ein Wort aus ' || ort_name(coalesce(sitz_x, ot)) end,
        txt || ' (Ansehen +' || ans || ', die Beziehung zu ' || coalesce(rn, ort_name(ot)) || ' wird deutlich besser.)', jsonb_build_object('schlacht_dank', p_id));
    else
      vid := (select village_id from welt_orte where id = ot);
      if vid is not null then
        insert into dorf_ansehen (player_id, village_id, ansehen, bis) values (x.uid, vid, case when gew then 8 else 4 end, now())
          on conflict (player_id, village_id) do update set ansehen = dorf_ansehen.ansehen + excluded.ansehen, bis = now();
      end if;
      if heim is not null then perform dipl_aendern(heim, ot, case when gew then 5 else 3 end); end if;
      if x.typ <> 'spieler' then
        update profiles set ruhm = coalesce(ruhm, 0) + case when gew then 5 else 2 end where id = x.uid;
        perform ansehen_add(x.uid, case when gew then 3 else 1 end, 'Hilfe für ' || ort_name(ot));
      end if;
      perform hinweis_neu(x.uid, 'info', case when gew then ort_name(ot) || ' dankt dir' else ort_name(ot) || ' vergisst deine Hilfe nicht' end,
        case when gew then 'Deine Leute standen mit auf der Mauer. In ' || ort_name(ot) || ' spricht man deinen Namen jetzt mit Respekt.'
             else 'Der Kampf ging verloren, aber in ' || ort_name(ot) || ' weiß jeder, dass du Hilfe geschickt hast. Das bleibt hängen.' end,
        jsonb_build_object('schlacht_dank', p_id));
    end if;
  end loop;
end $$;

-- ───────── Wendungen im Krieg ─────────
create or replace function wendung_name() returns text language sql volatile as $$
  select (array['Hauptmann Eberwin', 'Ritter Gunthram', 'die Bannerträgerin Hedda', 'Kastellan Ortwin', 'Feldmarschall Ruprecht', 'die Späherin Wenke', 'Bruder Anselm', 'Waffenmeister Dankrad', 'Lady Irmgard', 'der Kämmerer Volkmar'])[1 + floor(random() * 10)::int] $$;

-- Ein Spieler, der in diesem Krieg für das Reich gekämpft hat (für Gerüchte, in denen Taten weiterleben)
create or replace function krieg_held(p_krieg bigint, p_reich text) returns uuid language sql stable security definer set search_path = public as $$
  select t.player_id from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
   where s.krieg_id = p_krieg and t.player_id is not null
     and (select reich from welt_orte where id = case when t.seite = 'V' then s.v_ort else s.a_ort end) = p_reich
   order by random() limit 1 $$;

create or replace function krieg_staerke_mal(p_krieg bigint, p_reich text, p_f numeric) returns boolean language plpgsql security definer set search_path = public as $$
declare s schlachten;
begin
  select * into s from schlachten where krieg_id = p_krieg and status <> 'vorbei' order by id desc limit 1;
  if s.id is null then return false; end if;
  if (select reich from welt_orte where id = s.a_ort) = p_reich then update schlachten set a_basis = round(a_basis * p_f, 1) where id = s.id;
  elsif (select reich from welt_orte where id = s.v_ort) = p_reich then update schlachten set v_basis = round(v_basis * p_f, 1) where id = s.id;
  else return false; end if;
  return true;
end $$;

create or replace function krieg_wendung(p_krieg bigint) returns text language plpgsql security definer set search_path = public as $$
declare k welt_kriege; rx text; ry text; xn text; yn text; xh text; yh text; xs text; ys text; z record; nm text; wart text; titel text; txt text; ger text;
        held uuid; heldn text; wort text; dorf record; offen boolean; w numeric; tage numeric; ende boolean := false; uid uuid;
begin
  select * into k from welt_kriege where id = p_krieg and status = 'aktiv' for update; if k.id is null then return null; end if;
  -- Begünstigt wird meist, wer zurückliegt: so bleibt der Krieg spannend
  if k.siege_a = k.siege_b then rx := case when random() < 0.5 then k.a_reich else k.b_reich end;
  elsif random() < 0.65 then rx := case when k.siege_a < k.siege_b then k.a_reich else k.b_reich end;
  else rx := case when k.siege_a > k.siege_b then k.a_reich else k.b_reich end; end if;
  ry := case when rx = k.a_reich then k.b_reich else k.a_reich end;
  select name, herrscher, sitz into xn, xh, xs from welt_reiche where id = rx;
  select name, herrscher, sitz into yn, yh, ys from welt_reiche where id = ry;
  offen := exists (select 1 from schlachten where krieg_id = k.id and status <> 'vorbei');
  tage := extract(epoch from now() - k.beginn) / 86400;
  nm := wendung_name();
  w := random();
  wart := case
    when tage > 5 and not offen and abs(k.siege_a - k.siege_b) <= 1 and w < 0.12 and not exists (select 1 from jsonb_array_elements(k.chronik) e where e->>'art' = 'hochzeit') then 'hochzeit'
    when offen and w < 0.30 then 'ueberlaeufer'
    when offen and w < 0.45 then 'gift'
    when offen and w < 0.58 then 'dritte_macht'
    when w < 0.70 then 'speicher'
    when w < 0.82 then 'abtruennig'
    when offen and w < 0.92 then 'soeldner'
    else 'erbe' end;
  wort := xs;
  if wart = 'ueberlaeufer' then
    perform krieg_staerke_mal(k.id, rx, 1.2);
    titel := 'Der Überläufer';
    txt := 'In der Nacht ritt ' || nm || ' aus dem Lager von ' || yn || ' – die Schlachtpläne unter dem Mantel. Am Morgen kniete ' || nm || ' vor ' || xh || '. ' || yn || ' muss seine Aufstellung ändern, und niemand dort traut mehr dem Nebenmann.';
    ger := 'Man sagt, ' || nm || ' habe für einen Beutel Silber und ein Stück Land die Seiten gewechselt.';
  elsif wart = 'gift' then
    perform krieg_staerke_mal(k.id, ry, 0.85);
    titel := 'Der vergiftete Becher';
    txt := 'Beim Abendmahl im Heerlager von ' || yn || ' brach ' || nm || ' über dem Tisch zusammen. ' || nm || ' lebt, doch das Heer ist führungslos und verängstigt. Am Hof von ' || yh || ' zeigen alle Finger auf ' || xh || ' – aber manche flüstern, der Giftmischer trage die eigenen Farben.';
    ger := 'Wer hat den Wein gemischt? In ' || ort_name(ys) || ' wird hinter vorgehaltener Hand ein Name aus dem eigenen Rat genannt.';
    wort := ys;
  elsif wart = 'dritte_macht' then
    select r.id, r.name, r.sitz into z from welt_reiche r where r.id not in (rx, ry, 'frei') and r.aufgeloest is null and r.sitz is not null order by random() limit 1;
    if z.id is null then return null; end if;
    perform krieg_staerke_mal(k.id, rx, 1.15);
    if not exists (select 1 from welt_beziehungen where art = 'rivalitaet' and ((a = z.sitz and b = ys) or (a = ys and b = z.sitz))) then
      insert into welt_beziehungen (a, b, art, grund) values (z.sitz, ys, 'rivalitaet', 'heimlich ' || xn || ' im Krieg bezahlt');
    end if;
    titel := 'Silber aus dem Schatten';
    txt := 'Offiziell bleibt ' || z.name || ' neutral. Doch in den Lagern von ' || xn || ' tauchen plötzlich neue Schwerter, Pferde und Säcke voller Münzen auf. Als ' || yh || ' davon erfährt, wird aus kühler Höflichkeit offene Feindschaft mit ' || z.name || '.';
    ger := 'Ein Händler schwört, die Münzen in den Lagern von ' || xn || ' trügen das Zeichen von ' || z.name || '.';
  elsif wart = 'speicher' then
    select o.id, o.name into dorf from welt_orte o where o.reich = ry and o.village_id is null and o.art in ('dorf', 'burg', 'stadt') and o.id <> ys order by random() limit 1;
    if dorf.id is null then return null; end if;
    perform krieg_staerke_mal(k.id, ry, 0.9);
    insert into welt_ereignisse (ort, art, text, von, bis) values (dorf.id, 'brand', 'Die Kornspeicher von ' || dorf.name || ' brennen.', now(), now() + interval '30 hours');
    titel := 'Feuer in ' || dorf.name;
    txt := 'Kurz vor Mitternacht standen die Kornspeicher von ' || dorf.name || ' in Flammen. Die Wachen schwören, keinen Fremden gesehen zu haben. Ohne das Korn wird das Heer von ' || yn || ' bald hungern – und jeder Bauer dort fragt sich, wer im eigenen Ort für ' || xn || ' arbeitet.';
    ger := 'In ' || dorf.name || ' wurde ein Brandpfeil mit den Federn von ' || xn || ' gefunden. Oder hat ihn jemand dort hingelegt?';
    wort := dorf.id;
  elsif wart = 'abtruennig' then
    select o.id, o.name into dorf from welt_orte o where o.reich = ry and o.village_id is null and o.herr is null and o.art = 'dorf' and o.id <> ys
      and not exists (select 1 from schlachten s where s.ort = o.id and s.status <> 'vorbei') order by random() limit 1;
    if dorf.id is null then return null; end if;
    perform welt_ort_wechsel(dorf.id, 'frei');
    titel := 'Ein Brief, der nie ankommen sollte';
    txt := 'Späher von ' || xn || ' fingen einen Boten ab. Der Brief darin zeigte: ' || yh || ' wollte ' || dorf.name || ' für den Frieden opfern. Als die Abschrift in ' || dorf.name || ' an der Kirchentür hing, riss man die Fahnen von ' || yn || ' herunter. ' || dorf.name || ' ist jetzt frei – und hat keinen Grund, ' || yn || ' je wieder zu trauen.';
    ger := 'War der Brief echt? In ' || ort_name(ys) || ' schwört man, die Handschrift sei gefälscht.';
    wort := dorf.id;
  elsif wart = 'soeldner' then
    perform krieg_staerke_mal(k.id, rx, 1.2);
    titel := 'Gekaufte Klingen';
    txt := 'Die Söldner ohne Herrn, die neulich noch durch die Dörfer streiften, haben einen Herrn gefunden: ' || xh || ' zahlt besser als ' || yh || '. Über Nacht stehen fünfzig Klingen mehr im Lager von ' || xn || '.';
    ger := 'Man sagt, der Anführer der Söldner habe einen alten Groll gegen ' || yh || ' – das Gold sei nur ein Vorwand.';
  elsif wart = 'erbe' then
    update welt_kriege set siege_a = siege_a + case when rx = a_reich then 1 else 0 end, siege_b = siege_b + case when rx = b_reich then 1 else 0 end where id = k.id;
    titel := 'Ein Faustpfand';
    txt := 'Der Erbe von ' || yh || ' ritt mit kleiner Eskorte zur Jagd – und kam nicht zurück. Nun sitzt er als „Gast“ in ' || ort_name(xs) || '. ' || xh || ' lässt ausrichten, dem jungen Herrn fehle es an nichts. ' || yn || ' muss vorsichtiger kämpfen. Der Kriegsstand verschiebt sich um einen Punkt zugunsten von ' || xn || '.';
    ger := 'Manche sagen, der Erbe sei freiwillig mitgegangen. Er habe seinen Vater nie geliebt.';
  elsif wart = 'hochzeit' then
    titel := 'Ein Fest mit zwei Gesichtern';
    if random() < 0.5 then
      txt := 'Erschöpft vom Krieg schlossen ' || xh || ' und ' || yh || ' einen Pakt: Eine Hochzeit soll beide Häuser verbinden. Auf dem Fest wurde getanzt statt gekämpft, und am Morgen unterschrieben beide den Frieden. Wer hätte das gedacht?';
      ger := 'Ob der Frieden hält? Die Braut soll beim Ja-Wort geweint haben, und nicht vor Glück.';
      ende := true;
    else
      update welt_kriege set siege_a = siege_a + case when rx = a_reich then 1 else 0 end, siege_b = siege_b + case when rx = b_reich then 1 else 0 end where id = k.id;
      txt := 'Eine Hochzeit sollte den Krieg beenden. ' || yh || ' kam mit kleinem Gefolge zum Fest in ' || ort_name(xs) || '. Als die Musik verstummte, fielen die Türen zu. Viele von ' || yn || ' sahen den Morgen nicht. ' || xh || ' nennt es Gerechtigkeit, alle anderen nennen es Verrat. Der Kriegsstand verschiebt sich zugunsten von ' || xn || ' – doch kein Herrscher wird ' || xh || ' je wieder zu einem Fest einladen.';
      ger := 'Man sagt, nicht ' || xh || ', sondern ein Berater habe den Verrat geplant. Und dass dieser Berater früher in ' || ort_name(ys) || ' diente.';
      -- Verrat verbrennt Ruf bei allen anderen Höfen
      update welt_beziehungen set art = 'rivalitaet', grund = 'Verrat auf dem Hochzeitsfest' where art = 'buendnis' and (a = xs or b = xs);
    end if;
  end if;
  -- Taten leben weiter: wer für die begünstigte Seite gekämpft hat, wird im Gerücht genannt
  held := krieg_held(k.id, rx);
  if held is not null and wart not in ('gift', 'hochzeit') then
    heldn := (select character_name from profiles where id = held);
    ger := ger || ' Und mehr als einer schwört, ' || heldn || ' habe dabei die Hand im Spiel gehabt.';
    perform ansehen_add(held, 2, 'Gerücht: ' || titel);
    if heim_ort(held) is not null and xs is not null then perform dipl_aendern(heim_ort(held), xs, 2); end if;
    perform hinweis_neu(held, 'info', 'Man spricht von dir: ' || titel, 'Im Krieg zwischen ' || xn || ' und ' || yn || ' hat sich etwas gewendet – und man erzählt sich, du hättest dabei die Hand im Spiel gehabt. ' || xh || ' hört so etwas gern.', jsonb_build_object('wendung', k.id));
  end if;
  update welt_kriege set wendung_at = now(), wendungen = wendungen + 1, chronik = chronik || jsonb_build_array(jsonb_build_object('art', wart, 'titel', titel, 'at', now(), 'fuer', rx)) where id = k.id;
  perform welt_tat_neu('intrige', coalesce(wort, xs), titel, txt, ger, 2, null, jsonb_build_object('krieg', k.id, 'wendung', wart));
  -- Spieler in den beiden Reichen und alle, die in diesem Krieg gekämpft haben, hören davon
  for uid in select distinct p.id from profiles p where (select reich from welt_orte where id = heim_ort(p.id)) in (rx, ry)
             union select distinct t.player_id from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id where s.krieg_id = k.id and t.player_id is not null loop
    continue when uid = held;
    perform hinweis_neu(uid, 'info', 'Kriegsnachricht: ' || titel, txt, jsonb_build_object('wendung', k.id, 'nr', k.wendungen + 1));
  end loop;
  if ende then perform krieg_beenden(k.id); end if;
  return wart;
end $$;

-- ───────── Intrigen an den Höfen (zwischen den Kriegen) ─────────
create or replace function politik_wendung() returns text language plpgsql security definer set search_path = public as $$
declare ra welt_reiche; rb welt_reiche; w numeric := random(); titel text; txt text; ger text; wart text;
begin
  select * into ra from welt_reiche where id <> 'frei' and aufgeloest is null and sitz is not null order by random() limit 1;
  select r.* into rb from welt_reiche r where r.id not in ('frei', ra.id) and r.aufgeloest is null and r.sitz is not null
    and not exists (select 1 from welt_kriege k where k.status = 'aktiv' and r.id in (k.a_reich, k.b_reich)) order by random() limit 1;
  if ra.id is null or rb.id is null then return null; end if;
  if w < 0.22 then
    wart := 'grenze'; titel := 'Der versetzte Grenzstein';
    txt := 'Über Nacht stand der alte Grenzstein zwischen ' || ra.name || ' und ' || rb.name || ' dreihundert Schritt weiter im Land von ' || rb.name || '. ' || rb.herrscher || ' tobt, ' || ra.herrscher || ' spricht von einem Bauernstreich. Niemand glaubt das.';
    ger := 'Ein Steinmetz aus ' || ort_name(ra.sitz) || ' soll in jener Nacht drei Silberstücke ausgegeben haben.';
  elsif w < 0.42 then
    wart := 'spion'; titel := 'Der Spion im Rat';
    txt := 'Am Hof von ' || ra.herrscher || ' wurde ein Schreiber mit verschlüsselten Briefen nach ' || ort_name(rb.sitz) || ' gefasst. Er schwört, er habe nur Gedichte abgeschrieben. Der Henker glaubt ihm nicht, und ' || ra.name || ' erst recht nicht.';
    ger := 'Was, wenn der Schreiber unschuldig war und der wahre Spion noch im Rat sitzt?';
  elsif w < 0.60 then
    wart := 'braut'; titel := 'Die verschmähte Braut';
    txt := rb.herrscher || ' hat die Verlobung mit dem Haus von ' || ra.herrscher || ' gelöst. Die Braut stand schon im Kleid. ' || ra.name || ' empfindet das als Beleidigung, die nur mit Blut oder Gold gesühnt werden kann.';
    ger := 'Man sagt, die Braut habe die Verlobung selbst gelöst, um einen Stallknecht zu heiraten.';
  elsif w < 0.75 then
    wart := 'bote'; titel := 'Der ermordete Gesandte';
    txt := 'Der Gesandte von ' || ra.name || ' wurde auf dem Weg nach ' || ort_name(rb.sitz) || ' tot im Graben gefunden, mit einem Dolch aus ' || rb.name || ' im Rücken. Zu offensichtlich, sagen die Klugen. Zu spät, sagen die Wütenden.';
    ger := 'Ein dritter Hof hätte allen Grund, die beiden gegeneinander aufzuhetzen.';
  else
    wart := 'bund'; titel := 'Ein Bund im Verborgenen';
    txt := 'In einer Jagdhütte trafen sich Gesandte von ' || ra.name || ' und ' || rb.name || '. Was dort besprochen wurde, weiß niemand – aber seitdem ziehen ihre Händler gemeinsam, und ihre Wachen grüßen einander.';
    ger := 'Ein Bund gegen wen? Die übrigen Höfe zählen schon ihre Soldaten.';
  end if;
  if wart = 'bund' then
    if exists (select 1 from welt_beziehungen wb where wb.art = 'rivalitaet' and ((wb.a = ra.sitz and wb.b = rb.sitz) or (wb.a = rb.sitz and wb.b = ra.sitz))) then
      update welt_beziehungen wb set art = 'buendnis', grund = titel where wb.art = 'rivalitaet' and ((wb.a = ra.sitz and wb.b = rb.sitz) or (wb.a = rb.sitz and wb.b = ra.sitz));
    elsif not exists (select 1 from welt_beziehungen wb where wb.art = 'buendnis' and ((wb.a = ra.sitz and wb.b = rb.sitz) or (wb.a = rb.sitz and wb.b = ra.sitz))) then
      insert into welt_beziehungen (a, b, art, grund) values (ra.sitz, rb.sitz, 'buendnis', titel);
    end if;
  elsif exists (select 1 from welt_beziehungen wb where wb.art = 'rivalitaet' and ((wb.a = ra.sitz and wb.b = rb.sitz) or (wb.a = rb.sitz and wb.b = ra.sitz))) then
    update welt_beziehungen wb set grund = titel where wb.art = 'rivalitaet' and ((wb.a = ra.sitz and wb.b = rb.sitz) or (wb.a = rb.sitz and wb.b = ra.sitz));
  else
    -- ein Bündnis zerbricht an der Intrige, sonst entsteht neuer Streit
    update welt_beziehungen wb set art = 'rivalitaet', grund = titel where wb.art = 'buendnis' and ((wb.a = ra.sitz and wb.b = rb.sitz) or (wb.a = rb.sitz and wb.b = ra.sitz));
    if not found then insert into welt_beziehungen (a, b, art, grund) values (ra.sitz, rb.sitz, 'rivalitaet', titel); end if;
  end if;
  perform welt_tat_neu('intrige', ra.sitz, titel, txt, ger, 2, null, jsonb_build_object('politik', wart));
  return wart;
end $$;

-- ───────── Kriege: höchstens zwei, ein zweiter nur selten; Wendungen im Takt ─────────
create or replace function kriege_pruefen() returns void language plpgsql security definer set search_path = public as $$
declare k welt_kriege; letzter timestamptz; n int;
begin
  for k in select * from welt_kriege where status = 'aktiv' loop
    if k.beginn < now() - interval '14 days' and not exists (select 1 from schlachten where krieg_id = k.id and status <> 'vorbei') then perform krieg_beenden(k.id); continue; end if;
    -- Eine Schlacht zur Zeit, mindestens 20 Std. Pause, die erste Schlacht kommt in den ersten Stunden
    if not exists (select 1 from schlachten where krieg_id = k.id and status <> 'vorbei')
       and (k.letzte_schlacht is null and k.beginn < now() - interval '2 hours' or k.letzte_schlacht < now() - interval '20 hours')
       and random() < (case when k.letzte_schlacht is null then 0.5 else 0.1 end) then
      perform krieg_schlacht(k.id);
    end if;
    -- Wendungen: etwa alle ein bis zwei Tage, nie zwei innerhalb von 20 Std.
    if (k.wendung_at is null and k.beginn < now() - interval '6 hours' or k.wendung_at < now() - interval '20 hours') and random() < 0.06 then
      begin perform krieg_wendung(k.id); exception when others then perform tick_fehler_merken('krieg_wendung ' || k.id, sqlerrm); end;
    end if;
  end loop;
  n := (select count(*) from welt_kriege where status = 'aktiv');
  if n = 0 then
    select max(ende) into letzter from welt_kriege;
    if (letzter is null and random() < 0.02) or (letzter < now() - interval '7 days' and random() < 0.004) then perform krieg_beginnen(); end if;
  elsif n = 1 and random() < 0.0015 and (select min(beginn) from welt_kriege where status = 'aktiv') < now() - interval '3 days' then
    perform krieg_beginnen();
  end if;
  -- Intrigen an den Höfen: etwa alle zweieinhalb Tage
  if random() < 1 / 60.0 then begin perform politik_wendung(); exception when others then perform tick_fehler_merken('politik_wendung', sqlerrm); end; end if;
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_beginnen()'::regprocedure);
  if position($n0$  if (select count(*) from welt_kriege where status = 'aktiv') >= 2 then return null; end if;$n0$ in d) = 0 then
    if position($o0$  if exists (select 1 from welt_kriege where status = 'aktiv') then return null; end if;$o0$ in d) = 0 then raise exception 'Patch krieg_beginnen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if exists (select 1 from welt_kriege where status = 'aktiv') then return null; end if;$o0$, $n0$  if (select count(*) from welt_kriege where status = 'aktiv') >= 2 then return null; end if;$n0$);
  end if;
  if position($n1$     -- kein Reich führt zwei Kriege zugleich
     and not exists (select 1 from welt_kriege k2 where k2.status = 'aktiv' and (oa.reich in (k2.a_reich, k2.b_reich) or ob.reich in (k2.a_reich, k2.b_reich)))
     -- dasselbe Paar nicht zweimal hintereinander$n1$ in d) = 0 then
    if position($o1$     -- dasselbe Paar nicht zweimal hintereinander$o1$ in d) = 0 then raise exception 'Patch krieg_beginnen(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$     -- dasselbe Paar nicht zweimal hintereinander$o1$, $n1$     -- kein Reich führt zwei Kriege zugleich
     and not exists (select 1 from welt_kriege k2 where k2.status = 'aktiv' and (oa.reich in (k2.a_reich, k2.b_reich) or ob.reich in (k2.a_reich, k2.b_reich)))
     -- dasselbe Paar nicht zweimal hintereinander$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen(bigint)'::regprocedure);
  if position($n0$  -- Dank für alle, die geholfen haben (auch wer nur Bewaffnete geschickt hat)
  begin perform schlacht_dank(p_id, vsieg); exception when others then perform tick_fehler_merken('schlacht_dank ' || p_id, sqlerrm); end;
  -- Verluste im verteidigten oder angreifenden Spielerdorf$n0$ in d) = 0 then
    if position($o0$  -- Verluste im verteidigten oder angreifenden Spielerdorf$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Verluste im verteidigten oder angreifenden Spielerdorf$o0$, $n0$  -- Dank für alle, die geholfen haben (auch wer nur Bewaffnete geschickt hat)
  begin perform schlacht_dank(p_id, vsieg); exception when others then perform tick_fehler_merken('schlacht_dank ' || p_id, sqlerrm); end;
  -- Verluste im verteidigten oder angreifenden Spielerdorf$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$    if random() < 0.015 and not gilde_schatten_schreckt(o.id) and (select count(*) from schlachten x where x.status <> 'vorbei' and not sch_echt(x)) < 2 then$n0$ in d) = 0 then
    if position($o0$    if random() < 0.015 and not gilde_schatten_schreckt(o.id) then$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if random() < 0.015 and not gilde_schatten_schreckt(o.id) then$o0$, $n0$    if random() < 0.015 and not gilde_schatten_schreckt(o.id) and (select count(*) from schlachten x where x.status <> 'vorbei' and not sch_echt(x)) < 2 then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$where s.status = 'vorbei' and coalesce(s.ergebnis->>'ausgang', '') <> 'abgezogen' and coalesce(s.ende_bis, s.erstellt) > now() - interval '36 hours'$n0$ in d) = 0 then
    if position($o0$where s.status = 'vorbei' and coalesce(s.ende_bis, s.erstellt) > now() - interval '36 hours'$o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$where s.status = 'vorbei' and coalesce(s.ende_bis, s.erstellt) > now() - interval '36 hours'$o0$, $n0$where s.status = 'vorbei' and coalesce(s.ergebnis->>'ausgang', '') <> 'abgezogen' and coalesce(s.ende_bis, s.erstellt) > now() - interval '36 hours'$n0$);
  end if;
  execute d;
end $p$;
