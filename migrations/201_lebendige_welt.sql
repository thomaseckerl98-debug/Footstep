-- Lebendige Welt: Geschichten zwischen Orten, Feste der Reiche, ruhiger Takt
-- Geschichten, die sich über Tage zwischen zwei Orten entwickeln. Neue Geschichte: in tools/m201.py ergänzen (Zeilen in welt_geschichten_vorlagen und welt_geschichten_schritte)
create table if not exists public.welt_geschichten_vorlagen (art text primary key, titel text not null, anlass text not null, gewicht numeric not null, jz text[]);
create table if not exists public.welt_geschichten_schritte (art text not null references public.welt_geschichten_vorlagen(art), nr int not null, ab_tage numeric not null, bis_tage numeric not null, ort text not null, ereignis text not null, reise text, richtung text, texte text[] not null, wirkung jsonb not null default '{}', folge jsonb not null default '[]', primary key (art, nr));
create table if not exists public.welt_geschichten (id bigint generated always as identity primary key, art text not null references public.welt_geschichten_vorlagen(art), titel text not null, a text not null references public.welt_orte(id), b text not null references public.welt_orte(id), namen jsonb not null default '{}', schritt int not null default 0, folgt int, naechster timestamptz, verlauf jsonb not null default '[]', start timestamptz not null default now(), ende timestamptz);
create index if not exists welt_geschichten_offen on public.welt_geschichten (naechster) where ende is null;
create index if not exists welt_geschichten_a on public.welt_geschichten (a); create index if not exists welt_geschichten_b on public.welt_geschichten (b); create index if not exists welt_geschichten_art on public.welt_geschichten (art);
-- Was man sich über jedes Reich erzählt, und der Tag, an dem man es auf der Karte sieht
create table if not exists public.reich_feste (reich text primary key references public.welt_reiche(id), hoeren text not null, texte text[], abstand int, zuletzt timestamptz);
alter table public.welt_geschichten_vorlagen enable row level security; alter table public.welt_geschichten_schritte enable row level security; alter table public.welt_geschichten enable row level security; alter table public.reich_feste enable row level security;
revoke all on public.welt_geschichten_vorlagen, public.welt_geschichten_schritte, public.welt_geschichten, public.reich_feste from anon, authenticated;
insert into public.welt_geschichten_vorlagen (art, titel, anlass, gewicht, jz) values
('brand', 'Balken für {A}', 'brand', 9, null),
('fieber', 'Die Heilerin', 'seuche', 9, null),
('zuflucht', 'Ein Dach für alle', 'ueberfall', 8, null),
('korn', 'Korn auf Vertrauen', 'armut', 6, null),
('schnee', 'Eingeschneit', 'schneesturm', 9, null),
('schiff', 'Das fehlende Schiff', 'seesturm', 9, null),
('hochzeit', 'Die guten Nägel', 'nachbarn', 5, null),
('weg', 'Das Loch im Weg', 'handel', 5, null),
('grenzstein', 'Der Stein, der wandert', 'streit', 5, null),
('suppe', 'Die beste Suppe', 'nachbarn', 4, null),
('lehrling', 'Das erste Hufeisen', 'nachbarn', 4, null),
('wolf', 'Augen am Waldrand', 'nachbarn', 7, array['winter']),
('kuh', 'Frau Butter', 'nachbarn', 4, null),
('gaukler', 'Der Bär heißt {M}', 'handel', 4, null),
('honig', 'Nicht kippen', 'insel', 5, null),
('gesandte', 'Sieben Gänge', 'reich_neutral', 4, null),
('fass', 'Ein Fass ohne Brief', 'reich_rival', 4, null),
('besuch', 'Der wichtige Besuch', 'reich_bund', 4, null)
on conflict (art) do update set titel = excluded.titel, anlass = excluded.anlass, gewicht = excluded.gewicht, jz = excluded.jz;
insert into public.welt_geschichten_schritte (art, nr, ab_tage, bis_tage, ort, ereignis, reise, richtung, texte, wirkung, folge) values
('brand', 1, 0, 0, 'b', 'alltag', 'haendler', 'ba', array['In {B} laden sie Balken und Decken auf einen Wagen. In {A} hat es gebrannt, und da fragt keiner lange.'], '{}', '[[2, 1]]'),
('brand', 2, 0.1, 0.4, 'a', 'bau', null, null, array['Die Leute aus {B} sind in {A} angekommen. Bis zum Abend steht das erste Gerüst, und jemand hat sogar an Suppe gedacht.'], '{"a_wl": 5, "a_hs": 1, "bez": ["nachbar", "Hilfe nach dem Brand"]}', '[[3, 1]]'),
('brand', 3, 2, 4, 'b', 'fest', 'haendler', 'ab', array['Aus {A} rollt ein Karren mit Käse nach {B}. Obendrauf liegt ein Schild: „Für die Balken.“'], '{"b_wl": 2}', '[]'),
('fieber', 1, 0, 0, 'b', 'alltag', 'bote', 'ba', array['{W} aus {B} packt ihre Tasche. In {A} geht ein Fieber um, und sie kennt einen Sud aus Weidenrinde.'], '{}', '[[2, 1]]'),
('fieber', 2, 0.3, 0.8, 'a', 'alltag', null, null, array['{W} geht in {A} von Haus zu Haus. Sie lüftet, kocht und schimpft mit jedem, der sich die Hände nicht wäscht.'], '{}', '[[3, 7], [4, 3]]'),
('fieber', 3, 1, 2, 'a', 'fest', 'bote', 'ab', array['Das Fieber in {A} ist vorbei. {W} bekommt zum Abschied so viele Eier, dass sie einen zweiten Korb braucht.'], '{"a_wl": 5, "seuche_ende": true, "bez": ["nachbar", "Die Heilerin"]}', '[]'),
('fieber', 4, 0.7, 1.5, 'a', 'krise', null, null, array['Jetzt liegt {W} selbst mit Fieber in {A}. Das halbe Dorf kocht Suppe für sie, jeder eine andere.'], '{}', '[[3, 1]]'),
('zuflucht', 1, 0, 0, 'a', 'krise', 'pilger', 'ab', array['Nach dem Überfall ziehen drei Familien aus {A} mit Handkarren los. In {B} hat man ihnen Stroh und eine Scheune versprochen.'], '{}', '[[2, 1]]'),
('zuflucht', 2, 0.1, 0.5, 'b', 'alltag', null, null, array['{B} rückt zusammen. In der Scheune schlafen drei Familien aus {A}. Die Kinder haben sich nach einer Stunde gestritten und nach zwei wieder vertragen.'], '{}', '[[3, 6], [4, 4]]'),
('zuflucht', 3, 2, 4, 'a', 'bau', 'pilger', 'ba', array['Die Familien gehen heim nach {A}, und halb {B} geht mit, zum Aufbauen.'], '{"a_wl": 6, "bez": ["nachbar", "Ein Dach in schlechten Tagen"]}', '[]'),
('zuflucht', 4, 2, 4, 'b', 'bau', null, null, array['Eine der Familien aus {A} bleibt in {B}. Am Dorfrand heben sie schon die Grube für ein Haus aus.'], '{"b_wl": 2, "b_hs": 1}', '[]'),
('korn', 1, 0, 0, 'a', 'krise', 'bote', 'ab', array['In {A} werden die Vorräte knapp. {M} geht nach {B} und will fragen, ob man später zahlen darf.'], '{}', '[[2, 1]]'),
('korn', 2, 0.2, 0.6, 'b', 'alltag', null, null, array['In {B} wird einen Abend lang gerechnet und gestritten. Dann sagt eine alte Frau: „Wir standen auch schon so da.“'], '{}', '[[3, 7], [4, 3]]'),
('korn', 3, 0.4, 1, 'b', 'alltag', 'haendler', 'ba', array['Zwei Wagen Korn rollen von {B} nach {A}. Bezahlt wird irgendwann. Darauf gab es einen Handschlag.'], '{"a_wl": 8, "b_wl": -2, "bez": ["handel", "Korn"]}', '[]'),
('korn', 4, 0.4, 1, 'a', 'alltag', null, null, array['{M} kommt ohne Korn heim, aber mit einer Idee: {A} flicht jetzt Körbe, und {B} kauft sie.'], '{"a_wl": 5, "bez": ["handel", "Körbe"]}', '[]'),
('schnee', 1, 0, 0, 'a', 'krise', null, null, array['{A} ist eingeschneit. Man sieht nur noch Rauch und eine Fahnenstange.'], '{}', '[[2, 1]]'),
('schnee', 2, 0.3, 0.6, 'b', 'alltag', 'jaeger', 'ba', array['Aus {B} brechen Leute mit Schaufeln auf. {W} geht vorneweg und singt, damit keiner verloren geht.'], '{}', '[[3, 1]]'),
('schnee', 3, 0.2, 0.6, 'a', 'fest', null, null, array['Der Weg nach {A} ist frei. Die Schaufler aus {B} bleiben zum Essen. Und dann zum zweiten Essen.'], '{"a_wl": 3, "bez": ["nachbar", "Der freigeschaufelte Weg"]}', '[]'),
('schiff', 1, 0, 0, 'b', 'krise', null, null, array['In {B} warten sie auf ein Schiff aus {A}. Seit dem Sturm hat es niemand gesehen.'], '{}', '[[2, 1]]'),
('schiff', 2, 0.4, 0.8, 'b', 'alltag', null, null, array['Fischer aus {B} fahren hinaus und suchen. Am Ufer brennt die ganze Nacht ein Feuer.'], '{}', '[[3, 6], [4, 4]]'),
('schiff', 3, 0.5, 1, 'b', 'fest', null, null, array['Das Schiff aus {A} ist da! Ohne Mast und mit nassen Füßen, aber alle an Bord. In {B} wird bis zum Morgen gefeiert.'], '{"a_wl": 2, "b_wl": 3, "bez": ["handel", "Fracht nach dem Sturm"]}', '[]'),
('schiff', 4, 0.5, 1, 'b', 'trauer', null, null, array['Das Schiff aus {A} liegt zerbrochen auf einer Sandbank. Die Mannschaft lebt. Der Koch hat die Schiffskatze an Land getragen.'], '{"a_wl": -3}', '[[5, 1]]'),
('schiff', 5, 2, 3.5, 'a', 'bau', 'haendler', 'ba', array['In {A} legen sie ein neues Schiff auf Kiel. {B} schickt das Segel dazu.'], '{"a_wl": 4, "bez": ["handel", "Segeltuch"]}', '[]'),
('hochzeit', 1, 0, 0, 'a', 'alltag', 'bote', 'ab', array['{M} aus {A} geht in letzter Zeit auffällig oft nach {B}. Angeblich wegen der guten Nägel.'], '{}', '[[2, 1]]'),
('hochzeit', 2, 1, 2.5, 'b', 'alltag', null, null, array['{W} aus {B} hat {M} gefragt, ob er noch mehr Nägel braucht oder ob er sie endlich heiraten will.'], '{}', '[[3, 7], [4, 3]]'),
('hochzeit', 3, 1.5, 3, 'b', 'fest', 'gaukler', 'ab', array['Hochzeit in {B}! Ganz {A} ist auf dem Weg, dazu zwei Hunde und ein Schwein, das keiner eingeladen hat.'], '{"a_wl": 2, "b_wl": 2, "bez": ["nachbar", "Eine Hochzeit"]}', '[]'),
('hochzeit', 4, 0.5, 1, 'a', 'krise', null, null, array['{M} hat sich Bedenkzeit erbeten. In {B} hält man ihn jetzt für einen Esel. In {A} auch.'], '{}', '[[5, 1]]'),
('hochzeit', 5, 1, 2, 'b', 'fest', 'bote', 'ab', array['{M} stand heute früh mit einem Korb Nägel vor der Tür in {B}. {W} hat gelacht. Es wird geheiratet.'], '{"a_wl": 2, "b_wl": 2, "bez": ["nachbar", "Ein Korb Nägel"]}', '[]'),
('weg', 1, 0, 0, 'b', 'alltag', null, null, array['Der Weg zwischen {A} und {B} hat ein Loch. Gestern ist ein Esel darin verschwunden, jedenfalls bis zu den Ohren.'], '{}', '[[2, 1]]'),
('weg', 2, 0.8, 1.6, 'a', 'krise', null, null, array['{A} und {B} streiten, wer den Weg ausbessert. Einig sind sie sich nur, dass es der andere ist.'], '{}', '[[3, 1]]'),
('weg', 3, 1, 2, 'a', 'bau', 'jaeger', 'ab', array['Jetzt bessern beide aus: {A} von der einen Seite, {B} von der anderen. Jeden Abend wird nachgemessen, wer weiter ist.'], '{}', '[[4, 1]]'),
('weg', 4, 1.5, 3, 'b', 'fest', null, null, array['Der Weg zwischen {A} und {B} ist wieder gut. In der Mitte steht ein Stein mit zwei Namen. Über die Reihenfolge wurde noch einmal gestritten.'], '{"a_wl": 3, "b_wl": 3, "weg": 8}', '[]'),
('grenzstein', 1, 0, 0, 'a', 'krise', null, null, array['Ein Grenzstein zwischen {A} und {B} steht plötzlich zwanzig Schritte weiter. Steine wandern selten von allein.'], '{}', '[[2, 1]]'),
('grenzstein', 2, 1, 2, 'b', 'alltag', 'bote', 'ba', array['Die Schlichterin {W} lässt sich beide Seiten erzählen. Dann lässt sie sich alles noch einmal erzählen, diesmal ohne Geschrei.'], '{}', '[[3, 7], [4, 3]]'),
('grenzstein', 3, 1, 2, 'a', 'frieden', null, null, array['Der Stein steht wieder richtig. {W} hat entschieden: {A} bekommt die Wiese und {B} das Heu davon.'], '{"a_wl": 2, "b_wl": 2, "bez": ["nachbar", "Ein kluger Schiedsspruch"]}', '[]'),
('grenzstein', 4, 1, 2, 'a', 'krise', null, null, array['{A} und {B} reden nicht mehr miteinander. Selbst die Hunde bellen in verschiedene Richtungen.'], '{"bez": ["rivalitaet", "Ein verrückter Grenzstein"]}', '[]'),
('suppe', 1, 0, 0, 'a', 'alltag', null, null, array['{A} behauptet, dort gebe es die beste Suppe weit und breit. {B} hat das gehört.'], '{}', '[[2, 1]]'),
('suppe', 2, 1, 2, 'b', 'alltag', 'pilger', 'ab', array['Heute wird gekocht: {A} gegen {B}. Der Richter heißt {M}, hat seit gestern nichts gegessen und freut sich sehr.'], '{}', '[[3, 1], [4, 1]]'),
('suppe', 3, 0.2, 0.5, 'b', 'fest', null, null, array['{B} gewinnt um einen Löffel. In {A} heißt es, der Löffel sei größer gewesen.'], '{"b_wl": 3, "a_wl": 1}', '[]'),
('suppe', 4, 0.2, 0.5, 'b', 'fest', null, null, array['{A} gewinnt. {B} verlangt das Rezept und bekommt ein falsches.'], '{"a_wl": 3, "b_wl": 1}', '[]'),
('lehrling', 1, 0, 0, 'a', 'alltag', 'bote', 'ab', array['{W} aus {A} zieht los, um in {B} das Schmieden zu lernen. Ihr Vater trägt den Beutel bis zur Wegbiegung. Und dann noch ein Stück.'], '{}', '[[2, 1]]'),
('lehrling', 2, 2, 4, 'b', 'alltag', null, null, array['{W} hat in {B} ihr erstes Hufeisen geschmiedet. Es passt keinem Pferd, hängt aber über der Tür.'], '{}', '[[3, 1]]'),
('lehrling', 3, 2, 4, 'a', 'fest', 'bote', 'ba', array['{W} kommt heim nach {A}, mit eigenem Hammer und eigenem Kopf. Ihr Vater wartet schon an der Wegbiegung.'], '{"a_wl": 4, "bez": ["nachbar", "Eine Lehrzeit"]}', '[]'),
('wolf', 1, 0, 0, 'a', 'krise', null, null, array['Zwischen {A} und {B} zieht ein Wolfsrudel umher. Nachts bleiben die Schafe drin, und die Hirten schlafen dazwischen.'], '{}', '[[2, 1]]'),
('wolf', 2, 0.6, 1.3, 'a', 'alltag', 'jaeger', 'ab', array['{A} und {B} gehen gemeinsam los, mit Töpfen, Deckeln und Fackeln. Man hört sie bis ins nächste Tal.'], '{}', '[[3, 1]]'),
('wolf', 3, 0.4, 1, 'b', 'alltag', null, null, array['Das Rudel ist weitergezogen. Ein junger Wolf sei noch einmal stehen geblieben, sagt {M}, und habe sich das Feuer angesehen.'], '{"a_wl": 2, "b_wl": 2, "bez": ["nachbar", "Eine Nacht mit Fackeln"]}', '[]'),
('kuh', 1, 0, 0, 'a', 'krise', null, null, array['In {A} fehlt eine Kuh. Sie heißt Frau Butter und ist weiß, mit einem Fleck wie ein Stiefel.'], '{}', '[[2, 1]]'),
('kuh', 2, 0.6, 1.4, 'b', 'alltag', null, null, array['In {B} steht seit gestern eine Kuh auf dem Platz. Weiß, mit einem Fleck wie ein Stiefel. Sie will nicht gehen.'], '{}', '[[3, 1]]'),
('kuh', 3, 0.6, 1.4, 'a', 'fest', 'gaukler', 'ba', array['Frau Butter wird mit Musik von {B} nach {A} zurückgebracht. Unterwegs dreht sie zweimal um.'], '{"a_wl": 1, "b_wl": 1, "bez": ["nachbar", "Frau Butter"]}', '[]'),
('gaukler', 1, 0, 0, 'a', 'alltag', 'gaukler', 'ab', array['Die Gaukler packen in {A} zusammen. Ihr Bär ist ein verkleideter Bäcker und heißt {M}.'], '{}', '[[2, 1]]'),
('gaukler', 2, 0.1, 0.4, 'b', 'fest', null, null, array['Die Gaukler spielen in {B}. {M}, der Bär, bekommt den meisten Beifall und alle Wurstreste.'], '{"b_wl": 2}', '[[3, 1]]'),
('gaukler', 3, 1, 2, 'b', 'alltag', null, null, array['Die Gaukler sind weg. In {B} jonglieren jetzt die Kinder mit allem, auch mit Eiern.'], '{}', '[]'),
('honig', 1, 0, 0, 'a', 'alltag', 'haendler', 'ab', array['In {A} beladen sie ein Schiff nach {B}: Zitronen, Mandeln und ein Fass, auf dem „Nicht kippen“ steht.'], '{}', '[[2, 1]]'),
('honig', 2, 0.1, 0.5, 'b', 'fest', null, null, array['Das Schiff aus {A} ist in {B}. Das Fass wurde gekippt. Es war Honig.'], '{"b_wl": 2}', '[[3, 1]]'),
('honig', 3, 1, 2.5, 'b', 'alltag', 'haendler', 'ba', array['{B} schickt Bauholz nach {A} und fragt sehr höflich nach mehr Honig.'], '{"a_wl": 3, "bez": ["handel", "Honig und Zitronen"]}', '[]'),
('gesandte', 1, 0, 0, 'a', 'alltag', 'ritter', 'ab', array['Gesandte verlassen {A} in Richtung {B}. Im Gepäck: Geschenke, ein Brief und ein Übersetzer, den keiner braucht.'], '{}', '[[2, 1]]'),
('gesandte', 2, 0.1, 0.5, 'b', 'alltag', null, null, array['Die Gesandten aus {A} sitzen in {B} am Tisch. Es gibt sieben Gänge, und geredet wird erst beim achten.'], '{}', '[[3, 6], [4, 3], [5, 1]]'),
('gesandte', 3, 0.8, 1.6, 'b', 'abkommen', 'ritter', 'ba', array['{A} und {B} wollen künftig Handel treiben. Das Siegel ist schief, aber es gilt.'], '{"a_wl": 3, "b_wl": 3, "bez": ["handel", "Ein schiefes Siegel"]}', '[]'),
('gesandte', 4, 0.8, 1.6, 'b', 'alltag', 'ritter', 'ba', array['Die Gesandten reisen heim nach {A}. Man hat sich gut unterhalten und nichts beschlossen.'], '{}', '[]'),
('gesandte', 5, 0.8, 1.6, 'b', 'krise', 'ritter', 'ba', array['Beim Abschied in {B} fiel ein Wort zu viel. Die Gesandten aus {A} sind ohne Gruß abgereist.'], '{"reich_streit": "Ein Wort zu viel"}', '[]'),
('fass', 1, 0, 0, 'a', 'alltag', null, null, array['Zwischen {A} und {B} herrscht seit Langem Eiszeit. Heute Nacht saßen Wachen beider Seiten am selben Feuer, weil nur einer Holz dabeihatte.'], '{}', '[[2, 1]]'),
('fass', 2, 1, 2, 'a', 'alltag', 'haendler', 'ab', array['Aus {A} kommt ein Fass nach {B}, ohne Brief. Dort rätselt man: Friedensangebot oder Versehen?'], '{}', '[[3, 3], [4, 7]]'),
('fass', 3, 1, 2, 'b', 'frieden', 'haendler', 'ba', array['{B} hat das Fass geleert und zwei zurückgeschickt. Der alte Streit ruht, bis sich jemand an ihn erinnert.'], '{"a_wl": 2, "b_wl": 2, "reich_friede": true}', '[]'),
('fass', 4, 1, 2, 'b', 'alltag', 'haendler', 'ba', array['{B} schickt das Fass leer zurück, aber mit einem Dank. Freunde ist man nicht. Man grüßt jetzt nur lauter.'], '{}', '[]'),
('besuch', 1, 0, 0, 'b', 'alltag', null, null, array['{B} putzt sich heraus. Bald kommt Besuch aus {A}, und zwar der wichtige.'], '{}', '[[2, 1]]'),
('besuch', 2, 1, 2, 'a', 'alltag', 'ritter', 'ab', array['Ein Zug mit Bannern verlässt {A} in Richtung {B}. Ganz hinten läuft einer, der seine Handschuhe vergessen hat.'], '{}', '[[3, 1]]'),
('besuch', 3, 0.1, 0.4, 'b', 'fest', null, null, array['Festtag in {B}! Die Gäste aus {A} tanzen schlecht und gern.'], '{"a_wl": 2, "b_wl": 3}', '[]')
on conflict (art, nr) do update set ab_tage = excluded.ab_tage, bis_tage = excluded.bis_tage, ort = excluded.ort, ereignis = excluded.ereignis, reise = excluded.reise, richtung = excluded.richtung, texte = excluded.texte, wirkung = excluded.wirkung, folge = excluded.folge;
insert into public.reich_feste (reich, hoeren, texte, abstand, zuletzt) select * from (values
('moosherz', 'In Moosherz läuten sie jeden Abend eine Glocke mehr als nötig, für den, der noch unterwegs ist. Im Kampf rücken sie in einer Reihe vor, Schild an Schild, und keiner geht allein.', array['In Moosherz läuten heute alle Glocken, einmal für jeden, der heimgekommen ist. Es dauert sehr lange.','Glockentag in Moosherz: Der Zug mit den Bannern geht durch alle Gassen, und die Kinder dürfen an die Seile.'], 15, now() - interval '20 days'),
('rabenfels', 'Von Rabenfels aus sieht man nachts Feuer auf den Türmen, eins antwortet dem anderen. Ehe man einen ihrer Schützen sieht, sind die Raben schon aufgeflogen.', array['Auf allen Türmen von Rabenfels brennen heute Nacht Feuer. Keiner greift an. Sie wollen nur sehen, ob noch alle da sind.'], 16, now() - interval '12 days'),
('salzbund', 'Wer in Salzwacht einen Kaufmann fragt, was ein Leben kostet, bekommt einen Preis. Ihre Söldner kämpfen gut, solange der Hauptmann steht. Fällt er, rechnen sie neu.', array['Salzmarkt in Salzwacht: Im Hafen liegen so viele Schiffe, dass man trockenen Fußes von einem Ufer zum anderen kommt.'], 15, now() - interval '9 days'),
('ostmark', 'In der Ostmark trinkt man den ersten Becher schweigend und den zweiten singend. Ihre Reiter kommen im Keil, und wer in der Mitte steht, hat Pech.', array['In der Ostmark wird der erste Becher des neuen Weins getrunken. Ab dem dritten singt ganz Brandenstein.','Lange Tafel in Brandenstein: Sie reicht vom Tor bis zum Brunnen, und am Ende sitzt immer ein Fremder.'], 17, now() - interval '14 days'),
('nebelmoor', 'Im Moor hört man sie erst, wenn sie es wollen. Eine Nacht im Mond spricht dort niemand ein Wort, und trotzdem wissen am Morgen alle alles.', array['Heute Nacht spricht im Nebelmoor niemand ein Wort. Nur die Kähne gleiten durchs Schilf, jeder mit einem Licht am Bug.'], 16, now() - interval '6 days'),
('falbenbund', 'Wer den Falben auf offener Weide davonlaufen sieht, sollte sich nicht freuen. Und wer mit ihnen bis zum Zielstein reitet, und sei es als Letzter, hat dort für immer einen Platz am Feuer.', null::text[], null::int, null::timestamptz),
('deichbund', 'Am Morgensee fragt man nicht, woher einer kommt, sondern ob er schaufeln kann. Wer dort mit Soldaten anrückt, steht am nächsten Morgen in der eigenen Spiegelung.', null::text[], null::int, null::timestamptz),
('kapitaensrat', 'Auf den Sonneninseln stellen sie Lichter aufs Wasser für die, die nicht da sind. Und manchmal kommen im Morgengrauen Boote, sehr leise, von dort, wo niemand hinsieht.', null::text[], null::int, null::timestamptz),
('freibeuter', 'Sie schwören, dass jede zweite ihrer Schatzkarten stimmt. Trau dem freundlichen Händler mit dem Ohrring. Aber zähl danach deine Finger, er zählt seine auch.', null::text[], null::int, null::timestamptz)
) v(reich, hoeren, texte, abstand, zuletzt) where exists (select 1 from public.welt_reiche r where r.id = v.reich) on conflict (reich) do update set hoeren = excluded.hoeren, texte = excluded.texte, abstand = excluded.abstand;
create or replace function public.geschichte_text(p text, f welt_geschichten) returns text language sql stable security definer set search_path to 'public' as $f$
  select replace(replace(replace(replace(p, '{A}', ort_name(f.a)), '{B}', ort_name(f.b)), '{W}', f.namen->>'W'), '{M}', f.namen->>'M') $f$;
-- Zwei passende Orte für einen Anlass. Was in der Nähe aktiver Spieler passiert, kommt öfter dran
create or replace function public.geschichte_paar(p_anlass text, out a text, out b text) returns record language plpgsql stable security definer set search_path to 'public' as $f$
begin
  select q.a, q.b into a, b from (
    with k as (select o.*, coalesce((select min(sqrt(power(o.x - h.x, 2) + power(o.y - h.y, 2))) from profiles p join welt_orte h on h.id = heim_ort(p.id) where coalesce(p.zuletzt_da, p.dorf_gesehen) > now() - interval '10 days'), 1500) nah
        from welt_orte o where o.village_id is null and o.art <> 'sonder'
          and not exists (select 1 from welt_geschichten f where o.id in (f.a, f.b) and (f.ende is null or f.ende > now() - interval '3 days'))
          and not exists (select 1 from schlachten s where s.status <> 'vorbei' and o.id in (s.ort, s.v_ort))),
      sitze as (select r.id rid, k.* from welt_reiche r join k on k.id = r.sitz where r.aufgeloest is null and r.gruender is null and r.id <> 'frei')
    select x.id a, y.id b, x.nah + y.nah nah from k x join k y on x.id <> y.id and p_anlass not like 'reich%'
      where reise_minuten(x.id, y.id) <= case when p_anlass in ('insel', 'seesturm') then 260 else 110 end
        and (p_anlass = 'streit' or (not exists (select 1 from welt_beziehungen w where w.art in ('rivalitaet', 'furcht') and ((w.a = x.id and w.b = y.id) or (w.a = y.id and w.b = x.id)))
              and krieg_zwischen(x.reich, y.reich) is null and not reich_bez(x.reich, y.reich, 'rivalitaet')))
        and case p_anlass
          when 'brand' then exists (select 1 from welt_ereignisse e where e.ort = x.id and e.art = 'brand' and e.von > now() - interval '30 hours')
          when 'seuche' then exists (select 1 from welt_ereignisse e where e.ort = x.id and e.art = 'seuche' and e.bis > now() + interval '20 hours')
          when 'ueberfall' then exists (select 1 from welt_ereignisse e where e.ort = x.id and e.art = 'ueberfall' and e.von > now() - interval '30 hours')
          when 'armut' then x.wohlstand < 46 and y.wohlstand > 58
          when 'schneesturm' then exists (select 1 from welt_wetter w where w.zone = wetter_zone(x.x, x.y) and w.art = 'schneesturm' and w.std between now() - interval '14 hours' and now())
          when 'seesturm' then x.landschaft in ('insel', 'hafen', 'kueste', 'fjord') and y.landschaft in ('insel', 'hafen', 'kueste', 'fjord') and reise_see(x.id, y.id) and exists (select 1 from welt_wetter w where w.zone = 'meer' and w.art = 'sturm' and w.std between now() - interval '20 hours' and now())
          when 'insel' then x.x < 0 and y.x > 0 and reise_see(x.id, y.id)
          when 'handel' then exists (select 1 from welt_beziehungen w where w.art in ('handel', 'nachbar') and ((w.a = x.id and w.b = y.id) or (w.a = y.id and w.b = x.id)))
          when 'streit' then x.reich is distinct from y.reich and krieg_zwischen(x.reich, y.reich) is null
          else not reise_see(x.id, y.id) end
    union all
    select x.id, y.id, 800 from sitze x join sitze y on x.rid <> y.rid and krieg_zwischen(x.rid, y.rid) is null and p_anlass like 'reich%'
      where case p_anlass
        when 'reich_neutral' then not exists (select 1 from reich_beziehungen z where z.aktiv and z.a = least(x.rid, y.rid) and z.b = greatest(x.rid, y.rid))
        when 'reich_rival' then exists (select 1 from reich_beziehungen z where z.aktiv and z.art = 'rivalitaet' and z.a = least(x.rid, y.rid) and z.b = greatest(x.rid, y.rid) and z.grund not in ('alte Feindschaft', 'Erbe des alten Reichs'))
        else reich_bez(x.rid, y.rid, 'buendnis') and not reich_bez(x.rid, y.rid, 'rivalitaet') end) q
   order by (1 + q.nah / 700.0) * -ln(1 - random()) limit 1;
end $f$;
create or replace function public.geschichte_bez(p_a text, p_b text, p_art text, p_grund text) returns void language plpgsql security definer set search_path to 'public' as $f$
declare x welt_beziehungen;
begin
  select * into x from welt_beziehungen w where (w.a = p_a and w.b = p_b) or (w.a = p_b and w.b = p_a) order by (w.art in ('vasall', 'furcht', 'buendnis')) desc, w.id limit 1;
  if x.id is null then insert into welt_beziehungen (a, b, art, grund, staerke, seit) values (p_a, p_b, p_art, p_grund, 2, now()) on conflict do nothing;
  elsif x.art in ('nachbar', 'rivalitaet') or (x.art = 'handel' and p_art = 'handel') then update welt_beziehungen set art = p_art, grund = p_grund, seit = now() where id = x.id and not exists (select 1 from welt_beziehungen w where w.a = x.a and w.b = x.b and w.art = p_art and w.id <> x.id);
  end if;
end $f$;
create or replace function public.geschichte_weiter(p_id bigint) returns text language plpgsql security definer set search_path to 'public' as $f$
#variable_conflict use_variable
declare f welt_geschichten; s welt_geschichten_schritte; txt text; o text; w jsonb; reise_bis timestamptz; vo text; na text; z numeric; e record; n int; ns welt_geschichten_schritte; ra text; rb text;
begin
  select * into f from welt_geschichten where id = p_id and ende is null for update; if f.id is null then return null; end if;
  select * into s from welt_geschichten_schritte x where x.art = f.art and x.nr = coalesce(f.folgt, 1); if s.art is null then update welt_geschichten set ende = now() where id = f.id; return null; end if;
  txt := reich_beugen(geschichte_text(s.texte[1 + floor(random() * cardinality(s.texte))::int], f)); o := case s.ort when 'a' then f.a else f.b end; w := s.wirkung;
  perform welt_ereignis(o, s.ereignis, txt, interval '22 hours', case s.ort when 'a' then f.b else f.a end, 'gesch:' || f.id || ':' || s.nr);
  if s.reise is not null then
    vo := case s.richtung when 'ab' then f.a else f.b end; na := case s.richtung when 'ab' then f.b else f.a end;
    n := least(960, greatest(150, round(reise_minuten(vo, na) * 2.4)))::int; reise_bis := now() + make_interval(mins => n + sturm_warten(vo, na, n));
    insert into welt_reisende (art, name, text, von, nach, ab, bis, anzahl, farbe, reich) select s.reise, f.titel, txt, vo, na, now(), reise_bis, case s.reise when 'bote' then 1 when 'haendler' then 2 else 4 end, (select r.farbe from welt_reiche r where r.id = q.reich), q.reich from welt_orte q where q.id = vo;
  end if;
  update welt_orte set wohlstand = greatest(5, least(98, wohlstand + case when id = f.a then coalesce((w->>'a_wl')::numeric, 0) else coalesce((w->>'b_wl')::numeric, 0) end)),
    haeuser = haeuser + case when id = f.a then coalesce((w->>'a_hs')::int, 0) else coalesce((w->>'b_hs')::int, 0) end where id in (f.a, f.b);
  if w ? 'bez' then perform geschichte_bez(f.a, f.b, w->'bez'->>0, w->'bez'->>1); end if;
  if w ? 'weg' then perform weg_nutzen(f.a, f.b, (w->>'weg')::numeric); end if;
  if w ? 'seuche_ende' then update welt_ereignisse set bis = now() where ort = f.a and art = 'seuche' and bis > now(); end if;
  ra := (select reich from welt_orte where id = f.a); rb := (select reich from welt_orte where id = f.b);
  if w ? 'reich_friede' then
    update reich_beziehungen set aktiv = false, ende = now() where aktiv and art = 'rivalitaet' and a = least(ra, rb) and b = greatest(ra, rb);
    perform geschichte_bez(f.a, f.b, 'nachbar', f.titel);
  elsif w ? 'reich_streit' and (select count(*) from reich_beziehungen r where r.aktiv and r.art = 'rivalitaet' and ra in (r.a, r.b)) < 3 and (select count(*) from reich_beziehungen r where r.aktiv and r.art = 'rivalitaet' and rb in (r.a, r.b)) < 3 and not reich_bez(ra, rb, 'buendnis') and not reich_bez(ra, rb, 'rivalitaet') then
    insert into reich_beziehungen (a, b, art, grund, aktiv, seit) values (least(ra, rb), greatest(ra, rb), 'rivalitaet', w->>'reich_streit', true, now()); perform geschichte_bez(f.a, f.b, 'rivalitaet', w->>'reich_streit');
  end if;
  n := null;
  if jsonb_array_length(s.folge) > 0 then
    z := random() * (select sum((x->>1)::numeric) from jsonb_array_elements(s.folge) x);
    for e in select (x->>0)::int nr, (x->>1)::numeric g from jsonb_array_elements(s.folge) x loop z := z - e.g; if z <= 0 then n := e.nr; exit; end if; end loop;
    n := coalesce(n, (s.folge->0->>0)::int); select * into ns from welt_geschichten_schritte x where x.art = f.art and x.nr = n;
  end if;
  update welt_geschichten set schritt = s.nr, folgt = n, verlauf = verlauf || jsonb_build_object('at', now(), 'text', txt, 'ort', o), ende = case when n is null then now() end,
    naechster = case when n is not null then coalesce(reise_bis, now()) + make_interval(mins => round((ns.ab_tage + random() * (ns.bis_tage - ns.ab_tage)) * 1440)::int) end where id = f.id;
  return txt;
end $f$;
create or replace function public.geschichte_neu() returns bigint language plpgsql security definer set search_path to 'public' as $f$
declare v welt_geschichten_vorlagen; p record; fid bigint; wn text; mn text;
begin
  for v in select t.* from welt_geschichten_vorlagen t where (t.jz is null or jahreszeit() = any(t.jz))
      and not exists (select 1 from welt_geschichten f where f.art = t.art and f.start > now() - case when t.anlass in ('brand', 'seuche', 'ueberfall', 'schneesturm', 'seesturm') then interval '4 days' else interval '12 days' end)
      order by -ln(1 - random()) / t.gewicht loop
    select * into p from geschichte_paar(v.anlass); continue when p.a is null;
    select x into wn from unnest(array['Hanne', 'Rike', 'Jorunn', 'Wiebke', 'Alma', 'Tilda', 'Swantje', 'Gesa', 'Irmel', 'Bruna', 'Fenna', 'Mechthild']) x where not exists (select 1 from npcs n where n.name like x || '%') order by random() limit 1;
    select x into mn from unnest(array['Jost', 'Arne', 'Veit', 'Lorenz', 'Till', 'Hinnerk', 'Klaas', 'Ruprecht', 'Emmerich', 'Oswin', 'Gernot', 'Lutz']) x where not exists (select 1 from npcs n where n.name like x || '%') order by random() limit 1;
    insert into welt_geschichten (art, titel, a, b, namen, naechster) values (v.art, v.titel, p.a, p.b, jsonb_build_object('W', coalesce(wn, 'Fenna'), 'M', coalesce(mn, 'Lutz')), now()) returning id into fid;
    update welt_geschichten f set titel = geschichte_text(f.titel, f) where f.id = fid;
    return fid;
  end loop;
  return null;
end $f$;
-- Der Takt der Welt: höchstens ein Schritt alle fünf Stunden, höchstens drei Geschichten zugleich. Ist gerade etwas Großes passiert, wartet alles andere
create or replace function public.geschichten_tick() returns text language plpgsql security definer set search_path to 'public' as $f$
declare fid bigint; r record; letzter timestamptz; n int;
begin
  -- Ein Fest: nie zwei Reiche kurz nacheinander
  if not exists (select 1 from reich_feste where zuletzt > now() - interval '40 hours') and not exists (select 1 from reich_eigenheit where brauch_at > now() - interval '40 hours') then
    select f.*, w.sitz into r from reich_feste f join welt_reiche w on w.id = f.reich where f.abstand is not null and w.aufgeloest is null and w.sitz is not null and f.zuletzt < now() - make_interval(days => f.abstand) order by f.zuletzt limit 1;
    if r.reich is not null then
      update reich_feste set zuletzt = now() where reich = r.reich; update welt_orte set wohlstand = least(98, wohlstand + 2) where id = r.sitz;
      perform welt_ereignis(r.sitz, 'fest', r.texte[1 + floor(random() * cardinality(r.texte))::int], interval '26 hours', null, 'rfest:' || r.reich || ':' || to_char(now(), 'YYYYMMDD')); return 'fest ' || r.reich;
    end if;
  end if;
  select max((v->>'at')::timestamptz) into letzter from welt_geschichten f, jsonb_array_elements(f.verlauf) v where f.start > now() - interval '40 days';
  if letzter > now() - interval '5 hours' or exists (select 1 from welt_taten t where t.at > now() - interval '2 hours' and t.gross >= 2) then return null; end if;
  select f.id into fid from welt_geschichten f where f.ende is null and f.naechster <= now() order by f.naechster limit 1;
  if fid is not null then return geschichte_weiter(fid); end if;
  select count(*) into n from welt_geschichten where ende is null;
  if n < 3 and not exists (select 1 from welt_geschichten where start > now() - interval '14 hours') then fid := geschichte_neu(); if fid is not null then return geschichte_weiter(fid); end if; end if;
  return null;
exception when others then perform tick_fehler_merken('geschichten_tick', sqlerrm); return null;
end $f$;
-- Die Welt ist größer geworden. Damit nicht auch mehr Meldungen kommen, werden kleine Zufälle je Ort seltener
create or replace function public.welt_ruhe() returns numeric language sql stable security definer set search_path to 'public' as $f$ select least(1, 48.0 / greatest(1, count(*))) from welt_orte where village_id is null and art <> 'sonder' $f$;
revoke all on function public.geschichte_text(text, welt_geschichten), public.geschichte_paar(text), public.geschichte_bez(text, text, text, text), public.geschichte_weiter(bigint), public.geschichte_neu(), public.geschichten_tick(), public.welt_ruhe() from public, anon, authenticated;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_tick()'::regprocedure);
  if position($n0$    if random() < 0.0013 * dt * welt_ruhe() then$n0$ in d) = 0 then
    if position($o0$    if random() < 0.0013 * dt then$o0$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if random() < 0.0013 * dt then$o0$, $n0$    if random() < 0.0013 * dt * welt_ruhe() then$n0$);
  end if;
  if position($n1$random() < 0.0006 * dt * welt_ruhe() * (case$n1$ in d) = 0 then
    if position($o1$random() < 0.0006 * dt * (case$o1$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$random() < 0.0006 * dt * (case$o1$, $n1$random() < 0.0006 * dt * welt_ruhe() * (case$n1$);
  end if;
  if position($n2$    elsif random() < 0.002 * dt * welt_ruhe() then$n2$ in d) = 0 then
    if position($o2$    elsif random() < 0.002 * dt then$o2$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$    elsif random() < 0.002 * dt then$o2$, $n2$    elsif random() < 0.002 * dt * welt_ruhe() then$n2$);
  end if;
  if position($n3$and random() < 0.001 * dt * welt_ruhe() then$n3$ in d) = 0 then
    if position($o3$and random() < 0.001 * dt then$o3$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$and random() < 0.001 * dt then$o3$, $n3$and random() < 0.001 * dt * welt_ruhe() then$n3$);
  end if;
  if position($n4$where art = 'handel' and random() < 0.06 * greatest(0, 1 - (select count(*) from welt_ereignisse zz where zz.art = 'handelszug' and zz.bis > now()) / 14.0) loop$n4$ in d) = 0 then
    if position($o4$where art = 'handel' and random() < 0.06 loop$o4$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 4 fehlt'; end if;
    d := replace(d, $o4$where art = 'handel' and random() < 0.06 loop$o4$, $n4$where art = 'handel' and random() < 0.06 * greatest(0, 1 - (select count(*) from welt_ereignisse zz where zz.art = 'handelszug' and zz.bis > now()) / 14.0) loop$n4$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ki_doerfer_leben()'::regprocedure);
  if position($n0$    if random() < 0.010 * dt * welt_ruhe() then$n0$ in d) = 0 then
    if position($o0$    if random() < 0.010 * dt then$o0$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if random() < 0.010 * dt then$o0$, $n0$    if random() < 0.010 * dt * welt_ruhe() then$n0$);
  end if;
  if position($n1$elsif o.wesen = 'traege' and random() < 0.02 * dt * welt_ruhe() then$n1$ in d) = 0 then
    if position($o1$elsif o.wesen = 'traege' and random() < 0.02 * dt then$o1$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$elsif o.wesen = 'traege' and random() < 0.02 * dt then$o1$, $n1$elsif o.wesen = 'traege' and random() < 0.02 * dt * welt_ruhe() then$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin d := pg_get_functiondef('public.weg_trg_zug()'::regprocedure); if position('new.ziel, 0.25)' in d) = 0 and position('new.ziel, 1.0)' in d) = 0 then raise exception 'weg_trg_zug'; end if; execute replace(d, 'new.ziel, 0.25)', 'new.ziel, 1.0)'); end $p$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'fest_seit', (select greatest((select e.brauch_at from reich_eigenheit e where e.reich = welt_reiche.id), (select f.zuletzt from reich_feste f where f.reich = welt_reiche.id)))$n0$ in d) = 0 then
    if position($o0$'taktik', (select e.taktik from reich_eigenheit e where e.reich = welt_reiche.id), 'brauch', (select e.brauch from reich_eigenheit e where e.reich = welt_reiche.id)$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'taktik', (select e.taktik from reich_eigenheit e where e.reich = welt_reiche.id), 'brauch', (select e.brauch from reich_eigenheit e where e.reich = welt_reiche.id)$o0$, $n0$'fest_seit', (select greatest((select e.brauch_at from reich_eigenheit e where e.reich = welt_reiche.id), (select f.zuletzt from reich_feste f where f.reich = welt_reiche.id)))$n0$);
  end if;
  if position($n1$where art not in ('handelszug', 'bau') and coalesce(ref, '') not like 'gesch:%' order by von desc limit 14) s),
    -- Geschichten zwischen den Orten: was läuft, und was in den letzten Tagen zu Ende ging
    'geschichten', (select coalesce(json_agg(json_build_object('id', f.id, 'titel', f.titel, 'a', f.a, 'b', f.b, 'laeuft', f.ende is null, 'verlauf', f.verlauf) order by f.ende is null desc, coalesce(f.ende, (f.verlauf->-1->>'at')::timestamptz) desc), '[]'::json) from (select * from welt_geschichten where ende is null or ende > now() - interval '4 days' order by ende nulls first limit 7) f),$n1$ in d) = 0 then
    if position($o1$where art not in ('handelszug', 'bau') order by von desc limit 30) s),$o1$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$where art not in ('handelszug', 'bau') order by von desc limit 30) s),$o1$, $n1$where art not in ('handelszug', 'bau') and coalesce(ref, '') not like 'gesch:%' order by von desc limit 14) s),
    -- Geschichten zwischen den Orten: was läuft, und was in den letzten Tagen zu Ende ging
    'geschichten', (select coalesce(json_agg(json_build_object('id', f.id, 'titel', f.titel, 'a', f.a, 'b', f.b, 'laeuft', f.ende is null, 'verlauf', f.verlauf) order by f.ende is null desc, coalesce(f.ende, (f.verlauf->-1->>'at')::timestamptz) desc), '[]'::json) from (select * from welt_geschichten where ende is null or ende > now() - interval '4 days' order by ende nulls first limit 7) f),$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.news_postfach()'::regprocedure);
  if position($n0$      select 'welt', 'f:' || f.id, f.titel, (select string_agg(v->>'text', E'\n\n' order by v->>'at') from jsonb_array_elements(f.verlauf) v), f.ende, false, null from welt_geschichten f where f.ende > now() - interval '21 days'
      union all
      select 'updates', 'u:' || u.id,$n0$ in d) = 0 then
    if position($o0$      select 'updates', 'u:' || u.id,$o0$ in d) = 0 then raise exception 'Patch news_postfach(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      select 'updates', 'u:' || u.id,$o0$, $n0$      select 'welt', 'f:' || f.id, f.titel, (select string_agg(v->>'text', E'\n\n' order by v->>'at') from jsonb_array_elements(f.verlauf) v), f.ende, false, null from welt_geschichten f where f.ende > now() - interval '21 days'
      union all
      select 'updates', 'u:' || u.id,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.naechster_schritt()'::regprocedure);
  if position($n0$  -- Kurz reingeschaut: ein Satz aus der Welt, seit du zuletzt da warst (lieber aus der Nähe)
  if gruss is null and seit < now() - interval '4 hours' then
    select 'Inzwischen: ' || (v->>'text') into gruss from welt_geschichten f, jsonb_array_elements(f.verlauf) v, welt_orte o, welt_orte h
     where (v->>'at')::timestamptz > greatest(seit, now() - interval '3 days') and o.id = v->>'ort' and h.id = heim_ort(uid) order by sqrt(power(o.x - h.x, 2) + power(o.y - h.y, 2)) - extract(epoch from (v->>'at')::timestamptz - seit) / 120 limit 1;
  end if;

  -- 1. etwas Angefangenes
$n0$ in d) = 0 then
    if position($o0$  -- 1. etwas Angefangenes
$o0$ in d) = 0 then raise exception 'Patch naechster_schritt(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- 1. etwas Angefangenes
$o0$, $n0$  -- Kurz reingeschaut: ein Satz aus der Welt, seit du zuletzt da warst (lieber aus der Nähe)
  if gruss is null and seit < now() - interval '4 hours' then
    select 'Inzwischen: ' || (v->>'text') into gruss from welt_geschichten f, jsonb_array_elements(f.verlauf) v, welt_orte o, welt_orte h
     where (v->>'at')::timestamptz > greatest(seit, now() - interval '3 days') and o.id = v->>'ort' and h.id = heim_ort(uid) order by sqrt(power(o.x - h.x, 2) + power(o.y - h.y, 2)) - extract(epoch from (v->>'at')::timestamptz - seit) / 120 limit 1;
  end if;

  -- 1. etwas Angefangenes
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_eigenheit(bigint)'::regprocedure);
  if position($n0$'Im Morgengrauen Segel vor der Küste' || case when gegen then ', aber die Wachen waren schon wach' else ', und niemand hat sie kommen sehen' end$n0$ in d) = 0 then
    if position($o0$'Kapitänsrat: Landung im Morgengrauen' || case when gegen then ' – die Segel wurden früh gesehen' else ' (Kundschafter helfen dagegen)' end$o0$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'Kapitänsrat: Landung im Morgengrauen' || case when gegen then ' – die Segel wurden früh gesehen' else ' (Kundschafter helfen dagegen)' end$o0$, $n0$'Im Morgengrauen Segel vor der Küste' || case when gegen then ', aber die Wachen waren schon wach' else ', und niemand hat sie kommen sehen' end$n0$);
  end if;
  if position($n1$'Matrosen mit Blasen an den Füßen, weit weg vom Meer'$n1$ in d) = 0 then
    if position($o1$'Kapitänsrat: Weit weg von den Schiffen'$o1$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$'Kapitänsrat: Weit weg von den Schiffen'$o1$, $n1$'Matrosen mit Blasen an den Füßen, weit weg vom Meer'$n1$);
  end if;
  if position($n2$'Die Boote müssen erst durch die Brandung' || case when spion then ', aber jemand kannte eine stille Bucht' else ', und oben warten sie schon' end$n2$ in d) = 0 then
    if position($o2$'Kapitänsrat: Die Angreifer müssen erst landen' || case when spion then ' – in einer stillen Bucht' else ' (ein Spion könnte eine Bucht kennen)' end$o2$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'Kapitänsrat: Die Angreifer müssen erst landen' || case when spion then ' – in einer stillen Bucht' else ' (ein Spion könnte eine Bucht kennen)' end$o2$, $n2$'Die Boote müssen erst durch die Brandung' || case when spion then ', aber jemand kannte eine stille Bucht' else ', und oben warten sie schon' end$n2$);
  end if;
  if position($n3$'Auf freiem Feld rennt bei ihnen jeder in eine andere Richtung'$n3$ in d) = 0 then
    if position($o3$'Freibeuter: Auf freiem Feld läuft jeder in eine andere Richtung'$o3$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$'Freibeuter: Auf freiem Feld läuft jeder in eine andere Richtung'$o3$, $n3$'Auf freiem Feld rennt bei ihnen jeder in eine andere Richtung'$n3$);
  end if;
  if position($n4$'Die freundlichen Händler von gestern' || case when gegen then ' hat jemand an den Ohrringen erkannt' else ' ziehen plötzlich Säbel' end$n4$ in d) = 0 then
    if position($o4$'Freibeuter: Falsche Flagge' || case when gegen then ' – durchschaut' else ' (Kundschafter helfen dagegen)' end$o4$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 4 fehlt'; end if;
    d := replace(d, $o4$'Freibeuter: Falsche Flagge' || case when gegen then ' – durchschaut' else ' (Kundschafter helfen dagegen)' end$o4$, $n4$'Die freundlichen Händler von gestern' || case when gegen then ' hat jemand an den Ohrringen erkannt' else ' ziehen plötzlich Säbel' end$n4$);
  end if;
  if position($n5$'Sie verschwinden zwischen den Felsen' || case when gegen then ', aber jemand kennt die Pfade' else ' und tauchen woanders wieder auf' end$n5$ in d) = 0 then
    if position($o5$'Freibeuter: Versteckte Buchten' || case when gegen then ' – gefunden' else ' (Kundschafter helfen dagegen)' end$o5$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 5 fehlt'; end if;
    d := replace(d, $o5$'Freibeuter: Versteckte Buchten' || case when gegen then ' – gefunden' else ' (Kundschafter helfen dagegen)' end$o5$, $n5$'Sie verschwinden zwischen den Felsen' || case when gegen then ', aber jemand kennt die Pfade' else ' und tauchen woanders wieder auf' end$n5$);
  end if;
  if position($n6$'Pferde klettern nicht über Mauern'$n6$ in d) = 0 then
    if position($o6$'Falbenbund: Pferde klettern nicht über Mauern'$o6$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 6 fehlt'; end if;
    d := replace(d, $o6$'Falbenbund: Pferde klettern nicht über Mauern'$o6$, $n6$'Pferde klettern nicht über Mauern'$n6$);
  end if;
  if position($n7$'Ihre Reiter fliehen, und diesmal läuft ihnen keiner hinterher'$n7$ in d) = 0 then
    if position($o7$'Falbenbund: Scheinflucht durchschaut'$o7$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 7 fehlt'; end if;
    d := replace(d, $o7$'Falbenbund: Scheinflucht durchschaut'$o7$, $n7$'Ihre Reiter fliehen, und diesmal läuft ihnen keiner hinterher'$n7$);
  end if;
  if position($n8$'Hinter den Belagerern donnern plötzlich Hufe'$n8$ in d) = 0 then
    if position($o8$'Falbenbund: Reiter im Rücken der Belagerer (Kundschafter helfen dagegen)'$o8$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 8 fehlt'; end if;
    d := replace(d, $o8$'Falbenbund: Reiter im Rücken der Belagerer (Kundschafter helfen dagegen)'$o8$, $n8$'Hinter den Belagerern donnern plötzlich Hufe'$n8$);
  end if;
  if position($n9$'Ihre Reiter fliehen, und alle rennen ihnen hinterher'$n9$ in d) = 0 then
    if position($o9$'Falbenbund: Scheinflucht (Kundschafter helfen dagegen)'$o9$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 9 fehlt'; end if;
    d := replace(d, $o9$'Falbenbund: Scheinflucht (Kundschafter helfen dagegen)'$o9$, $n9$'Ihre Reiter fliehen, und alle rennen ihnen hinterher'$n9$);
  end if;
  if position($n10$'Jemand hat nachts das Eis in den Gräben aufgehackt'$n10$ in d) = 0 then
    if position($o10$'Deichbund: Aufgehacktes Eis in den Gräben'$o10$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 10 fehlt'; end if;
    d := replace(d, $o10$'Deichbund: Aufgehacktes Eis in den Gräben'$o10$, $n10$'Jemand hat nachts das Eis in den Gräben aufgehackt'$n10$);
  end if;
  if position($n11$'Die Wiesen stehen unter Wasser' || case when spion then ', aber nur bis zum Knöchel: Die Schleuse klemmt' else ', bis über die Knie' end$n11$ in d) = 0 then
    if position($o11$'Deichbund: Die Wiesen stehen unter Wasser' || case when spion then ' – aber die Schleuse klemmt' else ' (ein Spion könnte die Schleuse blockieren)' end$o11$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 11 fehlt'; end if;
    d := replace(d, $o11$'Deichbund: Die Wiesen stehen unter Wasser' || case when spion then ' – aber die Schleuse klemmt' else ' (ein Spion könnte die Schleuse blockieren)' end$o11$, $n11$'Die Wiesen stehen unter Wasser' || case when spion then ', aber nur bis zum Knöchel: Die Schleuse klemmt' else ', bis über die Knie' end$n11$);
  end if;
  if position($n12$'Fern vom Deich schauen sie ständig nach Hause'$n12$ in d) = 0 then
    if position($o12$'Deichbund: Fern vom Deich kämpfen sie ungern'$o12$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 12 fehlt'; end if;
    d := replace(d, $o12$'Deichbund: Fern vom Deich kämpfen sie ungern'$o12$, $n12$'Fern vom Deich schauen sie ständig nach Hause'$n12$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_status()'::regprocedure);
  if position($n0$'grund', s.grund, 'gegner', s.gegner,
      -- Gegen wen es geht und bei welchem Wetter: im Kampf sieht man beides
      'gegner_reich', case when sch_seite(s.id, uid) = 'A' then (select o.reich from welt_orte o where o.id = s.v_ort) else (select o.reich from welt_orte o where o.id = s.a_ort) end, 'wetter', (select (wetter_am(wetter_zone(o.x, o.y))).art from welt_orte o where o.id = s.ort),$n0$ in d) = 0 then
    if position($o0$'grund', s.grund, 'gegner', s.gegner,$o0$ in d) = 0 then raise exception 'Patch schlacht_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'grund', s.grund, 'gegner', s.gegner,$o0$, $n0$'grund', s.grund, 'gegner', s.gegner,
      -- Gegen wen es geht und bei welchem Wetter: im Kampf sieht man beides
      'gegner_reich', case when sch_seite(s.id, uid) = 'A' then (select o.reich from welt_orte o where o.id = s.v_ort) else (select o.reich from welt_orte o where o.id = s.a_ort) end, 'wetter', (select (wetter_am(wetter_zone(o.x, o.y))).art from welt_orte o where o.id = s.ort),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.herrscher_info()'::regprocedure);
  if position($n0$'hoeren', (select f.hoeren from reich_feste f where f.reich = r.id)$n0$ in d) = 0 then
    if position($o0$'eigenheit', (select json_build_object('taktik', e.taktik, 'taktik_text', e.taktik_text, 'brauch', e.brauch, 'brauch_text', e.brauch_text) from reich_eigenheit e where e.reich = r.id)$o0$ in d) = 0 then raise exception 'Patch herrscher_info(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'eigenheit', (select json_build_object('taktik', e.taktik, 'taktik_text', e.taktik_text, 'brauch', e.brauch, 'brauch_text', e.brauch_text) from reich_eigenheit e where e.reich = r.id)$o0$, $n0$'hoeren', (select f.hoeren from reich_feste f where f.reich = r.id)$n0$);
  end if;
  execute d;
end $p$;

do $n$ begin
  if not exists (select 1 from cron.job where jobname = 'mossheart-geschichten') then perform cron.schedule('mossheart-geschichten', '27 * * * *', 'select public.geschichten_tick()'); end if;
end $n$;