# Quests mit Tiefe (2): vier mittlere Geschichten mit Wegen, Proben, Minispielen und Folgen über die Quest hinaus.
from qlib import O, B, P, S, R, MG, RZ, E, K
from tiefe1 import F, ABR

Q = []

# ─────────────────────────── Die Kräuterfrau vom Erlenbruch ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Der kleine Sohn von {A} ist in der Nacht gestorben. Lungenfieber, sagen die einen. Die anderen sagen etwas anderes: Er hat einen Trank von Mutter Gundel bekommen, der Kräuterfrau draußen am Erlenbruch, und danach ist er eingeschlafen und nicht mehr aufgewacht. Vor dem Haus von {A} stehen Männer mit Fackeln, obwohl es noch hell ist. {A} sitzt auf der Schwelle und sagt nichts. {B} zieht dich am Ärmel. „Wenn keiner was tut, gehen die heute Nacht zum Bruch. Und dann brennt dort etwas.“',
    O('Zu {A} gehen', 'trauer'),
    P('Vor die Männer treten', 'beruhigen', 13,
      B('Du redest leise, nicht laut, und das wirkt. „Wer heute Nacht eine alte Frau erschlägt, hat morgen ein Kind begraben und eine Tote auf dem Gewissen. Gebt mir einen Tag.“ Die Fackeln sinken. Ein Tag. Nicht mehr.', 'trauer', F('frist', weg=1)),
      B('„Was weißt du schon?“ Einer stößt dich zur Seite. Sie lassen dich reden – aber sie bleiben stehen. Du hast weniger Zeit, als du denkst.', 'trauer', F('eile', weg=-1))),
    O('Gleich zum Erlenbruch, Gundel warnen', 'weg_bruch', folgen=F('gewarnt')))
sz['trauer'] = S('dorf', '{A} hält einen kleinen Holzlöffel in der Hand und dreht ihn hin und her. „Sie hat ihm Tropfen gegeben. Damit er schlafen kann. Er hat geschlafen.“ Eine lange Pause. „Am Abend davor war er schon so heiß. Ich hab alles versucht. Alles.“ Auf dem Fensterbrett steht ein kleines, bemaltes Döschen, das nicht nach Bauernhaus aussieht.',
    P('Nach dem Döschen fragen', 'menschenkenntnis', 12,
      B('{A} zuckt zusammen. „Vom Kreuzweg-Markt. Meister Kranewitt, ein Heiler aus dem Süden. Silberpillen. Gegen jedes Fieber, hat er gesagt. Teuer. Ich hab ihm vier gegeben, an zwei Tagen.“ {A} sieht dich an und begreift im selben Augenblick wie du, was das bedeuten könnte. Und will es nicht begreifen.', 'trauer2', F('pillen', weg=1)),
      B('„Was soll damit sein? Ein Geschenk.“ {A} stellt das Döschen weg, außer Sicht.', 'trauer2')),
    P('Das Döschen selbst untersuchen', 'heilkunde', 13,
      B('Graue, schwere Kügelchen, die nach Metall riechen. Quecksilber. Die Alten nennen es „flüssiges Silber“ und wissen, dass es Zähne lockert und Kinder schwach macht. Viel zu viel für ein Kind.', 'trauer2', F('pillen', 'quecksilber', weg=1)),
      B('Graue Kügelchen. Du weißt nicht, was das ist.', 'trauer2')),
    O('„Ich gehe zu Gundel und höre mir an, was sie sagt.“', 'weg_bruch'))
sz['trauer2'] = S('dorf', 'Draußen werden die Stimmen lauter. Jemand ruft Gundels Namen, und das klingt nicht wie ein Name, sondern wie ein Urteil.',
    O('{A} behutsam sagen, dass die Pillen schuld sein könnten', 'a_wahrheit', wenn={'flag': 'pillen'}),
    O('Zum Erlenbruch', 'weg_bruch'))
sz['a_wahrheit'] = S('dorf', 'Du sagst es so behutsam, wie es geht. {A} schüttelt den Kopf, erst langsam, dann immer schneller. „Nein. Ich hab ihm das gegeben, damit er gesund wird. Ich. Wenn das …“ Er bricht ab. Wenn das stimmt, hat er sein Kind selbst vergiftet. Wenn Gundel schuld ist, hat er nur einer Hexe vertraut.',
    O('„Du hast es aus Liebe getan. Der, der es verkauft hat, aus Gier.“', 'weg_bruch', folgen=F('a_weiss', weg=1, gnade=1)),
    O('„Ich weiß es nicht. Vielleicht war es das Fieber. Nur das Fieber.“', 'weg_bruch', folgen=F('a_schonung', gnade=1)),
    O('„Du musst es den Männern sagen. Jetzt.“', 'weg_bruch', ergebnis='{A} starrt dich an, dann steht er auf und geht hinein und schließt die Tür. Er wird es nicht sagen. Nicht heute.', folgen=F(weg=-1)))
sz['weg_bruch'] = R('wald', 'Der Pfad zum Erlenbruch führt durch nassen Erlenwald, wo der Boden schmatzt und es nach Moder riecht.', 25, 'kate',
    unterwegs='Du gehst zum Erlenbruch, zu Mutter Gundels Kate.', begegnung=['b_kranewitt_spur'], chance=0.4)
sz['b_kranewitt_spur'] = S('wald', 'Am Wegrand liegt ein zertretenes Döschen im Matsch, bemalt wie das bei {A}. Leer. Jemand hat es weggeworfen – oder verloren. Zwei Wegstunden von hier ist der Kreuzweg-Markt.',
    O('Einstecken und weitergehen', 'kate', folgen=F('doeschen2')))
sz['kate'] = S('ruine', 'Mutter Gundel ist kleiner, als die Geschichten sie machen, und älter. In der Kate hängen Bündel von der Decke, und auf dem Tisch liegen ordentlich beschriftete Säckchen. Sie weiß schon, warum du kommst. „Der Junge von {A}.“ Sie setzt sich schwer. „Ich hab ihm Weidenrinde gegeben gegen das Fieber. Und am letzten Abend Tropfen. Bilsenkraut, ganz wenig. Damit er nicht mehr so nach Luft ringt.“',
    O('„Bilsenkraut ist Gift.“', 'gundel_gift'),
    O('„Hätten die Tropfen ihn töten können?“', 'gundel_frage'),
    O('„Wusstest du von den Silberpillen?“', 'gundel_pillen', wenn={'flag': 'pillen'}))
sz['gundel_gift'] = S('ruine', '„Alles ist Gift“, sagt Gundel ruhig. „Weidenrinde in großer Menge auch. Auch Wasser. Es kommt darauf an, wie viel, und wofür.“ Sie sieht dich an. „Er wäre gestorben. Ich hab es ihm leichter gemacht. Wenn das ein Verbrechen ist, dann bin ich schuldig, und dann sollen sie kommen.“',
    O('Weiter', 'abwaegen', folgen=F('gnadentod')))
sz['gundel_frage'] = S('ruine', 'Gundel schweigt lange. „Bei einem Kind, das ohnehin kaum Luft bekommt? Vielleicht. Ein wenig früher. Ich weiß es nicht.“ Sie ist ehrlich. Das macht es nicht leichter.',
    O('Weiter', 'abwaegen', folgen=F('gnadentod')))
sz['gundel_pillen'] = S('ruine', 'Gundel wird blass. „Silberpillen? Quecksilber, ja? Vom Kreuzweg?“ Sie schlägt mit der flachen Hand auf den Tisch, dass die Säckchen hüpfen. „Kranewitt. Der war letzten Herbst schon hier. Ich hab den Leuten gesagt, sie sollen das Zeug ins Feuer werfen. Keiner hört auf eine alte Hexe. Aber auf einen Mann mit Kutsche hören sie.“',
    O('Weiter', 'abwaegen', folgen=F('gundel_zeugin', weg=1)))
sz['abwaegen'] = S('ruine', 'Draußen wird es dunkel. Wenn die Männer kommen, dann bald. Was ist hier eigentlich passiert? Ein Fieber. Ein Vater, der alles versucht hat. Eine Kräuterfrau, die einen Tod leichter machen wollte. Ein Händler, der Silber verkauft, das keines ist. Und ein Dorf, das jemanden braucht, den es hassen kann.',
    O('Gundels Säckchen durchsehen – kann man belegen, was sie gab?', 'beweis'),
    O('„Pack zusammen, Gundel. Ich bringe dich heute Nacht weg.“', 'flucht', folgen=F(gnade=1)),
    O('„Du bleibst. Wir warten auf sie – und reden.“', 'warten'),
    O('„Ich bringe dich ins Dorf. Freiwillig, bevor sie dich holen.“', 'stellen'))
sz['beweis'] = MG('ruine', 'Hunderte Säckchen, manche beschriftet, manche nur mit Zeichen. Wenn sich zeigen lässt, dass Weidenrinde und das Bilsenkraut in Gundels Mengen harmlos waren …', 'kraeuterpaare', 2, 'Die Kräuter ordnen',
    B('Du findest das Rindensäckchen und das Tropffläschchen, beide mit Gundels Strichen für jede Gabe. Fünf Striche Rinde, ein Strich Tropfen. Wenig. Viel zu wenig, um ein Kind zu töten – das würde jeder Bader bestätigen.', 'nach_beweis', F('mengen', weg=1)),
    B('Du kommst durcheinander. Die Säckchen sehen alle gleich aus, und die Zeit läuft dir davon.', 'nach_beweis'),
    spieltext='Ordne die Bündel einander zu.')
sz['nach_beweis'] = S('ruine', 'Durch die Bäume sieht man Fackeln. Sie kommen.',
    O('Gundel durch das Moor in Sicherheit bringen', 'flucht', folgen=F(gnade=1)),
    O('Vor die Kate treten und auf sie warten', 'warten'))
sz['flucht'] = MG('wald', 'Gundel nimmt nur einen Beutel mit und den Stock. Hinter euch knacken Äste, Rufe hallen durch den Bruch. Ihr müsst an der Wegkreuzung vorbei, wo zwei mit Fackeln stehen.', 'schleichen', 2, 'Ungesehen vorbei',
    B('Ihr drückt euch in den Schatten der Erlen, bis die Fackeln weiterziehen. Am Morgen bringst du Gundel zur Einsiedlerklause, wo der Einsiedler sie ohne Fragen aufnimmt. Hinter euch, in der Ferne, ein rötlicher Schein. Die Kate.', 'nach_flucht', F('gerettet')),
    B('Einer sieht euch. „Da! Die Hexe!“ Ihr rennt. Gundel stolpert, du hilfst ihr auf, ein Stein trifft dich an der Schulter. Ihr entkommt – knapp. Die Kate brennt hinter euch.', 'nach_flucht', F('gerettet', weg=-1, gefahr=1)))
sz['nach_flucht'] = S('wald', 'Gundel ist in Sicherheit, aber das Dorf glaubt jetzt erst recht, dass sie schuldig war – warum sonst flieht man?',
    O('Zurück ins Dorf', 'versammlung'))
sz['warten'] = S('ruine', 'Ein Dutzend Männer, Fackeln, Knüppel, ein Seil. Vorne der Schmied, der Gundel im letzten Winter seine Frau verdankt. Er sieht dich und bleibt stehen. „Geh zur Seite.“',
    O('Von den Silberpillen erzählen', 'warten_pillen', wenn={'flag': 'pillen'}),
    O('Gundels Striche zeigen: so wenig, dass es kein Kind tötet', 'warten_mengen', wenn={'flag': 'mengen'}),
    O('Den Schmied an den letzten Winter erinnern', 'warten_schmied'),
    O('Zur Seite gehen', 'zur_seite', folgen=F(weg=-2, gnade=-1)))
sz['warten_pillen'] = S('ruine', 'Du hältst das bemalte Döschen hoch. Ein paar kennen es. Einer hat selbst so eins zu Hause. „Kranewitt“, sagt jemand. „Der war bei mir auch.“ Unruhe statt Wut. Es ist ein Anfang.',
    O('Weiter', 'warten2', folgen=F(weg=1)))
sz['warten_mengen'] = S('ruine', 'Du erklärst die Striche, die Mengen. Die meisten verstehen kein Wort. Aber dass jemand so ordentlich Buch führt über das, was er gibt, beeindruckt Leute, die nicht lesen können.',
    O('Weiter', 'warten2', folgen=F(weg=1)))
sz['warten_schmied'] = S('ruine', 'Der Schmied hält seine Fackel zu hoch, als wolle er nicht hinsehen.',
    P('„Sie hat deine Frau durch das Kindbettfieber gebracht. Mit denselben Händen.“', 'beruhigen', 13,
      B('Der Schmied lässt die Fackel sinken. „Ich wollte nur … ich weiß nicht, was ich wollte.“ Ein paar gehen schon heim.', 'warten2', F(weg=1)),
      B('„Gerade deshalb weiß ich, was sie kann. Auch das Gegenteil.“ Es hilft nicht.', 'warten2')))
sz['warten2'] = S('ruine', 'Die Männer stehen unschlüssig. Wut braucht ein Ziel, und du hast ihnen gerade zwei andere gezeigt: einen Händler, der nicht hier ist, und eine Wahrheit, die keiner gern hat.',
    O('„Gundel kommt morgen ins Dorf, und dann reden wir alle. Bei Tag.“', 'versammlung', folgen=F(weg=1)),
    O('„Geht nach Hause.“', 'versammlung'))
sz['zur_seite'] = S('ruine', 'Du gehst zur Seite. Sie zerren Gundel heraus, nicht brutal, aber auch nicht sanft. Sie brennen die Kate nicht nieder – nur die Kräuter, Bündel für Bündel, auf einem Haufen im Hof. Gundel sieht zu und weint nicht. Am Morgen ist sie fort. Wohin, weiß keiner.',
    O('Zurück ins Dorf', 'versammlung', folgen=F('vertrieben')))
sz['stellen'] = S('dorf', 'Gundel kommt mit dir ins Dorf, an deinem Arm, langsam. Die Männer mit den Fackeln weichen zurück, als ihr kommt – eine alte Frau, die sich stellt, ist schwerer zu hassen als eine, die sich versteckt.',
    O('Weiter', 'versammlung', folgen=F(weg=1)))
sz['versammlung'] = S('dorf', 'Am nächsten Tag kommt das Dorf zusammen. {A} sitzt in der ersten Reihe, grau im Gesicht. {B} steht neben dir. Der Vorsteher fragt, was du herausgefunden hast. Jeder weiß, dass das, was du jetzt sagst, Gundel retten oder verdammen kann – und {A} vielleicht auch.',
    O('Alles sagen: die Pillen, die Tropfen, das Fieber', 'v_alles', wenn={'flag': 'pillen'}),
    O('Nur über Kranewitt reden, nicht über {A}', 'v_schonen', wenn={'flag': 'pillen'}),
    O('„Ein Fieber hat das Kind getötet. Niemand sonst.“', 'v_fieber'),
    O('„Gundel hat ihm Gift gegeben. Sie sagt es selbst.“', 'v_gundel', folgen=F(weg=-1, gnade=-1)))
sz['v_alles'] = S('dorf', 'Du sagst alles. Es ist still, so still, dass man die Hühner draußen hört. {A} steht auf, geht hinaus. Die Leute sehen ihm nach. Niemand wird ihm je wieder vorwerfen, er habe einer Hexe vertraut. Sie werden ihm etwas Schlimmeres nicht vorwerfen, weil sie es selbst getan hätten.',
    O('Weiter', 'abrechnung', folgen=F(weg=1, gnade=-1)))
sz['v_schonen'] = S('dorf', 'Du redest über Kranewitt, seine Kutsche, seine Pillen, wie viele im Tal sie gekauft haben. Du sagst nicht, dass {A} sie gegeben hat. {A} sieht dich an und weiß, was du ihm gerade geschenkt hast. Und was du ihm genommen hast: die Gewissheit, dass es nicht seine Schuld war.',
    O('Weiter', 'abrechnung', folgen=F('a_geschont', weg=1, gnade=1)))
sz['v_fieber'] = S('dorf', 'Ein paar nicken erleichtert – Fieber ist niemandes Schuld. Andere schütteln den Kopf. Es klingt nach einer Ausrede, und Ausreden mag man nicht, wenn man ein Feuer schon angezündet hatte.',
    O('Weiter', 'abrechnung'))
sz['v_gundel'] = S('dorf', 'Der Vorsteher verkündet: Gundel muss das Tal verlassen. Nicht mehr. Es ist fast milde. Gundel nickt, als hätte sie nichts anderes erwartet.',
    O('Weiter', 'abrechnung', folgen=F('vertrieben')))
sz['abrechnung'] = ABR('dorf', 'Wochen vergehen. Im Erlenbruch wachsen die Kräuter nach, ob jemand sie sammelt oder nicht.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=4, unten=1)
sz['ende_gut'] = E('dorf', 'Gundel kehrt in den Bruch zurück, und ein paar Männer helfen ihr, die Kate auszubessern – schweigend, wie man in dieser Gegend um Verzeihung bittet. Die Silberpillen landen im Feuer, in fast jedem Haus. {A} besucht Gundel einmal, allein. Was die beiden reden, weiß keiner. Am Kreuzweg-Markt fragt man nach Meister Kranewitt, aber der ist weitergezogen. Er wird nicht weit kommen. Solche Leute kommen nie weit – sie kommen nur woanders an.',
    {'sym': {'A': 3, 'B': 5}, 'merkt': {'B': '{held} hat Mutter Gundel vor dem Feuer bewahrt und die Wahrheit über die Silberpillen herausgefunden.'},
     'chronik': ['t_kraeuter_gut', 'Ich habe verhindert, dass man Mutter Gundel für den Tod eines Kindes verbrennt, und den Pillenhändler Kranewitt entlarvt.'],
     'journal': ['kranewitt', 'Meister Kranewitt', 'Ein reisender „Heiler“ aus dem Süden verkauft Silberpillen aus Quecksilber. Am Kreuzweg-Markt hat er sie zuletzt angeboten.'], 'dorf': {'stimmung': 3}})
sz['ende_mittel'] = E('dorf', 'Gundel lebt – das ist mehr, als es an jenem Abend aussah. Ob im Bruch oder bei der Einsiedlerklause, sie sammelt weiter Kräuter, nur dass jetzt weniger Leute zu ihr kommen. {A} redet nicht über seinen Sohn. Über die Silberpillen redet man im Wirtshaus, mal so, mal so. Ein Rest von Misstrauen bleibt. Er bleibt immer.',
    {'sym': {'A': 1, 'B': 2}, 'chronik': ['t_kraeuter', 'Nach dem Tod des Kindes von {A} habe ich Mutter Gundel vor dem Schlimmsten bewahrt. Ganz reingewaschen ist sie nicht.'],
     'journal': ['kranewitt', 'Meister Kranewitt', 'Ein reisender „Heiler“ verkauft Silberpillen aus Quecksilber.']})
sz['ende_schlecht'] = E('dorf', 'Gundel ist fort. Im Winter bekommt die Frau des Müllers Kindbettfieber, und niemand im Tal weiß, was man dagegen tut. Sie überlebt, gerade so. Danach sagt der Müller im Wirtshaus etwas, das keiner hören will: „Die Alte hätte es gewusst.“ Und im Frühjahr steht wieder eine Kutsche am Kreuzweg, und ein Mann verkauft Silberpillen.',
    {'sym': {'A': -1, 'B': -4}, 'chronik': ['t_kraeuter_schlecht', 'Mutter Gundel musste das Tal verlassen. Ob sie schuld war am Tod des Kindes, weiß ich bis heute nicht.'], 'dorf': {'stimmung': -3}})
Q.append(dict(id='t_kraeuter', titel='Die Kräuterfrau vom Erlenbruch', schwierigkeit=2, kurz='Das Kind von {A} ist gestorben, nachdem es Tropfen von Mutter Gundel bekam, der Kräuterfrau vom Erlenbruch. Männer mit Fackeln sammeln sich. {B} fleht dich an, etwas zu tun.',
    rollen={'A': 'Wer ein Kind verloren hat', 'B': 'Wer zu Gundel hält'}, start='auftrag', szenen=sz, zielort='hexenkate'))

# ─────────────────────────── Der Mann im Heu ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', '{A} winkt dich in die Scheune, ohne ein Wort. Im Heu liegt ein Mann, vielleicht zwanzig, im zerrissenen Wams der königlichen Landwehr, ein Messer in der Hand und ein Fieber in den Augen. „Er war heute früh da“, flüstert {A}. „Und vor einer Stunde kam ein Reiter durchs Dorf. Werber. Morgen sind sie mit vier Mann hier, und sie suchen einen Fahnenflüchtigen. Zehn Silber für den, der ihn ausliefert.“',
    O('Mit dem Mann reden', 'henrik'),
    O('„Zehn Silber. Und Ärger, wenn wir ihn verstecken.“', 'henrik', folgen=F(gnade=-1)),
    P('Ihm das Messer abnehmen', 'flink', 12, B('Ein schneller Griff, und das Messer liegt bei dir. Er wehrt sich nicht einmal – er hat keine Kraft mehr.', 'henrik', F('messer')),
      B('Er reißt die Klinge zurück und schneidet dir über die Hand. „Fass mich nicht an!“ Dann sackt er zusammen.', 'henrik', F('messer', gefahr=1))))
sz['henrik'] = S('dorf', 'Er heißt Henrik und kommt aus einem Dorf, das es nicht mehr gibt – die Ostmärker haben es letzten Sommer niedergebrannt. „Darum bin ich mit. Rache, dachte ich.“ Er lacht, und es klingt schlimm. „Dann standen wir vor einem Ostmärker Dorf. Frauen, Alte, ein paar Ziegen. Der Feldwebel sagte: anzünden. Ich hab mich geweigert. Er hat sein Schwert gezogen.“ Henrik sieht auf seine Hände. „Jetzt ist er tot, und ich bin hier.“',
    P('Glaubst du ihm?', 'menschenkenntnis', 13, B('Du glaubst ihm. Nicht weil die Geschichte gut ist, sondern weil er sie schlecht erzählt – ohne sich selbst darin gut aussehen zu lassen.', 'beraten', F('glaube', weg=1)),
      B('Vielleicht. Vielleicht hat er den Feldwebel auch einfach erschlagen, weil er nach Hause wollte. Beides passiert in Kriegen.', 'beraten')),
    O('Seine Wunde versorgen', 'wunde'))
sz['wunde'] = S('dorf', 'Ein Schnitt quer über den Oberarm, schlecht verbunden, entzündet.',
    P('Die Wunde reinigen und neu verbinden', 'heilkunde', 12,
      B('Er beißt auf ein Stück Leder, während du die Wunde auswäschst. Danach schläft er zum ersten Mal ruhig. Ein Schwertschnitt – so wie er erzählt hat.', 'beraten', F('versorgt', 'glaube', weg=1)),
      B('Du tust, was du kannst. Es ist nicht viel. Das Fieber bleibt.', 'beraten')))
sz['beraten'] = S('dorf', '{A} geht auf und ab. „Wenn sie ihn hier finden, nehmen sie nicht nur ihn mit. Dann bin ich ein Verräter. Und {B} hat ihn heute früh auch gesehen – {B} redet gern, das weißt du.“',
    O('Mit {B} reden, bevor {B} mit den Werbern redet', 'b_reden'),
    O('Henrik heute Nacht über den Fluss bringen', 'nacht_plan'),
    O('„Wir liefern ihn aus. Es ist das Gesetz – und es schützt das Dorf.“', 'ausliefern', folgen=F(gnade=-2)),
    O('Abwarten, was die Werber wollen', 'werber'))
sz['b_reden'] = S('dorf', '{B} sitzt im Wirtshaus und hat schon zwei Becher getrunken. „Der Kerl in der Scheune? Weiß doch jeder. Zehn Silber! Für zehn Silber würde ich meine Schwiegermutter …“',
    P('{B} klarmachen, was es heißt, einen Menschen für Silber zu verkaufen', 'ueberreden', 13,
      B('{B} wird still. „Mein Bruder war auch bei der Landwehr. Er ist nicht wiedergekommen.“ Eine Pause. „Ich hab nichts gesehen.“', 'beraten2', F('b_schweigt', weg=1)),
      B('„Moral ist was für Leute mit vollen Töpfen.“ {B} wird reden. Die Frage ist nur, wann.', 'beraten2', F('b_redet', weg=-1))),
    P('{B} ein paar Münzen geben, damit er schweigt', 'feilschen', 11,
      B('{B} steckt das Geld ein und zwinkert. „Ich hab nichts gesehen.“ Gekauftes Schweigen hält, solange niemand mehr bietet.', 'beraten2', F('b_schweigt', 'b_gekauft', dorf={'waren': -2})),
      B('{B} lacht. „Die Werber zahlen zehn. Du zahlst zwei?“ Du hast {B} gerade daran erinnert, was das Schweigen wert ist.', 'beraten2', F('b_redet', weg=-1))))
sz['beraten2'] = S('dorf', 'Es wird dunkel. Die Werber kommen morgen.', O('Henrik heute Nacht über den Fluss bringen', 'nacht_plan'), O('Abwarten, was die Werber wollen', 'werber'))
sz['nacht_plan'] = S('feuer', 'Der Fluss ist eine Stunde entfernt. Drüben fängt das Land des Grafen von Rabenfels an, und dort fragt keiner nach königlichen Deserteuren. Aber an der Furt steht ein Posten der Werber, der den Weg bewacht.',
    O('An der Furt vorbeischleichen', 'furt'),
    O('Mit dem Floß weiter flussab', 'floss', wenn={'flag_eines': ['versorgt', 'glaube']}))
sz['furt'] = MG('fluss', 'Ein Feuer an der Furt, zwei Männer, ein Hund. Ihr kriecht durch das Schilf, Henrik schwer auf deine Schulter gestützt.', 'schleichen', 3, 'An der Furt vorbei',
    B('Der Hund hebt einmal den Kopf, legt ihn wieder ab. Dann seid ihr im Wasser, dann drüben. Henrik dreht sich am anderen Ufer um und hebt die Hand. Dann ist er weg.', 'geflohen', F('frei', weg=1)),
    B('„Wer da?“ Ihr rennt ins Wasser. Ein Bolzen zischt an euch vorbei. Henrik schafft es hinüber. Du musst zurück – und einer der Werber hat dein Gesicht gesehen.', 'geflohen', F('frei', 'gesehen', weg=-1)),
    spieltext='Geh nur weiter, wenn die Wachen wegsehen.')
sz['floss'] = MG('fluss', '{A} hat ein altes Floß am Ufer liegen. Flussab, durch die Stromschnellen, weit weg vom Posten.', 'floss', 2, 'Durch die Stromschnellen',
    B('Das Floß kracht durch die Wellen, und am Morgen setzt ihr Henrik weit unten am Rabenfelser Ufer ab. Er drückt deine Hand mit seiner gesunden. „Ich vergesse das nicht.“', 'geflohen', F('frei', weg=1)),
    B('Das Floß zerbricht an einem Felsen. Ihr zieht euch triefend ans Ufer – das falsche Ufer. Henrik geht am Ende allein durchs Wasser, zitternd vor Kälte.', 'geflohen', F('frei', gefahr=1)),
    spieltext='Lenk das Floß an den Felsen vorbei.')
sz['geflohen'] = S('dorf', 'Am Morgen kommen die Werber. Feldwebel Rauhut, ein Mann mit einem Gesicht wie ein gepflügtes Feld, und vier Soldaten. Er riecht an der Luft wie ein Hund. „Ein Deserteur, Mörder seines Feldwebels. Er war hier. Ich weiß es.“ Sein Blick wandert über die Häuser – und bleibt an {A} hängen, dann an den jungen Leuten, die auf dem Platz zusammenstehen.',
    O('„Hier war niemand.“', 'luege'),
    O('„Er war hier. Er ist nach Osten gegangen, in die Berge.“', 'falsche_spur'),
    O('„Was wollt Ihr, Feldwebel? Sagt es offen.“', 'rauhut_offen'))
sz['werber'] = S('dorf', 'Am Morgen sind die Werber da. Feldwebel Rauhut lässt die Leute auf dem Platz antreten. „Ein Fahnenflüchtiger, Mörder seines Feldwebels. Wer ihn versteckt, versteckt einen Mörder und verrät den König. Wer ihn bringt, bekommt zehn Silber.“ Henrik liegt noch im Heu.',
    O('Schweigen', 'durchsuchung'),
    O('„Was wollt Ihr wirklich, Feldwebel?“', 'rauhut_offen'),
    O('Henrik ausliefern', 'ausliefern', folgen=F(gnade=-1)))
sz['durchsuchung'] = S('dorf', 'Die Soldaten gehen von Haus zu Haus. Bei {A}s Scheune stechen sie mit Spießen ins Heu.',
    O('Weiter', 'gefunden', wenn={'flag': 'b_redet'}),
    O('Weiter', 'nicht_gefunden', wenn={'nicht_flag': 'b_redet'}))
sz['gefunden'] = S('dorf', '{B} hat geredet. Sie zerren Henrik aus dem Heu, und Rauhut lässt {A} neben ihn knien. „Und der hier hat ihn versteckt.“',
    P('Für {A} sprechen', 'ueberreden', 14, B('Rauhut wiegt ab, ob ein Bauer mehr wert ist als ein ruhiges Dorf, das ihm im Winter Futter verkauft. „Er hat es nicht gewusst. Sagen wir das.“', 'abrechnung', F('gefangen', weg=-1)),
      B('Rauhut lässt {A} zehn Stockhiebe geben, vor allen. Dann nehmen sie Henrik mit. Er sieht sich nicht um.', 'abrechnung', F('gefangen', 'bestraft', weg=-2))))
sz['nicht_gefunden'] = S('dorf', 'Ein Spieß fährt einen Fingerbreit an Henriks Gesicht vorbei. Dann zieht der Soldat ihn zurück. Nichts. Rauhut flucht, aber er hat keine Zeit für ein ganzes Dorf.',
    O('Weiter', 'rauhut_offen', folgen=F(weg=1)))
sz['luege'] = S('dorf', 'Rauhut sieht dich lange an.',
    P('Seinem Blick standhalten', 'ueberreden', 14,
      B('„Na schön.“ Er glaubt dir nicht, aber er kann nichts beweisen.', 'rauhut_offen', F(weg=1)),
      B('„Du lügst schlecht.“ Er lächelt. Das ist schlimmer als jede Drohung.', 'rauhut_offen', F(weg=-1))),
    O('Ihm doch die falsche Spur geben', 'falsche_spur'))
sz['falsche_spur'] = S('dorf', 'Rauhut nickt einem Soldaten zu, der sofort nach Osten reitet. „Wenn die Spur falsch ist“, sagt Rauhut, „komme ich wieder.“',
    O('Weiter', 'rauhut_offen', folgen=F('falsch_spur')))
sz['rauhut_offen'] = S('dorf', 'Rauhut setzt sich auf den Brunnenrand und spuckt. „Ich sag dir, wie es ist. Ich habe Befehl, mit zwanzig Mann zurückzukommen. Ich habe sechzehn und einen, der weggelaufen ist. Wenn ich den nicht kriege, nehme ich zwei von euren.“ Sein Blick wandert zu den jungen Leuten auf dem Platz. „Das Gesetz erlaubt mir das. Der König braucht Hände.“',
    P('Mit ihm handeln: Vorräte statt Männer', 'feilschen', 14,
      B('Rauhut kratzt sich am Kinn. Ein Wagen Korn und zwei Schweine für den Tross – das ist für ihn mehr wert als zwei Bauern, die beim ersten Schuss davonlaufen. „Abgemacht. Und wenn du mich verscheißert hast, komm ich wieder.“', 'abrechnung', F('handel', weg=1, dorf={'nahrung': -12})),
      B('„Korn kann nicht marschieren.“ Rauhut zeigt auf zwei junge Leute aus dem Dorf. Die Mütter schreien.', 'abrechnung', F('rekrutiert', weg=-1))),
    P('„Das Gesetz erlaubt Euch auch, einen Mörder zu jagen. Wollt Ihr dem Hauptmann erklären, warum Ihr zwei Bauern statt seiner bringt?“', 'einschuechtern', 15,
      B('Rauhut wird rot. Dann lacht er laut. „Du hast Schneid. Gut. Ich bring den Hauptmann einen toten Deserteur – irgendeiner liegt immer im Graben.“ Er reitet ab, ohne jemanden mitzunehmen. Was er damit meint, willst du nicht wissen.', 'abrechnung', F('niemand', weg=2)),
      B('„Droh mir nicht, Bauer.“ Er nimmt drei statt zwei.', 'abrechnung', F('rekrutiert', weg=-2))),
    O('„Nehmt mich. Statt der beiden.“', 'abrechnung', ergebnis='Rauhut starrt dich an. Dann schüttelt er den Kopf, fast respektvoll. „Einen Narren hab ich schon im Graben. Ich nehme einen von ihnen, nicht zwei.“ Ein junger Mann geht mit. Seine Mutter sieht dich an, und du weißt nicht, ob es Dank ist oder Hass.', folgen=F('einer', gnade=1)))
sz['ausliefern'] = S('dorf', 'Du gehst zu Rauhut. Er nickt, als hätte er es erwartet. Henrik wehrt sich nicht, als sie ihn aus dem Heu holen; er sieht nur {A} an, dann dich. Rauhut zählt dir zehn Silberstücke in die Hand. „Ordentlich. So einer sollte Feldwebel werden.“',
    O('Das Silber nehmen', 'abrechnung', folgen=F('ausgeliefert', 'silber', dorf={'waren': 6})),
    O('Das Silber {A} geben – für die Angst', 'abrechnung', folgen=F('ausgeliefert', dorf={'waren': 6})),
    O('Das Silber in den Brunnen werfen', 'abrechnung', ergebnis='Rauhut sieht dir zu, wie du die Münzen in den Brunnen wirfst, eine nach der anderen. „Teure Geste.“ Dann reitet er ab, Henrik am Strick hinter sich.', folgen=F('ausgeliefert', gnade=1)))
sz['abrechnung'] = S('dorf', 'Die Werber ziehen weiter. Im Dorf bleibt etwas zurück, das man nicht sieht und nicht anfassen kann.',
    O('Sehen, was daraus wird', 'ende_frei', wenn={'flag': 'frei', 'punkte_min': {'weg': 2}}),
    O('Sehen, was daraus wird', 'ende_frei_preis', wenn={'flag': 'frei', 'punkte_max': {'weg': 1}}),
    O('Sehen, was daraus wird', 'ende_versteckt', wenn={'nicht_flag': 'frei', 'flag_eines': ['niemand', 'handel', 'einer', 'rekrutiert'], 'punkte_min': {'weg': 0}}),
    O('Sehen, was daraus wird', 'ende_aus', wenn={'flag_eines': ['ausgeliefert', 'gefangen']}),
    O('Sehen, was daraus wird', 'ende_versteckt_schlecht', wenn={'nicht_flag': 'frei', 'flag_eines': ['niemand', 'handel', 'einer', 'rekrutiert'], 'punkte_max': {'weg': -1}}))
sz['ende_frei'] = E('dorf', 'Henrik ist drüben bei Rabenfels, und niemand aus dem Dorf musste für ihn mit. Im Frühjahr kommt ein Bote mit einem Stück Rinde, in das ein Name geschnitzt ist: Henrik. Darunter ein Pfeil nach Norden. Mehr nicht. {A} hängt die Rinde in die Scheune, gleich neben das Heu.',
    {'sym': {'A': 6, 'B': 1}, 'merkt': {'A': '{held} hat dem jungen Henrik über den Fluss geholfen, ohne dass einer von uns dafür zahlen musste.'},
     'chronik': ['t_des_frei', 'Ich habe dem Deserteur Henrik zur Flucht über den Fluss verholfen. Feldwebel Rauhut zog ohne ihn ab.'], 'dorf': {'stimmung': 3}})
sz['ende_frei_preis'] = E('dorf', 'Henrik ist frei. Bezahlt hat das Dorf: mit Korn, mit einem jungen Mann im Tross des Königs, mit Angst. Manche sagen, es war richtig. Manche sagen, ein Fremder ist nicht so viel wert wie einer von uns. Beide haben recht, und deshalb streiten sie bis heute darüber, wenn sie getrunken haben.',
    {'sym': {'A': 3, 'B': -1}, 'chronik': ['t_des_frei', 'Ich habe Henrik, dem Deserteur, zur Flucht verholfen. Das Dorf hat einen Preis dafür bezahlt.'], 'dorf': {'stimmung': -1}})
sz['ende_versteckt'] = E('dorf', 'Henrik bleibt bei {A}, bis das Fieber weg ist, dann verschwindet er eines Nachts nach Norden. Rauhut hat bekommen, was er wollte – oder etwas, womit er leben kann. Das Dorf hat einen Mörder versteckt. Oder einen Gerechten. Je nachdem, wen man fragt, und wann.',
    {'sym': {'A': 4}, 'chronik': ['t_des_frei', 'Henrik, der Deserteur, hat sich bei uns versteckt und ist entkommen. Rauhut ließ sich mit dem Dorf auf einen Handel ein.']})
sz['ende_versteckt_schlecht'] = E('dorf', 'Henrik entkommt irgendwann, aber der Preis war hoch: Rauhut hat genommen, was er kriegen konnte, und das Dorf erinnert sich daran länger als an den Fremden aus dem Heu. {A} sieht dich manchmal an, als wolle er fragen, ob es das wert war.',
    {'sym': {'A': 1, 'B': -2}, 'chronik': ['t_des_frei', 'Ich habe einen Deserteur versteckt. Das Dorf hat dafür bitter bezahlt.'], 'dorf': {'stimmung': -3}})
sz['ende_aus'] = E('dorf', 'Rauhut zieht mit Henrik ab. Drei Wochen später hört man, dass man in Moosherz einen Fahnenflüchtigen gehängt hat, einen jungen. Der Name stimmt. Das Dorf hat nichts zu befürchten. Niemand musste mit. Das Gesetz wurde befolgt. {A} geht seitdem nicht mehr in die Scheune, wenn es dunkel ist.',
    {'sym': {'A': -4, 'B': 1}, 'chronik': ['t_des_aus', 'Der Deserteur Henrik wurde an die Werber ausgeliefert und in Moosherz gehängt.'], 'dorf': {'stimmung': -2}})
Q.append(dict(id='t_deserteur', titel='Der Mann im Heu', schwierigkeit=2, kurz='In der Scheune von {A} versteckt sich ein Fahnenflüchtiger der königlichen Landwehr. Morgen kommen die Werber. Zehn Silber für den, der ihn ausliefert.',
    rollen={'A': 'Wem die Scheune gehört', 'B': 'Wer gern redet'}, start='auftrag', szenen=sz))

# ─────────────────────────── Das Wasserrecht ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Seit drei Wochen kein Regen, und seit einer Woche ist der Bach nur noch ein Rinnsal. {A} steht auf dem Feld und zerreibt Erde zwischen den Fingern, die zu Staub zerfällt. „Furtenau hat oben einen neuen Damm für die Mühle gebaut. Die mahlen, und wir verdorren. Heute Nacht gehen wir hinauf und reißen das Ding ein.“ {B} schüttelt den Kopf. „Und dann? Dann kommen die aus Furtenau runter. Mit Dreschflegeln.“',
    O('„Ich gehe nach Furtenau und rede mit ihnen.“', 'weg', folgen=F(weg=1)),
    O('„{A} hat recht. Wasser gehört allen.“', 'weg_nacht'),
    O('„Wie viel Zeit hat das Feld noch?“', 'zeit'))
sz['zeit'] = S('dorf', '{A} rechnet. „Fünf Tage. Dann ist der Hafer hin, und mit ihm der Winter.“ Fünf Tage. Genug zum Reden. Nicht genug, um lange zu reden.',
    O('Nach Furtenau gehen und reden', 'weg', folgen=F(weg=1)),
    O('Nachts den Damm ansehen', 'weg_nacht'))
sz['weg'] = R('fluss', 'Der Weg nach Furtenau führt den trockenen Bach entlang. Steine liegen frei, die sonst nie jemand sieht.', 45, 'furtenau',
    unterwegs='Du gehst bachaufwärts nach Furtenau.', begegnung=['b_kinder'], chance=0.6)
sz['b_kinder'] = S('fluss', 'An einer Pfütze im Bachbett hocken zwei Kinder aus Furtenau und fangen Kaulquappen mit den Händen. „Bald sind die tot“, sagt das Mädchen sachlich. „Vater sagt, ohne die Mühle sind wir auch bald tot. Der Graf will doppelt Zins.“',
    O('Weitergehen, nachdenklich', 'furtenau', folgen=F('zins_graf')))
sz['furtenau'] = S('stadt', 'Furtenau ist größer als dein Dorf, und es ist nervös. An der Mühle wird gemahlen, Tag und Nacht. Die Müllerin Hedwig empfängt dich mit verschränkten Armen. „Du kommst wegen dem Wasser. Alle kommen wegen dem Wasser.“',
    O('„Warum der Damm? Ihr wisst, was das unten bedeutet.“', 'hedwig'),
    O('„Ich biete euch etwas für das Wasser.“', 'handel'))
sz['hedwig'] = S('stadt', '„Weil der Graf von Rabenfels den Zins für die Mühle verdoppelt hat. Bezahlt in Mehl. Wenn ich nicht mahle, nimmt er die Mühle, und dann mahlt hier gar keiner mehr.“ Sie sieht dich an. „Ihr verdorrt, wir verhungern. Such dir aus, was besser ist.“',
    P('„Wie lange musst du noch mahlen, um den Zins zu schaffen?“', 'menschenkenntnis', 12,
      B('Hedwig zögert. „Zehn Tage. Vielleicht acht, wenn ich nachts durchmahle.“ Acht Tage. Euer Hafer hat fünf. Wenn man das Wasser teilt …', 'handel', F('tage', weg=1)),
      B('„So lange es eben dauert.“ Mehr erfährst du nicht.', 'handel')),
    O('Weiter', 'handel'))
sz['handel'] = S('stadt', 'Hedwig hört zu. Einen Damm kann man öffnen und schließen. Die Frage ist nur, was es kostet.',
    O('Feilschen: Wasser gegen Arbeit', 'feilschen'),
    O('„Teilt das Wasser: nachts für euch, tagsüber für uns.“', 'teilen', wenn={'flag': 'tage'}),
    O('„Und wenn wir gemeinsam zum Grafen gehen?“', 'graf', wenn={'flag': 'zins_graf'}),
    O('Gehen – und nachts wiederkommen', 'weg_nacht2'))
sz['weg_nacht2'] = R('fluss', 'Du gehst, und als es dunkel ist, schleichst du mit {A} und drei Männern zurück zum Damm.', 20, 'damm2', unterwegs='Du gehst nachts zum Damm von Furtenau.')
sz['damm2'] = S('fluss', 'Der Damm, das Schütz, die Hütte mit dem Licht. Und die Mühle, die klappert, weil Hedwig sonst ihre Mühle verliert.',
    O('Das Schütz heimlich öffnen', 'schleichen'),
    O('Den ganzen Damm einreißen', 'einreissen', folgen=F(gnade=-1)))
sz['feilschen'] = MG('stadt', 'Hedwig rechnet laut: Säcke, Tage, Hände. Sie will viel. Du willst wenig geben.', 'feilschen', 2, 'Um das Wasser feilschen',
    B('„Drei Tage offen, und zwei von euren Leuten helfen mir nachts an der Mühle. Abgemacht.“ Ein Handschlag, mehlig. Kein schlechter Handel für beide.', 'heim_gut', F('vertrag', weg=1)),
    B('Am Ende gibst du mehr, als du wolltest: drei Tage Wasser gegen eine Woche Arbeit und einen Sack Saatkorn. Aber der Hafer überlebt.', 'heim_gut', F('vertrag', dorf={'nahrung': -6})),
    spieltext='Biete für das Wasser – aber reiz sie nicht.')
sz['teilen'] = S('stadt', 'Hedwig rechnet, kaut auf der Lippe. „Nachts mahlen, tags fließen lassen. Dann brauche ich zwölf Tage statt acht. Der Graf …“ Sie seufzt. „Na gut. Aber wenn der Graf die Mühle nimmt, komme ich zu euch und wohne bei dir.“ Sie meint es halb im Scherz.',
    O('„Abgemacht.“', 'heim_gut', folgen=F('vertrag', 'geteilt', weg=2)))
sz['graf'] = S('stadt', 'Hedwig lacht bitter. „Zum Grafen? Der empfängt keine Bauern. Der empfängt Silber.“ Dann wird sie nachdenklich. „Außer, zwei Dörfer stehen zusammen vor seiner Burg. Das hat es noch nie gegeben.“',
    P('Sie überzeugen, es zu versuchen', 'ueberreden', 14,
      B('„Gut. Wir schicken zusammen einen Brief. Und bis er antwortet, teilen wir das Wasser.“ Ob der Graf antwortet, ist ungewiss. Aber zwei Dörfer, die zusammenstehen, sind etwas Neues im Tal.', 'heim_gut', F('vertrag', 'buendnis', weg=2)),
      B('„Ich hab Kinder. Ich leg mich nicht mit dem Grafen an.“ Aber sie öffnet den Damm für zwei Tage – als Geste.', 'heim_gut', F('geste'))))
sz['weg_nacht'] = R('fluss', 'Nachts gehst du mit {A} und drei Männern bachaufwärts. Ohne Fackel, damit keiner euch kommen sieht.', 45, 'damm', unterwegs='Du gehst nachts zum Damm von Furtenau.')
sz['damm'] = S('fluss', 'Der Damm ist ein Wall aus Stämmen und Steinen, darin ein Schütz aus Brettern. Daneben eine Hütte, in der ein Licht brennt – ein Wächter. Und weiter oben die Mühle, die auch nachts klappert.',
    O('Das Schütz heimlich öffnen', 'schleichen'),
    O('Den ganzen Damm einreißen', 'einreissen', folgen=F(gnade=-1)),
    O('Doch umkehren und morgen bei Tag reden', 'furtenau_tag'))
sz['furtenau_tag'] = R('fluss', 'Ihr wartet den Morgen ab und geht die letzten Schritte nach Furtenau bei Tageslicht.', 10, 'handel_tag')
sz['handel_tag'] = S('stadt', 'Hedwig hat dich schon von weitem kommen sehen. „Nachts am Damm gewesen und jetzt bei Tag an meiner Tür? Na, wenigstens bist du ehrlich genug, wiederzukommen.“',
    O('Feilschen: Wasser gegen Arbeit', 'feilschen'),
    O('„Teilt das Wasser: nachts für euch, tagsüber für uns.“', 'teilen', wenn={'flag': 'tage'}),
    O('„Und wenn wir gemeinsam zum Grafen gehen?“', 'graf', wenn={'flag': 'zins_graf'}))
sz['schleichen'] = MG('fluss', 'Du schleichst zum Schütz, während der Wächter in der Hütte döst – hoffentlich.', 'schleichen', 2, 'Zum Schütz',
    B('Das Schütz knarrt, das Wasser rauscht. Unten wird man es morgen merken. Hier oben auch. Aber nicht heute Nacht.', 'heim_heimlich', F('heimlich')),
    B('Der Wächter kommt heraus. „Wer da?“ Ihr rennt. Er hat jemanden erkannt – {A}, an seinem Hinken.', 'heim_heimlich', F('heimlich', 'erkannt', weg=-1)))
sz['einreissen'] = S('fluss', 'Ihr reißt Stämme heraus, wälzt Steine. Das Wasser bricht durch, laut wie ein Gewitter. In der Hütte geht die Tür auf, in der Mühle auch. Dann Rufe, Fackeln, Hunde.', gefahr=True, *[
    O('Wegrennen', 'heim_krieg', folgen=F('eingerissen', weg=-1)),
    O('Stehen bleiben und es erklären', 'heim_krieg', ergebnis='Du stehst im Licht der Fackeln, während das Wasser an dir vorbeirauscht. Hedwig ist dabei, im Nachthemd, und sagt nur: „Das war meine Mühle.“', folgen=F('eingerissen', weg=-1, gnade=1))])
sz['heim_gut'] = R('fluss', 'Auf dem Heimweg hörst du es schon von weitem: Der Bach plätschert wieder.', 40, 'abrechnung')
sz['heim_heimlich'] = R('fluss', 'Ihr geht im Morgengrauen heim. Das Wasser läuft neben euch her, schneller als ihr.', 40, 'folgen_heimlich')
sz['heim_krieg'] = R('fluss', 'Ihr rennt heim, nass und keuchend. Das Wasser ist schneller als ihr.', 40, 'folgen_krieg')
sz['folgen_heimlich'] = S('dorf', 'Zwei Tage fließt Wasser. Am dritten kommt eine Abordnung aus Furtenau. Hedwig vorne. „Jemand hat unser Schütz geöffnet. Wir haben den Zins nicht geschafft.“',
    O('„Wir waren es. Und wir helfen euch, den Zins zu schaffen.“', 'abrechnung', folgen=F('wiedergutmachung', weg=1, dorf={'nahrung': -8})),
    P('Leugnen', 'ueberreden', 14, B('Sie glauben es nicht, aber beweisen können sie nichts. Sie gehen – mit einem Groll, der lange halten wird.', 'abrechnung', F('groll')), B('„Lügner.“ Hedwig spuckt vor dir aus.', 'abrechnung', F('groll', weg=-1))))
sz['folgen_krieg'] = S('dorf', 'Am nächsten Morgen stehen dreißig Leute aus Furtenau am Dorfrand. Dreschflegel, Sensen. Hedwig vorne, die Augen rot. „Ihr habt uns die Mühle genommen. Jetzt nehmen wir euch was.“',
    P('Sie beruhigen', 'beruhigen', 15, B('Es dauert lange. Am Ende versprecht ihr, den Damm wieder aufzubauen und eine Woche für Furtenau zu arbeiten. Keiner wird verletzt. Fast keiner.', 'abrechnung', F('wiedergutmachung', dorf={'nahrung': -10})),
      B('Ein Dreschflegel saust. Dann fliegen Fäuste, Steine, ein Zaun bricht. Als es vorbei ist, liegt einer aus deinem Dorf mit gebrochenem Arm im Staub und einer aus Furtenau mit einer Platzwunde.', 'abrechnung', F('schlaegerei', weg=-1, gefahr=1, dorf={'stimmung': -4}))),
    O('Zahlen: Korn für die Mühle', 'abrechnung', folgen=F('wiedergutmachung', dorf={'nahrung': -14})))
sz['abrechnung'] = ABR('dorf', 'Dann, endlich, regnet es. Drei Tage lang. Aber was zwischen den beiden Dörfern geschehen ist, wäscht der Regen nicht weg.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=3, unten=1)
sz['ende_gut'] = E('dorf', 'Der Hafer steht, und in Furtenau mahlt die Mühle. Im Herbst schickt Hedwig einen Sack Mehl mit einem Zettel: „Für die, die geteilt haben.“ Ob der Graf von Rabenfels je von den zwei Dörfern hört, die zusammengestanden haben, weiß man nicht. Aber in Furtenau grüßt man jetzt, wenn jemand aus deinem Dorf vorbeikommt.',
    {'sym': {'A': 4, 'B': 4}, 'chronik': ['t_wasser_gut', 'In der großen Dürre habe ich mit Furtenau das Wasser geteilt, statt den Damm einzureißen.'], 'dorf': {'nahrung': 12, 'stimmung': 4},
     'journal': ['hedwig', 'Hedwig von Furtenau', 'Die Müllerin von Furtenau. Sie hat in der Dürre das Wasser mit uns geteilt.']})
sz['ende_mittel'] = E('dorf', 'Der Hafer ist zur Hälfte gerettet. Mit Furtenau hat man sich geeinigt, irgendwie, und jede Seite glaubt, die andere habe das bessere Geschäft gemacht. So sehen die meisten Verträge im Tal aus.',
    {'sym': {'A': 2, 'B': 1}, 'chronik': ['t_wasser', 'In der Dürre haben wir uns mit Furtenau um das Wasser gestritten und uns irgendwie geeinigt.'], 'dorf': {'nahrung': 5}})
sz['ende_schlecht'] = E('dorf', 'Der Hafer ist gerettet, aber zwischen den Dörfern herrscht Feindschaft. Wer aus Furtenau zum Markt will, nimmt jetzt den langen Weg, um nicht durch dein Dorf zu müssen. Und im nächsten Sommer, wenn es wieder trocken wird, wird keiner mehr reden. Dann werden sie gleich mit den Dreschflegeln kommen.',
    {'sym': {'A': 2, 'B': -2}, 'chronik': ['t_wasser_feind', 'Wir haben in der Dürre das Wasser von Furtenau mit Gewalt genommen. Seitdem herrscht Feindschaft.'], 'dorf': {'nahrung': 6, 'stimmung': -2}})
Q.append(dict(id='t_wasser', titel='Das Wasserrecht', schwierigkeit=2, kurz='Die Dürre hält an, und Furtenau hat den Bach für seine Mühle aufgestaut. {A} will den Damm heute Nacht einreißen. {B} fürchtet, dass dann Blut fließt.',
    rollen={'A': 'Wessen Hafer verdorrt', 'B': 'Wer zur Vorsicht rät'}, start='auftrag', szenen=sz, zielort='furtenau'))

# ─────────────────────────── Das Testament des alten Gerlach ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Der alte Gerlach ist tot, und er hinterlässt ein Feld, ein Haus und einen Streit. {A} hat ihn die letzten zwei Jahre gepflegt, gewaschen, gefüttert. {B} sagt, Gerlach habe ihm das Feld vor Zeugen versprochen, im Wirtshaus, vor fünf Wintern. Und jetzt hat der Pfarrer der Einsiedelei einen Brief gebracht, den Gerlach dort hinterlegt hat. Versiegelt, zerknittert, an einer Ecke zerrissen.',
    O('Den Brief öffnen lassen – vor allen', 'brief'),
    O('Erst {A} und {B} einzeln anhören', 'anhoeren'))
sz['anhoeren'] = S('dorf', '{A}: „Zwei Jahre. Ich hab seine Laken gewaschen. Er hat mir jeden Abend gesagt, dass ich das Haus kriege. Aufgeschrieben hat er nichts, er konnte ja kaum schreiben.“ {B}: „Vor fünf Wintern, im Wirtshaus. Der Wirt war dabei, der Schmied auch. Er hat gesagt: Das Feld kriegt der, der es pflügt. Ich hab es gepflügt. Jedes Jahr.“',
    P('Wer sagt die Wahrheit?', 'menschenkenntnis', 13,
      B('Beide. Das ist das Schlimme. Ein alter Mann hat zwei Leuten zwei Dinge versprochen, weil er beide gebraucht hat.', 'brief', F('beide', weg=1)),
      B('Du kannst es nicht sagen. Beide klingen, als glaubten sie sich selbst.', 'brief')))
sz['brief'] = S('dorf', 'Der Brief ist mit Gerlachs Siegel verschlossen – einem Pflug, schlecht geschnitzt. Aber das Papier ist zerrissen, und ein Stück fehlt. Was übrig ist, liest sich, als hätte jemand die Worte durcheinandergeworfen.',
    O('Die Stücke zusammensetzen', 'puzzle'),
    P('Das Siegel prüfen', 'altes_wissen', 12,
      B('Das Siegel ist echt – derselbe schiefe Pflug wie auf Gerlachs Truhe. Aber das Wachs ist frisch. Jemand hat den Brief geöffnet und neu versiegelt. Mit Gerlachs eigenem Siegel, das seit seinem Tod in seinem Haus liegt.', 'puzzle', F('neu_versiegelt', weg=1)),
      B('Ein Pflug. Wachs. Sieht echt aus.', 'puzzle')))
sz['puzzle'] = MG('dorf', 'Du legst die Fetzen auf den Tisch und schiebst sie hin und her, bis die Zeilen wieder Sinn ergeben.', 'karte', 2, 'Den Brief zusammensetzen',
    B('Jetzt kann man es lesen: „Mein Haus und mein Feld soll Mira bekommen, meine Tochter, die bei ihrer Mutter in Wacholderhof lebt und die ich nie anerkannt habe. Es ist spät, aber nicht zu spät.“ Darunter ein krakeliges G.', 'mira_lesen', F('gelesen', weg=1)),
    B('Ein paar Worte kannst du entziffern: „Haus“, „Feld“, „Tochter“, „Wacholderhof“. Den Rest frisst das Loch im Papier.', 'mira_lesen', F('halb')),
    spieltext='Schieb die Stücke an ihren Platz.')
sz['mira_lesen'] = S('dorf', 'Eine Tochter. Niemand im Dorf wusste davon – oder alle wussten es und haben geschwiegen. {A} wird bleich. {B} lacht ungläubig. „Ein Bastard? Den hat er nie gesehen! Und das soll mehr zählen als zwei Jahre Laken und fünf Jahre Pflügen?“',
    O('„Es ist sein letzter Wille. Ich gehe nach Wacholderhof.“', 'weg_mira'),
    O('„Wer hat den Brief neu versiegelt?“', 'siegel_frage', wenn={'flag': 'neu_versiegelt'}),
    O('„Ein zerrissener Brief ist kein Testament. Wir entscheiden selbst.“', 'entscheidung_ohne', folgen=F(weg=-1)))
sz['siegel_frage'] = S('dorf', 'Stille. Dann sieht {A} auf den Boden. „Ich hab ihn geöffnet. Am Tag nach seinem Tod. Ich wollte wissen, ob … ob er mich erwähnt.“ Eine Pause. „Das Stück, das fehlt – das hab ich nicht genommen. Es war schon weg.“',
    P('Glaubst du das?', 'menschenkenntnis', 13, B('Du glaubst es. Wer etwas zerreißt, um es zu verstecken, versiegelt es nicht neu. {A} wollte nur wissen, ob die zwei Jahre etwas bedeutet haben.', 'weg_mira', F('a_ehrlich', weg=1)),
      B('Vielleicht. Vielleicht stand in dem fehlenden Stück etwas über {A}, das {A} nicht gefiel.', 'weg_mira', F('a_zweifel'))),
    O('Weiter nach Wacholderhof', 'weg_mira'))
sz['weg_mira'] = R('wald', 'Wacholderhof ist ein Weiler, zwei Stunden entfernt, ein paar Höfe zwischen Wacholderbüschen und Schafweiden.', 50, 'mira', unterwegs='Du gehst nach Wacholderhof.')
sz['mira'] = S('dorf', 'Mira ist um die dreißig, hat Hände wie ein Mann und den schiefen Mund des alten Gerlach. Sie hört dir zu, ohne dich zu unterbrechen. Dann sagt sie: „Er hat meine Mutter im Stich gelassen, als sie mit mir schwanger war. Dreißig Jahre hat er sich nicht blicken lassen. Und jetzt soll ich sein Haus nehmen, damit er sich im Grab besser fühlt?“',
    O('„Es geht nicht um ihn. Es geht um dich.“', 'mira2'),
    O('„Dann verzichte. Zwei andere warten darauf.“', 'mira_verzicht'),
    P('Fragen, was sie wirklich will', 'menschenkenntnis', 12, B('Sie schweigt lange. „Meine Mutter ist krank. Wir haben kein eigenes Land, wir sind Mägde auf fremden Höfen. Ein Haus …“ Sie bricht ab. Stolz und Not, beides gleichzeitig.', 'mira2', F('mira_not', weg=1)),
      B('„Ich will, dass man mich in Ruhe lässt.“', 'mira2')))
sz['mira2'] = S('dorf', '„Und die beiden anderen?“, fragt Mira. „Die, die ihn gepflegt und sein Feld gepflügt haben? Die hassen mich doch, bevor sie mich gesehen haben.“',
    O('„Vielleicht lässt sich teilen.“', 'teilen_vorschlag'),
    O('„Das Gesetz ist auf deiner Seite. Komm mit und nimm, was dir zusteht.“', 'mira_kommt'),
    O('„Ich sage im Dorf, dass du verzichtest.“', 'mira_verzicht'))
sz['teilen_vorschlag'] = S('dorf', 'Du schlägst vor: Das Haus für Mira und ihre Mutter, das Feld für {B}, der es gepflügt hat, und {A} bekommt den Garten und das Recht, im Haus zu wohnen, solange er will. Mira lacht kurz. „Mit dem, der meinen Vater gewaschen hat, unter einem Dach?“ Dann, leiser: „Vielleicht kann der mir erzählen, wie er war.“',
    O('Zurück ins Dorf, mit Mira', 'rueck', folgen=F('teilung', 'mira_da', weg=1)))
sz['mira_kommt'] = S('dorf', 'Mira packt nicht viel ein. Ein Bündel, ein Messer, ihre Mutter an ihrem Arm. „Wenn sie mich mit Steinen empfangen, geh ich wieder.“',
    O('Zurück ins Dorf', 'rueck', folgen=F('mira_da')))
sz['mira_verzicht'] = S('dorf', 'Mira nickt, erleichtert oder enttäuscht, das kann man nicht sagen. „Sag ihnen, sie sollen sich nicht um mein Erbe prügeln. Er war es nicht wert.“',
    O('Zurück ins Dorf', 'rueck', folgen=F('verzicht')))
sz['rueck'] = R('wald', 'Der Rückweg ist lang, und man hat Zeit nachzudenken über alte Männer und späte Briefe.', 50, 'urteil')
sz['entscheidung_ohne'] = S('dorf', 'Der Vorsteher sieht dich an. „Und wer bekommt es dann?“',
    O('„{A}, der ihn gepflegt hat.“', 'urteil_a'),
    O('„{B}, der das Feld gepflügt hat.“', 'urteil_b'),
    O('„Teilen. Haus für {A}, Feld für {B}.“', 'urteil_teil'))
sz['urteil'] = S('dorf', 'Im Dorf wartet man. Der Vorsteher hat gesagt, er folgt deinem Rat – keiner sonst war in Wacholderhof.',
    O('Die Teilung verkünden, die du mit Mira besprochen hast', 'urteil_mira_teil', wenn={'flag': 'teilung'}),
    O('„Alles für Mira. So hat er es gewollt.“', 'urteil_mira', wenn={'flag': 'mira_da'}),
    O('„Mira verzichtet. Teilen wir zwischen {A} und {B}.“', 'urteil_teil', wenn={'flag': 'verzicht'}),
    O('„{A}, der ihn gepflegt hat.“', 'urteil_a'),
    O('„{B}, der das Feld gepflügt hat.“', 'urteil_b'))
sz['urteil_mira_teil'] = S('dorf', 'Es ist nicht das, was das Testament sagt, und nicht das, was {A} oder {B} wollten. {B} murrt, aber das Feld ist seins, endlich, mit Brief und Siegel. {A} sieht Mira an und Mira {A}, und keiner weiß, was er sagen soll.',
    O('Weiter', 'abrechnung', folgen=F(weg=1)))
sz['urteil_mira'] = S('dorf', 'Das Gesetz ist das Gesetz. Mira bekommt alles. {B} tritt gegen den Zaun. {A} packt seine Sachen aus dem Haus, in dem er zwei Jahre geschlafen hat. Gerecht ist es. Ob es richtig ist?',
    O('Weiter', 'abrechnung', folgen=F(gnade=-1)))
sz['urteil_teil'] = S('dorf', 'Haus für {A}, Feld für {B}. Beide sind halb zufrieden, das heißt: halb unzufrieden.',
    O('Weiter', 'abrechnung'))
sz['urteil_a'] = S('dorf', '{A} bekommt alles. {B} sagt kein Wort mehr zu dir, weder an diesem Tag noch danach.',
    O('Weiter', 'abrechnung', folgen=F(weg=-1)))
sz['urteil_b'] = S('dorf', '{B} bekommt alles. {A} geht noch am selben Abend aus dem Haus, mit einem Bündel unter dem Arm. „Zwei Jahre“, sagt er nur.',
    O('Weiter', 'abrechnung', folgen=F(weg=-1)))
sz['abrechnung'] = ABR('dorf', 'Ein Erbe ist schnell verteilt. Was es mit den Leuten macht, dauert länger.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=3, unten=1)
sz['ende_gut'] = E('dorf', 'Im Haus des alten Gerlach brennt abends Licht. Mira und ihre Mutter wohnen dort, und {A} kommt oft zum Essen und erzählt von einem Mann, den Mira nie gekannt hat – einem, der nachts nicht schlafen konnte und sich vor dem Sterben fürchtete. {B} pflügt das Feld, das jetzt wirklich seins ist. Es ist nicht das, was Gerlach geschrieben hat. Es ist vielleicht das, was er gemeint hat.',
    {'sym': {'A': 4, 'B': 3}, 'chronik': ['t_erbe_gut', 'Ich habe das Erbe des alten Gerlach so geteilt, dass seine unbekannte Tochter Mira ein Zuhause fand und keiner leer ausging.'], 'dorf': {'stimmung': 3}})
sz['ende_mittel'] = E('dorf', 'Der Streit ist entschieden, nicht beendet. Im Wirtshaus sitzen {A} und {B} an verschiedenen Tischen. Wenn jemand den Namen Gerlach sagt, wird es still. So wird es noch ein paar Jahre bleiben, bis eine neue Geschichte die alte zudeckt.',
    {'sym': {'A': 1, 'B': 1}, 'chronik': ['t_erbe', 'Ich habe im Erbstreit um den alten Gerlach entschieden. Zufrieden ist keiner, aber es ist vorbei.']})
sz['ende_schlecht'] = E('dorf', 'Das Erbe hat zwei Leute zu Feinden gemacht, die früher gemeinsam am Brunnen standen. In Wacholderhof wartet eine Frau, die nicht weiß, ob sie froh oder bitter sein soll. Und Gerlachs Brief liegt zerrissen in einer Truhe. Manchmal ist ein letzter Wille nur der letzte Streich eines Mannes, der zu Lebzeiten keinen Mut hatte.',
    {'sym': {'A': -2, 'B': -2}, 'chronik': ['t_erbe_streit', 'Der Erbstreit um den alten Gerlach hat das Dorf entzweit.'], 'dorf': {'stimmung': -2}})
Q.append(dict(id='t_erbe', titel='Das Testament des alten Gerlach', schwierigkeit=2, kurz='Der alte Gerlach ist tot. {A} hat ihn gepflegt, {B} hat sein Feld gepflügt – und jetzt taucht ein zerrissener Brief auf, der von einer Tochter spricht, von der niemand wusste.',
    rollen={'A': 'Wer Gerlach gepflegt hat', 'B': 'Wer sein Feld gepflügt hat'}, start='auftrag', szenen=sz, zielort='wacholderhof'))
