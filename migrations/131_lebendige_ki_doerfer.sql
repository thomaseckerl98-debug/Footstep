-- 131: Lebendige KI-Dörfer – läuft alle 3 Std. mit welt_tick, ganz ohne KI-Anfragen
--  * Jedes KI-Dorf (auch Weiler und Kloster) hat ein Wesen: fleißig, stolz, bedächtig, träge oder zerstritten.
--  * Statt zufälliger neuer Häuser verfolgt es Vorhaben (Haus, Brunnen, Scheune, Kapelle, Mühle, Markt, Palisade,
--    Ausbau seiner Spezialität). Fleißige bauen zügig, Träge schieben auf, Zerstrittene streiten und brechen ab.
--  * Baustellen sind auf der Karte als Gerüst zu sehen, Beginn und Ende stehen im Weltgeschehen.
--  * Weiler bleiben klein (höchstens 7 Häuser), leben aber von ihrer Spezialität und gehen nicht unter.
--  * Arme Dörfer verlieren Familien, freie Dörfer stellen sich nach Überfällen unter den Schutz eines Reichs,
--    ganz selten läuft ein vernachlässigtes Dorf zu einem stärkeren Nachbarreich über.
--  * Alltag: Markttage, Hochzeiten, Ernten und Feste passend zur Spezialität und Jahreszeit.
alter table public.welt_orte add column if not exists wesen text, add column if not exists vorhaben jsonb, add column if not exists leben_at timestamptz;

update public.welt_orte set wesen = (array['fleissig','fleissig','fleissig','fleissig','fleissig','stolz','stolz','stolz','bedaechtig','bedaechtig','bedaechtig','bedaechtig','bedaechtig','bedaechtig','traege','traege','traege','traege','zerstritten','zerstritten'])[1 + (abs(hashtext(id)) % 20)]
 where village_id is null and art <> 'sonder' and wesen is null;

create or replace function public.ki_wesen_wort(p text) returns text language sql immutable as $$
  select case p when 'fleissig' then 'Die Leute hier gelten als fleißig – es wird immer irgendwo gebaut.'
                when 'stolz' then 'Ein stolzer Ort, der gern zeigt, was er hat.'
                when 'bedaechtig' then 'Man lässt sich Zeit und überlegt lange, bevor man anfängt.'
                when 'traege' then 'Hier wird viel geredet und wenig angefangen.'
                when 'zerstritten' then 'Im Dorfrat wird gestritten – Vorhaben bleiben oft liegen.' end $$;

-- Ein Vorhaben aussuchen, das zum Ort passt
create or replace function public.ki_vorhaben_waehlen(o public.welt_orte) returns jsonb language plpgsql volatile set search_path = public as $$
declare weiler boolean := 'weiler' = any(o.spezial); cap int; k jsonb := '[]'; sp text; ausbau text; drohung boolean;
begin
  cap := case when weiler then 7 when o.art = 'kloster' then 9 else 22 end;
  drohung := exists (select 1 from welt_ereignisse where (ort = o.id or ziel = o.id) and art in ('fehde', 'ueberfall') and von > now() - interval '20 days');
  if o.haeuser < cap then k := k || jsonb_build_array(jsonb_build_object('art', 'haus', 'name', 'ein neues Haus', 'aufwand', 1.0, 'w', 3)); end if;
  k := k || jsonb_build_array(jsonb_build_object('art', 'brunnen', 'name', 'einen neuen Brunnen', 'aufwand', 0.8, 'w', 1),
                              jsonb_build_object('art', 'scheune', 'name', 'eine große Scheune', 'aufwand', 1.3, 'w', 1));
  if not weiler and not ('kapelle' = any(o.spezial)) and o.art <> 'kloster' and o.haeuser >= 6 then k := k || jsonb_build_array(jsonb_build_object('art', 'kapelle', 'name', 'eine Kapelle', 'aufwand', 2.2, 'w', 1)); end if;
  if not weiler and not ('muehle' = any(o.spezial)) and o.haeuser >= 8 then k := k || jsonb_build_array(jsonb_build_object('art', 'muehle', 'name', 'eine Mühle', 'aufwand', 2.0, 'w', 1)); end if;
  if not weiler and not ('markt' = any(o.spezial)) and o.haeuser >= 11 then k := k || jsonb_build_array(jsonb_build_object('art', 'markt', 'name', 'einen Marktplatz', 'aufwand', 2.5, 'w', 1)); end if;
  if o.mauer = 0 and (drohung or o.haeuser >= 12) and not weiler then k := k || jsonb_build_array(jsonb_build_object('art', 'palisade', 'name', 'eine Palisade', 'aufwand', 2.0, 'w', case when drohung then 4 else 1 end)); end if;
  -- Ausbau der eigenen Spezialität: davon lebt gerade ein kleiner Ort
  select s into sp from unnest(o.spezial) s where s in ('wein','kuehe','kaese','schafe','wolle','korn','fischer','fischerei','salz','salzgarten','harz','holz','kohle','kraeuter','pilze','torf','pelz','jagd','steinbruch','bier','heiler') order by random() limit 1;
  if sp is not null then
    ausbau := case sp when 'wein' then 'einen neuen Weinkeller' when 'kuehe' then 'einen größeren Kuhstall' when 'kaese' then 'eine Käserei' when 'schafe' then 'einen neuen Schafpferch'
      when 'wolle' then 'eine Spinnstube' when 'korn' then 'einen Kornspeicher' when 'fischer' then 'neue Boote' when 'fischerei' then 'einen Bootssteg' when 'salz' then 'eine Siedepfanne'
      when 'salzgarten' then 'neue Salzbecken' when 'harz' then 'eine Pechsiederei' when 'holz' then 'eine Holzschneise' when 'kohle' then 'neue Meiler' when 'kraeuter' then 'einen Kräutergarten'
      when 'pilze' then 'einen Trockenspeicher' when 'torf' then 'einen Torfschuppen' when 'pelz' then 'eine Gerberei' when 'jagd' then 'einen Hochsitz' when 'steinbruch' then 'eine neue Abbaukante'
      when 'bier' then 'ein Sudhaus' else 'ein Krankenhaus' end;
    k := k || jsonb_build_array(jsonb_build_object('art', 'spezial', 'name', ausbau, 'aufwand', 1.4, 'w', case when weiler then 4 else 2 end, 'sp', sp));
  end if;
  return (select e from jsonb_array_elements(k) e order by -ln(random()) / (e->>'w')::numeric limit 1);
end $$;

create or replace function public.ki_doerfer_leben() returns integer language plpgsql volatile security definer set search_path = public as $$
declare o public.welt_orte; dt numeric; v jsonb; rate numeric; start_p numeric; weiler boolean; n int := 0; f numeric; vref text; jz text := eco_season(now());
  nb record; wl numeric; hs int; txt text; reich_neu text;
begin
  for o in select * from welt_orte where village_id is null and art in ('dorf', 'kloster') and herr is null loop
    dt := least(8, extract(epoch from (now() - coalesce(o.leben_at, now() - interval '3 hours'))) / 10800.0);
    continue when dt < 0.8;
    weiler := 'weiler' = any(o.spezial); wl := o.wohlstand; hs := o.haeuser; v := o.vorhaben;
    rate := case o.wesen when 'fleissig' then 0.10 when 'stolz' then 0.08 when 'bedaechtig' then 0.06 when 'traege' then 0.035 when 'zerstritten' then 0.045 else 0.06 end;
    start_p := case o.wesen when 'fleissig' then 0.12 when 'stolz' then 0.08 when 'bedaechtig' then 0.05 when 'traege' then 0.025 when 'zerstritten' then 0.04 else 0.05 end;
    -- Bei Brand, Seuche, Überfall oder Fehde ruht die Arbeit
    if exists (select 1 from welt_ereignisse where (ort = o.id or (ziel = o.id and art = 'fehde')) and bis > now() and art in ('brand', 'seuche', 'ueberfall', 'fehde')) then
      update welt_orte set leben_at = now() where id = o.id; continue;
    end if;
    if v is null then
      if random() < start_p * dt then
        v := ki_vorhaben_waehlen(o) || jsonb_build_object('fortschritt', 0, 'start', now(), 'nr', floor(random() * 1e6)::int);
        vref := 'vh:' || o.id || ':' || (v->>'nr');
        perform welt_ereignis(o.id, 'bau', 'In ' || o.name || ' beginnen sie mit dem Bau: ' || (v->>'name') || '.', interval '2 days', null, vref);
        n := n + 1;
      elsif o.wesen = 'traege' and random() < 0.02 * dt then
        perform welt_ereignis(o.id, 'alltag', 'In ' || o.name || ' wird seit Wochen über ' || (ki_vorhaben_waehlen(o)->>'name') || ' geredet. Angefangen hat noch keiner.', interval '20 hours');
      end if;
    else
      vref := 'vh:' || o.id || ':' || (v->>'nr');
      f := rate * dt * (0.5 + wl / 100.0) * (0.7 + random() * 0.6) / greatest(0.5, (v->>'aufwand')::numeric);
      if o.wesen = 'zerstritten' and random() < 0.25 * dt then
        f := 0;
        if random() < 0.3 then
          perform welt_ereignis(o.id, 'krise', 'Streit im Dorfrat von ' || o.name || ': Der Bau (' || (v->>'name') || ') wird aufgegeben.', interval '20 hours');
          update welt_ereignisse set bis = least(bis, now()) where welt_ereignisse.ref = vref;
          v := null;
        elsif not coalesce((v->>'stockt')::boolean, false) then
          perform welt_ereignis(o.id, 'krise', 'In ' || o.name || ' streitet man, wer für ' || (v->>'name') || ' zahlen soll. Die Baustelle ruht.', interval '16 hours');
          v := v || '{"stockt": true}';
        end if;
      elsif o.wesen = 'traege' and random() < 0.3 * dt then
        f := 0;
        if not coalesce((v->>'stockt')::boolean, false) and random() < 0.4 then
          perform welt_ereignis(o.id, 'alltag', 'Die Baustelle in ' || o.name || ' liegt schon wieder brach. „Nach der Ernte“, heißt es.', interval '16 hours');
          v := v || '{"stockt": true}';
        end if;
      end if;
      if v is not null then
        if f > 0 then v := v || jsonb_build_object('fortschritt', least(1, (v->>'fortschritt')::numeric + f), 'stockt', false); end if;
        if (v->>'fortschritt')::numeric >= 1 then
          -- Fertig: Wirkung
          if v->>'art' = 'haus' then hs := hs + 1; txt := o.name || ': Ein neues Haus steht – eine junge Familie zieht ein.';
          elsif v->>'art' = 'brunnen' then wl := wl + 3; txt := o.name || ' hat einen neuen Brunnen.';
          elsif v->>'art' = 'scheune' then wl := wl + 3; txt := 'In ' || o.name || ' steht eine große neue Scheune.';
          elsif v->>'art' = 'kapelle' then wl := wl + 4; update welt_orte set spezial = array_append(spezial, 'kapelle') where id = o.id; txt := o.name || ' weiht seine neue Kapelle. Die Glocke ist bis weit ins Land zu hören.';
          elsif v->>'art' = 'muehle' then wl := wl + 4; update welt_orte set spezial = array_append(spezial, 'muehle') where id = o.id; txt := 'In ' || o.name || ' dreht sich eine neue Mühle.';
          elsif v->>'art' = 'markt' then wl := wl + 5; update welt_orte set spezial = array_append(spezial, 'markt') where id = o.id; txt := o.name || ' hat jetzt einen Marktplatz – Händler aus der Gegend kommen.';
          elsif v->>'art' = 'palisade' then update welt_orte set mauer = greatest(mauer, 1) where id = o.id; txt := o.name || ' hat sich mit einer Palisade umgeben.';
          elsif weiler then wl := wl + 6; txt := o.name || ' hat ' || (v->>'name') || ' fertig. Die kleine Gemeinde lebt davon – und die ganze Gegend kauft bei ihr.';
          else wl := wl + 4; txt := o.name || ' hat ' || (v->>'name') || ' fertig. Die Leute sind stolz darauf.';
          end if;
          update welt_ereignisse set bis = least(bis, now()) where welt_ereignisse.ref = vref;
          perform welt_ereignis(o.id, case when v->>'art' = 'palisade' then 'mauer' else 'fest' end, txt, interval '20 hours');
          v := null; n := n + 1;
        else
          -- Gerüst bleibt sichtbar, solange gebaut wird
          update welt_ereignisse set bis = greatest(bis, now() + interval '9 hours') where welt_ereignisse.ref = vref;
        end if;
      end if;
    end if;
    -- Armut: Familien ziehen weg (Weiler halten sich mit mindestens 3 Häusern)
    if wl < 32 and hs > case when weiler then 3 else 4 end and random() < 0.012 * dt then
      hs := hs - 1; perform welt_ereignis(o.id, 'krise', 'Aus ' || o.name || ' ziehen Familien fort. Es gibt zu wenig zum Leben.', interval '20 hours');
    end if;
    -- Weiler: Ihre Spezialität wird gebraucht – sie fallen nie ganz zurück
    if weiler and wl < 52 then wl := wl + 0.8 * dt; end if;
    -- Alltag: kleine Begebenheiten, passend zu Spezialität und Jahreszeit
    if random() < 0.010 * dt then
      txt := case
        when 'wein' = any(o.spezial) and jz = 'herbst' then 'In ' || o.name || ' ist Weinlese. Die ganzen Hänge singen.'
        when ('schafe' = any(o.spezial) or 'wolle' = any(o.spezial)) and jz = 'fruehling' then 'Schafschur in ' || o.name || '. Die Wolle stapelt sich bis unters Dach.'
        when ('korn' = any(o.spezial)) and jz = 'sommer' then 'Erntezeit in ' || o.name || '. Jeder, der eine Sichel halten kann, ist auf dem Feld.'
        when ('fischer' = any(o.spezial) or 'fischerei' = any(o.spezial)) and random() < 0.5 then 'Die Boote von ' || o.name || ' kommen mit vollen Netzen heim.'
        when ('jagd' = any(o.spezial) or 'pelz' = any(o.spezial)) and jz = 'winter' then 'Die Jäger von ' || o.name || ' bringen einen kapitalen Hirsch.'
        when 'markt' = any(o.spezial) and random() < 0.5 then 'Markttag in ' || o.name || ': Gaukler, Händler und viel zu viel Met.'
        else (array['In ' || o.name || ' wird Hochzeit gefeiert.', 'Ein Wanderprediger spricht auf dem Dorfplatz von ' || o.name || '.',
                    'In ' || o.name || ' kam heute Nacht ein Kind zur Welt – das ganze Dorf feiert mit.', 'Fahrende Händler machen Rast in ' || o.name || '.',
                    'Ein Fuchs hat in ' || o.name || ' die Hühner geholt. Jetzt hält jemand Wache.'])[1 + floor(random() * 5)::int] end;
      perform welt_ereignis(o.id, case when txt like '%Fuchs%' then 'alltag' else 'fest' end, txt, interval '18 hours');
    end if;
    update welt_orte set vorhaben = v, haeuser = hs, wohlstand = round(greatest(5, least(98, wl)), 1), leben_at = now(),
      einwohner = round(hs * case art when 'kloster' then 6 else 6 end * (0.85 + wl / 330)) where id = o.id;
  end loop;

  -- Schutz suchen: ein freies Dorf, das kürzlich überfallen wurde, stellt sich unter den Schutz des nächsten Reichs.
  -- Ganz selten läuft ein vernachlässigtes Dorf zu einem stärkeren Nachbarreich über. Höchstens einmal in 5 Tagen.
  if not exists (select 1 from welt_ereignisse where art = 'anschluss' and von > now() - interval '5 days') and random() < 0.04 then
    select o2.* into o from welt_orte o2
     where o2.village_id is null and o2.herr is null and o2.art = 'dorf' and not ('gilde' = any(o2.spezial))
       and ((o2.reich = 'frei' and exists (select 1 from welt_ereignisse e where e.ort = o2.id and e.art in ('ueberfall', 'tat') and e.von > now() - interval '6 days') and o2.wohlstand < 55)
         or (o2.reich <> 'frei' and o2.wohlstand < 30 and not exists (select 1 from welt_reiche r where r.id = o2.reich and r.sitz = o2.id)))
     order by random() limit 1;
    if o.id is not null then
      select r.id, r.name, s.name sname into nb from welt_reiche r join welt_orte s on s.id = r.sitz
       where r.id <> o.reich and r.id <> 'frei' and r.sitz is not null and r.gruender is null
       order by sqrt(power(s.x - o.x, 2) + power(s.y - o.y, 2)) limit 1;
      if nb.id is not null then
        perform welt_ort_wechsel(o.id, nb.id);
        perform welt_ereignis(o.id, 'anschluss', case when o.reich = 'frei'
          then o.name || ' stellt sich nach dem Überfall unter den Schutz von ' || nb.name || '. Fortan zahlt man Abgaben – und schläft ruhiger.'
          else o.name || ' fühlt sich vergessen und schwört ' || nb.name || ' die Treue.' end, interval '3 days');
        n := n + 1;
      end if;
    end if;
  end if;
  return n;
end $$;

-- welt_tick: Dörfer und Klöster wachsen nur noch über Vorhaben; danach das Dorfleben
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_tick()'::regprocedure);
  if position('perform ki_doerfer_leben()' in d) = 0 then
    if position($o$    if neg = 0 and random() < base * dt$o$ in d) = 0 or position($o$  -- Handelszüge auf den Straßen$o$ in d) = 0 then raise exception 'Patch welt_tick: Ziel fehlt'; end if;
    d := replace(d, $o$    if neg = 0 and random() < base * dt$o$, $n$    if neg = 0 and o.art not in ('dorf', 'kloster') and random() < base * dt$n$);
    d := replace(d, $o$  -- Handelszüge auf den Straßen$o$, $n$  begin perform ki_doerfer_leben(); exception when others then perform tick_fehler_merken('ki_doerfer_leben', sqlerrm); end;
  -- Handelszüge auf den Straßen$n$);
  end if;
  execute d;
end $p$;

-- welt_karte: Wesen und Vorhaben der Orte für die Ortskarte
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n$'wesen', ki_wesen_wort(o.wesen)$n$ in d) = 0 then
    if position($o$'existenz', o.existenz,$o$ in d) = 0 then raise exception 'Patch welt_karte: Ziel fehlt'; end if;
    d := replace(d, $o$'existenz', o.existenz,$o$, $n$'existenz', o.existenz, 'wesen', ki_wesen_wort(o.wesen), 'vorhaben', case when o.vorhaben is not null and o.village_id is null then json_build_object('name', o.vorhaben->>'name', 'fortschritt', round((o.vorhaben->>'fortschritt')::numeric, 2), 'stockt', coalesce((o.vorhaben->>'stockt')::boolean, false)) end,$n$);
  end if;
  execute d;
end $p$;
