// Mossheart: die 50 Gebäude aus Migration 077 – Katalogtexte und Pixel-Bausätze.
// Daten kommen aus tools/gebaeude77.py (dort ändern und diesen Block neu erzeugen).
import { CATALOG, house, dome, box, pole, tower, MAT, gableOf } from './buildings.js?v=21';
import { BUILDINGS, EXTRA_DRAW, KIT_COLORS, thatch, timberFront, timberSide } from './world.js?v=25';
import { hex, lit, N3, N4, S, SEASONS } from './core.js?v=3';
// Gärten, Bäume und Teiche folgen der Jahreszeit
const winter = () => !!S.groundSnow, SCHNEE = (a, b) => (N4.noise(a * 0.25, b * 0.5) > 0.62 ? '#c8d4e4' : '#eef3f8');

KIT_COLORS.push('#eef3f8', '#c8d4e4', '#dfe8f0', '#b4cadc', '#cf8a45', '#a8622e', '#f4dce4');
export const NEU = {
  grubenhaus: {"name": "Grubenhaus", "kat": "wohnen", "size": "S", "genus": "n", "kosten": {"Holz": 25}, "folgen": ["Halb in die Erde gegraben, mit Grassoden gedeckt – schnell gebaut, aber eng und klamm.", "Ein Notbehelf für den Anfang; die Leute ziehen lieber in richtige Häuser."], "wohnraum": 2, "stimmung": -0.5},
  steinhaus: {"name": "Steinhaus", "kat": "wohnen", "size": "M", "genus": "n", "kosten": {"Holz": 60, "Stein": 90}, "folgen": ["Dicke Mauern, warm im Winter und sicher vor Feuer.", "Teurer als Holz, hält dafür Generationen."], "wohnraum": 8, "stimmung": 1, "schutz": 0.5, "benoetigt": ["steinmetz"]},
  gesindehaus: {"name": "Gesindehaus", "kat": "wohnen", "size": "M", "genus": "n", "kosten": {"Holz": 110, "Stein": 20}, "folgen": ["Schlafkammern für Knechte und Mägde, gleich neben der Arbeit.", "Viel Platz für wenig Stein."], "wohnraum": 6, "benoetigt": ["scheune"]},
  bauernhof: {"name": "Bauernhof", "kat": "wohnen", "size": "L", "genus": "m", "kosten": {"Holz": 160, "Stein": 30}, "folgen": ["Wohnhaus, Stall und Vorratskammer unter einem Dach.", "Eine Familie wohnt hier und bestellt das Land drumherum."], "wohnraum": 6, "arbeit": {"Großbauer": 1}, "benoetigt": ["feld"]},
  herrenhaus: {"name": "Herrenhaus", "kat": "wohnen", "size": "L", "genus": "n", "kosten": {"Holz": 200, "Stein": 160, "Waren": 20}, "folgen": ["Zeigt jedem Reisenden: Dieses Dorf ist mehr als ein Weiler.", "Angesehene Leute ziehen eher her."], "wohnraum": 8, "stimmung": 4, "zuzug": 1, "benoetigt": ["langhaus", "steinmetz"]},
  fischerhuette: {"name": "Fischerhütte", "kat": "nahrung", "size": "S", "genus": "f", "kosten": {"Holz": 45}, "folgen": ["Netze, Reusen und ein Boot am Ufer.", "Fisch gibt es auch, wenn die Felder ruhen – im Winter etwas weniger."], "arbeit": {"Fischerin": 1}},
  gemuesegarten: {"name": "Gemüsegarten", "kat": "nahrung", "size": "M", "genus": "m", "kosten": {"Holz": 30}, "folgen": ["Rüben, Kohl und Bohnen in ordentlichen Beeten.", "Billig und schnell angelegt, aber im Winter kaum Ertrag."], "arbeit": {"Gärtnerin": 1}},
  obstgarten: {"name": "Obstgarten", "kat": "nahrung", "size": "M", "genus": "m", "kosten": {"Holz": 50}, "folgen": ["Äpfel, Birnen und Pflaumen – im Herbst die reichste Ernte.", "Blühende Bäume im Frühling machen das Dorf freundlicher."], "stimmung": 1, "arbeit": {"Obstbauer": 1}},
  huehnerhof: {"name": "Hühnerhof", "kat": "nahrung", "size": "S", "genus": "m", "kosten": {"Holz": 35}, "folgen": ["Eier jeden Tag, Sommer wie Winter.", "Der Hahn weckt das halbe Dorf."], "arbeit": {"Geflügelmagd": 1}},
  schweinekoben: {"name": "Schweinekoben", "kat": "nahrung", "size": "M", "genus": "m", "kosten": {"Holz": 70}, "folgen": ["Schweine fressen fast alles und werden fett.", "Riecht man bis zum Dorfplatz."], "arbeit": {"Schweinehirt": 1}, "benoetigt": ["feld"]},
  kaeserei: {"name": "Käserei", "kat": "nahrung", "size": "S", "genus": "f", "kosten": {"Holz": 60, "Stein": 20}, "folgen": ["Aus Milch wird Käse, der Monate hält.", "Ein guter Laib ist auch ein gutes Geschenk."], "arbeit": {"Käserin": 1}, "benoetigt": ["stall"]},
  raeucherkammer: {"name": "Räucherkammer", "kat": "nahrung", "size": "S", "genus": "f", "kosten": {"Holz": 50, "Stein": 20}, "folgen": ["Geräuchertes Fleisch und Fisch verderben nicht.", "Das Dorf braucht weniger Vorräte, weil weniger schlecht wird."], "arbeit": {"Räucherer": 1}, "bonus": {"essen": 5}, "benoetigt": ["jagdhuette"]},
  pilzkeller: {"name": "Pilzkeller", "kat": "nahrung", "size": "S", "genus": "m", "kosten": {"Holz": 40, "Stein": 15}, "folgen": ["Im Dunkeln wachsen Pilze das ganze Jahr.", "Hilft durch den Winter, wenn Felder und Gärten ruhen."], "arbeit": {"Pilzsammlerin": 1}},
  fischteich: {"name": "Fischteich", "kat": "nahrung", "size": "M", "genus": "m", "kosten": {"Holz": 60, "Stein": 30}, "folgen": ["Karpfen im eigenen Teich, unabhängig von Fluss und Jahreszeit.", "Abends quaken die Frösche."], "arbeit": {"Teichwirt": 1}},
  bewaesserung: {"name": "Bewässerungsgraben", "kat": "nahrung", "size": "M", "genus": "m", "kosten": {"Holz": 40, "Stein": 40}, "folgen": ["Gräben und Schleusen führen Wasser auf die Felder.", "Alle Nahrung im Dorf wächst etwas besser."], "bonus": {"nahrung": 10}, "benoetigt": ["feld"]},
  kornspeicher: {"name": "Kornspeicher", "kat": "lager", "size": "M", "genus": "m", "kosten": {"Holz": 80, "Stein": 40}, "folgen": ["Auf Steinfüßen, damit keine Mäuse hineinkommen.", "Mehr Platz für Vorräte, und weniger verdirbt."], "bonus": {"essen": 5}, "benoetigt": ["feld"]},
  foersterei: {"name": "Försterei", "kat": "handwerk", "size": "S", "genus": "f", "kosten": {"Holz": 50}, "folgen": ["Der Förster pflanzt nach, was gefällt wird.", "Alles Holz im Dorf kommt etwas reichlicher."], "arbeit": {"Förster": 1}, "bonus": {"holz": 10}, "benoetigt": ["holzfaeller"]},
  holzplatz: {"name": "Holzplatz", "kat": "lager", "size": "M", "genus": "m", "kosten": {"Holz": 60}, "folgen": ["Überdachte Stapel, damit das Holz trocken bleibt.", "Viel mehr Platz für Holz."]},
  steinbruch: {"name": "Steinbruch", "kat": "handwerk", "size": "L", "genus": "m", "kosten": {"Holz": 90}, "folgen": ["Keile, Hämmer und Staub: hier kommt der Stein her.", "Laut – nicht neben die Wohnhäuser bauen."], "arbeit": {"Steinbrecher": 1}, "benoetigt": ["steinmetz"]},
  lehmgrube: {"name": "Lehmgrube", "kat": "handwerk", "size": "M", "genus": "f", "kosten": {"Holz": 40}, "folgen": ["Lehm für Wände und Öfen – ein billiger Ersatz für Stein.", "Geht auch ohne Steinmetz."], "arbeit": {"Lehmstecher": 1}},
  ziegelei: {"name": "Ziegelei", "kat": "handwerk", "size": "M", "genus": "f", "kosten": {"Holz": 80, "Stein": 30}, "folgen": ["Gebrannte Ziegel aus Lehm.", "Mit Ziegeln wird überall etwas schneller gebaut."], "arbeit": {"Ziegler": 1}, "bonus": {"bau": 5}, "benoetigt": ["lehmgrube"]},
  erzgrube: {"name": "Erzgrube", "kat": "handwerk", "size": "L", "genus": "f", "kosten": {"Holz": 120, "Stein": 40}, "folgen": ["Ein Stollen in den Hang, Eisenerz in Körben.", "Erz ist der Anfang von Werkzeug und Waffen."], "arbeit": {"Erzhauer": 1}, "benoetigt": ["steinmetz"]},
  zimmerei: {"name": "Zimmerei", "kat": "handwerk", "size": "M", "genus": "f", "kosten": {"Holz": 90, "Waren": 5}, "folgen": ["Balken, Dachstühle und Gerüste werden hier vorbereitet.", "Alles wird deutlich schneller gebaut."], "arbeit": {"Dachdecker": 1}, "bonus": {"bau": 10}, "benoetigt": ["saegewerk"]},
  pechsiederei: {"name": "Pechsiederei", "kat": "handwerk", "size": "S", "genus": "f", "kosten": {"Holz": 40}, "folgen": ["Aus Harz wird Pech – für Fässer, Boote und Fackeln.", "Der Rauch beißt in den Augen."], "arbeit": {"Pechsieder": 1}, "benoetigt": ["holzfaeller"]},
  seilerei: {"name": "Seilerei", "kat": "handwerk", "size": "M", "genus": "f", "kosten": {"Holz": 60}, "folgen": ["Eine lange Bahn, auf der Hanf zu Seilen gedreht wird.", "Seile und Flaschenzüge helfen beim Bauen."], "arbeit": {"Seiler": 1}, "bonus": {"bau": 5}},
  korbflechterei: {"name": "Korbflechterei", "kat": "handwerk", "size": "S", "genus": "f", "kosten": {"Holz": 30}, "folgen": ["Körbe aus Weidenruten, gebraucht in jedem Haus.", "Billige Waren schon am Anfang."], "arbeit": {"Korbflechterin": 1}},
  tischlerei: {"name": "Tischlerei", "kat": "handwerk", "size": "S", "genus": "f", "kosten": {"Holz": 60}, "folgen": ["Tische, Truhen und Betten.", "Gute Möbel machen die Häuser wohnlicher."], "stimmung": 1, "arbeit": {"Tischler": 1}, "benoetigt": ["saegewerk"]},
  faerberei: {"name": "Färberei", "kat": "handwerk", "size": "S", "genus": "f", "kosten": {"Holz": 50, "Stein": 10}, "folgen": ["Bunte Bahnen trocknen im Wind.", "Farbige Kleider – das Dorf wirkt lebendiger."], "stimmung": 1, "arbeit": {"Färberin": 1}, "benoetigt": ["weberei"]},
  kuerschnerei: {"name": "Kürschnerei", "kat": "handwerk", "size": "S", "genus": "f", "kosten": {"Holz": 55}, "folgen": ["Pelzmäntel und Mützen für den Winter.", "Begehrt bei Händlern aus dem Süden."], "arbeit": {"Kürschner": 1}, "benoetigt": ["gerberei"]},
  glashuette: {"name": "Glashütte", "kat": "handwerk", "size": "M", "genus": "f", "kosten": {"Holz": 90, "Stein": 60}, "folgen": ["Grünes Waldglas für Becher und Fenster.", "Braucht viel Holz für die Glut."], "stimmung": 1, "arbeit": {"Glasbläser": 1}, "benoetigt": ["koehlerei"]},
  werkzeugmacherei: {"name": "Werkzeugmacherei", "kat": "handwerk", "size": "S", "genus": "f", "kosten": {"Holz": 50, "Stein": 30}, "folgen": ["Äxte, Sägen und Meißel nach Maß.", "Mit gutem Werkzeug kommt mehr Holz und Stein zusammen."], "arbeit": {"Werkzeugmacher": 1}, "bonus": {"holz": 5, "stein": 5}, "benoetigt": ["schmiede"]},
  bognerei: {"name": "Bognerei", "kat": "handwerk", "size": "S", "genus": "f", "kosten": {"Holz": 50}, "folgen": ["Langbögen aus Eibe, Sehnen aus Hanf.", "Ein Dorf mit Bögen ist schwerer zu überfallen."], "schutz": 1, "arbeit": {"Bogner": 1}, "benoetigt": ["jagdhuette"]},
  salzsiede: {"name": "Salzsiede", "kat": "handwerk", "size": "M", "genus": "f", "kosten": {"Holz": 70, "Stein": 30}, "folgen": ["In großen Pfannen wird Sole zu Salz gesotten.", "Gesalzenes hält länger: weniger Vorräte verderben."], "arbeit": {"Salzsieder": 1}, "bonus": {"essen": 5}},
  ruestkammer: {"name": "Rüstkammer", "kat": "schutz", "size": "M", "genus": "f", "kosten": {"Holz": 70, "Stein": 70, "Waren": 10}, "folgen": ["Helme, Kettenhemden und Schilde in Reih und Glied.", "Wer gerüstet ist, verteidigt besser."], "schutz": 2, "arbeit": {"Plattner": 1}, "benoetigt": ["schmiede"]},
  badehaus: {"name": "Badehaus", "kat": "gemeinschaft", "size": "M", "genus": "n", "kosten": {"Holz": 90, "Stein": 50}, "folgen": ["Heißes Wasser, Dampf und Gerede.", "Saubere Leute sind fröhlichere Leute – kostet aber Holz."], "stimmung": 3, "arbeit": {"Bader": 1}},
  festwiese: {"name": "Festwiese", "kat": "gemeinschaft", "size": "L", "genus": "f", "kosten": {"Holz": 60}, "folgen": ["Maibaum, Tanzboden und Feuerstelle.", "Feste ziehen Leute aus der Umgebung an."], "stimmung": 3, "zuzug": 1},
  dorfbrunnen: {"name": "Dorfbrunnen", "kat": "gemeinschaft", "size": "S", "genus": "m", "kosten": {"Stein": 50}, "folgen": ["Sauberes Wasser mitten im Dorf.", "Hier trifft man sich und erfährt alles Neue."], "stimmung": 2, "zuzug": 0.5},
  kraeutergarten: {"name": "Kräutergarten", "kat": "gemeinschaft", "size": "S", "genus": "m", "kosten": {"Holz": 30}, "folgen": ["Salbei, Kamille und Arnika.", "Hausmittel gegen kleine Wehwehchen heben die Laune."], "stimmung": 1, "arbeit": {"Kräutersammlerin": 1}},
  dorfschule: {"name": "Dorfschule", "kat": "gemeinschaft", "size": "M", "genus": "f", "kosten": {"Holz": 90, "Stein": 40}, "folgen": ["Die Kinder lernen Lesen, Rechnen und die Namen der Sterne.", "Wer etwas gelernt hat, arbeitet geschickter."], "zuzug": 1, "arbeit": {"Lehrerin": 1}, "bonus": {"waren": 5, "bau": 5}, "benoetigt": ["schreibstube"]},
  bibliothek: {"name": "Bibliothek", "kat": "gemeinschaft", "size": "M", "genus": "f", "kosten": {"Holz": 80, "Stein": 90}, "folgen": ["Chroniken, Baupläne und alte Karten.", "Baumeister finden hier bessere Lösungen."], "stimmung": 2, "arbeit": {"Bibliothekarin": 1}, "bonus": {"bau": 5}, "benoetigt": ["schreibstube"]},
  spielmannsbuehne: {"name": "Spielmannsbühne", "kat": "gemeinschaft", "size": "S", "genus": "f", "kosten": {"Holz": 45}, "folgen": ["Fiedel, Flöte und Geschichten am Abend.", "Laut – aber die Leute lieben es."], "stimmung": 1, "arbeit": {"Spielmann": 1}},
  gerichtslinde: {"name": "Gerichtslinde", "kat": "gemeinschaft", "size": "S", "genus": "f", "kosten": {"Holz": 10, "Stein": 30}, "folgen": ["Unter der alten Linde wird Recht gesprochen.", "Streit wird geschlichtet, bevor er gefährlich wird."], "stimmung": 2, "schutz": 1},
  turnierplatz: {"name": "Turnierplatz", "kat": "schutz", "size": "L", "genus": "m", "kosten": {"Holz": 120, "Stein": 20}, "folgen": ["Zweikämpfe, Bogenschießen und Ringen vor Publikum.", "Kämpfer aus der Umgebung kommen und manche bleiben."], "stimmung": 3, "schutz": 1, "zuzug": 1, "benoetigt": ["kaserne"]},
  torhaus: {"name": "Torhaus", "kat": "schutz", "size": "M", "genus": "n", "kosten": {"Holz": 80, "Stein": 90}, "folgen": ["Ein Tor mit Fallgitter und Wachstube darüber.", "Wer hinein will, muss hier vorbei."], "schutz": 4, "arbeit": {"Torwächter": 1}, "benoetigt": ["palisade"]},
  steinturm: {"name": "Steinturm", "kat": "schutz", "size": "S", "genus": "m", "kosten": {"Holz": 30, "Stein": 110}, "folgen": ["Ein runder Turm aus Bruchstein mit Zinnen.", "Bogenschützen oben sehen alles kommen."], "schutz": 5, "benoetigt": ["steinmetz", "wachturm"]},
  schiessplatz: {"name": "Schießplatz", "kat": "schutz", "size": "M", "genus": "m", "kosten": {"Holz": 60}, "folgen": ["Strohscheiben in langen Reihen.", "Hier üben die Leute für den Ernstfall."], "schutz": 2, "arbeit": {"Schützin": 1}, "benoetigt": ["jagdhuette"]},
  wassergraben: {"name": "Wassergraben", "kat": "schutz", "size": "L", "genus": "m", "kosten": {"Holz": 40, "Stein": 60}, "folgen": ["Ein Graben voll Wasser vor der Palisade.", "Angreifer kommen nur schwer an die Mauern."], "schutz": 5, "benoetigt": ["palisade"]},
  pferdestall: {"name": "Pferdestall", "kat": "schutz", "size": "L", "genus": "m", "kosten": {"Holz": 140, "Stein": 20}, "folgen": ["Pferde ziehen Wagen und tragen Reiter: Alle aus dem Dorf reisen doppelt so schnell – auf Wegen, Quests, Anwerbe- und Gildenreisen, dazu Karren, Handelszüge und Hilfstruppen.", "Mit einem Pferdeknecht im Stall sogar 2,5-mal so schnell. Reiter geben in Feldschlachten einen starken Vorteil (bei Belagerungen nicht). Etwas schneller gebaut wird auch."], "arbeit": {"Pferdeknecht": 1}, "bonus": {"bau": 5}, "benoetigt": ["stall"]},
  belagerungswerkstatt: {"name": "Belagerungswerkstatt", "kat": "schutz", "size": "L", "genus": "f", "kosten": {"Holz": 180, "Stein": 40, "Waren": 10}, "folgen": ["Hier entstehen Rammböcke, Sturmleitern und Schutzdächer. Bei eigenen Angriffen kannst du sie für 60 Holz mitnehmen: stark gegen Tore und Mauern.", "Das Gerät ist schwer und langsam – der Kampf beginnt erst nach 18 statt 12 Stunden. Ein Zeugmeister baut wuchtigeres Gerät."], "arbeit": {"Zeugmeister": 1}, "schutz": 1, "benoetigt": ["zimmerei"]},
  zitrusgarten: {"name": "Zitrusgarten", "kat": "nahrung", "size": "M", "genus": "m", "kosten": {"Holz": 40, "Stein": 50}, "folgen": ["Zitronen und Orangen das ganze Jahr, hinter einer Mauer gegen den Wind.", "Nur auf den Sonneninseln: alle Vorräte wachsen schneller."], "stimmung": 1, "bonus": {"nahrung": 10}},
  purpurkueche: {"name": "Purpurküche", "kat": "handwerk", "size": "M", "genus": "f", "kosten": {"Holz": 60, "Stein": 60}, "folgen": ["Aus Flechten und Schildläusen wird roter Farbstoff, so teuer wie Silber.", "Nur auf den Sonneninseln: alle Waren entstehen schneller. Wer hier arbeitet, hat rote Hände."], "bonus": {"waren": 14}},
  aschereben: {"name": "Aschereben", "kat": "gemeinschaft", "size": "M", "genus": "f", "kosten": {"Holz": 15, "Stein": 90}, "folgen": ["Jede Rebe steht in ihrer eigenen Mulde aus schwarzer Asche.", "Nur auf den Sonneninseln: Der süße Wein hebt die Stimmung und lockt Gäste an."], "stimmung": 3, "zuzug": 0.5, "bonus": {"waren": 5}},
  bootswerft: {"name": "Bootswerft", "kat": "lager", "size": "L", "genus": "f", "kosten": {"Holz": 150, "Stein": 30}, "folgen": ["Eigene Boote: Alle aus dem Dorf reisen fast doppelt so schnell (1,8-mal), ganz ohne Pferde.", "Nur auf den Sonneninseln: dazu mehr Fisch und mehr Platz für Vorräte."], "zuzug": 0.5, "bonus": {"nahrung": 5}},
  kontor: {"name": "Handelskontor", "kat": "lager", "size": "M", "genus": "n", "kosten": {"Holz": 90, "Stein": 60, "Waren": 10}, "folgen": ["Hier werden Verträge geschlossen und Waren verbucht.", "Bringt regelmäßig Waren ins Dorf."], "zuzug": 0.5, "arbeit": {"Kaufmann": 1}, "benoetigt": ["markt"]},
  gildenhaus: {"name": "Gildenhaus", "kat": "gemeinschaft", "size": "L", "genus": "n", "kosten": {"Holz": 160, "Stein": 100, "Waren": 15}, "folgen": ["Die Handwerker des Dorfs haben ein eigenes Haus.", "Alle Waren im Dorf entstehen etwas schneller."], "stimmung": 2, "zuzug": 1, "bonus": {"waren": 10}, "benoetigt": ["markt", "schreibstube"]},
};
Object.assign(CATALOG, NEU);
// Was Militärgebäude im Kampf bringen (Migration 128; Punkte = Prozentpunkte auf die Siegchance, je Seite gedeckelt)
const KRIEG = {
  kaserne: '⚔ Im Kampf: gedrillte Kämpfer – +3 bis +5 Punkte Siegchance, im Angriff wie in der Verteidigung.',
  ruestkammer: '⚔ Im Kampf: gut gerüstet – +2 bis +4 Punkte Siegchance.',
  schiessplatz: '⚔ Im Kampf: geübte Schützen – +2 bis +4 Punkte, auf den eigenen Mauern noch etwas mehr.',
  turnierplatz: '⚔ Im Kampf: kampferprobte Recken – +2 bis +3 Punkte.',
  torhaus: '⚔ Bei einer Belagerung: +3 bis +4 Punkte – gegen einen Rammbock nur +1.',
  steinturm: '⚔ Bei einer Belagerung: weites Schussfeld, +2 bis +3 Punkte.',
  wassergraben: '⚔ Bei einer Belagerung: +3 bis +4 Punkte.',
};
for (const [id, t] of Object.entries(KRIEG)) if (CATALOG[id]?.folgen && !CATALOG[id].folgen.includes(t)) CATALOG[id].folgen.push(t);
for (const [id, c] of Object.entries(NEU)) BUILDINGS[id] = Object.assign(BUILDINGS[id] || {}, { name: c.name, size: c.size, desc: c.folgen[0] });

/* ======================================================================
   Werkzeuge
   ====================================================================== */
KIT_COLORS.push('#5e7a3a', '#4a6632', '#8a3a2a', '#b84a32', '#d8d4c8', '#f0e8d0', '#e8c04a', '#3a5a8a', '#5a8ac0', '#7ab0d8', '#2e4a6a', '#6a4a2a', '#c8a070', '#e0a0a0', '#d07a7a', '#9a7a5a', '#504838', '#e8e0c8', '#c04040', '#40804a', '#e0d050', '#7a6a9a', '#a07040', '#383430', '#d8b878', '#a8804a', '#c9a26a', '#b8945a');
const FR = [-0.3, 0, 0.9], SD = [0.9, 0, 0.4], TP = [0, -1, 0.5];
// Zeichenfläche ohne Haus (für Plätze, Gärten, Teiche)
function flatG(L, o) { const ls = 1 - o.shadow * 0.72; return { P: (xx, yy, col) => L.set(Math.round(xx), Math.round(yy), col), LT: (hx, n) => lit(hex(hx), n[0], n[1], n[2], 2, ls), FRONT: FR, SIDE: SD, ls, s: o.s }; }
function patch(g, x, y, rx, ry, col) { for (let yy = -ry; yy <= ry; yy++) for (let xx = -rx; xx <= rx; xx++) if ((xx / rx) ** 2 + (yy / ry) ** 2 < 1) g.P(x + xx, y + yy, lit(hex(winter() && N3.noise((x + xx) * 0.22, (y + yy) * 0.45) > 0.24 ? SCHNEE(xx, yy) : col(xx, yy)), 0, -0.6, 0.6, 2, g.ls)); }
const erde = (xx, yy) => (N4.noise(xx * 0.3, yy * 0.5) > 0.55 ? '#86704f' : '#7d6a50');
const gras = (xx, yy) => (N4.noise(xx * 0.35, yy * 0.6) > 0.6 ? '#6b8a3a' : N4.noise(xx * 0.8, yy) > 0.45 ? '#5e7a3a' : '#4a6632');
function barrel(g, cx, yb, s) { for (let k = 0; k < 6 * s; k++) for (let i = -2.5 * s; i <= 2.5 * s; i++) g.P(cx + i, yb - k, g.LT(k % Math.max(2, Math.round(3 * s)) === 0 ? '#4a4a4a' : '#8a5a32', i > 0 ? SD : FR)); }
function crate(g, x0, yb, w, h, col = '#a07a4a') { box(g, Math.round(x0), Math.round(yb), Math.round(w), Math.round(h), col, '#c09a5a'); }
function logs(g, cx, yb, s, rows = 3) { for (let row = 0; row < rows; row++) for (let j = 0; j < rows + 1 - row; j++) { const px = cx + (j * 5 + row * 2.5) * s, py = yb - 2 - row * 4 * s; for (let yy = -2; yy <= 2; yy++) for (let xx = -2; xx <= 2; xx++) if (xx * xx + yy * yy <= 5) g.P(px + xx, py + yy, g.LT(xx * xx + yy * yy <= 1 ? '#a8804a' : '#d8b878', FR)); } }
function logStack(g, x0, yb, w, rows, s) { for (let r = 0; r < rows; r++) { const yy = yb - r * 3 * s, off = (r % 2) * 2; for (let i = off; i < w - off; i++) for (let k = 0; k < 3 * s; k++) g.P(x0 + i, yy - k, g.LT(i === off ? '#d8b878' : k < 1 ? '#a8804a' : '#7a5634', i === off ? FR : k < 1 ? TP : FR)); } }
function stones(g, bx, yb, s, list = [[0, 0, 6, 5], [7, 0, 6, 5], [3, 5, 6, 4]]) { for (const [dx, dy, w, h] of list) box(g, Math.round(bx + dx * s), Math.round(yb - dy * s), Math.round(w * s), Math.round(h * s), '#8a8e96', '#a8acb4'); }
function fence(g, x0, x1, yb, s, col = '#6b4a2e') { for (let xx = x0; xx <= x1; xx++) { g.P(xx, yb - 3 * s, g.LT(col, [0, -0.5, 0.8])); g.P(xx, yb - 6 * s, g.LT(col, [0, -0.5, 0.8])); if (Math.round(xx - x0) % Math.max(3, Math.round(6 * s)) === 0) pole(g, Math.round(xx), Math.round(yb), Math.round(8 * s), '#4a3220'); } }
function beds(g, x0, yb, w, n, s, cols) { for (let r = 0; r < n; r++) { const yy = yb - r * 4 * s; for (let i = 0; i < w; i++) { g.P(x0 + i - r * 2, yy, g.LT('#5a4430', TP)); if (winter()) g.P(x0 + i - r * 2, yy - 1, g.LT(SCHNEE(i, r), TP)); else if (N3.noise(i * 0.6, r * 4) > 0.2) g.P(x0 + i - r * 2, yy - 1, g.LT(N3.noise(i, r * 7) > 0.78 ? cols[r % cols.length] : '#5e7a3a', TP)); } } }
function tree(g, cx, yb, s, fruit, r = 7) { for (let k = 0; k < 7 * s; k++) g.P(cx, yb - k, g.LT('#5a3e28', FR)), g.P(cx + 1, yb - k, g.LT('#4a3220', SD)); const cy = yb - 7 * s - r * s * 0.7;
  if (winter()) { // kahl, mit Schnee auf den Ästen
    for (const [ax, ay] of [[-0.9, -0.5], [0.9, -0.55], [-0.45, -1], [0.5, -1.05], [0, -1.15]]) { const n = Math.round(r * s * 1.1); for (let t = 0; t <= n; t++) { const X = Math.round(cx + ax * r * s * t / n), Y = Math.round(yb - 6 * s + ay * r * s * t / n); g.P(X, Y, g.LT('#4a3220', FR)); if (t > n * 0.35 && t % 3 !== 0) g.P(X, Y - 1, g.LT('#eef3f8', TP)); } }
    return;
  }
  const herbst = S === SEASONS.herbst; if (S === SEASONS.fruehling && fruit) fruit = '#f4dce4';   // Blüte statt Obst
  for (let yy = -r * s; yy <= r * s * 0.8; yy++) for (let xx = -r * s; xx <= r * s; xx++) { const d = (xx / (r * s)) ** 2 + (yy / (r * s * 0.85)) ** 2; if (d > 1) continue; let col = N3.noise((cx + xx) * 0.3, (cy + yy) * 0.3) > 0.5 ? (herbst ? '#cf8a45' : '#5e7a3a') : (herbst ? '#a8622e' : '#4a6632'); if (fruit && N3.noise((cx + xx) * 1.3, (cy + yy) * 1.3) > 0.82) col = fruit; g.P(cx + xx, cy + yy, lit(hex(col), xx / (r * s), yy / (r * s) - 0.3, Math.sqrt(Math.max(0, 1 - d)) * 0.8 + 0.2, 3, g.ls)); } }
function water(g, cx, cy, rx, ry) { for (let yy = -ry; yy <= ry; yy++) for (let xx = -rx; xx <= rx; xx++) { const d = (xx / rx) ** 2 + (yy / ry) ** 2; if (d > 1) continue; const eis = winter() && !((xx / rx - 0.2) ** 2 * 14 + (yy / ry) ** 2 * 5 < 1); const col = eis ? (d > 0.86 ? '#dfe8f0' : N4.noise((cx + xx) * 0.16, (cy + yy) * 0.7) > 0.62 ? '#e6eef4' : '#b4cadc') : d > 0.82 ? '#6a5a40' : N4.noise((cx + xx) * 0.2, (cy + yy) * 0.9) > 0.7 ? '#7ab0d8' : d > 0.5 ? '#3a5a8a' : '#2e4a6a'; g.P(cx + xx, cy + yy, lit(hex(col), 0, -0.8, 0.6, 2, g.ls)); } }
function rack(g, x0, yb, s, cols, w = 9) { pole(g, Math.round(x0), Math.round(yb), Math.round(13 * s)); pole(g, Math.round(x0 + (w * cols.length + 2) * s), Math.round(yb), Math.round(13 * s)); for (let i = 0; i <= (w * cols.length + 2) * s; i++) g.P(x0 + i, yb - 13 * s, g.LT('#4a3220', TP)); cols.forEach((col, j) => { const cx = x0 + (2 + j * w) * s; for (let k = 1; k < 9 * s; k++) for (let i = 0; i < (w - 3) * s; i++) if (N3.noise(i * 0.4 + j * 5, k * 0.4) > 0.25) g.P(cx + i, yb - 13 * s + k, g.LT(col, FR)); }); }
function flag(g, px, yb, s, col, h = 30) { pole(g, Math.round(px), Math.round(yb), Math.round(h * s), '#4a3220'); for (let k = 0; k < 7 * s; k++) for (let i = 1; i < 10 * s; i++) g.P(px + i, yb - h * s + 1 + k + Math.round(Math.sin(i * 0.5)), g.LT(col, FR)); }
function target(g, cx, yb, s) { for (let k = 0; k < 4 * s; k++) g.P(cx, yb - k, g.LT('#5a3e28', FR)); const cy = yb - 9 * s, r = 5 * s; for (let yy = -r; yy <= r; yy++) for (let xx = -r; xx <= r; xx++) { const d = Math.hypot(xx, yy) / r; if (d > 1) continue; g.P(cx + xx, cy + yy, g.LT(d < 0.3 ? '#c04040' : d < 0.6 ? '#f0e8d0' : '#c8a070', FR)); } }
function chim(o, x, y) { o.info.chimneys.push([x, y]); }
function glow(g, x, y, o, w = 2, h = 2) { for (let k = 0; k < h; k++) for (let i = 0; i < w; i++) g.P(x + i, y - k, hex(o.night ? '#ff9a42' : '#d9703a')); o.info.windows.push([x, y]); }
const brick = (i, k) => { const row = Math.floor(k / 2), b = (i + (row % 2) * 2) % 5; return k % 2 === 0 || b === 0 ? '#6a3a2a' : N4.noise(Math.floor((i + (row % 2) * 2) / 5), row) > 0.5 ? '#b84a32' : '#8a3a2a'; };
const sod = (xx, yy) => (N4.noise(xx * 0.5, yy * 0.5) > 0.5 ? '#5e7a3a' : '#4a6632');
const gable = (c) => (i) => (Math.abs(i) < 1 ? '#4a3424' : c);
const stoneW = (i, k) => MAT.stone(i + 40, k);

/* ======================================================================
   Bausätze
   ====================================================================== */
const D = EXTRA_DRAW;
// ── Wohnen ──
D.grubenhaus = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.8, front: 15, wallH: 5, roofH: 17, depth: 18, wallF: MAT.logs, wallS: MAT.logs, roof: sod, gable: (i, k) => MAT.logs(i, k), ridge: '#3a5028', doorW: 3, doorH: 6 });
  chim(o, x + Math.round(g.W2 * 0.4), g.peakY + 3);
};
D.steinhaus = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 20, wallH: 20, roofH: 22, depth: 30, base: '#5f6470', wallF: stoneW, wallS: MAT.stone, roof: MAT.slate, gable: gableOf(MAT.stone), ridge: '#2e333c', winF: [[-13, 14], [9, 14]], winS: [{ y: 14, n: 2 }], chim: [20], chimCol: '#767a84', doorCol: '#4a3220' });
};
D.gesindehaus = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 21, wallH: 15, roofH: 24, depth: 42, wallF: timberFront, wallS: timberSide, gable: gable('#8d775c'), winF: [[10, 11]], winS: [{ y: 11, n: 3, gap: 13 }], chim: [14, 34] });
  const s = g.s; box(g, Math.round(x - g.W2 - 14 * s), y, Math.round(10 * s), Math.round(3 * s), '#7a5634', '#a37a50');
};
D.bauernhof = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 24, wallH: 16, roofH: 30, depth: 50, wallF: timberFront, wallS: timberSide, gable: gable('#8d775c'), winF: [[-15, 12], [12, 12]], winS: [{ y: 12, n: 3, gap: 15 }], chim: [12], doorW: 6, doorH: 13, doorCol: '#4a2e1c' });
  const s = g.s, fx0 = Math.round(x - g.W2 - 40 * s), fx1 = Math.round(x - g.W2 - 4 * s);
  fence(g, fx0, fx1, y + 2, s);
  for (let yy = -6 * s; yy <= 0; yy++) for (let xx = -8 * s; xx <= 8 * s; xx++) if ((xx / (8 * s)) ** 2 + (yy / (6 * s)) ** 2 < 1) g.P(fx0 + 14 * s + xx, y + yy - 1, lit(hex(N4.noise(xx, yy) > 0.5 ? '#d8b860' : '#b89848'), xx / (8 * s), yy / (6 * s) - 0.3, 0.6, 2, g.ls));
  crate(g, fx0 + 26 * s, y - 1, 5 * s, 5 * s);
};
D.herrenhaus = (L, x, y, o) => {
  const wall = (i, k, W2, wallH) => (k < 11 ? MAT.stone(i + 40, k) : MAT.plasterF(i, k, W2, wallH));
  const g = house(L, x, y, o, { front: 24, wallH: 30, roofH: 26, depth: 44, base: '#5f6470', wallF: wall, wallS: (i, k, wallH) => (k < 11 ? MAT.stone(i, k) : MAT.plasterS(i, k, wallH)), roof: MAT.slate, gable: gable('#c8bca4'), ridge: '#2e333c', winF: [[-17, 25], [-6, 25], [6, 25], [17, 25], [-17, 14], [14, 14]], winS: [{ y: 14, n: 2, gap: 16 }, { y: 25, n: 2, gap: 16 }], chim: [8, 34], doorW: 5, doorH: 12, doorCol: '#3a2618' });
  const s = g.s; flag(g, x - g.W2 - 8 * s, y, s, '#8a3a2a', 40);
};
// ── Nahrung ──
D.fischerhuette = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.85, front: 15, wallH: 12, roofH: 20, depth: 20, wallF: MAT.logs, wallS: MAT.logs, roof: MAT.shingle, gable: (i, k) => MAT.logs(i, k), winS: [{ y: 8, n: 1 }] });
  const s = o.s, wx = x - g.W2 - 22 * s;
  water(g, wx, y + 2, Math.round(16 * s), Math.round(5 * s));
  for (let i = -9 * s; i <= 9 * s; i++) for (let k = 0; k < 3; k++) g.P(wx + i, y - k + Math.round(Math.abs(i) * 0.12) - 1, g.LT(k === 2 ? '#8a6a3a' : '#5a3e28', k === 2 ? TP : FR));
  const nx = x + g.W2 + 22 * s; pole(g, Math.round(nx), y, Math.round(14 * s)); pole(g, Math.round(nx + 12 * s), y, Math.round(14 * s));
  for (let k = 0; k < 11 * s; k++) for (let i = 0; i < 12 * s; i++) if ((i + k) % 3 === 0 || (i - k + 30) % 3 === 0) g.P(nx + i, y - 13 * s + k + Math.round(Math.sin(i * 0.4)), g.LT('#9a8a6a', FR));
};
D.gemuesegarten = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(40 * s), 8, erde);
  beds(g, Math.round(x - 30 * s), y + 5, Math.round(42 * s), 4, s, ['#e08a2a', '#c04040', '#e0d050']);
  const h = house(L, x + 24 * s, y + 2, o, { scale: 0.5, front: 14, wallH: 12, roofH: 14, depth: 12, wallF: MAT.plank('#8a6a4a', '#7a5a3a', '#4a3220'), wallS: MAT.plank('#8a6a4a', '#7a5a3a', '#4a3220'), roof: MAT.shingle, doorW: 3, doorH: 8 });
  fence(g, Math.round(x - 40 * s), Math.round(x - 10 * s), y + 8, s);
};
D.obstgarten = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(42 * s), 9, gras);
  for (const [dx, dy, f] of [[-28, 4, '#c04040'], [-8, 7, '#e0d050'], [12, 3, '#c04040'], [30, 6, '#7a6a9a'], [-18, -2, '#e0d050'], [22, -3, '#c04040']]) tree(g, x + dx * s, y + dy, s, f, 7);
  barrel(g, x + 2 * s, y + 6, s * 0.7);
};
D.huehnerhof = (L, x, y, o) => {
  const pl = MAT.plank('#8a6a4a', '#7a5a3a', '#4a3220');
  const g = house(L, x + 8 * o.s, y, o, { scale: 0.6, front: 14, wallH: 10, roofH: 13, depth: 16, wallF: (i, k) => pl(i + 30, k), wallS: pl, roof: MAT.shingle, gable: (i, k) => pl(i + 30, k), doorW: 2, doorH: 5 });
  const s = o.s; fence(g, Math.round(x - 30 * s), Math.round(x - 2 * s), y + 3, s);
  for (const [dx, dy, c] of [[-24, 0, '#f0e8d0'], [-16, 2, '#a07040'], [-9, -1, '#f0e8d0'], [-20, 4, '#f0e8d0'], [-5, 3, '#a07040']]) { const cx = x + dx * s, cy = y + dy; for (let yy = -2; yy <= 0; yy++) for (let xx = -2; xx <= 1; xx++) g.P(cx + xx, cy + yy, g.LT(c, FR)); g.P(cx + 2, cy - 2, g.LT('#c04040', FR)); g.P(cx - 1, cy + 1, g.LT('#e0a030', FR)); }
};
D.schweinekoben = (L, x, y, o) => {
  const pl = MAT.plank('#8a6a4a', '#7a5a3a', '#4a3220');
  const g = house(L, x + 12 * o.s, y, o, { scale: 0.75, front: 16, wallH: 9, roofH: 14, depth: 24, wallF: (i, k) => pl(i + 30, k), wallS: pl, roof: MAT.shingle, gable: (i, k) => pl(i + 30, k), doorW: 4, doorH: 7, doorCol: '#3a2618' });
  const s = o.s, mx = x - 20 * s;
  patch(g, mx, y + 2, Math.round(20 * s), 6, (xx, yy) => (N4.noise(xx * 0.4, yy * 0.6) > 0.5 ? '#6a5438' : '#5a4630'));
  fence(g, Math.round(mx - 20 * s), Math.round(mx + 18 * s), y + 6, s);
  for (const [dx, dy] of [[-10, 0], [4, 3], [-2, -3]]) { const cx = mx + dx * s, cy = y + dy; for (let yy = -3; yy <= 2; yy++) for (let xx = -4; xx <= 4; xx++) if ((xx / 4.4) ** 2 + (yy / 3) ** 2 < 1) g.P(cx + xx, cy + yy, lit(hex('#e0a0a0'), xx / 5, yy / 3 - 0.3, 0.7, 2, g.ls)); g.P(cx + 4, cy - 1, g.LT('#d07a7a', FR)); }
};
D.kaeserei = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 17, wallH: 14, roofH: 22, depth: 24, wallF: MAT.plasterF, wallS: MAT.plasterS, gable: gable('#c8bca4'), winF: [[9, 10]], winS: [{ y: 10, n: 1 }] });
  const s = g.s, bx = x - g.W2 - 12 * s;
  for (const [dx, dy] of [[0, 0], [6, 0], [3, -3], [12, 0]]) dome(g, Math.round(bx + dx * s), Math.round(y + dy * s), Math.round(3 * s), Math.round(2.5 * s), () => '#e8c04a');
};
D.raeucherkammer = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.85, front: 15, wallH: 14, roofH: 18, depth: 18, base: '#5f6470', wallF: stoneW, wallS: MAT.stone, roof: MAT.slate, gable: gableOf(MAT.stone), ridge: '#2e333c', doorW: 3, doorH: 9, doorCol: '#2a2018' });
  const s = g.s, cx = x + g.W2 + Math.round(6 * s);
  for (let k = 0; k < 30 * s; k++) for (let i = 0; i < 5 * s; i++) g.P(cx + i, g.peakY + 12 * s - k, g.LT(MAT.stone(i, k), i > 2 * s ? SD : FR));
  chim(o, cx + 2 * s, g.peakY + 12 * s - 30 * s); chim(o, cx + 3 * s, g.peakY + 10 * s - 30 * s);
  const rx = x - g.W2 - 24 * s; pole(g, Math.round(rx), y, Math.round(13 * s)); pole(g, Math.round(rx + 16 * s), y, Math.round(13 * s));
  for (let i = 0; i <= 16 * s; i++) g.P(rx + i, y - 13 * s, g.LT('#4a3220', TP));
  for (let j = 0; j < 3; j++) { const hx = rx + (3 + j * 5) * s; for (let k = 1; k < 7 * s; k++) for (let i = -1 - (k > 2 && k < 6 * s ? 1 : 0); i <= 1 + (k > 2 && k < 6 * s ? 1 : 0); i++) g.P(hx + i, y - 13 * s + k, g.LT(k < 2 ? '#d8d4c8' : '#8a3a2a', FR)); }
};
D.pilzkeller = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  dome(g, x, y, Math.round(22 * s), Math.round(14 * s), (xx, yy) => (yy < -9 * s ? (N3.noise(xx * 0.4, yy * 0.4) > 0.5 ? '#5e7a3a' : '#4a6632') : N3.noise(xx * 0.3, yy * 0.5) > 0.5 ? '#6a5438' : '#5a4630'));
  for (let k = 0; k < 9 * s; k++) for (let i = -4 * s; i <= 4 * s; i++) g.P(x + i, y - k, g.LT(Math.abs(i) > 3 * s || k > 8 * s - 1 ? '#5a3e28' : '#2a2018', FR));
  for (const [dx, dy, c] of [[-16, 2, '#c04040'], [-12, 4, '#d8d4c8'], [14, 3, '#c04040'], [18, 1, '#c8a070']]) { const cx = x + dx * s, cy = y + dy; g.P(cx, cy, g.LT('#e8e0c8', FR)); g.P(cx, cy - 1, g.LT('#e8e0c8', FR)); for (let i = -2; i <= 2; i++) g.P(cx + i, cy - 2, g.LT(c, TP)); for (let i = -1; i <= 1; i++) g.P(cx + i, cy - 3, g.LT(c, TP)); }
};
D.fischteich = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(44 * s), 10, gras);
  water(g, x - 6 * s, y + 1, Math.round(32 * s), 8);
  for (let i = 0; i < 14 * s; i++) for (let k = 0; k < 2; k++) g.P(x + 18 * s + i, y - 2 + k, g.LT(k ? '#5a3e28' : '#8a6a3a', k ? FR : TP));
  for (const dx of [-36, -30, 22, 28]) for (let k = 0; k < 6 * s; k++) g.P(x + dx * s + (k % 2), y + 3 - k, g.LT(k > 4 * s ? '#8a6a3a' : '#5e7a3a', FR));
  house(L, x + 34 * s, y - 2, o, { scale: 0.45, front: 14, wallH: 12, roofH: 14, depth: 12, wallF: MAT.logs, wallS: MAT.logs, roof: MAT.shingle, doorW: 3, doorH: 8 });
};
D.bewaesserung = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(42 * s), 9, (xx, yy) => (Math.abs(yy) % 4 === 0 ? '#5a4430' : N4.noise(xx * 0.4, yy) > 0.6 ? '#7a9a3a' : '#6b8a3a'));
  for (const r of [-4, 0, 4]) for (let i = -38 * s; i <= 38 * s; i++) g.P(x + i, y + r, lit(hex(N4.noise(i * 0.2, r) > 0.6 ? '#7ab0d8' : '#3a5a8a'), 0, -0.8, 0.6, 2, g.ls));
  for (let k = -6; k <= 6; k++) g.P(x - 30 * s, y + k, lit(hex('#3a5a8a'), 0, -0.8, 0.6, 2, g.ls));
  const sx = x - 30 * s; pole(g, Math.round(sx - 4 * s), y + 6, Math.round(10 * s)); pole(g, Math.round(sx + 4 * s), y + 6, Math.round(10 * s));
  for (let k = 0; k < 6 * s; k++) for (let i = -4 * s; i <= 4 * s; i++) g.P(sx + i, y + 2 - k, g.LT('#7a5634', FR));
  // kleines Wasserrad
  const wx = x + 34 * s, wy = y - 6 * s, r = 6 * s;
  for (let a = 0; a < Math.PI * 2; a += 0.05) { g.P(wx + Math.cos(a) * r, wy + Math.sin(a) * r, g.LT('#5a3e28', FR)); }
  for (let a = 0; a < Math.PI * 2; a += Math.PI / 4) for (let t = 0; t <= r; t++) g.P(wx + Math.cos(a) * t, wy + Math.sin(a) * t, g.LT('#7a5634', FR));
};
D.kornspeicher = (L, x, y, o) => {
  const s = o.s, lift = Math.round(7 * s), pl = MAT.plank('#8a6a4a', '#7a5a3a', '#4a3220');
  const gg = flatG(L, o);
  for (const dx of [-16, -4, 8, 18, 30]) box(gg, Math.round(x + dx * s), y + Math.round(dx * 0.1), Math.round(4 * s), lift + 1, '#767a84', '#a8acb4');
  const g = house(L, x, y - lift, o, { front: 18, wallH: 16, roofH: 24, depth: 28, wallF: (i, k) => pl(i + 30, k), wallS: pl, roof: thatch, gable: (i, k) => pl(i + 30, k), doorW: 4, doorH: 9, doorCol: '#3a2618' });
  for (let k = 0; k < lift; k++) for (let i = -2; i <= 2; i++) g.P(x + i - k * 0.4, y - k, g.LT('#6b4a2e', FR));
};
// ── Holz und Stein ──
D.foersterei = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.9, front: 16, wallH: 13, roofH: 20, depth: 22, wallF: MAT.logs, wallS: MAT.logs, roof: MAT.shingle, gable: (i, k) => MAT.logs(i, k), winS: [{ y: 9, n: 1 }], chim: [12] });
  const s = o.s;
  for (let j = 0; j < 4; j++) for (let r = 0; r < 2; r++) { const cx = x - g.W2 - (8 + j * 7) * s - r * 3, cy = y + r * 4; for (let k = 0; k < 7 * s; k++) { const w = Math.round((7 * s - k) * 0.4); for (let i = -w; i <= w; i++) g.P(cx + i, cy - k, g.LT(k < 2 ? '#5a3e28' : '#40804a', i > 0 ? SD : FR)); } }
};
D.holzplatz = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(42 * s), 8, erde);
  for (const dx of [-22, 14]) {
    const cx = x + dx * s; logStack(g, Math.round(cx - 11 * s), y + 1, Math.round(22 * s), 4, s);
    for (const px of [-12, 12]) pole(g, Math.round(cx + px * s), y + 3, Math.round(18 * s), '#4a3220');
    for (let k = 0; k < 4 * s; k++) for (let i = -15 * s; i <= 15 * s; i++) g.P(cx + i, y - 18 * s - k + Math.round(Math.abs(i) * 0.25), g.LT(MAT.shingle(cx + i, y - k), [0, -0.8, 0.5]));
  }
};
D.steinbruch = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(44 * s), 9, (xx, yy) => (N4.noise(xx * 0.3, yy) > 0.5 ? '#8a8478' : '#7a7468'));
  // drei Abbaustufen im hellen Fels, hinten hoch, vorne niedrig; Grasnarbe oben, Leiter an der Wand
  for (let st = 0; st < 3; st++) {
    const w = (34 - st * 6) * s, h = (13 + (2 - st) * 9) * s, yb = y - (2 - st) * 5 * s, mx = x - (14 - st * 2) * s;
    for (let i = -Math.round(w); i <= Math.round(w); i++) {
      const rand = Math.min(1, (w - Math.abs(i)) / (7 * s)), top = Math.round(h * (0.35 + 0.65 * rand) + 4 * s * N3.noise(i * 0.12, st * 3.1));
      for (let k = 0; k < top; k++) { const kl = N4.noise(Math.floor(i / 5) + st * 9, Math.floor(k / 4)), fuge = k % 4 === 0 || (i + (Math.floor(k / 4) % 2) * 3) % 7 === 0; g.P(Math.round(mx) + i, Math.round(yb) - k, g.LT(k > top - 2 ? (st === 0 ? '#5e7a3a' : '#c0b8a4') : fuge ? '#7a7468' : kl > 0.6 ? '#b4ac9a' : kl > 0.3 ? '#a09886' : '#8a8478', i > w * 0.45 ? SD : [0.5, -0.15, 0.8])); }
    }
  }
  for (let k = 0; k < 20 * s; k++) { const lx = Math.round(x - 26 * s + k * 0.15); g.P(lx, y - 3 - k, g.LT('#6b4b2e', FR)); g.P(lx + 4, y - 3 - k, g.LT('#6b4b2e', FR)); if (k % 3 === 0) for (let q = 1; q < 4; q++) g.P(lx + q, y - 3 - k, g.LT('#8a6440', FR)); }
  stones(g, x + 10 * s, y + 3, s, [[0, 0, 6, 5], [7, 0, 6, 5], [3, 5, 6, 4], [16, 0, 5, 4]]);
  const kx = x + 30 * s; pole(g, Math.round(kx), y + 2, Math.round(26 * s), '#5a3e28');
  for (let t = 0; t < 18 * s; t++) g.P(kx - t, y - 26 * s + t * 0.15, g.LT('#5a3e28', FR));
  for (let k = 0; k < 12 * s; k++) g.P(kx - 16 * s, y - 24 * s + k, g.LT('#9a8a6a', FR));
};
D.lehmgrube = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(40 * s), 9, erde);
  patch(g, x - 6 * s, y + 1, Math.round(24 * s), 6, (xx, yy) => (N4.noise(xx * 0.4, yy * 0.7) > 0.5 ? '#9a6a42' : '#8a5a36'));
  for (const [dx, h] of [[22, 6], [30, 4]]) dome(g, x + dx * s, y, Math.round(5 * s), Math.round(h * s), () => '#a07040');
  const h2 = house(L, x - 30 * s, y - 2, o, { scale: 0.5, front: 14, wallH: 10, roofH: 12, depth: 14, wallF: MAT.logs, wallS: MAT.logs, roof: MAT.shingle, door: false });
};
D.ziegelei = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 18, wallH: 15, roofH: 20, depth: 26, wallF: (i, k) => brick(i + 40, k), wallS: brick, roof: MAT.shingle, gable: (i, k) => brick(i + 40, k + 20), winS: [{ y: 10, n: 1 }] });
  const s = g.s, kx = x - g.W2 - 14 * s;
  dome(g, kx, y, Math.round(11 * s), Math.round(12 * s), (xx, yy) => brick(xx + 40, -yy));
  glow(g, kx - 1, y - 2, o, 3, 2); chim(o, kx, y - 12 * s);
  for (let r = 0; r < 3; r++) box(g, Math.round(x + g.W2 + 22 * s - r * 2), y - r * 3, Math.round(8 * s), 3, '#b84a32', '#c85a40');
};
D.erzgrube = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  dome(g, x - 8 * s, y, Math.round(34 * s), Math.round(26 * s), (xx, yy) => (yy < -20 * s ? (N3.noise(xx * 0.3, yy * 0.3) > 0.5 ? '#5e7a3a' : '#4a6632') : N3.noise(xx * 0.2, yy * 0.3) > 0.5 ? '#7a7468' : '#6a6458'));
  for (let k = 0; k < 14 * s; k++) for (let i = -6 * s; i <= 6 * s; i++) g.P(x - 8 * s + i, y - k, g.LT(Math.abs(i) > 4.5 * s || k > 12.5 * s ? '#5a3e28' : '#1e1c1e', FR));
  for (let i = 0; i < 40 * s; i++) { g.P(x - 8 * s + i, y + 1, g.LT('#4a4a4a', TP)); g.P(x - 8 * s + i, y + 3, g.LT('#4a4a4a', TP)); if (i % 4 === 0) { g.P(x - 8 * s + i, y + 2, g.LT('#5a3e28', TP)); } }
  const wx = x + 20 * s; box(g, Math.round(wx), y, Math.round(10 * s), Math.round(6 * s), '#5a3e28', '#8a5a36');
  for (let i = 1; i < 9 * s; i++) g.P(wx + i, y - 6 * s, g.LT(N3.noise(i, 3) > 0.5 ? '#8a5a4a' : '#6a6a72', TP));
};
// Eigene Dächer je Handwerk, damit man die Werkstätten schon von Weitem auseinanderhält
const schindeln = (a, b, fuge, hoch = 4) => (xx, yy) => (Math.floor(yy) % hoch === 0 ? fuge : N4.noise(xx * 0.4, Math.floor(yy / hoch)) > 0.5 ? a : b);
const DACH = {
  halbfertig: (xx, yy, i = 0) => (i > 17 ? ((i % 6) < 2 || Math.floor(yy) % 9 === 0 ? '#ae9468' : '#2a2016') : schindeln('#ae9468', '#9f835a', '#8a6440')(xx, yy)), // frisches Holz, hinten noch offene Sparren
  reet: (xx, yy) => (N4.noise(xx * 1.1, yy * 0.22) > 0.55 ? '#86846c' : N4.noise(xx * 0.9, yy * 0.2) > 0.35 ? '#706e58' : '#585644'),
  ziegelrot: schindeln('#7c4638', '#703e32', '#50281f', 3),
  gruen: schindeln('#4e5c42', '#465339', '#313a29'),
  dunkel: schindeln('#5a4638', '#4e3c30', '#33261e'),
  blau: schindeln('#46565e', '#3e4c54', '#2b363c', 3),
};
KIT_COLORS.push('#ae9468', '#9f835a', '#86846c', '#706e58', '#585644', '#7c4638', '#703e32', '#4e5c42', '#465339', '#313a29', '#5a4638', '#4e3c30', '#46565e', '#3e4c54');
D.zimmerei = (L, x, y, o) => {
  const post = (i, k, W2) => (Math.abs(i) > W2 - 2 || Math.abs(i) < 1 || k > 13 ? '#7a5634' : '#241a12');
  const g = house(L, x, y, o, { front: 22, wallH: 16, roofH: 20, depth: 34, wallF: post, wallS: (i, k) => (i % 12 < 2 || k > 13 ? '#7a5634' : '#2a2016'), roof: DACH.halbfertig, gable: () => '#6b4b2e', door: false });
  const s = g.s, ax = x - g.W2 - 22 * s;
  for (let t = 0; t <= 18 * s; t++) { g.P(ax - 12 * s + t * 0.66, y - t, g.LT('#c9a26a', FR)); g.P(ax + 12 * s - t * 0.66, y - t, g.LT('#c9a26a', FR)); }
  for (let i = -8 * s; i <= 8 * s; i++) g.P(ax + i, y - 6 * s, g.LT('#a8804a', FR));
  logs(g, x + g.W2 + 26 * s, y + 3, s * 0.8, 2);
};
D.pechsiederei = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.8, front: 15, wallH: 11, roofH: 18, depth: 18, wallF: MAT.logs, wallS: MAT.logs, roof: MAT.shingle, gable: (i, k) => MAT.logs(i, k) });
  const s = o.s, cx = x - g.W2 - 14 * s;
  for (const dx of [-7, 7]) pole(g, Math.round(cx + dx * s), y, Math.round(12 * s));
  for (let i = -7 * s; i <= 7 * s; i++) g.P(cx + i, y - 12 * s, g.LT('#4a3220', TP));
  dome(g, cx, y - 2, Math.round(5 * s), Math.round(5 * s), () => '#383430'); glow(g, cx - 2, y, o, 4, 1); chim(o, cx, y - 8 * s);
  barrel(g, x + g.W2 + 22 * s, y + 1, s); barrel(g, x + g.W2 + 28 * s, y + 1, s);
};
// ── Handwerk und Waren ──
D.seilerei = (L, x, y, o) => {
  const g = house(L, x + 14 * o.s, y, o, { scale: 0.8, front: 14, wallH: 11, roofH: 16, depth: 56, wallF: timberFront, wallS: timberSide, roof: DACH.reet, gable: gable('#8d775c'), winS: [{ y: 7, n: 3, gap: 16 }] });
  const s = o.s;
  for (const dx of [-40, -26, -12]) pole(g, Math.round(x + dx * s), y + 3, Math.round(10 * s));
  for (let i = -40 * s; i <= 0; i++) { g.P(x + i, y - 8 * s + Math.round(Math.sin(i * 0.15)), g.LT('#c8a070', FR)); g.P(x + i, y - 6 * s + Math.round(Math.sin(i * 0.15 + 1)), g.LT('#a07a4a', FR)); }
};
D.korbflechterei = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.8, front: 15, wallH: 12, roofH: 19, depth: 18, wallF: MAT.plasterF, wallS: MAT.plasterS, gable: gable('#c8bca4'), winS: [{ y: 8, n: 1 }] });
  const s = o.s;
  for (const [dx, dy, r] of [[-28, 0, 4], [-19, 1, 3], [-11, 0, 4], [-21, -4, 3]]) dome(g, Math.round(x + dx * s), Math.round(y + dy), Math.round(r * s), Math.round(r * s * 0.8), (xx, yy) => ((xx + yy + 40) % 2 ? '#c8a070' : '#9a7a5a'));
  for (let j = 0; j < 3; j++) for (let k = 0; k < 12 * s; k++) g.P(x + g.W2 + (20 + j * 2) * s, y - k, g.LT('#8a7a4a', FR));
};
D.tischlerei = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.95, front: 17, wallH: 15, roofH: 22, depth: 24, wallF: timberFront, wallS: timberSide, roof: DACH.ziegelrot, gable: gable('#8d775c'), winF: [[9, 11]], winS: [{ y: 11, n: 1 }], chim: [16] });
  const s = g.s, tx = x - g.W2 - 20 * s;
  for (let i = 0; i < 12 * s; i++) g.P(tx + i, y - 6 * s, g.LT('#a8804a', TP));
  for (const dx of [1, 10]) for (let k = 0; k < 6 * s; k++) g.P(tx + dx * s, y - k, g.LT('#6b4a2e', FR));
  box(g, Math.round(tx + 14 * s), y, Math.round(5 * s), Math.round(5 * s), '#8a5a32', '#a8804a');
  for (let r = 0; r < 3; r++) for (let i = 0; i < 14 * s; i++) g.P(x + g.W2 + 20 * s + i - r, y - r * 2, g.LT(r % 2 ? '#d8b878' : '#b8945a', TP));
};
D.faerberei = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.9, front: 16, wallH: 14, roofH: 21, depth: 22, wallF: MAT.plasterF, wallS: MAT.plasterS, gable: gable('#c8bca4'), winS: [{ y: 10, n: 1 }] });
  const s = o.s;
  rack(g, x - g.W2 - 34 * s, y, s, ['#c04040', '#3a5a8a', '#e0d050'], 9);
  for (const [dx, c] of [[24, '#7a6a9a'], [32, '#c04040']]) { const cx = x + g.W2 + dx * s; for (let k = 0; k < 5 * s; k++) for (let i = -3 * s; i <= 3 * s; i++) g.P(cx + i, y - k, g.LT(k > 4 * s - 1 ? c : '#6b4a2e', k > 4 * s - 1 ? TP : FR)); }
};
D.kuerschnerei = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.9, front: 16, wallH: 13, roofH: 21, depth: 22, wallF: MAT.logs, wallS: MAT.logs, roof: DACH.dunkel, gable: (i, k) => MAT.logs(i, k), winS: [{ y: 9, n: 1 }] });
  rack(g, x - g.W2 - 34 * o.s, y, o.s, ['#d8d4c8', '#7a6a5a', '#a07040'], 9);
};
D.glashuette = (L, x, y, o) => {
  const g = house(L, x + 10 * o.s, y, o, { front: 17, wallH: 15, roofH: 18, depth: 26, base: '#5f6470', wallF: stoneW, wallS: MAT.stone, roof: MAT.slate, gable: gableOf(MAT.stone), ridge: '#2e333c', winS: [{ y: 10, n: 1 }] });
  const s = o.s, tx = x - 22 * s;
  const t = tower(L, tx, y, o, { r: 10, rTop: 5, h: 34, roofH: 4, wall: (i, k) => brick(i + 30, k), roof: () => '#383430' });
  glow(g, tx - 2, y - 3, o, 5, 3); chim(o, tx, t.top - 2); chim(o, tx + 1, t.top - 4);
  for (const dx of [26, 30, 34]) { const cx = x + 10 * s + g.W2 + dx * s; for (let k = 0; k < 4; k++) g.P(cx, y - k, g.LT(k > 1 ? '#7ad0a0' : '#5a9a7a', FR)); }
};
D.werkzeugmacherei = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.9, front: 16, wallH: 13, roofH: 18, depth: 22, base: '#5f6470', wallF: stoneW, wallS: MAT.stone, roof: MAT.shingle, gable: gableOf(MAT.stone), winS: [{ y: 9, n: 1 }], chim: [14], chimCol: '#767a84' });
  const s = g.s, wx = x - g.W2 - 14 * s, wy = y - 6 * s, r = 5 * s;
  for (let yy = -r; yy <= r; yy++) for (let xx = -r; xx <= r; xx++) { const dd = Math.hypot(xx, yy); if (dd <= r) g.P(wx + xx, wy + yy, g.LT(dd > r - 1.2 ? '#5a5e66' : dd < 1.2 ? '#4a3220' : '#a8acb4', FR)); }
  for (let k = 0; k < 6 * s; k++) { g.P(wx - 3, y - k, g.LT('#5a3e28', FR)); g.P(wx + 3, y - k, g.LT('#5a3e28', FR)); }
  const rx = x + g.W2 + 20 * s; for (let i = 0; i < 14 * s; i++) g.P(rx + i, y - 10 * s, g.LT('#4a3220', TP));
  for (let j = 0; j < 4; j++) for (let k = 0; k < 8 * s; k++) g.P(rx + (2 + j * 3.5) * s, y - 10 * s + k, g.LT(k > 6 * s ? '#a8acb4' : '#6b4a2e', FR));
};
D.bognerei = (L, x, y, o) => {
  const g = house(L, x, y, o, { scale: 0.9, front: 16, wallH: 13, roofH: 21, depth: 22, wallF: timberFront, wallS: timberSide, roof: DACH.gruen, gable: gable('#8d775c'), winS: [{ y: 9, n: 1 }] });
  const s = g.s, bx = x - g.W2 - 26 * s;
  for (let j = 0; j < 3; j++) { const cx = bx + j * 6 * s; for (let k = 0; k < 16 * s; k++) { const off = Math.round(Math.sin((k / (16 * s)) * Math.PI) * 3 * s); g.P(cx + off, y - 2 - k, g.LT('#8a5a32', FR)); g.P(cx, y - 2 - k, g.LT('#d8d4c8', FR)); } }
  target(g, x + g.W2 + 28 * s, y, s);
};
D.salzsiede = (L, x, y, o) => {
  const wall = (i, k, W2, wallH) => (k < 6 ? MAT.stone(i + 40, k) : timberFront(i, k, W2, wallH));
  const g = house(L, x, y, o, { front: 18, wallH: 14, roofH: 20, depth: 38, wallF: wall, wallS: (i, k, wallH) => (k < 6 ? MAT.stone(i, k) : timberSide(i, k, wallH)), roof: DACH.reet, gable: gable('#8d775c'), winS: [{ y: 10, n: 2, gap: 16 }], chim: [10, 26] });
  const s = g.s;
  for (const dx of [-26, -12]) { const cx = x - g.W2 + dx * s; box(g, Math.round(cx - 5 * s), y + 1, Math.round(10 * s), Math.round(4 * s), '#767a84', '#8a8e96'); for (let i = -6 * s; i <= 6 * s; i++) { g.P(cx + i, y - 4 * s, g.LT('#3a3a3a', FR)); g.P(cx + i, y - 4 * s - 1, g.LT(N3.noise(i, dx) > 0.3 ? '#f0f0f0' : '#d8d4c8', TP)); } glow(g, cx - 1, y - 1, o, 3, 1); chim(o, cx, y - 6 * s); }
};
D.ruestkammer = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 19, wallH: 18, roofH: 18, depth: 28, base: '#5f6470', wallF: stoneW, wallS: MAT.stone, roof: MAT.slate, gable: gableOf(MAT.stone), ridge: '#2e333c', doorW: 5, doorH: 11, doorCol: '#3a2618', winS: [{ y: 12, n: 1 }] });
  const s = g.s;
  for (const [dx, col] of [[-12, '#8a3a2a'], [12, '#3a5a8a']]) for (let yy = -4; yy <= 4; yy++) for (let xx = -3; xx <= 3; xx++) if (Math.abs(xx) + Math.max(0, yy) * 0.7 <= 3.4) g.P(x + dx * s + xx, y - 13 * s + yy, g.LT(xx === 0 || yy === 0 ? '#d8c060' : col, FR));
  const rx = x - g.W2 - 18 * s; for (let j = 0; j < 4; j++) for (let k = 0; k < 18 * s; k++) g.P(rx + j * 3, y - k, g.LT(k > 15 * s ? '#b4b8c0' : '#6b4b2e', FR));
  for (let i = -2; i < 14; i++) g.P(rx + i, y - 8 * s, g.LT('#4a3220', TP));
};
// ── Gemeinschaft ──
D.badehaus = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 19, wallH: 15, roofH: 22, depth: 30, wallF: MAT.plasterF, wallS: MAT.plasterS, roof: DACH.blau, gable: gable('#c8bca4'), winF: [[10, 11]], winS: [{ y: 11, n: 2 }], doorCol: '#3a5a6a' });
  const s = g.s; for (const off of [8, 20]) chim(o, x + g.W2 + off * s, g.peakY + 4 * s - off * s * g.dd);
  const tx = x - g.W2 - 14 * s;
  for (let k = 0; k < 6 * s; k++) for (let i = -6 * s; i <= 6 * s; i++) g.P(tx + i, y - k, g.LT(k % Math.max(2, Math.round(3 * s)) === 0 ? '#4a4a4a' : '#8a5a32', i > 0 ? SD : FR));
  for (let i = -5 * s; i <= 5 * s; i++) g.P(tx + i, y - 6 * s, g.LT('#7ab0d8', TP));
  chim(o, tx, y - 7 * s);
};
D.festwiese = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(46 * s), 10, gras);
  const mx = x - 4 * s; pole(g, Math.round(mx), y, Math.round(40 * s), '#7a5634');
  for (let a = 0; a < 6; a++) { const col = ['#c04040', '#3a5a8a', '#e0d050', '#40804a', '#f0e8d0', '#7a6a9a'][a]; for (let t = 0; t < 22 * s; t++) g.P(mx + Math.sin(a) * t * 0.9, y - 38 * s + t, g.LT(col, FR)); }
  for (let yy = -3; yy <= 3; yy++) for (let xx = -3; xx <= 3; xx++) if (xx * xx + yy * yy < 9) g.P(mx + xx, y - 40 * s + yy, g.LT('#40804a', FR));
  for (const dx of [16, 30]) { for (let i = 0; i < 10 * s; i++) g.P(x + dx * s + i, y + 2 - 5 * s, g.LT('#a8804a', TP)); for (const px of [1, 9]) for (let k = 0; k < 5 * s; k++) g.P(x + dx * s + px * s, y + 2 - k, g.LT('#6b4a2e', FR)); }
  const fx = x - 26 * s; for (let i = -4; i <= 4; i++) g.P(fx + i, y + 3, g.LT('#5a5a5a', TP)); glow(g, fx - 1, y + 2, o, 3, 2); chim(o, fx, y - 2);
};
D.dorfbrunnen = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(26 * s), 7, (xx, yy) => (N4.noise((x + xx) * 0.35, (y + yy) * 0.6) > 0.6 ? '#9a968c' : '#86827a'));
  const r = 9 * s;
  for (let k = 0; k < 7 * s; k++) for (let i = -r; i <= r; i++) g.P(x + i, y - k, g.LT(MAT.stone(i + 30, k), [i / r, 0, 0.8]));
  for (let i = -r + 2; i <= r - 2; i++) g.P(x + i, y - 7 * s, g.LT('#2e4a6a', TP));
  for (const dx of [-r, r]) pole(g, Math.round(x + dx), Math.round(y - 6 * s), Math.round(14 * s));
  for (let k = 0; k < 7 * s; k++) { const half = 1 + (r + 3) * (k / (7 * s)); for (let i = -half; i <= half; i++) g.P(x + i, y - 26 * s + k, g.LT(MAT.shingle(x + i, k), [i < 0 ? -0.6 : 0.6, -0.5, 0.5])); }
  for (let k = 0; k < 7 * s; k++) g.P(x + 2, y - 19 * s + k, g.LT('#9a8a6a', FR));
  box(g, Math.round(x + 1), Math.round(y - 11 * s), Math.round(3 * s), Math.round(3 * s), '#7a5634');
};
D.kraeutergarten = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(32 * s), 8, erde);
  beds(g, Math.round(x - 26 * s), y + 5, Math.round(36 * s), 3, s, ['#b07ad0', '#e0b030', '#f0e8d0']);
  rack(g, x + 14 * s, y, s, ['#6b8a3a', '#8a9a4a'], 7);
};
D.dorfschule = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 19, wallH: 16, roofH: 22, depth: 30, wallF: timberFront, wallS: timberSide, roof: DACH.ziegelrot, gable: gable('#8d775c'), winF: [[-12, 12], [10, 12]], winS: [{ y: 12, n: 2 }] });
  const s = g.s, bx = x + Math.round(4 * s), by = g.peakY - Math.round(2 * s * g.dd);
  for (const dx of [-3, 3]) for (let k = 0; k < 8 * s; k++) g.P(bx + dx * s, by - k, g.LT('#5a3e28', FR));
  dome(g, bx, by - 3 * s, Math.round(2 * s), Math.round(3 * s), () => '#c8a040');
  for (let k = 0; k < 4 * s; k++) { const half = 5 * s - k; for (let i = -half; i <= half; i++) g.P(bx + i, by - 8 * s - k, g.LT('#4a3424', [i < 0 ? -0.6 : 0.6, -0.5, 0.5])); }
  box(g, Math.round(x - g.W2 - 16 * s), y, Math.round(10 * s), Math.round(8 * s), '#2e3430', '#5a3e28');
};
D.bibliothek = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 19, wallH: 24, roofH: 22, depth: 30, base: '#5f6470', wallF: stoneW, wallS: MAT.stone, roof: MAT.slate, gable: gableOf(MAT.stone), ridge: '#2e333c', doorCol: '#4a3220', chim: [24], chimCol: '#767a84' });
  const s = g.s;
  for (const dx of [-13, -5, 5, 13]) for (let k = 0; k < 10 * s; k++) for (let i = 0; i < 3 * s; i++) { if (k === Math.round(10 * s) - 1 && (i === 0 || i === Math.round(3 * s) - 1)) continue; g.P(x + dx * s + i - 1, y - 9 * s - k, o.night ? hex('#ffcf74') : g.LT('#2a3a4a', FR)); }
  o.info.windows.push([x - 12 * s, y - 13 * s], [x + 12 * s, y - 13 * s]);
  tower(L, x - g.W2 - 10 * s, y, o, { r: 7, rTop: 7, h: 38, roofH: 18, wall: (i, k) => MAT.stone(i + 30, k), roof: MAT.slate });
};
D.spielmannsbuehne = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(32 * s), 7, gras);
  box(g, Math.round(x - 18 * s), y, Math.round(36 * s), Math.round(6 * s), '#7a5634', '#a37a50');
  for (const dx of [-18, 17]) pole(g, Math.round(x + dx * s), Math.round(y - 6 * s), Math.round(18 * s), '#5a3e28');
  for (let k = 0; k < 6 * s; k++) for (let i = -20 * s; i <= 19 * s; i++) g.P(x + i, y - 24 * s - k + Math.round(k * 0.4), g.LT(Math.floor((i + 60) / 4) % 2 ? '#c04040' : '#e0d050', [0, -0.7, 0.6]));
  barrel(g, x + 24 * s, y + 2, s);
};
D.gerichtslinde = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(30 * s), 8, gras);
  for (let a = 0; a < Math.PI * 2; a += 0.08) g.P(x + Math.cos(a) * 24 * s, y + Math.sin(a) * 6, g.LT('#8a8e96', TP));
  tree(g, x, y - 2, s * 1.4, null, 14);
  box(g, Math.round(x + 8 * s), y + 2, Math.round(10 * s), Math.round(5 * s), '#8a8e96', '#a8acb4');
  for (const dx of [-20, 18]) for (let i = 0; i < 8 * s; i++) g.P(x + dx * s + i, y + 4 - 3 * s, g.LT('#a8804a', TP));
};
D.turnierplatz = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(46 * s), 10, (xx, yy) => (N4.noise(xx * 0.4, yy * 0.6) > 0.5 ? '#c8b080' : '#b8a070'));
  for (let i = -36 * s; i <= 36 * s; i++) { g.P(x + i, y - 4 * s, g.LT('#8a5a32', FR)); if (Math.round(i) % Math.round(8 * s) === 0) for (let k = 0; k < 5 * s; k++) g.P(x + i, y - k, g.LT('#5a3e28', FR)); }
  for (const [dx, col] of [[-30, '#3a5a8a'], [30, '#c04040']]) { const cx = x + dx * s; for (let k = 0; k < 16 * s; k++) { const w = Math.round((16 * s - k) * 0.6); for (let i = -w; i <= w; i++) g.P(cx + i, y - 8 * s - k, g.LT(Math.floor((i + 40) / 3) % 2 ? col : '#f0e8d0', i > 0 ? SD : FR)); } flag(g, cx, y - 22 * s, s, col, 10); }
};
// ── Schutz ──
D.torhaus = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 20, wallH: 24, roofH: 16, depth: 26, base: '#5f6470', wallF: stoneW, wallS: MAT.stone, roof: MAT.slate, gable: gableOf(MAT.stone), ridge: '#2e333c', doorW: 8, doorH: 16, doorCol: '#1e1c1e', winF: [[-14, 20], [10, 20]] });
  const s = g.s;
  for (let k = 0; k < 15 * s; k++) for (let i = -8 * s; i <= 8 * s; i++) if (Math.round(i) % 3 === 0 || Math.round(k) % 4 === 0) g.P(x + i, y - 3 - k, g.LT('#5a5a62', FR));
  for (const dx of [-1, 1]) tower(L, x + dx * (g.W2 + 8 * s) + (dx > 0 ? 20 * s : 0), y + (dx > 0 ? -8 * s : 0), o, { r: 7, rTop: 7, h: 34, roofH: 14, wall: (i, k) => MAT.stone(i + 30, k), roof: MAT.slate });
};
D.steinturm = (L, x, y, o) => {
  const t = tower(L, x, y, o, { r: 12, rTop: 11, h: 56, roofH: 2, wall: (i, k) => MAT.stone(i + 30, k), roof: () => '#4f535c' });
  const s = t.s;
  for (let j = -3; j <= 3; j++) if (j % 2 === 0) for (let k = 0; k < 5 * s; k++) for (let i = 0; i < 4 * s; i++) t.P(x + j * 3.5 * s + i - 2 * s, t.base - k, t.LT(MAT.stone(i, k), [j / 4, 0, 0.8]));
  for (const dy of [22, 40]) for (let k = 0; k < 5 * s; k++) t.P(x + 1, y - dy * s - k, o.night ? hex('#ffcf74') : t.LT('#1e1c1e', [0, 0, 1]));
  o.info.windows.push([x, y - 24 * s]);
  for (let k = 0; k < 10 * s; k++) for (let i = -3 * s; i < 3 * s; i++) t.P(x + i, y - 3 - k, t.LT('#3a2a1e', [0, 0, 1]));
};
D.schiessplatz = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  patch(g, x, y, Math.round(44 * s), 9, gras);
  for (const dx of [-30, -12, 6]) target(g, x + dx * s, y - 2, s);
  house(L, x + 30 * s, y, o, { scale: 0.55, front: 14, wallH: 12, roofH: 14, depth: 14, wallF: MAT.logs, wallS: MAT.logs, roof: MAT.shingle, doorW: 3, doorH: 8 });
  for (let i = -36 * s; i <= 14 * s; i += 2) g.P(x + i, y + 6, g.LT('#f0e8d0', TP));
};
D.wassergraben = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s;
  for (let a = Math.PI * 1.05; a < Math.PI * 1.95; a += 0.004) for (let t = -5 * s; t <= 5 * s; t++) { const rx = 50 * s + t, ry = 11 * s + t * 0.4; g.P(x + Math.cos(a) * rx, y + 2 + Math.sin(a) * ry * -1, lit(hex(Math.abs(t) > 4 * s ? '#6a5a40' : N4.noise(a * 30, t) > 0.65 ? '#7ab0d8' : '#2e4a6a'), 0, -0.8, 0.6, 2, g.ls)); }
  for (let a = Math.PI * 1.08; a < Math.PI * 1.92; a += 0.07) { const px = x + Math.cos(a) * 58 * s, py = y + 2 - Math.sin(a) * 13 * s; for (let k = 0; k < 9 * s; k++) g.P(px, py - k, g.LT(k > 7 * s ? '#a37a50' : '#6b4a2e', FR)); }
  for (let i = -6 * s; i <= 6 * s; i++) for (let k = 0; k < 4; k++) g.P(x + i, y + 2 + 11 * s - 2 + k - Math.round(Math.abs(i) * 0.2), g.LT(k === 0 ? '#a37a50' : '#6b4a2e', k === 0 ? TP : FR));
};
D.pferdestall = (L, x, y, o) => {
  const pl = MAT.plank('#8a6a4a', '#7a5a3a', '#4a3220');
  const g = house(L, x, y, o, { front: 19, wallH: 14, roofH: 20, depth: 48, wallF: (i, k) => pl(i + 30, k), wallS: pl, roof: MAT.shingle, gable: (i, k) => pl(i + 30, k), doorW: 6, doorH: 11, doorCol: '#3a2618', winS: [{ y: 9, n: 3, gap: 13 }] });
  const s = g.s, fx0 = Math.round(x - g.W2 - 40 * s), fx1 = Math.round(x - g.W2 - 3 * s);
  fence(g, fx0, fx1, y + 2, s);
  const hx = x - g.W2 - 22 * s, hy = y - 2;
  for (let yy = -4 * s; yy <= 0; yy++) for (let xx = -6 * s; xx <= 6 * s; xx++) if ((xx / (6 * s)) ** 2 + (yy / (4 * s)) ** 2 < 1) g.P(hx + xx, hy - 5 * s + yy, lit(hex('#8a5a32'), xx / (7 * s), yy / (4 * s) - 0.3, 0.7, 2, g.ls));
  for (const dx of [-4, -2, 3, 5]) for (let k = 0; k < 5 * s; k++) g.P(hx + dx * s, hy - k, g.LT('#6a4a2a', FR));
  for (let k = 0; k < 6 * s; k++) for (let i = 0; i < 3 * s; i++) g.P(hx + 5 * s + i + k * 0.5, hy - 7 * s - k, g.LT('#8a5a32', FR));
  for (let k = 0; k < 6 * s; k++) g.P(hx + 5 * s + k * 0.5, hy - 8 * s - k, g.LT('#383430', FR));
};
D.belagerungswerkstatt = (L, x, y, o) => {
  // Offene Fachwerkhalle, davor ein Rammbock auf Rädern unter seinem Schutzdach
  const post = (i, k, W2) => (Math.abs(i) > W2 - 2 || k > 15 ? '#6b4b2e' : (i + 40) % 9 < 2 ? '#5a3e28' : '#a0805a');
  const g = house(L, x, y, o, { front: 24, wallH: 17, roofH: 18, depth: 36, wallF: post, wallS: (i, k) => (i % 10 < 2 || k > 15 ? '#6b4b2e' : '#8a6a42'), roof: MAT.shingle, gable: () => '#6b4b2e', doorW: 12, doorH: 13, doorCol: '#2a1e14' });
  const s = g.s, rx = Math.round(x - g.W2 - 17 * s), ry = Math.round(y + 2);
  // Räder
  for (const dx of [-9, 9]) for (let yy = -3 * s; yy <= 3 * s; yy++) for (let xx = -3 * s; xx <= 3 * s; xx++) { const d = Math.hypot(xx, yy) / (3 * s); if (d <= 1) g.P(rx + dx * s + xx, ry - 3 * s + yy, g.LT(d > 0.7 ? '#3a2a1a' : d < 0.3 ? '#6b4b2e' : '#4a3424', FR)); }
  // Fahrgestell und Schutzdach
  for (let i = -13 * s; i <= 13 * s; i++) for (let k = 0; k < 2 * s; k++) g.P(rx + i, ry - 6 * s - k, g.LT('#5a3e28', FR));
  for (const dx of [-11, 11]) for (let k = 0; k < 10 * s; k++) g.P(rx + dx * s, ry - 8 * s - k, g.LT('#4a3220', FR));
  for (let k = 0; k <= 7 * s; k++) for (let i = -(13 * s - k * 1.6); i <= 13 * s - k * 1.6; i++) g.P(rx + i, ry - 18 * s - k, g.LT(N3.noise((rx + i) * 0.5, k) > 0.5 ? '#8a6a42' : '#7a5a3a', k < 2 ? FR : TP));
  // Rammbaum mit eiserner Spitze
  for (let i = -15 * s; i <= 12 * s; i++) for (let k = -1; k < 3 * s + 1; k++) { const kopf = i < -11 * s; if (!kopf && (k < 0 || k >= 3 * s)) continue; g.P(rx + i, ry - 11 * s - k, g.LT(kopf ? (k < 1 ? '#8a8e96' : '#5f6470') : k === 0 ? '#a8804a' : '#c9a26a', FR)); }
  // Sturmleiter an der Hallenwand
  const lx = Math.round(x + g.W2 + 6 * s);
  for (let k = 0; k < 22 * s; k++) { g.P(lx + k * 0.25, y - k, g.LT('#a8804a', FR)); g.P(lx + 5 * s + k * 0.25, y - k, g.LT('#a8804a', FR)); if (k % Math.max(3, Math.round(4 * s)) === 0) for (let i = 0; i <= 5 * s; i++) g.P(lx + i + k * 0.25, y - k, g.LT('#c9a26a', FR)); }
  logs(g, x + g.W2 + 22 * s, y + 3, s * 0.8, 2);
};
// ── Sonneninseln ──
const lavaM = (i, k) => (k % 4 === 0 || (i + (Math.floor(k / 4) % 2) * 3) % 7 === 0 ? '#3a3232' : N4.noise(i * 0.3, k) > 0.5 ? '#6a5c58' : '#584c4a');
const mauerRing = (g, x, y, rx, ry, s, a0, a1, h = 5) => { for (let a = a0; a < a1; a += 0.5 / rx) { const px = x + Math.cos(a) * rx, py = y + Math.sin(a) * ry; for (let k = 0; k < h * s; k++) g.P(px, py - k, g.LT(k > h * s - 2 ? '#f0e8d4' : lavaM(Math.round(px), k), k > h * s - 2 ? TP : FR)); } };
D.zitrusgarten = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s; patch(g, x, y, Math.round(44 * s), 10, (xx, yy) => (N4.noise(xx * 0.3, yy * 0.5) > 0.5 ? '#a8824e' : '#96703e'));
  mauerRing(g, x, y, 44 * s, 10, s, Math.PI, Math.PI * 2, 7);
  for (const [dx, dy, f] of [[-28, -3, '#f0c040'], [-9, -4, '#f08a30'], [11, -4, '#f0c040'], [29, -2, '#f08a30'], [-19, 5, '#f0c040'], [1, 6, '#f08a30'], [21, 5, '#f0c040']]) tree(g, x + dx * s, y + dy, s, f, 6.5);
  crate(g, x - 40 * s, y + 8, 7 * s, 4 * s); for (let i = 0; i < 5; i++) g.P(x - 39 * s + i * 1.4 * s, y + 7 - 4 * s, g.LT(i % 2 ? '#f08a30' : '#f0c040', TP));
  mauerRing(g, x, y, 44 * s, 10, s, 0.12, 1.25, 4); mauerRing(g, x, y, 44 * s, 10, s, 1.9, Math.PI - 0.12, 4);
};
D.purpurkueche = (L, x, y, o) => {
  const g = house(L, x + 8 * o.s, y, o, { scale: 0.9, front: 17, wallH: 15, roofH: 12, depth: 26, wallF: MAT.plasterF, wallS: MAT.plasterS, gable: gable('#f0e8d4'), winF: [[9, 10]], winS: [{ y: 10, n: 2 }], chim: [16], doorCol: '#3a8a9a' });
  const s = o.s;
  for (const [dx, dy, c] of [[-38, 2, '#a8305a'], [-26, 6, '#c8405a'], [-14, 3, '#7a2048']]) { const cx = x + dx * s, r = 6 * s; for (let k = 0; k < 6 * s; k++) for (let i = -r; i <= r; i++) g.P(cx + i, y + dy - k, g.LT(lavaM(Math.round(i + dx), Math.round(k)), i > r * 0.3 ? SD : FR)); for (let yy = -2.4 * s; yy <= 2.4 * s; yy++) for (let i = -r; i <= r; i++) if ((i / r) ** 2 + (yy / (2.4 * s)) ** 2 < 1) g.P(cx + i, y + dy - 6 * s + yy, g.LT((i / r) ** 2 + (yy / (2.4 * s)) ** 2 > 0.7 ? '#8a7a70' : c, TP)); }
  rack(g, x + g.W2 + 20 * s, y + 3, s, ['#a8305a', '#d8507a', '#7a2048'], 8);
};
D.aschereben = (L, x, y, o) => {
  const g = flatG(L, o), s = o.s; patch(g, x, y, Math.round(46 * s), 12, (xx, yy) => (N4.noise(xx * 0.5, yy * 0.8) > 0.55 ? '#4a4242' : '#383234'));
  for (const [dx, dy] of [[-30, -5], [-11, -6], [9, -6], [29, -5], [-37, 2], [-19, 2], [0, 1], [20, 2], [37, 2], [-27, 8], [-8, 9], [12, 9], [29, 8]]) {
    const cx = x + dx * s, cy = y + dy, rx = 7.5 * s;
    for (let a = Math.PI * 0.95; a < Math.PI * 2.05; a += 0.5 / rx) for (let k = 0; k < 3 * s; k++) g.P(cx + Math.cos(a) * rx, cy + Math.sin(a) * 3 * s - k, g.LT(k > 2 * s - 1 ? '#8a7c76' : '#5e5250', k > 2 * s - 1 ? TP : FR));
    for (let i = -4 * s; i <= 4 * s; i++) for (let k = 0; k < (3.4 - Math.abs(i) / (1.5 * s)) * s; k++) if (N4.noise((cx + i) * 0.7, (cy - k) * 0.9) > 0.32) g.P(cx + i, cy - k, g.LT(k > 1.8 * s ? '#8ab04e' : '#5a8a3a', k > 1.8 * s ? TP : FR));
    for (const i of [-2, 1, 3]) g.P(cx + i * s, cy - s, g.LT('#7a3a6a', FR));
  }
};
D.bootswerft = (L, x, y, o) => {
  const post = (i, k, W2) => (Math.abs(i) > W2 - 2 || k > 15 ? '#4a3424' : '#a0805a');
  const g = house(L, x + 14 * o.s, y, o, { front: 22, wallH: 18, roofH: 13, depth: 34, wallF: post, wallS: MAT.plasterS, gable: gable('#f0e8d4'), doorW: 12, doorH: 14, doorCol: '#2a2420' }), s = g.s;
  // Boot auf Böcken, halb beplankt, daneben Mast, Planken und ein Segel zum Trocknen
  const bx = x - 30 * s, by = y + 4;
  for (const dx of [-12, 10]) for (let k = 0; k < 6 * s; k++) { g.P(bx + dx * s - k * 0.4, by - k, g.LT('#6a4a2e', FR)); g.P(bx + dx * s + k * 0.4, by - k, g.LT('#5a3e28', FR)); }
  for (let k = 0; k < 9 * s; k++) { const w = (13 + k * 0.9 / s * 1.0) * s, v = k / (9 * s); for (let i = -w; i <= w; i++) { const offen = i > 2 * s && v > 0.45 && Math.round(i) % Math.max(3, Math.round(4 * s)) > 1; if (!offen) g.P(bx + i, by - 5 * s - k + Math.abs(i / w) ** 3 * -3 * s, g.LT(Math.round(k) % Math.max(2, Math.round(3 * s)) === 0 ? '#6a4628' : i < 0 ? '#b07a48' : '#96643a', FR)); } }
  for (let k = 0; k < 34 * s; k++) g.P(bx - 2 * s, by - 13 * s - k, g.LT('#6a4a2e', FR));
  for (let k = 0; k < 20 * s; k++) for (let i = 0; i < (20 * s - k) * 0.75; i++) g.P(bx - s + i, by - 18 * s - k, g.LT(Math.round(k / s) % 6 < 1 ? '#e0b050' : '#f4ead0', FR));
  logStack(g, x + g.W2 + 22 * s, y + 5, 22 * s, 3, s);
};
// ── Handel ──
D.kontor = (L, x, y, o) => {
  const g = house(L, x, y, o, { front: 18, wallH: 26, roofH: 24, depth: 30, wallF: timberFront, wallS: timberSide, roof: MAT.shingle, gable: gable('#8d775c'), winF: [[-11, 21], [9, 21], [9, 11]], winS: [{ y: 11, n: 2 }, { y: 21, n: 2 }], chim: [22], doorCol: '#3a2618' });
  const s = g.s, by = g.gy + 2;
  for (let i = 0; i < 10 * s; i++) g.P(x - g.W2 - i, by, g.LT('#4a3220', TP));
  for (let k = 0; k < 12 * s; k++) g.P(x - g.W2 - 9 * s, by + k, g.LT('#9a8a6a', FR));
  crate(g, x - g.W2 - 12 * s, by + 17 * s, 6 * s, 5 * s);
  barrel(g, x - g.W2 - 20 * s, y + 1, s); barrel(g, x - g.W2 - 14 * s, y + 2, s);
};
D.gildenhaus = (L, x, y, o) => {
  const wall = (i, k, W2, wallH) => (k < 10 ? MAT.stone(i + 40, k) : timberFront(i, k, W2, wallH));
  const g = house(L, x, y, o, { front: 26, wallH: 30, roofH: 30, depth: 46, base: '#5f6470', wallF: wall, wallS: (i, k, wallH) => (k < 10 ? MAT.stone(i, k) : timberSide(i, k, wallH)), roof: MAT.slate, gable: gable('#8d775c'), ridge: '#2e333c', winF: [[-18, 25], [-7, 25], [6, 25], [17, 25], [-18, 14], [15, 14]], winS: [{ y: 14, n: 3, gap: 14 }, { y: 25, n: 3, gap: 14 }], chim: [10, 38], doorW: 6, doorH: 13, doorCol: '#3a2618' });
  const s = g.s;
  for (const [dx, col] of [[-12, '#3a5a8a'], [11, '#8a3a2a']]) for (let k = 0; k < 9 * s; k++) for (let i = -2 * s; i <= 2 * s; i++) g.P(x + dx * s + i, y - 15 * s - k + (k > 7 * s ? Math.abs(i) : 0), g.LT(k > 3 * s && k < 5 * s ? '#d8c060' : col, FR));
  flag(g, x - g.W2 - 10 * s, y, s, '#d8c060', 42);
};
