-- Nachhall: Briefe und Besuche nach einer Geschichte

create table if not exists public.nachhall_texte (quest_id text not null, ende text not null, art text not null check (art in ('brief', 'besuch')), von text not null, text text not null, primary key (quest_id, ende));
create table if not exists public.nachhall (id bigint generated always as identity primary key, player_id uuid not null references public.profiles(id) on delete cascade, quest_id text not null, ende text not null, art text not null, von text not null, titel text not null, text text not null, npcs bigint[] not null default '{}', faellig_at timestamptz not null, unique (player_id, quest_id, ende));
alter table public.nachhall_texte enable row level security;
alter table public.nachhall enable row level security;
revoke all on public.nachhall_texte, public.nachhall from anon, authenticated;

insert into public.nachhall_texte (quest_id, ende, art, von, text) values
('erstes_feuer', 'ende_topf', 'besuch', '{A}', '{A} stellt dir eine Schale hin, noch heiß. „Aus dem Topf. Gestern hat jemand Bohnen hineingeworfen, vorgestern ein Stück Speck. Ich habe gefragt, wer es war. Alle haben woanders hingeschaut.“ {A} setzt sich neben dich. „Genau so war es daheim auch. Ich dachte, so etwas gibt es nur einmal.“'),
('erstes_feuer', 'ende_brot', 'besuch', '{B}', '{B} hat wieder ein Bündel dabei, größer diesmal. „Ich war heute Früh am Langhaus und wollte an der Schwelle stehen bleiben, aus Gewohnheit. Da hat jemand von drinnen gerufen, ich soll die Tür zumachen, es zieht.“ Ein kurzes Lachen. „Also bin ich hinein. Hier, nimm ein Stück. Heute habe ich genug.“'),
('erstes_feuer', 'ende_lied', 'besuch', '{B}', '„Du bist schuld“, sagt {B} und wird dabei ein bisschen rot. „Seit dem Abend am Feuer summen sie es überall. Beim Holzholen, am Brunnen. Und alle haben den dritten Vers falsch.“ {B} schweigt einen Augenblick. „Ich habe es nicht verbessert. Vielleicht gehört er jetzt so.“'),
('auftakt_moosherz', 'ende_brief', 'brief', 'dem Vogt', '„An die Leute vom neuen Dorf. Euer Siedlerbrief liegt in Moosherz in der Truhe, zwischen einem Mühlenrecht und einem Streit um drei Gänse. Der Schreiber fragte, was das für Leute seien. Ich sagte: Sie haben mich ans Feuer gebeten, bevor sie wussten, was ich will. Das steht nicht im Brief. Ich wollte, dass Ihr es wisst.“'),
('auftakt_moosherz', 'ende_saat', 'brief', 'dem Vogt', '„Ihr schuldet der Krone zwei Säcke Saatgut und einen Stapel Bretter. Man hat mich in Moosherz gefragt, welches Pfand ich dafür habe. Ein Wort, habe ich gesagt. Man hat gelacht. Mein Großvater hat auf so ein Wort hin seinen ersten Hof gebaut, also habe ich mitgelacht und es trotzdem so eingetragen.“'),
('auftakt_moosherz', 'ende_frei', 'besuch', 'Eine Frau aus dem Nachbartal', 'Sie gehört zu der Familie, die am ersten Abend kam. „Die Kinder haben gefragt, wann wir weiterziehen. Das fragen sie immer, sobald sie einen Ort mögen.“ Sie schaut zum Langhaus hinüber. „Ich habe gesagt, diesmal dürfen sie die Schuhe ausziehen.“'),
('auftakt_rabenfels', 'ende_wahr', 'besuch', 'Ein Kind aus dem letzten Karren', 'Das Kind, das auf der Reise so gehustet hat, steht vor dir und hält etwas hinter dem Rücken. „Ich darf wieder raus. Mutter sagt, du hast dem Reiter die Wahrheit gesagt, und deshalb hat er Kräuter geschickt.“ Hinter dem Rücken kommt eine schwarze Feder zum Vorschein. „Die ist von einem Raben. Falls er noch mal kommt, zeig ihm die. Dann weiß er, dass du es bist.“'),
('auftakt_rabenfels', 'ende_luege', 'brief', 'dem Hauptmann', '„Man sagt mir, in Euren Bächen sei noch immer kein Silber. Ich habe zwei Männer nachsehen lassen, sie haben Forellen gefunden. Man sagt mir auch, dass dem Kind nichts fehlt. Das freut mich mehr als Silber. Beim nächsten Mal sagt es mir gleich. Ich habe selbst zwei Töchter.“'),
('auftakt_rabenfels', 'ende_holz', 'brief', 'dem Hauptmann', '„Euer Holz steht jetzt als Dach über der Grenzwache am Hohlweg. In der ersten Nacht darunter hat es gestürmt. Keiner ist nass geworden, und zum ersten Mal seit Langem hat keiner geflucht. Die Männer haben eine Kerbe in den Balken geschnitten, für jedes Dorf, das geholfen hat. Es ist die einzige.“'),
('auftakt_salzbund', 'ende_handel', 'brief', 'der Älteren aus Salzwacht', '„Der Steg steht, und meine Arbeiter sagen, Eure Leute hätten ihnen jeden Mittag etwas Warmes gebracht. Das stand nicht im Vertrag. Ich habe lange überlegt, unter welchem Posten man so etwas einträgt. Mein Gefährte meint, man trägt es gar nicht ein. Man merkt es sich.“'),
('auftakt_salzbund', 'ende_feilsch', 'brief', 'der Älteren aus Salzwacht', '„Ich habe daheim erzählt, dass mir ein Dorf aus ein paar Zelten ein ganzes Fass Salzfisch abgehandelt hat. Meine Schwester wollte es nicht glauben. Jetzt will sie Euch kennenlernen. Ich warne Euch: Sie feilscht besser als ich. Lüftet das Fass, bevor Gäste kommen.“'),
('auftakt_salzbund', 'ende_boot', 'besuch', 'Ein alter Fischer', 'Er geht einmal um das geflickte Boot herum und klopft mit dem Knöchel an die Planken. „Das hat meinem Vetter gehört. Er hat es hier liegen lassen und ist ins Binnenland gezogen, weil er das Wasser nicht mehr sehen konnte.“ Er streicht über das frische Pech. „Ich schreibe ihm, dass es wieder schwimmt. Vielleicht kommt er schauen.“'),
('auftakt_ostmark', 'ende_zuhoeren', 'brief', 'dem alten Winzer', '„Mein Enkel sagt, es gefällt ihm bei Euch. Ich habe nach unserem Abend etwas getan, das ich dreißig Jahre nicht konnte: Ich habe den Becher meines Bruders vom Brett genommen und daraus getrunken. Er hat einen Sprung, der war schon immer da. Ich hatte ihn vergessen. Danke fürs Zuhören.“'),
('auftakt_ostmark', 'ende_toast', 'besuch', 'Der alte Winzer', 'Er hat wieder einen Krug dabei, stellt ihn aber erst einmal ab. „Neulich habt Ihr auf die Markgräfin getrunken. Das war höflich.“ Er schiebt dir einen Becher hin. „Heute trinken wir auf nichts. Wir sitzen nur und schauen die Hügel an. Das ist hierzulande das größere Kompliment.“'),
('auftakt_ostmark', 'ende_reben', 'besuch', 'Der alte Winzer', 'Er geht schweigend die Reihe eurer Setzlinge ab und rückt hier und da einen Pfahl gerade. „Schief“, brummt er. „Alle schief. Meine ersten waren auch schief.“ Am Ende der Reihe bleibt er stehen. „Es sind Ableger vom Stock meiner Frau. Das habe ich neulich nicht gesagt. Jetzt wisst Ihr es.“'),
('auftakt_nebelmoor', 'ende_gast', 'besuch', 'Die junge Frau vom Moorstamm', 'Diesmal ist sie ohne Speer gekommen. „Die Alte hat eure Geschenke auf den Tisch gelegt und lange angesehen. Dann hat sie gefragt, ob ihr wirklich gefragt habt, bevor ihr gestochen habt.“ Sie zieht die Schultern hoch. „Ich habe Ja gesagt. Sie hat gebrummt. Glaub mir, das ist viel.“'),
('auftakt_nebelmoor', 'ende_koenig', 'besuch', 'Die junge Frau vom Moorstamm', 'Sie bleibt am Rand der Zelte stehen und stellt einen leeren Sack ab. „Das ist eurer. Die Gerste haben die Kleinen gegessen, sie war gut.“ Eine Weile sagt keiner etwas. „Die Alte meint, wer einen Sack verliert und nicht mit Fackeln ins Moor kommt, mit dem kann man vielleicht reden. Irgendwann.“'),
('auftakt_nebelmoor', 'ende_feuer', 'besuch', 'Die junge Frau vom Moorstamm', 'Sie setzt sich ans Feuer, als hätte sie nie woanders gesessen. „Ich war bei der Alten. Sie hat gefragt, wo ich gewesen bin. Bei den Gästen, habe ich gesagt.“ Sie hält die Hände in die Wärme. „Vorher hat sie immer gesagt: bei den Fremden. Diesmal hat sie mein Wort genommen.“'),
('g_klamm', 'ende_lutz', 'besuch', 'Lutz vom Gerberhof', 'Er dreht seine Mütze in den Händen. „Die Wäscherin hat mir wieder Brot gebracht. Ich habe ihr dafür den Zaun gerichtet. Da ist die Nachbarin gekommen und hat gefragt, ob ich auch ihren anschaue.“ Er sieht auf seine Hände. „Ich hatte ganz vergessen, dass die auch zu so etwas gut sind.“'),
('g_klamm', 'ende_gnade', 'besuch', 'Lutz vom Gerberhof', '„Ich war dir böse“, sagt Lutz ohne Gruß. „Weil du ihn hast laufen lassen. Drei Nächte lang habe ich mir ausgemalt, was ich mit ihm gemacht hätte.“ Er atmet aus. „In der vierten habe ich geschlafen. Ich wollte nur, dass du es weißt. Mehr habe ich dazu nicht zu sagen.“'),
('g_klamm', 'ende_nacht', 'besuch', 'Lutz vom Gerberhof', 'Lutz lehnt am Torpfosten. „Sie fragen mich jetzt, ob ich die Nachtwache mitmache. Mich.“ Er schüttelt den Kopf. „Früher haben sie das Tor zugemacht, damit ich draußen bleibe. Gestern hat mir einer den Schlüssel gegeben und ist schlafen gegangen. Einfach so.“'),
('g_klamm', 'ende_handel', 'brief', 'Lutz vom Gerberhof', 'Der Zettel ist klein und die Schrift ungelenk. „Ich habe dich an der Klamm erkannt. Ich habe nichts gesagt, weil ich nicht wusste, was. Dein Korn war gut, wir haben alle davon gegessen. Falls die alte Wäscherin noch lebt, sag ihr, dass es mir gut geht. Es stimmt nicht ganz, aber sag es ihr.“'),
('g_klamm', 'ende_gericht', 'besuch', 'Lutz vom Gerberhof', '„Ich war am Steinbruch“, sagt Lutz. „Ich wollte sehen, wie er da steht.“ Er sucht nach Worten. „Er hat Durst gehabt, und ich hatte Wasser dabei. Also habe ich ihm welches gegeben. Ich weiß selbst nicht, warum. Der Rat hat im Hungerwinter keinen gefragt, ob ich Durst habe.“'),
('g_klamm', 'ende_warnung', 'brief', 'jemandem ohne Namen', 'Um den Zettel ist ein Lederband gewickelt, wie man es innen in Helmen findet. „Er war mir immer zu groß. Behaltet ihn. Wir sind weitergezogen, und in der neuen Truppe weiß keiner, woher ich komme. Manchmal ist das gut. Als ich eure Fackeln gesehen habe, war ich froh. L.“'),
('g_klamm', 'ende_freikauf', 'besuch', 'Lutz vom Gerberhof', 'Hinter Lutz liegt ein Bündel Scheite, sauber gespalten. „Fünfzig hast du für mich gegeben. Das hier sind die ersten zehn.“ Er wischt sich die Hände ab. „Ich will es zurückgeben. Nicht weil ich muss. Das ist ja das Schöne daran.“'),
('g_klamm', 'ende_niederlage', 'besuch', 'Eine Händlerin', '„Ihr seid das von der Klamm, oder?“ Sie stellt ihre Kiepe ab. „Ich bin heute durchgekommen. Die Söldner packen, ihnen geht das Essen aus. Einer hat erzählt, da habe sich ihnen jemand in den Weg gestellt.“ Sie grinst. „Er klang nicht so, als hätte er dabei gern gewonnen. Ich dachte, das hört man vielleicht gern.“'),
('g_krankheit', 'ende_wahrheit', 'brief', 'der Kräuterfrau', '„Harm hat die Fässer geliefert, die er mir seit dem Winter schuldet. Er hat sie vor die Tür gerollt und ist rot geworden bis über die Ohren. Eins ist undicht. Ich habe es ihm nicht gesagt. Er soll sich ruhig noch ein paar Tage gut fühlen. Kommt vorbei, wenn Euch einmal der Magen drückt.“'),
('g_krankheit', 'ende_aufschub', 'besuch', 'Harm, der Böttcher', 'Harm ist noch blass, aber er steht. „Die Leute sagen, es war Zufall, dass wir gesund werden.“ Er schaut sich um und spricht leiser. „Ich habe das Mostfass zerschlagen. Heute gehe ich zur Kräuterfrau und bringe ihr, was ich ihr schulde. Am hellen Tag, mitten durchs Dorf. Sollen sie schauen.“'),
('g_krankheit', 'ende_angst', 'besuch', 'Harm, der Böttcher', 'Harm setzt sich, ohne zu fragen. „Meine Kleinste läuft wieder. Und ich kann mich nicht freuen.“ Er dreht einen Fassreifen in den Händen. „Ich weiß, dass es der Most war. Du weißt es auch. Ich habe Bretter zum Waldrand getragen, für eine neue Hütte. Vielleicht sieht sie das Holz, falls sie zurückkommt.“'),
('b_ziege', 'ende', 'besuch', '{A}', '„Flocke lässt grüßen“, sagt {A}. „Sie hat heute das neue Gatter angeschaut, dann mich, dann wieder das Gatter.“ Eine Pause. „Es hat bis zum Mittag gehalten. Sie steht jetzt bei {B} im Garten und frisst den Kohl. Ich finde, das gleicht sich irgendwie aus.“'),
('b_brief', 'ende', 'besuch', '{A}', '{A} dreht einen gefalteten Zettel zwischen den Fingern. „Ich habe noch einmal zur Mühle geschrieben. Diesmal bin ich selbst gegangen. Bis zur Brücke.“ Ein schiefes Lächeln. „{B} stand auf der anderen Seite, auch mit einem Brief in der Hand. Wir haben beide furchtbar gelacht. Mehr erzähle ich nicht.“'),
('b_waage', 'ende_gut', 'besuch', '{A}', '{A} stellt einen kleinen Topf Honig auf den Tisch. „Der Händler war wieder da. Er hat seine Bohnen gewogen, dann noch einmal gewogen und am Ende eine Handvoll draufgelegt. Und dabei hat er die ganze Zeit geschaut, ob du irgendwo stehst.“'),
('b_waage', 'ende_weg', 'besuch', '{A}', '„Weißt du noch, der Händler mit der Waage?“ {A} lehnt sich an die Wand. „Ich habe den Leuten auf dem Weg davon erzählt, und die haben es weitererzählt. Es heißt, er wiegt seine Ware jetzt überall vor aller Augen. Meinen Honig habe ich nicht wieder. Aber ich habe gut geschlafen.“'),
('b_kraeuter', 'ende_gut', 'besuch', '{B}', '„Hör mal“, sagt {B} und atmet einmal tief ein und wieder aus. Kein Husten. „Ich mache das jetzt den ganzen Tag, die anderen können es schon nicht mehr sehen. {A} hat mir gezeigt, wo ihr gesammelt habt. Beim nächsten Mal trage ich den Korb.“'),
('b_kraeuter', 'ende_bauch', 'besuch', '{B}', '{B} hält sich zum Spaß den Bauch. „Schau nicht so. Der Husten ist weg, und die eine Nacht habe ich überlebt.“ Dann ernster: „{A} redet sich ein, es wäre allein {A}s Schuld gewesen. Sag doch bei Gelegenheit etwas Nettes. Auf mich hört da keiner.“'),
('b_fieber', 'ende_gut', 'besuch', 'Das Kind aus der Hütte', 'Das Kind baut sich vor dir auf, die Hände in die Seiten gestemmt. „Ich war krank, und jetzt bin ich wieder gesund, und du hast noch keine einzige Geschichte erzählt.“ Es denkt nach. „Du kannst auch die mit den Blumen erzählen. Die kenne ich zwar, aber ich habe das meiste verschlafen.“'),
('b_fieber', 'ende_knapp', 'besuch', '{A}', '{A} steht eine Weile neben dir, bevor ein Wort kommt. „Es hat heute gestritten, weil es keine Rüben mag. Laut. Mit Türenschlagen.“ {A} lacht und wischt sich dabei über die Augen. „In der Nacht habe ich mir geschworen, mich nie wieder darüber zu ärgern. Bis heute Mittag habe ich es geschafft.“'),
('b_eber', 'ende_geheilt', 'besuch', '{A}', '„Komm, ich muss dir etwas zeigen.“ Am Waldrand hockt sich {A} hin und legt die Hand in einen Abdruck, größer als die Hand selbst. „Er war hier. Bis zum Zaun ist er gekommen, dann hat er umgedreht. Alle vier Läufe gleich tief, er hinkt nicht mehr.“'),
('b_eber', 'ende_erlegt', 'besuch', '{B}', '{B} legt einen Hauer vor dich hin, lang wie ein Messer. „Ich wollte ihn über die Tür hängen. Dann habe ich an die Spitze gedacht, die in ihm steckte.“ {B} schiebt ihn ein Stück näher zu dir. „Er war nicht böse, er hatte Schmerzen. Ich erzähle die Geschichte jetzt anders als am ersten Abend.“'),
('b_t_brot', 'ende_gut', 'besuch', 'Jannik', 'Der Junge hält dir ein Brötchen hin, noch warm. „Das ist bezahlt“, sagt er schnell. „Mit Holz. {A} hat es aufgeschrieben, du kannst nachsehen.“ Er schaut zu, wie du hineinbeißt. „Vater hat gestern bis zum Weidenbaum gehen können. Und zurück!“'),
('b_t_brot', 'ende_mittel', 'besuch', '{A}', '„Mir fehlt schon wieder etwas“, sagt {A}, klingt dabei aber nicht ärgerlich. „Ein Korb, der seit Tagen kaputt hinter dem Haus lag. Heute Früh stand er wieder da, geflickt. Mit Weide vom Bach.“ {A} zuckt mit den Schultern. „Ich habe zwei Brote hineingelegt und ihn wieder hinausgestellt.“'),
('b_t_brot', 'ende_schlecht', 'besuch', '{A}', '{A} hat etwas in ein Tuch gewickelt. „Das lag heute auf meiner Schwelle. Drei Kupferstücke. Für drei Laibe.“ Lange Stille. „Es war keiner zu sehen. Ich habe ein Brot auf den Zaunpfahl am Bach gelegt. Am Mittag war es weg. Vielleicht waren es die Krähen.“'),
('b_t_hund', 'ende_gut', 'besuch', 'Brandt, der Köhler', 'Neben Brandt sitzt der große graue Hund und sieht an dir vorbei, als ginge ihn das alles nichts an. „Er wollte her“, sagt Brandt. „Drei Wegstunden ist er vorausgelaufen.“ Der Hund legt dir langsam den Kopf aufs Knie. Brandt räuspert sich. „Das macht er sonst nur bei meinem Jungen.“'),
('b_t_hund', 'ende_mittel', 'brief', 'Brandt, dem Köhler', '„Mein Sohn schreibt das für mich. Wir haben an der Hütte einen Schlafplatz mehr gebaut, falls Ihr einmal im Wald seid und es dunkel wird. Ich rede nicht gern im Dorf, aber am Meiler geht es besser. Bringt nichts mit. Kohle für das Feuer haben wir genug.“'),
('b_t_hund', 'ende_schlecht', 'besuch', '{A}', '{A} druckst herum. „Es war wohl doch ein Wolf. Der Schäfer drüben hat ihn gesehen.“ Ein langer Blick zum Pferch. „Ich gehe morgen zu Brandt hinaus. Ich weiß noch nicht, was ich sage. Vielleicht kaufe ich erst einmal Kohle. Zwei Säcke. Mehr, als ich brauche.“'),
('b_verlobung', 'ende_fest', 'besuch', '{B}', '„Es ist noch Kuchen da“, sagt {B} und stellt dir ein Stück hin. „{C} hat ihn gebacken, stell dir das vor. Mit einer Laune, als müsste man dafür ins Gefängnis. Aber es ist der beste, den ich je gegessen habe. Sag das bloß nicht weiter, sonst backt {C} nie wieder einen.“'),
('b_verlobung', 'ende_zeit', 'besuch', '{A}', '{A} kommt fast gerannt. „{C} hat uns gegrüßt. Zuerst! Und dann gefragt, ob wir im Haus schon eine Truhe haben. Es stehe da eine herum, seit vielen Jahren, für eine Hochzeit gemacht und nie gebraucht.“ {A} wird leiser. „Wir haben Ja gesagt. Mehr nicht. Es war genau richtig so.“'),
('b_verlobung', 'ende_trotz', 'besuch', '{B}', '„Wir sind glücklich“, sagt {B}, und es stimmt. „Nur eins ist seltsam. Seit der Hochzeit liegt morgens ein Bund Kräuter vor unserer Tür, gegen Zugluft und Kummer, wie die Alten es machen. Und immer schlägt kurz darauf bei {C} eine Tür zu.“'),
('b_verlobung', 'ende_kalt', 'besuch', '{A}', '{A} schaut auf den Boden. „Ich habe dich nie gefragt, wie du {C} umgestimmt hast. Ich glaube, ich will es immer noch nicht wissen.“ Ein Schulterzucken. „Heute stelle ich {C} etwas von unserem Festessen vor die Tür. Wenn es stehen bleibt, stelle ich morgen wieder etwas hin.“'),
('e_fuchs', 'ende_frei', 'besuch', 'Ein Kind vom Feldrand', '„Du!“, ruft es schon von Weitem. „Da ist ein Fuchs, der hinkt ein bisschen, und er sitzt jeden Abend auf dem Stein und schaut zu den Häusern.“ Es macht vor, wie er schaut. „Unsere Hühner lässt er in Ruhe. Vater sagt, das gibt es nicht. Gibt es aber!“'),
('e_fuchs', 'ende_fell', 'besuch', 'Ein Kind vom Feldrand', 'Es hält eine rostige Schlinge weit von sich weg. „Die lag bei uns am Feld. Es sind noch mehr da, ich habe sie alle eingesammelt.“ Es lässt sie in deine Hand fallen. „Du hast doch auch eine mitgenommen. Vater macht daraus Haken für die Töpfe.“')
on conflict (quest_id, ende) do update set art = excluded.art, von = excluded.von, text = excluded.text;

-- Plant zu beendeten Geschichten der letzten 14 Tage je einen Brief oder Besuch. Der allererste kommt am nächsten Tag, danach 1 bis 3 Tage später und nie zwei in 20 Stunden.
create or replace function public.nachhall_planen(p_uid uuid) returns void language plpgsql security definer set search_path to 'public' as $f$
declare r record; ctx jsonb; held text; letzte timestamptz; ab timestamptz;
begin
  select character_name into held from profiles where id = p_uid;
  for r in select * from (select distinct on (q.quest_id, q.szene) q.id, q.quest_id, q.szene, q.updated_at, coalesce(q.rollen, '{}') rollen, qt.titel, t.art, t.von, t.text from quest_runs q join nachhall_texte t on t.quest_id = q.quest_id and t.ende = q.szene join quest_templates qt on qt.id = q.quest_id
             where q.player_id = p_uid and q.status = 'fertig' and q.updated_at > now() - interval '14 days' and not exists (select 1 from nachhall n where n.player_id = p_uid and n.quest_id = q.quest_id and n.ende = q.szene)
             order by q.quest_id, q.szene, q.updated_at desc) z order by z.updated_at loop
    -- fehlt eine Figur, bleibt es still
    continue when exists (select 1 from regexp_matches(r.von || r.text, '\{([A-Z])\}', 'g') m where not (r.rollen ? m[1]));
    select coalesce(jsonb_object_agg(k, v->>'name'), '{}') || jsonb_build_object('held', held) into ctx from jsonb_each(r.rollen) e(k, v);
    select max(faellig_at) into letzte from nachhall where player_id = p_uid;
    ab := case when letzte is null then r.updated_at + interval '16 hours' else greatest(r.updated_at + make_interval(days => 1 + (r.id % 3)::int), letzte + interval '20 hours') end;
    insert into nachhall (player_id, quest_id, ende, art, von, titel, text, npcs, faellig_at)
      values (p_uid, r.quest_id, r.szene, r.art, q_fill(r.von, ctx), r.titel, q_fill(r.text, ctx), coalesce((select array_agg((v->>'id')::bigint) from jsonb_each(r.rollen) e(k, v) where v ? 'id' and position('{' || k || '}' in r.von || r.text) > 0), '{}'), ab)
      on conflict do nothing;
  end loop;
exception when others then perform tick_fehler_merken('nachhall_planen', sqlerrm);
end $f$;
revoke all on function public.nachhall_planen(uuid) from public, anon, authenticated;

-- Was jetzt da ist. Ungelesenes von inzwischen Verstorbenen kommt nicht mehr an.
create or replace function public.nachhall_da(p_uid uuid) returns table (id bigint, art text, von text, titel text, text text, at timestamptz, gelesen boolean) language sql stable security definer set search_path to 'public' as $f$
  select n.id, n.art, n.von, n.titel, n.text, n.faellig_at, g.key is not null from nachhall n left join news_gelesen g on g.player_id = p_uid and g.key = 'b:' || n.id
   where n.player_id = p_uid and n.faellig_at <= now() and (g.key is not null or not exists (select 1 from npcs x where x.id = any(n.npcs) and x.tot_at is not null)) $f$;
revoke all on function public.nachhall_da(uuid) from public, anon, authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.naechster_schritt()'::regprocedure);
  if position($n0$  l := spieler_lage(uid); z := l->>'zustand'; perform nachhall_planen(uid);
$n0$ in d) = 0 then
    if position($o0$  l := spieler_lage(uid); z := l->>'zustand';
$o0$ in d) = 0 then raise exception 'Patch naechster_schritt(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  l := spieler_lage(uid); z := l->>'zustand';
$o0$, $n0$  l := spieler_lage(uid); z := l->>'zustand'; perform nachhall_planen(uid);
$n0$);
  end if;
  if position($n1$    -- Nachhall: jemand aus einer früheren Geschichte meldet sich
    for x in select * from nachhall_da(uid) d where not d.gelesen order by d.at limit 1 loop
      s := s || jsonb_build_object('p', 2.5, 'id', 'nachhall' || x.id, 'art', 'nachhall', 'ziel', x.id, 'text', case when x.art = 'brief' then replace('Ein Brief von ' || x.von, 'von dem ', 'vom ') || ' ist da. Es geht um „' || x.titel || '“.' else x.von || ' möchte dir erzählen, wie es nach „' || x.titel || '“ weiterging.' end,
        'knopf', case when x.art = 'brief' then 'Lesen' else 'Zuhören' end, 'brief', jsonb_build_object('art', x.art, 'von', x.von, 'titel', x.titel, 'text', x.text));
    end loop;
    -- 3. etwas ist fertig geworden
$n1$ in d) = 0 then
    if position($o1$    -- 3. etwas ist fertig geworden
$o1$ in d) = 0 then raise exception 'Patch naechster_schritt(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    -- 3. etwas ist fertig geworden
$o1$, $n1$    -- Nachhall: jemand aus einer früheren Geschichte meldet sich
    for x in select * from nachhall_da(uid) d where not d.gelesen order by d.at limit 1 loop
      s := s || jsonb_build_object('p', 2.5, 'id', 'nachhall' || x.id, 'art', 'nachhall', 'ziel', x.id, 'text', case when x.art = 'brief' then replace('Ein Brief von ' || x.von, 'von dem ', 'vom ') || ' ist da. Es geht um „' || x.titel || '“.' else x.von || ' möchte dir erzählen, wie es nach „' || x.titel || '“ weiterging.' end,
        'knopf', case when x.art = 'brief' then 'Lesen' else 'Zuhören' end, 'brief', jsonb_build_object('art', x.art, 'von', x.von, 'titel', x.titel, 'text', x.text));
    end loop;
    -- 3. etwas ist fertig geworden
$n1$);
  end if;
  if position($n2$|| coalesce(' Gebaut wird gerade: ' || bau.name || '.', '') || coalesce((select ' Und wegen „' || n1.titel || '“ meldet sich bald noch jemand bei dir.' from nachhall n1 where n1.player_id = uid and n1.faellig_at > now() order by n1.faellig_at limit 1), '')$n2$ in d) = 0 then
    if position($o2$|| coalesce(' Gebaut wird gerade: ' || bau.name || '.', '')$o2$ in d) = 0 then raise exception 'Patch naechster_schritt(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$|| coalesce(' Gebaut wird gerade: ' || bau.name || '.', '')$o2$, $n2$|| coalesce(' Gebaut wird gerade: ' || bau.name || '.', '') || coalesce((select ' Und wegen „' || n1.titel || '“ meldet sich bald noch jemand bei dir.' from nachhall n1 where n1.player_id = uid and n1.faellig_at > now() order by n1.faellig_at limit 1), '')$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.news_postfach()'::regprocedure);
  if position($n0$  start := (select start_at from news_leser where player_id = uid); perform nachhall_planen(uid);
$n0$ in d) = 0 then
    if position($o0$  start := (select start_at from news_leser where player_id = uid);
$o0$ in d) = 0 then raise exception 'Patch news_postfach(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  start := (select start_at from news_leser where player_id = uid);
$o0$, $n0$  start := (select start_at from news_leser where player_id = uid); perform nachhall_planen(uid);
$n0$);
  end if;
  if position($n1$      union all
      select 'charakter', 'b:' || d.id, case d.art when 'brief' then replace('Ein Brief von ' || d.von, 'von dem ', 'vom ') else d.von || ' erzählt' end, d.text, d.at, false, null::jsonb from nachhall_da(uid) d
      union all
      select 'dorf', 'v:' || l.id,$n1$ in d) = 0 then
    if position($o1$      union all
      select 'dorf', 'v:' || l.id,$o1$ in d) = 0 then raise exception 'Patch news_postfach(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$      union all
      select 'dorf', 'v:' || l.id,$o1$, $n1$      union all
      select 'charakter', 'b:' || d.id, case d.art when 'brief' then replace('Ein Brief von ' || d.von, 'von dem ', 'vom ') else d.von || ' erzählt' end, d.text, d.at, false, null::jsonb from nachhall_da(uid) d
      union all
      select 'dorf', 'v:' || l.id,$n1$);
  end if;
  if position($n2$(i.kat = 'charakter' and i.key not like 'b:%') or (i.at < start and i.kat not in ('chronik', 'charakter'))$n2$ in d) = 0 then
    if position($o2$i.kat = 'charakter' or (i.at < start and i.kat <> 'chronik')$o2$ in d) = 0 then raise exception 'Patch news_postfach(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$i.kat = 'charakter' or (i.at < start and i.kat <> 'chronik')$o2$, $n2$(i.kat = 'charakter' and i.key not like 'b:%') or (i.at < start and i.kat not in ('chronik', 'charakter'))$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.startregion_waehlen(text)'::regprocedure);
  if position($n0$replace(replace(' liegt im Land von ' || rr.herrscher, 'von Die Alte', 'der Alten'), 'von Der Rat', 'des Rates') || '.$n0$ in d) = 0 then
    if position($o0$' liegt im Land von ' || rr.herrscher || '.$o0$ in d) = 0 then raise exception 'Patch startregion_waehlen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$' liegt im Land von ' || rr.herrscher || '.$o0$, $n0$replace(replace(' liegt im Land von ' || rr.herrscher, 'von Die Alte', 'der Alten'), 'von Der Rat', 'des Rates') || '.$n0$);
  end if;
  execute d;
end $p$;
