-- 066: Lehenseid (erzeugt von tools/m066.py)

alter table public.welt_orte add column if not exists geadelt timestamptz;

create table if not exists public.lehen_werbung (
  id bigserial primary key,
  player_id uuid not null references public.profiles(id) on delete cascade,
  ort text not null references public.welt_orte(id),
  heim text not null,
  status text not null default 'laeuft' check (status in ('laeuft', 'erfolg', 'abgelehnt', 'abgebrochen')),
  rat jsonb not null,
  fragen jsonb not null default '[]'::jsonb,
  frage_offen text,
  flags jsonb not null default '[]'::jsonb,
  log jsonb not null default '[]'::jsonb,
  geschenk_tag date, audienz_tag date, wachen_bis timestamptz, huldigung_ab timestamptz,
  gestartet timestamptz not null default now(), ende timestamptz
);
create unique index if not exists lehen_aktiv_ort on public.lehen_werbung (ort) where status = 'laeuft';
create unique index if not exists lehen_aktiv_spieler on public.lehen_werbung (player_id) where status = 'laeuft';
alter table public.lehen_werbung enable row level security;
drop policy if exists lehen_eigene on public.lehen_werbung;
create policy lehen_eigene on public.lehen_werbung for select to authenticated using (player_id = auth.uid());

create or replace function public.lehen_fragen() returns jsonb language sql immutable as $f$ select $j${"gut": {"text": "{H} legt die Hand auf die Truhe mit den Abrechnungen. „Unser {GUT} gehört seit alters der Gemeinde. Wird er unter dir eure Sache?“", "opts": [{"text": "„Er bleibt eurer. Ich verlange nur den Zehnten, wie es Brauch ist.“", "e": {"recht": 2, "handel": 1}, "nach": "{R} nickt langsam. {H} rechnet schon im Kopf."}, {"text": "„{HEIM} braucht, was ihr habt. Ihr liefert zuerst an uns – zum gerechten Preis.“", "e": {"handel": -1, "schutz": 1}, "nach": "„Zuerst an euch“, wiederholt {H}. Es klingt nicht wie Zustimmung."}, {"text": "„Wir teilen Arbeit und Ertrag. Eure Hände, unser Holz und unsere Wege – zusammen.“", "tag": "Überreden", "probe": {"fert": "ueberreden", "dc": 12}, "e": {"handel": 2, "recht": 1}, "ef": {"handel": -1}, "ok": "{H} lacht kurz auf. „Das hat noch keiner so gesagt. Und es klingt sogar ehrlich.“", "fail": "„Schöne Worte“, sagt {H}. „Die hatten die vom König auch.“"}]}, "gericht": {"text": "{R} stützt sich auf ihren Stock. „Wer richtet bei uns, wenn einer stiehlt? Dein Dorfmeisterstuhl – oder wir, wie seit hundert Jahren unter der Linde?“", "opts": [{"text": "„Ihr richtet selbst. Nur wer Blut vergießt, kommt vor mich.“", "e": {"recht": 2, "schutz": -1}, "nach": "{S} runzelt die Stirn – wer schützt euch dann vor den eigenen Leuten? {R} lächelt zum ersten Mal."}, {"text": "„Ein Recht für alle, die zu {HEIM} gehören. Ich richte.“", "e": {"recht": -2, "schutz": 1}, "nach": "Es wird still unter der Linde. {S} nickt, {R} nicht."}, {"text": "„Was ist euch wichtiger – das Urteil oder wer es spricht?“", "tag": "Menschenkenntnis", "probe": {"fert": "menschenkenntnis", "dc": 11}, "e": {"recht": 2}, "ef": {"recht": -1}, "ok": "{R} sieht dich lange an. „Wer es spricht. Weil man den kennen muss.“ Ihr einigt euch: die Linde bleibt, du sitzt dabei.", "fail": "„Du redest wie ein Schreiber“, sagt {R}. „Das ist kein Kompliment.“"}]}, "wehr": {"text": "{S} verschränkt die Arme. „Wenn Räuber kommen oder die aus der Ostmark – kommt ihr dann? Oder schickt ihr einen Brief mit Bedauern?“", "opts": [{"text": "„Wir kommen. Bei Tag und bei Nacht – ihr habt mein Wort.“", "e": {"schutz": 1}, "nach": "„Worte“, sagt {S}. „Wir werden sehen.“ Aber er schreibt es sich auf."}, {"text": "„Wir helfen euch, eine Palisade zu bauen. Mein Holz, eure Hände.“", "kosten": {"holz": 10}, "e": {"schutz": 2, "handel": 1}, "nach": "Noch am selben Abend rollt ein Karren Stämme aus {HEIM} herüber. {S} schlägt dir auf die Schulter."}, {"text": "„Wer sich mit {ORT} anlegt, legt sich mit mir an. Das spricht sich herum.“", "tag": "Einschüchtern", "probe": {"fert": "einschuechtern", "dc": 12}, "e": {"schutz": 2, "recht": -1}, "ef": {"schutz": -1, "recht": -1}, "ok": "{S} grinst breit. {R} murmelt etwas von Leuten, die man lieber nicht zum Freund hat.", "fail": "Es klingt hohl. {S} sieht weg, als wäre es ihm peinlich für dich."}]}, "zins": {"text": "{H}: „Der König will seinen Zins, der Graf will seinen – und jetzt du auch noch?“", "opts": [{"text": "„Zwei Jahre nichts. Danach ein Zehntel, nicht mehr.“", "e": {"handel": 2, "recht": 1}, "flag": "zinsfrei", "nach": "{H} schreibt die Zahl auf und unterstreicht sie zweimal."}, {"text": "„Was ihr mir gebt, gebe ich als Schutz zurück. Ein Fünftel ist gerecht.“", "e": {"handel": -1, "schutz": 1}, "nach": "{S} findet das vernünftig. {H} findet das teuer."}, {"text": "„Ich nehme nichts. Ich will nur euren Eid.“", "e": {"handel": 1, "recht": -1}, "nach": "„Wer nichts nimmt, will später alles“, sagt {R} leise. Vielleicht hat sie recht. Vielleicht ist sie nur alt."}]}, "fremde": {"text": "{R}: „Man hört, bei euch leben jetzt Leute von drüben, aus dem Osten. Wohnen bald auch bei uns Fremde?“", "opts": [{"text": "„Wer arbeitet, ist willkommen – bei euch wie bei uns.“", "e": {"recht": -1, "handel": 1}, "nach": "{H} denkt an billige Hände im {GUT}. {R} denkt an etwas anderes."}, {"text": "„{ORT} entscheidet selbst, wen es aufnimmt.“", "e": {"recht": 2}, "nach": "{R} nickt. Das war die Antwort, die sie hören wollte – ob es die richtige war, wird sich zeigen."}, {"text": "„Fremde bringen Streit. Ich halte sie fern von euch.“", "e": {"recht": 1, "schutz": 1, "handel": -1}, "nach": "Ein paar nicken erleichtert. Hinten im Raum steht eine junge Frau mit fremdem Akzent auf und geht."}]}, "sohn": {"text": "{S} zögert, bevor er spricht. „Mein Sohn will Soldat werden. In {HEIM}. Nimmst du ihn auf – oder holst du ihn dir als Pfand?“", "opts": [{"text": "„Er ist willkommen. Als Freund, nicht als Pfand.“", "e": {"schutz": 2}, "nach": "{S} sieht auf seine Hände. „Danke“, sagt er, und es klingt schwer."}, {"text": "„Ein Pfand wäre klüger – für uns beide. Dann weiß jeder, woran er ist.“", "e": {"schutz": -1, "recht": 1}, "nach": "„Ehrlicher als die meisten“, sagt {R}. {S} sagt gar nichts mehr."}, {"text": "„Will er das wirklich – oder willst du ihn loswerden?“", "tag": "Menschenkenntnis", "probe": {"fert": "menschenkenntnis", "dc": 12}, "e": {"schutz": 1, "recht": 1}, "ef": {"schutz": -2}, "ok": "Es ist der Junge, der weg will – weg aus dem Schatten seines Vaters. {S} weiß es. Jetzt weiß er, dass du es weißt, und es ist seltsam erleichternd.", "fail": "{S} wird rot vor Zorn. „Das geht dich nichts an.“"}]}, "koenig": {"text": "{R}: „Und der König? Ottokar hat uns nie gefragt, wem wir gehören wollen. Fragst du ihn – oder fragst du uns?“", "opts": [{"text": "„Euch. Der König erfährt es, wenn es entschieden ist.“", "e": {"recht": 2}, "koenig": -3, "nach": "{R} lächelt schmal. Irgendwo in Moosherz wird jemand das nicht gern hören."}, {"text": "„Ich schreibe dem König zuerst. Ohne seinen Segen ist nichts sicher.“", "e": {"recht": -1, "schutz": 1}, "koenig": 2, "nach": "{S} nickt – so ist es sicherer. {R} sieht aus dem Fenster."}, {"text": "„Euch zuerst. Dann ihn – mit eurem Ja in der Hand.“", "tag": "Überreden", "probe": {"fert": "ueberreden", "dc": 13}, "e": {"recht": 1, "schutz": 1}, "ef": {"recht": -1}, "ok": "Selbst {R} muss zugeben: So kann man es machen, ohne dass einer das Gesicht verliert.", "fail": "„Du willst beides“, sagt {R}. „Das wollen alle.“"}]}, "markt": {"text": "{H}: „Unsere Waren gehen bis nach Furtenau, weil dort Markt ist. Bekommen wir bei euch einen?“", "opts": [{"text": "„Ein Markttag im Monat in {HEIM}, ohne Standgeld für euch.“", "e": {"handel": 2}, "nach": "{H} lächelt zum ersten Mal richtig."}, {"text": "„Wir handeln, wenn es sich für beide lohnt.“", "e": {"handel": 1}, "nach": "Eine nüchterne Antwort. {H} schätzt so etwas."}, {"text": "„Furtenau ist weit. Ihr verkauft künftig über uns.“", "e": {"handel": -2, "schutz": 1}, "nach": "{H} sagt nichts. Man sieht ihr an, dass sie die Wege nach Furtenau nicht vergessen wird."}]}, "grenzstein": {"text": "{R}: „Vor dreißig Jahren haben eure Leute unseren Grenzstein versetzt. Das vergisst hier keiner.“", "opts": [{"text": "„Dann setzen wir ihn zurück – noch diese Woche.“", "e": {"recht": 2}, "dipl": 1, "nach": "Ein Raunen geht durch den Raum. Manche Dinge sind einfacher, als man denkt – und teurer für die eigenen Bauern."}, {"text": "„Das war vor meiner Zeit. Ich bin nicht mein Großvater.“", "e": {"recht": -1}, "nach": "„Nein“, sagt {R}. „Aber du erbst seine Äcker.“"}, {"text": "„Laut der alten Flurkarte stand er an der Esche am Bach. Wo steht er heute?“", "tag": "Altes Wissen", "probe": {"fert": "altes_wissen", "dc": 11}, "e": {"recht": 3}, "ef": {"recht": -1}, "ok": "{R} reißt die Augen auf. „Die Esche. Ja.“ Zum ersten Mal sieht sie dich an wie jemanden von hier.", "fail": "Du verwechselst die Esche mit einer Erle. {R} verbessert dich, nicht freundlich."}]}, "brunnen": {"text": "{S}: „Im Frühjahr war unser Wasser schlecht. Bei euch auch, heißt es. Wer hat euch geholfen?“", "opts": [{"text": "„Niemand. Wir haben es selbst gelöst – und zeigen euch, wie.“", "e": {"schutz": 1, "handel": 1}, "nach": "{S} nickt. Selbst gelöst – das gefällt hier."}, {"text": "„Wenn es wieder passiert, schicke ich euch unsere Heilerin.“", "e": {"schutz": 1, "recht": 1}, "nach": "Ein Versprechen, das man halten kann. Das merkt man sich."}, {"text": "„Zeigt mir euren Brunnen. Jetzt gleich.“", "tag": "Heilkunde", "probe": {"fert": "heilkunde", "dc": 12}, "e": {"schutz": 2, "recht": 1}, "ef": {"schutz": -1}, "ok": "Ein toter Marder im Schacht und eine undichte Abdeckung. Eine Stunde Arbeit. Das ganze Dorf redet am Abend davon.", "fail": "Du findest nichts. {S} zuckt die Schultern: „Dachte ich mir.“"}]}}$j$::jsonb $f$;

-- Die drei Ratsleute eines Ortes (immer dieselben Namen für denselben Ort)
create or replace function public.lehen_rat_neu(p_ort text) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare o welt_orte; h int; gut text;
begin
  select * into o from welt_orte where id = p_ort; h := abs(hashtext(p_ort));
  gut := case when 'steinbruch' = any(o.spezial) then 'Steinbruchmeisterin' when 'salz' = any(o.spezial) then 'Salzsiederin' when 'fischerei' = any(o.spezial) then 'Fischermeisterin'
              when 'korn' = any(o.spezial) then 'Kornmeisterin' when 'holz' = any(o.spezial) then 'Holzmeisterin' else 'Zunftmeisterin' end;
  return jsonb_build_array(
    jsonb_build_object('rolle', 'schutz', 'titel', 'Schultheiß', 'name', (array['Bertram', 'Gerold', 'Wendel', 'Ruprecht', 'Anselm', 'Hartwig'])[1 + h % 6], 'z', 0),
    jsonb_build_object('rolle', 'handel', 'titel', gut, 'name', (array['Hedda', 'Margret', 'Oda', 'Irmgard', 'Walburga', 'Kunigund'])[1 + (h / 7) % 6], 'z', 0),
    jsonb_build_object('rolle', 'recht', 'titel', 'Älteste', 'name', (array['Mechthild', 'Gunda', 'Adelheid', 'Wigburg', 'Hiltrud', 'Berthe'])[1 + (h / 49) % 6], 'z', 0));
end $$;

create or replace function public.lehen_wort(p_z int) returns text language sql immutable as $$
  select case when p_z <= -1 then 'ist dir feindlich gesinnt' when p_z = 0 then 'misstraut dir' when p_z = 1 then 'hört dir zu' when p_z = 2 then 'ist offen für dich'
              when p_z = 3 then 'ist dir zugetan' else 'steht fest an deiner Seite' end;
$$;

-- Was außerhalb der Gespräche zählt: Handelsabkommen, für sie gekämpft, eine Mauer zu Hause
create or replace function public.lehen_passiv(p_w lehen_werbung) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare r jsonb := '{"schutz": 0, "handel": 0, "recht": 0}'::jsonb; gruende jsonb := '[]'::jsonb;
begin
  if exists (select 1 from handelsabkommen where status = 'aktiv' and ((a_ort = p_w.heim and b_ort = p_w.ort) or (a_ort = p_w.ort and b_ort = p_w.heim))) then
    r := jsonb_set(r, '{handel}', to_jsonb(1)); gruende := gruende || to_jsonb('Euer Handelsabkommen'::text); end if;
  if exists (select 1 from welt_ereignisse e where (e.ort = p_w.ort or e.ziel = p_w.ort) and coalesce((e.helfer->>p_w.player_id::text)::boolean, false)
             and (e.art <> 'fehde' or e.seiten->>p_w.player_id::text = case when e.ort = p_w.ort then 'a' else 'b' end)) then
    r := jsonb_set(r, '{schutz}', to_jsonb(2)); gruende := gruende || to_jsonb('Du hast für sie gekämpft'::text); end if;
  if coalesce((select mauer from welt_orte where id = p_w.heim), 0) >= 1 then
    r := jsonb_set(r, '{schutz}', to_jsonb((r->>'schutz')::int + 1)); gruende := gruende || to_jsonb('Dein Dorf hat eine Mauer'::text); end if;
  return r || jsonb_build_object('gruende', gruende);
end $$;

create or replace function public.lehen_text(p_w lehen_werbung, p_t text) returns text language plpgsql stable security definer set search_path = public as $$
declare o welt_orte; gut text;
begin
  select * into o from welt_orte where id = p_w.ort;
  gut := case when 'steinbruch' = any(o.spezial) then 'Steinbruch' when 'salz' = any(o.spezial) then 'Salzsiede' when 'fischerei' = any(o.spezial) then 'Fischgrund'
              when 'korn' = any(o.spezial) then 'Kornland' when 'holz' = any(o.spezial) then 'Wald' else 'Gemeindeland' end;
  return replace(replace(replace(replace(replace(replace(p_t, '{S}', p_w.rat->0->>'name'), '{H}', p_w.rat->1->>'name'), '{R}', p_w.rat->2->>'name'), '{ORT}', o.name), '{HEIM}', ort_name(p_w.heim)), '{GUT}', gut);
end $$;

create or replace function public.lehen_log(p_id bigint, p_text text) returns void language sql security definer set search_path = public as $$
  update lehen_werbung set log = log || jsonb_build_array(jsonb_build_object('at', now(), 'text', p_text)) where id = p_id;
$$;

-- Zuspruch ändern (gespeicherter Wert, -3 … 5)
create or replace function public.lehen_zuspruch(p_id bigint, p_e jsonb) returns void language plpgsql security definer set search_path = public as $$
declare w lehen_werbung; i int; k text;
begin
  select * into w from lehen_werbung where id = p_id for update;
  for i in 0..2 loop k := w.rat->i->>'rolle';
    if p_e ? k then w.rat := jsonb_set(w.rat, array[i::text, 'z'], to_jsonb(greatest(-3, least(5, (w.rat->i->>'z')::int + (p_e->>k)::int)))); end if;
  end loop;
  update lehen_werbung set rat = w.rat where id = p_id;
end $$;

-- Kann ich um diesen Ort werben? (für die Karte)
create or replace function public.lehen_info(p_ort text) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); heim text := heim_ort(uid); o welt_orte; h welt_orte; d numeric; meister boolean; n int; mx int; w lehen_werbung; bed jsonb := '[]'::jsonb; ok boolean := true;
begin
  select * into o from welt_orte where id = p_ort; select * into h from welt_orte where id = heim;
  if o.id is null or h.id is null or o.id = heim then return json_build_object('moeglich', false); end if;
  select * into w from lehen_werbung where ort = p_ort and status = 'laeuft';
  if w.id is not null then return json_build_object('moeglich', true, 'laeuft', true, 'meine', w.player_id = uid, 'von', (select character_name from profiles where id = w.player_id)); end if;
  if o.art not in ('dorf') or o.village_id is not null or o.herr is not null then return json_build_object('moeglich', false); end if;
  d := sqrt(power(o.x - h.x, 2) + power(o.y - h.y, 2)); meister := exists (select 1 from dorf_entscheider(heim) e where e = uid);
  n := (select count(*) from welt_orte where herr = uid); mx := nebendorf_max(uid);
  bed := jsonb_build_array(
    jsonb_build_object('text', 'Du bist Dorfmeister', 'ok', meister),
    jsonb_build_object('text', 'Nachbarort (höchstens etwa einen halben Tagesmarsch entfernt)', 'ok', d <= 700),
    jsonb_build_object('text', 'Im selben Reich oder frei', 'ok', o.reich = h.reich or o.reich = 'frei'),
    jsonb_build_object('text', 'Platz für ein weiteres Lehen (' || n || ' von ' || mx || ')', 'ok', n < mx),
    jsonb_build_object('text', 'Man ist euch nicht feind', 'ok', dipl_stufe(dipl_punkte(heim, p_ort)) >= 0),
    jsonb_build_object('text', 'Du wirbst gerade um keinen anderen Ort', 'ok', not exists (select 1 from lehen_werbung where player_id = uid and status = 'laeuft')),
    jsonb_build_object('text', 'Abgewiesen? Erst nach sieben Tagen wieder', 'ok', not exists (select 1 from lehen_werbung where player_id = uid and ort = p_ort and status = 'abgelehnt' and ende > now() - interval '7 days')));
  select bool_and((x->>'ok')::boolean) into ok from jsonb_array_elements(bed) x;
  return json_build_object('moeglich', true, 'laeuft', false, 'ok', ok, 'bedingungen', bed, 'ort', o.name);
end $$;

create or replace function public.lehen_start(p_ort text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); i json; w lehen_werbung; nm text;
begin
  i := lehen_info(p_ort);
  if not coalesce((i->>'ok')::boolean, false) then raise exception 'Die Voraussetzungen fehlen noch.'; end if;
  select character_name into nm from profiles where id = uid;
  insert into lehen_werbung (player_id, ort, heim, rat) values (uid, p_ort, heim_ort(uid), lehen_rat_neu(p_ort)) returning * into w;
  perform lehen_log(w.id, 'Du schickst einen Boten nach ' || ort_name(p_ort) || ': ' || ort_name(w.heim) || ' bietet Schutz und Freundschaft – und bittet um Gehör.');
  perform dipl_aendern(w.heim, p_ort, 1);
  return json_build_object('ok', true, 'text', 'In ' || ort_name(p_ort) || ' wird man über dein Angebot reden. Drei Leute dort haben das Sagen: ' || (w.rat->0->>'name') || ', ' || (w.rat->1->>'name') || ' und ' || (w.rat->2->>'name') || '. Gewinne sie für dich.');
end $$;

-- Was gerade läuft (für die Oberfläche)
create or replace function public.lehen_status() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); w lehen_werbung; p jsonb; heute date := berlin_day(); hier boolean; st int; kr numeric; ks numeric; kg int; zug int; bed jsonb; i int; rat jsonb := '[]'::jsonb; z int; fr jsonb;
begin
  select * into w from lehen_werbung where player_id = uid order by (status = 'laeuft') desc, id desc limit 1;
  if w.id is null then return json_build_object('werbung', null); end if;
  p := lehen_passiv(w);
  for i in 0..2 loop
    z := (w.rat->i->>'z')::int + coalesce((p->>(w.rat->i->>'rolle'))::int, 0);
    rat := rat || jsonb_build_object('rolle', w.rat->i->>'rolle', 'titel', w.rat->i->>'titel', 'name', w.rat->i->>'name', 'wort', lehen_wort(z), 'zugetan', z >= 3);
  end loop;
  hier := spieler_ort_jetzt(uid) = w.ort; st := dipl_stufe(dipl_punkte(w.heim, w.ort)); kr := herr_staerke(uid); ks := greatest(1, dorf_staerke(w.ort));
  kg := coalesce((select koenig_gunst from dorf_amt where village_id = mein_dorf(uid)), 50);
  select count(*) into zug from jsonb_array_elements(rat) x where (x->>'zugetan')::boolean;
  bed := jsonb_build_array(
    jsonb_build_object('text', 'Mindestens drei Tage Werben', 'ok', w.gestartet <= now() - interval '3 days', 'ab', w.gestartet + interval '3 days'),
    jsonb_build_object('text', 'Zwei der drei Ratsleute sind dir zugetan', 'ok', zug >= 2),
    jsonb_build_object('text', ort_name(w.ort) || ' ist eurem Dorf freundschaftlich verbunden', 'ok', st >= 4),
    jsonb_build_object('text', 'Dein Dorf ist stark genug, um sie zu schützen', 'ok', kr >= ks * 1.3),
    jsonb_build_object('text', 'Der König duldet es', 'ok', kg >= 40),
    jsonb_build_object('text', 'Du bist selbst in ' || ort_name(w.ort), 'ok', hier),
    jsonb_build_object('text', 'Nach einer Bedenkzeit wieder fragen', 'ok', w.huldigung_ab is null or w.huldigung_ab <= now()));
  if w.frage_offen is not null then
    fr := lehen_fragen()->w.frage_offen;
    fr := jsonb_build_object('id', w.frage_offen, 'text', lehen_text(w, fr->>'text'), 'opts', (select jsonb_agg(jsonb_build_object('text', lehen_text(w, o->>'text'), 'tag', o->>'tag', 'kosten', o->'kosten') order by n) from jsonb_array_elements(fr->'opts') with ordinality t(o, n)));
  end if;
  return json_build_object('werbung', json_build_object('id', w.id, 'ort', w.ort, 'ort_name', ort_name(w.ort), 'status', w.status, 'gestartet', w.gestartet, 'ende', w.ende,
    'rat', rat, 'gruende', p->'gruende', 'freundschaft', dipl_name(st, true), 'stufe', st, 'hier', hier,
    'geschenk_heute', w.geschenk_tag = heute, 'audienz_heute', w.audienz_tag = heute, 'wachen_bis', w.wachen_bis, 'frage', fr,
    'bedingungen', bed, 'bereit', not exists (select 1 from jsonb_array_elements(bed) x where not (x->>'ok')::boolean),
    'log', (select jsonb_agg(x order by x->>'at' desc) from (select x from jsonb_array_elements(w.log) x order by x->>'at' desc limit 12) q)));
end $$;


create or replace function public.lehen_aktiv_pruefen(p_uid uuid) returns lehen_werbung language plpgsql security definer set search_path = public as $$
declare w lehen_werbung;
begin
  select * into w from lehen_werbung where player_id = p_uid and status = 'laeuft' for update;
  if w.id is null then raise exception 'Du wirbst gerade um keinen Ort.'; end if;
  if not exists (select 1 from dorf_entscheider(w.heim) e where e = p_uid) then raise exception 'Nur der Dorfmeister kann für das Dorf werben.'; end if;
  if (select herr from welt_orte where id = w.ort) is not null then
    update lehen_werbung set status = 'abgebrochen', ende = now() where id = w.id; raise exception '% hat inzwischen einen Herrn.', ort_name(w.ort); end if;
  return w;
end $$;

-- Geschenk, Wachen, Audienz, Aufgeben
create or replace function public.lehen_aktion(p_art text, p_wert text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); w lehen_werbung; hv bigint; e village_eco; menge numeric; braucht boolean; txt text; fid text; heute date := berlin_day();
begin
  w := lehen_aktiv_pruefen(uid); hv := mein_dorf(uid);
  if p_art = 'aufgeben' then
    update lehen_werbung set status = 'abgebrochen', ende = now() where id = w.id; perform lehen_log(w.id, 'Du hast das Werben um ' || ort_name(w.ort) || ' aufgegeben.');
    return json_build_object('ok', true, 'text', 'Du lässt die Sache ruhen. In ' || ort_name(w.ort) || ' wird man sich fragen, was du eigentlich wolltest.');
  end if;
  if p_art = 'geschenk' then
    if w.geschenk_tag = heute then raise exception 'Heute hast du schon etwas geschickt.'; end if;
    if p_wert not in ('holz', 'stein', 'waren', 'nahrung') then raise exception 'Unbekanntes Geschenk.'; end if;
    menge := case p_wert when 'nahrung' then 60 when 'waren' then 10 else 15 end;
    select * into e from village_eco where village_id = hv;
    if coalesce((e.res->>p_wert)::numeric, 0) < menge * 1.5 then raise exception 'Davon hat dein Dorf selbst nicht genug übrig.'; end if;
    perform eco_add(hv, jsonb_build_object(p_wert, -menge));
    braucht := coalesce((handel_profil(w.ort)->'braucht') ? p_wert, false);
    perform lehen_zuspruch(w.id, jsonb_build_object('handel', case when braucht then 2 else 1 end));
    perform dipl_aendern(w.heim, w.ort, 3);
    update lehen_werbung set geschenk_tag = heute where id = w.id;
    txt := 'Ein Karren mit ' || case p_wert when 'holz' then 'Holz' when 'stein' then 'Steinen' when 'waren' then 'Waren' else 'Vorräten' end || ' rollt nach ' || ort_name(w.ort) || '. '
        || case when braucht then (w.rat->1->>'name') || ' weiß genau, wie sehr ihnen das gefehlt hat.' else (w.rat->1->>'name') || ' bedankt sich höflich.' end;
    perform lehen_log(w.id, txt); perform eco_log(hv, 'handel', 'Ein Geschenk geht nach ' || ort_name(w.ort) || '.', null, now());
    return json_build_object('ok', true, 'text', txt);
  end if;
  if p_art = 'wachen' then
    if w.wachen_bis is not null and w.wachen_bis > now() then raise exception 'Deine Leute halten dort noch Wache.'; end if;
    select * into e from village_eco where village_id = hv;
    if coalesce((e.res->>'nahrung')::numeric, 0) < 60 then raise exception 'Ihr habt selbst zu wenig zu essen, um Leute zu entbehren.'; end if;
    perform eco_add(hv, jsonb_build_object('nahrung', -40));
    update lehen_werbung set wachen_bis = now() + interval '2 days' where id = w.id;
    perform lehen_zuspruch(w.id, '{"schutz": 2}'::jsonb); perform dipl_aendern(w.heim, w.ort, 2);
    txt := 'Vier Leute aus ' || ort_name(w.heim) || ' stehen zwei Tage und Nächte am Rand von ' || ort_name(w.ort) || ' Wache. ' || (w.rat->0->>'name') || ' hat es gesehen. Zu Hause fehlen sie solange.';
    perform lehen_log(w.id, txt);
    return json_build_object('ok', true, 'text', txt);
  end if;
  if p_art = 'audienz' then
    if spieler_ort_jetzt(uid) is distinct from w.ort then raise exception 'Für eine Audienz musst du selbst in % sein.', ort_name(w.ort); end if;
    if w.frage_offen is not null then return json_build_object('ok', true, 'frage', true); end if;
    if w.audienz_tag = heute then raise exception 'Der Rat hat dich heute schon angehört. Komm morgen wieder.'; end if;
    select k into fid from jsonb_object_keys(lehen_fragen()) k where not (w.fragen ? k) order by random() limit 1;
    if fid is null then raise exception 'Alles ist gesagt. Jetzt zählen Taten.'; end if;
    update lehen_werbung set frage_offen = fid, audienz_tag = heute, fragen = fragen || to_jsonb(fid) where id = w.id;
    return json_build_object('ok', true, 'frage', true);
  end if;
  raise exception 'Unbekannte Handlung.';
end $$;

create or replace function public.lehen_antwort(p_option int) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); w lehen_werbung; o jsonb; ok boolean := true; wurf int; eff jsonb; txt text; k text; hv bigint; e village_eco;
begin
  w := lehen_aktiv_pruefen(uid);
  if w.frage_offen is null then raise exception 'Gerade wartet keine Frage auf dich.'; end if;
  o := lehen_fragen()->w.frage_offen->'opts'->p_option;
  if o is null then raise exception 'Unbekannte Antwort.'; end if;
  hv := mein_dorf(uid);
  if o ? 'kosten' then
    select * into e from village_eco where village_id = hv;
    for k in select jsonb_object_keys(o->'kosten') loop
      if coalesce((e.res->>k)::numeric, 0) < (o->'kosten'->>k)::numeric then raise exception 'Dafür fehlt deinem Dorf gerade das Material.'; end if;
    end loop;
    perform eco_add(hv, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(o->'kosten')));
  end if;
  if o ? 'probe' then
    wurf := 1 + floor(random() * 20)::int + fert_bonus(uid, o->'probe'->>'fert') * 2;
    ok := wurf >= (o->'probe'->>'dc')::int;
    perform fert_xp(uid, o->'probe'->>'fert', case when ok then 3 else 1 end);
  end if;
  eff := case when ok then o->'e' else coalesce(o->'ef', '{}'::jsonb) end;
  perform lehen_zuspruch(w.id, eff);
  perform dipl_aendern(w.heim, w.ort, coalesce((o->>'dipl')::int, 0) + case when ok then 1 else 0 end);
  if o ? 'koenig' then update dorf_amt set koenig_gunst = greatest(0, least(100, koenig_gunst + (o->>'koenig')::int)) where village_id = hv; end if;
  if o ? 'flag' then update lehen_werbung set flags = flags || to_jsonb(o->>'flag') where id = w.id; end if;
  txt := lehen_text(w, case when o ? 'probe' then (case when ok then o->>'ok' else o->>'fail' end) else o->>'nach' end);
  update lehen_werbung set frage_offen = null where id = w.id;
  perform lehen_log(w.id, 'Audienz: ' || lehen_text(w, o->>'text') || ' – ' || txt);
  return json_build_object('ok', true, 'erfolg', ok, 'probe', o ? 'probe', 'text', txt);
end $$;

-- Die Huldigung: der Rat stimmt ab, und das Volk mit
create or replace function public.lehen_huldigung(p_versprechen text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); w lehen_werbung; s json; p jsonb; i int; z int; ja int := 0; stimmen jsonb := '[]'::jsonb; pr numeric; dp numeric; nm text; txt text; hv bigint;
begin
  w := lehen_aktiv_pruefen(uid); s := lehen_status();
  if not coalesce((s->'werbung'->>'bereit')::boolean, false) then raise exception 'Noch ist es nicht so weit.'; end if;
  if p_versprechen not in ('schutz', 'handel', 'recht') then raise exception 'Was versprichst du ihnen?'; end if;
  p := lehen_passiv(w); hv := mein_dorf(uid); select character_name into nm from profiles where id = uid;
  for i in 0..2 loop
    z := (w.rat->i->>'z')::int + coalesce((p->>(w.rat->i->>'rolle'))::int, 0) + case when w.rat->i->>'rolle' = p_versprechen then 1 else 0 end;
    pr := case when z >= 4 then 0.95 when z = 3 then 0.85 when z = 2 then 0.55 when z = 1 then 0.3 else 0.1 end;
    if random() < pr then ja := ja + 1; stimmen := stimmen || jsonb_build_object('name', w.rat->i->>'name', 'titel', w.rat->i->>'titel', 'ja', true);
    else stimmen := stimmen || jsonb_build_object('name', w.rat->i->>'name', 'titel', w.rat->i->>'titel', 'ja', false); end if;
  end loop;
  dp := dipl_punkte(w.heim, w.ort); pr := greatest(0.1, least(0.95, 0.2 + dp / 60.0));
  if random() < pr then ja := ja + 1; stimmen := stimmen || jsonb_build_object('name', 'Die Leute von ' || ort_name(w.ort), 'titel', 'Gemeinde', 'ja', true);
  else stimmen := stimmen || jsonb_build_object('name', 'Die Leute von ' || ort_name(w.ort), 'titel', 'Gemeinde', 'ja', false); end if;
  if ja >= 3 then
    update welt_orte set herr = uid, statthalter_npc = null, statthalter_spieler = null, haltung = 'friedlich', unruhe = 0, erobert = null, geadelt = now(),
      abgaben = case when w.flags ? 'zinsfrei' then 5 else 10 end where id = w.ort;
    update lehen_werbung set status = 'erfolg', ende = now() where id = w.id;
    update dorf_amt set koenig_gunst = greatest(0, koenig_gunst - 4) where village_id = hv;
    perform dipl_aendern(w.heim, w.ort, 6); perform ansehen_add(uid, 15, ort_name(w.ort) || ' leistet den Lehenseid');
    txt := 'Unter der Linde von ' || ort_name(w.ort) || ' legen ' || (w.rat->0->>'name') || ', ' || (w.rat->1->>'name') || ' und ' || (w.rat->2->>'name') || ' die Hand auf das Gemeindebuch. ' || ort_name(w.ort) || ' stellt sich unter den Schutz von ' || ort_name(w.heim) || ' und ' || nm || '. Kein Schwert wurde gezogen.';
    perform lehen_log(w.id, txt);
    perform welt_ereignis(w.ort, 'aufstieg', txt, interval '3 days');
    perform welt_tat_neu('lehen', w.ort, ort_name(w.ort) || ' leistet ' || nm || ' den Lehenseid', txt, 'Man sagt, ' || ort_name(w.ort) || ' habe sich ' || ort_name(w.heim) || ' angeschlossen – freiwillig.', 2, uid, jsonb_build_object('lehen', w.id));
    perform eco_log(hv, 'amt', ort_name(w.ort) || ' hat den Lehenseid geleistet und gehört jetzt zu ' || ort_name(w.heim) || '.', null, now());
    return json_build_object('ok', true, 'erfolg', true, 'ja', ja, 'stimmen', stimmen, 'text', txt || ' Der König in Moosherz wird davon hören – und nicht nur erfreut sein.');
  elsif ja = 2 then
    for i in 0..2 loop w.rat := jsonb_set(w.rat, array[i::text, 'z'], to_jsonb(greatest(-3, (w.rat->i->>'z')::int - 1))); end loop;
    update lehen_werbung set rat = w.rat, huldigung_ab = now() + interval '2 days' where id = w.id;
    txt := 'Zwei Stimmen dafür, zwei dagegen. ' || (w.rat->2->>'name') || ' schlägt das Buch zu: „Wir brauchen Bedenkzeit.“ In zwei Tagen kannst du wieder fragen – aber man ist etwas abgekühlt.';
    perform lehen_log(w.id, txt);
    return json_build_object('ok', true, 'erfolg', false, 'bedenkzeit', true, 'ja', ja, 'stimmen', stimmen, 'text', txt);
  else
    update lehen_werbung set status = 'abgelehnt', ende = now() where id = w.id;
    perform dipl_aendern(w.heim, w.ort, -6);
    txt := ort_name(w.ort) || ' lehnt ab. Freundlich, aber deutlich: Man will bleiben, was man ist. Frühestens in sieben Tagen kannst du es noch einmal versuchen.';
    perform lehen_log(w.id, txt);
    return json_build_object('ok', true, 'erfolg', false, 'ja', ja, 'stimmen', stimmen, 'text', txt);
  end if;
end $$;

revoke execute on function public.lehen_rat_neu(text), public.lehen_passiv(lehen_werbung), public.lehen_text(lehen_werbung, text), public.lehen_log(bigint, text), public.lehen_zuspruch(bigint, jsonb), public.lehen_aktiv_pruefen(uuid) from public, anon, authenticated;
grant execute on function public.lehen_info(text), public.lehen_start(text), public.lehen_status(), public.lehen_aktion(text, text), public.lehen_antwort(int), public.lehen_huldigung(text) to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.nebendoerfer_tick()'::regprocedure);
  if position($n0$           + case o.haltung when 'friedlich' then -0.5 when 'angriffslustig' then 0.4 else -0.1 end
           + case when o.geadelt is not null then -0.6 else 0 end;$n0$ in d) = 0 then
    if position($o0$           + case o.haltung when 'friedlich' then -0.5 when 'angriffslustig' then 0.4 else -0.1 end;$o0$ in d) = 0 then raise exception 'Patch nebendoerfer_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$           + case o.haltung when 'friedlich' then -0.5 when 'angriffslustig' then 0.4 else -0.1 end;$o0$, $n0$           + case o.haltung when 'friedlich' then -0.5 when 'angriffslustig' then 0.4 else -0.1 end
           + case when o.geadelt is not null then -0.6 else 0 end;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eroberung_folgen(bigint,boolean)'::regprocedure);
  if position($n0$update welt_orte set herr = null, statthalter_npc = null, statthalter_spieler = null, unruhe = 0, haltung = 'friedlich', erobert = null, geadelt = null where id = o.id;$n0$ in d) = 0 then
    if position($o0$update welt_orte set herr = null, statthalter_npc = null, statthalter_spieler = null, unruhe = 0, haltung = 'friedlich', erobert = null where id = o.id;$o0$ in d) = 0 then raise exception 'Patch eroberung_folgen(bigint,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$update welt_orte set herr = null, statthalter_npc = null, statthalter_spieler = null, unruhe = 0, haltung = 'friedlich', erobert = null where id = o.id;$o0$, $n0$update welt_orte set herr = null, statthalter_npc = null, statthalter_spieler = null, unruhe = 0, haltung = 'friedlich', erobert = null, geadelt = null where id = o.id;$n0$);
  end if;
  if position($n1$haltung = 'friedlich', abgaben = 10, erobert = now(), unruhe = 25, geadelt = null where id = o.id;$n1$ in d) = 0 then
    if position($o1$haltung = 'friedlich', abgaben = 10, erobert = now(), unruhe = 25 where id = o.id;$o1$ in d) = 0 then raise exception 'Patch eroberung_folgen(bigint,boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$haltung = 'friedlich', abgaben = 10, erobert = now(), unruhe = 25 where id = o.id;$o1$, $n1$haltung = 'friedlich', abgaben = 10, erobert = now(), unruhe = 25, geadelt = null where id = o.id;$n1$);
  end if;
  execute d;
end $p$;
