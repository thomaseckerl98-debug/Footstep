# Erzeugt migrations/201_lebendige_welt.sql: Geschichten zwischen Dörfern und Reichen, Feste, weniger Rauschen, Erzähltes statt Beschriftung
import pathlib, json
from m036 import A, patch, parts as _p
_p.clear()
R = pathlib.Path(__file__).resolve().parent.parent
q = lambda s: 'null' if s is None else "'" + str(s).replace("'", "''") + "'"
# Jede Geschichte: art, titel, anlass, gewicht, jahreszeiten, schritte{nr: (ab_tage, bis_tage, ort, ereignis, reise, [texte], wirkung, folge)}
# Platzhalter: {A} {B} Orte, {W} Frau, {M} Mann. reise: (art, 'ab'|'ba'). folge: [[schritt, gewicht], …]
G = []
def g(art, titel, anlass, gewicht, schritte, jz=None): G.append((art, titel, anlass, gewicht, jz, schritte))
g('brand', 'Balken für {A}', 'brand', 9, {
 1: (0, 0, 'b', 'alltag', ('haendler', 'ba'), ['In {B} laden sie Balken und Decken auf einen Wagen. In {A} hat es gebrannt, und da fragt keiner lange.'], {}, [[2, 1]]),
 2: (.1, .4, 'a', 'bau', None, ['Die Leute aus {B} sind in {A} angekommen. Bis zum Abend steht das erste Gerüst, und jemand hat sogar an Suppe gedacht.'], {'a_wl': 5, 'a_hs': 1, 'bez': ['nachbar', 'Hilfe nach dem Brand']}, [[3, 1]]),
 3: (2, 4, 'b', 'fest', ('haendler', 'ab'), ['Aus {A} rollt ein Karren mit Käse nach {B}. Obendrauf liegt ein Schild: „Für die Balken.“'], {'b_wl': 2}, [])})
g('fieber', 'Die Heilerin', 'seuche', 9, {
 1: (0, 0, 'b', 'alltag', ('bote', 'ba'), ['{W} aus {B} packt ihre Tasche. In {A} geht ein Fieber um, und sie kennt einen Sud aus Weidenrinde.'], {}, [[2, 1]]),
 2: (.3, .8, 'a', 'alltag', None, ['{W} geht in {A} von Haus zu Haus. Sie lüftet, kocht und schimpft mit jedem, der sich die Hände nicht wäscht.'], {}, [[3, 7], [4, 3]]),
 3: (1, 2, 'a', 'fest', ('bote', 'ab'), ['Das Fieber in {A} ist vorbei. {W} bekommt zum Abschied so viele Eier, dass sie einen zweiten Korb braucht.'], {'a_wl': 5, 'seuche_ende': True, 'bez': ['nachbar', 'Die Heilerin']}, []),
 4: (.7, 1.5, 'a', 'krise', None, ['Jetzt liegt {W} selbst mit Fieber in {A}. Das halbe Dorf kocht Suppe für sie, jeder eine andere.'], {}, [[3, 1]])})
g('zuflucht', 'Ein Dach für alle', 'ueberfall', 8, {
 1: (0, 0, 'a', 'krise', ('pilger', 'ab'), ['Nach dem Überfall ziehen drei Familien aus {A} mit Handkarren los. In {B} hat man ihnen Stroh und eine Scheune versprochen.'], {}, [[2, 1]]),
 2: (.1, .5, 'b', 'alltag', None, ['{B} rückt zusammen. In der Scheune schlafen drei Familien aus {A}. Die Kinder haben sich nach einer Stunde gestritten und nach zwei wieder vertragen.'], {}, [[3, 6], [4, 4]]),
 3: (2, 4, 'a', 'bau', ('pilger', 'ba'), ['Die Familien gehen heim nach {A}, und halb {B} geht mit, zum Aufbauen.'], {'a_wl': 6, 'bez': ['nachbar', 'Ein Dach in schlechten Tagen']}, []),
 4: (2, 4, 'b', 'bau', None, ['Eine der Familien aus {A} bleibt in {B}. Am Dorfrand heben sie schon die Grube für ein Haus aus.'], {'b_wl': 2, 'b_hs': 1}, [])})
g('korn', 'Korn auf Vertrauen', 'armut', 6, {
 1: (0, 0, 'a', 'krise', ('bote', 'ab'), ['In {A} werden die Vorräte knapp. {M} geht nach {B} und will fragen, ob man später zahlen darf.'], {}, [[2, 1]]),
 2: (.2, .6, 'b', 'alltag', None, ['In {B} wird einen Abend lang gerechnet und gestritten. Dann sagt eine alte Frau: „Wir standen auch schon so da.“'], {}, [[3, 7], [4, 3]]),
 3: (.4, 1, 'b', 'alltag', ('haendler', 'ba'), ['Zwei Wagen Korn rollen von {B} nach {A}. Bezahlt wird irgendwann. Darauf gab es einen Handschlag.'], {'a_wl': 8, 'b_wl': -2, 'bez': ['handel', 'Korn']}, []),
 4: (.4, 1, 'a', 'alltag', None, ['{M} kommt ohne Korn heim, aber mit einer Idee: {A} flicht jetzt Körbe, und {B} kauft sie.'], {'a_wl': 5, 'bez': ['handel', 'Körbe']}, [])})
g('schnee', 'Eingeschneit', 'schneesturm', 9, {
 1: (0, 0, 'a', 'krise', None, ['{A} ist eingeschneit. Man sieht nur noch Rauch und eine Fahnenstange.'], {}, [[2, 1]]),
 2: (.3, .6, 'b', 'alltag', ('jaeger', 'ba'), ['Aus {B} brechen Leute mit Schaufeln auf. {W} geht vorneweg und singt, damit keiner verloren geht.'], {}, [[3, 1]]),
 3: (.2, .6, 'a', 'fest', None, ['Der Weg nach {A} ist frei. Die Schaufler aus {B} bleiben zum Essen. Und dann zum zweiten Essen.'], {'a_wl': 3, 'bez': ['nachbar', 'Der freigeschaufelte Weg']}, [])})
g('schiff', 'Das fehlende Schiff', 'seesturm', 9, {
 1: (0, 0, 'b', 'krise', None, ['In {B} warten sie auf ein Schiff aus {A}. Seit dem Sturm hat es niemand gesehen.'], {}, [[2, 1]]),
 2: (.4, .8, 'b', 'alltag', None, ['Fischer aus {B} fahren hinaus und suchen. Am Ufer brennt die ganze Nacht ein Feuer.'], {}, [[3, 6], [4, 4]]),
 3: (.5, 1, 'b', 'fest', None, ['Das Schiff aus {A} ist da! Ohne Mast und mit nassen Füßen, aber alle an Bord. In {B} wird bis zum Morgen gefeiert.'], {'a_wl': 2, 'b_wl': 3, 'bez': ['handel', 'Fracht nach dem Sturm']}, []),
 4: (.5, 1, 'b', 'trauer', None, ['Das Schiff aus {A} liegt zerbrochen auf einer Sandbank. Die Mannschaft lebt. Der Koch hat die Schiffskatze an Land getragen.'], {'a_wl': -3}, [[5, 1]]),
 5: (2, 3.5, 'a', 'bau', ('haendler', 'ba'), ['In {A} legen sie ein neues Schiff auf Kiel. {B} schickt das Segel dazu.'], {'a_wl': 4, 'bez': ['handel', 'Segeltuch']}, [])})
g('hochzeit', 'Die guten Nägel', 'nachbarn', 5, {
 1: (0, 0, 'a', 'alltag', ('bote', 'ab'), ['{M} aus {A} geht in letzter Zeit auffällig oft nach {B}. Angeblich wegen der guten Nägel.'], {}, [[2, 1]]),
 2: (1, 2.5, 'b', 'alltag', None, ['{W} aus {B} hat {M} gefragt, ob er noch mehr Nägel braucht oder ob er sie endlich heiraten will.'], {}, [[3, 7], [4, 3]]),
 3: (1.5, 3, 'b', 'fest', ('gaukler', 'ab'), ['Hochzeit in {B}! Ganz {A} ist auf dem Weg, dazu zwei Hunde und ein Schwein, das keiner eingeladen hat.'], {'a_wl': 2, 'b_wl': 2, 'bez': ['nachbar', 'Eine Hochzeit']}, []),
 4: (.5, 1, 'a', 'krise', None, ['{M} hat sich Bedenkzeit erbeten. In {B} hält man ihn jetzt für einen Esel. In {A} auch.'], {}, [[5, 1]]),
 5: (1, 2, 'b', 'fest', ('bote', 'ab'), ['{M} stand heute früh mit einem Korb Nägel vor der Tür in {B}. {W} hat gelacht. Es wird geheiratet.'], {'a_wl': 2, 'b_wl': 2, 'bez': ['nachbar', 'Ein Korb Nägel']}, [])})
g('weg', 'Das Loch im Weg', 'handel', 5, {
 1: (0, 0, 'b', 'alltag', None, ['Der Weg zwischen {A} und {B} hat ein Loch. Gestern ist ein Esel darin verschwunden, jedenfalls bis zu den Ohren.'], {}, [[2, 1]]),
 2: (.8, 1.6, 'a', 'krise', None, ['{A} und {B} streiten, wer den Weg ausbessert. Einig sind sie sich nur, dass es der andere ist.'], {}, [[3, 1]]),
 3: (1, 2, 'a', 'bau', ('jaeger', 'ab'), ['Jetzt bessern beide aus: {A} von der einen Seite, {B} von der anderen. Jeden Abend wird nachgemessen, wer weiter ist.'], {}, [[4, 1]]),
 4: (1.5, 3, 'b', 'fest', None, ['Der Weg zwischen {A} und {B} ist wieder gut. In der Mitte steht ein Stein mit zwei Namen. Über die Reihenfolge wurde noch einmal gestritten.'], {'a_wl': 3, 'b_wl': 3, 'weg': 8}, [])})
g('grenzstein', 'Der Stein, der wandert', 'streit', 5, {
 1: (0, 0, 'a', 'krise', None, ['Ein Grenzstein zwischen {A} und {B} steht plötzlich zwanzig Schritte weiter. Steine wandern selten von allein.'], {}, [[2, 1]]),
 2: (1, 2, 'b', 'alltag', ('bote', 'ba'), ['Die Schlichterin {W} lässt sich beide Seiten erzählen. Dann lässt sie sich alles noch einmal erzählen, diesmal ohne Geschrei.'], {}, [[3, 7], [4, 3]]),
 3: (1, 2, 'a', 'frieden', None, ['Der Stein steht wieder richtig. {W} hat entschieden: {A} bekommt die Wiese und {B} das Heu davon.'], {'a_wl': 2, 'b_wl': 2, 'bez': ['nachbar', 'Ein kluger Schiedsspruch']}, []),
 4: (1, 2, 'a', 'krise', None, ['{A} und {B} reden nicht mehr miteinander. Selbst die Hunde bellen in verschiedene Richtungen.'], {'bez': ['rivalitaet', 'Ein verrückter Grenzstein']}, [])})
g('suppe', 'Die beste Suppe', 'nachbarn', 4, {
 1: (0, 0, 'a', 'alltag', None, ['{A} behauptet, dort gebe es die beste Suppe weit und breit. {B} hat das gehört.'], {}, [[2, 1]]),
 2: (1, 2, 'b', 'alltag', ('pilger', 'ab'), ['Heute wird gekocht: {A} gegen {B}. Der Richter heißt {M}, hat seit gestern nichts gegessen und freut sich sehr.'], {}, [[3, 1], [4, 1]]),
 3: (.2, .5, 'b', 'fest', None, ['{B} gewinnt um einen Löffel. In {A} heißt es, der Löffel sei größer gewesen.'], {'b_wl': 3, 'a_wl': 1}, []),
 4: (.2, .5, 'b', 'fest', None, ['{A} gewinnt. {B} verlangt das Rezept und bekommt ein falsches.'], {'a_wl': 3, 'b_wl': 1}, [])})
g('lehrling', 'Das erste Hufeisen', 'nachbarn', 4, {
 1: (0, 0, 'a', 'alltag', ('bote', 'ab'), ['{W} aus {A} zieht los, um in {B} das Schmieden zu lernen. Ihr Vater trägt den Beutel bis zur Wegbiegung. Und dann noch ein Stück.'], {}, [[2, 1]]),
 2: (2, 4, 'b', 'alltag', None, ['{W} hat in {B} ihr erstes Hufeisen geschmiedet. Es passt keinem Pferd, hängt aber über der Tür.'], {}, [[3, 1]]),
 3: (2, 4, 'a', 'fest', ('bote', 'ba'), ['{W} kommt heim nach {A}, mit eigenem Hammer und eigenem Kopf. Ihr Vater wartet schon an der Wegbiegung.'], {'a_wl': 4, 'bez': ['nachbar', 'Eine Lehrzeit']}, [])})
g('wolf', 'Augen am Waldrand', 'nachbarn', 7, {
 1: (0, 0, 'a', 'krise', None, ['Zwischen {A} und {B} zieht ein Wolfsrudel umher. Nachts bleiben die Schafe drin, und die Hirten schlafen dazwischen.'], {}, [[2, 1]]),
 2: (.6, 1.3, 'a', 'alltag', ('jaeger', 'ab'), ['{A} und {B} gehen gemeinsam los, mit Töpfen, Deckeln und Fackeln. Man hört sie bis ins nächste Tal.'], {}, [[3, 1]]),
 3: (.4, 1, 'b', 'alltag', None, ['Das Rudel ist weitergezogen. Ein junger Wolf sei noch einmal stehen geblieben, sagt {M}, und habe sich das Feuer angesehen.'], {'a_wl': 2, 'b_wl': 2, 'bez': ['nachbar', 'Eine Nacht mit Fackeln']}, [])}, ['winter'])
g('kuh', 'Frau Butter', 'nachbarn', 4, {
 1: (0, 0, 'a', 'krise', None, ['In {A} fehlt eine Kuh. Sie heißt Frau Butter und ist weiß, mit einem Fleck wie ein Stiefel.'], {}, [[2, 1]]),
 2: (.6, 1.4, 'b', 'alltag', None, ['In {B} steht seit gestern eine Kuh auf dem Platz. Weiß, mit einem Fleck wie ein Stiefel. Sie will nicht gehen.'], {}, [[3, 1]]),
 3: (.6, 1.4, 'a', 'fest', ('gaukler', 'ba'), ['Frau Butter wird mit Musik von {B} nach {A} zurückgebracht. Unterwegs dreht sie zweimal um.'], {'a_wl': 1, 'b_wl': 1, 'bez': ['nachbar', 'Frau Butter']}, [])})
g('gaukler', 'Der Bär heißt {M}', 'handel', 4, {
 1: (0, 0, 'a', 'alltag', ('gaukler', 'ab'), ['Die Gaukler packen in {A} zusammen. Ihr Bär ist ein verkleideter Bäcker und heißt {M}.'], {}, [[2, 1]]),
 2: (.1, .4, 'b', 'fest', None, ['Die Gaukler spielen in {B}. {M}, der Bär, bekommt den meisten Beifall und alle Wurstreste.'], {'b_wl': 2}, [[3, 1]]),
 3: (1, 2, 'b', 'alltag', None, ['Die Gaukler sind weg. In {B} jonglieren jetzt die Kinder mit allem, auch mit Eiern.'], {}, [])})
g('honig', 'Nicht kippen', 'insel', 5, {
 1: (0, 0, 'a', 'alltag', ('haendler', 'ab'), ['In {A} beladen sie ein Schiff nach {B}: Zitronen, Mandeln und ein Fass, auf dem „Nicht kippen“ steht.'], {}, [[2, 1]]),
 2: (.1, .5, 'b', 'fest', None, ['Das Schiff aus {A} ist in {B}. Das Fass wurde gekippt. Es war Honig.'], {'b_wl': 2}, [[3, 1]]),
 3: (1, 2.5, 'b', 'alltag', ('haendler', 'ba'), ['{B} schickt Bauholz nach {A} und fragt sehr höflich nach mehr Honig.'], {'a_wl': 3, 'bez': ['handel', 'Honig und Zitronen']}, [])})
g('gesandte', 'Sieben Gänge', 'reich_neutral', 4, {
 1: (0, 0, 'a', 'alltag', ('ritter', 'ab'), ['Gesandte verlassen {A} in Richtung {B}. Im Gepäck: Geschenke, ein Brief und ein Übersetzer, den keiner braucht.'], {}, [[2, 1]]),
 2: (.1, .5, 'b', 'alltag', None, ['Die Gesandten aus {A} sitzen in {B} am Tisch. Es gibt sieben Gänge, und geredet wird erst beim achten.'], {}, [[3, 6], [4, 3], [5, 1]]),
 3: (.8, 1.6, 'b', 'abkommen', ('ritter', 'ba'), ['{A} und {B} wollen künftig Handel treiben. Das Siegel ist schief, aber es gilt.'], {'a_wl': 3, 'b_wl': 3, 'bez': ['handel', 'Ein schiefes Siegel']}, []),
 4: (.8, 1.6, 'b', 'alltag', ('ritter', 'ba'), ['Die Gesandten reisen heim nach {A}. Man hat sich gut unterhalten und nichts beschlossen.'], {}, []),
 5: (.8, 1.6, 'b', 'krise', ('ritter', 'ba'), ['Beim Abschied in {B} fiel ein Wort zu viel. Die Gesandten aus {A} sind ohne Gruß abgereist.'], {'reich_streit': 'Ein Wort zu viel'}, [])})
g('fass', 'Ein Fass ohne Brief', 'reich_rival', 4, {
 1: (0, 0, 'a', 'alltag', None, ['Zwischen {A} und {B} herrscht seit Langem Eiszeit. Heute Nacht saßen Wachen beider Seiten am selben Feuer, weil nur einer Holz dabeihatte.'], {}, [[2, 1]]),
 2: (1, 2, 'a', 'alltag', ('haendler', 'ab'), ['Aus {A} kommt ein Fass nach {B}, ohne Brief. Dort rätselt man: Friedensangebot oder Versehen?'], {}, [[3, 3], [4, 7]]),
 3: (1, 2, 'b', 'frieden', ('haendler', 'ba'), ['{B} hat das Fass geleert und zwei zurückgeschickt. Der alte Streit ruht, bis sich jemand an ihn erinnert.'], {'a_wl': 2, 'b_wl': 2, 'reich_friede': True}, []),
 4: (1, 2, 'b', 'alltag', ('haendler', 'ba'), ['{B} schickt das Fass leer zurück, aber mit einem Dank. Freunde ist man nicht. Man grüßt jetzt nur lauter.'], {}, [])})
g('besuch', 'Der wichtige Besuch', 'reich_bund', 4, {
 1: (0, 0, 'b', 'alltag', None, ['{B} putzt sich heraus. Bald kommt Besuch aus {A}, und zwar der wichtige.'], {}, [[2, 1]]),
 2: (1, 2, 'a', 'alltag', ('ritter', 'ab'), ['Ein Zug mit Bannern verlässt {A} in Richtung {B}. Ganz hinten läuft einer, der seine Handschuhe vergessen hat.'], {}, [[3, 1]]),
 3: (.1, .4, 'b', 'fest', None, ['Festtag in {B}! Die Gäste aus {A} tanzen schlecht und gern.'], {'a_wl': 2, 'b_wl': 3}, [])})

A("""-- Geschichten, die sich über Tage zwischen zwei Orten entwickeln. Neue Geschichte: in tools/m201.py ergänzen (Zeilen in welt_geschichten_vorlagen und welt_geschichten_schritte)
create table if not exists public.welt_geschichten_vorlagen (art text primary key, titel text not null, anlass text not null, gewicht numeric not null, jz text[]);
create table if not exists public.welt_geschichten_schritte (art text not null references public.welt_geschichten_vorlagen(art), nr int not null, ab_tage numeric not null, bis_tage numeric not null, ort text not null, ereignis text not null, reise text, richtung text, texte text[] not null, wirkung jsonb not null default '{}', folge jsonb not null default '[]', primary key (art, nr));
create table if not exists public.welt_geschichten (id bigint generated always as identity primary key, art text not null references public.welt_geschichten_vorlagen(art), titel text not null, a text not null references public.welt_orte(id), b text not null references public.welt_orte(id), namen jsonb not null default '{}', schritt int not null default 0, folgt int, naechster timestamptz, verlauf jsonb not null default '[]', start timestamptz not null default now(), ende timestamptz);
create index if not exists welt_geschichten_offen on public.welt_geschichten (naechster) where ende is null;
create index if not exists welt_geschichten_a on public.welt_geschichten (a); create index if not exists welt_geschichten_b on public.welt_geschichten (b); create index if not exists welt_geschichten_art on public.welt_geschichten (art);
-- Was man sich über jedes Reich erzählt, und der Tag, an dem man es auf der Karte sieht
create table if not exists public.reich_feste (reich text primary key references public.welt_reiche(id), hoeren text not null, texte text[], abstand int, zuletzt timestamptz);
alter table public.welt_geschichten_vorlagen enable row level security; alter table public.welt_geschichten_schritte enable row level security; alter table public.welt_geschichten enable row level security; alter table public.reich_feste enable row level security;
revoke all on public.welt_geschichten_vorlagen, public.welt_geschichten_schritte, public.welt_geschichten, public.reich_feste from anon, authenticated;""")
A('insert into public.welt_geschichten_vorlagen (art, titel, anlass, gewicht, jz) values\n' + ',\n'.join(f"({q(a)}, {q(t)}, {q(an)}, {ge}, {'null' if not jz else 'array[' + ','.join(map(q, jz)) + ']'})" for a, t, an, ge, jz, _ in G) + '\non conflict (art) do update set titel = excluded.titel, anlass = excluded.anlass, gewicht = excluded.gewicht, jz = excluded.jz;')
A('insert into public.welt_geschichten_schritte (art, nr, ab_tage, bis_tage, ort, ereignis, reise, richtung, texte, wirkung, folge) values\n' + ',\n'.join(
  f"({q(a)}, {n}, {s[0]}, {s[1]}, {q(s[2])}, {q(s[3])}, {q(s[4][0] if s[4] else None)}, {q(s[4][1] if s[4] else None)}, array[{','.join(map(q, s[5]))}], {q(json.dumps(s[6], ensure_ascii=False))}, {q(json.dumps(s[7]))})" for a, _, _, _, _, ss in G for n, s in ss.items())
  + '\non conflict (art, nr) do update set ab_tage = excluded.ab_tage, bis_tage = excluded.bis_tage, ort = excluded.ort, ereignis = excluded.ereignis, reise = excluded.reise, richtung = excluded.richtung, texte = excluded.texte, wirkung = excluded.wirkung, folge = excluded.folge;')
FEST = [
 ('moosherz', 'In Moosherz läuten sie jeden Abend eine Glocke mehr als nötig, für den, der noch unterwegs ist. Im Kampf rücken sie in einer Reihe vor, Schild an Schild, und keiner geht allein.', ['In Moosherz läuten heute alle Glocken, einmal für jeden, der heimgekommen ist. Es dauert sehr lange.', 'Glockentag in Moosherz: Der Zug mit den Bannern geht durch alle Gassen, und die Kinder dürfen an die Seile.'], 15, 20),
 ('rabenfels', 'Von Rabenfels aus sieht man nachts Feuer auf den Türmen, eins antwortet dem anderen. Ehe man einen ihrer Schützen sieht, sind die Raben schon aufgeflogen.', ['Auf allen Türmen von Rabenfels brennen heute Nacht Feuer. Keiner greift an. Sie wollen nur sehen, ob noch alle da sind.'], 16, 12),
 ('salzbund', 'Wer in Salzwacht einen Kaufmann fragt, was ein Leben kostet, bekommt einen Preis. Ihre Söldner kämpfen gut, solange der Hauptmann steht. Fällt er, rechnen sie neu.', ['Salzmarkt in Salzwacht: Im Hafen liegen so viele Schiffe, dass man trockenen Fußes von einem Ufer zum anderen kommt.'], 15, 9),
 ('ostmark', 'In der Ostmark trinkt man den ersten Becher schweigend und den zweiten singend. Ihre Reiter kommen im Keil, und wer in der Mitte steht, hat Pech.', ['In der Ostmark wird der erste Becher des neuen Weins getrunken. Ab dem dritten singt ganz Brandenstein.', 'Lange Tafel in Brandenstein: Sie reicht vom Tor bis zum Brunnen, und am Ende sitzt immer ein Fremder.'], 17, 14),
 ('nebelmoor', 'Im Moor hört man sie erst, wenn sie es wollen. Eine Nacht im Mond spricht dort niemand ein Wort, und trotzdem wissen am Morgen alle alles.', ['Heute Nacht spricht im Nebelmoor niemand ein Wort. Nur die Kähne gleiten durchs Schilf, jeder mit einem Licht am Bug.'], 16, 6),
 ('falbenbund', 'Wer den Falben auf offener Weide davonlaufen sieht, sollte sich nicht freuen. Und wer mit ihnen bis zum Zielstein reitet, und sei es als Letzter, hat dort für immer einen Platz am Feuer.', None, None, None),
 ('deichbund', 'Am Morgensee fragt man nicht, woher einer kommt, sondern ob er schaufeln kann. Wer dort mit Soldaten anrückt, steht am nächsten Morgen in der eigenen Spiegelung.', None, None, None),
 ('kapitaensrat', 'Auf den Sonneninseln stellen sie Lichter aufs Wasser für die, die nicht da sind. Und manchmal kommen im Morgengrauen Boote, sehr leise, von dort, wo niemand hinsieht.', None, None, None),
 ('freibeuter', 'Sie schwören, dass jede zweite ihrer Schatzkarten stimmt. Trau dem freundlichen Händler mit dem Ohrring. Aber zähl danach deine Finger, er zählt seine auch.', None, None, None)]
A('insert into public.reich_feste (reich, hoeren, texte, abstand, zuletzt) select * from (values\n' + ',\n'.join(f"({q(r)}, {q(h)}, {'null::text[]' if not t else 'array[' + ','.join(map(q, t)) + ']'}, {a or 'null::int'}, {'null::timestamptz' if z is None else f'now() - interval {q(str(z) + " days")}'})" for r, h, t, a, z in FEST) + '\n) v(reich, hoeren, texte, abstand, zuletzt) where exists (select 1 from public.welt_reiche r where r.id = v.reich) on conflict (reich) do update set hoeren = excluded.hoeren, texte = excluded.texte, abstand = excluded.abstand;')
A("""create or replace function public.geschichte_text(p text, f welt_geschichten) returns text language sql stable security definer set search_path to 'public' as $f$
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
revoke all on function public.geschichte_text(text, welt_geschichten), public.geschichte_paar(text), public.geschichte_bez(text, text, text, text), public.geschichte_weiter(bigint), public.geschichte_neu(), public.geschichten_tick(), public.welt_ruhe() from public, anon, authenticated;""")
patch('welt_tick()', [
 ("    if random() < 0.0013 * dt then", "    if random() < 0.0013 * dt * welt_ruhe() then"), ("random() < 0.0006 * dt * (case", "random() < 0.0006 * dt * welt_ruhe() * (case"),
 ("    elsif random() < 0.002 * dt then", "    elsif random() < 0.002 * dt * welt_ruhe() then"), ("and random() < 0.001 * dt then", "and random() < 0.001 * dt * welt_ruhe() then"),
 ("where art = 'handel' and random() < 0.06 loop", "where art = 'handel' and random() < 0.06 * greatest(0, 1 - (select count(*) from welt_ereignisse zz where zz.art = 'handelszug' and zz.bis > now()) / 14.0) loop")])
patch('ki_doerfer_leben()', [("    if random() < 0.010 * dt then", "    if random() < 0.010 * dt * welt_ruhe() then"), ("elsif o.wesen = 'traege' and random() < 0.02 * dt then", "elsif o.wesen = 'traege' and random() < 0.02 * dt * welt_ruhe() then")])
# weniger Züge, dafür zählt jeder mehr: die Straßen wachsen und vergehen wie bisher
A("do $p$ declare d text; begin d := pg_get_functiondef('public.weg_trg_zug()'::regprocedure); if position('new.ziel, 0.25)' in d) = 0 and position('new.ziel, 1.0)' in d) = 0 then raise exception 'weg_trg_zug'; end if; execute replace(d, 'new.ziel, 0.25)', 'new.ziel, 1.0)'); end $p$;")
patch('welt_karte()', [
 ("'taktik', (select e.taktik from reich_eigenheit e where e.reich = welt_reiche.id), 'brauch', (select e.brauch from reich_eigenheit e where e.reich = welt_reiche.id)", "'fest_seit', (select greatest((select e.brauch_at from reich_eigenheit e where e.reich = welt_reiche.id), (select f.zuletzt from reich_feste f where f.reich = welt_reiche.id)))"),
 ("where art not in ('handelszug', 'bau') order by von desc limit 30) s),", """where art not in ('handelszug', 'bau') and coalesce(ref, '') not like 'gesch:%' order by von desc limit 14) s),
    -- Geschichten zwischen den Orten: was läuft, und was in den letzten Tagen zu Ende ging
    'geschichten', (select coalesce(json_agg(json_build_object('id', f.id, 'titel', f.titel, 'a', f.a, 'b', f.b, 'laeuft', f.ende is null, 'verlauf', f.verlauf) order by f.ende is null desc, coalesce(f.ende, (f.verlauf->-1->>'at')::timestamptz) desc), '[]'::json) from (select * from welt_geschichten where ende is null or ende > now() - interval '4 days' order by ende nulls first limit 7) f),""")])
patch('news_postfach()', [("      select 'updates', 'u:' || u.id,", "      select 'welt', 'f:' || f.id, f.titel, (select string_agg(v->>'text', E'\\n\\n' order by v->>'at') from jsonb_array_elements(f.verlauf) v), f.ende, false, null from welt_geschichten f where f.ende > now() - interval '21 days'\n      union all\n      select 'updates', 'u:' || u.id,")])
patch('naechster_schritt()', [("  -- 1. etwas Angefangenes\n", """  -- Kurz reingeschaut: ein Satz aus der Welt, seit du zuletzt da warst (lieber aus der Nähe)
  if gruss is null and seit < now() - interval '4 hours' then
    select 'Inzwischen: ' || (v->>'text') into gruss from welt_geschichten f, jsonb_array_elements(f.verlauf) v, welt_orte o, welt_orte h
     where (v->>'at')::timestamptz > greatest(seit, now() - interval '3 days') and o.id = v->>'ort' and h.id = heim_ort(uid) order by sqrt(power(o.x - h.x, 2) + power(o.y - h.y, 2)) - extract(epoch from (v->>'at')::timestamptz - seit) / 120 limit 1;
  end if;

  -- 1. etwas Angefangenes
""")])
patch('sch_eigenheit(bigint)', [
 ("'Kapitänsrat: Landung im Morgengrauen' || case when gegen then ' – die Segel wurden früh gesehen' else ' (Kundschafter helfen dagegen)' end", "'Im Morgengrauen Segel vor der Küste' || case when gegen then ', aber die Wachen waren schon wach' else ', und niemand hat sie kommen sehen' end"),
 ("'Kapitänsrat: Weit weg von den Schiffen'", "'Matrosen mit Blasen an den Füßen, weit weg vom Meer'"),
 ("'Kapitänsrat: Die Angreifer müssen erst landen' || case when spion then ' – in einer stillen Bucht' else ' (ein Spion könnte eine Bucht kennen)' end", "'Die Boote müssen erst durch die Brandung' || case when spion then ', aber jemand kannte eine stille Bucht' else ', und oben warten sie schon' end"),
 ("'Freibeuter: Auf freiem Feld läuft jeder in eine andere Richtung'", "'Auf freiem Feld rennt bei ihnen jeder in eine andere Richtung'"),
 ("'Freibeuter: Falsche Flagge' || case when gegen then ' – durchschaut' else ' (Kundschafter helfen dagegen)' end", "'Die freundlichen Händler von gestern' || case when gegen then ' hat jemand an den Ohrringen erkannt' else ' ziehen plötzlich Säbel' end"),
 ("'Freibeuter: Versteckte Buchten' || case when gegen then ' – gefunden' else ' (Kundschafter helfen dagegen)' end", "'Sie verschwinden zwischen den Felsen' || case when gegen then ', aber jemand kennt die Pfade' else ' und tauchen woanders wieder auf' end"),
 ("'Falbenbund: Pferde klettern nicht über Mauern'", "'Pferde klettern nicht über Mauern'"), ("'Falbenbund: Scheinflucht durchschaut'", "'Ihre Reiter fliehen, und diesmal läuft ihnen keiner hinterher'"),
 ("'Falbenbund: Reiter im Rücken der Belagerer (Kundschafter helfen dagegen)'", "'Hinter den Belagerern donnern plötzlich Hufe'"), ("'Falbenbund: Scheinflucht (Kundschafter helfen dagegen)'", "'Ihre Reiter fliehen, und alle rennen ihnen hinterher'"),
 ("'Deichbund: Aufgehacktes Eis in den Gräben'", "'Jemand hat nachts das Eis in den Gräben aufgehackt'"),
 ("'Deichbund: Die Wiesen stehen unter Wasser' || case when spion then ' – aber die Schleuse klemmt' else ' (ein Spion könnte die Schleuse blockieren)' end", "'Die Wiesen stehen unter Wasser' || case when spion then ', aber nur bis zum Knöchel: Die Schleuse klemmt' else ', bis über die Knie' end"),
 ("'Deichbund: Fern vom Deich kämpfen sie ungern'", "'Fern vom Deich schauen sie ständig nach Hause'")])
patch('schlacht_status()', [("'grund', s.grund, 'gegner', s.gegner,", "'grund', s.grund, 'gegner', s.gegner,\n      -- Gegen wen es geht und bei welchem Wetter: im Kampf sieht man beides\n      'gegner_reich', case when sch_seite(s.id, uid) = 'A' then (select o.reich from welt_orte o where o.id = s.v_ort) else (select o.reich from welt_orte o where o.id = s.a_ort) end, 'wetter', (select (wetter_am(wetter_zone(o.x, o.y))).art from welt_orte o where o.id = s.ort),")])
patch('herrscher_info()', [("'eigenheit', (select json_build_object('taktik', e.taktik, 'taktik_text', e.taktik_text, 'brauch', e.brauch, 'brauch_text', e.brauch_text) from reich_eigenheit e where e.reich = r.id)", "'hoeren', (select f.hoeren from reich_feste f where f.reich = r.id)")])
A("""do $n$ begin
  if not exists (select 1 from cron.job where jobname = 'mossheart-geschichten') then perform cron.schedule('mossheart-geschichten', '27 * * * *', 'select public.geschichten_tick()'); end if;
end $n$;""")
(R / 'migrations' / '201_lebendige_welt.sql').write_text('-- Lebendige Welt: Geschichten zwischen Orten, Feste der Reiche, ruhiger Takt\n' + '\n'.join(_p))
