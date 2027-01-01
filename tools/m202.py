# Erzeugt migrations/202_menschen.sql: Bewohner für leere Orte, echte Enden, mehr Nachhall, Durchreisende, Grammatik, zweite Sicherung
import pathlib
from m036 import A, patch, parts as _p
_p.clear()
q = lambda s: "'" + s.replace("'", "''") + "'"
# (Ort, Name, weiblich, Beruf, Herkunft, Geheimnis) – je Ort zwei Leute, Ich-Form, nichts Übernatürliches
N = [l.split('|') for l in '''sonnhafen|Mateo|0|Kaufmann|Mein Großvater hat hier Fische verkauft, mein Vater Netze, ich verkaufe Versprechen auf Lieferung.|Die blaue Tür gehört gar nicht mir. Der Besitzer ist seit vier Jahren auf See, und ich gieße nur die Blumen.
sonnhafen|Rosaria|1|Wäscherin|Ich bin auf der obersten Stufe geboren und arbeite auf der untersten. Dazwischen liegen dreihundert Treppen.|Ich finde in jeder dritten Tasche einen Brief. Gelesen habe ich nur einen.
kalkgrube|Hunold|0|Steinbrecher|Ich bin im Staub geboren. Meine Mutter sagt, ich hätte beim ersten Schrei gehustet.|Ich höre auf dem linken Ohr nichts mehr. Dem Vormann habe ich es nicht gesagt.
kalkgrube|Trude|1|Magd|Ich kam wegen eines Mannes und blieb wegen der Ziegen.|Im alten Stollen wachsen die besten Pilze. Das sage ich sonst keinem.
traubenhang|Veit|0|Obstbauer|Meine Reben hat mein Urgroßvater gesetzt. Ich schneide sie nur und hoffe, dass er nicht hinsieht.|Der berühmte Jahrgang, von dem alle reden, war zur Hälfte aus Torfhude.
traubenhang|Annerl|1|Käserin|Ich bin die Jüngste von neun. Zum Wein kam ich erst, als die Großen satt waren.|Ich mag gar keinen Wein. Ich nippe und nicke.
klippennest|Pelle Einohr|0|Koch|Ich bin als blinder Passagier gekommen und als Koch geblieben. Keiner hat je gefragt.|Mein Ohr ist noch dran. Es ist unter der Mütze, und die Geschichte dazu ist zu gut.
klippennest|Marisol|1|Schneiderin|Ich nähe Flaggen. Alle. Auch die, die es nicht geben sollte.|In jede Flagge nähe ich innen einen kleinen Fisch. Käpten Jorna weiß es nicht.
weidenfurt|Hinnerk|0|Zimmermann|Wir gehören keinem. Das ist viel Arbeit, denn es kommt auch keiner helfen.|Zweimal im Jahr zahle ich dem Förster etwas, damit wir weiter keinem gehören.
weidenfurt|Selma|1|Korbflechterin|Meine Mutter hat geflochten, meine Tochter flicht, und ich halte das alles zusammen.|Mein schönster Korb ist verkauft worden, aus Versehen. Ich suche ihn noch immer.
striegelhof|Arvid|0|Pferdeknecht|Ich konnte striegeln, bevor ich sprechen konnte. Manche sagen, es sei dabei geblieben.|Die alte Stute sollte weg. Sie steht jetzt in meinem Schuppen und frisst mir die Haare vom Kopf.
striegelhof|Jorid|1|Stallbursche|Ich bin als Bursche eingestellt, weil auf dem Zettel nichts anderes stand.|Ich reite nachts die Falben aus, die am Morgen verkauft werden. Damit sie einmal gerannt sind.
sattelgrund|Ragnar Ahle|0|Schuster|Ich wollte Sättel machen wie mein Bruder. Jetzt mache ich Stiefel für die Leute, die von seinen Sätteln fallen.|Mein Bruder ist besser als ich. Das darf er nie erfahren.
sattelgrund|Tilda|1|Gerberin|Man riecht mich, bevor man mich kennt. Wer dann noch bleibt, ist ein guter Mensch.|Ich bade jeden Abend in Rosmarin. Es hilft nicht.
fohlenau|Birger|0|Hirte|Ich habe bei dreihundert Geburten geholfen und mir jeden Namen gemerkt. Von den Pferden.|Meinen Neffen habe ich drei Jahre lang Holger genannt. Er heißt Holm.
fohlenau|Sunniva|1|Heilerin|Ich behandle Pferde. Menschen nur, wenn sie stillhalten.|Das Kraut gegen Kolik hilft auch gegen Liebeskummer. Ich habe es ausprobiert.
langzaum|Orm|0|Fährmann|An der Furt geboren, an der Furt geblieben. Das Meer habe ich gerochen, aber nie gesehen.|Es sind nur zwei Tagesritte bis zum Meer. Ich habe Angst, dass es kleiner ist, als ich denke.
langzaum|Liv|1|Lehrerin|Ich bringe Kindern das Lesen bei. Sie sitzen dabei auf dem Pferd, anders geht es nicht.|Die schlechteste Schülerin ist die Frau vom Dorfältesten. Wir üben heimlich.
windruh|Halvard|0|Schneiderin|Filz walken ist Frauenarbeit, haben sie gesagt. Dann war der Winter kalt, und meine Stiefel waren warm.|Ich singe beim Walken. Wenn jemand kommt, tue ich so, als hätte ich gehustet.
windruh|Embla|1|Weberin|Wir sind hierher gezogen, weil meiner Mutter der Hut weggeflogen war. Bei Windruh hat sie ihn eingeholt.|Den Hut gibt es noch. Ich trage ihn, wenn keiner da ist.
grasmeer|Sten|0|Bauer|Wer hier wohnt, mäht. Wer nicht mäht, findet sein Haus nicht mehr.|Einmal habe ich drei Tage mein eigenes Haus gesucht. Ich habe gesagt, ich war auf Reisen.
grasmeer|Ylva|1|Bäuerin|Ich bin im Gras geboren, buchstäblich. Meine Mutter wollte nur kurz die Herde zählen.|Auf dem höchsten Heuhaufen liegt ein Brett. Von dort sieht man die Lichter von Falbenstatt.
glockenweide|Kjell|0|Hirte|Ich kenne jede Kuh am Klang. Bei Menschen bin ich mir nie ganz sicher.|Die Glocke der alten Leitkuh hängt über meinem Bett. Ich schlafe schlecht ohne sie.
glockenweide|Solveig|1|Käserin|Mein Käse braucht acht Monate. Ich habe noch nie jemanden getroffen, der so viel Geduld hat wie ein Käse.|Ganz hinten im Keller liegt einer seit elf Jahren. Ich traue mich nicht, ihn anzuschneiden.
heuhagen|Ketil|0|Dachdecker|Ich decke Häuser mit Heu und Heu mit Häusern. Verwechselt habe ich es nur einmal.|In dem Haufen neben der Schmiede wohnt jemand. Ich habe versprochen, nichts zu sagen.
heuhagen|Gro|1|Geflügelmagd|Meine Hühner legen, wo sie wollen. Ich bin eigentlich Sucherin von Beruf.|Eine Henne legt immer auf die Steilküste. Die Möwen und ich haben eine Abmachung.
kiebitzkoog|Fiete|0|Lehmstecher|Ich halte die Gräben gerade. Sie wollen das nicht, aber ich bin sturer.|Ein Graben hat einen Knick, weil da ein Kiebitz brütete. Im Plan steht: Bodenverhältnisse.
kiebitzkoog|Antje|1|Käserin|Butter ist Arbeit, sagt meine Oma. Käse ist Arbeit, die wartet.|Ich war noch nie in Wehrhaven. Ich sage immer, ich hätte keine Zeit.
moorhain|Gundula|1|Kräuterfrau|Das Moor hat mich aufgezogen. Meine Mutter hat auch geholfen.|Gegen das meiste hilft Tee und jemand, der sich dazusetzt. Den Tee könnte man weglassen.
moorhain|Iwein|0|Förster|Ich bin als Kind im Moor verloren gegangen und hier wieder aufgetaucht. Man hat mich behalten.|Irgendwo sucht mich vielleicht noch jemand. Ich weiß nicht, ob ich gefunden werden will.
lauterquell|Svanja|1|Händler|Mein Großvater hat Salz über den Pass getragen, ich lasse es den Maulesel tun.|Der Maulesel kennt den Weg besser als ich. Ich gehe nur nebenher, damit es nach etwas aussieht.
lauterquell|Aegir|0|Wirt|Wer über den Pass kommt, bekommt Suppe. Danach fragen wir, wer er ist.|Es ist seit neun Jahren derselbe Topf Suppe. Ich fülle nur nach.
morgendeich|Tjark|0|Lehmstecher|Wer nicht deichen will, muss weichen. Mein Vater hat es gesagt, und dann ist er hundertmal hinausgegangen.|Ich kann nicht schwimmen. Hier kann es keiner, aber nur ich gebe es zu.
morgendeich|Geeske|1|Hirte|Die Schafe halten den Deich fest. Ich halte die Schafe fest. So ist hier alles geordnet.|Ich sehe jeden Morgen als Erste im ganzen Land die Sonne. Manchmal sage ich ihr, sie soll noch warten.
reetwarf|Okko|0|Dachdecker|Ich habe auf jedem Dach von hier bis Brandenstein gesessen. Auf dem eigenen regnet es durch.|In jedes Dach stecke ich einen Halm verkehrt herum. Ich finde meine Dächer überall wieder.
reetwarf|Fenja|1|Fischerin|Auf der Warf kennt jeder jeden Schritt vom anderen. Darum fahre ich so gern hinaus.|Manchmal nehme ich gar kein Netz mit.
salzwiesen|Enno|0|Salzsieder|Das Meer gibt Salz, man muss ihm nur die Zeit lassen. Leute aus Salzwacht verstehen das nicht.|Die Leute aus Salzwacht kaufen heimlich bei mir.
salzwiesen|Silja|1|Magd|Meine Hände sind vom Salz rau wie Rinde. Dafür ist an mir noch nie etwas verdorben.|Ich spare für ein Stück Seife aus Sonnhafen. Zitrone.
gansewarf|Momme|0|Bauer|Die Gänse waren zuerst hier. Darauf weisen sie uns täglich hin.|Die Leitgans hat im Rat einmal dreimal geschnattert. Wir haben es als Nein gezählt und es war richtig.
gansewarf|Elske Daun|1|Geflügelmagd|Halb Wehrhaven schläft auf meinen Gänsen. Auf den Federn, meine ich.|Ich esse keine Gans. Sag das hier bloß niemandem.
torfhude|Hauke|0|Bauer|Ich steche Torf, seit ich den Spaten heben kann. Tief unten findet man Bäume, älter als jedes Dorf.|Einmal lag da ein Schuh. Ich habe ihn wieder zugedeckt. Irgendwem hat er gehört.
torfhude|Wemke|1|Ziegler|Aus unserem Torf wird Feuer, aus dem Feuer werden Ziegel, und aus den Ziegeln wird Wehrhaven. Gern geschehen.|In einen Ziegel vom Hafentor habe ich meinen Daumen gedrückt. Ich besuche ihn, wenn ich dort bin.
moewenwarft|Boje|0|Wache|Ich melde Segel. Wenn keines kommt, melde ich das auch.|Einmal habe ich eine Wolke gemeldet. Ganz Wehrhaven stand auf der Mauer.
moewenwarft|Levke|1|Fischerin|Sechs Häuser, und mit einem rede ich nicht. Das ist auf einer Insel viel.|Der Streit ging um einen Eimer. Der Eimer steht bei mir.
holzwende|Detlev|0|Holzfäller|Den Reitern verkaufe ich Stangen, den Deichleuten Pfähle. Es sind dieselben Bäume.|Beide zahlen verschieden. Keiner fragt, und ich bin ein ehrlicher Mann, wenn man fragt.
holzwende|Hanne|1|Wirt|Bei mir sitzen Reiter und Deichleute am selben Tisch. Ich habe nur den einen.|Ich habe noch zwei Tische im Schuppen. Die bleiben da.
frostweiler|Eirik|0|Kürschner|Fünf Häuser, vier Hunde, ein Backofen. Mehr braucht man nicht, sagt der Hund.|Nachts hänge ich eine Laterne hinaus. Seit mein Bruder sich verlaufen hat, jede Nacht.
frostweiler|Asta|1|Heilerin|Ich taue Leute auf. Erst die Hände, dann die Füße, und zum Schluss reden sie.|Am liebsten sind mir die, die nichts erzählen wollen. Die bleiben am längsten.
eisgrund|Korbinian|0|Bergmann|Mein Vater hat gehauen, mein Bruder haut, und ich zähle die Schläge, wenn ich nicht schlafen kann.|In meiner Brotdose ist ein Silberkorn. Gestohlen habe ich es nicht. Es ist mir in den Schuh gefallen.
eisgrund|Roswitha|1|Waffenschmiedin|Hier klingt Tag und Nacht ein Hammer. Besucher hören es. Wir hören nur, wenn einer aussetzt.|Ich schmiede abends kleine Glocken. Waffen gibt es genug.
brandenstein|Leonhard|0|Schreiber|Ich schreibe die Briefe der Markgräfin. Sie diktiert schnell und wird beim Siegeln langsam.|Einmal habe ich ein Wort geändert. Seitdem haben wir mit Rabenfels weniger Ärger.
brandenstein|Philippa|1|Händler|Wein, Käse, Gerüchte. Die ersten beiden wiege ich ab.|Ich bin aus Moosherz. Hier denken alle, ich hätte nur eine seltsame Aussprache.
weisswacht|Jobst|0|Torwächter|Wer über den Pass will, zahlt. Wer aussieht, als könne er nicht, hat Glück, dass ich schlecht sehe.|Ich sehe ausgezeichnet.
weisswacht|Gerda Schnee|1|Koch|Zwölf Mann, ein Kessel, sechs Monate Schnee. Ich habe schon Könige weniger loben hören.|Der Hauptmann bekommt immer das größte Stück. Dafür schreibt er mir die Briefe nach Hause.
nebelterrassen|Joaquim|0|Gärtnerin|Bei uns erntet man morgens das Wasser und mittags den Kohl.|Ich rede mit den Tüchern. Das mittlere fängt am besten, aber das sage ich nur leise.
nebelterrassen|Inés|1|Kräutersammlerin|Ich bin in der Wolke geboren. Meine Mutter sagt, man hat mich erst gehört und dann gesehen.|Einmal im Jahr bleibt die Wolke weg. Dann sehe ich das Festland und bekomme Fernweh.
mandelgrund|Tomaso|0|Obstbauer|Eine Woche im Jahr arbeite ich nicht. Die anderen Wochen denke ich an diese.|Ich habe die Blüte einmal verschlafen. Meine Frau erzählt es bei jeder Hochzeit.
mandelgrund|Dolores|1|Käserin|Meine Ziegen fressen Mandelschalen. Man schmeckt es, und dafür zahlt Sonnhafen.|Die Ziegen klauen die Mandeln ganz. Die Schalen lassen sie liegen.
zitronenbucht|Nuno|0|Obstbauer|Ein Schiff ohne Zitronen kommt mit halber Mannschaft heim. Das hat mein Großonkel bewiesen.|Der älteste Baum trägt seit Jahren nichts mehr. Ich hänge ihm manchmal eine hin.
zitronenbucht|Lucia|1|Kerzenzieherin|Kerzen mit Zitrone halten die Mücken fern. Und meinen Schwager.|Mein Schwager hat eine Kiste voll davon gekauft. Er mag den Geruch.
aschreben|Ettore|0|Obstbauer|Jede Rebe hat ihre eigene Mulde. Ich habe tausendzweihundert Mulden und einen Rücken.|Eine Mulde ist leer. Da sitze ich drin, wenn der Wind geht.
aschreben|Graziella|1|Händler|Ich verkaufe „Sonne im Fass“ an Leute, die im Regen leben. Es ist die schönste Arbeit der Welt.|Ich habe noch nie Schnee gesehen. Ich lasse ihn mir von jedem Händler beschreiben.
purpurstrand|Cosimo|0|Färberin|Rote Hände, sein Leben lang. Beim Heiraten sieht man wenigstens gleich, wen man nimmt.|Ich habe einmal versucht, Blau zu machen. Man hat drei Tage nicht mit mir geredet.
purpurstrand|Fiammetta|1|Weberin|Mein Tuch trägt der Kapitänsrat. Ich trage Grau, Rot sehe ich genug.|Unter dem Grau trage ich rote Strümpfe.
lorbeerhain|Silvano|0|Förster|Wir pfeifen von Hang zu Hang. Ein guter Pfiff ersetzt eine Stunde Weg.|Ich kann ein ganzes Lied pfeifen, das nur ein Mensch versteht. Sie wohnt auf der anderen Seite.
lorbeerhain|Beatriz|1|Jägerin|Die Bäume hier waren schon alt, als meine Urahnen kamen. Wir benehmen uns entsprechend.|Jemand pfeift mir jeden Abend ein Lied herüber. Ich habe noch nicht geantwortet.
hakenbucht|Jupp Kalfater|0|Zimmermann|Ich baue Schiffe, die keiner einholt. Bezahlt werde ich von denen, die davonfahren.|In jedem Schiff fehlt eine Planke in der Liste. Man findet sie, wenn man sinkt. Dahinter ist Brot.
hakenbucht|Ronja Splint|1|Seiler|Mein Seil hält drei Mann oder einen schlechten Ruf.|Ich war einmal Hofdame in Salzwacht. Zwei Wochen lang.
rumpfheim|Knut Kiel|0|Wache|Mein Haus hieß früher „Seestern“ und hat mehr vom Meer gesehen als ich.|Wenn es regnet, schlafe ich wie ein Kind. Ich tue nur so, als müsste ich wach bleiben.
rumpfheim|Imke Pütz|1|Köhler|Ich bin in einer Koje geboren, und die steht heute noch in der Küche.|Unter dem Küchenboden liegt der Anker. Wir könnten jederzeit los, sage ich mir.
schlupfloch|Krummer Hannes|0|Händler|Verloren, gefunden, verkauft. Die Reihenfolge ist Auslegungssache.|Den Stock habe ich nur für die Kundschaft. Ich laufe wunderbar.
schlupfloch|Zita|1|Schankmaid|Bei mir fragt keiner, wer du bist. Dafür frage ich auch nicht, ob es geschmeckt hat.|Ich schreibe alles auf. Alles. Falls sich einmal jemand für uns interessiert.
teerfass|Ulrik Pech|0|Pechsieder|Schwarz bis an die Ellbogen, seit dreißig Jahren. Nur meine Zähne glänzen noch.|Ich wollte Bäcker werden. Manchmal forme ich aus dem Teer kleine Brezeln.
teerfass|Mirla|1|Wäscherin|Bunte Wäsche auf schwarzem Strand. Seeleute sagen, sie finden nur deshalb her.|Ein gelbes Hemd hat nie einer abgeholt. Ich wasche es jede Woche mit.
salzauge|Amaro|0|Salzsieder|Wir reden leise, denn der Krater sagt alles zweimal.|Als Junge habe ich hineingerufen, wen ich liebe. Das Dorf hat es zweimal gehört.
salzauge|Noemi|1|Salzsieder|Barfuß auf dem Salz, da lernt man, wo man hintritt.|Ich sammle die Kristalle, die aussehen wie Sterne. Verkaufen kann ich sie nicht.
duenenruh|Jeppe|0|Fischer|Ich fische vormittags. Nachmittags schaue ich nach, ob das Meer noch da ist.|Ich habe dreimal versucht wegzuziehen. Ich habe jedes Mal verschlafen.
duenenruh|Merle|1|Räucherer|Jeden Morgen suche ich meine Haustür. Man trifft dabei nette Leute.|Ein Schild habe ich aufgestellt. Die Düne hat es mitgenommen.
butterau|Alois|0|Hirte|Meine Kühe versorgen den König. Ich habe ihnen das nicht gesagt, sie würden eingebildet.|Die beste Kuh heißt Ottokar. Wenn jemand vom Hof kommt, heißt sie Otti.
butterau|Resi|1|Käserin|Der beste Käse im Königreich. Ich habe ihn nicht so genannt, es hat nur keiner widersprochen.|Ich brauche dafür ein Wasser, das nur aus einem Brunnen kommt. Aus welchem, weiß nicht einmal mein Mann.
falbenstatt|Torben Zaum|0|Kaufmann|Ich verkaufe Falben. Man verkauft sie nicht, man stellt sie einander vor.|Einen habe ich nie hergegeben. Er ist langsam. Er ist wunderbar.
falbenstatt|Ragnhild|1|Schützin|Ich treffe vom Pferd auf hundert Schritt. Zu Fuß treffe ich die Scheune, wenn sie nah ist.|Ich werde auf Schiffen krank, und dabei war das Schiff angebunden.
wehrhaven|Cornelis|0|Kaufmann|Mein Kontor steht auf Pfählen, mein Geschäft auch. Beides hält, solange keiner zu fest auftritt.|Ich zähle abends die Striche am Hafentor. Der höchste ist auf der Höhe von meinem Bett.
wehrhaven|Saskia|1|Bäcker|Um drei Uhr früh gehört die Stadt den Bäckern und den Ratten. Wir grüßen uns.|Jeden Morgen lege ich zwei Brote auf die Brücke. Eines ist für die Ratten.
schleusenau|Pieter|0|Werkzeugmacher|Dreimal am Tag läutet es, dreimal am Tag halte ich inne. Meine besten Einfälle habe ich beim Warten.|Einmal habe ich geläutet, aus Versehen. Niemand hat je herausgefunden, wer es war.
schleusenau|Marijke|1|Lehrerin|Bei uns lernen die Kinder zuerst, wo es hinaufgeht, und dann das Alphabet.|Ich habe Angst vor Wasser. In Schleusenau. Ich weiß.
ostwacht|Falko|0|Schützin|Ich soll Reiter zählen. Bis jetzt sind es vier, und einer hat gewunken.|Ich winke zurück. Im Bericht steht: Bewegung am Horizont.
ostwacht|Kunna|1|Steinmetz|Der Mörtel ist noch hell. In hundert Jahren sieht man es nicht mehr, ich werde mich trotzdem erinnern.|Im Fundament liegt ein Ring. Er war nicht für mich bestimmt, also gehört er jetzt der Burg.
birkenrode|Wunibald|0|Pechsieder|Vier Höfe, und drei davon sind mit mir verwandt. Der vierte ist vorsichtig.|Der vierte Hof backt besser. Ich gehe hinten herum hin.
birkenrode|Zenzi|1|Pilzsammlerin|Ich kenne sieben Pilze, die man essen kann, und einen, den man nur einmal isst.|Meine beste Stelle ist neben dem Abort der Burgwache. Ich sage immer: tief im Wald.
tangfurt|Evert|0|Salzsieder|Das Salz gehört dem Salzbund, der Tang gehört uns. Über den Geruch streitet keiner.|Ich lege Tang in die Suppe. Die Gäste loben immer das Fleisch.
tangfurt|Jella|1|Fischerin|Ebbe, Flut, Ebbe. Wer hier aufwächst, hat keine Eile.|Bei ganz tiefer Ebbe sieht man draußen Pflastersteine. Da war einmal eine Straße.
kraehenstieg|Ansel Grau|0|Kerzenzieherin|Ich verkaufe Kerzen. An wen, das wollen die Kunden nicht, dass ich weiß.|Die Graumäntel zahlen immer pünktlich und sagen bitte. Das macht mir am meisten Angst.
kraehenstieg|Ottla|1|Wirt|Hier fragt keiner. Nach einer Weile merkt man, wie erholsam das ist.|Zwei Krähen kommen jeden Morgen ans Fenster. Ich habe ihnen Namen gegeben, ganz gewöhnliche.
erlenkamp|Bodo|0|Fischer|Drei Bäche streiten sich um unseren Hügel. Die Aale gewinnen.|Ich esse keinen Aal. Ich habe ihnen zu lange in die Augen gesehen.
erlenkamp|Hemma|1|Korbflechterin|Erst Reusen, dann Körbe, dann Wiegen. Man flicht hier einmal das ganze Leben durch.|In jede Wiege flechte ich einen Zweig vom ältesten Baum. Gekostet hat das noch nie etwas extra.
apfelried|Xaver|0|Obstbauer|Im Herbst sind wir betrunken, im Frühling sind wir schön. Dazwischen arbeiten wir.|Der Most vom letzten Jahr ist Essig geworden. Ich verkaufe ihn als Essig und tue, als wäre das der Plan gewesen.
apfelried|Vroni|1|Koch|Apfelkuchen, Apfelsuppe, Apfelmus. Meine Kinder träumen von Birnen.|Hinter dem Haus steht ein Birnbaum. Man sieht ihn nur, wenn man davon weiß.
ginsterhof|Joost|0|Hirte|Zwischen den Höfen liegt eine halbe Stunde Heide. Man überlegt sich gut, ob der Streit den Weg wert ist.|Ich gehe den Weg trotzdem. Der Streit ist das Einzige, worüber er mit mir redet.
ginsterhof|Burgl|1|Weberin|Ich spinne die Wolle, Furtenau webt sie, und Moosherz hängt sie an die Wand.|Ich habe noch nie gesehen, was aus meiner Wolle geworden ist.
morgenstern|Bruder Kolumban|0|Brauer|Ich bete, ich braue, und in beidem bin ich mittelmäßig. Zusammen ergibt es ein gutes Bier.|Das Rezept steht im Kräuterbuch unter „Hustensaft“.
morgenstern|Schwester Aurelia|1|Heilerin|Wir pflegen jeden, gleich welches Banner. Im Nachthemd sehen sie ohnehin alle gleich aus.|Einmal lagen zwei Hauptleute nebeneinander, die Krieg führten. Sie haben drei Tage Karten gespielt.
reusenwinkel|Piet Reuse|0|Fischer|Wer ein Boot braucht, fragt mich. Wer es zurückbringt, bekommt Fisch.|Ein Boot kam nie zurück. Ich habe es mir trotzdem nicht aufgeschrieben. Er hat geweint.
reusenwinkel|Nele|1|Fischerin|Ich flicke Netze. Löcher gehen nie aus, das ist ein sicherer Beruf.|In jedem Netz lasse ich ein Loch für die Kleinen.
haselgrund|Gisbert|0|Jäger|Bei uns knackt jeder Weg. Anschleichen kann man sich hier nur an Schwerhörige.|Das Eichhörnchen vor meinem Fenster stiehlt. Ich lege ihm die Nüsse hin, damit es nicht rückfällig wird.
haselgrund|Lioba|1|Müllerin|Aus Haselnüssen mache ich Mehl, Öl und Ärger, denn jeder will mehr davon.|Mein Nusskuchen ist zur Hälfte Eicheln. Schon immer.
kienrode|Ruß-Matthes|0|Köhler|Draußen schwarz, drinnen blank. Wer hier mit Stiefeln in die Stube geht, schläft draußen.|Ich habe ein weißes Hemd. Angehabt habe ich es noch nie.
kienrode|Walpurga|1|Pechsieder|Die Fackeln auf Rabenfels brennen mit unserem Pech. Man sieht sie von hier, das freut mich.|Wenn eine Fackel schief steht, ärgere ich mich die ganze Nacht.
sandwerder|Hinrich|0|Räucherer|Im Winter kommt der Sand, im Frühling schaufle ich. Dazwischen räuchere ich.|Im Sand habe ich den Löffel meiner Urgroßmutter wiedergefunden. Man muss hier nur warten.
sandwerder|Tomma|1|Bäcker|Mein Brot knirscht. Wer sich beschwert, ist zugezogen.|Ich bin selbst zugezogen. Ich habe drei Jahre gebraucht, um nichts mehr zu sagen.
teerhafen|Gerrit|0|Zimmermann|Was in Salzwacht leckt, kommt zu mir. Auch manche Leute.|Das Boot vom Oberreeder ist morsch. Ich habe es ihm gesagt, er hat gelacht. Ich habe ihm einen zweiten Eimer hineingestellt.
teerhafen|Frauke|1|Seiler|Werg, Teer, Hanf. Riecht man nach einer Woche nicht mehr. Die anderen riechen es noch.|Ich lege mir Lavendel unter das Kissen. Jetzt riecht es nach Lavendel und Teer.
kelterbach|Emmeram|0|Obstbauer|Unser Wein ist herb. Er hat Charakter, sagen die, die noch einen wollen.|Ich gebe Honig in mein eigenes Glas.
kelterbach|Afra|1|Wirt|Wer meinen Wein lobt, zahlt die Hälfte. Wer lügt, zahlt das Doppelte.|Die Markgräfin war einmal hier, verkleidet. Sie hat den vollen Preis bezahlt.
grenzhag|Dietz|0|Torwächter|Das Tor knarrt mit Absicht. Ich öle es nie, ich stimme es.|Seit einem Monat knarrt es anders. Ich glaube, jemand ölt es.
grenzhag|Ruth|1|Gärtnerin|Die Hecke ist hundert Jahre alt und sticht wie am ersten Tag. Ich schneide sie mit Respekt.|Es gibt ein Loch in der Hecke, kindergroß. Ich schneide immer darum herum.
rohrdommel|Wieland|0|Fischer|Abends werden wir leise, damit man den Vogel hört. Streit verschieben wir auf den Morgen.|Ich kann ihn nachmachen. Einmal hat er geantwortet, und seitdem lasse ich es.
rohrdommel|Sieke|1|Jägerin|Im Schilf findet dich keiner, und du findest auch nichts. Man braucht Gelassenheit.|Ich kenne den trockenen Weg durchs Moor. Ich bin ihn nur einmal zu Ende gegangen.'''.split('\n')]
assert all(len(n)==6 for n in N), [n for n in N if len(n)!=6]
assert len({n[1].lower() for n in N})==len(N)
fix = {'Joaquim':'Obstbauer','Cosimo':'Händler','Halvard':'Schuster','Ansel Grau':'Händler','Falko':'Wache','Jorid':'Hirte','Imke Pütz':'Köchin','Wemke':'Köchin'}
fix.update({'Imke Pütz':'Fischerin','Wemke':'Magd','Geeske':'Bäuerin','Svanja':'Schneiderin','Hanne':'Schankmaid','Afra':'Schankmaid','Ottla':'Schankmaid','Philippa':'Weberin','Graziella':'Schneiderin','Ronja Splint':'Korbflechterin','Gerda Schnee':'Magd','Vroni':'Magd','Saskia':'Müllerin','Tomma':'Müllerin','Merle':'Fischerin','Noemi':'Wäscherin','Frauke':'Korbflechterin','Walpurga':'Magd','Kunna':'Töpferin'})
fix.update({'Kunna':'Söldnerin','Ylva':'Bäuerin','Ragnhild':'Schützin','Jorid':'Jägerin','Gro':'Geflügelmagd','Antje':'Käserin','Gundula':'Kräuterfrau'})
N = [(a,b,c,fix.get(b,d),e,f) for a,b,c,d,e,f in N]
A("create temp table neue_leute (ort text, name text, w int, job text, herkunft text, geheimnis text) on commit drop;\ninsert into neue_leute values\n" + ',\n'.join('(' + ', '.join([q(a),q(b),c,q(d),q(e),q(f)]) + ')' for a,b,c,d,e,f in N) + ";\n")
A("""-- Ansässige Leute (reserviert = lassen sich nicht abwerben); Wesen, Ängste und Wissen kommen von einer vorhandenen Figur als Vorlage
do $x$ declare r record; d record; nid bigint; begin
  for r in select * from neue_leute z where exists (select 1 from welt_orte o where o.id = z.ort) and not exists (select 1 from npcs n where lower(n.name) = lower(z.name)) loop
    select p.*, n.traits into d from npc_profiles p join npcs n on n.id = p.npc_id where not n.reserviert or n.tot_at is null order by md5(r.name || n.id) limit 1;
    nid := npc_neu_welt(r.ort, r.name, r.job, r.w, false, d.traits);
    update npcs set reserviert = true where id = nid;
    insert into npc_profiles (npc_id, herkunft, ziel, angst, geheimnis, staerken, schwaechen, eigenart, sturheit, wissen) values (nid, r.herkunft, d.ziel, d.angst, r.geheimnis, d.staerken, d.schwaechen, d.eigenart, d.sturheit, d.wissen[1:2]) on conflict (npc_id) do nothing;
  end loop;
end $x$;

-- Durchreisende: ohne freie Leute mit Namen blieb die Gästeliste leer. Höchstens acht zugleich, höchstens einer je Dorf und Woche, bevorzugt mit einem Beruf, der dort fehlt.
create table if not exists public.durchreisende (npc_id bigint primary key references public.npcs(id) on delete cascade, village_id bigint not null, at timestamptz not null default now());
alter table public.durchreisende enable row level security; revoke all on public.durchreisende from anon, authenticated;
create or replace function public.durchreisende_tick() returns int language plpgsql security definer set search_path to 'public' as $f$
declare v record; j text; nm text; w int; nid bigint; o text; d record; n int := 0; frei int;
  mn text[] := array['Alban','Bastian','Corbin','Darius','Edmund','Florin','Gregor','Hannes','Ilja','Joris','Karsten','Lennart','Marek','Nils','Oswin','Pirmin','Quirin','Raban','Silas','Till','Urban','Vinzenz','Wendelin','Yannis','Zacharias'];
  fn text[] := array['Alma','Bettina','Carla','Dorothee','Elfriede','Franka','Greta','Helga','Isolde','Janne','Katrin','Leonore','Milena','Nadja','Olga','Paula','Rahel','Sabine','Tessa','Ulla','Vera','Wanja','Xenia','Yvonne','Zoe'];
begin
  select count(*) into frei from npcs where village_id is null and travel_to is null and tot_at is null and not reserviert and not namenlos;
  for v in select vi.id, vi.layout, wo.id ort, wo.x, wo.y from villages vi join welt_orte wo on wo.village_id = vi.id where vi.owner_id is not null and not exists (select 1 from durchreisende x where x.village_id = vi.id and x.at > now() - interval '7 days') order by random() loop
    exit when frei + n >= 8;
    select e.job into j from eco_jobs e where e.gebaeude in (select l->>0 from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) l) and not exists (select 1 from npcs b where b.village_id = v.id and b.job = e.job and b.tot_at is null)
      and not exists (select 1 from npcs f where f.village_id is null and f.tot_at is null and not f.reserviert and not f.namenlos and f.job = e.job) order by random() limit 1;
    j := coalesce(j, (array['Händler', 'Barde', 'Hirte', 'Heilerin', 'Zimmermann', 'Jägerin'])[1 + floor(random() * 6)::int]); w := case when job_weiblich(j) then 1 else 0 end; nm := null;
    select y into nm from unnest(case when w = 1 then fn else mn end) y where not exists (select 1 from npcs k where lower(k.name) = lower(y)) order by random() limit 1;
    while nm is null or exists (select 1 from npcs k where lower(k.name) = lower(nm)) loop
      nm := (case when w = 1 then fn else mn end)[1 + floor(random() * 25)::int] || ' ' || (array['Weitweg', 'vom Pass', 'aus dem Süden', 'Langbein', 'vom Wegkreuz', 'Ohnehut', 'von der Küste', 'Halbmond', 'vom Kiesweg', 'Siebenmeil'])[1 + floor(random() * 10)::int];
    end loop;
    select q.id into o from welt_orte q where q.art <> 'sonder' and q.village_id is null order by power(q.x - v.x, 2) + power(q.y - v.y, 2) limit 1;
    select p.*, k.traits into d from npc_profiles p join npcs k on k.id = p.npc_id where k.tot_at is null order by random() limit 1;
    nid := npc_neu_welt(o, nm, j, w, false, d.traits);
    insert into npc_profiles (npc_id, herkunft, ziel, angst, geheimnis, staerken, schwaechen, eigenart, sturheit, wissen) values (nid, 'Ich bin schon lange unterwegs, mal hier, mal dort. Irgendwann möchte ich bleiben.', d.ziel, d.angst, d.geheimnis, d.staerken, d.schwaechen, d.eigenart, d.sturheit, d.wissen[1:2]) on conflict do nothing;
    insert into durchreisende values (nid, v.id, now()); n := n + 1;
  end loop;
  return n;
exception when others then perform tick_fehler_merken('durchreisende_tick', sqlerrm); return -1;
end $f$;
revoke all on function public.durchreisende_tick() from public, anon, authenticated;
select cron.schedule('mossheart-durchreisende', '11 5 * * *', 'select public.durchreisende_tick()');
select public.durchreisende_tick();
""")
# ── Eigene Enden statt eines einzigen
E = {
'b_brand': ([(['anklage','optionen','0','weiter'],'ende_unfall'),(['anklage','optionen','1','weiter'],'ende_groll'),(['anklage','optionen','2','erfolg','weiter'],'ende_ruhe'),(['anklage','optionen','2','misserfolg','weiter'],'ende_verdacht'),(['anklage','optionen','3','weiter'],'ende_schuld')], {
 'ende_unfall':'Drei Tage später steht das Gerüst der neuen Scheune. {B} sägt, {A} hält das Brett. Geredet wird wenig. Aber {A} bringt zwei Becher, nicht einen.',
 'ende_groll':'Die Scheune wird neu gebaut, und {B} hilft mit, obwohl manche dabei wegsehen. Wer das Feuer gelegt hat, weiß noch immer keiner. Immerhin glaubt es niemand mehr blind.',
 'ende_ruhe':'Keiner wird bestraft, keiner freigesprochen. Am Morgen räumen alle zusammen die Balken weg, auch {B}. Beim Arbeiten vergisst man leichter, wen man gestern noch angesehen hat.',
 'ende_verdacht':'Die neue Scheune wächst ohne {B}. Man sagt, es sei nur für eine Weile. Am Abend brennt im Haus von {B} ein Licht, und niemand klopft.',
 'ende_schuld':'{A} bekommt eine neue Scheune, und {B} zahlt dafür. Beim Aufräumen findet jemand eine umgekippte Öllampe bei der Heuluke. Er zeigt sie herum. Dann legt er sie still beiseite.'}),
'b_hohlweg': ([(['entscheidung','optionen','0','weiter'],'ende_frei'),(['entscheidung','optionen','1','erfolg','weiter'],'ende_gefangen'),(['entscheidung','optionen','1','misserfolg','weiter'],'ende_junge'),(['entscheidung','optionen','2','erfolg','weiter'],'ende_arbeit'),(['entscheidung','optionen','2','misserfolg','weiter'],'ende_fort')], {
 'ende_frei':'Die Karren rollen wieder durch den Hohlweg. Einmal liegt ein Hase am Wegrand, sauber ausgenommen, mit einem Zweig darin. {A} nimmt ihn mit und fragt nicht, von wem.',
 'ende_gefangen':'Die Versammlung dauert bis in die Nacht. Sie kamen aus Erzklamm, sagen die drei, dort ist die Mine eingestürzt. Am Ende sollen sie den Hohlweg ausbessern, Stein für Stein. Der Junge bekommt den kleinsten Hammer.',
 'ende_junge':'Der Junge isst drei Teller Suppe, bevor er seinen Namen sagt. {B} gibt ihm eine Decke. In der zweiten Nacht ist er fort. Die Decke liegt gefaltet auf der Bank.',
 'ende_arbeit':'Die drei schlafen in der Scheune und stehen vor allen anderen auf. Nach einer Woche fragt {A} den Ältesten, wie man einen Stollen stützt. Nach zwei Wochen hört man die beiden streiten wie alte Nachbarn.',
 'ende_fort':'Der Hohlweg ist frei, die Waren sind zurück. Die Feuerstelle in der Nische bleibt kalt. Manchmal wirft jemand im Vorbeigehen ein Stück Brot dorthin. Am nächsten Tag ist es weg.'}),
'b_grenzstein': ([(['wissen','optionen','0','weiter'],'ende_beweis'),(['wissen','optionen','1','weiter'],'ende_a'),(['wissen','optionen','2','erfolg','weiter'],'ende_frieden'),(['wissen','optionen','2','misserfolg','weiter'],'ende_offen')], {
 'ende_beweis':'Der Stein kommt zurück an die alte Kerbe. {A} gräbt ihn selbst ein, tiefer als nötig. „Damit er diesmal bleibt“, heißt es. {B} reicht die Schaufel.',
 'ende_a':'{A} pflügt bis zum Stein und keinen Fuß weiter. {B} geht jetzt außen herum, den langen Weg, jeden Morgen. Es wäre kürzer, zu grüßen.',
 'ende_frieden':'Am nächsten Morgen ziehen zwei Ochsen einen Pflug, einer von {A}, einer von {B}. Die Furche wird krumm. Beide behaupten, es liege am Ochsen des anderen.',
 'ende_offen':'Der Stein steht, wo er steht, und jede Nacht schaut einer nach, ob er noch da ist. Manchmal treffen sich {A} und {B} dabei. Dann schauen beide schweigend auf den Stein.'}),
'b_woelfe': ([(['schluss','optionen','0','weiter'],'ende_frei'),(['schluss','optionen','1','weiter'],'ende_tot'),(['schluss','optionen','2','weiter'],'ende_zaun')], {
 'ende_frei':'Nachts heulen weit oben im Wald die Wölfe. Diesmal klingt es nicht nach einer Drohung. {A} schläft trotzdem eine Woche lang im Pferch. {B} bringt Suppe.',
 'ende_tot':'Der Pferch bleibt ruhig. {A} ist zufrieden. {B} geht noch einmal hinauf und trägt das Tellereisen zum Bach, dort, wo er am tiefsten ist.',
 'ende_zaun':'Der neue Zaun ist so hoch, dass {A} selbst eine Leiter braucht. Die Lämmer schauen durch die Ritzen nach draußen. Draußen schaut manchmal jemand hinein.'}),
}
import json
for qid,(wege,enden) in E.items():
    for p,z in wege:
        A("update public.quest_templates set def = jsonb_set(def, '{szenen,%s}', '\"%s\"') where id = '%s' and def #> '{szenen,%s}' is not null;" % (','.join(p), z, qid, ','.join(p)))
    for k,t in enden.items():
        extra = {}
        A("update public.quest_templates set def = jsonb_set(def, '{szenen,%s}', (def->'szenen'->'ende') || %s::jsonb) where id = '%s';" % (k, q(json.dumps({'text':t, **extra}, ensure_ascii=False)), qid))
# ── Mehr Nachhall (Regeln wie in tools/m196.py)
T = [l.split('|') for l in '''b_brand|ende_unfall|besuch|{B}|„Die Scheune steht“, sagt {B}. „{A} hat mich gefragt, wohin das neue Tor soll. Mich.“ Eine Pause. „Ich habe gesagt: dahin, wo man schnell hinauskommt.“
b_brand|ende_groll|besuch|{B}|„Sie grüßen wieder. Nicht alle, aber die Hälfte.“ {B} dreht einen verkohlten Nagel zwischen den Fingern. „Den habe ich behalten. Damit ich nicht vergesse, wer neben mir stand.“
b_brand|ende_ruhe|besuch|{A}|{A} setzt sich ungefragt. „Ich war so sicher. Und dann habe ich meine Lampe gesucht, die für den Heuboden.“ Lange Stille. „Ich habe sie nicht gefunden. Ich suche auch nicht weiter. Aber ich habe {B} heute einen Kuchen gebracht.“
b_brand|ende_verdacht|besuch|{B}|„Ich wollte nur sagen, dass ich noch da bin.“ {B} bleibt in der Tür stehen. „Manche sehen durch mich hindurch wie durch ein Fenster. Du hast wenigstens hingeschaut.“
b_brand|ende_schuld|besuch|Eine Nachbarin|Sie spricht leise. „Bei der Heuluke lag eine Lampe. Sie gehört {A}, jeder kennt den Henkel. Keiner sagt etwas. Ich dachte, du solltest es wissen. Es ist nie zu spät, zu jemandem hinüberzugehen.“
b_hohlweg|ende_frei|brief|einem, der am Hohlweg war|„Wir sind daheim. Das Korn hat gereicht. Mein Junge fragt, warum Ihr uns habt gehen lassen, und ich weiß keine Antwort außer der, dass es solche Leute gibt. Jetzt schaut er jeden Fremden an, ob es einer davon ist.“
b_hohlweg|ende_gefangen|besuch|Der Junge vom Hohlweg|Er hat Staub im Haar und einen kleinen Hammer im Gürtel. „Wir sind fertig mit dem Weg. An der engsten Stelle habe ich einen Stein gesetzt, der wackelt ein bisschen.“ Er grinst zum ersten Mal. „Damit man merkt, dass da einer war.“
b_hohlweg|ende_junge|brief|jemandem, der kaum schreiben kann|„Danke für die Suppe. Ich bin bei meinen Leuten. Die Decke wollte ich mitnehmen, aber sie war zu gut. Ich heiße Jorin. Das hatte ich noch nicht gesagt.“
b_hohlweg|ende_arbeit|besuch|{A}|„Ich habe ihnen nicht getraut, das weißt du.“ {A} kratzt sich am Nacken. „Gestern war mein Karren im Schlamm. Der Älteste hat ihn herausgehoben, bevor ich gerufen habe. Jetzt habe ich ein schlechtes Gewissen. Ist das der Dank?“
b_hohlweg|ende_fort|besuch|{B}|„Ich lege immer noch Brot in die Nische“, sagt {B}. „Gestern lag etwas anderes da. Ein Löffel, geschnitzt, mit einer Ähre am Stiel.“ {B} zeigt ihn dir kurz und steckt ihn wieder ein.
b_grenzstein|ende_beweis|besuch|{A}|„Die Kerbe war älter als mein Großvater“, sagt {A}. „Er hat immer gesagt, der Stein sei gewandert. Ich dachte, er meint einen anderen.“ Ein Schulterzucken. „Ich habe {B} auf ein Bier eingeladen. Es war ein kurzes Bier. Aber es war eins.“
b_grenzstein|ende_a|besuch|{A}|„Der Hafer steht gut auf dem Streifen.“ {A} freut sich nicht so, wie man denkt. „{B} geht jeden Morgen außen herum. Ich habe angefangen, einen Trampelpfad freizulassen. Falls einmal jemand die Abkürzung nehmen will.“
b_grenzstein|ende_frieden|besuch|{B}|„{A} pflügt wie ein Betrunkener“, sagt {B}. „Und ich werde es nie jemand anderem erlauben, das zu sagen.“ Auf dem Tisch landet ein Beutel Hafer. „Von der krummen Furche.“
b_grenzstein|ende_offen|besuch|Ein Kind vom Feldrand|„Die zwei sitzen nachts beim Stein und passen auf“, flüstert es. „Gestern hat {A} eine Decke dabeigehabt. Und dann hatten sie beide die Decke.“ Es legt den Finger auf die Lippen. „Ich war gar nicht draußen.“
b_woelfe|ende_frei|besuch|{B}|„Oben am Hang habe ich Spuren gefunden. Große, und daneben kleine.“ {B} hält die Finger so weit auseinander wie eine Pflaume. „Drei Stück. Ich sage es {A} erst, wenn die Lämmer groß sind.“
b_woelfe|ende_tot|besuch|{B}|„Ich bin nicht böse. Sie hatte Schmerzen.“ {B} schaut lange zum Wald. „Ich habe noch vier Eisen gefunden und alle in den Bach geworfen. Wenn jemand fragt, war es ein sehr unvorsichtiger Bach.“
b_woelfe|ende_zaun|besuch|{A}|„Seit dem Zaun fehlt keines mehr. Ich habe mich zweimal selbst ausgesperrt.“ {A} seufzt. „Heute Nacht saß draußen etwas und hat gewartet. Ich drinnen, es draußen. Irgendwann sind wir beide schlafen gegangen.“
b_brunnen|ende|besuch|{A}|{A} stellt dir einen Becher hin, bis zum Rand voll. „Koste. Kalt und klar.“ Dann leiser: „Die Kinder haben den Platz am Bach abgesteckt, wo der Hirsch lag. Sie sagen, jetzt sei dort ein Brunnenwächter.“
b_damm|ende_flut|besuch|{B}|{B} hat Schlamm bis an die Knie. „Unter dem Dreck lag meine Hobelbank. Sie ist krumm. Jetzt wird alles, was ich baue, ein bisschen krumm.“ Ein schiefes Lächeln. „Man erkennt es wenigstens.“
b_damm|ende_felder|besuch|{A}|„Auf dem Feld schwimmen Enten“, sagt {A}. „Zwanzig. Die Kinder haben jeder einen Namen gegeben. Ich weiß nicht, wie ich ihnen beibringen soll, dass da wieder Hafer hin muss.“
b_damm|ende_gehalten|besuch|{A}|„Ich gehe jeden Abend hin und lege die Hand auf die Balken“, sagt {A}. „Gestern stand {B} schon da. Wir haben beide so getan, als kämen wir zufällig vorbei.“
b_fest|ende_a|besuch|{B}|„Ich war früh zu Hause, und dann habe ich euch durch das Fenster gehört.“ {B} zupft am Ärmel. „Ich habe in der Stube getanzt. Allein. Es war gar nicht schlecht.“
b_fest|ende_b|besuch|{A}|„Ich habe geschmollt, das gebe ich zu. Zwei Tage.“ {A} beugt sich vor. „{B} setzt den linken Fuß zu spät. Ich habe angeboten, es zu zeigen. Jetzt üben wir hinter der Scheune. Das bleibt unter uns.“
b_fest|ende_zwei|besuch|Eine alte Frau|„Den zweiten Tanz habe ich mit meinem Mann getanzt, als wir jung waren. Ich dachte, den kennt keiner mehr.“ Sie drückt deine Hand. „Ich habe an dem Abend nur zugesehen. Aber meine Füße wussten noch alles.“
b_fremde|ende_auf|besuch|Ein Mädchen vom Fluss|Sie hält dir eine Rübe hin, mit beiden Händen. „Die ist für das Feld. Weil wir damals eine genommen haben.“ Sie überlegt. „Eigentlich waren es drei. Die anderen wachsen noch.“
b_fremde|ende_weg|besuch|{B}|„Ich war noch einmal an der Feuerstelle.“ {B} öffnet die Hand. Darin liegt ein kleiner Holzknopf. „Es waren Kinder dabei. Ich hätte mich gern geirrt. Ich nähe ihn mir an die Jacke, glaube ich.“
b_fremde|ende_halb|brief|der Familie vom Fluss|„Wir haben ein Dach gefunden, zwei Täler weiter. Der Kleine schnitzt noch immer Vögel. Er sagt, der bei Euch auf der Schwelle war der erste, der aussah, als könnte er fliegen. Darum hat er ihn dort gelassen.“
b_m_bach|ende_gut|besuch|{B}|„Die Ziege frisst wieder. Gestern meinen Hut.“ {B} seufzt glücklich. „Gebhard hat mir neues Leder mitgeschickt, für einen anderen. Die Ziege schaut schon so.“
b_m_bach|ende_halb|besuch|{A}|{A} legt dir einen kleinen Fisch auf den Tisch. „Der Erste. Er ist nicht groß, und er schmeckt noch ein bisschen nach Gerberei. Aber er hat sich gewehrt, das ist ein gutes Zeichen.“
b_m_bach|ende_schlecht|besuch|{A}|„Regenwasser macht weiche Hemden, sagt meine Nachbarin.“ {A} zuckt die Schultern. „Ich gehe trotzdem jeden Morgen zum Bach und schaue. Gestern war er eine Spur heller. Oder ich habe es mir gewünscht.“
b_m_fest|ende_sieg|brief|Bero aus Furtenau|„Ich habe geübt. Ich übe jeden Tag. Meine Frau sagt, ich soll Euch schreiben, damit ich aufhöre, den Stamm um das Haus zu tragen. Hängt das Band gut auf. Es ist nur geliehen.“
b_m_fest|ende_nieder|brief|Bero aus Furtenau|„Ihr habt verloren wie Leute, mit denen man gern wieder feiert. Wir haben noch ein Fass, das Ihr stehen gelassen habt. Ich bewache es. Ich kann nicht versprechen, dass ich es gut bewache.“
b_m_fest|ende_sieg_freund|brief|Bero aus Furtenau|„Mein Jüngster heißt jetzt beim Spielen immer wie Ihr. Er gewinnt jedes Mal, das ist sonst nicht seine Art. Kommt vorbei, wenn Ihr in der Nähe seid. Wir haben einen Stuhl mehr an den Tisch gestellt, und er steht dort gut.“
b_m_glocke|ende_dorf|besuch|{A}|„Weißt du, was seltsam ist?“, fragt {A}. „Alle kommen jetzt pünktlich zum Essen. Jahrelang habe ich gerufen und geschimpft. Und dann hängt man ein Stück Bronze auf.“
b_m_glocke|ende_leer|besuch|{A}|{A} breitet die alte Zeichnung wieder aus. Neben dem Weiher ist jetzt ein kleines Kreuz und dein Name. „Damit der Nächste weiß, wo wir schon gesucht haben.“
b_m_glocke|ende_rike|besuch|Rike|„Ich habe zwanzig Jahre nur mit dem Weiher geredet“, sagt Rike. „Er hat besser zugehört als ihr, aber er lacht nie.“ Sie steht schon wieder auf. „Ich muss. Die Kinder wollen wissen, wie man ein Netz wirft.“
b_m_glocke|ende_bleibt|brief|Rike aus Hollerbrück|„Ich läute sie abends einmal. Gestern hat jemand geantwortet, vom anderen Ufer, mit einem Kochtopf. Ich kenne die Leute nicht. Morgen läute ich zweimal.“
b_m_glocke|ende_stueck|besuch|{B}|„Ich bin zu klein für die Tür“, hat das Nachbarskind gesagt. {B} lacht. „Jetzt steht da eine Kiste, damit auch die Kleinen die Bronze anfassen können. Ich bin zweimal darüber gefallen.“
b_nebel|heim|besuch|{A}|{A} kommt auf einem Stock, stolz wie mit einem Zepter. „Da draußen habe ich deine Stimme gehört und dachte, es sei eine Eule.“ Ein Grinsen. „{B} sagt, ich darf erst wieder Reisig holen, wenn mir eine Glocke am Hut hängt.“
b_s_armbrust|ende_graf|besuch|{A}|„Der Wald ist wieder so still, dass man sich selbst gehen hört“, sagt {A}. „Gestern stand der alte Hirsch am Rand. Der mit dem schiefen Geweih. Ich dachte, sie hätten ihn.“
b_s_armbrust|ende_abzug|besuch|{A}|{A} zeigt dir ein winziges Blatt in der hohlen Hand. „Birke. Steht mitten in der Asche, so hoch wie mein Daumen. Ich habe einen Stein daneben gelegt, damit keiner drauftritt.“
b_s_armbrust|ende_wache|besuch|Die Nachtwache|„Nichts zu melden.“ Die Wache reibt sich die Hände. „Drüben haben sie auch einen, der nachts wach ist. Ich sehe seine Pfeife. Wenn meine ausgeht, zündet er seine neu an. Ich weiß nicht, was ich davon halten soll.“
b_s_armbrust|ende_handel|besuch|{B}|„Die erste Fuhre war gutes Holz“, sagt {B}. „Die zweite auch. Ich wollte so gern schimpfen.“ {B} klopft auf den Türrahmen. „Jetzt habe ich daraus ein Bett gebaut und schlafe schlecht, aber bequem.“
b_s_armbrust|ende_nichts|besuch|{A}|„Ich zähle die Stümpfe nicht mehr“, sagt {A}. „Aber einer hat gestern angefangen, neue zu setzen. Ein kleiner Junge, mit einem Löffel. Ich habe ihm einen Spaten gebracht. Vielleicht fängt es so an.“
b_s_armbrust|ende_sieg_kampf|besuch|Einer, der dabei war|Er setzt sich und sagt lange nichts. „Ich habe einem von denen die Hand verbunden. Er hat danke gesagt.“ Er steht wieder auf. „Das wollte ich nur jemandem erzählen, der nicht fragt, ob wir gewonnen haben.“
b_s_armbrust|ende_sieg_menge|brief|den Leuten aus Furtenau|„Bei uns hängt jetzt eine Heugabel über dem Schanktisch, mit Blumen daran. Jeder behauptet, es sei seine. Es sind inzwischen elf Leute, die allein vorne gestanden haben. Bei Euch auch?“
b_s_burg|ende_leer|besuch|{A}|{A} hat die Lederkarte dabei, frisch geölt. „Ich habe noch etwas gefunden, ganz am Rand. Mein Großvater hat geschrieben: Nicht aufgeben, aber Mütze mitnehmen.“
b_s_burg|ende_tammo|besuch|Tammo|„{B} sagt, ich muss nicht im Heu schlafen“, sagt Tammo. „Aber im Heu hört man, wer kommt.“ Er denkt nach. „Hier kommen nur Leute mit Essen. Vielleicht nehme ich das Bett.“
b_s_burg|ende_urkunde|besuch|{A}|„Ich lese sie jeden Abend“, sagt {A}. „Heute ist mir etwas aufgefallen. Unten steht klein: Der Schreiber bittet um Nachsicht, die Katze saß auf dem Blatt.“ Man sieht den Abdruck tatsächlich.
b_s_pass|ende_gut|brief|Svanja aus Lauterquell|„Grete der Maulesel ist gut heimgekommen und benimmt sich, als hätte sie Euch gerettet und nicht umgekehrt. Mein Großvater fragt jeden Abend, ob das Salz reicht. Schreibt ihm bitte, dass es reicht. Dann schläft er.“
b_s_pass|ende_wenig|besuch|{A}|„Ich habe das Salz eingeteilt, auf den Löffel genau“, sagt {A}. „Gestern war plötzlich mehr im Topf. Nachbarn. Alle haben so getan, als hätten sie nichts damit zu tun.“
b_schuld|ende_weg|besuch|{A}|„Sie sind nicht wiedergekommen.“ {A} klopft auf den Türrahmen. „Ich habe den Riegel weggelassen, drei Nächte. Man muss es ja einmal ausprobieren, wie das ist.“
b_schuld|ende_selbst|besuch|{A}|{A} hält ein Messer hoch, der Griff notdürftig umwickelt. „Mit dem geht es auch. Langsamer. Dafür schaue ich jetzt genauer hin.“ Es klingt nicht nach einer Klage.
b_schuld|ende_bezahlt|besuch|{A}|{A} legt etwas auf den Tisch: drei Nägel, ein Ei, ein Knäuel Garn. „Die erste Rate. Ich habe ausgerechnet, dass es elf Jahre dauert.“ Ein Strahlen. „Ich freue mich auf jedes davon.“
b_spitzel|ende_falle|besuch|{C}|{C} bleibt an der Tür. „Heute hat mir jemand den Schlüssel zum Vorrat gegeben, weil er die Hände voll hatte. Er hat gar nicht nachgedacht.“ Ein langes Schlucken. „Ich habe ihn zurückgebracht. So schnell bin ich noch nie gelaufen.“
b_spitzel|ende_offen|besuch|{A}|„Ich habe angefangen, allen dreien guten Morgen zu sagen. Auch mir selbst, sicherheitshalber.“ {A} lacht nicht ganz. „Irgendwer muss ja wieder damit anfangen.“
b_spitzel|ende_falsch|brief|{B}|„Ich bin bei einer Base untergekommen. Hier weiß niemand etwas, und niemand sieht mich komisch an. Ich schreibe, damit Ihr wisst, dass ich es nicht war. Mehr will ich nicht. Ihr müsst nicht antworten.“
b_spitzel|ende_verbannt|brief|{C}|„Ich lade Fässer in einem Hafen. Keiner fragt, woher ich komme. In meinem Bündel war ein Brot, das ich nicht eingepackt habe. Wenn Ihr wisst, von wem es war, sagt danke. Ich habe an dem Morgen doch jemanden winken sehen.“
b_t_becher|ende_gut|besuch|{A}|„Ich habe mir drei Becher gekauft“, sagt {A}. „Zum Trinken. Jetzt sitze ich davor und schiebe sie herum. Ich finde den Stein immer. Es ist aber auch keiner drunter.“
b_t_becher|ende_mittel|besuch|{A}|{A} wird ein bisschen rot. „Ich habe wieder gespielt. Um Bohnen, mit den Kindern.“ Eine Pause. „Ich schulde ihnen jetzt einen Sack Bohnen.“
b_t_becher|ende_schlecht|besuch|{A}|„Ich habe nachgedacht“, sagt {A}. „Wir waren beide dumm. Das ist mir lieber, als allein dumm zu sein.“ {A} schiebt dir einen Krug Most hinüber. „Den hat er nicht bekommen.“
b_t_deserteur|ende_aus|besuch|{A}|„Ich habe die Scheune ausgeräumt“, sagt {A}. „Im Heu lag sein Löffel. Ich habe ihn abgewaschen und in die Schublade gelegt, zu unseren.“ Mehr sagt {A} nicht, aber {A} bleibt noch eine Weile sitzen.
b_t_deserteur|ende_frei|brief|einem Mann im Norden|„Ich hüte jetzt Ziegen. Sie laufen auch davon, aber man holt sie zurück und schimpft ein bisschen, und dann ist es gut. Ich wollte, dass Ihr wisst, dass es so etwas gibt.“
b_t_deserteur|ende_versteckt|besuch|{A}|„Manchmal knackt es nachts in der Scheune“, sagt {A}. „Früher hätte ich den Knüppel geholt. Gestern habe ich gefragt, ob jemand Hunger hat. Es war die Katze. Sie hatte Hunger.“
b_t_deserteur|ende_frei_preis|besuch|Die Mutter des Jungen im Tross|„Er hat geschrieben. Er putzt Pferde und darf nicht kämpfen, weil er zu schlecht zielt.“ Sie wischt sich die Augen. „Ich war wütend auf dich. Ein bisschen bin ich es noch. Aber ich wollte, dass du es weißt.“
b_t_deserteur|ende_versteckt_schlecht|besuch|{A}|„Du hast mich nie gefragt, ob es das wert war.“ {A} schaut auf die Hände. „Ich habe lange überlegt. Er hat im Fieber nach seiner Schwester gerufen. Ja. War es.“
b_t_erbe|ende_gut|besuch|Mira|„{A} sagt, mein Großvater hat nachts Lieder gesummt, damit er sich nicht fürchtet.“ Mira summt ein paar Töne. „Das hat meine Mutter auch immer gemacht. Sie wusste gar nicht, von wem sie es hat.“
b_t_erbe|ende_mittel|besuch|Der Wirt|„Die zwei sitzen noch immer an verschiedenen Tischen“, sagt der Wirt. „Gestern war es voll. Da mussten sie an denselben. Sie haben kein Wort geredet. Aber {B} hat {A} das Salz hingeschoben.“
b_t_erbe|ende_schlecht|besuch|{A}|{A} hat die Schnipsel vom Brief zusammengelegt, auf einem Brett, Stück für Stück. „Ein Wort fehlt. Genau in der Mitte. Ich glaube, es heißt Verzeihung. Es kann aber auch Kartoffelacker heißen.“
b_t_faehre|ende_dorf|besuch|Bertram|„Das Mädchen läuft“, sagt Bertram. „Sie läuft überallhin, wo sie nicht soll. Ihre Großmutter schimpft in unserer Sprache, und eure Kinder schimpfen schon mit.“
b_t_faehre|ende_sueden|brief|einer Familie am Kreuzweg|„Mein Mann fährt Fuhren, ich wasche Hemden. Ulrich der Fährmann hat uns damals gesagt, dass Ihr für uns gesprochen habt. Wir haben jetzt eine Tür. Sie klemmt. Wir sind sehr glücklich mit ihr.“
b_t_faehre|ende_abgewiesen|besuch|Der Hausierer|Er stellt seinen Kasten ab. „Eine Familie mit einem kleinen Mädchen habe ich getroffen, weit oben am Fluss. Sie leben bei einem Köhler. Ich weiß nicht, ob es Eure waren. Ich wollte es trotzdem jemandem sagen.“
b_t_faehre|ende_sueden_schwach|besuch|Der Hausierer|„Am Kreuzweg hat mich eine Frau nach deinem Dorf gefragt“, sagt er. „Ob der Steg noch steht, ob der Hund noch lebt. Sie muss hier vorbeigekommen sein. Sie sah gesund aus. Ich dachte, das hörst du gern.“
b_t_grubenbuch|ende_gut|brief|Marta, Grubenvogt in Erzklamm|„Ich siegle jetzt Briefe. Das Wachs läuft mir jedes Mal über die Finger. Letzte Woche hat ein Hauer gesagt, ein Stempel gefalle ihm nicht, und wir haben ihn ausgetauscht. Einfach so. Ich musste kurz hinausgehen.“
b_t_grubenbuch|ende_mittel|brief|Marta aus Erzklamm|„Er lächelt vorsichtiger, das stimmt. Gestern hat er mich gefragt, ob der dritte Gang hält. Er hat vorher gefragt. Es ist nicht viel, aber wir zählen hier auch die kleinen Brocken.“
b_t_grubenbuch|ende_schlecht|brief|Grete, einer der Witwen|„Ihr habt geredet, als keiner reden wollte. Das hat er gehört, und wir auch. Seitdem legen die Männer jeden Abend einen Balken beiseite. Er zählt sie nicht. Wir schon.“
b_t_grubenbuch|ende_vergleich|brief|Grete, einer der Witwen|„Die Jüngste redet wieder mit mir. Sie hat sich die neuen Stempel angesehen und gegen jeden einmal getreten. Dann hat sie gesagt: Die halten. Die Schuhe passen übrigens.“
b_t_kraeuter|ende_gut|besuch|Mutter Gundel|Sie stellt einen kleinen Beutel auf den Tisch. „Für den Hals, falls er kratzt.“ Dann schaut sie aus dem Fenster. „{A} war wieder da. Wir haben Weidenruten geschnitten. Geredet haben wir nicht. Es war ein gutes Gespräch.“
b_t_kraeuter|ende_mittel|brief|Mutter Gundel|„Es kommen weniger. Die, die kommen, bleiben länger. Gestern hat ein Kind gefragt, ob ich wirklich eine Hexe bin, und war sehr enttäuscht. Ich habe ihm gezeigt, wie man auf einem Grashalm pfeift. Das hat es gerettet.“
b_t_kraeuter|ende_schlecht|besuch|Die Frau des Müllers|„In ihrer Kate hängen noch die Bündel. Ich habe sie mitgenommen und abgeschrieben, was darauf stand.“ Sie legt ein Heft auf den Tisch. „Ich kann noch nicht viel. Aber beim nächsten Mal weiß es wenigstens eine.“
b_t_kranewitt|ende_gut|besuch|Mutter Gundel|„Er schneidet die Weidenrinde zu dick“, sagt sie. „Aber er steht vor mir auf. Gestern hat er einem Kind den Tee gebracht und ist sitzen geblieben, bis das Fieber unten war. Geld wollte er keines. Er hat vergessen, danach zu fragen.“
b_t_kranewitt|ende_mittel|besuch|{B}|„Auf dem Kreuzweg-Markt steht jetzt ein Korbflechter, wo die Kutsche war“, sagt {B}. „Er verkauft Körbe. Man sieht, was drin ist. Das hat mir gefallen.“
b_t_kranewitt|ende_schlecht|besuch|{A}|„Ich gehe jetzt an Markttagen hin und stelle mich daneben“, sagt {A}. „Ich sage gar nichts. Wenn jemand fragt, erzähle ich von meinem Sohn. Gestern haben drei ihr Geld wieder eingesteckt.“
b_t_lied|ende_gut|besuch|Liesel|„Ich habe eine neue Strophe“, sagt Liesel. „Über {A}, wie er die Schale umdreht und dabei sein Abendbrot hineinfällt. {A} hat sie bestellt. Bezahlt mit Korn. Gut gewogen.“
b_t_lied|ende_mittel|besuch|{A}|„Gestern hat ein Kind gesagt, ich hätte zu viel abgewogen.“ {A} schüttelt den Kopf. „Zu viel! Ich habe es dabei gelassen. So schlecht fühlt sich das gar nicht an.“
b_t_lied|ende_schlecht|besuch|Liesel|Sie dreht die Mütze in den Händen. „Die siebte Strophe lasse ich weg. Gestern stand {A} vor dem Fenster und hat zugehört, im Regen.“ Sie schaut auf. „Ein gutes Lied muss man auch aufhören können.“
b_t_mine|ende_gut|brief|einem der Geretteten aus Erzklamm|„Ich klopfe noch. Im Schlaf, sagt meine Frau, drei Schläge, Pause, drei Schläge. Dann klopft sie zurück, und ich schlafe weiter. Ich wollte, dass Ihr wisst, wie das ausgegangen ist.“
b_t_mine|ende_mittel|brief|Marta aus Erzklamm|„Wir haben eine Lampe in den Stollen gehängt, für jeden eine, der nicht herauskam. Die Jungen putzen sie. Ein paar fragen, wie die Männer hießen. Ich sage die Namen gern. Es werden nicht weniger, wenn man sie sagt.“
b_t_mine|ende_schlecht|besuch|{A}|„Du redest nicht darüber, und ich frage nicht.“ {A} setzt sich neben dich. „Aber ich war früher da unten. Man hört, wenn jemand gräbt. Sie haben gehört, dass jemand kommt. Das ist nicht nichts.“
b_t_rauhut|ende_gut|brief|Henriks Schwester|„Der Brief mit dem Siegel liegt auf dem Tisch. Ich habe ihn allen Nachbarn vorgelesen, auch denen, die nicht gefragt haben. Jetzt halten sie mir die Tür auf. Die Tür ist gar nicht schwer. Ich lasse sie trotzdem.“
b_t_rauhut|ende_mittel|brief|Hauptmann von Eschen|„Die Akte ist vertagt, aber nicht verschwunden. Sie liegt auf meinem Tisch, ganz oben, und jedes Mal, wenn jemand sie wegräumt, lege ich sie wieder hin. Es ist ein kleiner Krieg. Ich gewinne ihn bisher.“
b_t_rauhut|ende_schlecht|besuch|{A}|„Rauhut ist heute durchgeritten.“ {A} schaut auf die Straße. „Die Kinder haben nicht gewunken. Keiner hat es ihnen gesagt. Sie haben einfach aufgehört, und er hat es gemerkt.“
b_t_ufer|ende_gut|besuch|Bertram|„{B} und ich streiten jetzt über den Zaun am Erlenwald“, sagt Bertram zufrieden. „Zwei Stunden gestern. Danach gab es Suppe. Daheim hat man so nur mit Verwandten gestritten.“
b_t_ufer|ende_mittel|besuch|Die alte Weberin|Sie legt ein Tuch auf deinen Tisch. Der halbe Rand zeigt Wellen, der andere Ähren. „Meine Lehrlinge haben die Ähren hineingeschmuggelt. Ich wollte schimpfen.“ Sie streicht darüber. „Es passt besser, als ich zugeben möchte.“
b_t_ufer|ende_schlecht|besuch|{B}|{B} hält eine Puppe mit Holzkopf in der Hand. „Die lag noch im Stroh. Meine Enkelin wollte sie haben.“ Lange Pause. „Ich habe gesagt, sie gehört jemandem. Weißt du, wohin die gegangen sind?“
b_t_wasser|ende_gut|brief|Hedwig aus Furtenau|„Das Wehr steht am Abend jetzt immer einen Spalt offen. Mein Müller behauptet, es klemme. Ich habe es nachgesehen. Es klemmt nicht. Ich habe ihm gesagt, er soll es ja nicht richten.“
b_t_wasser|ende_mittel|besuch|{A}|„Ich habe einen aus Furtenau getroffen“, sagt {A}. „Er hat gesagt, wir hätten sie über den Tisch gezogen. Ich habe gesagt, sie uns. Dann haben wir beide gelacht und keiner wusste, wer recht hat.“
b_t_wasser|ende_schlecht|besuch|{A}|„Ein Kind aus Furtenau stand heute am Bach“, sagt {A}. „Auf der anderen Seite. Unsere haben hinübergeschaut, es hat herübergeschaut. Dann haben sie Schiffchen fahren lassen. Die wissen noch nicht, dass wir verfeindet sind.“
b_vorrat|ende_gut|besuch|{B}|„Wir teilen uns jetzt den Schuppen, {A} und ich.“ {B} hebt die Schultern. „Es gibt eine Linie aus Kreide in der Mitte. Seit gestern steht ein Kuchen genau darauf.“
b_vorrat|ende_still|besuch|{B}|{B} sagt nichts von damals. Auf der Schwelle steht nur ein Korb mit Eiern, und {B} schaut in die andere Richtung. „Die Hühner legen gerade zu viel.“ Es sind sehr saubere Eier.
b_vorrat|ende_wahrheit|besuch|{A}|„Geredet wird viel. Ich rede jetzt weniger.“ {A} dreht den Hut. „{B} hat mir beim Säen geholfen, ohne dass ich gefragt habe. Wir waren schneller fertig. Mehr ist nicht passiert. Aber ich dachte, du fragst dich vielleicht.“
b_zoll|ende_frei|besuch|{A}|„Heute früh bin ich über den Steg gefahren und habe aus Gewohnheit die Münze herausgeholt.“ {A} lacht. „Dann stand ich da mit der Münze. Ich habe sie in den Bach geworfen. Für den, der als Nächstes gute Laune braucht.“
b_zoll|ende_einigung|besuch|{C}|„Ich habe mit dem Zöllner geredet“, sagt {C}. „Er ist Gerber von Beruf und friert da draußen. Er hat gesagt, bei schönen Liedern drückt er ein Auge zu. Jetzt übt das halbe Dorf Singen.“
b_zoll|ende_waechter|besuch|Harrek|Harrek bleibt stehen, als wäre die Tür ein Tor. „Einer meiner Männer hat gefragt, ob er hier einen Garten anlegen darf. Fünfzehn Jahre Krieg, und er will Kohl.“ Er räuspert sich. „Wo bekommt man Kohl?“
g_moor|ende_hunde|besuch|Der Hirte|„Keines mehr gerissen“, sagt er. „Am Rand vom Moor brennt nachts ein kleines Feuer, das vorher nicht da war. Ich habe ein Stück Käse hingelegt. Am Morgen lag ein Bündel Torf da.“
g_moor|ende_flucht|besuch|Die Schmiedin von nebenan|Sie schaut sich deinen Arm an. „Das heilt.“ Dann legt sie dir einen Silbernagel in die Hand. „Den brauche ich nicht mehr. Es hat seit Tagen niemand geheult. Ich glaube, es war einsamer, als wir dachten.“
g_moor|ende_verrat|besuch|Ein Kind aus dem Dorf|„Der alte Ebbo sitzt jetzt am Waldrand“, sagt es. „Ich habe ihm meinen Apfel gegeben. Er hat gesagt, sein Freund mochte auch Äpfel.“ Es überlegt. „Hast du noch einen?“
g_moor|ende_beichte|besuch|Jannik|„Ich kenne jedes Schaf mit Namen“, sagt Jannik. „Das eine heißt Werwolf. Der Hirte hat gelacht, bis er sich hinsetzen musste.“ Dann ernst: „Ebbo hat gestern im Dorf gegessen. Am Tisch.“
g_moor|ende_haescher|brief|jemandem ohne Namen|„In Rabenfels hängt am Tor seit zwei Wochen keiner. Ein Wärter soll einen Jungen vergessen haben, und der Schlüssel steckte. Ich weiß nichts davon. Ich dachte nur, Ihr schlaft vielleicht schlecht.“
g_moor|ende_schweigen|besuch|Ebbo|Ebbo hat noch nie an deine Tür geklopft. „Er hat gelacht, heute. Über einen Frosch.“ Er stellt ein Körbchen Torfbeeren hin. „Ich dachte, das solltest du wissen. Sonst weiß es ja keiner.“
g_moor|ende_flucht_jannik|brief|einem Hirtenjungen im Süden|„Der Name, den Ihr mir gegeben habt, passt gut. Gestern hat ihn jemand quer über den Markt gerufen, und ich habe mich umgedreht, ohne zu überlegen. Sagt dem Alten, ich esse genug.“
g_ostkamm|ende_wall|besuch|Die Wache|„Der Graben ist voll Regenwasser. Es wohnen schon Frösche darin.“ Die Wache nickt ernst. „Wenn Kuno kommt, hören wir es. Sie hören dann auf zu quaken.“
g_ostkamm|ende_flucht|besuch|Ein junger Holzfäller|„Wie lange hast du durchgehalten?“, fragt er. Du sagst es ihm. Er pfeift. „Im Dorf erzählen sie das Doppelte.“ Er grinst. „Ich habe nicht widersprochen.“
g_ostkamm|ende_handel|brief|Kuno vom Ostkamm|„Die Fuhre kam pünktlich. Ich handle lieber mit Leuten, die mir in die Augen sehen, als mit meinem eigenen Herrn. Die drei alten Eichen an der Quelle lassen wir stehen. Das war nicht abgemacht. Nehmt es als Trinkgeld.“
g_ostkamm|ende_befreit|besuch|Ein Mädchen aus dem Nachbartal|„Stimmt es, dass ihr nur ein kleines Dorf seid?“ Sie schaut sich um. „Mein Vater sagt, ihr wärt tausend gewesen.“ Sie zählt die Häuser. „Ich sage ihm, es stimmt.“
g_ostkamm|ende_zurueck|besuch|Einer der Verwundeten|Er hebt den Arm, halb hoch. „Gestern ging er noch bis hier.“ Er zeigt eine Handbreit tiefer. „Ich messe jeden Morgen an der Tür. Die Kinder machen ihre Striche jetzt daneben.“
g_ostkamm|ende_rueckzug|besuch|Die Wache|„Heute stand drüben einer an der Schneise und hat gegessen. Ich habe auch gegessen.“ Die Wache zuckt die Schultern. „Er hat sein Brot hochgehalten, ich meins. Dann sind wir beide wieder an die Arbeit.“
g_ostkamm|ende_sabotage|besuch|Die alte Köhlerin|„Kunos Leute sagen, ihre Meiler seien von selbst ausgegangen.“ Sie zieht ein Auge zu. „Ich köhle seit fünfzig Jahren. Von selbst geht gar nichts aus. Ich habe gesagt, so etwas kommt vor.“
g_prediger|ende_leer|besuch|Agathe|„Wir haben angefangen zu graben“, sagt Agathe. „Auf dem Brachland. Gestern stand Gottfried am Rand und hat zugesehen. Heute hat er gesagt, wir graben falsch. Er hatte recht. Wir graben jetzt richtig.“
g_prediger|ende_umkehr|brief|Bruder Anshelm|„Ich war drei Nächte in einer Scheune und habe nichts gepredigt. Ein Kind fragte, ob ich krank sei. Ich glaube, ich war es. Ich helfe jetzt in einer Küche. Man hört dort sehr viel, wenn man den Mund hält.“
g_prediger|ende_beichte|besuch|Mats|„Agathe hat mir zwei Küken gegeben. Mir!“ Mats hält sie im Hemd. „Sie sagt, wer weiß, wie schwer ein Huhn zu ersetzen ist, passt am besten auf.“ Es piept. „Das eine heißt Entschuldigung.“
g_prediger|ende_gottfried|besuch|Gottfried|Er bleibt im Hof stehen. „Ich bin nicht hier, um mich zu entschuldigen.“ Er stellt einen Spaten an deine Wand. „Der gehört den Leuten auf dem Brachland. Ich hatte ihn noch von früher. Du kannst ihn ihnen geben. Oder ich.“ Er nimmt ihn wieder mit.
g_prediger|ende_vertreibung|brief|Agathe|„Wir haben ein Dorf gefunden, das uns nicht fragt, woher wir kommen, sondern was wir können. Ich bin Euch noch böse. Aber mein Junge redet oft von Eurem Brunnen. Er sagt, das Wasser war gut. Das stimmt.“
g_rutger|ende_tat|besuch|Gerda|„Er pfeift“, sagt sie. „Beim Hobeln. Ganz falsch.“ Sie wischt sich mit der Schürze über das Gesicht. „Ich habe ihm gesagt, er soll leiser pfeifen. Das war gelogen. Ich stehe jeden Morgen hinter der Tür und höre zu.“
g_rutger|ende_reden|besuch|Rutger|Er stellt eine kleine Holzfigur auf den Tisch. Ein Kind mit einem viel zu großen Hut. „Der da ist anders als die anderen. Der lacht.“ Er schiebt sie zu dir. „Ich habe auch nicht verstanden, warum. Behalt du ihn.“
g_rutger|ende_wache|besuch|Rutger|„Gestern bin ich eingeschlafen“, sagt er. „Im Sitzen, auf der Wache. Du hast mich nicht geweckt.“ Er schaut auf seine Stiefel. „Vier Stunden. Ich habe von Brettern geträumt. Nur von Brettern.“
g_rutger|ende_gewalt|besuch|Gerda|„Er redet nicht mit dir, und das wird so bleiben.“ Sie stellt einen Krug hin. „Aber er hat angefangen, das Haus wieder aufzubauen. Gestern hat er gefragt, wo die Fenster hin sollen. Er will jetzt viele Fenster.“
g_rutger|ende_kraeuter|besuch|Die Kräuterfrau|„Er war wieder da. Ich habe ihm keinen Saft gegeben, sondern einen Eimer.“ Sie lächelt schmal. „Bohnen auslesen. Drei Stunden hat er gesessen. Dann hat er angefangen zu erzählen. Beim Bohnenlesen redet jeder irgendwann.“
g_siegel|ende_beide|besuch|Marlene|„Sie schauen mich noch an, als hätte ich etwas in der Tasche.“ Marlene dreht die Taschen um. „Heute habe ich den Hof aufgemacht, für alle. Gesines Küche, Gesines Kuchen. Zwölf Leute waren da. Die Hälfte hat sogar gekaut.“
g_siegel|ende_beweis|besuch|Marlene|„In Gesines Truhe lag ein Zettel, unter dem Leinen.“ Sie liest vor: „‚Wenn du das findest, hat es geklappt. Füttere die Kühe.‘“ Sie lacht und weint ein bisschen dabei. „Sie hat es wirklich gewusst.“
g_siegel|ende_teilung|besuch|Der Älteste|„Marlene hat den Hof und keine Milch, Kaspar hat die Kühe und keinen Stall.“ Er reibt sich die Nase. „Gestern haben sie miteinander geredet. Eine Stunde lang, über Heu. Ich habe das nicht geplant. Sag es trotzdem niemandem.“
g_siegel|ende_rueckzug|brief|Kaspar|„Ich schreibe nicht, um etwas zu erklären. Ich wollte nur fragen, ob die alte Standuhr noch geht. Als Kind durfte ich sie bei Gesine aufziehen. Wenn Marlene es vergisst: Sonntags, acht Umdrehungen, nicht neun.“
lene|ende_umzug|besuch|Lene|„Ich habe heute bis zum Brunnen geschafft und zurück!“ Lene ist ganz außer Atem. „Und dann noch mal, weil es keiner gesehen hat.“ Hinter ihr steht Brun und tut so, als betrachte er eine Mauer.
lene|ende_bleiben|brief|Brun|„Lene will, dass ich schreibe, was sie sagt. Sie sagt: Der Husten ist weg. Sie sagt: Ich habe Euer Gesicht an die Wand gemalt, und Papa war erst böse. Ich sage: Es ist gut getroffen. Nur die Ohren sind zu groß.“
mine|ende|besuch|Ein alter Bergmann|„Du warst also drin.“ Er nickt lange. „Ich habe dort als Junge Lampen getragen. Ich wollte nur jemanden ansehen, der denselben Staub geatmet hat.“ Er klopft dir auf die Schulter, und es staubt tatsächlich ein wenig.
o_furtenau|ende_hedda|brief|Hedda aus Furtenau|„Mein Sohn war über Nacht da. Ich habe ihn gefragt, was er an der Furt sieht. Nebel, hat er gesagt, seit Wochen nur Nebel. Wir haben beide gewusst, dass es klar war. Ich habe ihm die doppelte Portion gegeben.“
o_furtenau|ende_offen|brief|Gerwin dem Fährmann|„Ich habe die Laterne wieder am Karren. Es ist ungewohnt, gesehen zu werden. Gestern hat mir einer vom Stadtrat beim Ausladen geholfen. Er hat gesagt, er sei zufällig da gewesen. Um Mitternacht.“
o_furtenau|ende_reiter|brief|der Wirtin vom Furtkrug|„Gerwin sitzt noch. Ich bringe ihm freitags Suppe. Die Wache hat angefangen, zwei Löffel hinzulegen und draußen zu warten. Ich schreibe Euch das, weil Ihr gefragt habt, als Ihr gegangen seid. Ihr habt nicht laut gefragt, aber ich habe es gesehen.“
o_furtenau|ende_zurueck|brief|Ilsabe, der Kräuterfrau|„Ein Händler aus dem Norden sagt, die sechs seien bei Holzfällern untergekommen. Alle sechs. Ich weiß nicht, ob es stimmt. Ich habe beschlossen, es zu glauben, und wollte Euch den Beschluss mitteilen.“
o_furtenau|ende_schweigen|brief|Gerwin dem Fährmann|„Meine Schwägerin backt wieder. Sie sagt, sie wisse nicht, wem sie danken soll, und ich habe gesagt, ich wisse es auch nicht. Es liegt ein Brot für Euch im Furtkrug. Die Wirtin weiß angeblich auch nichts.“
o_gast_brunnen|ende_kind|brief|Oda vom fremden Brunnen|„Berthe hat mir gestern den Eimer getragen. Sie hat dabei die ganze Zeit geschimpft, über den Eimer, den Weg und das Wetter. Es war der schönste Morgen seit Langem.“
o_gast_brunnen|ende_regel|brief|dem Dorfrat vom fremden Brunnen|„Das Brett hängt. Inzwischen hängen vier weitere daneben: über Hühner, über Leitern, über das Singen nach Sonnenuntergang und eines, auf dem nur steht: Berthe, bitte. Wir danken für den Anfang.“
o_gast_brunnen|ende_rinne|brief|Oda vom fremden Brunnen|„Die Rinne war gut gegraben, das muss man ihr lassen. Jetzt läuft sie zu beiden Gärten. Berthe sagt, das sei ihre Idee gewesen. Ich lasse sie das sagen. Die Bohnen wachsen trotzdem.“
o_gast_brunnen|ende_streit|brief|einer Nachbarin von Oda|„Jemand hat Oda ein Huhn vor die Tür gesetzt. Dann noch jemand. Jetzt hat sie sieben und weiß nicht, wohin damit. Ich glaube, es haben sich mehr Leute geschämt, als man am Brunnen gesehen hat.“
o_gast_elske|ende_luege|brief|einem Nachbarn von Elske|„Sie deckt noch für zwei. Seit ein paar Tagen setzt sich abwechselnd einer von uns auf den zweiten Platz. Sie sagt, er komme ja erst im Frühling, bis dahin sei der Stuhl frei. Ich glaube, sie weiß es. Sie isst wieder.“
o_gast_elske|ende_trauer|brief|Elske|„Ich habe sein Bett abgezogen. Es hat den ganzen Tag gedauert. Danach stand der Nachbar da mit Suppe und hat nicht gewusst, was er sagen soll, und das war genau richtig. Danke, dass Ihr es mir gesagt habt.“
o_gast_elske|ende_weiter|besuch|Ein Fuhrmann|„In dem Dorf mit dem leeren Haus“, sagt er, „sitzt jetzt abends ein Mädchen bei der Frau und lässt sich Geschichten erzählen. Ich dachte, du kommst da vielleicht wieder vorbei. Man kann auch später noch stehen bleiben.“
o_gast_elske|ende_schweigen|brief|Elske|„Ihr habt den Brief sehr lange angesehen und dann sehr schnell zurückgegeben. Ich habe ihn mir jetzt vorlesen lassen. Ich bin Euch nicht böse. Ihr habt mir noch eine Woche geschenkt, glaube ich.“
o_hollerbrueck|ende_hart|brief|Kordula, der Brückenwächterin|„Die Mühle steht still. Gestern hat jemand nachts das Rad gedreht, einmal herum, nur so. Ich habe es gehört und nicht nachgesehen. Auch eine Wächterin darf einmal einen Abend lang müde sein.“
o_hollerbrueck|ende_urteil|brief|Kordula, der Brückenwächterin|„Anselm arbeitet drüben in Ginsterhof und repariert dort Dinge, die niemand bestellt hat. Ein Tor, einen Trog, eine Wiege. Gestern haben sie ihm Mittagessen hinausgebracht. An den Tisch gebeten haben sie ihn noch nicht. Noch nicht.“
o_hollerbrueck|ende_beichte|brief|Anselm dem Müller|„Ginsterhof holt das Mehl jeden Samstag ab. Erst haben sie gewogen, dann haben sie nur noch hineingeschaut, jetzt trinken sie vorher einen mit mir. Meine Frau sagt, ich sei leichter geworden. Ich habe drei Pfund zugenommen.“
o_hollerbrueck|ende_heimlich|besuch|Tönnies|Er pfeift, bevor er redet. „Schöne Nacht war das neulich. So schön, dass Steine spazieren gehen.“ Er hebt die Hände. „Ich habe nichts gesehen. Ich wollte nur sagen: gut gemacht, wer immer es war.“
o_hollerbrueck|ende_heugabeln|brief|Kordula, der Brückenwächterin|„Die Schulter wächst zusammen. Zwei Mütter haben mir Suppe gebracht, eine von jeder Seite, zur selben Stunde. Sie mussten sich den Hocker teilen. Ich habe sehr langsam gegessen.“
o_moosherz|ende_nein|brief|Irmentrud aus der Kanzlei|„Fünf zu sechs. Letztes Jahr waren es drei zu acht. Ich habe eine neue Feder geschnitten. Falls Ihr wieder in der Stadt seid: Ich suche jemanden, der nicht sofort aufgibt. Das war kein Vorwurf. Das war ein Lob.“
o_moosherz|ende_sohn|brief|Irmentrud aus der Kanzlei|„Der erste Bauer hat geklagt. Gegen seinen Herrn, wegen einer Kuh. Er hat gewonnen. Er stand danach vor meinem Tisch und wusste nicht, was man jetzt tut. Nach Hause gehen, habe ich gesagt. Mit der Kuh.“
o_moosherz|ende_brief|brief|Irmentrud aus der Kanzlei|„Ansgar hat drei Anwälte. Sie streiten miteinander, das höre ich durch die Wand. Ich habe seit Jahren nicht so gut gearbeitet. Man schläft auch besser, habe ich festgestellt.“
o_moosherz|ende_opfer|brief|Irmentrud aus der Kanzlei|„Brakel kommt jeden Abend und sitzt bei der Kerze. Gestern hat ein Bauer neben ihm gesessen, einer von denen, die jetzt klagen dürfen. Sie haben sich nicht gekannt. Der Bauer hat ihm die Hand auf den Arm gelegt. Ich wollte, dass Ihr auch das wisst.“
o_moosherz|ende_rat_offen|brief|Irmentrud aus der Kanzlei|„Der junge Brakel lernt bei mir schreiben. Er macht Kleckse wie ein Huhn und ist der fleißigste Mensch in diesem Haus. Auf seinem ersten fehlerfreien Blatt stand Euer Name. Ich habe es aufgehängt.“
o_rabenfels|ende_graf|brief|Wiebke aus Rabenfels|„Ich habe jetzt einen Schlüsselbund, so schwer, dass mein Rock rutscht. Zuerst habe ich die Küchentür zum Hof aufgeschlossen. Die war immer zu, und keiner wusste, warum. Jetzt kommt Licht herein.“
o_rabenfels|ende_flucht|brief|Wiebke aus Rabenfels|„Sie suchen einen Tagelöhner mit Eurem Gesicht. Ich habe das Bild gesehen. Die Nase stimmt gar nicht. Ich habe gesagt, so habt Ihr ausgesehen, genau so. Ihr könnt also ruhig schlafen.“
o_rabenfels|ende_bestochen|brief|Wiebke aus Rabenfels|„In Moosherz ist der Wein übrigens nicht ausgeschenkt worden. Ein Fass ist beim Abladen zerbrochen, und die anderen dann auch. Wie ungeschickt. Ich war an dem Tag zu Besuch bei meiner Tante. In Moosherz.“
o_rabenfels|ende_gestaendnis|brief|Wiebke aus Rabenfels|„Der Graf sitzt abends manchmal allein in der Küche. Er sagt nichts, er wärmt sich nur. Gestern hat er die Katze gestreichelt. Es ist ein Anfang, für die Katze jedenfalls.“'''.split('\n')]
assert all(len(t)==5 for t in T), [t[:3] for t in T if len(t)!=5]
T = [(a,b,c,d,e.replace('Es kann aber auch Kartoffelacker heißen','Es kann aber auch Vorratskammer heißen')) for a,b,c,d,e in T]
# „Ein Brief von …“ braucht den dritten Fall
dat = {'einem, der am Hohlweg war':'einem, der am Hohlweg war','Die Mutter des Jungen im Tross':'Die Mutter des Jungen im Tross'}
A('insert into public.nachhall_texte (quest_id, ende, art, von, text) values\n' + ',\n'.join('(' + ', '.join(q(x) for x in t) + ')' for t in T) + '\non conflict (quest_id, ende) do nothing;\n')
# ── Grammatik
A(r"""create or replace function public.reich_beugen(p text) returns text language plpgsql immutable set search_path to 'public' as $f$
declare r record; v record; t text := p;
begin
  if t is null then return null; end if;
  for r in select * from (values ('Stämme des Nebelmoors', 'Die', 'den Stämmen des Nebelmoors', 'die Stämme des Nebelmoors', true), ('Salzbund der Küstenstädte', 'Der', 'dem Salzbund der Küstenstädte', 'den Salzbund der Küstenstädte', false),
      ('Grafschaft Rabenfels', 'Die', 'der Grafschaft Rabenfels', 'die Grafschaft Rabenfels', false), ('Königreich Moosherz', 'Das', 'dem Königreich Moosherz', 'das Königreich Moosherz', false), ('Mark Ostmark', 'Die', 'der Mark Ostmark', 'die Mark Ostmark', false),
      ('Bund von Kalkgrube', 'Der', 'dem Bund von Kalkgrube', 'den Bund von Kalkgrube', false), ('Wellige Gesellen', 'Die', 'den Welligen Gesellen', 'die Welligen Gesellen', true),
      ('Kapitänsrat der Sonneninseln', 'Der', 'dem Kapitänsrat der Sonneninseln', 'den Kapitänsrat der Sonneninseln', false), ('Freibeuter vom Zackeneiland', 'Die', 'den Freibeutern vom Zackeneiland', 'die Freibeuter vom Zackeneiland', true),
      ('Falbenbund der Weite', 'Der', 'dem Falbenbund der Weite', 'den Falbenbund der Weite', false), ('Deichbund am Morgensee', 'Der', 'dem Deichbund am Morgensee', 'den Deichbund am Morgensee', false)) v(n, art, d, a, mz) loop
    t := regexp_replace(t, '\m([Vv]on|[Mm]it|[Zz]wischen|[Bb]ei) ' || r.n, '\1 ' || r.d, 'g');
    t := regexp_replace(t, '(\m(?:[Zz]wischen|Gesandte v(?:on|om)) [^.,;:–]{3,60} und )' || r.n, '\1' || r.d, 'g');
    t := regexp_replace(t, '\m([Gg]egen|fällt an|[Dd]urch) ' || r.n, '\1 ' || r.a, 'g');
    -- Einzahl und Mehrzahl, wenn das Zeitwort direkt folgt („Salzbund brechen“, „Stämme will“)
    for v in select * from (values ('bricht', 'brechen'), ('hält', 'halten'), ('zieht', 'ziehen'), ('überfällt', 'überfallen'), ('belagert', 'belagern'), ('greift', 'greifen'), ('will', 'wollen'), ('muss', 'müssen'), ('schlägt', 'schlagen'), ('empfindet', 'empfinden'), ('bleibt', 'bleiben'), ('siegt', 'siegen')) x(ez, mz) loop
      -- zwei Reiche mit „und“ davor bleiben in der Mehrzahl
      if t !~ ('\mund ' || r.n || ' ' || v.mz) then t := regexp_replace(t, r.n || ' ' || case when r.mz then v.ez else v.mz end || '\M', r.n || ' ' || case when r.mz then v.mz else v.ez end, 'g'); end if;
    end loop;
    -- Artikel am Satzanfang, nur in ganzen Sätzen
    if t ~ '[.!?]' then t := regexp_replace(t, '(^|[.!?] )' || r.n || ' (bricht|brechen|hält|halten|zieht|ziehen|überfällt|überfallen|belagert|belagern|greift|greifen|will|wollen|muss|müssen|schlägt|schlagen|empfindet|empfinden|bleibt|bleiben|siegt|siegen|und)\M', '\1' || r.art || ' ' || case when r.n like 'Wellige%' then replace(r.n, 'Wellige ', 'Welligen ') else r.n end || ' \2', 'g'); end if;
  end loop;
  t := regexp_replace(t, '\m([Vv])on dem (Salzbund|Kapitänsrat|Falbenbund|Deichbund|Königreich|Bund von)', '\1om \2', 'g');
  t := regexp_replace(regexp_replace(t, '\m(Hof|Haus|Land|Lager) von Die Alte vom Moor', '\1 der Alten vom Moor', 'g'), '\m(Hof|Haus|Land|Lager) von Der Rat der Reeder', '\1 des Rates der Reeder', 'g');
  t := regexp_replace(regexp_replace(t, '\m([Vv]on|[Mm]it|[Vv]or|[Bb]ei) Die Alte vom Moor', '\1 der Alten vom Moor', 'g'), '\m([Vv]on|[Mm]it|[Vv]or|[Bb]ei) Der Rat der Reeder', '\1 dem Rat der Reeder', 'g');
  t := regexp_replace(regexp_replace(t, '\m(auf|gegen|durch|an) Der Rat der Reeder', '\1 den Rat der Reeder', 'g'), '\m(auf|gegen|durch|an) Die Alte vom Moor', '\1 die Alte vom Moor', 'g');
  t := replace(replace(t, ', Der Rat der Reeder', ', der Rat der Reeder'), ', Die Alte vom Moor', ', die Alte vom Moor');
  return regexp_replace(t, '\m([Vv]on|[Mm]it) Wilderer mit', '\1 Wilderern mit', 'g');
end $f$;
update public.welt_taten set titel = reich_beugen(titel), text = reich_beugen(text), geruecht = reich_beugen(geruecht) where at > now() - interval '30 days' and (reich_beugen(titel) is distinct from titel or reich_beugen(text) is distinct from text or reich_beugen(geruecht) is distinct from geruecht);
""")
# ── Sicherung außer Haus: zweimal in einer Woche am Verbindungsaufbau (1 Sekunde) gescheitert
patch('sicherung_extern()', [
("  inhalt := sicherung_json();", "  if exists (select 1 from sicherung_log where ok and text like 'mossheart-' || to_char(now() at time zone 'Europe/Berlin', 'YYYY-MM-DD') || '%') then return 'heute schon gesichert'; end if;\n  inhalt := sicherung_json();"),
("  perform extensions.http_set_curlopt('CURLOPT_TIMEOUT', '120');", "  perform extensions.http_set_curlopt('CURLOPT_TIMEOUT', '120');\n  perform extensions.http_set_curlopt('CURLOPT_CONNECTTIMEOUT', '30');"),
])
A("select cron.schedule('mossheart-sicherung-extern-2', '45 4 * * *', (select command from cron.job where jobname = 'mossheart-sicherung-extern'));\n")
(pathlib.Path(__file__).resolve().parent.parent/'migrations'/'202_menschen.sql').write_text('-- Menschen in leeren Orten, echte Enden, mehr Nachhall, Durchreisende, Grammatik, zweite Sicherung\n'+'\n'.join(_p))
print(len(N), len({n[0] for n in N}), len(T))
