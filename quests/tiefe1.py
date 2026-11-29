# Quests mit Tiefe (1): vier leichte Geschichten. Kein einzelner Fehler entscheidet – am Ende zählt die Summe der Entscheidungen.
# Punkte: 'weg' = wie gut man die Sache insgesamt gelöst hat; 'gnade' = wie milde man war (ohne richtig oder falsch).
from qlib import O, B, P, S, R, MG, RZ, E, K

Q = []

def F(*flags, weg=0, gnade=0, **extra):
    f = dict(extra)
    if flags: f['flag'] = list(flags)
    pk = {k: v for k, v in (('weg', weg), ('gnade', gnade)) if v}
    if pk: f['punkte'] = pk
    return f or None

def ABR(ort, text, gut, mittel, schlecht, oben=3, unten=1, weiter='Sehen, was daraus wird'):
    return S(ort, text,
        O(weiter, gut, wenn={'punkte_min': {'weg': oben}}),
        O(weiter, mittel, wenn={'punkte_min': {'weg': unten}, 'punkte_max': {'weg': oben - 1}}),
        O(weiter, schlecht, wenn={'punkte_max': {'weg': unten - 1}}))

# ─────────────────────────── Brot und Schuld ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Auf dem Dorfplatz hält {A} einen Jungen am Kragen, mager wie ein Rechen, ein halbes Brot noch in der Faust. Um die beiden steht schon ein Kreis. {B} drängt sich nach vorn. „Drei Laibe in zwei Wochen. Ich sag es, wie es ist: an den Pranger mit ihm. Einen Tag. Sonst stiehlt nächste Woche jedes Balg im Tal.“ {A} sieht dich an, als hoffe er, du sagst etwas anderes.',
    O('„Lass ihn los, {A}. Er läuft nicht weg – oder, Junge?“', 'reden', folgen=F(gnade=1)),
    P('Den Jungen scharf ansehen: „Wer schickt dich?“', 'einschuechtern', 11,
      B('Er zuckt zusammen und stammelt: „Niemand. Vater ist krank. Und wir dürfen nicht … wir dürfen nichts mehr anschreiben.“ Bei dem Wort „anschreiben“ blickt er kurz zu {B}.', 'reden', F('blick')),
      B('Er presst die Lippen zusammen und starrt auf seine Füße. Ein paar Leute murmeln, du seist zu hart mit einem Kind.', 'reden', F(weg=-1))),
    O('„{B} hat recht. Gesetz ist Gesetz.“', 'pranger_frueh', folgen=F(gnade=-1)))
sz['pranger_frueh'] = S('dorf', '{B} nickt dir zu, zufrieden. {A} lässt den Jungen nicht los, aber sein Griff wird weicher. „Bevor wir ihn anbinden“, sagt er leise, „will ich wissen, warum. Ein Dieb, der nur Brot nimmt und das Messer liegen lässt, ist ein komischer Dieb.“',
    O('„Gut. Einen Tag Zeit, dann entscheiden wir.“', 'reden'),
    O('„Warum er stiehlt, ändert nichts.“', 'platz', folgen=F(weg=-1, gnade=-1)))
sz['reden'] = S('dorf', 'Der Junge heißt Jannik. Er wohnt mit seinem Vater in der Kate am Bach, unterhalb der Weiden – ein Ort, an dem man wohnt, wenn man sonst nirgends mehr wohnen kann. Mehr sagt er nicht. Er sagt es zu dir, nicht zu {B}.',
    O('Zur Kate am Bach gehen', 'kate'),
    O('Erst {A} fragen, was er eigentlich will', 'baecker'),
    O('{B} unter vier Augen sprechen', 'glaeubiger'))
sz['baecker'] = S('dorf', '{A} wischt sich die Hände an der Schürze ab, obwohl sie sauber sind. „Was ich will? Mein Brot bezahlt. Aber ich hab den Jungen gesehen, wie er beim Davonlaufen die Hälfte für später versteckt. Wer Hunger hat, versteckt nichts. Der bringt das jemandem.“ Er seufzt. „{B} will den Pranger, weil {B} immer den Pranger will. Ich will nur nicht der sein, der das Kind hinbringt.“',
    O('„Und wenn er es abarbeitet? Holz für deinen Ofen, jeden Morgen.“', 'kate', ergebnis='{A} denkt nach, dann nickt er langsam. „Wenn sein Vater es erlaubt. Stolze Leute, die vom Bach.“', folgen=F('arbeit_a', weg=1)),
    O('Zur Kate am Bach gehen', 'kate'))
sz['kate'] = S('wald', 'Die Kate am Bach lehnt sich gegen eine Weide, als bräuchte sie Halt. Drinnen sitzt ein Mann mit nur einem Arm am Feuer – Ortolf, früher Hauer in den Gruben. Er hustet, bevor er spricht. „Wenn du wegen dem Brot kommst: Wir zahlen. Irgendwann. Wir sind keine Bettler.“ Auf dem Tisch liegt ein Bogen Papier, mit einem Becher beschwert, als wolle man ihn nicht ansehen.',
    P('Unauffällig auf das Papier sehen', 'menschenkenntnis', 12,
      B('Ein Schuldschein, ausgestellt von {B}. Zwei Säcke Korn im letzten Winter – zurückzuzahlen mit einem Drittel jeder Ernte, „bis die Schuld getilgt ist“. Wer es genau liest, merkt: Sie wird nie getilgt sein. Ortolf hat dich gesehen. Er sagt nichts.', 'kate2', F('schein', weg=1)),
      B('Ortolf legt die Hand auf den Becher. „Das geht dich nichts an.“', 'kate2')),
    P('Seinen Husten ansehen', 'heilkunde', 11,
      B('Steinlunge, wie bei allen alten Hauern. Nicht ansteckend, nicht heilbar – aber mit Wärme und Brühe erträglicher. Er braucht keinen Pranger für seinen Sohn. Er braucht einen Winter ohne Kälte.', 'kate2', F('lunge')),
      B('Du weißt nicht, was es ist. Nur dass es nicht besser wird.', 'kate2')))
sz['kate2'] = S('wald', '„Der Junge hat das Brot für mich genommen“, sagt Ortolf schließlich, ohne aufzusehen. „Ich hab es ihm nicht befohlen. Ich hab es aber auch nicht verboten. Schreib das auf, wenn du willst.“',
    O('„Er könnte bei {A} Holz machen und das Brot abarbeiten. Kein Almosen. Arbeit.“', 'kate_arbeit', folgen=F('arbeit_o', weg=1)),
    O('„Ein Vater sollte sein Kind nicht stehlen lassen.“', 'kate_vorwurf', folgen=F(weg=-1, gnade=-1)),
    O('„Was steht in dem Schein von {B}?“', 'kate_schein', wenn={'flag': 'schein'}))
sz['kate_arbeit'] = S('wald', 'Ortolf sieht lange ins Feuer. „Arbeit ist kein Almosen“, wiederholt er, als probiere er die Worte aus. „Gut. Aber nur, wenn {B} uns dafür nicht noch ein Drittel davon nimmt.“', O('Zurück ins Dorf', 'glaeubiger'))
sz['kate_vorwurf'] = S('wald', 'Ortolf steht auf, und für einen Augenblick sieht man den Hauer, der er war. „Dann geh und sag es dem ganzen Dorf. Die wissen es sowieso. Die haben es immer gewusst.“ Er öffnet die Tür.', O('Zurück ins Dorf', 'glaeubiger'))
sz['kate_schein'] = S('wald', '„Steht drin, dass {B} uns im letzten Winter geholfen hat, als sonst keiner geholfen hat.“ Ortolf lacht, und es wird ein Husten. „Und dass {B} uns dafür gehört. Das steht nicht drin. Aber es ist so.“', O('Zurück ins Dorf, zu {B}', 'glaeubiger'))
sz['glaeubiger'] = S('dorf', '{B} sitzt vor dem Haus und schält Rüben, als hätte es nie einen Dieb gegeben. „Du warst am Bach.“ Keine Frage. „Dann hast du den Schein gesehen, oder er hat dir davon erzählt. Hör mir zu, bevor du mich verurteilst: Im letzten Winter hatte keiner Korn übrig. Ich schon. Ich hab es verliehen – an den Bach, an die Witwe am Hang, an halb Furtenau. Ohne mich hätten drei Familien gehungert. Ist es Wucher, wenn man der Einzige ist, der überhaupt etwas gibt?“',
    P('„Ein Drittel jeder Ernte, für immer? Senk es. Ein Zehntel, und nach drei Ernten ist Schluss.“', 'ueberreden', 13,
      B('{B} schnaubt, rechnet im Kopf, schnaubt wieder. „Fünf Ernten. Und kein Wort darüber im Wirtshaus.“ Ihr schlagt ein. Es fühlt sich an wie ein Sieg und schmeckt wie ein Kompromiss.', 'platz', F('zins', weg=1)),
      B('„Und wer verleiht nächsten Winter, wenn sich Verleihen nicht lohnt? Du?“ {B} schält weiter. Du hast keine Antwort, die nicht nach Predigt klingt.', 'platz')),
    P('„Entweder du zerreißt den Schein, oder ich lese ihn heute Abend auf dem Platz vor.“', 'einschuechtern', 14,
      B('{B} wird blass, dann rot. Der Schein wird nicht zerrissen – aber {B} streicht mit zitternder Hand das Drittel durch und schreibt ein Zehntel darüber. „Das vergesse ich dir nicht.“ Du glaubst es aufs Wort.', 'platz', F('zins', 'feind_b', weg=1, gnade=1)),
      B('„Lies vor, was du willst. Ich hab nichts Unrechtes getan, und das weiß jeder, der im Winter bei mir angeklopft hat.“ {B} steht auf und geht ins Haus. Die Tür fällt hart ins Schloss.', 'platz', F('feind_b', weg=-1)),
      wenn={'flag': 'schein'}),
    O('„Vielleicht hast du recht. Aber das Kind gehört nicht an den Pranger.“', 'platz', folgen=F(gnade=1)),
    O('„Das ist nicht meine Sache. Mir geht es um das Brot.“', 'platz'))
sz['platz'] = S('dorf', 'Am Abend steht das halbe Dorf auf dem Platz. Jannik sitzt auf dem Brunnenrand, die Hände im Schoß. {B} hat den Strick schon mitgebracht. {A} sieht dich an. Alle sehen dich an – du warst den ganzen Tag unterwegs, also sollst du sagen, wie es ausgeht.',
    O('„Jannik macht {A} jeden Morgen Holz, bis das Brot bezahlt ist. Sein Vater ist einverstanden.“', 'platz_arbeit', wenn={'flag_eines': ['arbeit_o', 'arbeit_a']}),
    O('Den Schuldschein laut vorlesen', 'platz_schein', wenn={'flag': 'schein'}),
    O('„Der Junge hat gestohlen, weil sein Vater krank ist und kein Holz mehr hat. Ein Pranger heilt keine Lunge.“', 'platz_rede', wenn={'flag': 'lunge'}),
    O('„Bindet ihn an. Einen Tag, nicht länger.“', 'platz_pranger', folgen=F(weg=-1, gnade=-1)))
sz['platz_arbeit'] = S('dorf', 'Ein Murmeln geht durch die Menge. {B} öffnet den Mund, schließt ihn wieder – gegen Arbeit lässt sich schlecht etwas sagen, ohne dass man selbst wie der Dieb aussieht. Jannik sieht {A} an, und {A} nickt ihm zu.',
    O('Weiter', 'abrechnung', folgen=F(weg=1)))
sz['platz_schein'] = S('dorf', 'Du liest. Erst ist es still, dann wird es laut. Die Witwe vom Hang ruft, dass sie auch so einen Schein hat. Jemand aus der hinteren Reihe ruft, ohne {B} hätte er seine Kinder begraben. Beides ist wahr. {B} steht mitten auf dem Platz und sagt nichts, und zum ersten Mal sieht {B} alt aus.',
    O('„Niemand sagt, dass {B} ein schlechter Mensch ist. Nur dass ein Drittel für immer zu viel ist.“', 'abrechnung', folgen=F(weg=1, gnade=1)),
    O('Schweigen und die Leute reden lassen', 'abrechnung', folgen=F('bloss')))
sz['platz_rede'] = S('dorf', 'Ein paar Alte nicken. Die Steinlunge kennen sie alle – jeder hat einen Vater, einen Onkel, einen Bruder, der so gehustet hat. Der Strick in {B}s Hand hängt plötzlich nur noch herum.',
    O('Weiter', 'abrechnung', folgen=F(weg=1)))
sz['platz_pranger'] = S('dorf', 'Sie binden Jannik an den Pfahl neben dem Brunnen. Er weint nicht. Das ist fast schlimmer. Am nächsten Morgen ist er frei, und am übernächsten ist die Kate am Bach leer – Ortolf und der Junge sind in der Nacht gegangen, ohne dass einer weiß, wohin.',
    O('Weiter', 'abrechnung'))
sz['abrechnung'] = ABR('dorf', 'Ein paar Tage später spricht man im Dorf noch immer über den Abend auf dem Platz.', 'ende_gut', 'ende_mittel', 'ende_schlecht')
sz['ende_gut'] = E('dorf', 'Jannik hackt jeden Morgen Holz hinter dem Backhaus, und manchmal steckt ihm {A} ein warmes Brötchen zu, das niemand gezählt hat. Ortolf hustet noch, aber in der Kate brennt jetzt ein Feuer. {B} verleiht weiter – zu einem Zehntel, und es kommen mehr Leute als früher. Ob {B} dir je verzeiht, ist eine andere Frage. Gerecht war es vielleicht nicht für alle. Aber niemand hat an einem Pfahl gestanden.',
    {'sym': {'A': 5, 'B': -2}, 'merkt': {'A': '{held} hat die Sache mit dem Jungen vom Bach so gelöst, dass keiner das Gesicht verloren hat – fast keiner.'},
     'chronik': ['t_brot_gut', 'Ich habe verhindert, dass ein hungriger Junge an den Pranger kam, und seinem Vater einen Ausweg gezeigt.'], 'dorf': {'stimmung': 4}})
sz['ende_mittel'] = E('dorf', 'Der Junge kommt ohne Pranger davon, aber nicht ohne Gerede. {A} grüßt dich freundlich, {B} gar nicht mehr. Die Kate am Bach bleibt eine Kate am Bach. Manchmal ist das Beste, was man erreichen kann, dass es nicht schlimmer wird.',
    {'sym': {'A': 3, 'B': -1}, 'chronik': ['t_brot', 'Ich habe mich um den Brotdieb vom Bach gekümmert. Es ist nicht schlimmer geworden – besser auch nicht viel.'], 'dorf': {'stimmung': 1}})
sz['ende_schlecht'] = E('dorf', 'Das Brot ist bezahlt, auf die eine oder andere Weise. {B} hat recht behalten, und im Dorf stiehlt tatsächlich keiner mehr. Am Bach wohnt jetzt niemand. Im Frühjahr findet ein Hirte zwei Paar Fußspuren, die nach Osten führen, und eine einarmige Gestalt, die er von weitem gesehen haben will. Mehr erfährt man nicht.',
    {'sym': {'A': -2, 'B': 3}, 'chronik': ['t_brot_hart', 'Ein Junge stahl Brot, und ich habe zugesehen, wie man ihn an den Pranger band. Danach sind er und sein Vater fortgegangen.'], 'dorf': {'stimmung': -3}})
Q.append(dict(id='t_brot', titel='Brot und Schuld', schwierigkeit=1, kurz='{A} hat einen Jungen beim Brotdiebstahl erwischt. {B} will ihn an den Pranger stellen. Ein Tag Zeit, um herauszufinden, warum er stiehlt.',
    rollen={'A': 'Wer bestohlen wurde', 'B': 'Wer im Winter Korn verleiht'}, start='auftrag', szenen=sz))

# ─────────────────────────── Der Hund des Köhlers ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', '{A} hat vier tote Schafe hinter dem Pferch gefunden, die Kehlen aufgerissen. Und daneben, am Morgen, den großen grauen Hund von Brandt, dem Köhler. „Mit Blut an der Schnauze“, sagt {A}. „Wer Schafe reißt, reißt auch Kinder. Der Hund muss weg, so ist es Brauch.“ Brandt steht dabei, die Mütze in den Händen, und sagt nur: „Er hat meinen Sohn aus dem Mühlbach gezogen. Letzten Sommer.“',
    O('Den Pferch selbst ansehen', 'pferch'),
    O('Mit Brandt reden', 'brandt'),
    O('„Brauch ist Brauch. Bringen wir es hinter uns.“', 'schnell', folgen=F(weg=-1, gnade=-1)))
sz['schnell'] = S('dorf', 'Brandt sieht dich an, als hättest du ihn geschlagen. {B}, der danebensteht, räuspert sich. „Vielleicht sollte man wenigstens nachsehen, ob es überhaupt der Hund war. Bei vier Schafen in einer Nacht …“', O('„Na gut. Sehen wir nach.“', 'pferch'), O('„Es war der Hund. Wer sonst?“', 'urteil', folgen=F(weg=-1)))
sz['brandt'] = S('wald', 'Brandt lebt mit seinem Sohn drei Wegstunden draußen im Wald, bei den Meilern. Heute ist er gekommen, um Holzkohle zu verkaufen, und der Hund ist ihm in der Nacht entwischt. „Er läuft nachts herum, das stimmt. Aber er hat nie ein Schaf angerührt. Wir haben selbst Ziegen.“ Er zögert. „Er hatte Blut an der Schnauze, das stimmt auch. Ich weiß nicht, wessen.“',
    P('Ihm genau zuhören – lügt er?', 'menschenkenntnis', 11, B('Er lügt nicht. Er hat Angst, dass er sich irrt – das ist etwas anderes.', 'pferch', F('ehrlich')), B('Du kannst ihn nicht lesen. Ein Mann, der seinen Hund liebt, sagt, was er sagen muss.', 'pferch')),
    O('Zum Pferch', 'pferch'))
sz['pferch'] = MG('dorf', 'Am Pferch ist der Boden aufgewühlt, Wolle hängt am Zaun. Im Matsch Spuren über Spuren – Schafe, Menschen, Hund. Und vielleicht noch etwas.', 'spuren', 2, 'Die Spuren am Pferch',
    B('Zwischen den Hundespuren findest du schmalere, die in einer geraden Linie laufen, die Hinterpfote in den Abdruck der Vorderpfote gesetzt. Ein Wolf läuft so. Ein Hund bummelt. Hier waren zwei Tiere.', 'spuren_gut', F('wolf', weg=1)),
    B('Spuren, Spuren, Spuren. Du kannst nichts mit Sicherheit sagen – nur dass hier viel los war.', 'spuren_nichts'),
    spieltext='Merk dir, welche Spuren in welcher Reihenfolge über den Matsch laufen.')
sz['spuren_gut'] = S('dorf', 'Du folgst der geraden Spur bis zum Waldrand. Dort, im Gebüsch, liegt das fünfte Schaf – angefressen, wie es nur ein Wolf tut. Und daneben, im Dreck, Hundehaare. Grau. Es sieht aus, als hätte hier etwas gekämpft.',
    O('„Der Hund hat den Wolf vertrieben. Darum das Blut.“', 'deutung_held', folgen=F(weg=1)),
    O('„Vielleicht haben sie zusammen gejagt. Das kommt vor.“', 'deutung_zweifel'))
sz['spuren_nichts'] = S('dorf', '{B} kratzt sich am Kinn. „Wenn man es nicht weiß, weiß man es nicht. Dann bleibt nur, was man glaubt.“',
    P('Am Hund riechen und nachsehen, woher das Blut stammt', 'heilkunde', 12,
      B('Unter dem Fell an der Schulter: eine frische Bisswunde, tief. Das Blut an der Schnauze ist nicht nur Schafsblut. Der Hund hat mit etwas gekämpft, das zurückgebissen hat.', 'deutung_held', F('biss', weg=1)),
      B('Blut ist Blut. Der Hund knurrt, als du ihm zu nahe kommst.', 'urteil')),
    O('Zum Urteil', 'urteil'))
sz['deutung_held'] = S('dorf', '{A} hört zu, verschränkt die Arme. „Schöne Geschichte. Und wenn sie nicht stimmt, und nächste Woche liegt mein Enkel im Gras?“ Es ist keine dumme Frage. Es ist die Frage, um die es geht.',
    O('„Dann trage ich die Schuld. Ich sage es dir ins Gesicht.“', 'urteil', folgen=F(weg=1, gnade=1)),
    O('„Brandt soll ihn nachts anbinden. Bei Wiederholung entscheidest du.“', 'urteil', folgen=F('kette', weg=1)),
    O('„Die Wahrheit ist manchmal nur, was wahrscheinlich ist.“', 'urteil'))
sz['deutung_zweifel'] = S('dorf', 'Brandt wird bleich. {A} nickt grimmig. „Siehst du. Hunde, die mit Wölfen gehen, gibt es.“ Gibt es das? Die Alten sagen ja. Die Jäger sagen: selten. Du weißt es nicht.',
    O('Zum Urteil', 'urteil', folgen=F(weg=-1)))
sz['urteil'] = S('dorf', 'Brauch ist: Wer ein Tier reißen lässt, zahlt den Schaden, und das Tier wird erschlagen. Der Brauch fragt nicht nach Wölfen oder Mühlbächen. {A} wartet. Brandt wartet. Der Hund liegt zu Brandts Füßen und leckt sich die Schulter.',
    O('„Der Hund lebt. Brandt zahlt ein Schaf, die Wölfe zahlen die anderen drei.“', 'u_milde', folgen=F(gnade=1)),
    O('„Der Hund lebt, aber er bleibt im Wald. Kommt er noch einmal ins Dorf, ist er tot.“', 'u_mitte'),
    O('„Der Brauch gilt. Der Hund stirbt, Brandt zahlt nichts.“', 'u_hart', folgen=F(gnade=-1)),
    P('„Wir gehen auf Wolfsjagd. Wer den Wolf bringt, beweist, wer es war.“', 'spuren', 13,
      B('Ihr findet ihn zwei Tage später, alt, mit einer zerbissenen Flanke – vom Kampf mit einem großen Hund. Er wird nie wieder ein Schaf reißen. {A} sagt lange nichts, dann geht er zu Brandt und gibt ihm die Hand.', 'abrechnung', F('jagd', weg=2)),
      B('Ihr sucht zwei Tage, findet Losung, Haare, nichts. Der Wolf ist weitergezogen – oder es gab ihn nie. Am Ende muss doch entschieden werden.', 'u_mitte')))
sz['u_milde'] = S('dorf', '{A} spuckt aus. „Du hast hier nichts zu sagen.“ Aber er widerspricht auch nicht. Brandt drückt dir wortlos die Hand, seine ist schwarz von Kohle.', O('Weiter', 'abrechnung'))
sz['u_mitte'] = S('dorf', 'Niemand ist zufrieden, also ist es vielleicht gerecht. Brandt nimmt den Hund an den Strick und geht, ohne sich umzusehen.', O('Weiter', 'abrechnung', folgen=F(weg=0)))
sz['u_hart'] = S('dorf', 'Brandt macht es selbst. Er lässt keinen anderen an den Hund. Hinter dem Pferch, mit der Axt, ein Schlag. Dann trägt er ihn in den Wald. Am Abend sagt {B} leise: „Ob es der Hund war, wissen wir jetzt nie.“',
    O('Weiter', 'abrechnung', folgen=F(weg=-1)))
sz['abrechnung'] = ABR('dorf', 'Eine Woche vergeht.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=3, unten=1)
sz['ende_gut'] = E('dorf', 'Keine toten Schafe mehr. Brandt bringt im Herbst einen Sack Holzkohle vorbei, „für den, der zugehört hat“, und {A} brummt etwas, das fast nach Dank klingt. Manchmal sieht man nachts einen großen grauen Schatten am Waldrand entlanglaufen – nicht ins Dorf, sondern um es herum, wie eine Wache, die keiner bestellt hat.',
    {'sym': {'A': 2, 'B': 3}, 'chronik': ['t_hund_gut', 'Ich habe herausgefunden, dass ein Wolf die Schafe gerissen hat und nicht der Hund des Köhlers Brandt.'],
     'journal': ['brandt', 'Brandt der Köhler', 'Brandt brennt Holzkohle draußen im Wald. Sein großer grauer Hund hat einmal seinen Sohn aus dem Mühlbach gezogen.'], 'dorf': {'waren': 3, 'stimmung': 2}})
sz['ende_mittel'] = E('dorf', 'Der Streit ist beigelegt, wenn auch nicht vergessen. {A} zählt seine Schafe jetzt zweimal am Tag. Brandt kommt seltener ins Dorf. Wer recht hatte, weiß man nicht – und vielleicht ist das in dieser Gegend der Normalfall.',
    {'sym': {'A': 1, 'B': 1}, 'chronik': ['t_hund', 'Ich habe im Streit um den Hund des Köhlers geschlichtet. Wer die Schafe gerissen hat, weiß bis heute keiner sicher.']})
sz['ende_schlecht'] = E('dorf', 'Zwei Wochen später liegen wieder drei Schafe hinter dem Pferch. Kein Hund weit und breit. {A} sagt kein Wort dazu, aber er geht dir aus dem Weg. Brandt verkauft seine Kohle jetzt in Furtenau.',
    {'sym': {'A': -2, 'B': -1}, 'chronik': ['t_hund_falsch', 'Wir haben den Hund des Köhlers erschlagen lassen. Danach rissen die Wölfe weiter Schafe.'], 'dorf': {'nahrung': -3, 'stimmung': -2}})
Q.append(dict(id='t_hund', titel='Der Hund des Köhlers', schwierigkeit=1, kurz='Vier Schafe von {A} sind gerissen, und daneben stand der Hund des Köhlers – mit Blut an der Schnauze. Der Brauch verlangt seinen Tod. Der Köhler sagt, der Hund habe seinen Sohn gerettet.',
    rollen={'A': 'Wem die Schafe gehören', 'B': 'Wer zweifelt'}, start='auftrag', szenen=sz))

# ─────────────────────────── Das Spottlied ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Seit drei Abenden singt jemand im Wirtshaus ein Lied über {A}. Ein gutes Lied – das ist das Problem. Es reimt „Scheffel“ auf „Löffel“ und erzählt, wie {A} beim Kornmessen den Daumen in die Schale hält. Die Leute lachen. {A} lacht nicht. „Find heraus, wer das singt. Und sorg dafür, dass es aufhört.“',
    O('„Hältst du den Daumen in die Schale?“', 'frage', folgen=F('gefragt')),
    O('„Ich höre mich um.“', 'wirtshaus'))
sz['frage'] = S('dorf', '{A} wird rot. „Einmal. Vor drei Jahren, als die Ernte schlecht war und ich drei Mäuler zu stopfen hatte. Einmal! Und seitdem misst jeder bei mir doppelt nach.“ Er sieht dich an. „Glaubst du mir?“',
    P('Ihn ansehen und abwägen', 'menschenkenntnis', 12, B('Er sagt die Wahrheit – oder zumindest das, was er sich selbst inzwischen glaubt. Die Scham in seinem Gesicht ist echt.', 'wirtshaus', F('wahr_einmal', weg=1)),
      B('Du weißt es nicht. Wer etwas einmal getan hat, sagt immer, es sei nur einmal gewesen.', 'wirtshaus')),
    O('„Das spielt keine Rolle. Ich finde den Sänger.“', 'wirtshaus'))
sz['wirtshaus'] = S('dorf', 'Im Wirtshaus ist es voll. Der Wirt zuckt die Schultern: „Wer das Lied angefangen hat? Das weiß keiner mehr. Jetzt singen es alle.“ Aber in der Ecke sitzt {B}s Tochter Liesel mit einer Fiedel auf dem Schoß und tut sehr beschäftigt mit einer Saite.',
    O('Mit Liesel reden', 'liesel'),
    P('Die Leute zum Reden bringen', 'ueberreden', 11, B('Nach zwei Bechern erzählt der Fuhrmann, dass Liesel das Lied zum ersten Mal gespielt hat. „Und {B} hat ihr den Text vorgesagt, wenn sie hängen blieb.“', 'liesel', F('b_text')),
      B('Alle sagen, sie wissen nichts. Alle grinsen dabei.', 'liesel')))
sz['liesel'] = S('dorf', 'Liesel ist sechzehn und spielt besser als jeder im Tal. „Das Lied ist von mir“, sagt sie trotzig, bevor du fragen kannst. „Und es ist wahr. Meine Mutter hat bei {A} Korn gekauft und es zu Hause nachgewogen. Es hat gefehlt.“',
    O('„Wann war das?“', 'liesel_wann'),
    O('„Ein Lied kann einen Mann ruinieren, Liesel. Auch wenn es wahr ist.“', 'liesel_ruin', folgen=F(gnade=1)),
    O('„Wer hat dir den Text gegeben?“', 'liesel_b', wenn={'flag': 'b_text'}))
sz['liesel_wann'] = S('dorf', '„Vor drei Jahren. Im Hungerwinter.“ Sie zögert. „Seitdem nicht mehr, glaub ich. Aber das reimt sich nicht.“', O('Weiter', 'abwaegen', folgen=F('drei_jahre', weg=1)))
sz['liesel_ruin'] = S('dorf', 'Liesel sieht auf ihre Fiedel. „Er ruiniert sich selbst. Ich sing nur drüber.“ Aber sie klingt nicht mehr ganz so sicher.', O('Weiter', 'abwaegen'))
sz['liesel_b'] = S('dorf', 'Sie wird still. „Mein Vater sagt, {A} will ihm das Weiderecht am Hang streitig machen. Wenn {A} vor dem Rat dasteht wie ein Betrüger, glaubt ihm keiner.“ Das Lied ist also nicht nur ein Lied. Es ist ein Messer, und {B} führt es.',
    O('Weiter', 'abwaegen', folgen=F('intrige', weg=1)))
sz['abwaegen'] = S('dorf', 'Du sitzt eine Weile allein bei einem Becher Dünnbier. Das Lied ist wahr – oder war es einmal. Es wird gesungen, weil es gut ist, und weil jemand es will. {A} will, dass es aufhört. Liesel will, dass man sie hört. Und das ganze Wirtshaus will lachen.',
    O('Liesel bitten, ein neues Lied zu machen – über etwas anderes', 'neues_lied'),
    O('{A} raten, sich hinzustellen und es zuzugeben', 'gestaendnis', wenn={'flag_eines': ['wahr_einmal', 'drei_jahre']}),
    O('{B} zur Rede stellen', 'b_rede', wenn={'flag': 'intrige'}),
    O('Liesel das Singen im Wirtshaus verbieten lassen', 'verbot', folgen=F(gnade=-1)))
sz['neues_lied'] = MG('dorf', 'Liesel verschränkt die Arme. „Ein neues Lied? Worüber denn? Hier passiert ja nichts.“ Du nimmst die Trommel vom Haken. „Dann passiert jetzt was. Spiel.“ Und das Wirtshaus soll mitklatschen.', 'trommel', 2, 'Das Wirtshaus mitreißen',
    B('Erst zögerlich, dann stampft das ganze Wirtshaus mit. Liesel singt etwas über einen Fuhrmann, dessen Ochse klüger ist als er, und der Fuhrmann lacht am lautesten. Über {A} singt an diesem Abend keiner mehr.', 'gestaendnis_frage', F('neues', weg=1)),
    B('Du kommst aus dem Takt, die Leute lachen – über dich. Liesel grinst. „Lass es lieber.“ Später am Abend hört man wieder den Reim von Scheffel und Löffel.', 'gestaendnis_frage'),
    spieltext='Schlag die Trommel im Takt – das Wirtshaus soll mitstampfen.')
sz['gestaendnis_frage'] = S('dorf', 'Am nächsten Morgen fragt {A}, was du erreicht hast.',
    O('{A} raten, sich hinzustellen und es zuzugeben', 'gestaendnis', wenn={'flag_eines': ['wahr_einmal', 'drei_jahre']}),
    O('„Es wird leiser werden. Lass es.“', 'abrechnung'))
sz['gestaendnis'] = S('dorf', '„Zugeben?“ {A} lacht ungläubig. „Damit sie mich auslachen?“ – „Sie lachen jetzt schon“, sagst du. „Wer es selbst sagt, nimmt dem Lied den Witz.“',
    P('Ihn überzeugen', 'ueberreden', 13,
      B('Am Sonntag steht {A} nach dem Kornmarkt auf und sagt es: einmal, im Hungerwinter, und es tut ihm leid. Er zahlt Liesels Mutter den Fehlbetrag zurück – doppelt. Es ist still. Dann sagt der Wirt: „Na. Ein Löffel ist ja nicht die Welt.“ Und ein paar lachen, aber anders.', 'abrechnung', F('gestanden', weg=2, gnade=1)),
      B('„Nein. Niemals. Das wäre mein Ende.“ {A} schlägt die Tür zu. Das Lied bleibt.', 'abrechnung')))
sz['b_rede'] = S('dorf', '{B} lehnt am Gatter und tut überrascht. „Ich? Ein Lied? Ich kann nicht mal pfeifen.“ Dann, als du nicht lockerlässt: „Na und? Es ist wahr. Und das Weiderecht am Hang gehört meiner Familie seit drei Generationen.“',
    P('„Dann klär das vor dem Rat. Nicht mit dem Mund deiner Tochter.“', 'einschuechtern', 12,
      B('{B} sieht dich lange an, dann nickt er knapp. „Das Lied hört auf. Aber über die Weide reden wir noch.“ Ein Streit weniger, ein ehrlicherer mehr.', 'abrechnung', F('b_gestoppt', weg=1)),
      B('„Und du klär deine Sachen und lass meine.“ {B} geht. Das Lied wird an diesem Abend lauter gesungen als je zuvor.', 'abrechnung', F(weg=-1))),
    O('„Ich sage {A} nichts davon – wenn das Lied aufhört.“', 'abrechnung', ergebnis='{B} zögert, dann schlägt er ein. Ein Handel unter der Hand. Er hält – vorerst. Und du weißt jetzt etwas über {B}, das {A} nicht weiß.', folgen=F('mitwisser', weg=1)))
sz['verbot'] = S('dorf', 'Der Wirt verbietet die Fiedel. Liesel spielt danach draußen auf dem Platz, und es kommen mehr Leute als vorher. Verbotene Lieder sind die besten.', O('Weiter', 'abrechnung', folgen=F(weg=-1)))
sz['abrechnung'] = ABR('dorf', 'Zwei Wochen später.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=3, unten=1)
sz['ende_gut'] = E('dorf', 'Über {A} singt keiner mehr – oder wenn, dann eine Strophe, in der er am Ende die Schale freiwillig umdreht. Liesel spielt jetzt jeden Samstag, und die Leute kommen ihretwegen. Ob die Sache mit der Weide gut ausgeht, ist eine andere Geschichte. Aber sie wird mit offenen Karten gespielt.',
    {'sym': {'A': 4, 'B': 1}, 'chronik': ['t_lied_gut', 'Ich habe den Streit um das Spottlied auf {A} beigelegt, ohne der Sängerin den Mund zu verbieten.'], 'dorf': {'stimmung': 5}})
sz['ende_mittel'] = E('dorf', 'Das Lied wird leiser, wie alle Lieder irgendwann. {A} misst sein Korn jetzt öffentlich auf dem Platz, mit zwei Zeugen. Ein wenig Würde hat er verloren, ein wenig Vertrauen gewonnen. Ein Tausch, den man im Tal öfter macht.',
    {'sym': {'A': 2}, 'chronik': ['t_lied', 'Ich habe versucht, das Spottlied über {A} zum Schweigen zu bringen. Es ist leiser geworden.'], 'dorf': {'stimmung': 1}})
sz['ende_schlecht'] = E('dorf', 'Das Lied hat jetzt sieben Strophen. In der siebten kommst du vor – als der, der „für einen Scheffel Korn den Mund verkauft“. {A} spricht kaum noch mit jemandem. Liesel ist die berühmteste Sängerin im Tal. Es gibt schlimmere Arten, berühmt zu werden. Und schlimmere, vergessen zu werden.',
    {'sym': {'A': -1, 'B': 1}, 'chronik': ['t_lied_schlecht', 'Ich sollte ein Spottlied zum Schweigen bringen. Jetzt komme ich selbst darin vor.'], 'dorf': {'stimmung': -1}})
Q.append(dict(id='t_lied', titel='Das Spottlied', schwierigkeit=1, kurz='Im Wirtshaus singt man ein Lied darüber, wie {A} beim Kornmessen betrügt. {A} will, dass es aufhört. Nur: Ist das Lied wahr?',
    rollen={'A': 'Wer das Korn misst', 'B': 'Wer am Hang weidet'}, start='auftrag', szenen=sz))

# ─────────────────────────── Die Becher am Kreuzweg ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', '{A} kommt mit leerem Beutel vom Kreuzweg-Markt zurück, das Gesicht rot vor Scham. Ein Hütchenspieler hat ihm den Erlös von drei Fässern Most abgenommen. „Ich hab gesehen, wo der Stein war. Ich schwör’s! Er muss ihn weggezaubert haben.“ Zaubern kann keiner. Aber falsch spielen kann jeder, der Übung hat.',
    O('„Ich hole dir dein Silber zurück.“', 'reise'),
    O('„Wer um Silber spielt, kann Silber verlieren.“', 'reise_kalt', folgen=F(gnade=-1)))
sz['reise_kalt'] = S('dorf', '{A} sieht dich an wie ein geprügelter Hund. {B} mischt sich ein: „Der Kerl kommt jede Woche. Letzten Monat hat er die Witwe vom Hang ausgenommen. Wenn keiner was tut, nimmt er das ganze Tal aus.“', O('„Na gut. Ich sehe mir den Kerl an.“', 'reise'))
sz['reise'] = R('wald', 'Der Weg zum Kreuzweg-Markt führt über die Furt und durch den Erlenwald.', 25, 'markt', unterwegs='Du gehst zum Kreuzweg-Markt.')
sz['markt'] = S('stadt', 'Der Kreuzweg-Markt ist ein Gewimmel aus Ständen, Hühnern und Geschrei. Der Hütchenspieler sitzt auf einem umgedrehten Fass, ein hagerer Mann mit flinken Händen und einem Lächeln, das nichts kostet. Drei Becher, ein Stein. Neben ihm lehnt ein breiter Kerl an der Wand und gähnt. Zu breit, um nur zuzusehen.',
    O('Eine Weile zusehen', 'zusehen'),
    O('Sofort mitspielen', 'spiel', folgen=F(weg=-1)),
    O('Den breiten Kerl ansprechen', 'kerl'))
sz['zusehen'] = S('stadt', 'Du siehst zu. Ein Bauer gewinnt zweimal, verliert dann alles. Ein zweiter gewinnt einmal – und du siehst, wie der Hütchenspieler beim letzten Tausch den Stein zwischen zwei Fingern hält, statt ihn unter den Becher zu legen.',
    P('Den Griff genau beobachten', 'menschenkenntnis', 12, B('Jetzt bist du dir sicher: Der Stein ist bei der letzten Runde nie unter einem Becher. Er wählt, wo er ihn fallen lässt, wenn er aufdeckt.', 'plan', F('trick', weg=1)),
      B('Seine Hände sind zu schnell. Du ahnst etwas, mehr nicht.', 'plan')),
    O('Mitspielen', 'spiel'))
sz['kerl'] = S('stadt', 'Der breite Kerl heißt Grob, und er ist es auch. „Spiel oder geh weiter.“ Als du nach dem Silber von {A} fragst, grinst er. „Verloren ist verloren. Hast du einen Beweis?“',
    O('Zurück und zusehen', 'zusehen'),
    O('Mitspielen', 'spiel'))
sz['plan'] = S('stadt', 'Wie holt man Silber von einem Betrüger zurück, der einen Schläger an der Seite hat und auf einem Markt sitzt, auf dem keiner Ärger will?',
    O('Ihn vor allen Leuten auffliegen lassen', 'auffliegen', wenn={'flag': 'trick'}),
    O('Mitspielen – und gewinnen', 'spiel'),
    O('Zum Marktvogt gehen', 'vogt'),
    O('Ihm unter vier Augen ein Geschäft vorschlagen', 'geschaeft'))
sz['spiel'] = MG('stadt', '„Ein neuer Freund!“ Der Hütchenspieler lässt den Stein unter dem mittleren Becher verschwinden. Die Becher tanzen.', 'huetchen', 2, 'Das Hütchenspiel',
    B('Zweimal hast du richtig getippt, und die Leute johlen. Das Lächeln des Hütchenspielers ist dünn geworden. „Glück“, sagt er. „Noch eine Runde?“', 'gewonnen', F(weg=1)),
    B('Du verlierst, wie alle verlieren. Grob grinst. Dein eigener Beutel ist jetzt leichter.', 'verloren', F(weg=-1)),
    spieltext='Behalte den Becher mit dem Stein im Auge.')
sz['gewonnen'] = S('stadt', '„Noch eine Runde“, sagt er, „um alles.“ Du weißt, was jetzt kommt: die Runde, in der der Stein nirgends ist.',
    O('„Heb alle drei Becher auf einmal.“', 'auffliegen', wenn={'flag': 'trick'}),
    O('„Nein. Ich nehme meinen Gewinn und gehe.“', 'abrechnung', ergebnis='Es ist nicht das Silber von {A}, aber fast so viel. Grob sieht dir nach, bis du in der Menge verschwindest.', folgen=F('gewinn', weg=1)),
    O('„Um alles.“', 'verloren', folgen=F(weg=-1)))
sz['verloren'] = S('stadt', 'Der Stein ist nicht da, wo du ihn gesehen hast. Natürlich nicht.', O('Zum Marktvogt', 'vogt'), O('Ihm ein Geschäft vorschlagen', 'geschaeft'), O('Mit leeren Taschen heim', 'abrechnung'))
sz['auffliegen'] = S('stadt', 'Du greifst über das Fass und hebst alle drei Becher. Leer. Und in der Hand des Hütchenspielers, zwischen Mittel- und Ringfinger, der Stein. Es wird still um das Fass. Dann sehr laut. Grob stößt sich von der Wand ab.', gefahr=True, *[
    P('Grob mit einem Blick stoppen', 'einschuechtern', 13, B('Grob bleibt stehen. Zu viele Zeugen, zu viele wütende Bauern. Der Hütchenspieler zahlt zurück, was er an diesem Tag genommen hat – unter Gebrüll. Auch das Silber von {A}.', 'abrechnung', F('silber', weg=2)),
      B('Grob packt dich am Kragen. Erst als drei Bauern ihn von hinten anpacken, lässt er los. Im Gewühl verschwindet der Hütchenspieler – aber sein Beutel bleibt auf dem Fass liegen.', 'abrechnung', F('silber', 'blau', weg=1, gefahr=1))),
    O('Laut nach dem Marktvogt rufen', 'abrechnung', ergebnis='Bis der Marktvogt kommt, ist der Hütchenspieler weg. Aber die Bauern haben seinen Beutel – und teilen gerecht, mehr oder weniger. {A} bekommt die Hälfte zurück.', folgen=F('halb', weg=1))])
sz['vogt'] = S('stadt', 'Der Marktvogt ist ein dicker Mann mit einer Kette um den Hals. Er hört zu, nickt, und sagt dann: „Der Hütchenspieler zahlt mir jede Woche Standgeld. Pünktlicher als die Hälfte der Bauern. Hast du einen Beweis?“',
    O('Ihm den Trick erklären', 'vogt2', wenn={'flag': 'trick'}),
    P('„Und wenn die Bauern merken, dass du daran mitverdienst?“', 'einschuechtern', 14, B('Der Vogt schwitzt. „Na schön. Ich lass ihn ziehen. Woanders hin.“ Das Silber von {A} bleibt verloren, aber der Hütchenspieler kommt nicht wieder.', 'abrechnung', F('vertrieben', weg=1)),
      B('„Raus.“ Zwei Knechte führen dich vom Markt. Das war nichts.', 'abrechnung', F(weg=-1))))
sz['vogt2'] = S('stadt', 'Der Vogt hört zu, und zum ersten Mal sieht er besorgt aus. „Wenn das stimmt … Morgen kommt der Amtmann aus Moosherz. Ich kann keinen Betrüger auf meinem Markt gebrauchen.“ Er schickt zwei Knechte. Der Hütchenspieler ist schneller weg als sein Stein.',
    O('Weiter', 'abrechnung', folgen=F('vertrieben', weg=1)))
sz['geschaeft'] = S('stadt', 'Als der Markt leerer wird, setzt du dich zu ihm. „Du nimmst die Leute aus meinem Dorf aus. Gib das Silber zurück, und ich sage keinem, wie du es machst.“ Er lacht leise. „Und wenn ich es nicht tue?“',
    P('Bluffen: „Dann erzähl ich es jedem auf dem Markt. Ich hab es gesehen.“', 'ueberreden', 13,
      B('Er sieht dich lange an. Dann zählt er das Silber von {A} ab, Stück für Stück. „Komm nicht wieder an mein Fass.“ – „Komm nicht wieder in mein Tal.“ Abgemacht, irgendwie.', 'abrechnung', F('silber', weg=2)),
      B('„Du hast nichts gesehen.“ Er hat recht, und er weiß es. Er steht auf und geht.', 'abrechnung')),
    O('„Bring es mir bei. Dann verdienen wir beide.“', 'abrechnung', ergebnis='Er lacht, zeigt dir den Griff und nimmt dafür ein Viertel von dem, was du bei dir hast. „Jetzt weißt du, wie die Welt funktioniert.“ Das Silber von {A} siehst du nicht wieder.', folgen=F('gelernt', weg=-1, gnade=-1)))
sz['abrechnung'] = ABR('dorf', 'Am Abend bist du zurück im Dorf. {A} wartet schon am Gatter.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=2, unten=1)
sz['ende_gut'] = E('dorf', '{A} wiegt den Beutel in der Hand, dann umarmt er dich, was er sonst nie tut. Am Kreuzweg erzählt man sich bald von dem Fremden, der dem Hütchenspieler alle drei Becher unter den Händen weggezogen hat. Der Hütchenspieler sitzt jetzt in Salzwacht. Dort sind die Leute reicher und dümmer, sagt man.',
    {'sym': {'A': 5, 'B': 2}, 'chronik': ['t_becher_gut', 'Ich habe am Kreuzweg einen falschen Hütchenspieler entlarvt und das Silber von {A} zurückgeholt.'], 'dorf': {'waren': 4, 'stimmung': 2}})
sz['ende_mittel'] = E('dorf', 'Nicht alles ist zurück, aber genug, dass {A} nicht mehr rot wird, wenn jemand Most sagt. „Ich spiel nie wieder“, schwört er. Er wird wieder spielen. Alle spielen wieder.',
    {'sym': {'A': 3}, 'chronik': ['t_becher', 'Ich habe mich mit einem Hütchenspieler am Kreuzweg angelegt und einen Teil des verlorenen Silbers zurückgeholt.'], 'dorf': {'waren': 2}})
sz['ende_schlecht'] = E('dorf', 'Du kommst mit weniger zurück, als du losgegangen bist. {A} sagt nichts, weil es nichts zu sagen gibt. Am Kreuzweg sitzt der Hütchenspieler weiter auf seinem Fass, und manchmal, so erzählt man, spricht er von einem Narren aus deinem Dorf, der dachte, er sei klüger als drei Becher.',
    {'sym': {'A': 0}, 'chronik': ['t_becher_schlecht', 'Ich wollte das Silber von {A} beim Hütchenspieler zurückholen. Es kam anders.'], 'dorf': {'waren': -2}})
Q.append(dict(id='t_becher', titel='Die Becher am Kreuzweg', schwierigkeit=1, kurz='Ein Hütchenspieler am Kreuzweg-Markt hat {A} um den Erlös von drei Fässern Most gebracht. Zaubern kann keiner – falsch spielen schon.',
    rollen={'A': 'Wer betrogen wurde', 'B': 'Wer davon gehört hat'}, start='auftrag', szenen=sz, zielort='kreuzweg'))
