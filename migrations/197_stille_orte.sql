-- Stille Orte und Fundbuch, dazu Fehler aus der Reise-Probe
create table if not exists public.ort_funde (ort text not null references public.welt_orte(id), nr int not null, titel text not null, text text not null, primary key (ort, nr));
create table if not exists public.fundbuch (player_id uuid not null references public.profiles(id) on delete cascade, ort text not null, nr int not null, at timestamptz not null default now(), primary key (player_id, ort, nr), foreign key (ort, nr) references public.ort_funde(ort, nr));
alter table public.ort_funde enable row level security;
alter table public.fundbuch enable row level security;
revoke all on public.ort_funde, public.fundbuch from anon, authenticated;

insert into public.ort_funde (ort, nr, titel, text) values
('huegelgrab', 1, 'Der kleine Becher', 'Gleich hinter dem Eingang steht ein Becher aus Ton, kaum größer als ein Ei. Für einen König wäre er zu klein. Jemand hat hier für ein Kind gesorgt.'),
('huegelgrab', 2, 'Die polierte Stelle', 'Eine der Steinplatten ist auf Kniehöhe ganz glatt. Generationen von Hirtenkindern sind hier hinuntergerutscht. Der König hat sich nie beschwert.'),
('steinkreis', 1, 'Warum die Steine summen', 'Du legst das Ohr an den höchsten Stein. Da ist ein Loch, daumendick, schräg hindurchgebohrt, und der Wind bläst darauf wie auf einer Flöte. Das hat jemand mit Absicht gemacht.'),
('steinkreis', 2, 'Der umgestürzte Stein', 'Unter dem umgestürzten Stein liegt ein zweiter, kleinerer, als Keil. Man hat ihn hingelegt, nicht umgeworfen. Von hier aus sitzt man genau richtig, um die anderen elf zu betrachten.'),
('felsueberhang', 1, 'Die Hand an der Wand', 'Neben den Jägern und Hirschen ist eine Hand, mit rotem Staub umblasen. Du hältst deine davor. Sie passt fast.'),
('felsueberhang', 2, 'Der krumme Hirsch', 'Ganz unten ist noch ein Hirsch, mit fünf Beinen und einem Gesicht wie ein Topf. Daneben derselbe noch einmal, schon besser. Hier hat jemand geübt.'),
('wrack', 1, 'Das Ladebuch', 'In der Kajüte klemmt ein Brett mit eingeritzten Strichen: Salz, Salz, Salz, eine Harfe. Hinter der Harfe steht ein Fragezeichen.'),
('wrack', 2, 'Der Name am Heck', 'Unter dem Schlamm kommt Farbe zum Vorschein. „Geduld“ hieß der Kahn. Er liegt noch immer hier und wartet.'),
('beerenhang', 1, 'Der Bärenkratzer', 'An einer Birke sind tiefe Furchen, höher, als du greifen kannst. Darunter hat jemand mit dem Messer einen Strich gezogen und „Ich auch“ geschrieben.'),
('beerenhang', 2, 'Der vergessene Korb', 'Zwischen den Ranken steckt ein alter Weidenkorb, durch dessen Boden eine Brombeere gewachsen ist. Sie hat ihn einfach behalten.'),
('erlenbruch', 1, 'Der Knüppelweg', 'Unter dem Moos liegen Stämme, quer, einer am anderen. Ein ganzer Weg, der geradewegs ins Wasser führt. Früher muss es hier trockener gewesen sein.'),
('erlenbruch', 2, 'Fremde Ordnung', 'Auf einem Stumpf liegen sieben Schneckenhäuser, der Größe nach. Die Spuren davor sind klein und barfuß. Wer immer es war, hatte es nicht eilig.'),
('pilzlichtung', 1, 'Der Kreis im Kreis', 'Du gehst den Ring ab und zählst deine Schritte: einundvierzig. In der Mitte steht kein einziger Pilz. Dafür liegt da ein Löffel.'),
('pilzlichtung', 2, 'Der Sitzplatz', 'Am Rand ist ein Baumstamm zur Bank behauen. In die Lehne sind zwei Namen geschnitzt, Jorun und Till. Till steht dreimal da, jedes Mal etwas ordentlicher.'),
('ruine_hang', 1, 'Die Herdstelle', 'Die Mauern sind fort, aber der Herd steht noch. In einer Fuge steckt ein Zinnknopf. So etwas versteckt man als Kind und vergisst es.'),
('ruine_hang', 2, 'Die Kerben am Türpfosten', 'Ein Türpfosten ist geblieben, mit Kerben in verschiedener Höhe. Die höchste reicht dir bis ans Kinn. Der Hof ist verlassen, aber die Kinder sind groß geworden.'),
('hohler_baum', 1, 'Platz für zwei', 'Innen ist das Holz dunkel und glatt von vielen Rücken. Jemand hat ein Brett als Bank eingeklemmt. Es ist breit genug für zwei, wenn man sich mag.'),
('hohler_baum', 2, 'Das Fach in der Rinde', 'Hinter einem losen Stück Rinde liegt ein gefalteter Zettel. „Bin schon vorgegangen.“ Keine Unterschrift. Du faltest ihn wieder zusammen und legst ihn zurück.'),
('hochalm', 1, 'Das Brett der Senner', 'In der Hütte hängt ein Brett mit den Namen der Kühe: Liese, Bless, Gräfin, Die Andere. Hinter „Die Andere“ steht: gibt am meisten Milch.'),
('hochalm', 2, 'Der Blick hinunter', 'Hinter der Hütte steht ein Melkschemel, allein, mit dem Rücken zur Wand. Man sieht von dort das halbe Land. Du verstehst sofort, warum er da steht.'),
('hohlweg', 1, 'Die Rinnen im Stein', 'Die Wagenräder haben zwei Rinnen in den Fels geschliffen, tief wie eine Hand. In einer steht Wasser, und darin spiegelt sich ein schmaler Streifen Himmel.'),
('hohlweg', 2, 'Ein höflicher Räuber', 'In die Böschung ist ein Satz geritzt: „Verzeiht wegen gestern. Der Käse war gut.“ Darunter, in anderer Schrift: „Es war mein letzter.“'),
('muehle', 1, 'Die Mehlmaus', 'Auf dem Balken über dem Mahlstein sitzt eine Maus, weiß vom Mehl bis zu den Ohren. Der Müller nennt sie Geselle. Lohn bekommt sie auch.'),
('muehle', 2, 'Die Flutmarken', 'An der Mauer sind Striche, jeder mit einem Namen. Der höchste heißt „Großmutters Hochzeit“. Man sagt, sie haben trotzdem getanzt, oben auf dem Kornboden.'),
('steg', 1, 'Das lose Brett', 'Das dritte Brett von links klappert, wenn man darauf tritt. Darunter hängt an einer Schnur ein Krug im kalten Wasser. Du lässt ihn hängen. Jemand freut sich darauf.'),
('steg', 2, 'Zolltarif', 'Am Geländer hängt ein verwittertes Täfelchen: „Ein Mann ein Ei. Ein Pferd zwei Eier. Ein Huhn darf umsonst.“'),
('adelheidsburg', 1, 'Das Fenster der Herrin', 'Im mittleren Turm gibt es eine Nische mit zwei steinernen Sitzen. Von hier sieht man jeden Weg, der ins Tal führt. Einer der Sitze ist viel stärker abgewetzt als der andere.'),
('adelheidsburg', 2, 'Der Küchengarten', 'Hinter der Mauer wächst Liebstöckel, mannshoch verwildert und immer wieder neu ausgetrieben. Die Burg ist gefallen. Die Suppenwürze hat gehalten.'),
('erzklamm', 1, 'Das Glitzern', 'Im Fels läuft eine Ader, fingerbreit, grau und schimmernd. Daneben steht in Kreide: „Katzensilber. Hab auch geweint.“'),
('erzklamm', 2, 'Das Echo', 'Du rufst deinen Namen. Die Klamm gibt ihn zurück, erst laut, dann leiser, und beim letzten Mal klingt er, als wäre er sich nicht mehr sicher.'),
('alte_mine', 1, 'Die Lampen am Eingang', 'Neben dem vernagelten Stollen hängt ein Brett mit neun Haken. An acht hängen Grubenlampen, blank geputzt. Jemand kommt noch immer her und pflegt sie.'),
('alte_mine', 2, 'Die Nachricht im Balken', 'In den Türbalken ist geritzt: „Alle neun heraus. Die Lampe von Huw liegt noch drin. Er sagt, er holt sie nicht.“'),
('weisser_pass', 1, 'Die Regel der Hütte', 'In der Schutzhütte hängt eine Regel an der Wand: „Nimm Holz. Bring Holz.“ Der Stapel ist höher als du. Hier oben scheint es zu funktionieren.'),
('weisser_pass', 2, 'Das Hüttenbuch', 'Auf dem Sims liegt ein Stück Birkenrinde voller Zeichen von Leuten, die durchkamen. Ein Fisch, ein Rad, ein Herz, ein Huhn. Du setzt dein eigenes dazu.'),
('grenzstein', 1, 'Drei Löcher im Gras', 'Um den Stein sind alte Löcher im Boden, alle genau so groß wie er. Er ist gewandert, mal eine Elle hierhin, mal eine dorthin. Immer nachts, nimmst du an.'),
('grenzstein', 2, 'Die dritte Seite', 'Zwei Seiten tragen Wappen. Auf der Rückseite hat jemand ein drittes eingeritzt: eine Kuh. Sie steht, soweit du sehen kannst, auf beiden Seiten zugleich.'),
('ostkammpass', 1, 'Die Feuerschale', 'Die alte Schale für das Wachtfeuer ist voller Regenspuren und Ruß. Am Rand sind Mühlebretter eingeritzt, drei Stück. So eine Wache ist lang.'),
('ostkammpass', 2, 'Der Steinmann', 'Am höchsten Punkt haben Reisende Steine aufgeschichtet, jeder einen. Ganz oben liegt ein sehr kleiner. Den hat bestimmt jemand auf Schultern dorthin gelegt.'),
('kapelle', 1, 'Die Glocke', 'Du wartest am Ufer, bis du sie hörst. Kein Spuk: Die Strömung drückt den Klöppel, ein Mal, dann lange nichts. Man ertappt sich dabei, den Atem anzuhalten.'),
('kapelle', 2, 'Die Boote am Ufer', 'Am Ufer liegt ein flacher Stein mit eingeritzten Booten, für jede Familie eins, die vor dem Wasser fortzog. Es sind vierzehn. Alle fahren in dieselbe Richtung.')
on conflict (ort, nr) do update set titel = excluded.titel, text = excluded.text;

-- Sich an einem stillen Ort umsehen: je Tag und Ort höchstens ein neuer Fund, nichts verfällt, keine Wirkung auf Lager oder Kampf
create or replace function public.ort_umsehen() returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); l json; o text; f ort_funde; neu boolean := false; jz text; rest int;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  l := spieler_lage(uid); if l->>'zustand' <> 'ort' then return null; end if; o := l->>'ort';
  if not exists (select 1 from ort_funde where ort = o) then return null; end if;
  if not exists (select 1 from fundbuch b where b.player_id = uid and b.ort = o and (b.at at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date) then
    select x.* into f from ort_funde x where x.ort = o and not exists (select 1 from fundbuch b where b.player_id = uid and b.ort = o and b.nr = x.nr) order by x.nr limit 1;
    if f.nr is not null then insert into fundbuch (player_id, ort, nr) values (uid, o, f.nr) on conflict do nothing; neu := true; end if;
  end if;
  if f.nr is null then select x.* into f from ort_funde x join fundbuch b on b.ort = x.ort and b.nr = x.nr where b.player_id = uid and x.ort = o order by b.at desc, b.nr desc limit 1; end if;
  select count(*) into rest from ort_funde x where x.ort = o and not exists (select 1 from fundbuch b where b.player_id = uid and b.ort = o and b.nr = x.nr);
  jz := (case jahreszeit(now()) when 'winter' then array['Deine Schritte knirschen, sonst ist es still.', 'Der Atem steht dir weiß vor dem Mund.', 'Feiner Reif liegt auf allem.']
      when 'fruehling' then array['Es riecht nach nasser Erde und erstem Grün.', 'Irgendwo ruft ein Kuckuck.', 'Von überall tropft und rieselt es.']
      when 'sommer' then array['Die Grillen sind lauter als deine Schritte.', 'Es ist warm, und du hast Zeit.', 'Ein Bussard zieht weite Kreise über dir.']
      else array['Laub raschelt bei jedem Schritt.', 'Nebel hängt in den Senken.', 'Ein Zug Gänse schreit hoch über dir.'] end)[1 + abs(hashtext(o || current_date::text)) % 3];
  return json_build_object('neu', neu, 'titel', f.titel, 'text', f.text, 'stimmung', jz, 'rest', rest, 'gefunden', (select count(*) from fundbuch where player_id = uid), 'gesamt', (select count(*) from ort_funde));
end $f$;
revoke all on function public.ort_umsehen() from public, anon;
grant execute on function public.ort_umsehen() to authenticated;
create or replace function public.fundbuch_liste() returns json language sql stable security definer set search_path to 'public' as $f$
  select json_build_object('gesamt', (select count(*) from ort_funde), 'funde', (select coalesce(json_agg(json_build_object('ort', ort_name(b.ort), 'titel', f.titel, 'text', f.text, 'at', b.at) order by b.at desc), '[]'::json) from fundbuch b join ort_funde f on f.ort = b.ort and f.nr = b.nr where b.player_id = auth.uid()));
$f$;
revoke all on function public.fundbuch_liste() from public, anon;
grant execute on function public.fundbuch_liste() to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.naechster_schritt()'::regprocedure);
  if position($n0$    -- 7b. ein Spaziergang zu einem stillen Ort in der Nähe, an dem man noch nicht war (ab der ersten Geschichte, höchstens einer am Tag)
    if qn >= 1 and not exists (select 1 from fundbuch where player_id = uid and at > now() - interval '12 hours') then
      for x in select w.id, w.name, reise_minuten(heim_ort(uid), w.id) m from welt_orte w where exists (select 1 from ort_funde f where f.ort = w.id) and not exists (select 1 from fundbuch b where b.player_id = uid and b.ort = w.id) order by 3, 1 limit 1 loop
        if x.m <= 60 then s := s || jsonb_build_object('p', 8.3, 'id', 'ausflug' || x.id, 'art', 'ausflug', 'ziel', x.id, 'text', 'Lust auf einen Ausflug? „' || x.name || '“ liegt etwa ' || x.m || ' Minuten von hier. Dort warst du noch nie.', 'knopf', 'Hingehen'); end if;
      end loop;
    end if;
    -- 8. gut aufhören können
$n0$ in d) = 0 then
    if position($o0$    -- 8. gut aufhören können
$o0$ in d) = 0 then raise exception 'Patch naechster_schritt(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    -- 8. gut aufhören können
$o0$, $n0$    -- 7b. ein Spaziergang zu einem stillen Ort in der Nähe, an dem man noch nicht war (ab der ersten Geschichte, höchstens einer am Tag)
    if qn >= 1 and not exists (select 1 from fundbuch where player_id = uid and at > now() - interval '12 hours') then
      for x in select w.id, w.name, reise_minuten(heim_ort(uid), w.id) m from welt_orte w where exists (select 1 from ort_funde f where f.ort = w.id) and not exists (select 1 from fundbuch b where b.player_id = uid and b.ort = w.id) order by 3, 1 limit 1 loop
        if x.m <= 60 then s := s || jsonb_build_object('p', 8.3, 'id', 'ausflug' || x.id, 'art', 'ausflug', 'ziel', x.id, 'text', 'Lust auf einen Ausflug? „' || x.name || '“ liegt etwa ' || x.m || ' Minuten von hier. Dort warst du noch nie.', 'knopf', 'Hingehen'); end if;
      end loop;
    end if;
    -- 8. gut aufhören können
$n0$);
  end if;
  if position($n1$  elsif z = 'ort' then
    s := s || case when exists (select 1 from ort_funde f where f.ort = l->>'ort') then jsonb_build_object('p', 2, 'id', 'ort', 'art', 'ort', 'text', 'Du bist angekommen: ' || coalesce(ort_name(l->>'ort'), 'ein stiller Ort') || '. Sieh dich in Ruhe um.', 'knopf', 'Umsehen') else jsonb_build_object('p', 2, 'id', 'ort', 'art', 'menu', 'ziel', 'quests', 'text', 'Du bist in ' || coalesce(l->>'ort_name', 'der Fremde') || '. Hör dich um, was es hier gibt.', 'knopf', 'Umhören') end$n1$ in d) = 0 then
    if position($o1$  elsif z = 'ort' then
    s := s || jsonb_build_object('p', 2, 'id', 'ort', 'art', 'menu', 'ziel', 'quests', 'text', 'Du bist in ' || coalesce(l->>'ort_name', 'der Fremde') || '. Hör dich um, was es hier gibt.', 'knopf', 'Umhören')$o1$ in d) = 0 then raise exception 'Patch naechster_schritt(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  elsif z = 'ort' then
    s := s || jsonb_build_object('p', 2, 'id', 'ort', 'art', 'menu', 'ziel', 'quests', 'text', 'Du bist in ' || coalesce(l->>'ort_name', 'der Fremde') || '. Hör dich um, was es hier gibt.', 'knopf', 'Umhören')$o1$, $n1$  elsif z = 'ort' then
    s := s || case when exists (select 1 from ort_funde f where f.ort = l->>'ort') then jsonb_build_object('p', 2, 'id', 'ort', 'art', 'ort', 'text', 'Du bist angekommen: ' || coalesce(ort_name(l->>'ort'), 'ein stiller Ort') || '. Sieh dich in Ruhe um.', 'knopf', 'Umsehen') else jsonb_build_object('p', 2, 'id', 'ort', 'art', 'menu', 'ziel', 'quests', 'text', 'Du bist in ' || coalesce(l->>'ort_name', 'der Fremde') || '. Hör dich um, was es hier gibt.', 'knopf', 'Umhören') end$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sonder_info(text)'::regprocedure);
  if position($n0$jsonb := '[]'; tage int;
begin$n0$ in d) = 0 then
    if position($o0$jsonb := '[]';
begin$o0$ in d) = 0 then raise exception 'Patch sonder_info(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$jsonb := '[]';
begin$o0$, $n0$jsonb := '[]'; tage int;
begin$n0$);
  end if;
  if position($n1$  tage := case when o.reich <> 'frei' and o.reich = reich_von(uid) then 3 else 7 end;
  select max(at) into letzt from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - make_interval(days => tage);$n1$ in d) = 0 then
    if position($o1$  select max(at) into letzt from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - interval '7 days';$o1$ in d) = 0 then raise exception 'Patch sonder_info(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  select max(at) into letzt from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - interval '7 days';$o1$, $n1$  tage := case when o.reich <> 'frei' and o.reich = reich_von(uid) then 3 else 7 end;
  select max(at) into letzt from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - make_interval(days => tage);$n1$);
  end if;
  if position($n2$'tage', tage, 'frei_ab', case when letzt is not null then letzt + make_interval(days => tage) end)$n2$ in d) = 0 then
    if position($o2$'frei_ab', case when letzt is not null then letzt + interval '7 days' end)$o2$ in d) = 0 then raise exception 'Patch sonder_info(text): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'frei_ab', case when letzt is not null then letzt + interval '7 days' end)$o2$, $n2$'tage', tage, 'frei_ab', case when letzt is not null then letzt + make_interval(days => tage) end)$n2$);
  end if;
  execute d;
end $p$;

create or replace function public.reich_beugen(p text) returns text language plpgsql immutable set search_path to 'public' as $f$
declare r record; t text := p;
begin
  if t is null then return null; end if;
  for r in select * from (values ('Stämme des Nebelmoors', 'den Stämmen des Nebelmoors', 'die Stämme des Nebelmoors'), ('Salzbund der Küstenstädte', 'dem Salzbund der Küstenstädte', 'den Salzbund der Küstenstädte'),
      ('Grafschaft Rabenfels', 'der Grafschaft Rabenfels', 'die Grafschaft Rabenfels'), ('Königreich Moosherz', 'dem Königreich Moosherz', 'das Königreich Moosherz'), ('Mark Ostmark', 'der Mark Ostmark', 'die Mark Ostmark'),
      ('Bund von Kalkgrube', 'dem Bund von Kalkgrube', 'den Bund von Kalkgrube'), ('Wellige Gesellen', 'den Welligen Gesellen', 'die Welligen Gesellen')) v(n, d, a) loop
    t := regexp_replace(t, '\m([Vv]on|[Mm]it|[Zz]wischen|[Bb]ei) ' || r.n, '\1 ' || r.d, 'g');
    t := regexp_replace(t, '(\m[Zz]wischen [^.,;:–]{3,60} und )' || r.n, '\1' || r.d, 'g');
    t := regexp_replace(t, '\m([Gg]egen|fällt an) ' || r.n, '\1 ' || r.a, 'g');
  end loop;
  t := regexp_replace(t, '\m([Vv])on dem (Salzbund|Königreich|Bund von)', '\1om \2', 'g');
  return regexp_replace(t, '\m([Vv]on|[Mm]it) Wilderer mit', '\1 Wilderern mit', 'g');
end $f$;
create or replace function public.reich_beugen_trg() returns trigger language plpgsql set search_path to 'public' as $f$
begin
  if tg_table_name = 'welt_taten' then new.titel := reich_beugen(new.titel); new.text := reich_beugen(new.text); new.geruecht := reich_beugen(new.geruecht);
  elsif tg_table_name = 'schlachten' then new.grund := reich_beugen(new.grund);
  elsif tg_table_name = 'hinweise' then new.text := reich_beugen(new.text);
  else new.text := reich_beugen(new.text); end if;
  return new;
end $f$;
revoke all on function public.reich_beugen_trg() from public, anon, authenticated;
create or replace trigger reich_beugen_taten before insert on public.welt_taten for each row execute function public.reich_beugen_trg();
create or replace trigger reich_beugen_ereignisse before insert on public.welt_ereignisse for each row execute function public.reich_beugen_trg();
create or replace trigger reich_beugen_schlachten before insert on public.schlachten for each row execute function public.reich_beugen_trg();
create or replace trigger reich_beugen_hinweise before insert on public.hinweise for each row execute function public.reich_beugen_trg();
update public.welt_taten set titel = reich_beugen(titel), text = reich_beugen(text), geruecht = reich_beugen(geruecht) where at > now() - interval '30 days' and (reich_beugen(titel) is distinct from titel or reich_beugen(text) is distinct from text or reich_beugen(geruecht) is distinct from geruecht);
update public.welt_ereignisse set text = reich_beugen(text) where art <> 'schlacht' and bis > now() and reich_beugen(text) is distinct from text;
-- „Doch Erzklamm hungert“ kam auch, wenn man nie erfahren hatte, woher die Räuber stammen
update public.quest_templates set def = jsonb_set(def, '{szenen,ende,text}', to_jsonb('Der Hohlweg ist wieder frei. Am Brunnen heißt es später, die drei seien aus Erzklamm gewesen. Dort ist die Mine eingestürzt, und es gibt kein Brot mehr. Das wird nicht die letzte Geschichte sein.'::text)) where id = 'b_hohlweg';
