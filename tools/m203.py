# Erzeugt migrations/203_feuer_freunde.sql: Geschichten am Feuer, Freundschaft, Briefe beantworten
import pathlib
from m036 import A, patch, parts as _p
_p.clear()
q = lambda s: "'" + s.replace("'", "''") + "'"
# ── Geschichten am Feuer: (id, Titel, [Kapitel]). Ich-Form, ohne er/sie für die erzählende Person, keine Jahreszeit von heute, nichts Übernatürliches, jedes Kapitel endet offen, das letzte rund.
G = [
('boot','Das Boot, das keinem gehörte',[
 'Ich war noch fast ein Kind, da trieb ein Boot den Fluss herunter. Leer. Ruder ordentlich eingelegt, ein Apfel auf der Bank, halb gegessen und noch nicht braun. Wer lässt denn so etwas los? Ich bin hineingewatet und habe es festgehalten. Und dann kam flussaufwärts jemand gerannt und schrie. Aber nicht: Haltet das Boot. Sondern: Lasst es fahren!',
 'Es war eine Frau mit nur einem Schuh. Sie stand am Ufer und rang nach Luft. „Wenn es hierbleibt, finden sie mich“, sagte sie. Ich hatte das Seil noch in der Hand. Im Boot war unter der Bank etwas eingewickelt, in ein gutes Tuch, so groß wie ein Laib Brot. Und es war kein Brot. Es hat sich nämlich bewegt.',
 'Ein Hund. Ein winziger, mit einem Ohr oben und einem unten. Er gehörte dem Herrn, bei dem sie gedient hatte, und der Herr ertränkte, was nicht gerade gewachsen war. Sie hatte ihn in das Boot gelegt, mit dem halben Apfel, damit er weit wegkommt. „Und du?“, habe ich gefragt. Sie schaute auf ihren nackten Fuß, als hätte sie an sich selbst noch gar nicht gedacht. Da hörten wir die Pferde.',
 'Ich habe das Boot abgestoßen. Leer. Die Reiter sind ihm nachgeritten, den ganzen Nachmittag, bis zur Mündung, heißt es. Die Frau hat eine Woche in unserem Heu geschlafen und ist dann weiter. Den zweiten Schuh hat sie von meiner Mutter. Der Hund blieb. Er hat vierzehn Jahre bei uns gelebt, ist nie gerade gelaufen und immer angekommen. Seitdem halte ich nichts mehr fest, bevor ich nicht gefragt habe, wohin es will.']),
('brunnen','Der Mann, der rückwärts grub',[
 'In dem Ort, in dem ich einmal gearbeitet habe, grub einer einen Brunnen. Zwanzig Fuß, dreißig, nichts. Alle sagten, da ist kein Wasser. Eines Morgens fing er an, ihn wieder zuzuschütten. Aber ganz langsam, mit der Hand, und jeden Stein sah er sich an. Ich habe ihn gefragt, was er sucht. „Ich habe unten etwas gehört“, sagte er.',
 'Er hatte geklopft, und es hatte zurückgeklopft. Drei Mal. Alle dachten, er sei übergeschnappt. Ich habe mich an einem Seil hinuntergelassen, weil ich jung war und mit den anderen gewettet hatte. Unten war es kühl und still. Ich habe geklopft. Und dann, so wahr ich hier sitze, kam die Antwort. Zweimal. Und dann ein Husten.',
 'Ein Husten, aus der Erde! Ich war schneller oben als ein Eichhörnchen. Es hat zwei Tage gedauert, bis wir begriffen: Auf der anderen Seite vom Hügel grub auch einer. Ein alter Mann, für sich allein, auch nach Wasser, auch ohne Glück. Die zwei waren Brüder. Und sie hatten seit neunzehn Jahren kein Wort mehr gewechselt.',
 'Keiner wollte als Erster aufhören, also gruben sie weiter, jeder von seiner Seite. Am vierten Tag fiel die Wand dazwischen. Da standen sie, schwarz bis an die Augen, und der Ältere sagte: „Du gräbst schief.“ Mehr nicht. Genau an der Stelle kam dann das Wasser. Der Brunnen hat heute zwei Eingänge und wird von beiden Familien benutzt. Gestritten wird dort noch immer, aber jetzt beim Wasserholen.']),
('gast','Der Gast, der nie bezahlte',[
 'Es gab ein Gasthaus an einem Kreuzweg, da habe ich einen Winter lang Teller gewaschen. Jeden siebten Abend kam ein Mann, setzte sich an den Tisch beim Fenster, aß, stand auf und ging. Bezahlt hat er nie. Und die Wirtin, die sonst jedem Kupferstück nachlief, sagte kein Wort. Irgendwann hielt ich es nicht mehr aus und bin ihm nachgegangen.',
 'Er ging nicht weit. Hinter dem Stall blieb er stehen, holte einen kleinen Besen aus dem Mantel und fegte. Im Dunkeln, im Schnee. Er fegte ein Viereck frei, vielleicht so groß wie ein Bett. Dann stellte er sich daneben und nahm den Hut ab. Ich stand hinter der Regentonne und habe mich nicht getraut zu atmen. Und dann sagte er, ohne sich umzudrehen: „Du kannst ruhig näher kommen.“',
 'Da war ein Stein im Boden. Kein Name, nur ein eingeritztes Hufeisen. „Mein Pferd“, sagte er. „Vor elf Jahren, im Schneesturm. Ich konnte nicht mehr, aber es ist weitergegangen, bis zu diesem Licht da. Dann hat es sich hingelegt.“ Ich wusste nicht, was ich sagen soll, also habe ich gefragt, wie es hieß. Er hat lange überlegt. „Das hat mich noch nie jemand gefragt“, sagte er.',
 'Es hieß Montag. Weil es am Montag geboren war, ganz einfach. Am nächsten Tag habe ich die Wirtin gefragt, warum er nie zahlt. Sie spülte weiter. „In der Nacht damals waren noch drei andere draußen“, sagte sie. „Er ist wieder hinaus und hat sie geholt, zu Fuß, einen nach dem anderen. Einer davon war mein Sohn.“ Seitdem weiß ich, dass manche Rechnungen längst bezahlt sind, auch wenn man es nicht sieht.']),
('wette','Die dümmste Wette meines Lebens',[
 'Ich habe einmal gewettet, dass ich drei Tage lang nicht spreche. Um einen Käse. Es war ein guter Käse, das muss man dazusagen. Der erste Tag war leicht. Am zweiten Tag kam ein Fremder ins Dorf, ging schnurstracks auf mich zu, drückte mir einen schweren Beutel in die Hand und sagte: „Du weißt Bescheid.“ Ich wusste überhaupt nicht Bescheid. Und fragen durfte ich nicht.',
 'In dem Beutel waren lauter Schlüssel. Große, kleine, verrostete, bestimmt vierzig. Ich bin dem Mann hinterher, mit Händen und Füßen fuchtelnd. Er hat genickt, als wäre alles klar, und ist fortgeritten. Also saß ich da mit vierzig Schlüsseln und einem Käse vor Augen. Und gegen Abend stand eine alte Frau vor mir, zeigte auf den Beutel und fing an zu weinen.',
 'Es stellte sich heraus, sie war Haushälterin auf einem Schloss gewesen, das es nicht mehr gab. Abgebrannt, vor langer Zeit. Ihr Enkel hatte in der Asche die Schlüssel gesucht, Jahre lang, und einen Boten geschickt. Zu „der stillen Person am Brunnen“, denn sie war stumm. Und ich saß am Brunnen und war still. Sie nahm jeden Schlüssel einzeln in die Hand und zeigte mir mit den Fingern, was er aufgesperrt hatte. Und dann hielt sie mir einen hin, den kleinsten.',
 'Für die Speisekammer. Als Kind hatte sie dort heimlich Honig geschleckt. Sie hat ihn mir geschenkt, weil ich, wie sie mir zeigte, so gut zuhören könne. Ich hätte so gern etwas gesagt. Aber ich glaube, es war das beste Gespräch, das ich je hatte. Den Käse habe ich gewonnen. Wir haben ihn zusammen gegessen, sie und ich, ohne ein einziges Wort. Der Schlüssel hängt noch bei mir an der Wand. Er sperrt nichts auf. Das stimmt nicht ganz.']),
('karte','Die Karte ohne Norden',[
 'Auf einem Markt habe ich einmal eine Landkarte gekauft, für ein Ei. Darauf war ein Tal, ein Bach, drei Birken und ein Kreuz. Kein Name, kein Norden, nichts. Der Verkäufer sagte, die habe noch niemand gelesen. Das war eine Lüge, denn auf der Rückseite stand etwas, ganz klein. „Nicht vor dem Regen.“',
 'Jahrelang hing sie an der Wand. Und dann bin ich einmal vom Weg abgekommen, weil eine Brücke fehlte, und stand in einem Tal. Ein Bach. Zwei Birken. Ich dachte noch: schade, eine zu wenig. Dann sah ich den Stumpf. Ich hatte die Karte natürlich nicht dabei, aber ich kannte sie besser als mein Gesicht. Ich wusste genau, wo das Kreuz war. Und es fing an zu tröpfeln.',
 'Also habe ich gewartet. Der Regen wurde stärker, und an der Stelle mit dem Kreuz fing der Hang an zu glänzen. Erst wie Glas, dann wie Silber. Das Wasser lief über eine Felsplatte, und auf der Platte kamen Farben heraus, die man trocken nicht sieht. Jemand hatte dort etwas gemalt. Ein Gesicht, groß wie ein Scheunentor. Und unten stand ein Satz.',
 '„Das ist Runa. Sie mochte Regen.“ Mehr nicht. Ich saß da, nass bis auf die Knochen, und habe sie angeschaut, bis es aufhörte und sie wieder verschwand. Ein Schatz war das nicht, mit dem man etwas kaufen kann. Die Karte habe ich später auf einem Markt verkauft. Für ein Ei. Dem Käufer habe ich gesagt, die habe noch niemand gelesen.']),
('nachbar','Zwei Häuser, eine Wand',[
 'Ich habe einmal neben jemandem gewohnt, den ich nie gesehen habe. Ein Haus, in der Mitte geteilt, dünne Bretterwand. Jeden Abend hörte ich drüben einen Stuhl rücken, dann ein Seufzen, dann eine Weile nichts. Eines Abends habe ich auch geseufzt, im selben Augenblick, ganz aus Versehen. Da war es drüben sehr lange still. Und dann hat es an die Wand geklopft.',
 'Ich habe zurückgeklopft. So fing es an. Einmal hieß guten Abend, zweimal hieß gute Nacht. Dreimal hatten wir nicht ausgemacht. Und dann, mitten in der Nacht, hat es dreimal geklopft. Ich saß im Bett und hatte keine Ahnung, ob das ein Spaß war oder ob da drüben jemand Hilfe brauchte.',
 'Ich bin hinüber, barfuß, mit dem Schürhaken. Die Tür war offen. Auf dem Boden saß ein Mensch, alt, mit einem verstauchten Fuß, und neben ihm lag eine umgefallene Leiter. Er war auf den Speicher gestiegen, um etwas zu holen, mitten in der Nacht. „Was holt man denn um diese Zeit vom Speicher?“, habe ich gefragt. Er wurde rot wie ein Apfel.',
 'Eine zweite Tasse. Er hatte den ganzen Tag überlegt, ob er mich am nächsten Morgen zum Tee bitten soll, und gemerkt, dass er nur eine Tasse unten hatte. Seit sieben Jahren nur eine. Wir haben dann gleich Tee getrunken, um drei Uhr früh, sein Fuß auf einem Eimer. Im Frühjahr haben wir eine Tür in die Wand gesägt. Geklopft haben wir trotzdem immer.']),
('glockenspiel','Das Lied mit dem Loch',[
 'Meine Großmutter hat ein Lied gesungen, das hatte ein Loch. Mitten in der dritten Strophe hörte sie auf, wartete so lange, wie eine Zeile dauert, und sang dann weiter. Als Kind dachte ich, das gehört so. Erst als sie gestorben war, habe ich gemerkt: Da fehlt etwas. Und niemand, wirklich niemand, konnte mir sagen, was.',
 'Ich habe jeden gefragt. Spielleute, Mönche, Fuhrleute. Das Lied kannten manche, aber alle sangen das Loch mit. Einer sagte, in einem Dorf am Meer sei es anders. Also bin ich hingelaufen, elf Tage. Dort saß ein Netzflicker und summte, und er kam zur dritten Strophe, und er hörte nicht auf. Ich habe ihm vor Aufregung das Netz aus der Hand gerissen.',
 '„Ach, die Zeile“, sagte er. „Die singt man nur, wenn derjenige da ist.“ Er wollte sie mir nicht sagen. Nicht aus Bosheit, er wurde richtig verlegen. Ich müsse den Richtigen fragen. Ein Mann hier im Dorf, schon sehr alt, sitze jeden Abend auf der Mole. Er warte auf niemanden, sage er immer. Ich bin hingegangen und habe mich neben ihn gesetzt. Und angefangen zu singen.',
 'Bei der dritten Strophe habe ich aufgehört, wie Großmutter. Und er hat die Lücke gefüllt. „Und du bist es noch immer“, hat er gesungen, ganz leise. Dann hat er mich angesehen, lange. „Du hast ihre Ohren“, hat er gesagt. Sie hatte ihn mit siebzehn gekannt, einen Sommer lang. Dann kam das Leben dazwischen, und es war ein gutes Leben. Sie hat nur die Zeile freigehalten. Ich singe das Lied seitdem auch mit Loch. Man weiß ja nie, wer zuhört.']),
('gans','Die Gans, die Zeugin war',[
 'Ich war einmal vor Gericht. Nicht als Angeklagter, schau nicht so. Als Zeuge. Es ging um eine gestohlene Gans, und zwei Männer behaupteten, es sei ihre. Der Richter war müde und hatte Hunger, das war für die Gans gefährlich. Da sagte ein kleines Mädchen ganz hinten: „Fragt sie doch selber.“ Alle lachten. Nur der Richter nicht.',
 'Der Richter ließ die Gans mitten auf die Straße setzen. Dann sollte jeder der beiden sie rufen. Der Erste hatte eine Stimme wie Butter: „Komm, mein Täubchen!“ Die Gans putzte sich. Der Zweite rief: „Na, du altes Mistvieh!“ Die Gans hob den Kopf. Und dann ging sie los, sehr langsam, sehr würdevoll. Aber auf keinen von beiden zu.',
 'Sie ging an den Männern vorbei, am Richter vorbei, um die Ecke, durch ein Gartentor. Das ganze Gericht hinterher, der Schreiber mit dem Tintenfass. Hinter dem Haus saß eine alte, blinde Frau auf einer Bank. Die Gans legte ihr den Kopf in den Schoß. „Da bist du ja“, sagte die Frau. „Drei Wochen habe ich dich gesucht.“ Dann hob sie das Gesicht. „Wer seid denn ihr alle?“',
 'Keiner wollte es ihr sagen. Beide Männer schauten auf ihre Schuhe. Gestohlen hatten sie die Gans nämlich beide, der Zweite vom Ersten. Der Richter räusperte sich und sagte: „Wir haben Eure Gans heimgebracht, gute Frau. Alle zusammen.“ Dann verurteilte er die zwei dazu, ihr den Zaun zu richten und das Dach gleich mit. Es gab danach Suppe für alle. Ohne Gans. Das kleine Mädchen, habe ich gehört, ist heute selbst Richterin.']),
('mantel','Der Mantel vom Haken',[
 'Auf einer Hochzeit habe ich einmal den falschen Mantel mitgenommen. Meiner war braun, der war auch braun. Erst auf halbem Heimweg habe ich in die Tasche gegriffen und einen Ring gefunden. Dazu einen Zettel: „Morgen, bei der Weide, ich trau mich.“ Da wurde mir heiß und kalt. Denn irgendwo saß jetzt jemand mit meinem Mantel, in dessen Tasche ein halbes Wurstbrot war.',
 'Ich bin umgedreht, die ganze Nacht durch. Im Hochzeitshaus schliefen alle kreuz und quer. Mein Mantel war weg, und niemand wusste, wer ihn hatte. Aber welche Weide gemeint war, wusste die Köchin. „Die am Mühlteich“, sagte sie, „da trauen sich hier alle.“ Es wurde schon hell. Ich bin gerannt. Und unter der Weide standen zwei Leute, und einer hatte meinen Mantel an.',
 'Er griff gerade in die Tasche. Ich war noch viel zu weit weg. Ich sah, wie er vor ihr auf die Knie ging, wie er die Hand herauszog, und wie er dann das Wurstbrot ansah. Und sie sah das Wurstbrot an. Ich habe noch nie eine solche Stille gehört. Ich wollte rufen, aber ich hatte keine Luft mehr. Und dann streckte sie die Hand aus.',
 'Sie hat abgebissen. Sie hat gekaut, sehr ernst, und gesagt: „Ja.“ Erst dann bin ich angekommen, mit dem Ring, und umgefallen. Sie haben mich auf ihre Hochzeit eingeladen, und statt Kuchen gab es Wurstbrot, auf silbernen Platten. Den Mantel durfte ich behalten. Seinen, meine ich. Er sagte, in meinem habe er mehr Glück gehabt.']),
('licht','Das Licht am anderen Hang',[
 'Eine Zeit lang habe ich allein auf einer Hütte gelebt, ganz oben. Kein Mensch weit und breit. Nur am Hang gegenüber brannte abends ein Licht. Ich habe angefangen, darauf zu warten. Eines Abends, ich weiß nicht warum, habe ich meine Lampe genommen und sie dreimal verdeckt. Dunkel, hell, dunkel, hell. Drüben passierte nichts. Und dann ging das Licht aus.',
 'Ich dachte, ich hätte jemanden erschreckt. Zwei Abende blieb es dunkel da drüben. Mir war richtig elend. Am dritten Abend war das Licht wieder da. Es ging aus und an, dreimal. Und danach noch etwas, das ich nicht verstand: lang, kurz, kurz, lang. Immer wieder dasselbe. Ich habe es mit Kohle an die Wand gemalt, und wochenlang daran herumgerätselt.',
 'Hinüber waren es zwei Tage, denn dazwischen lag eine Schlucht. Aber ich wollte es wissen. Als ich endlich dort stand, war die Hütte leer. Ordentlich gefegt, das Bett gemacht. Auf dem Tisch stand eine Lampe, daneben lag ein Zettel. „Bin hinüber, um zu fragen, was die Zeichen bedeuten.“ Da habe ich mich hingesetzt und gelacht, bis mir die Seite wehtat. Und dann wurde es dunkel, und drüben, in meiner Hütte, ging ein Licht an.',
 'Dunkel, hell, dunkel, hell. Dreimal. Wir haben die halbe Nacht geblinkt, jeder in der Hütte des anderen. Am Morgen sind wir losgegangen und haben uns in der Schlucht getroffen, genau in der Mitte. „Was hieß denn lang, kurz, kurz, lang?“, habe ich gefragt. „Mir ist die Lampe umgefallen“, kam die Antwort. Wir schreiben uns noch. Und wenn ich irgendwo ein Licht sehe, das keiner erklärt, dann winke ich.']),
]
for i,t,k in G: assert len(k)==4
# ── Freundschaft, erste Stufe: eine kleine Szene mit zwei Antworten. {n} = Name, kein er/sie
S = [
('werkzeug','{n} hält dir ein Werkzeug hin, der Griff ist neu umwickelt. „Ich habe das deine gesehen. So kann man doch nicht arbeiten.“','Danke, das nehme ich gern.','{n} nickt, als wäre das die einzig vernünftige Antwort. „Wenn es drückt, komm wieder. Griffe muss man zweimal machen.“','Und was hast du jetzt?','„Das alte von dir“, sagt {n} und zieht es aus dem Gürtel. „Ich mag Dinge, die schon etwas erlebt haben.“'),
('bank','{n} sitzt auf einer Bank und rückt ein Stück zur Seite, als du vorbeikommst. Mehr passiert nicht.','Hinsetzen und nichts sagen','Ihr schaut eine Weile in dieselbe Richtung. Dann steht {n} auf. „Das war gut“, sagt {n}. „Morgen wieder?“','Fragen, ob etwas ist','„Nein“, sagt {n}. „Das ist ja das Schöne. Einmal ist nichts.“ Und rückt noch ein Stück, damit du auch die Sonne abbekommst.'),
('name','„Ich habe eine dumme Frage“, sagt {n}. „Das Huhn hinter dem Langhaus hat noch keinen Namen. Und du hast doch Ahnung von so etwas.“','Nenn es Bürgermeister.','{n} lacht so laut, dass das Huhn davonläuft. „Bürgermeister! Komm zurück!“ Seitdem heißt es so. Es hört nicht darauf, aber das passt.','Frag das Huhn.','{n} denkt ernsthaft darüber nach. Am nächsten Tag steht auf einem Brettchen: „Berta (hat genickt).“'),
('brot','{n} bricht ein Brot in der Mitte durch und hält dir die größere Hälfte hin, ohne hinzusehen.','Die kleinere nehmen','„Das ist die falsche“, sagt {n}. „Ich weiß“, sagst du. Ihr esst beide, und beide seid ihr zufrieden, und keiner gibt es zu.','Die größere nehmen','„Gut“, sagt {n}. „Ich hasse es, wenn man mit mir streitet, wenn ich nett bin.“'),
('regen','Ein Schauer. {n} steht schon unter dem Vordach und winkt dich heran. „Komm, der Platz reicht für zwei, wenn du den Bauch einziehst.“','Unterstellen','Es wird ein langer Schauer. Ihr redet über Dächer, über Kühe und darüber, was man als Kind werden wollte. Als es aufhört, geht keiner gleich.','Im Regen stehen bleiben','{n} schüttelt den Kopf, schaut dich an und tritt dann auch hinaus. „Wenn schon nass“, sagt {n}, „dann nicht allein.“'),
('streit','„Ich habe mich mit jemandem gestritten und hatte unrecht“, sagt {n}. „Wie geht das jetzt weiter? Das passiert mir sonst nie.“','Geh hin und sag genau das.','{n} bleibt lange weg. Dann kommt {n} zurück, mit einem Kohlkopf unter dem Arm. „Den habe ich geschenkt bekommen. Ich verstehe die Leute nicht.“','Bring Kuchen mit.','„Ich kann keinen Kuchen“, sagt {n}. Später hörst du, der Kuchen war schrecklich und die Versöhnung herzlich.'),
('stern','{n} zeigt nach oben, wo zwischen den Wolken etwas blinkt. „Den da habe ich mir ausgesucht. Als Kind. Ich habe es nie jemandem gesagt.“','Welchen soll ich nehmen?','{n} nimmt das sehr ernst und sucht lange. „Den daneben“, sagt {n} schließlich. „Dann sind die zwei nicht allein.“','Ein guter Stern.','„Ja“, sagt {n}. „Nicht der hellste. Aber er ist immer da, wenn ich hinschaue.“'),
('stein','Auf deiner Schwelle liegt ein glatter Stein. {n} geht gerade sehr unauffällig vorbei.','Ist der von dir?','„Welcher Stein?“, sagt {n}. Und dann, nach ein paar Schritten: „Man kann ihn in der Tasche wärmen. Habe ich gehört.“','Am nächsten Tag einen zurücklegen','So geht es jetzt hin und her. Ihr habt nie darüber geredet. Auf der Fensterbank von {n} liegen schon fünf.'),
('lesen','{n} hält dir einen Zettel hin und räuspert sich. „Meine Augen sind heute nicht gut. Was steht da?“ Die Augen von {n} sind ausgezeichnet.','Vorlesen, ohne etwas zu sagen','Es ist ein Gruß von einer Base. {n} hört zu, dann fragt {n}: „Und wie sieht das Wort aus, Base?“ Du zeigst es. {n} fährt mit dem Finger darüber.','Anbieten, es zusammen zu lesen','{n} wird rot, dann setzt ihr euch hin. Nach einer Stunde kann {n} den eigenen Namen und dreht das Blatt zufrieden hin und her.'),
('lachen','{n} erzählt einen Witz über einen Müller und drei Säcke und vergisst mitten darin, wie er endet.','Das Ende erfinden','Dein Ende ergibt überhaupt keinen Sinn. {n} muss sich an die Wand lehnen vor Lachen. Seitdem erzählt das halbe Dorf den Witz mit deinem Ende.','Warten','Ihr wartet. Es fällt {n} nicht ein. Am Abend klopft es, {n} ruft „Es war gar kein Mehl!“ durch die Tür und geht wieder.'),
('sorge','„Du siehst müde aus“, sagt {n}. Nicht als Vorwurf. Eher so, wie man sagt, dass es bald regnet.','Zugeben, dass es stimmt','„Gut“, sagt {n}. „Dann trage ich das da, und du gehst langsam.“ {n} nimmt dir ab, was du in der Hand hast, und ihr geht langsam.','Abwinken','„Mhm“, sagt {n}. Später steht ein Topf vor deiner Tür, noch warm. Es ist keine Nachricht dabei. Es braucht auch keine.'),
('zaun','{n} streicht einen Zaun, und es sieht aus, als würde der Zaun gewinnen.','Den zweiten Pinsel nehmen','Am Ende seid ihr beide gestreift. „Schön ist er nicht“, sagt {n}. „Aber man sieht, dass er von uns ist.“','Ratschläge geben','{n} hört sich alles an, drückt dir den Pinsel in die Hand und setzt sich. „Zeig mal“, sagt {n}. Reingelegt.'),
]
# ── Letzte Stufe: ein Andenken
M = [
('Der warme Stein','{n} legt dir einen flachen Stein in die Hand, glatt von vielen Jahren in einer Tasche. „Den hatte ich bei mir, als es schwer war. Mir geht es gut. Also brauche ich ihn nicht.“'),
('Das halbe Lied','{n} gibt dir ein Blatt mit ein paar Zeilen. „Das ist die erste Hälfte von einem Lied. Die zweite habe ich. So muss man sich immer wieder treffen.“'),
('Der Löffel mit deinem Zeichen','Ein geschnitzter Löffel, und am Stiel dein Zeichen. „Der hängt ab heute bei mir neben meinem“, sagt {n}. „Und der hier ist für dich, mit meinem drauf.“'),
('Die Mütze','„Die hat mein Vater getragen und sein Vater“, sagt {n}. „Mir ist sie zu klein und meinen Kindern peinlich. Du hast genau den richtigen Kopf dafür.“'),
('Der Haustürschlüssel','{n} drückt dir einen Schlüssel in die Hand. „Ich sperre nie ab. Aber ich wollte, dass du ihn hast. Für den Fall, dass ich einmal damit anfange.“'),
('Das Brett vom alten Haus','Ein kleines Stück Holz mit einer Kerbe. „Aus der Tür, durch die ich als Kind gegangen bin“, sagt {n}. „Ich habe es zweimal quer durchs Land getragen. Jetzt darf es hierbleiben.“'),
('Die Saat in der Dose','Eine Blechdose, darin eine Handvoll Samen. „Ich weiß nicht mehr, was es ist“, sagt {n}. „Steck sie irgendwo hin. Dann haben wir beide etwas, worauf wir neugierig sind.“'),
('Der Knopf','„Den hast du verloren, ganz am Anfang, als ich dich noch nicht leiden konnte“, sagt {n}. „Ich habe ihn aufgehoben. Ich weiß selbst nicht, warum.“'),
('Die Zeichnung','Ein Blatt, oft gefaltet. Darauf bist du, nicht besonders gut getroffen, aber du lachst. „So siehst du aus, wenn du denkst, es schaut keiner“, sagt {n}.'),
('Die Glocke','Eine winzige Glocke, wie man sie Lämmern umhängt. „Wenn du mich brauchst, läute“, sagt {n}. „Ich höre sie nicht, sie ist viel zu leise. Aber dann weißt du, dass du hättest rufen können.“'),
('Das Messer mit dem Sprung','„Der Griff hat einen Sprung, und es schneidet trotzdem“, sagt {n} und dreht es in der Hand. „Ich fand, das passt zu uns beiden.“'),
('Das leere Glas','{n} stellt ein Glas auf deinen Tisch, sauber und leer. „Da war der Honig drin, den wir damals geteilt haben. Ich bringe es dir zurück. Und dann füllst du es, und dann bringst du es mir zurück.“'),
]
# ── Antwort auf einen Brief: {auf} = Eingang je nach gewählter Antwort
V = [l.split('|') for l in '''auftakt_moosherz|ende_brief|Die drei Gänse sind inzwischen versöhnt. Der Streit war ein Irrtum, es waren von Anfang an vier. Ich habe den Siedlerbrief bei der Gelegenheit noch einmal herausgeholt und gelesen. Er ist kurz. Ich finde, man könnte eines Tages etwas dazuschreiben.
auftakt_moosherz|ende_saat|Mein Großvater, von dem ich Euch schrieb, hat sein Wort übrigens gehalten. Es hat sechs Jahre gedauert. Der Mann, dem er es gab, hat nie nachgefragt. Daran denke ich, wenn hier jemand nach Eurem Pfand fragt.
auftakt_rabenfels|ende_luege|Meine Töchter wollten wissen, wer da schreibt. Ich habe ihnen von Eurem Kind erzählt. Nun liegt ein Stoffhase bei. Ich soll ausrichten, er heiße Hauptmann und beiße nicht. Verratet am Tor niemandem, dass ich so etwas verschicke.
auftakt_rabenfels|ende_holz|Der Balken hat jetzt drei Kerben. Zwei Dörfer haben nachgezogen, als sie von Eurer hörten. Einer meiner Männer behauptet, die erste sei die tiefste. Ich habe nachgemessen. Er hat recht.
auftakt_salzbund|ende_handel|Mein Gefährte hat doch einen Posten gefunden, unter dem man es einträgt. Er steht jetzt ganz hinten im Buch, auf einer eigenen Seite. Die Überschrift lautet: Leute, zu denen wir gern wieder fahren. Es ist eine kurze Liste.
auftakt_salzbund|ende_feilsch|Meine Schwester hat Euren Brief gelesen und gesagt: Die schreiben ja freundlich, da ist etwas faul. Dann hat sie ihn eingesteckt und nicht mehr hergegeben. Ich musste ihn gegen zwei Fässer zurückkaufen. Ihr seht, in meiner Familie liegt es.
auftakt_ostmark|ende_zuhoeren|Der Becher steht jetzt auf dem Tisch, nicht mehr auf dem Brett. Mein Enkel hat daraus getrunken und gefragt, warum er einen Sprung hat. Da habe ich ihm von meinem Bruder erzählt, den ganzen Abend. Er hat gesagt, er hätte ihn gemocht. Ich glaube, das stimmt.
g_klamm|ende_handel|Ich habe hier einen, der mir die Buchstaben zeigt. Er sagt, ich drücke zu fest auf. Wie geht es der alten Wäscherin? Hat sie etwas gesagt? Ich habe noch ihr Halstuch. Ich wollte es nie stehlen. Mir war nur kalt.
g_klamm|ende_warnung|Ich habe der neuen Truppe gesagt, dass ich gehe. Der Anführer hat gelacht und dann nicht mehr. Jetzt helfe ich einem Schmied. Er hat mir einen Helm gezeigt, der passt. Ich habe gesagt, ich brauche keinen mehr. L.
g_krankheit|ende_wahrheit|Harm hat das undichte Fass bemerkt. Er stand gestern früh mit Pech und einem Pinsel da, ohne ein Wort. Ich habe ihm einen Tee gemacht, gegen nichts Bestimmtes. Er hat ihn ausgetrunken und gesagt, er schmecke scheußlich. So reden hier Freunde.
b_t_hund|ende_mittel|Der Schlafplatz wird benutzt. Ein Dachs hat ihn sich genommen. Mein Sohn sagt, wir sollen ihn lassen, also haben wir noch einen gebaut. Jetzt ist es einer für Euch und einer für den Dachs. Verwechselt sie nicht, er schnarcht.
b_hohlweg|ende_frei|Mein Junge hat auf dem Markt jemandem etwas zurückgegeben, das herunterfiel. Der Mann hatte es gar nicht gemerkt. Ich habe gefragt, warum er das gemacht hat. Er hat gesagt: Vielleicht bin ich jetzt so einer. Ich musste mich kurz umdrehen.
b_hohlweg|ende_junge|Ich bin jetzt gewachsen. Der Alte sagt, es liegt an Eurer Suppe, und drei Teller seien zu viel auf einmal. Ich kann einen Stollen abstützen. Wenn bei Euch einmal etwas abgestützt werden muss, dann schreibt. Jorin.
b_fremde|ende_halb|Der Kleine hat Euren Brief vorgelesen bekommen und dann zwei Tage geschnitzt. Es ist wieder ein Vogel geworden. Dieser hat einen offenen Schnabel. Er sagt, der erste war ja stumm, und wie soll er Euch da etwas erzählen.
b_m_fest|ende_sieg|Meine Frau dankt Euch, denn seit Eurem Brief steht der Stamm wieder im Hof. Ich hebe jetzt nur noch das Kalb. Es wird jeden Tag ein bisschen schwerer, das ist der ganze Trick. Sagt es niemandem. Beim nächsten Fest sehen wir uns. Bero.
b_m_fest|ende_nieder|Zu dem Fass muss ich etwas gestehen. Es ist leer. Ich habe es bewacht, wie versprochen, und dabei ist es leichter geworden. Ich habe ein neues hingestellt und einen anderen zum Bewachen gewählt. Er schaut schon so. Kommt bald. Bero.
b_m_fest|ende_sieg_freund|Auf dem Stuhl sitzt jetzt manchmal die Katze. Ich verscheuche sie nicht, ich sage ihr nur, für wen er ist. Mein Jüngster hat verloren, zum ersten Mal, und gesagt, das hätte Euch auch passieren können. Ich finde, er wird klug. Bero.
b_m_glocke|ende_bleibt|Der Kochtopf gehört einer Familie mit fünf Kindern. Sie haben sich ein Haus hergerichtet, das mit dem halben Dach. Jetzt läuten abends eine Glocke, ein Topf und zwei Deckel. Es ist ein furchtbarer Lärm. Ich habe seit zwanzig Jahren nichts Schöneres gehört. Rike.
b_s_armbrust|ende_sieg_menge|Es sind jetzt vierzehn, die allein vorne standen. Wir haben beschlossen, alle Namen in den Stiel zu ritzen, dann ist Ruhe. Eurer steht ganz oben. Darüber wurde nicht gestritten, und das will bei uns etwas heißen.
b_s_pass|ende_gut|Mein Großvater schläft. Er hat Euren Brief unter dem Kissen und behauptet, das sei wegen des schiefen Bettgestells. Grete der Maulesel bekommt seit Neuestem Honig auf das Brot. Ich frage mich, wer hier für wen arbeitet. Svanja.
b_spitzel|ende_falsch|Ihr habt geantwortet. Damit hatte ich nicht gerechnet. Ich habe den Brief meiner Base gezeigt, und sie hat gesagt, dann sei ja wenigstens einer dort anständig. Ich komme nicht zurück, noch nicht. Aber ich habe aufgehört, den Weg zu vergessen.
b_spitzel|ende_verbannt|Hier am Hafen hat mir jemand die Kasse zum Zählen gegeben. Ich habe gesagt, er soll das besser nicht tun. Da hat er gefragt, warum, und ich habe es erzählt, alles. Er hat mir die Kasse trotzdem gegeben. Sie hat gestimmt, auf die Münze genau.
b_t_deserteur|ende_frei|Eine der Ziegen heißt jetzt Feldwebel. Sie kommandiert alle herum, und keiner hört auf sie. Ich lache zum ersten Mal über das Wort. Ich dachte, das solltet Ihr wissen. Im Heu bei Euch habe ich gut geschlafen, trotz des Fiebers.
b_t_faehre|ende_sueden|Die Tür klemmt nicht mehr. Mein Mann hat sie abgehobelt, und jetzt fällt sie dauernd zu. Die Kinder vermissen das Klemmen. Wir haben noch eine Bank gebaut, vor das Haus. Darauf setzen sich Leute, die wir gar nicht kennen. Es fühlt sich sehr nach Zuhause an.
b_t_grubenbuch|ende_gut|Ich siegle jetzt ohne zu kleckern. Meistens. Letzte Woche kam ein Junge und wollte in die Grube. Ich habe gesagt: erst lesen lernen. Er hat gefragt, wozu. Damit du merkst, wenn einer etwas Falsches in das Buch schreibt, habe ich gesagt. Er fängt morgen an. Marta.
b_t_grubenbuch|ende_schlecht|Die Balken reichen jetzt für zwei Gänge. Gestern haben wir nachts angefangen, sie einzuziehen. Am Morgen ist Stahlmann hindurchgelaufen und hat nach oben geschaut. Er hat nichts gesagt. Aber er ist langsamer gegangen. Grete.
b_t_kraeuter|ende_mittel|Das Kind mit dem Grashalm kommt jetzt jeden Dienstag. Es kann elf Kräuter und pfeift unerträglich. Gestern hat es einer Frau im Wirtshaus gesagt, ich sei keine Hexe, ich sei bloß alt und habe recht. Ich lasse mir das auf ein Brett schreiben. Gundel.
b_t_mine|ende_gut|Meine Frau klopft jetzt manchmal zuerst. Drei Schläge, Pause. Und ich antworte im Schlaf, sagt sie. Wir haben eine Tochter bekommen. Sie klopft auch, mit dem Löffel, auf alles. Ich gehe nicht mehr hinunter. Ich baue Wiegen.
b_t_rauhut|ende_gut|Es hat geklopft, gestern Abend. Ich schreibe Euch nicht, wer es war, denn Briefe gehen durch viele Hände. Ich schreibe nur: Ich habe zwei Teller gedeckt. Und er isst noch immer zu schnell.
b_t_wasser|ende_gut|Mein Müller hat Euren Brief gesehen und gesagt, wenn das Wehr schon klemmt, dann könne es auch ein bisschen weiter klemmen. Wir backen am Samstag. Es wird zu viel, das sehe ich jetzt schon. Schickt doch jemanden mit einem Korb. Hedwig.
g_moor|ende_flucht_jannik|Ich hüte jetzt allein, vierzig Schafe, und der Bauer nennt mich beim ganzen Namen. Dem neuen, meine ich. Nachts heult hier manchmal ein Hund, und die Leute rücken zusammen und reden von Werwölfen. Ich sage dann nichts und lege ihm einen Knochen hinaus.
g_ostkamm|ende_handel|Mein Herr hat gefragt, warum drei Eichen auf der Liste fehlen. Ich habe gesagt, der Wurm sei drin. Sie sind kerngesund. Gestern habe ich darunter gegessen. Schöner Platz. Ich verstehe allmählich, worüber Ihr Euch so aufgeregt habt. Kuno.
g_prediger|ende_umkehr|In der Küche hat man mir die Suppe anvertraut. Gestern fragte mich einer, ob ich nicht früher gepredigt hätte. Ich habe ihm nachgeschenkt. Das war vermutlich meine beste Predigt. Sie war kurz, und alle sind satt geworden. Anshelm.
g_prediger|ende_vertreibung|Mein Junge hat hier einen Brunnen gegraben, mit den Nachbarskindern. Er ist knietief, und es ist Regenwasser darin. Er sagt, es schmecke wie bei Euch. Ich war lange wütend. Es wird jetzt weniger, und ich dachte, das solltet Ihr auch erfahren, nicht nur das andere. Agathe.
g_siegel|ende_rueckzug|Acht Umdrehungen, nicht neun. Danke, dass Ihr es ausgerichtet habt. Marlene hat mir geschrieben. Ein einziger Satz: Sie geht vier Minuten nach, soll das so sein? Ja, das soll so sein. Gesine wollte immer, dass man noch ein bisschen bleibt. Kaspar.
lene|ende_bleiben|Lene schreibt jetzt selbst. Hier ist es: ICH KAN SCHON REITEN AUF DEM HUND. Ich, Brun, schreibe dazu: Der Hund war einverstanden. Die Ohren auf dem Bild hat sie verbessert. Jetzt sind sie noch größer. Sie sagt, damit Ihr uns besser hört.
o_furtenau|ende_offen|Die vierzig Tage sind um. Keiner wollte gehen, und keiner wollte sie schicken. Der Stadtrat hat beschlossen, man habe sich verzählt, und fängt noch einmal von vorn an. Ich habe noch nie so gern für Leute gearbeitet, die nicht zählen können. Gerwin.
o_gast_brunnen|ende_kind|Berthe ist krank gewesen. Ich habe ihr den Eimer getragen und dabei geschimpft, über den Eimer, den Weg und das Wetter. Sie hat im Bett gelegen und gelacht, bis sie husten musste. Jetzt geht es ihr besser, und sie sagt, ich schimpfe nicht richtig. Oda.
o_gast_elske|ende_trauer|Ich habe angefangen, für den Nachbarn mitzukochen. Er kann nur Suppe. Es stehen wieder zwei Teller auf dem Tisch, aber diesmal kommt jemand. Ich rede noch mit meinem Jungen, abends. Ich weiß jetzt, dass er nicht antwortet. Es tut trotzdem gut. Elske.
o_hollerbrueck|ende_beichte|Gestern war kein Mehl zu holen, und sie kamen trotzdem. Der Alte aus Ginsterhof sagte, es sei ja Samstag. Wir haben auf den Grenzsteinen gesessen, jeder auf seiner Seite, und den Krug hinübergereicht. Das Jahr ist bald um. Ich fürchte mich ein bisschen davor. Anselm.
o_moosherz|ende_nein|Ich habe noch einen von den elf gefunden, der schlecht schläft. Das wären dann sechs. Er weiß es selbst noch nicht. Ich bringe ihm jeden Morgen die Akten persönlich und frage, wie die Nacht war. Geduld ist auch eine Feder. Irmentrud.
o_moosherz|ende_rat_offen|Der junge Brakel hat gefragt, wem er danken soll. Ich habe ihm Euren Brief gegeben. Er hat ihn abgeschrieben, zur Übung, ohne einen einzigen Klecks. Das Original möchte er behalten. Ich habe gesagt, da müsse er mit mir streiten. Irmentrud.
o_rabenfels|ende_flucht|Das Bild am Tor ist vom Regen verlaufen. Jetzt sieht es aus wie der Kastellan. Zweimal hat man ihn schon festgehalten. Er findet das nicht lustig, und deshalb ist es das umso mehr. Die Küche lässt grüßen. Wiebke.
o_rabenfels|ende_gestaendnis|Die Katze hat jetzt einen Namen, der Graf hat ihn ausgesucht. Sie heißt Frau Nachbarin. Er sagt guten Abend zu ihr, und wenn er glaubt, dass keiner hört, erzählt er ihr vom Tag. Ich höre natürlich alles. Ich sage nur nichts. Wiebke.'''.split('\n')]
assert all(len(v)==3 for v in V)
A("""create table if not exists public.feuer_geschichten (id text not null, kapitel int not null, titel text not null, text text not null, primary key (id, kapitel));
create table if not exists public.feuer_gehoert (player_id uuid not null references public.profiles(id) on delete cascade, geschichte text not null, npc_id bigint, erster text, kapitel int not null default 0, at timestamptz not null default now(), primary key (player_id, geschichte));
create table if not exists public.freund_szenen (id text primary key, text text not null, a text not null, a_text text not null, b text not null, b_text text not null);
create table if not exists public.freund_andenken (id int primary key, titel text not null, text text not null);
create table if not exists public.freund_momente (player_id uuid not null references public.profiles(id) on delete cascade, npc_id bigint not null, stufe int not null, name text not null, titel text not null, text text not null, at timestamptz not null default now(), primary key (player_id, npc_id, stufe));
create table if not exists public.nachhall_antworten (quest_id text not null, ende text not null, text text not null, primary key (quest_id, ende));
alter table public.nachhall add column if not exists antwort int;
""")
for t in ('feuer_geschichten','feuer_gehoert','freund_szenen','freund_andenken','freund_momente','nachhall_antworten'): A(f"alter table public.{t} enable row level security; revoke all on public.{t} from anon, authenticated;")
A('insert into public.feuer_geschichten (id, kapitel, titel, text) values\n' + ',\n'.join(f"({q(i)}, {n+1}, {q(t)}, {q(x)})" for i,t,k in G for n,x in enumerate(k)) + '\non conflict (id, kapitel) do update set titel = excluded.titel, text = excluded.text;\n')
A('insert into public.freund_szenen values\n' + ',\n'.join('(' + ', '.join(q(x) for x in s) + ')' for s in S) + '\non conflict (id) do nothing;\n')
A('insert into public.freund_andenken values\n' + ',\n'.join(f"({i+1}, {q(a)}, {q(b)})" for i,(a,b) in enumerate(M)) + '\non conflict (id) do nothing;\n')
A('insert into public.nachhall_antworten values\n' + ',\n'.join('(' + ', '.join(q(x) for x in v) + ')' for v in V) + '\non conflict (quest_id, ende) do nothing;\n')
A("""-- Wer erzählt heute weiter? Ein Kapitel am Tag; wer fehlt, hört später weiter. Ist die erzählende Person fort, übernimmt jemand anderes.
create or replace function public.feuer_naechstes(p_uid uuid) returns table (geschichte text, kapitel int, titel text, npc_id bigint, name text, erster text) language plpgsql stable security definer set search_path to 'public' as $f$
declare vid bigint := mein_dorf(p_uid); g feuer_gehoert; nid bigint; nname text; neu text;
begin
  if vid is null or exists (select 1 from feuer_gehoert f where f.player_id = p_uid and (f.at at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date) then return; end if;
  select f.* into g from feuer_gehoert f where f.player_id = p_uid and exists (select 1 from feuer_geschichten x where x.id = f.geschichte and x.kapitel = f.kapitel + 1) order by f.at desc limit 1;
  if g.geschichte is not null then
    select q.id, q.name into nid, nname from npcs q where q.id = g.npc_id and q.village_id = vid and q.tot_at is null and q.travel_to is null;
  else
    select x.id into neu from feuer_geschichten x where x.kapitel = 1 and not exists (select 1 from feuer_gehoert f where f.player_id = p_uid and f.geschichte = x.id) order by md5(p_uid::text || x.id) limit 1;
    if neu is null then return; end if;
  end if;
  if nid is null then
    select q.id, q.name into nid, nname from npcs q left join npc_relations r on r.npc_id = q.id and r.player_id = p_uid where q.village_id = vid and q.tot_at is null and q.travel_to is null and not q.namenlos and coalesce(q.zustand, 'gesund') = 'gesund'
      order by (select count(*) from feuer_gehoert f where f.player_id = p_uid and f.npc_id = q.id), coalesce(r.sympathy, 0) desc, q.id limit 1;
  end if;
  if nid is null then return; end if;
  return query select x.id, x.kapitel, x.titel, nid, nname, case when g.npc_id is not null and g.npc_id <> nid then g.erster end from feuer_geschichten x where x.id = coalesce(g.geschichte, neu) and x.kapitel = coalesce(g.kapitel, 0) + 1;
end $f$;
revoke all on function public.feuer_naechstes(uuid) from public, anon, authenticated;
create or replace function public.feuer_hoeren() returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); f record; t text; letzt boolean;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if spieler_lage(uid)->>'zustand' <> 'daheim' then raise exception 'Am Feuer sitzt du nur daheim.'; end if;
  select * into f from feuer_naechstes(uid); if f.geschichte is null then return json_build_object('ok', false, 'grund', 'Für heute ist die Geschichte zu Ende. Morgen geht es weiter.'); end if;
  select x.text into t from feuer_geschichten x where x.id = f.geschichte and x.kapitel = f.kapitel; letzt := not exists (select 1 from feuer_geschichten x where x.id = f.geschichte and x.kapitel = f.kapitel + 1);
  insert into feuer_gehoert (player_id, geschichte, npc_id, erster, kapitel, at) values (uid, f.geschichte, f.npc_id, f.name, f.kapitel, now())
    on conflict (player_id, geschichte) do update set kapitel = excluded.kapitel, at = now(), npc_id = excluded.npc_id where feuer_gehoert.kapitel = excluded.kapitel - 1;
  insert into npc_relations (npc_id, player_id, sympathy, loyalty) values (f.npc_id, uid, 1, 0) on conflict (npc_id, player_id) do update set sympathy = least(100, npc_relations.sympathy + 1), updated_at = now();
  return json_build_object('ok', true, 'titel', f.titel, 'kapitel', f.kapitel, 'text', t, 'letzt', letzt, 'npc', f.npc_id, 'name', f.name, 'look', (select look from npcs where id = f.npc_id),
    'vorher', case when f.erster is not null then f.name || ' rückt näher ans Feuer. „' || f.erster || ' hat mir erzählt, wie es weiterging.“' end);
end $f$;
revoke all on function public.feuer_hoeren() from public, anon; grant execute on function public.feuer_hoeren() to authenticated;

-- Freundschaft: bei 25, 45 und 70 Zuneigung ein eigener Augenblick, höchstens einer in 20 Stunden, jeder nur einmal je Person
create or replace function public.freund_naechster(p_uid uuid) returns table (npc_id bigint, name text, stufe int) language sql stable security definer set search_path to 'public' as $f$
  select n.id, n.name, s.stufe from npcs n join npc_relations r on r.npc_id = n.id and r.player_id = p_uid cross join (values (1, 25), (2, 45), (3, 70)) s(stufe, ab)
   where n.village_id = mein_dorf(p_uid) and n.tot_at is null and n.travel_to is null and not n.namenlos and r.sympathy >= s.ab
     and not exists (select 1 from freund_momente m where m.player_id = p_uid and m.npc_id = n.id and m.stufe = s.stufe) and not exists (select 1 from freund_momente m where m.player_id = p_uid and m.at > now() - interval '20 hours')
     and (s.stufe <> 2 or exists (select 1 from npc_profiles p where p.npc_id = n.id and p.geheimnis ~ '(^| )(Ich|ich|Mein|mein|mir)( |$)'))
   order by s.stufe, r.sympathy desc, n.id limit 1 $f$;
revoke all on function public.freund_naechster(uuid) from public, anon, authenticated;
create or replace function public.freund_moment(p_wahl int default null) returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); f record; s freund_szenen; a freund_andenken; g text; t text; tit text;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into f from freund_naechster(uid); if f.npc_id is null then return json_build_object('ok', false); end if;
  if f.stufe = 1 then
    select z.* into s from freund_szenen z order by exists (select 1 from freund_momente m where m.player_id = uid and m.titel = z.id), md5(f.npc_id || z.id) limit 1;
    if p_wahl is null then return json_build_object('ok', true, 'stufe', 1, 'npc', f.npc_id, 'name', f.name, 'look', (select look from npcs where id = f.npc_id), 'text', replace(s.text, '{n}', f.name), 'optionen', json_build_array(s.a, s.b)); end if;
    tit := s.id; t := replace(case when p_wahl = 1 then s.a_text else s.b_text end, '{n}', f.name);
  elsif f.stufe = 2 then
    select geheimnis into g from npc_profiles where npc_id = f.npc_id; tit := 'Ein Geheimnis';
    t := f.name || ' schaut sich um, ob jemand zuhört. „Ich habe das noch niemandem gesagt. ' || g || '“ Dann atmet ' || f.name || ' aus. „So. Jetzt sind wir zwei.“';
  else
    select z.* into a from freund_andenken z order by exists (select 1 from freund_momente m where m.player_id = uid and m.titel = z.titel), md5(f.npc_id || z.titel) limit 1; tit := a.titel; t := replace(a.text, '{n}', f.name);
  end if;
  insert into freund_momente (player_id, npc_id, stufe, name, titel, text) values (uid, f.npc_id, f.stufe, f.name, tit, t) on conflict do nothing;
  update npc_relations set sympathy = least(100, sympathy + 2), updated_at = now() where npc_id = f.npc_id and player_id = uid;
  insert into npc_memories (npc_id, player_id, kind, text, sympathy_delta) select f.npc_id, uid, 'gespraech', case f.stufe when 1 then 'Wir hatten einen guten Augenblick miteinander.' when 2 then 'Ich habe mein Geheimnis geteilt. Es ist gut aufgehoben.' else 'Ich habe ein Andenken verschenkt. An jemanden, der mir wichtig ist.' end, 2;
  return json_build_object('ok', true, 'stufe', f.stufe, 'npc', f.npc_id, 'name', f.name, 'look', (select look from npcs where id = f.npc_id), 'titel', case when f.stufe = 3 then tit end, 'text', t);
end $f$;
revoke all on function public.freund_moment(int) from public, anon; grant execute on function public.freund_moment(int) to authenticated;

-- Auf einen Brief antworten: zwei bis vier Tage später kommt noch einer
create or replace function public.brief_antworten(p_id bigint, p_wahl int) returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); n nachhall; t text; auf text;
begin
  select * into n from nachhall where id = p_id and player_id = uid and art = 'brief' and faellig_at <= now(); if n.id is null then raise exception 'Diesen Brief gibt es nicht.'; end if;
  if n.antwort is not null then return json_build_object('ok', true); end if;
  select x.text into t from nachhall_antworten x where x.quest_id = n.quest_id and x.ende = n.ende; if t is null then raise exception 'Auf diesen Brief kann man nicht antworten.'; end if;
  auf := (array['An mich gedacht, schreibt Ihr. Das habe ich zweimal gelesen.', 'Ihr sagt, ich soll wieder schreiben. Selber schuld.', 'Ein Platz für mich, schreibt Ihr. Ich habe es mir gemerkt.'])[greatest(1, least(3, p_wahl))];
  update nachhall set antwort = p_wahl where id = n.id;
  insert into nachhall (player_id, quest_id, ende, art, von, titel, text, npcs, faellig_at) values (uid, n.quest_id, n.ende || '+2', 'brief', n.von, n.titel, '„' || auf || ' ' || rtrim(t, '“') || '“', '{}', now() + make_interval(hours => 48 + (n.id % 3)::int * 20)) on conflict do nothing;
  return json_build_object('ok', true);
end $f$;
revoke all on function public.brief_antworten(bigint, int) from public, anon; grant execute on function public.brief_antworten(bigint, int) to authenticated;
-- Fundbuch zeigt auch gehörte Geschichten und Andenken
create or replace function public.fundbuch_liste() returns json language sql stable security definer set search_path to 'public' as $f$
  select json_build_object('gesamt', (select count(*) from ort_funde), 'funde', (select coalesce(json_agg(json_build_object('ort', ort_name(b.ort), 'titel', f.titel, 'text', f.text, 'at', b.at) order by b.at desc), '[]'::json) from fundbuch b join ort_funde f on f.ort = b.ort and f.nr = b.nr where b.player_id = auth.uid()),
    'geschichten', (select coalesce(json_agg(json_build_object('titel', x.titel, 'name', g.erster, 'gehoert', g.kapitel, 'kapitel', (select json_agg(y.text order by y.kapitel) from feuer_geschichten y where y.id = g.geschichte and y.kapitel <= g.kapitel), 'gesamt', (select count(*) from feuer_geschichten y where y.id = g.geschichte)) order by g.at desc), '[]'::json) from feuer_gehoert g join feuer_geschichten x on x.id = g.geschichte and x.kapitel = 1 where g.player_id = auth.uid()),
    'freunde', (select coalesce(json_agg(json_build_object('name', m.name, 'stufe', m.stufe, 'titel', case when m.stufe = 1 then 'Ein guter Augenblick' else m.titel end, 'text', m.text) order by m.at desc), '[]'::json) from freund_momente m where m.player_id = auth.uid()));
$f$;
""")
patch('naechster_schritt()', [
("'brief', jsonb_build_object('art', x.art, 'von', x.von, 'titel', x.titel, 'text', x.text));", "'brief', jsonb_build_object('art', x.art, 'von', x.von, 'titel', x.titel, 'text', x.text, 'antwort', x.art = 'brief' and exists (select 1 from nachhall n2 join nachhall_antworten a on a.quest_id = n2.quest_id and a.ende = n2.ende where n2.id = x.id and n2.antwort is null)));"),
("    -- 3. etwas ist fertig geworden\n", """    -- Freundschaft und Geschichten am Feuer (ab der ersten Geschichte)
    if qn >= 1 then
      select * into x from freund_naechster(uid);
      if x.npc_id is not null then s := s || jsonb_build_object('p', 2.7, 'id', 'freund' || x.npc_id || '_' || x.stufe, 'art', 'freund', 'ziel', x.npc_id, 'text', case x.stufe when 1 then x.name || ' winkt dich heran.' when 2 then x.name || ' möchte dir etwas anvertrauen.' else x.name || ' hat etwas für dich aufgehoben.' end, 'knopf', case x.stufe when 2 then 'Zuhören' else 'Hingehen' end); end if;
      select * into x from feuer_naechstes(uid);
      if x.geschichte is not null then s := s || jsonb_build_object('p', case when extract(hour from now() at time zone 'Europe/Berlin') >= 17 or extract(hour from now() at time zone 'Europe/Berlin') < 3 then 2.9 else 7.2 end, 'id', 'lager_' || x.geschichte || x.kapitel, 'art', 'lagerfeuer', 'text', case when x.kapitel = 1 then x.name || ' sitzt am Feuer und hat eine Geschichte für dich: „' || x.titel || '“.' else x.name || ' erzählt weiter: „' || x.titel || '“.' end, 'knopf', 'Dazusetzen'); end if;
    end if;
    -- 3. etwas ist fertig geworden
"""),
])
(pathlib.Path(__file__).resolve().parent.parent/'migrations'/'203_feuer_freunde.sql').write_text('-- Geschichten am Feuer, Freundschaft, Briefe beantworten\n'+'\n'.join(_p))
print(len(G), len(S), len(M), len(V))
