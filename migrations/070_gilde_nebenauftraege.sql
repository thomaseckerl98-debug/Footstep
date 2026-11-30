-- 070: Gilden-Nebenaufträge (erzeugt von tools/m070.py)

create table if not exists public.gilde_kontrakte (
  id bigserial primary key,
  gilde_id bigint not null references public.gilden(id) on delete cascade,
  vorlage text not null, ort text not null references public.welt_orte(id), stufe int not null,
  dauer_min int not null, lohn jsonb not null, erstellt timestamptz not null default now(), bis timestamptz not null,
  status text not null default 'offen' check (status in ('offen', 'vergeben', 'abgelaufen'))
);
create index if not exists gilde_kontrakte_offen on public.gilde_kontrakte (gilde_id) where status = 'offen';
create table if not exists public.gilde_missionen (
  id bigserial primary key,
  gilde_id bigint not null references public.gilden(id) on delete cascade,
  kontrakt_id bigint references public.gilde_kontrakte(id) on delete set null,
  vorlage text not null, ort text not null, stufe int not null, lohn jsonb not null,
  mitglieder bigint[] not null, spieler uuid references public.profiles(id) on delete set null, von uuid references public.profiles(id) on delete set null,
  chance numeric not null, start timestamptz not null default now(), ende timestamptz not null,
  status text not null default 'laeuft' check (status in ('laeuft', 'fertig')), ergebnis jsonb
);
create index if not exists gilde_missionen_laufend on public.gilde_missionen (ende) where status = 'laeuft';
create index if not exists gilde_missionen_gilde on public.gilde_missionen (gilde_id, start desc);
alter table public.gilde_kontrakte enable row level security;
alter table public.gilde_missionen enable row level security;

create or replace function public.gk_vorlagen() returns jsonb language sql immutable as $f$ select $j${"geleit": {"titel": "Geleitschutz", "text": "Ein Salzhändler braucht Begleitung bis {O}. Die Straße ist unsicher, und er zahlt in Waren.", "w": {"kampf": 0.6, "spuren": 0.4}, "h": 4, "risiko": 0.1, "lohn": {"waren": 2, "nahrung": 5}, "art": "neutral", "ok": "{N} [brachte|brachten] den Händler sicher nach {O}. Ein Wegelagerer sah die Klingen und verschwand im Gebüsch. Der Händler zahlte gut.", "teil": "Der Händler kam in {O} an, ein Karren nicht. {N} [musste|mussten] zwischen Ware und Leben wählen. Er zahlte – die Hälfte.", "fehl": "Am Hohlweg vor {O} lauerten mehr Räuber als gedacht. {N} [kam|kamen] mit dem Leben davon, der Händler auch – sein Salz nicht."}, "woelfe": {"titel": "Wölfe am Hohlweg", "text": "Ein Rudel reißt Schafe bei {O}. Die Hirten legen zusammen, wenn es aufhört.", "w": {"kampf": 0.6, "spuren": 0.4}, "h": 5, "risiko": 0.15, "lohn": {"nahrung": 10}, "art": "ansehen", "ok": "{N} [fand|fanden] den Bau des Rudels und [trieb|trieben] die Wölfe über den Kamm. Die Hirten von {O} schickten Käse und Fleisch.", "teil": "Zwei Wölfe liegen, der Rest ist geflohen. In {O} ist man dankbar – aber noch nicht ruhig.", "fehl": "Das Rudel war schlauer. {N} [jagte|jagten] Schatten durch den Wald, und in {O} fehlen am Morgen wieder zwei Schafe."}, "schuldner": {"titel": "Säumige Schulden", "text": "Ein Müller in {O} schuldet einem Geldverleiher seit Monaten. Man soll ihn erinnern – deutlich.", "w": {"ueberzeugen": 0.6, "kampf": 0.4}, "h": 3, "risiko": 0.08, "lohn": {"waren": 3}, "art": "furcht", "ok": "{N} [stand|standen] nachts vor der Mühle in {O}. Am Morgen zahlte der Müller – und bekreuzigte sich, als er das Zeichen an seiner Tür sah.", "teil": "Der Müller zahlte die Hälfte und schwor, den Rest bis zum Mond. In {O} redet man über ungebetene Besucher.", "fehl": "Der Müller hatte Söhne. Kräftige. {N} [zog|zogen] sich aus {O} zurück, bevor es hässlich wurde."}, "bote": {"titel": "Ein versiegelter Brief", "text": "Ein Brief muss nach {O}. Ungelesen. Und ohne dass jemand fragt, woher er kommt.", "w": {"schleichen": 0.5, "spuren": 0.5}, "h": 3, "risiko": 0.05, "lohn": {"waren": 2}, "art": "neutral", "ok": "{N} [legte|legten] den Brief in {O} auf einen Tisch, auf dem er liegen sollte. Niemand hat etwas gesehen. Der Auftraggeber zahlte ohne ein Wort.", "teil": "Der Brief kam an, doch ein Wachmann in {O} hat sich ein Gesicht gemerkt. Der Lohn fiel kleiner aus.", "fehl": "Das Siegel brach unterwegs. Was drinstand, will niemand gelesen haben – und bezahlen will auch niemand."}, "kraeuter": {"titel": "Silberkraut im Moor", "text": "Eine Heilerin sucht Silberkraut, das nur im Moor bei {O} wächst – und nur bei Nebel.", "w": {"gift": 0.6, "spuren": 0.4}, "h": 6, "risiko": 0.06, "lohn": {"nahrung": 4, "waren": 1}, "art": "ansehen", "ok": "{N} [kam|kamen] mit einem Korb voll Silberkraut aus dem Nebel. Die Heilerin von {O} weinte fast vor Freude.", "teil": "Ein paar Stängel nur – der Nebel verzog sich zu früh. Für die Kranken in {O} reicht es knapp.", "fehl": "Im Moor bei {O} verlor man die Orientierung. {N} [fand|fanden] den Weg zurück, aber kein Kraut."}, "diebesgut": {"titel": "Gestohlenes zurückholen", "text": "Einem Kaufmann wurde eine Kiste gestohlen. Er weiß, wo sie steht: in einem Schuppen in {O}.", "w": {"schleichen": 0.6, "kampf": 0.2, "spuren": 0.2}, "h": 4, "risiko": 0.12, "lohn": {"waren": 3, "holz": 4}, "art": "neutral", "ok": "Die Kiste ist wieder da, der Schuppen in {O} leer, die Diebe ratlos. Der Kaufmann legte noch etwas drauf.", "teil": "Die Kiste ist da – halb ausgeräumt. Der Kaufmann zahlt, was er schuldig ist, keinen Heller mehr.", "fehl": "Im Schuppen in {O} wartete ein Hund. {N} [kam|kamen] mit zerrissenen Hosen und leeren Händen zurück."}, "schmuggel": {"titel": "Fässer am Zoll vorbei", "text": "Drei Fässer Branntwein sollen an der Zollstelle vor {O} vorbei. Keiner soll fragen, was drin ist.", "w": {"schleichen": 0.6, "ueberzeugen": 0.4}, "h": 5, "risiko": 0.14, "lohn": {"waren": 4}, "art": "furcht", "ok": "Die Fässer rollten nachts über den Bach, während die Zöllner von {O} würfelten. Der Lohn kam noch vor dem Morgengrauen.", "teil": "Zwei Fässer kamen durch, eines liegt jetzt beim Zoll von {O}. Man munkelt von einer Bruderschaft.", "fehl": "Der Zöllner in {O} war nüchtern – ausgerechnet heute. {N} [ließ|ließen] die Fässer stehen und [rannte|rannten]."}, "vermisst": {"titel": "Ein Kind im Wald", "text": "In {O} ist ein Kind in den Wald gelaufen und nicht zurückgekehrt. Die Mutter fleht jeden an.", "w": {"spuren": 0.7, "gift": 0.3}, "h": 4, "risiko": 0.05, "lohn": {"nahrung": 7}, "art": "ansehen", "ok": "{N} [folgte|folgten] kleinen Fußspuren bis zu einer Höhle. Das Kind schlief, durchgefroren, aber heil. In {O} wird man das nie vergessen.", "teil": "Das Kind ist gefunden, mit Fieber und einem verstauchten Fuß. Die Mutter dankt euch trotzdem unter Tränen.", "fehl": "Die Spur verlor sich am Bach. Am nächsten Tag fand ein Köhler das Kind – nicht ihr. In {O} ist man trotzdem dankbar für die Mühe."}, "raeuber": {"titel": "Räubernest ausheben", "text": "Eine kleine Bande hat sich in einer Köhlerhütte bei {O} eingenistet und überfällt Fuhrwerke.", "w": {"kampf": 0.7, "schleichen": 0.3}, "h": 6, "risiko": 0.22, "lohn": {"holz": 6, "waren": 3}, "art": "furcht", "ok": "Im Morgengrauen [schlug|schlugen] {N} zu. Die Bande ist zerstreut, ihr Lager geplündert – und alle Welt bei {O} weiß, wer das war.", "teil": "Die Räuber flohen in den Wald, ein Teil ihrer Beute blieb zurück. Sie werden wiederkommen – aber vorsichtiger.", "fehl": "Die Bande war gewarnt. {N} [lief|liefen] in eine Falle und [musste|mussten] sich zurückkämpfen."}, "spitzel": {"titel": "Einem Händler folgen", "text": "Ein Händler in {O} soll beobachtet werden: mit wem er spricht und wohin seine Karren fahren.", "w": {"schleichen": 0.6, "ueberzeugen": 0.4}, "h": 8, "risiko": 0.06, "lohn": {"waren": 3}, "art": "furcht", "ok": "Drei Tage Schatten sein, dann ein Bericht: Namen, Wege, ein geheimes Lager bei {O}. Der Auftraggeber war beeindruckt.", "teil": "Der Händler wurde misstrauisch, doch ein paar Namen kamen zusammen. Für einen halben Lohn reicht es.", "fehl": "Der Händler drehte sich um und lächelte. {N} [war|waren] aufgeflogen, bevor es anfing."}, "faelscher": {"titel": "Falsche Münzen", "text": "Falsche Münzen tauchen in {O} auf. Der Vogt zahlt jedem Lohn, der die Werkstatt findet.", "w": {"spuren": 0.5, "ueberzeugen": 0.5}, "h": 6, "risiko": 0.1, "lohn": {"waren": 4}, "art": "ansehen", "ok": "Eine Esse im Keller eines Gerbers in {O} – {N} [fand|fanden] sie. Der Vogt zahlte und hielt eine kleine Rede.", "teil": "Die Werkstatt ist gefunden, der Fälscher entkommen. Der Vogt zahlt trotzdem etwas.", "fehl": "Jede Spur führte ins Leere. In {O} lacht jemand über eure Mühe – mit falschem Silber in der Tasche."}, "keiler": {"titel": "Der Keiler von den Feldern", "text": "Ein riesiger Keiler verwüstet die Felder bei {O}. Die Bauern sind verzweifelt.", "w": {"kampf": 0.5, "spuren": 0.5}, "h": 4, "risiko": 0.16, "lohn": {"nahrung": 12}, "art": "ansehen", "ok": "{N} [stellte|stellten] den Keiler im Schilf. Am Abend drehte er sich in {O} am Spieß, und ihr bekamt die Hälfte.", "teil": "Der Keiler ist verwundet in den Wald geflohen. Die Felder bei {O} haben vorerst Ruhe.", "fehl": "Der Keiler hat entschieden, wer hier jagt. {N} [humpelte|humpelten] ohne Beute zurück."}, "fieber": {"titel": "Fieber im Weiler", "text": "Im Weiler bei {O} liegen die Leute im Fieber. Ein Heilkundiger wird gebraucht – und Mut.", "w": {"gift": 1.0}, "h": 6, "risiko": 0.08, "lohn": {"nahrung": 4, "waren": 2}, "art": "ansehen", "ok": "Weidenrinde, Wasser und Geduld. Nach zwei Nächten sinkt das Fieber. Bei {O} erzählt man von Fremden, die kamen, als keiner kam.", "teil": "Die meisten werden gesund, zwei Alte nicht. Man ist trotzdem dankbar.", "fehl": "Gegen dieses Fieber half kein Kraut. {N} [kam|kamen] erschöpft zurück, und der Weiler trauert."}, "faustkampf": {"titel": "Faustkampf auf dem Markt", "text": "Auf dem Markt in {O} wird um Silber geboxt. Die Gilde wettet – auf sich selbst.", "w": {"kampf": 0.7, "ueberzeugen": 0.3}, "h": 3, "risiko": 0.12, "lohn": {"waren": 3, "nahrung": 4}, "art": "neutral", "ok": "Drei Gegner, drei Mal am Boden. Die Wetten standen schlecht für euch – umso besser zahlte der Markt in {O}.", "teil": "Zwei Kämpfe gewonnen, den dritten knapp verloren. Unterm Strich ein kleiner Gewinn und ein blaues Auge.", "fehl": "Der Schmied von {O} hatte Fäuste wie Amboss. Die Wetten sind verloren."}, "gruft": {"titel": "Die alte Gruft", "text": "In der alten Gruft bei {O} sollen Grabräuber umgehen. Der Pfarrer will Ruhe für seine Toten.", "w": {"kampf": 0.4, "schleichen": 0.3, "spuren": 0.3}, "h": 5, "risiko": 0.14, "lohn": {"waren": 3, "holz": 2}, "art": "neutral", "ok": "Die Grabräuber stolperten in der Dunkelheit über {N}. Jetzt ist Ruhe in der Gruft von {O}, und der Pfarrer zahlt.", "teil": "Die Räuber sind vertrieben, ein Grab ist geplündert. Der Pfarrer zahlt, seufzend.", "fehl": "Was auch immer in der Gruft bei {O} umging – es waren keine Grabräuber. {N} [rannte|rannten] und [redet|reden] nicht darüber."}, "zeuge": {"titel": "Ein Zeuge, der schweigen soll", "text": "Ein Zeuge in {O} will vor dem Vogt reden. Jemand möchte, dass er es sich anders überlegt.", "w": {"ueberzeugen": 0.7, "schleichen": 0.3}, "h": 4, "risiko": 0.1, "lohn": {"waren": 4}, "art": "furcht", "ok": "Ein Gespräch im Dunkeln, ein Zeichen an der Tür. Am nächsten Morgen konnte sich der Zeuge in {O} an nichts mehr erinnern.", "teil": "Der Zeuge schweigt – vorerst. Er zittert, wenn er Fremde sieht. Das reicht dem Auftraggeber halb.", "fehl": "Der Zeuge ging geradewegs zum Vogt von {O} und erzählte noch von euch dazu."}}$j$::jsonb $f$;

create or replace function public.gk_text(p_t text, p_namen text, p_anz int, p_ort text) returns text language sql immutable as $$
  select regexp_replace(replace(replace(p_t, '{N}', coalesce(p_namen, 'Deine Leute')), '{O}', coalesce(p_ort, 'der Gegend')),
                        '\[([^|\]]*)\|([^\]]*)\]', case when p_anz = 1 then '\1' else '\2' end, 'g');
$$;

-- Wie viele Aufträge gleichzeitig laufen und wie viele am Brett hängen
create or replace function public.gk_slots(p_ruf int) returns int language sql immutable as $$ select least(5, 2 + greatest(0, p_ruf) / 40); $$;
create or replace function public.gk_brettgroesse(p_ruf int) returns int language sql immutable as $$ select least(6, 3 + greatest(0, p_ruf) / 40); $$;

create or replace function public.gk_unterwegs(p_m bigint) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from gilde_missionen where status = 'laeuft' and p_m = any(mitglieder));
$$;

-- Erfolgschance: die besten Leute zählen am meisten, wie bei den großen Aufträgen
create or replace function public.gk_chance(p_vorlage text, p_stufe int, p_mitglieder bigint[]) returns numeric language plpgsql stable security definer set search_path = public as $$
declare w jsonb := gk_vorlagen()->p_vorlage->'w'; sc numeric[] := '{}'; x bigint; f jsonb; s numeric; tot numeric := 0; i int := 0; k text;
begin
  foreach x in array coalesce(p_mitglieder, '{}') loop
    f := gilde_fert(x); s := 0;
    for k in select jsonb_object_keys(w) loop s := s + coalesce((f->>k)::numeric, 0) * (w->>k)::numeric; end loop;
    sc := sc || s;
  end loop;
  for s in select v from unnest(sc) v order by v desc loop tot := tot + s * (array[1, 0.6, 0.4])[least(3, i + 1)]; i := i + 1; end loop;
  return round(least(0.95, greatest(0.05, 0.5 + (tot - (1 + p_stufe * 1.5)) / 8)), 2);
end $$;

-- Brett auffüllen: Stufe passend zu den Leuten der Gilde, mal leichter, mal schwerer
create or replace function public.gk_brett_fuellen(p_gid bigint) returns void language plpgsql security definer set search_path = public as $$
declare g gilden; n int; soll int; avg_st numeric; st int; vk text; o text; heim text; v jsonb; dauer int;
begin
  select * into g from gilden where id = p_gid; if g.id is null then return; end if;
  update gilde_kontrakte set status = 'abgelaufen' where gilde_id = p_gid and status = 'offen' and bis < now();
  select count(*) into n from gilde_kontrakte where gilde_id = p_gid and status = 'offen';
  soll := gk_brettgroesse(g.ruf);
  if n >= soll then return; end if;
  select avg((gilde_stufe(m.id)->>'stufe')::numeric) into avg_st from gilde_mitglieder m where m.gilde_id = p_gid and m.npc_id is not null;
  heim := coalesce(heim_ort(g.gruender), (select heim_ort(player_id) from gilde_mitglieder where gilde_id = p_gid and player_id is not null limit 1));
  for i in 1..(soll - n) loop
    st := greatest(1, least(5, round(coalesce(avg_st, 1)) + (array[-1, 0, 0, 1, 2])[1 + floor(random() * 5)::int]));
    select k into vk from jsonb_object_keys(gk_vorlagen()) k
      where k not in (select vorlage from gilde_kontrakte where gilde_id = p_gid and status = 'offen') order by random() limit 1;
    select wo.id into o from welt_orte wo, welt_orte h where h.id = heim and wo.id <> heim and coalesce(wo.art, '') <> 'sonder' and wo.village_id is null
      and sqrt(power(wo.x - h.x, 2) + power(wo.y - h.y, 2)) <= 900 order by random() limit 1;
    if vk is null or o is null then exit; end if;
    v := gk_vorlagen()->vk;
    dauer := round(((v->>'h')::numeric * (1 + 0.15 * (st - 1))) * 60);
    insert into gilde_kontrakte (gilde_id, vorlage, ort, stufe, dauer_min, lohn, bis)
      values (p_gid, vk, o, st, dauer, (select jsonb_object_agg(key, ceil(value::numeric * st)) from jsonb_each_text(v->'lohn')), now() + interval '36 hours' + make_interval(mins => floor(random() * 360)::int));
  end loop;
end $$;

-- Fertige Aufträge auswerten (Takt alle 5 Minuten und beim Öffnen der Gilde)
create or replace function public.gilde_missionen_pruefen() returns int language plpgsql security definer set search_path = public as $$
declare ms gilde_missionen; g gilden; v jsonb; wurf numeric; ausg text; namen text; anz int; fak numeric; t record; vor int; nach int; auf text[]; verl text[]; k text;
        v_lohn jsonb; rufp int; hv bigint; txt text; n int := 0; xpg numeric;
begin
  for ms in select * from gilde_missionen where status = 'laeuft' and ende <= now() order by ende for update skip locked loop
    select * into g from gilden where id = ms.gilde_id; v := gk_vorlagen()->ms.vorlage;
    anz := array_length(ms.mitglieder, 1);
    select string_agg(coalesce(p.character_name, x.name), ' und ' order by m.id) into namen from gilde_mitglieder m left join profiles p on p.id = m.player_id left join npcs x on x.id = m.npc_id where m.id = any(ms.mitglieder);
    if anz > 2 then namen := regexp_replace(namen, ' und ', ', ', 'g'); namen := regexp_replace(namen, ', ([^,]*)$', ' und \1'); end if;
    wurf := random();
    ausg := case when wurf < ms.chance then 'erfolg' when wurf < ms.chance + 0.18 then 'teil' else 'fehl' end;
    fak := case ausg when 'erfolg' then 1 when 'teil' then 0.6 else 0.3 end;
    auf := '{}'; verl := '{}';
    for t in select m.*, coalesce(p.character_name, x.name) nm from gilde_mitglieder m left join profiles p on p.id = m.player_id left join npcs x on x.id = m.npc_id where m.id = any(ms.mitglieder) loop
      vor := (gilde_stufe(t.id)->>'stufe')::int;
      xpg := ms.stufe * 2.5 * fak;
      update gilde_mitglieder set gxp = coalesce(gxp, 0) + xpg where id = t.id;
      for k in select jsonb_object_keys(v->'w') loop
        if t.player_id is not null then
          perform fert_xp(t.player_id, case k when 'schleichen' then 'flink' when 'gift' then 'heilkunde' when 'ueberzeugen' then 'ueberreden' else k end, ms.stufe * 3 * fak * (v->'w'->>k)::numeric);
        else
          update gilde_mitglieder set xp = jsonb_set(coalesce(xp, '{}'::jsonb), array[k], to_jsonb(coalesce((xp->>k)::numeric, 0) + ms.stufe * 3 * fak * (v->'w'->>k)::numeric)) where id = t.id;
        end if;
      end loop;
      nach := (gilde_stufe(t.id)->>'stufe')::int;
      if nach > vor then auf := auf || (t.nm || ' (Stufe ' || nach || ')'); end if;
      if random() < ((v->>'risiko')::numeric * (case ausg when 'fehl' then 2 when 'teil' then 1 else 0.3 end)) then
        update gilde_mitglieder set verletzt_bis = now() + make_interval(days => 1 + floor(random() * 2)::int) where id = t.id;
        if t.npc_id is not null then update npcs set zustand = 'verletzt', zustand_bis = now() + interval '2 days' where id = t.npc_id; end if;
        if t.player_id is not null then update profiles set zustand = 'verletzt', zustand_bis = now() + interval '4 hours' where id = t.player_id; end if;
        verl := verl || t.nm;
      end if;
    end loop;
    v_lohn := case when ausg = 'fehl' then '{}'::jsonb else (select coalesce(jsonb_object_agg(key, ceil(value::numeric * fak)), '{}'::jsonb) from jsonb_each_text(ms.lohn)) end;
    hv := mein_dorf(ms.von);
    if hv is not null and v_lohn <> '{}'::jsonb then perform eco_add(hv, v_lohn); end if;
    rufp := case ausg when 'erfolg' then 1 + ms.stufe * 2 when 'teil' then ms.stufe else 0 end;
    if v->>'art' = 'furcht' and not g.geheim then rufp := ceil(rufp * 0.7); end if;
    if v->>'art' = 'ansehen' and g.geheim then rufp := ceil(rufp * 0.7); end if;
    update gilden set ruf = ruf + rufp where id = g.id;
    if v->>'art' = 'ansehen' and ausg <> 'fehl' and ms.von is not null then perform ansehen_add(ms.von, ms.stufe, 'Die Gilde hat in ' || ort_name(ms.ort) || ' geholfen'); end if;
    txt := gk_text(v->>(case ausg when 'erfolg' then 'ok' else ausg end), namen, anz, ort_name(ms.ort));
    if array_length(verl, 1) > 0 then txt := txt || ' Verletzt: ' || array_to_string(verl, ', ') || '.'; end if;
    if array_length(auf, 1) > 0 then txt := txt || ' Aufgestiegen: ' || array_to_string(auf, ', ') || '.'; end if;
    update gilde_missionen set status = 'fertig', ergebnis = jsonb_build_object('ausgang', ausg, 'text', txt, 'lohn', v_lohn, 'ruf', rufp, 'verletzt', to_jsonb(verl), 'aufgestiegen', to_jsonb(auf), 'namen', namen) where id = ms.id;
    if ms.von is not null then
      perform hinweis_neu(ms.von, 'info', case ausg when 'erfolg' then 'Gildenauftrag erfüllt: ' when 'teil' then 'Gildenauftrag halb erfüllt: ' else 'Gildenauftrag gescheitert: ' end || (v->>'titel'), txt, jsonb_build_object('gilde_mission', ms.id));
    end if;
    n := n + 1;
  end loop;
  return n;
end $$;

-- Für den Gildenreiter: Brett, laufende und zurückgekehrte Aufträge, freie Leute
create or replace function public.gilde_brett() returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); gid bigint := gilde_von(uid); g gilden; me gilde_mitglieder; belegt int; l json;
begin
  if gid is null then return null; end if;
  perform gilde_missionen_pruefen(); perform gk_brett_fuellen(gid);
  select * into g from gilden where id = gid; select * into me from gilde_mitglieder where player_id = uid;
  select count(*) into belegt from gilde_missionen where gilde_id = gid and status = 'laeuft';
  l := spieler_lage(uid);
  return json_build_object(
    'darf', me.rang in ('meister', 'gildenmeister'), 'slots', gk_slots(g.ruf), 'belegt', belegt, 'geheim', g.geheim, 'ruf', g.ruf, 'ruf_wort', gilde_ruf_wort(g.ruf),
    'kontrakte', (select coalesce(json_agg(json_build_object('id', k.id, 'vorlage', k.vorlage, 'titel', gk_vorlagen()->k.vorlage->>'titel',
          'text', gk_text(gk_vorlagen()->k.vorlage->>'text', null, 2, ort_name(k.ort)), 'ort', k.ort, 'ort_name', ort_name(k.ort), 'stufe', k.stufe, 'dauer_min', k.dauer_min,
          'lohn', k.lohn, 'risiko', round((gk_vorlagen()->k.vorlage->>'risiko')::numeric * 100), 'w', gk_vorlagen()->k.vorlage->'w', 'art', gk_vorlagen()->k.vorlage->>'art',
          'ruf', 1 + k.stufe * 2, 'bis', k.bis) order by k.stufe, k.id), '[]'::json) from gilde_kontrakte k where k.gilde_id = gid and k.status = 'offen'),
    'laufend', (select coalesce(json_agg(json_build_object('id', m.id, 'titel', gk_vorlagen()->m.vorlage->>'titel', 'ort_name', ort_name(m.ort), 'stufe', m.stufe, 'chance', round(m.chance * 100),
          'ende', m.ende, 'start', m.start, 'namen', (select string_agg(coalesce(p.character_name, x.name), ', ') from gilde_mitglieder gm left join profiles p on p.id = gm.player_id left join npcs x on x.id = gm.npc_id where gm.id = any(m.mitglieder)))
          order by m.ende), '[]'::json) from gilde_missionen m where m.gilde_id = gid and m.status = 'laeuft'),
    'zurueck', (select coalesce(json_agg(json_build_object('id', m.id, 'titel', gk_vorlagen()->m.vorlage->>'titel', 'ort_name', ort_name(m.ort), 'stufe', m.stufe, 'ende', m.ende, 'ergebnis', m.ergebnis) order by m.ende desc), '[]'::json)
          from (select * from gilde_missionen where gilde_id = gid and status = 'fertig' order by ende desc limit 6) m),
    'leute', (select coalesce(json_agg(json_build_object('id', m.id, 'ich', m.player_id = uid, 'spieler', m.player_id is not null, 'name', coalesce(p.character_name, x.name), 'rang', m.rang,
          'stufe', gilde_stufe(m.id), 'fert', gilde_fert(m.id),
          'frei', not gk_unterwegs(m.id) and coalesce(m.verletzt_bis, now() - interval '1 second') < now()
                  and (m.player_id is null or (m.player_id = uid and l->>'zustand' in ('daheim', 'ort') and not exists (select 1 from beschaeftigung b where b.player_id = uid and b.ende_at is null)))
                  and (m.npc_id is null or (x.tot_at is null and not exists (select 1 from quest_runs q where q.status = 'laeuft' and m.npc_id = any(q.begleiter)))),
          'warum', case when gk_unterwegs(m.id) then 'unterwegs' when m.verletzt_bis > now() then 'verletzt'
                        when m.player_id is not null and m.player_id <> uid then 'Mitspieler'
                        when m.player_id = uid and l->>'zustand' not in ('daheim', 'ort') then 'du bist auf Reisen'
                        when m.player_id = uid then 'beschäftigt'
                        when x.tot_at is not null then 'tot'
                        when exists (select 1 from quest_runs q where q.status = 'laeuft' and m.npc_id = any(q.begleiter)) then 'begleitet dich gerade' end)
          order by m.player_id is not null, array_position(array['gildenmeister', 'meister', 'klinge', 'anwaerter'], m.rang), m.id), '[]'::json)
        from gilde_mitglieder m left join profiles p on p.id = m.player_id left join npcs x on x.id = m.npc_id
        where m.gilde_id = gid and (m.player_id is null or m.player_id = uid)));
end $$;

create or replace function public.gilde_mission_vorschau(p_kontrakt bigint, p_mitglieder bigint[]) returns json language plpgsql stable security definer set search_path = public as $$
declare k gilde_kontrakte;
begin
  select * into k from gilde_kontrakte where id = p_kontrakt and gilde_id = gilde_von(auth.uid());
  if k.id is null then return null; end if;
  return json_build_object('chance', round(gk_chance(k.vorlage, k.stufe, p_mitglieder) * 100), 'dauer_min', k.dauer_min);
end $$;

create or replace function public.gilde_mission_start(p_kontrakt bigint, p_mitglieder bigint[]) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); gid bigint := gilde_von(uid); g gilden; k gilde_kontrakte; me gilde_mitglieder; x bigint; m gilde_mitglieder; sp uuid; ch numeric; l json; nm text; ende timestamptz;
begin
  if gid is null then raise exception 'Du hast keine Gilde.'; end if;
  select * into me from gilde_mitglieder where player_id = uid;
  if me.rang not in ('meister', 'gildenmeister') then raise exception 'Aufträge vergeben nur Meister und der Gildenmeister.'; end if;
  perform gilde_missionen_pruefen();
  select * into g from gilden where id = gid;
  select * into k from gilde_kontrakte where id = p_kontrakt and gilde_id = gid for update;
  if k.id is null or k.status <> 'offen' or k.bis < now() then raise exception 'Dieser Auftrag ist nicht mehr zu haben.'; end if;
  if (select count(*) from gilde_missionen where gilde_id = gid and status = 'laeuft') >= gk_slots(g.ruf) then
    raise exception 'Es sind schon % Aufträge unterwegs. Mehr schafft die Gilde erst mit mehr Ruf.', gk_slots(g.ruf); end if;
  p_mitglieder := array(select distinct unnest(coalesce(p_mitglieder, '{}')));
  if coalesce(array_length(p_mitglieder, 1), 0) < 1 or array_length(p_mitglieder, 1) > 3 then raise exception 'Schick eine bis drei Personen.'; end if;
  foreach x in array p_mitglieder loop
    select * into m from gilde_mitglieder where id = x and gilde_id = gid;
    if m.id is null then raise exception 'Diese Person gehört nicht zur Gilde.'; end if;
    if gk_unterwegs(x) then raise exception 'Jemand davon ist schon unterwegs.'; end if;
    if m.verletzt_bis > now() then raise exception 'Verletzte bleiben zu Hause.'; end if;
    if m.player_id is not null then
      if m.player_id <> uid then raise exception 'Mitspieler schickst du nicht los – sie entscheiden selbst.'; end if;
      perform pruefe_frei();
      l := spieler_lage(uid);
      if l->>'zustand' not in ('daheim', 'ort') then raise exception 'Du bist gerade auf Reisen und kannst nicht mitgehen.'; end if;
      sp := uid;
    elsif exists (select 1 from npcs n where n.id = m.npc_id and n.tot_at is not null) or exists (select 1 from quest_runs q where q.status = 'laeuft' and m.npc_id = any(q.begleiter)) then
      raise exception 'Jemand davon ist gerade nicht da.';
    end if;
  end loop;
  ch := gk_chance(k.vorlage, k.stufe, p_mitglieder);
  ende := now() + make_interval(mins => k.dauer_min);
  update gilde_kontrakte set status = 'vergeben' where id = k.id;
  insert into gilde_missionen (gilde_id, kontrakt_id, vorlage, ort, stufe, lohn, mitglieder, spieler, von, chance, ende)
    values (gid, k.id, k.vorlage, k.ort, k.stufe, k.lohn, p_mitglieder, sp, uid, ch, ende);
  select string_agg(coalesce(p.character_name, n.name), ', ') into nm from gilde_mitglieder gm left join profiles p on p.id = gm.player_id left join npcs n on n.id = gm.npc_id where gm.id = any(p_mitglieder);
  return json_build_object('ok', true, 'ende', ende, 'text', nm || ' ' || case when array_length(p_mitglieder, 1) = 1 then 'macht sich' else 'machen sich' end || ' auf den Weg nach ' || ort_name(k.ort) || '. Zurück etwa um '
    || to_char(ende at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr' || case when (ende at time zone 'Europe/Berlin')::date <> (now() at time zone 'Europe/Berlin')::date then ' (morgen)' else '' end || '.');
end $$;

revoke execute on function public.gk_brett_fuellen(bigint), public.gilde_missionen_pruefen() from public, anon, authenticated;
grant execute on function public.gilde_brett(), public.gilde_mission_vorschau(bigint, bigint[]), public.gilde_mission_start(bigint, bigint[]) to authenticated;
select cron.schedule('mossheart-gilde', '*/5 * * * *', 'select public.gilde_missionen_pruefen()');

do $p$ declare d text; begin
  d := pg_get_functiondef('public.pruefe_frei()'::regprocedure);
  if position($j$if exists (select 1 from gilde_missionen gmx where gmx.spieler = auth.uid() and gmx.status = 'laeuft' and gmx.ende > now()) then raise exception 'Du bist mit der Gilde unterwegs (zurück gegen % Uhr).', (select to_char(max(ende) at time zone 'Europe/Berlin', 'HH24:MI') from gilde_missionen where spieler = auth.uid() and status = 'laeuft'); end if;$j$ in d) = 0 then d := regexp_replace(d, '\mbegin\M', 'begin ' || $j$if exists (select 1 from gilde_missionen gmx where gmx.spieler = auth.uid() and gmx.status = 'laeuft' and gmx.ende > now()) then raise exception 'Du bist mit der Gilde unterwegs (zurück gegen % Uhr).', (select to_char(max(ende) at time zone 'Europe/Berlin', 'HH24:MI') from gilde_missionen where spieler = auth.uid() and status = 'laeuft'); end if;$j$); end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_auftrag_planen(text,text)'::regprocedure);
  if position($n0$from gilde_mitglieder m where m.gilde_id = gid and coalesce(m.verletzt_bis, now() - interval '1 second') < now() and not gk_unterwegs(m.id);$n0$ in d) = 0 then
    if position($o0$from gilde_mitglieder m where m.gilde_id = gid and coalesce(m.verletzt_bis, now() - interval '1 second') < now();$o0$ in d) = 0 then raise exception 'Patch gilde_auftrag_planen(text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from gilde_mitglieder m where m.gilde_id = gid and coalesce(m.verletzt_bis, now() - interval '1 second') < now();$o0$, $n0$from gilde_mitglieder m where m.gilde_id = gid and coalesce(m.verletzt_bis, now() - interval '1 second') < now() and not gk_unterwegs(m.id);$n0$);
  end if;
  execute d;
end $p$;
