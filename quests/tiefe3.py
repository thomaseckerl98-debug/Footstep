# Quests mit Tiefe (3): zwei schwere Geschichten über Tage und vier Folgequests, die vom Ausgang des ersten Teils abhängen.
from qlib import O, B, P, S, R, MG, RZ, E, K
from tiefe1 import F, ABR

Q = []

# ─────────────────────────── Was unter Erzklamm liegt ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Ein Junge kommt auf einem lahmenden Maultier ins Dorf, staubgrau bis zu den Wimpern. „Erzklamm. Der Silberstollen ist eingebrochen. Sieben Mann sind drin. Sie klopfen noch.“ Er trinkt, verschluckt sich, trinkt weiter. „Der Grubenherr lässt nur langsam graben. Wegen der Silberader. Wir brauchen Hände. Jeder, der eine Schaufel halten kann.“ {A} hat früher in Erzklamm gehauen. Er wird bleich. „Wenn sie klopfen, haben sie Luft. Zwei Tage, vielleicht drei.“',
    O('„Ich gehe. Sofort.“', 'packen'),
    O('{A} fragen, was man wissen muss', 'wissen'))
sz['wissen'] = S('dorf', '{A} redet schnell, als hätte er Angst, dass er es sonst nicht sagt. „Der Silberstollen geht tief, dahinter liegen die alten Gänge von früher, verlassen, halb eingestürzt. Es gab mal einen Wetterschacht dort, für Luft. Vielleicht ist der noch offen.“ Er schluckt. „Und der Grubenherr, Veit Stahlmann – der zählt jeden Stempel, jedes Stück Holz. Wenn der Stollen eingebrochen ist, dann weil irgendwo gespart wurde.“',
    O('Aufbrechen', 'packen', folgen=F('wetterschacht', 'gespart')))
sz['packen'] = S('dorf', '{B} bringt dir Seil, eine Laterne und einen Beutel Brot. „Bring sie raus. Und bring dich selbst wieder.“',
    O('Aufbrechen', 'reise1'))
sz['reise1'] = R('berg', 'Der Weg nach Erzklamm führt durch die Hügel hinauf, über Geröll und an der Klamm entlang, wo der Bach tief unten rauscht.', 180, 'ankunft',
    unterwegs='Du eilst nach Erzklamm.', begegnung=['b_karren'], chance=0.6)
sz['b_karren'] = S('berg', 'Auf halbem Weg steht ein Karren quer, beladen mit Grubenholz, ein Rad gebrochen. Der Fuhrmann flucht. „Das Holz sollte vor drei Wochen in Erzklamm sein. Stahlmann hat die Lieferung abbestellt, zu teuer, hat er gesagt. Jetzt, nach dem Unglück, will er es auf einmal doch.“',
    O('Helfen, das Rad zu flicken', 'b_karren2'),
    O('Weiter – keine Zeit', 'ankunft', folgen=F('holz_wissen')))
sz['b_karren2'] = S('berg', 'Ihr hebt den Karren an.',
    P('Mit anpacken', 'anpacken', 12,
      B('Das Rad sitzt. Der Fuhrmann reicht dir die Hand. „Ich heiß Kuno. Wenn du in Erzklamm einen Zeugen brauchst, dass Stahlmann am Holz gespart hat – ich hab die Abbestellung schriftlich.“', 'ankunft', F('holz_wissen', 'kuno', weg=1)),
      B('Ihr bekommt es nicht hin. Kuno winkt ab. „Geh schon. Die Leute da oben brauchen dich mehr als ich.“', 'ankunft', F('holz_wissen'))))
sz['ankunft'] = S('mine', 'Erzklamm klebt an der Bergwand wie ein Schwalbennest. Vor dem Stolleneingang stehen Frauen, Kinder, alte Männer, und alle starren in das schwarze Loch. Aus der Tiefe, ganz leise, ein Klopfen. Drei Schläge, Pause, drei Schläge. Vor dem Eingang streiten zwei: ein schwerer Mann in gutem Tuch, Veit Stahlmann – und eine Frau mit Grubenlampe und rußigem Gesicht, die Steigerin Marta.',
    O('Zuhören, worüber sie streiten', 'streit'))
sz['streit'] = S('mine', 'Marta: „Der schnellste Weg ist durch die Silberkammer. Wir sprengen die Stützwand mit Schwarzpulver, dann sind wir in einem Tag bei ihnen.“ Stahlmann: „Und die Ader ist hin! Zwanzig Jahre Silber! Wir graben vom Hauptstollen her, Stück für Stück, ordentlich gestützt.“ Marta: „Das dauert vier Tage. Die haben keine vier Tage Luft.“ Stahlmann: „Das weißt du nicht.“ Sie sehen dich an – einen Fremden, der Hände mitbringt und keine Partei ist. Noch nicht.',
    O('„Gibt es einen dritten Weg?“', 'dritter_weg'),
    O('„Sprengt. Menschen sind mehr wert als Silber.“', 'fuer_marta', folgen=F(gnade=1)),
    O('„Stahlmann hat recht – wenn ihr hastig sprengt, kommt vielleicht alles runter.“', 'fuer_stahlmann'))
sz['fuer_marta'] = S('mine', 'Stahlmann läuft rot an. „Es ist meine Grube! Meine Ader! Wer hier sprengt, zahlt mir den Schaden – mit seinem Hof, seinem Vieh, seinen Kindern!“ Ein paar der Männer zucken zusammen. Sie alle arbeiten für ihn. Marta sieht dich an, dankbar und müde. „Siehst du. So ist das hier.“',
    O('„Gibt es einen anderen Weg?“', 'dritter_weg'))
sz['fuer_stahlmann'] = S('mine', 'Stahlmann klopft dir auf die Schulter, so fest, dass es fast ein Schlag ist. „Endlich einer mit Verstand.“ Marta wendet sich ab. Eine der Frauen am Eingang spuckt vor dir aus.',
    O('„Trotzdem: Gibt es einen anderen Weg?“', 'dritter_weg', folgen=F(weg=-1)))
sz['dritter_weg'] = S('mine', 'Marta zögert. „Die alten Gänge. Dahinter gab es einen Wetterschacht, oben am Hang. Wenn der noch offen ist, könnte man von dort … Aber keiner war seit dreißig Jahren in den alten Gängen. Sie sind dunkel, eng, und niemand weiß, ob sie halten.“',
    O('„Ich gehe in die alten Gänge.“', 'alte_gaenge'),
    O('„Erst will ich wissen, warum der Stollen eingebrochen ist.“', 'ursache'),
    O('„Den Wetterschacht oben am Hang suchen.“', 'schacht_oben', wenn={'flag': 'wetterschacht'}))
sz['ursache'] = S('mine', 'Am Eingang liegen die Stempel, die beim Einsturz herausgedrückt wurden. Grubenholz, dick wie ein Oberschenkel. Oder sollte es sein.',
    P('Die Stempel untersuchen', 'spuren', 12,
      B('Die meisten sind dünn, zu dünn, und viel zu weit auseinander gesetzt. Und frisch geschnittene Kerben: Jemand hat Stempel aus dem Silberstollen herausgenommen, um sie anderswo zu verbauen. Gespart, wo es keiner sieht.', 'grubenbuch_frage', F('stempel', weg=1)),
      B('Holz ist Holz. Für dich sieht es aus wie alles andere Grubenholz.', 'grubenbuch_frage')),
    O('Doch lieber gleich in die alten Gänge', 'alte_gaenge'))
sz['grubenbuch_frage'] = S('mine', 'In der Hütte am Eingang führt ein alter Schreiber das Grubenbuch: jeder Stempel, jeder Wagen Erz, jeder Lohn. Wenn irgendwo steht, dass gespart wurde, dann dort.',
    O('Heimlich ins Grubenbuch sehen', 'buch_schleichen'),
    P('Den Schreiber bitten, es dir zu zeigen', 'ueberreden', 14,
      B('Der Alte sieht zur Stolleneinfahrt, wo die Frauen stehen, dann schiebt er dir das Buch hin. „Seite dreißig. Ich hab es aufgeschrieben, wie er es befohlen hat. Ich hab nicht gedacht …“ Er bricht ab.', 'buch_gelesen', F('buch', weg=1, journal=['grubenbuch', 'Das Grubenbuch von Erzklamm', 'Stahlmann hat Stempel aus dem Silberstollen abziehen und das Grubenholz abbestellen lassen. Das steht schwarz auf weiß im Grubenbuch von Erzklamm.'])),
      B('„Das Buch gehört dem Herrn.“ Er legt den Arm darüber.', 'alte_gaenge')),
    O('Keine Zeit – in die alten Gänge', 'alte_gaenge'))
sz['buch_schleichen'] = MG('mine', 'Der Schreiber geht hinaus zu den Frauen, das Buch liegt auf dem Pult. Stahlmann steht keine zehn Schritte entfernt am Fenster.', 'schleichen', 2, 'Ans Grubenbuch',
    B('Du blätterst schnell. Seite dreißig: „Auf Geheiß des Herrn vierzig Stempel aus dem Silberstollen in den Neuen Schlag versetzt. Holzlieferung abbestellt.“ Du reißt die Seite heraus.', 'buch_gelesen', F('buch', weg=1, journal=['grubenbuch', 'Das Grubenbuch von Erzklamm', 'Stahlmann hat Stempel aus dem Silberstollen abziehen und das Grubenholz abbestellen lassen. Ich habe die Seite aus dem Grubenbuch.'])),
    B('Stahlmann dreht sich um. „Was machst du da?“ Du stammelst etwas von Lampenöl. Er sieht dich lange an. Er weiß, dass du etwas weißt.', 'alte_gaenge', F('verdacht', weg=-1)))
sz['buch_gelesen'] = S('mine', 'Es steht da, schwarz auf weiß. Stahlmann hat die Männer da unten nicht mit Absicht verschüttet. Er hat nur gespart. So wie man eben spart, wenn man nicht selbst unter der Decke steht.',
    O('In die alten Gänge', 'alte_gaenge'),
    O('Stahlmann jetzt damit konfrontieren', 'konfrontation'))
sz['konfrontation'] = S('mine', 'Stahlmann liest die Seite, und sein Gesicht wird ruhig. Gefährlich ruhig. „Und? Willst du das jetzt den Frauen da draußen zeigen? Dann gibt es heute Nacht einen Aufstand, und keiner gräbt mehr. Willst du die Männer retten oder mich hängen? Beides an einem Tag geht nicht.“',
    O('„Erst die Männer. Danach reden wir.“', 'alte_gaenge', folgen=F('aufschub', weg=1)),
    O('Die Seite den Frauen zeigen', 'aufruhr', folgen=F(gnade=-1)),
    P('„Dann gib Marta das Pulver. Sofort. Oder alle sehen das hier.“', 'einschuechtern', 14,
      B('Stahlmann sieht dich an, als würde er dich gern selbst verschütten. Dann winkt er Marta. „Sprengt. In Gottes … in drei Teufels Namen, sprengt.“ Die Ader ist ihm das Leben nicht wert – seins schon.', 'sprengen', F('erpresst', weg=1)),
      B('„Versuch es.“ Er dreht sich um. Er hat recht: Wenn du es jetzt zeigst, bricht Chaos aus.', 'alte_gaenge')))
sz['aufruhr'] = S('mine', 'Die Frauen lesen nicht, aber eine von ihnen kann es, und sie liest laut. Dann bricht es los. Sie zerren Stahlmann aus der Hütte, schlagen ihn, bis Marta dazwischengeht. Die Männer, die graben sollten, stehen herum und schreien. Eine Stunde geht verloren. Vielleicht zwei.',
    O('Die Leute zur Arbeit zurückbringen', 'aufruhr2'))
sz['aufruhr2'] = S('mine', 'Du stellst dich auf einen Erzwagen.',
    P('„Wut gräbt keinen einzigen raus!“', 'beruhigen', 14,
      B('Es wirkt. Die Männer greifen wieder zu den Schaufeln. Stahlmann liegt mit blutiger Nase in der Hütte und wird nicht mehr widersprechen. Marta hat das Pulver.', 'sprengen', F('aufstand', weg=0)),
      B('Sie hören dich nicht. Es dauert bis zum Abend, bis wieder gegraben wird.', 'alte_gaenge', F('aufstand', 'zeitverlust', weg=-1))))
sz['schacht_oben'] = S('berg', 'Am Hang über der Grube, im Gestrüpp versteckt, findest du einen alten Schachtmund, mit Brettern abgedeckt, die halb verrottet sind. Tief unten hörst du, ganz leise, das Klopfen. Lauter als am Stolleneingang.',
    O('Ein Seil hinablassen und rufen', 'schacht_rufen'),
    O('Zurück und Marta holen', 'marta_schacht'))
sz['schacht_rufen'] = S('berg', 'Du rufst hinunter. Eine Weile nichts. Dann eine Stimme, heiser, sehr weit weg: „Wir sind fünf! Zwei sind tot! Wir kommen nicht zum Schacht – zwischen uns liegt Geröll!“ Fünf. Und Geröll.',
    O('Marta holen', 'marta_schacht', folgen=F('kontakt', weg=1)))
sz['marta_schacht'] = S('mine', 'Marta kommt mit sechs Männern. Sie sieht in den Schacht und flucht leise. „Der Schacht führt in die alten Gänge, nicht direkt zu ihnen. Jemand muss da unten durch, das Geröll finden und einen Weg stützen.“ Sie sieht dich an.',
    O('„Ich gehe.“', 'alte_gaenge', folgen=F('von_oben', weg=1)))
sz['alte_gaenge'] = MG('hoehle', 'Die alten Gänge sind niedriger als ein Mensch, und die Luft schmeckt nach Stein. Deine Laterne zeichnet einen kleinen gelben Kreis, außerhalb ist nichts. Irgendwo hier muss ein Weg zu den Verschütteten sein.', 'hoehle', 3, 'Durch die alten Gänge',
    B('Du findest den Weg: ein Gang, der zum Silberstollen hinunterführt, und am Ende eine Wand aus Geröll. Dahinter das Klopfen, ganz nah. Und ein Gesicht in einem Spalt, grau vor Staub, mit Augen, die sich an dein Licht klammern.', 'geroell', F('weg_gefunden', weg=1)),
    B('Die Laterne flackert, du verirrst dich, kriechst zurück zum Licht. Stunden verloren. Marta schickt jemand anderen hinein – einen Jungen, der die Gänge als Kind kannte. Er findet den Weg. Aber es ist spät.', 'geroell', F('spaet', weg=-1)),
    spieltext='Finde im Laternenlicht den Weg zu den Verschütteten.')
sz['geroell'] = S('mine', 'Das Geröll ist locker, die Decke darüber auch. Wer Steine wegnimmt, ohne zu stützen, holt den Berg auf sich herunter. Marta reicht Stempel durch – zu wenige, dank Stahlmann.',
    O('Stempel setzen und graben', 'stuetzen'),
    O('Marta sagen: jetzt doch sprengen', 'sprengen'))
sz['stuetzen'] = MG('mine', 'Stempel um Stempel, Stein um Stein. Jedes Holz muss genau sitzen, sonst gibt die Decke nach.', 'mauer', 3, 'Stempel setzen',
    B('Der letzte Stein rollt weg. Hände greifen nach deinen. Fünf Männer, halb tot, kriechen durch den gestützten Spalt ins Licht deiner Laterne. Draußen hört man die Frauen schreien, als die ersten ins Freie kommen.', 'gerettet_alle', F('gerettet', weg=2)),
    B('Ein Stempel rutscht. Die Decke ächzt, Staub rieselt. Du schaffst es, drei herauszuziehen, bevor ein Teil des Gangs nachgibt. Zwei bleiben hinter dem neuen Geröll. Ihr Klopfen hört eine Stunde später auf.', 'gerettet_teil', F('teil', weg=-1, gefahr=1)),
    spieltext='Setz jeden Stempel genau auf den darunter – was übersteht, trägt nicht.')
sz['sprengen'] = S('mine', 'Marta setzt die Ladung an die Stützwand der Silberkammer. Stahlmann steht daneben und sieht zu, wie zwanzig Jahre Silber in einem Augenblick verschwinden. „Alle raus!“ Ein dumpfer Schlag, der durch den ganzen Berg geht.',
    O('Warten', 'sprengen2'))
sz['sprengen2'] = S('mine', 'Staub. Husten. Dann Rufe aus der Tiefe – lebendige Rufe. Die Sprengung hat einen Weg geöffnet, aber auch einen Teil des Stollens zum Einsturz gebracht.',
    O('Weiter', 'gerettet_alle', wenn={'nicht_flag': 'spaet'}),
    O('Weiter', 'gerettet_teil', wenn={'flag': 'spaet'}))
sz['gerettet_alle'] = S('mine', 'Am Abend liegen die Geretteten in Decken gehüllt vor dem Stollen, und ihre Frauen weinen, und ihre Kinder starren. Zwei sind tot, das wusste man. Fünf leben. Stahlmann steht abseits.',
    O('Zu Stahlmann gehen', 'stahlmann_ende'))
sz['gerettet_teil'] = S('mine', 'Am Abend liegen drei Männer in Decken vor dem Stollen. Vier sind tot. Die Frauen der Toten sitzen am Eingang und rühren sich nicht. Stahlmann steht abseits.',
    O('Zu Stahlmann gehen', 'stahlmann_ende'))
sz['stahlmann_ende'] = S('mine', 'Stahlmann sieht dich nicht an. „Ich wollte das nicht“, sagt er. „Holz ist teuer. Der Graf will seinen Anteil, die Schmelze will ihren, die Leute wollen Lohn. Irgendwo muss man sparen.“ Er schweigt. „Was willst du jetzt tun?“',
    O('Die Seite aus dem Grubenbuch behalten – für später', 'abrechnung', wenn={'flag': 'buch'}, folgen=F('buch_behalten')),
    O('„Du zahlst den Witwen ihren Lohn. Zehn Jahre lang. Oder alle erfahren es.“', 'abrechnung', wenn={'flag_eines': ['buch', 'stempel', 'kuno']}, folgen=F('witwen', weg=1)),
    P('„Du baust die Grube neu – mit echtem Holz. Und Marta entscheidet über die Stempel, nicht du.“', 'ueberreden', 14,
      B('Stahlmann nickt langsam, ein geschlagener Mann. „Marta. Gut. Sie hat ohnehin mehr Verstand als ich.“ Es ist kein Urteil. Aber es ist vielleicht mehr wert als eins.', 'abrechnung', F('marta_steigt', weg=1)),
      B('„Meine Grube führe ich, wie ich will.“ Ein Rest Stolz ist geblieben.', 'abrechnung')),
    O('Schweigen und gehen', 'abrechnung'))
sz['abrechnung'] = ABR('mine', 'Drei Tage später gehst du den Weg zurück ins Tal, mit Staub in jeder Falte und einem Klopfen im Ohr, das nicht aufhören will.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=4, unten=1, weiter='Heimkehren')
sz['ende_gut'] = E('dorf', 'In Erzklamm erzählt man sich von dem Fremden aus dem Tal, der durch die alten Gänge kroch. Die Geretteten schicken einen kleinen Klumpen Silbererz mit einem eingeritzten Dank. Stahlmann gräbt weiter, aber mit Holz, das nach Holz aussieht. Marta trägt jetzt den Schlüssel zum Holzlager. Zwei Männer sind trotzdem tot. Das schreibt keiner in einen Dank.',
    {'sym': {'A': 5, 'B': 3}, 'merkt': {'A': '{held} ist in Erzklamm in die alten Gänge gestiegen und hat Verschüttete herausgeholt.'},
     'chronik': ['t_mine_gut', 'Ich habe in Erzklamm verschüttete Bergleute aus dem eingestürzten Silberstollen gerettet. Grubenherr Stahlmann hatte am Holz gespart.'],
     'journal': ['marta', 'Marta, Steigerin von Erzklamm', 'Die Steigerin von Erzklamm. Sie hat mit mir die Verschütteten aus dem Silberstollen geholt.'], 'dorf': {'stimmung': 4, 'waren': 6},
     'beute': {'stufe': 3, 'chance': 0.8, 'text': 'Die Bergleute von Erzklamm schicken dir etwas aus ihrer Werkstatt.'}})
sz['ende_mittel'] = E('dorf', 'Ein paar sind gerettet, ein paar nicht. In Erzklamm wird man noch lange darüber reden, wer schuld war, und keiner wird sich einig werden. Stahlmann gräbt weiter. Die Witwen leben von dem, was das Dorf zusammenlegt. So ist es in den Bergen: Der Berg nimmt, und die Leute teilen den Rest.',
    {'sym': {'A': 3, 'B': 1}, 'chronik': ['t_mine', 'Ich habe beim Unglück in Erzklamm geholfen, einige Bergleute zu retten. Nicht alle.'], 'dorf': {'stimmung': 1}})
sz['ende_schlecht'] = E('dorf', 'Du kommst heim und redest nicht darüber, und {A} fragt nicht. Er weiß, wie es ausgeht, wenn der Berg einmal zu klopfen aufhört. In Erzklamm hängt man ein schwarzes Tuch über den Stolleneingang. Stahlmann lässt schon nach einer Woche wieder graben – vom Hauptstollen her, Stück für Stück, ordentlich gestützt.',
    {'sym': {'A': 1}, 'chronik': ['t_mine_schlecht', 'Beim Unglück in Erzklamm konnte ich kaum jemanden retten.'], 'dorf': {'stimmung': -2}})
Q.append(dict(id='t_mine', titel='Was unter Erzklamm liegt', schwierigkeit=3, kurz='In Erzklamm ist ein Silberstollen eingestürzt. Sieben Bergleute klopfen noch aus der Tiefe. Der Grubenherr will seine Silberader schonen. {A} kennt die Gruben. Mehrere Stunden Weg.',
    rollen={'A': 'Wer früher im Berg gearbeitet hat', 'B': 'Wer dir den Rücken freihält'}, start='auftrag', szenen=sz, zielort='erzklamm'))

# ─────────────────────────── Die Fähre an der Grenze ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Ein Hausierer erzählt im Wirtshaus, am Fährhaus drängten sich seit zwei Tagen Leute aus der Ostmark. Ihr Dorf sei niedergebrannt, im Streit zwischen Ostmark und Moosherz – keiner weiß genau, wer angefangen hat, und jeder weiß es ganz genau. Der Fährmann setzt keinen über: Der königliche Amtmann hat es verboten. Seuchen, sagt er. Spione, sagt er. {A} schüttelt den Kopf. „Wenn das stimmt, sitzen da Kinder am Ufer.“ {B} sagt: „Und wenn das stimmt, will ich die nicht in meinem Dorf.“',
    O('„Ich gehe hin und sehe es mir an.“', 'reise1'),
    O('{B} fragen, wovor genau er Angst hat', 'b_angst'))
sz['b_angst'] = S('dorf', '{B} wird ernst. „Vor drei Wintern kamen Flüchtlinge aus dem Norden. Die Hälfte hatte das Fleckfieber. Wir haben vier aus dem Dorf begraben. Ich sag nicht, dass man sie verhungern lassen soll. Ich sag nur: Mitleid ist teuer.“ Es ist nicht dumm, was {B} sagt. Es ist nur nicht alles.',
    O('Aufbrechen zum Fährhaus', 'reise1', folgen=F('b_gehoert')))
sz['reise1'] = R('fluss', 'Der Weg zum Fährhaus führt den Fluss entlang, durch Auwald und Schilf. Je näher man kommt, desto öfter liegt etwas am Weg: ein Schuh, ein zerbrochener Topf, ein Puppenkopf aus Holz.', 150, 'faehrhaus',
    unterwegs='Du gehst zum Fährhaus an der Grenze.', begegnung=['b_reiter'], chance=0.5)
sz['b_reiter'] = S('fluss', 'Zwei Reiter in den Farben von Moosherz kommen dir entgegen und halten an. „Zum Fährhaus? Da gibt es nichts zu sehen. Auf Befehl des Amtmanns wird keiner übergesetzt.“ Einer mustert dich. „Wenn du dort einen Mann mit Tinte an den Fingern siehst, sag uns Bescheid. Es gibt eine Belohnung.“',
    O('Nicken und weitergehen', 'faehrhaus', folgen=F('tinte')))
sz['faehrhaus'] = S('fluss', 'Am anderen Ufer, kaum einen Steinwurf entfernt: Menschen. Dreißig vielleicht, auf dem Kies, um ein schwaches Feuer. Kinder, die nicht mehr weinen, weil sie es aufgegeben haben. Auf dieser Seite das Fährhaus, und davor der Fährmann Ulrich, ein breiter Mann mit einem Stock, an dem er sich aufstützt. „Ich weiß, was du willst“, sagt er, bevor du etwas sagst. „Die Antwort ist nein.“',
    O('„Warum?“', 'ulrich_warum'),
    P('„Ich zahle dir das Doppelte.“', 'feilschen', 13,
      B('Ulrich lacht nicht. „Es geht nicht ums Geld. Wenn ich übersetze und der Amtmann davon hört, nimmt er mir die Fähre. Dann hab ich nichts mehr.“ Aber er zögert. Das Geld ist ihm nicht egal.', 'ulrich_warum', F('ulrich_wankt')),
      B('„Behalt dein Geld.“', 'ulrich_warum')),
    O('Hinübersehen und rufen', 'rufen'))
sz['ulrich_warum'] = S('fluss', '„Weil der Amtmann es befohlen hat. Weil drüben einer mit Husten ist. Und weil man nicht weiß, wer von denen einer ist, der für die Ostmark schaut, wo unsere Wachen stehen.“ Ulrich sieht hinüber. „Und weil ich selbst einen Sohn bei der Landwehr hab, der gegen die da kämpft.“',
    O('„Lass mich mit dem Boot hinüber. Nur ich. Ich sehe mir an, wer krank ist.“', 'ueberfahrt'),
    O('Nachts das Boot nehmen, ohne zu fragen', 'nacht_boot'),
    O('„Dein Sohn kämpft. Die Kinder da drüben nicht.“', 'ulrich_sohn'))
sz['ulrich_sohn'] = S('fluss', 'Ulrich sieht dich lange an. Dann drückt er dir die Ruder in die Hand. „Du allein. Und du bringst keinen her, bevor ich nicht weiß, was sie haben.“',
    O('Hinüberrudern', 'ueberfahrt', folgen=F('ulrich_ok', weg=1)))
sz['rufen'] = S('fluss', 'Du rufst. Eine Frau steht auf, ein Kind auf dem Arm, und ruft zurück. Es ist dieselbe Sprache, nur mit anderem Klang. „Wasser! Wir haben Wasser genug, Herr! Brot! Und das Kind hier hat Fieber!“',
    O('Zu Ulrich: „Lass mich hinüber.“', 'ulrich_warum'))
sz['nacht_boot'] = S('feuer', 'Du wartest, bis im Fährhaus das Licht ausgeht. Das Boot liegt angekettet, aber die Kette ist alt.',
    P('Die Kette lösen', 'anpacken', 12, B('Die Kette gibt nach, leise genug.', 'ueberfahrt', F('heimlich')), B('Die Kette klirrt. Ulrich steht in der Tür, im Nachthemd, mit dem Stock. Er sagt nichts. Dann geht er wieder hinein. Er hat nichts gesehen.', 'ueberfahrt', F('heimlich', 'ulrich_ok'))))
sz['ueberfahrt'] = S('fluss', 'Auf der anderen Seite drängen sich die Leute um dich. Hunger macht Menschen nicht schön. Ein Alter führt das Wort, ein ehemaliger Schulze namens Bertram. „Wir wollen nur durch. Nach Süden, zu Verwandten. Wir bleiben nirgends, wo man uns nicht will.“ Unter dem Feuer liegt ein Kind und atmet zu schnell. Und am Rand, allein, ein Mann mit schmalen Händen, der sich die Finger am Mantel abwischt. Tinte.',
    O('Das kranke Kind ansehen', 'kind'),
    O('Den Mann mit den schmalen Händen ansprechen', 'schreiber'),
    O('Mit Bertram über den Weg nach Süden reden', 'bertram'))
sz['kind'] = S('fluss', 'Das Kind glüht. Die Mutter hält es fest, als könnte man ihm das Fieber mit den Armen wegdrücken.',
    P('Untersuchen', 'heilkunde', 13,
      B('Kein Fleckfieber – keine Flecken, keine Beulen. Hungerfieber, die Lunge entzündet von Nässe und Kälte. Nicht ansteckend wie eine Seuche. Mit Wärme, Brühe und Glück übersteht es das. Und die anderen sind nur hungrig.', 'nach_kind', F('keine_seuche', weg=1)),
      B('Du weißt es nicht. Es könnte alles sein. Fieber ist Fieber.', 'nach_kind')))
sz['nach_kind'] = S('fluss', 'Die Mutter sieht dich an, als hättest du gerade ein Urteil gesprochen.',
    O('Mit dem Mann mit den Tintenfingern reden', 'schreiber'),
    O('Mit Bertram reden', 'bertram'))
sz['schreiber'] = S('fluss', 'Der Mann heißt Lothar, sagt er, und war Schreiber beim Markgrafen in Brandenstein. „War“, betont er. „Bis die Markgräfin Ysolde mir einen Brief anvertraute, den ich nach Moosherz bringen sollte, an den König selbst. Und dann haben die Leute des Kanzlers versucht, mich zu töten.“ Er zieht ein versiegeltes Schreiben aus dem Mantel. „Ein Friedensangebot. Nicht jeder in Brandenstein will Frieden.“',
    P('Glaubst du ihm?', 'menschenkenntnis', 14,
      B('Er hat Angst, echte Angst, und er hält den Brief, als wäre er sein eigenes Herz. Wenn er lügt, dann glaubt er die Lüge selbst.', 'brief', F('lothar_glaube', weg=1)),
      B('Vielleicht ist er ein Bote. Vielleicht ein Spion, der genau so eine Geschichte erzählen würde.', 'brief')),
    O('Den Brief verlangen', 'brief'))
sz['brief'] = S('fluss', 'Ein Friedensangebot – oder eine Falle, eine Lüge, eine Spionageschrift. Moosherz sucht nach diesem Mann und zahlt eine Belohnung. Ostmark vielleicht auch.',
    P('Das Siegel prüfen, ohne es zu brechen', 'altes_wissen', 13,
      B('Das Siegel der Markgräfin von Ostmark, echt, mit der kleinen Scharte, die man von ihren Urkunden kennt. Wenn das eine Fälschung ist, dann eine teure.', 'brief_wahl', F('siegel_echt', weg=1)),
      B('Ein Siegel mit einem Turm. Mehr weißt du nicht.', 'brief_wahl')),
    O('Weiter', 'brief_wahl'))
sz['brief_wahl'] = S('fluss', 'Lothar sieht dich an. „Bring mich und den Brief über den Fluss, und ich finde meinen Weg nach Moosherz. Oder liefer mich aus – dann bekommst du Silber, und der Brief landet beim Kanzler. Der wird ihn verbrennen. Er verdient am Krieg.“',
    O('„Ich bringe dich hinüber.“', 'bertram', folgen=F('lothar_mit', gnade=1)),
    O('„Gib mir den Brief. Ich bringe ihn selbst nach Moosherz.“', 'bertram', folgen=F('brief_selbst', journal=['friedensbrief', 'Der Friedensbrief der Markgräfin', 'Ich trage einen versiegelten Brief der Markgräfin Ysolde von Ostmark an den König von Moosherz. Der Schreiber Lothar sagt, es sei ein Friedensangebot.'])),
    O('„Du bleibst hier. Die Reiter sollen über dich entscheiden.“', 'bertram', folgen=F('lothar_aus', gnade=-1)))
sz['bertram'] = S('fluss', 'Bertram hört dir zu. „Nach Süden geht es nur durch euer Land. Zwei Tage zu Fuß, an eurem Dorf vorbei. Wir würden nur eine Nacht bleiben.“ Er sieht zu den Kindern. „Oder zwei.“',
    O('Ulrich überzeugen, sie überzusetzen', 'ulrich_ueberzeugen'),
    O('Sie nachts selbst übersetzen', 'nacht_fahren'),
    O('„Es tut mir leid. Ihr müsst einen anderen Weg finden.“', 'abweisen', folgen=F('abgewiesen', gnade=-2)))
sz['ulrich_ueberzeugen'] = S('fluss', 'Zurück am diesseitigen Ufer. Ulrich wartet.',
    O('„Es ist keine Seuche. Hungerfieber.“', 'ulrich_ja', wenn={'flag': 'keine_seuche'}),
    P('„Der Amtmann sitzt drei Tagesreisen weit weg. Du hier.“', 'ueberreden', 15,
      B('Ulrich flucht lange und ausführlich. Dann macht er die Fähre los. „Wenn sie mich hängen, bist du schuld.“', 'uebergesetzt', F('offen', weg=1)),
      B('„Nein.“ Er setzt sich vor die Fähre wie ein Hund vor die Tür.', 'nacht_fahren')),
    O('Ihm Silber geben', 'uebergesetzt', wenn={'flag': 'ulrich_wankt'}, folgen=F('offen', dorf={'waren': -4})))
sz['ulrich_ja'] = S('fluss', 'Ulrich atmet hörbar aus, als hätte er die Luft seit zwei Tagen angehalten. „Hungerfieber. Gut. Gut.“ Er macht die Fähre los, ohne noch etwas zu sagen.',
    O('Übersetzen', 'uebergesetzt', folgen=F('offen', weg=1)))
sz['nacht_fahren'] = MG('fluss', 'Nachts, ohne Laterne, mit Ulrichs Boot. Hin und her, sechsmal, jedes Mal fünf Menschen. Die Strömung zieht, und weiter unten lauern Felsen.', 'floss', 3, 'Nachts über den Fluss',
    B('Beim sechsten Mal graut der Morgen. Alle sind drüben, nass, zitternd, lebendig. Ulrich steht am Ufer und sieht zu, wie du das Boot festmachst. „Ich hab geschlafen“, sagt er. „Tief und fest.“', 'uebergesetzt', F('heimlich', weg=1)),
    B('Beim vierten Mal kentert das Boot fast. Eine Frau verliert ihr Bündel, ein Junge geht unter, du ziehst ihn heraus. Alle kommen an, aber es war knapp, und das Boot ist leck.', 'uebergesetzt', F('heimlich', gefahr=1)),
    spieltext='Lenk das Boot an den Felsen vorbei.')
sz['abweisen'] = S('fluss', 'Bertram nickt, als habe er nichts anderes erwartet. Die Frau mit dem fiebernden Kind sieht dich nicht einmal an.',
    O('Zurück ans diesseitige Ufer', 'heimweg_leer'))
sz['heimweg_leer'] = R('fluss', 'Du gehst den Fluss entlang zurück. Am anderen Ufer gehen sie flussaufwärts, langsam, und irgendwann verlierst du sie aus den Augen.', 150, 'abrechnung')
sz['uebergesetzt'] = S('fluss', 'Dreißig Menschen auf dieser Seite des Flusses. Sie sehen dich an und warten. Was jetzt?',
    O('„Kommt mit in mein Dorf. Wir finden einen Platz.“', 'mitnehmen', folgen=F('ins_dorf', gnade=1)),
    O('„Geht nach Süden. Am Kreuzweg-Markt findet ihr Arbeit.“', 'sueden'),
    O('Lothar heimlich zu den Reitern bringen', 'lothar_reiter', wenn={'flag': 'lothar_aus'}))
sz['lothar_reiter'] = S('fluss', 'Die Reiter von Moosherz nehmen Lothar gebunden mit. Er sieht dich an, als du das Silber nimmst. Den Brief bekommt der Hauptmann. „Für den Kanzler“, sagt er. „Der freut sich.“',
    O('Weiter', 'sueden', folgen=F('verraten', dorf={'waren': 5})))
sz['mitnehmen'] = R('wald', 'Der Weg zurück dauert doppelt so lang mit Kindern, Alten und dem fiebernden Mädchen auf einer Trage.', 240, 'dorf_ankunft', unterwegs='Du führst die Flüchtlinge in dein Dorf.')
sz['sueden'] = R('fluss', 'Du begleitest sie ein Stück nach Süden, bis zur Weggabelung, dann gehen sie allein weiter.', 150, 'abrechnung', unterwegs='Du begleitest die Flüchtlinge ein Stück und gehst dann heim.')
sz['dorf_ankunft'] = S('dorf', 'Als ihr ins Dorf kommt, stehen die Leute vor den Türen. Dreißig Fremde. {B} steht vorne, mit verschränkten Armen. {A} geht ohne ein Wort zum Backhaus und kommt mit Brot wieder.',
    O('„Nur bis das Kind gesund ist. Dann sehen wir weiter.“', 'dorf_rede'),
    O('Auf {A} zeigen: „So machen wir es hier.“', 'dorf_rede', folgen=F(weg=1)),
    P('{B} direkt ansprechen', 'ueberreden', 14, B('{B} sieht lange auf die Kinder. „Keine Seuche?“ – „Keine.“ – „Dann helf ich beim Stroh.“ Wer {B} kennt, weiß, was das heißt.', 'dorf_rede', F('b_hilft', weg=1)),
      B('„Ich hab dich gewarnt.“ {B} geht ins Haus.', 'dorf_rede')))
sz['dorf_rede'] = S('dorf', 'Die Flüchtlinge schlafen in der Scheune und im Langhaus. Es ist eng, es riecht, es gibt Streit um Decken. Aber es brennt ein Feuer.',
    O('Weiter', 'abrechnung'))
sz['abrechnung'] = S('dorf', 'Eine Woche später.',
    O('Sehen, was daraus wird', 'ende_dorf', wenn={'flag': 'ins_dorf'}),
    O('Sehen, was daraus wird', 'ende_sueden', wenn={'nicht_flag': 'ins_dorf', 'flag_eines': ['offen', 'heimlich'], 'punkte_min': {'weg': 1}}),
    O('Sehen, was daraus wird', 'ende_sueden_schwach', wenn={'nicht_flag': 'ins_dorf', 'flag_eines': ['offen', 'heimlich'], 'punkte_max': {'weg': 0}}),
    O('Sehen, was daraus wird', 'ende_abgewiesen', wenn={'flag': 'abgewiesen'}))
sz['ende_dorf'] = E('dorf', 'Das Mädchen mit dem Fieber lebt. Ein paar der Flüchtlinge ziehen nach Süden weiter, wie sie gesagt haben. Neun bleiben – Bertram, zwei Familien, eine alte Weberin, die mehr kann als alle Weber im Tal. Nicht jeder im Dorf ist froh darüber. Aber es ist jetzt ein bisschen ein anderes Dorf.',
    {'sym': {'A': 5, 'B': -1}, 'merkt': {'A': '{held} hat die Flüchtlinge vom Fährhaus zu uns gebracht.'},
     'chronik': ['t_faehre_dorf', 'Ich habe Flüchtlinge aus der Ostmark über den Grenzfluss gebracht. Einige sind in unserem Dorf geblieben.'], 'dorf': {'nahrung': -10, 'stimmung': 1}, 'zuzug': True})
sz['ende_sueden'] = E('dorf', 'Die Flüchtlinge sind nach Süden gezogen. Am Kreuzweg-Markt hört man später, dass die meisten Arbeit gefunden haben, als Tagelöhner, Mägde, Fuhrknechte. Ulrich der Fährmann hat seine Fähre noch. Was aus dem Schreiber Lothar und seinem Brief wird, weiß noch keiner.',
    {'sym': {'A': 3, 'B': 1}, 'chronik': ['t_faehre', 'Ich habe Flüchtlinge aus der Ostmark über den Grenzfluss gebracht und nach Süden geschickt.'], 'dorf': {'stimmung': 2}})
sz['ende_sueden_schwach'] = E('dorf', 'Sie sind drüben, und sie sind weitergezogen. Ob sie angekommen sind, weißt du nicht. Man tut, was man kann, sagt man im Tal. Meistens sagt man es, wenn man weniger getan hat, als man konnte.',
    {'sym': {'A': 2}, 'chronik': ['t_faehre', 'Ich habe Flüchtlingen aus der Ostmark über den Grenzfluss geholfen.']})
sz['ende_abgewiesen'] = E('dorf', 'Die Leute vom anderen Ufer sind flussaufwärts gezogen. Einen Monat später kommt der Hausierer wieder durch und erzählt, man habe weiter oben am Fluss ein paar Gräber gefunden, kleine. Er weiß nicht, ob es dieselben waren. Niemand fragt nach.',
    {'sym': {'A': -3, 'B': 2}, 'chronik': ['t_faehre_ab', 'Ich habe die Flüchtlinge am Fährhaus abgewiesen.'], 'dorf': {'stimmung': -2}})
Q.append(dict(id='t_faehre', titel='Die Fähre an der Grenze', schwierigkeit=3, kurz='Am Fährhaus warten Flüchtlinge aus der Ostmark auf die Überfahrt. Der Amtmann hat sie verboten – wegen Seuchen und Spionen. {A} will helfen. {B} hat Angst. Ein langer Weg am Fluss entlang.',
    rollen={'A': 'Wer helfen will', 'B': 'Wer sich fürchtet'}, start='auftrag', szenen=sz, zielort='faehrhaus'))

# ═══════════════════════════ Folgequests ═══════════════════════════

# ─────────────────────────── Der Silberpillen-Händler (nach „Die Kräuterfrau vom Erlenbruch“) ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Es sind ein paar Wochen vergangen seit dem Tod des Kindes von {A}. Jetzt bringt {B} eine Nachricht vom Kreuzweg-Markt: Meister Kranewitt ist zurück. Mit neuer Kutsche, neuen Döschen und einem neuen Freund – dem Marktvogt, der für jedes verkaufte Döschen einen Kupfer bekommt.',
    O('Gundel um Rat fragen', 'gundel', wenn={'chronik': 't_kraeuter_gut'}),
    O('{A} fragen, ob er mitkommt', 'a_frage'),
    O('Allein zum Kreuzweg gehen', 'reise'))
sz['gundel'] = S('ruine', 'Mutter Gundel hört zu und packt dann ein Säckchen. „Quecksilber erkennt man an den Zähnen. Wer es lange nimmt, dem wackeln sie, und das Zahnfleisch wird blau. Sieh dir seine Kunden an. Und sieh dir ihn an.“ Sie gibt dir das Säckchen. „Eibischwurz. Für die, die schon zu viel geschluckt haben.“',
    O('Zum Kreuzweg', 'reise', folgen=F('gundel_rat', weg=1)))
sz['a_frage'] = S('dorf', '{A} sieht dich lange an. Wenn er damals erfahren hat, dass die Pillen schuld sein könnten, dann ist das jetzt sein Kampf. Wenn nicht, dann ist es nur ein Händler. „Ich komme mit“, sagt er schließlich. „Ich will ihm ins Gesicht sehen.“',
    O('„Dann komm. Aber du lässt mich reden.“', 'reise', folgen=F('a_dabei')),
    O('„Besser nicht. Ich erzähl dir, was passiert ist.“', 'reise'))
sz['reise'] = R('wald', 'Der Weg zum Kreuzweg-Markt, über die Furt und durch den Erlenwald.', 30, 'markt', unterwegs='Du gehst zum Kreuzweg-Markt.')
sz['markt'] = S('stadt', 'Kranewitt steht auf einem Podest neben seiner Kutsche, ein Mann von vielleicht fünfzig, mit einem schönen Bart und einer Stimme wie Honig. „Silber, meine Freunde, das edelste aller Metalle, heilt das Blut von innen!“ Die Leute drängen sich. Neben dem Podest steht der Marktvogt und zählt mit.',
    P('Kranewitt genau ansehen', 'menschenkenntnis', 12,
      B('Wenn er lächelt, siehst du es: Sein Zahnfleisch ist bläulich, und ein Vorderzahn fehlt. Er nimmt seine eigenen Pillen. Er glaubt daran. Er ist kein Betrüger – er ist ein Narr, der andere vergiftet, weil er sich selbst vergiftet.', 'erkenntnis', F('glaubt', weg=1)),
      B('Ein Händler mit gutem Bart. Mehr siehst du nicht.', 'plan')),
    O('Mit dem Marktvogt reden', 'vogt'))
sz['erkenntnis'] = S('stadt', 'Das macht es nicht besser. Es macht es nur komplizierter. Einen Lügner kann man entlarven. Wie entlarvt man einen, der die Wahrheit zu sagen glaubt?',
    O('Weiter', 'plan'))
sz['vogt'] = S('stadt', 'Der Marktvogt kennt dich – wer im Tal kennt nicht jeden? „Kranewitt bringt Leute auf den Markt. Leute kaufen. Ich verdiene. Wo ist das Problem?“ – „Kinder sterben.“ – „Kinder sterben immer. An Fieber. Das kann mir keiner anhängen.“',
    P('„Und wenn der Amtmann aus Moosherz erfährt, dass du an Gift mitverdienst?“', 'einschuechtern', 14,
      B('Der Vogt wird blass. „Was willst du?“ – „Dass du dich raushältst.“ – „Gut. Ich halt mich raus. Aber ich hab nichts gesagt.“', 'plan', F('vogt_raus', weg=1)),
      B('„Der Amtmann bekommt auch seinen Teil.“ Er grinst. So ist das also.', 'plan', F('vogt_gegen'))),
    O('Weiter', 'plan'))
sz['plan'] = S('stadt', 'Kranewitt verkauft. Jedes Döschen, das heute über das Podest geht, ist ein Kind, das vielleicht nicht krank wird, weil es nie krank war – oder eines, das stirbt, weil es krank war.',
    O('Vor allen Leuten auf ihn zeigen: „Seht euch seine Zähne an!“', 'oeffentlich', wenn={'flag_eines': ['glaubt', 'gundel_rat']}),
    O('Unter vier Augen mit ihm reden', 'vieraugen'),
    O('Nachts seine Vorräte vernichten', 'nacht'),
    O('{A} reden lassen', 'a_redet', wenn={'flag': 'a_dabei'}))
sz['oeffentlich'] = S('stadt', '„Seht euch seine Zähne an! Er nimmt das Zeug selbst!“ Kranewitt lacht – und genau dabei sehen es alle: das blaue Zahnfleisch, die Lücke. Es wird still. Dann ruft eine Frau: „Mein Mann hat das auch! Seit dem Winter!“',
    O('Weiter', 'nach_oeffentlich', folgen=F(weg=1)))
sz['nach_oeffentlich'] = S('stadt', 'Die Menge dreht sich. Was eben noch Bewunderung war, wird Wut. Jemand wirft einen Kohlkopf. Jemand anders greift nach Kranewitts Bart.', gefahr=True, *[
    P('Die Leute bremsen – er soll reden, nicht bluten', 'beruhigen', 14,
      B('Du stellst dich vor das Podest. Kranewitt zittert hinter dir. „Erzähl ihnen, woher du das hast!“, rufst du. Und er erzählt, stockend: von seinem Sohn, der an Fieber starb, von einem Arzt im Süden, der ihm das Silber verkaufte. Er hat es geglaubt. Er glaubt es noch.', 'urteil', F('geredet', weg=1, gnade=1)),
      B('Sie zerren ihn vom Podest. Bis der Vogt mit seinen Knechten kommt, ist die Kutsche umgekippt und Kranewitt blutet.', 'urteil', F('pruegel', weg=-1))),
    O('Zusehen', 'urteil', ergebnis='Sie zerren ihn vom Podest. Die Kutsche kippt um, Döschen rollen in den Dreck. Kranewitt liegt am Boden und hält sich den Kopf.', folgen=F('pruegel', gnade=-1))])
sz['vieraugen'] = S('stadt', 'Abends, hinter der Kutsche. Kranewitt schenkt dir Wein ein. „Ich weiß, warum du kommst. Das Kind im Tal. Es tut mir leid. Aber das Silber war nicht schuld – das Fieber war zu stark.“',
    O('„Sieh dir deine Zähne an.“', 'vieraugen2', wenn={'flag_eines': ['glaubt', 'gundel_rat']}),
    P('„Hör auf zu verkaufen. Heute.“', 'ueberreden', 15,
      B('Kranewitt schweigt lange. „Und dann? Dann hab ich nichts. Dann war mein Sohn umsonst …“ Er bricht ab. „Ich verkaufe keine mehr an Kinder. Das versprech ich.“ Ein halber Sieg über einen halben Betrüger.', 'urteil', F('halb', weg=1)),
      B('„Du verstehst nichts von Heilkunst.“ Er schenkt sich nach.', 'urteil')))
sz['vieraugen2'] = S('stadt', 'Er tastet nach seinem Mund, ganz unwillkürlich. Dann sieht er dich an, und in seinem Gesicht zerfällt etwas, langsam, wie nasser Lehm. „Ich hab gedacht, das ist das Alter.“',
    O('„Es ist das Silber. Es hat deinen Sohn nicht gerettet, und es tötet dich.“', 'urteil', folgen=F('einsicht', weg=2, gnade=1)))
sz['nacht'] = MG('stadt', 'Nachts, am stillen Markt. Die Kutsche, eine Truhe voller Döschen, ein Hund, der neben dem Rad schläft.', 'schleichen', 2, 'An die Kutsche',
    B('Du kippst die Döschen in den Bach, eins nach dem anderen. Am Morgen schreit Kranewitt und der Vogt flucht. Aber Kranewitt wird neue machen. Und er weiß nicht, warum man ihm das angetan hat.', 'urteil', F('vernichtet')),
    B('Der Hund bellt. Kranewitt kommt mit einer Laterne heraus. „Wer da?“ Du rennst. Die Truhe bleibt, wo sie war.', 'urteil', F(weg=-1)))
sz['a_redet'] = S('stadt', '{A} steigt auf das Podest, und Kranewitt weicht zurück. „Ich hab meinem Sohn vier von deinen Pillen gegeben“, sagt {A}, ganz ruhig, laut genug für den ganzen Markt. „An zwei Tagen. Jetzt liegt er unter der Erde.“ Es gibt nichts, was man dagegen sagen kann. Kranewitt versucht es trotzdem nicht.',
    O('Weiter', 'urteil', folgen=F('a_gesprochen', weg=2)))
sz['urteil'] = S('stadt', 'Am Ende steht die Frage, was aus Kranewitt werden soll. Der Marktvogt sieht dich an, die Leute sehen dich an, Kranewitt sieht dich an.',
    O('„Er soll gehen. Ohne seine Döschen. Und nie wiederkommen.“', 'abrechnung', folgen=F(weg=1)),
    O('„Er bleibt und arbeitet bei Mutter Gundel, bis er weiß, was Heilkunde ist.“', 'abrechnung', wenn={'chronik': 't_kraeuter_gut', 'flag_eines': ['einsicht', 'geredet']}, folgen=F('lehrling', weg=2, gnade=1)),
    O('„Bringt ihn zum Amtmann nach Moosherz.“', 'abrechnung', ergebnis='Der Vogt verzieht das Gesicht. Er bringt Kranewitt weg – ob nach Moosherz oder nur bis zur nächsten Wegkreuzung, wirst du nie erfahren.', folgen=F('amtmann')),
    O('„Das ist nicht mehr meine Sache.“', 'abrechnung', folgen=F(weg=-1)))
sz['abrechnung'] = ABR('dorf', 'Du gehst heim. Der Kreuzweg-Markt ist an diesem Abend stiller als sonst.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=4, unten=1, weiter='Heimkehren')
sz['ende_gut'] = E('dorf', 'Kranewitt verkauft keine Silberpillen mehr. Man sagt, er wohne jetzt irgendwo im Erlenbruch und lerne bei einer alten Frau, wie man Weidenrinde kocht – ein Mann von fünfzig mit blauem Zahnfleisch, der jeden Morgen ein bisschen weniger glaubt. {A} hat ihn nicht verziehen. Aber er hat aufgehört, nachts den Holzlöffel seines Sohnes in der Hand zu drehen.',
    {'sym': {'A': 5, 'B': 3}, 'chronik': ['t_kranewitt_gut', 'Ich habe dafür gesorgt, dass Meister Kranewitt keine Silberpillen mehr verkauft – und dass er versteht, was er getan hat.'], 'dorf': {'stimmung': 3}})
sz['ende_mittel'] = E('dorf', 'Kranewitt ist weg vom Kreuzweg. Wohin, weiß keiner. Vielleicht verkauft er jetzt in Salzwacht, vielleicht nirgends mehr. Das Tal hat Ruhe vor ihm. Ob die Welt Ruhe vor ihm hat, ist eine Frage, die man im Tal nicht stellt.',
    {'sym': {'A': 3, 'B': 1}, 'chronik': ['t_kranewitt', 'Meister Kranewitt verkauft am Kreuzweg keine Silberpillen mehr.']})
sz['ende_schlecht'] = E('dorf', 'Kranewitt verkauft weiter. Nicht mehr am Kreuzweg, sondern in Furtenau, wo der Vogt einen besseren Preis macht. Und manchmal, am Kreuzweg, fragt jemand nach den Silberpillen, die so gut gegen Fieber helfen sollen. Man muss nur wissen, wo.',
    {'sym': {'A': -1, 'B': -1}, 'chronik': ['t_kranewitt_weiter', 'Ich konnte Meister Kranewitt nicht aufhalten. Er verkauft seine Silberpillen weiter.'], 'dorf': {'stimmung': -1}})
Q.append(dict(id='t_kranewitt', titel='Der Silberpillen-Händler', schwierigkeit=2, kurz='Meister Kranewitt ist zurück am Kreuzweg-Markt – mit neuen Silberpillen und dem Marktvogt als Freund. {A} hat nicht vergessen, was geschehen ist.',
    rollen={'A': 'Wer ein Kind verloren hat', 'B': 'Wer zu Gundel hält'}, start='auftrag', szenen=sz, zielort='kreuzweg',
    voraus={'chronik': ['t_kraeuter_gut', 't_kraeuter', 't_kraeuter_schlecht'], 'von': 't_kraeuter'}))

# ─────────────────────────── Die Rechnung des Königs (nach „Der Mann im Heu“) ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Feldwebel Rauhut ist zurück. Diesmal nicht mit vier Soldaten, sondern mit einem Hauptmann in einem guten Mantel, der sich die Stiefel abklopft, bevor er absteigt. Hauptmann von Eschen untersucht, wie es heißt, „Unregelmäßigkeiten“ bei der Landwehr. Er fragt nach einem Dorf in der Ostmark, das angezündet wurde. Und nach einem toten Feldwebel.',
    O('Weiter', 'frei_start', wenn={'chronik': 't_des_frei'}),
    O('Weiter', 'aus_start', wenn={'chronik': 't_des_aus'}))
sz['frei_start'] = S('dorf', 'Rauhut zeigt auf {A}s Scheune. „Da hat er gelegen, Herr Hauptmann. Ich weiß es.“ Von Eschen nickt höflich. Dann wendet er sich an dich. „Man sagt, du hast einem jungen Mann über den Fluss geholfen. Bevor du antwortest: Ich habe einen Brief von ihm. Aus Rabenfels.“ Er hält ihn hoch. „Er schreibt, er habe sich geweigert, ein Dorf anzuzünden, und der Feldwebel habe ihn deshalb angegriffen. Er nennt einen Zeugen. Dich.“',
    O('„Ja. Ich habe ihm geholfen.“', 'zeuge', folgen=F('zugegeben', weg=1)),
    P('„Ich weiß nicht, wovon Ihr redet.“', 'ueberreden', 15,
      B('Von Eschen lächelt dünn. „Natürlich nicht.“ Er glaubt dir nicht, aber er lässt es dabei.', 'zeuge', F('geleugnet')),
      B('„Lügen ist hier nicht klug.“ Rauhut grinst.', 'zeuge', F('geleugnet', weg=-1))))
sz['aus_start'] = S('dorf', 'Mit dem Hauptmann ist eine junge Frau gekommen, mit verweinten Augen und Henriks schmalem Gesicht. Ada, seine Schwester. „Sie haben ihn gehängt“, sagt sie zu dir, ohne Vorwurf, fast sachlich. „Man sagt, du hast ihn ausgeliefert. Ich will nur wissen: War er ein Mörder?“',
    O('„Er hat gesagt, er wollte kein Dorf anzünden. Ich weiß nicht, ob es stimmt.“', 'zeuge', folgen=F('ehrlich', weg=1)),
    O('„Er war ein Deserteur. Das Gesetz hat entschieden.“', 'zeuge', folgen=F(gnade=-1)),
    O('„Ich habe einen Fehler gemacht.“', 'zeuge', folgen=F('reue', weg=1, gnade=1)))
sz['zeuge'] = S('dorf', 'Von Eschen setzt sich ins Wirtshaus, bestellt Wein, legt Papier zurecht. „Ich werde ehrlich sein: In Moosherz gibt es Leute, die wollen, dass diese Sache verschwindet. Ein angezündetes Dorf in der Ostmark, mitten in Friedensgesprächen – das wäre peinlich. Und es gibt Leute, die wollen, dass die Wahrheit herauskommt. Ich weiß noch nicht, zu welchen ich gehöre.“ Er sieht Rauhut an, der an der Tür lehnt. „Feldwebel, warte draußen.“',
    O('„Rauhut war dabei, als das Dorf brennen sollte?“', 'rauhut_frage'),
    O('„Was wollt Ihr von mir, Hauptmann?“', 'was_will'))
sz['rauhut_frage'] = S('dorf', 'Von Eschen dreht den Becher in der Hand. „Rauhut war der zweite Mann nach dem toten Feldwebel. Wenn das Dorf auf Befehl angezündet werden sollte, hat Rauhut den Befehl weitergegeben. Wenn nicht, hat Henrik gelogen.“',
    O('Weiter', 'was_will', folgen=F('rauhut_dabei')))
sz['was_will'] = S('dorf', '„Eine Aussage. Unter Eid, vor mir. Was hat Henrik dir erzählt, wie war er, als er kam, wo war die Wunde? Eine Aussage kann einen Mann reinwaschen. Oder einen anderen an den Galgen bringen.“',
    O('Die Wahrheit sagen, so genau du kannst', 'aussage_wahr', folgen=F(weg=1)),
    O('Die Wunde beschreiben – ein Schwertschnitt, von vorn', 'aussage_wunde', wenn={'nicht_chronik': 't_des_aus'}),
    O('„Vorher will ich mit Rauhut reden.“', 'rauhut_reden'),
    O('„Ich sage nichts. Das ist eine Sache zwischen Soldaten.“', 'schweigen', folgen=F(weg=-1)))
sz['aussage_wunde'] = S('dorf', 'Von Eschen schreibt. „Ein Schnitt von vorn. Man verteidigt sich, wenn man von vorn verletzt wird. Wer flieht, wird von hinten getroffen.“ Er legt die Feder weg. „Das passt zu seinem Brief.“',
    O('Weiter', 'rauhut_reden', folgen=F('wunde_aussage', weg=1)))
sz['aussage_wahr'] = S('dorf', 'Du erzählst, was du weißt. Es ist nicht viel, aber es ist ehrlich. Von Eschen schreibt mit, ohne aufzusehen.',
    O('Weiter', 'rauhut_reden'))
sz['rauhut_reden'] = S('dorf', 'Rauhut steht draußen und kaut auf einem Halm. „Du willst wissen, ob es den Befehl gab.“ Er spuckt. „Es gab ihn. Vom Hauptmann damals, nicht von diesem hier. Ein Dorf anzünden, damit die Ostmärker sehen, dass wir es ernst meinen. Ich hab ihn weitergegeben. Was hätt ich tun sollen? Mich weigern wie der Junge?“ Er sieht dich an. „Wenn du das dem Hauptmann sagst, häng ich. Wenn nicht, hängt die Sache an einem Toten. Der Tote ist es gewohnt.“',
    P('„Sag es selbst. Dann bist du der, der es zugegeben hat, nicht der, der überführt wurde.“', 'ueberreden', 15,
      B('Rauhut sieht lange auf den Halm in seiner Hand. Dann wirft er ihn weg und geht hinein. Du hörst durch die Tür, wie er redet, stockend. Danach ist es sehr still.', 'abrechnung', F('rauhut_gesteht', weg=2, gnade=1)),
      B('„Ich bin nicht der Junge.“ Er geht zu seinem Pferd.', 'entscheiden')),
    O('Dem Hauptmann sagen, was Rauhut dir gesagt hat', 'entscheiden_sagen'),
    O('Schweigen über Rauhut', 'entscheiden_schweigen'))
sz['entscheiden'] = S('dorf', 'Du gehst zurück ins Wirtshaus. Von Eschen wartet.',
    O('Dem Hauptmann sagen, was Rauhut dir gesagt hat', 'entscheiden_sagen'),
    O('Schweigen über Rauhut', 'entscheiden_schweigen'))
sz['entscheiden_sagen'] = S('dorf', 'Von Eschen schreibt, langsam, jedes Wort. Dann ruft er Rauhut herein. Rauhut leugnet nicht. „Befehl ist Befehl“, sagt er nur. Von Eschen nickt. „Das wird das Gericht entscheiden.“ Sie reiten zusammen ab, Rauhut ohne Schwert.',
    O('Weiter', 'abrechnung', folgen=F('rauhut_verraten', weg=1)))
sz['entscheiden_schweigen'] = S('dorf', 'Von Eschen merkt, dass du etwas verschweigst. Er sagt nichts dazu. „Gut. Dann bleibt es, wie es ist: ein toter Feldwebel, ein gehängter oder geflohener Junge, ein Dorf, das niemand angezündet hat, weil es niemand angezündet hat.“',
    O('Weiter', 'abrechnung', folgen=F('geschwiegen')))
sz['schweigen'] = S('dorf', 'Von Eschen nickt, als hätte er das schon oft gehört. „Wie du willst.“ Er reitet am nächsten Morgen ab. Rauhut winkt dir vom Sattel aus zu, freundlich.',
    O('Weiter', 'abrechnung', folgen=F('geschwiegen')))
sz['abrechnung'] = S('dorf', 'Wochen später kommt ein Bote aus Moosherz.',
    O('Sehen, was daraus wird', 'ende_gut', wenn={'punkte_min': {'weg': 3}}),
    O('Sehen, was daraus wird', 'ende_mittel', wenn={'punkte_min': {'weg': 1}, 'punkte_max': {'weg': 2}}),
    O('Sehen, was daraus wird', 'ende_schlecht', wenn={'punkte_max': {'weg': 0}}))
sz['ende_gut'] = E('dorf', 'Das Gericht in Moosherz hat entschieden: Der Befehl, das Dorf in der Ostmark anzuzünden, war gegen das Kriegsrecht des Königs. Henrik ist kein Mörder, sondern hat sich gegen einen ungesetzlichen Befehl gewehrt. Wenn er lebt, darf er heimkehren. Wenn nicht, bekommt seine Schwester einen Brief mit Siegel. Rauhut wird degradiert, nicht gehängt. Von Eschen schreibt dir eine Zeile: „Nicht jeder hätte geredet.“',
    {'sym': {'A': 4, 'B': 2}, 'chronik': ['t_rauhut_gut', 'Meine Aussage half, dass das Gericht in Moosherz den Befehl zum Dorfbrand verurteilte und Henrik vom Mordvorwurf freisprach.'], 'dorf': {'stimmung': 3}})
sz['ende_mittel'] = E('dorf', 'Das Gericht hat nichts entschieden – es hat die Sache vertagt, wie Gerichte es tun, wenn ein Urteil jemanden Wichtigen stören könnte. Rauhut dient weiter. Henriks Name ist weder rein noch schmutzig. Von Eschen hat dir einen Becher Wein bezahlt. Das ist auch eine Art Urteil.',
    {'sym': {'A': 2}, 'chronik': ['t_rauhut', 'Ich habe vor Hauptmann von Eschen ausgesagt. Das Gericht in Moosherz hat die Sache vertagt.']})
sz['ende_schlecht'] = E('dorf', 'In Moosherz hat man die Sache zu den Akten gelegt. Ein toter Feldwebel, ein Deserteur, ein Dorf in der Ostmark, das angeblich nie brennen sollte. Rauhut ist jetzt Hauptfeldwebel. Wenn er durchs Dorf reitet, grüßt er dich, und du grüßt zurück, weil man das so macht.',
    {'sym': {'A': -1}, 'chronik': ['t_rauhut_akten', 'Die Sache mit Henrik und dem Dorfbrand wurde in Moosherz zu den Akten gelegt. Rauhut wurde befördert.']})
Q.append(dict(id='t_rauhut', titel='Die Rechnung des Königs', schwierigkeit=2, kurz='Feldwebel Rauhut ist zurück – diesmal mit einem Hauptmann, der Fragen stellt. Über ein Dorf in der Ostmark, das brennen sollte, und über den jungen Mann aus dem Heu von {A}.',
    rollen={'A': 'Wem die Scheune gehört', 'B': 'Wer gern redet'}, start='auftrag', szenen=sz,
    voraus={'chronik': ['t_des_frei', 't_des_aus'], 'von': 't_deserteur'}))

# ─────────────────────────── Das Grubenbuch (nach „Was unter Erzklamm liegt“) ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Ein Brief aus Erzklamm, in Martas krakeliger Schrift: „Die Witwen haben Klage erhoben, beim königlichen Amtmann in Moosherz. Stahlmann sagt, der Berg sei eingestürzt, weil Gott es so wollte – und weil die Hauer schlecht gearbeitet hätten. Er hat Geld, und der Amtmann mag Geld. Wir brauchen jemanden, der aussagt. Jemanden, der dabei war. Komm nach Moosherz.“ {A} liest mit und sagt nur: „Gott. Natürlich.“',
    O('Nach Moosherz aufbrechen', 'reise'),
    O('Die Seite aus dem Grubenbuch mitnehmen', 'reise', wenn={'wissen': 'grubenbuch'}, folgen=F('seite')))
sz['reise'] = R('stadt', 'Moosherz ist weit – die große Stadt des Königreichs, mit Mauern, Türmen und mehr Menschen, als dein Dorf in einem Jahrhundert sieht.', 240, 'stadt',
    unterwegs='Du reist nach Moosherz.', begegnung=['b_bote'], chance=0.6)
sz['b_bote'] = S('wald', 'Ein Mann holt dich auf dem Weg ein, freundlich, gut gekleidet. „Du gehst zum Prozess? Herr Stahlmann lässt grüßen. Er sagt, dein Dorf liefert doch Holz für Erzklamm? Es wäre schade, wenn er sich einen anderen Lieferanten suchen müsste.“ Er lächelt. „Oder wenn ein ehrlicher Zeuge sich irrt, und dafür einen Beutel Silber findet.“',
    O('„Sag Stahlmann, er soll sein Silber für die Witwen sparen.“', 'stadt', folgen=F('bestechung_ab', weg=1)),
    O('Den Beutel nehmen und schweigen', 'stadt', folgen=F('bestochen', dorf={'waren': 8})),
    O('Nichts sagen und weitergehen', 'stadt'))
sz['stadt'] = S('stadt', 'In Moosherz findest du Marta in einer billigen Herberge, mit drei Witwen aus Erzklamm. „Der Prozess ist morgen“, sagt sie. „Stahlmann hat einen Advokaten aus Salzwacht. Wir haben – dich.“',
    O('„Was weiß der Amtmann?“', 'amtmann'),
    O('Die Witwen anhören', 'witwen'))
sz['witwen'] = S('stadt', 'Die älteste der Witwen, Grete, redet für alle. „Wir wollen nicht, dass er hängt. Wir wollen, dass er zahlt. Unsere Kinder müssen essen. Wenn er hängt, macht die Grube zu, und dann hungern alle in Erzklamm.“ Die Jüngste schüttelt den Kopf. „Ich will, dass er hängt.“',
    O('Weiter', 'amtmann', folgen=F('witwen_gehoert')))
sz['amtmann'] = S('stadt', 'Marta senkt die Stimme. „Der Amtmann heißt von Gall. Er nimmt Geschenke, aber er hat Angst vor dem König. Wenn der Prozess öffentlich ist und alle zusehen, wagt er nicht, Stahlmann einfach laufen zu lassen. Wenn es hinter verschlossenen Türen geht …“',
    O('Dafür sorgen, dass der Prozess öffentlich wird', 'oeffentlich'),
    O('Den Amtmann vorher aufsuchen', 'gall'))
sz['oeffentlich'] = S('stadt', 'Du gehst über den Markt, durch die Wirtshäuser, zu den Zünften. Bergleute, Handwerker, Händler – alle haben Söhne, Brüder, Väter, die irgendwo unter einer Decke arbeiten, die ein anderer bezahlt.',
    P('Die Leute zum Prozess holen', 'ueberreden', 13,
      B('Am nächsten Morgen ist der Gerichtssaal voll. Und draußen stehen noch mehr. Von Gall schwitzt schon, bevor er sitzt.', 'prozess', F('voll', weg=1)),
      B('Ein paar versprechen zu kommen. Wenige kommen.', 'prozess')))
sz['gall'] = S('stadt', 'Amtmann von Gall empfängt dich in einem Zimmer voller Akten. Er ist höflich, müde, und er riecht nach teurem Wein. „Ein Zeuge? Gut, gut. Wissen Sie, das Grubenrecht ist kompliziert. Und Herr Stahlmann liefert Silber an die königliche Münze. Wenn die Grube schließt …“ Er lässt den Satz hängen.',
    P('„Und wenn der König erfährt, dass Ihr an einem Unglück mitverdient, bei dem sieben Mann verschüttet wurden?“', 'einschuechtern', 15,
      B('Von Gall wird sehr still. „Ich verstehe“, sagt er schließlich. Er versteht, dass er jetzt mehr Angst vor dir haben muss als Lust auf Stahlmanns Geld.', 'prozess', F('gall_angst', weg=1)),
      B('„Drohungen in meinem Amtszimmer? Wachen!“ Du wirst hinausgeführt. Morgen wird er dich nicht gern anhören.', 'prozess', F('gall_feind', weg=-1))),
    O('Ihm einen Vergleich vorschlagen: Stahlmann zahlt, die Grube bleibt offen', 'vergleich_gall'))
sz['vergleich_gall'] = S('stadt', 'Von Gall sieht auf, interessiert. „Ein Vergleich. Niemand hängt, die Münze bekommt ihr Silber, die Witwen ihr Brot.“ Er lächelt. „Sie sind klüger, als Sie aussehen.“ Es ist ein Kompliment, und es fühlt sich an wie Schmutz an den Händen.',
    O('Weiter', 'prozess', folgen=F('vergleich', weg=1)))
sz['prozess'] = S('stadt', 'Der Gerichtssaal. Stahlmann sitzt neben einem schlanken Advokaten mit Silberringen. Marta, die Witwen, du. Von Gall ruft dich auf. „Was hast du in Erzklamm gesehen?“',
    O('Die Seite aus dem Grubenbuch vorlegen', 'seite_vor', wenn={'flag': 'seite'}),
    O('Von den dünnen Stempeln berichten', 'stempel_vor'),
    O('Kuno den Fuhrmann als Zeugen nennen – die abbestellte Holzlieferung', 'kuno_vor', wenn={'chronik': 't_mine_gut'}),
    O('Etwas Vages sagen', 'vage', folgen=F(weg=-1)),
    O('Sagen, was man dir für dein Schweigen bezahlt hat', 'bestechung_vor', wenn={'flag': 'bestochen'}))
sz['seite_vor'] = S('stadt', 'Du legst die Seite auf den Tisch. Der Advokat steht auf: „Woher stammt diese Seite? Herausgerissen? Gestohlen? Das ist kein Beweis, das ist Diebstahl!“ Von Gall sieht die Seite an, dann Stahlmann, dann die Menge.',
    P('„Lest sie vor, Herr Amtmann. Dann entscheiden die Leute, was hier gestohlen wurde.“', 'ueberreden', 13,
      B('Von Gall liest vor. Bei „vierzig Stempel aus dem Silberstollen in den Neuen Schlag versetzt“ wird es im Saal laut. Stahlmanns Advokat setzt sich.', 'urteil', F('beweis', weg=2)),
      B('Der Advokat lässt die Seite als gestohlenes Gut beschlagnahmen. Sie wird nicht vorgelesen. Aber jeder hat sie gesehen.', 'urteil', F(weg=1))))
sz['stempel_vor'] = S('stadt', 'Du beschreibst die Stempel, dünn, weit auseinander, die Kerben. Der Advokat lächelt. „Ein Bauer aus dem Tal, der Grubenholz beurteilt? Wie viele Jahre warst du Steiger?“ Gelächter von Stahlmanns Seite.',
    P('Nicht wanken', 'menschenkenntnis', 13, B('„Lange genug, um zu sehen, dass da unten sieben Mann lagen und dein Herr am Fenster stand und rechnete.“ Das Lachen hört auf.', 'urteil', F(weg=1)),
      B('Du verhaspelst dich. Der Advokat nickt zufrieden.', 'urteil')))
sz['kuno_vor'] = S('stadt', 'Kuno der Fuhrmann tritt vor, die Mütze in der Hand, und legt einen zerknitterten Zettel auf den Tisch: die Abbestellung der Holzlieferung, mit Stahlmanns Siegel. „Drei Wochen vor dem Unglück. Zu teuer, hat er gesagt.“',
    O('Weiter', 'urteil', folgen=F('beweis', weg=2)))
sz['vage'] = S('stadt', 'Du sagst, was du gesehen hast, aber ohne Namen, ohne Zahlen. Der Advokat muss nicht einmal aufstehen.',
    O('Weiter', 'urteil'))
sz['bestechung_vor'] = S('stadt', 'Du legst den Beutel auf den Tisch. „Das hat mir Herr Stahlmann auf dem Weg hierher geschickt. Damit ich mich irre.“ Stahlmann springt auf, der Advokat zieht ihn zurück. Es ist sehr still im Saal.',
    O('Weiter', 'urteil', folgen=F('beweis', weg=2, gnade=-1)))
sz['urteil'] = S('stadt', 'Von Gall zieht sich zurück. Als er wiederkommt, sieht er dich an, nicht Stahlmann. Als wolle er wissen, wie viel Mut er sich heute leisten kann.',
    O('Weiter', 'abrechnung'))
sz['abrechnung'] = S('stadt', 'Das Urteil.',
    O('Hören', 'ende_gut', wenn={'punkte_min': {'weg': 4}}),
    O('Hören', 'ende_vergleich', wenn={'flag': 'vergleich', 'punkte_max': {'weg': 3}}),
    O('Hören', 'ende_mittel', wenn={'nicht_flag': 'vergleich', 'punkte_min': {'weg': 2}, 'punkte_max': {'weg': 3}}),
    O('Hören', 'ende_schlecht', wenn={'nicht_flag': 'vergleich', 'punkte_max': {'weg': 1}}))
sz['ende_gut'] = E('dorf', 'Stahlmann wird schuldig gesprochen: Er hat das Leben seiner Bergleute aus Geiz aufs Spiel gesetzt. Er hängt nicht – die Grube geht an die Krone, und Marta wird Grubenvogt, mit eigenem Siegel. Die Witwen bekommen zehn Jahre Lohn. Die Jüngste sagt, das sei zu wenig. Vielleicht hat sie recht. Aber in Erzklamm stehen jetzt Stempel, dick wie Oberschenkel.',
    {'sym': {'A': 5, 'B': 3}, 'chronik': ['t_grubenbuch_gut', 'Vor dem Amtmann in Moosherz habe ich gegen Grubenherr Stahlmann ausgesagt. Er wurde verurteilt, die Grube ging an die Krone.'], 'dorf': {'stimmung': 4},
     'beute': {'stufe': 3, 'chance': 0.6, 'text': 'Marta schickt dir aus Erzklamm ein Geschenk – mit eigenem Siegel.'}})
sz['ende_vergleich'] = E('dorf', 'Ein Vergleich, wie von Gall ihn mag: Stahlmann zahlt den Witwen fünf Jahre Lohn und baut die Grube neu aus, mit Holz, das Marta aussucht. Er bleibt Grubenherr. Niemand hängt, niemand wird verurteilt, alle haben etwas bekommen. Die jüngste Witwe spuckt vor dem Gerichtsgebäude aus. Die älteste kauft ihren Kindern Schuhe.',
    {'sym': {'A': 3, 'B': 1}, 'chronik': ['t_grubenbuch_vergleich', 'Im Prozess gegen Stahlmann kam es zum Vergleich: Er zahlt den Witwen und baut die Grube sicher aus.'], 'dorf': {'stimmung': 1}})
sz['ende_mittel'] = E('dorf', 'Stahlmann wird zu einer Buße verurteilt – hoch genug, um wehzutun, nicht hoch genug, um etwas zu ändern. Die Witwen bekommen einen Teil davon. Der Rest geht an die Krone. In Erzklamm wird weiter gegraben, von denselben Leuten, unter demselben Herrn, der jetzt nur etwas vorsichtiger lächelt.',
    {'sym': {'A': 2}, 'chronik': ['t_grubenbuch', 'Im Prozess gegen Grubenherr Stahlmann wurde er zu einer Buße verurteilt.']})
sz['ende_schlecht'] = E('dorf', 'Von Gall entscheidet: Der Berg ist eingestürzt, wie Berge einstürzen. Schuld hat niemand. Stahlmann verlässt das Gericht mit seinem Advokaten, und auf der Treppe sieht er dich an, mit einem Blick, der sagt, dass er dein Gesicht nicht vergessen wird. Im nächsten Herbst kauft Erzklamm sein Holz in Furtenau.',
    {'sym': {'A': -1, 'B': -1}, 'chronik': ['t_grubenbuch_frei', 'Grubenherr Stahlmann wurde in Moosherz freigesprochen.'], 'dorf': {'waren': -6, 'stimmung': -2}})
Q.append(dict(id='t_grubenbuch', titel='Das Grubenbuch', schwierigkeit=3, kurz='Die Witwen von Erzklamm haben gegen Grubenherr Stahlmann Klage erhoben. Marta bittet dich, in Moosherz auszusagen. Stahlmann hat Geld, einen Advokaten – und Freunde. Eine weite Reise.',
    rollen={'A': 'Wer früher im Berg gearbeitet hat', 'B': 'Wer dir den Rücken freihält'}, start='auftrag', szenen=sz, zielort='moosherz',
    voraus={'chronik': ['t_mine_gut', 't_mine', 't_mine_schlecht'], 'von': 't_mine'}))

# ─────────────────────────── Die vom anderen Ufer (nach „Die Fähre an der Grenze“) ───────────────────────────
sz = {}
sz['auftrag'] = S('dorf', 'Die Leute aus der Ostmark sind jetzt seit einiger Zeit im Dorf. Die alte Weberin hat drei Lehrlinge, Bertram hilft auf den Feldern. Und heute Morgen fehlt {A} ein Schaf. {B} steht auf dem Platz und sagt laut, was viele leise denken: „Seit die Fremden da sind, verschwinden Sachen.“ Vor der Scheune, in der die Ostmärker wohnen, sammeln sich Leute.',
    O('Zur Scheune gehen', 'scheune'),
    O('Erst das Schaf suchen', 'suchen'))
sz['suchen'] = MG('wald', 'Hufspuren, Wolle an einem Dornbusch, ein Graben am Waldrand.', 'spuren', 2, 'Der Spur des Schafs folgen',
    B('Im Graben, mit gebrochenem Bein, liegt das Schaf. Lebendig. Niemand hat es gestohlen – es ist durch die Lücke im Zaun gekrochen, die {A} seit dem Frühjahr flicken wollte.', 'schaf_da', F('schaf', weg=2)),
    B('Die Spur verliert sich im Wald. Kein Schaf.', 'scheune'),
    spieltext='Merk dir die Spuren in der richtigen Reihenfolge.')
sz['schaf_da'] = S('wald', 'Du trägst das Schaf zurück, über der Schulter, und es meckert empört bei jedem Schritt.', O('Zurück zum Platz', 'platz_schaf'))
sz['platz_schaf'] = S('dorf', 'Als du mit dem Schaf auf den Platz kommst, wird es still. {B} sieht das gebrochene Bein, den Graben-Schlamm im Fell. Er sagt nichts. Es ist nicht leicht für einen Mann wie {B}, nichts zu sagen.',
    O('„Die Lücke im Zaun, {A}. Seit dem Frühjahr.“', 'weiter_gut', folgen=F(weg=1)),
    O('Nichts sagen und das Schaf {A} geben', 'weiter_gut'))
sz['scheune'] = S('dorf', 'Vor der Scheune stehen zehn Leute aus dem Dorf, {B} vorne. In der Tür steht Bertram, die Arme vor der Brust. Hinter ihm die Weberin, Kinder. „Wir haben kein Schaf“, sagt Bertram. „Durchsucht die Scheune, wenn ihr wollt.“',
    O('„Lass sie suchen, Bertram. Dann ist es vorbei.“', 'durchsuchen'),
    P('Die Leute beruhigen', 'beruhigen', 13,
      B('„Ein Schaf ist ein Schaf. Wenn es gestohlen ist, finden wir den Dieb. Wenn es weggelaufen ist, finden wir das Schaf. Aber keiner geht in diese Scheune, als wären da Verbrecher drin.“ Ein paar nicken und gehen.', 'weiter', F(weg=1)),
      B('„Du hast sie hergebracht. Natürlich hältst du zu denen.“', 'durchsuchen', F(weg=-1))),
    O('{B} zur Seite nehmen', 'b_reden'))
sz['durchsuchen'] = S('dorf', 'Sie durchsuchen die Scheune. Sie finden kein Schaf. Sie finden Stroh, Decken, eine Webstuhlspule, einen Holzkopf von einer Puppe. Als sie wieder herauskommen, sieht keiner Bertram an.',
    O('Weiter', 'weiter', folgen=F('durchsucht')))
sz['b_reden'] = S('dorf', '{B} lässt sich zur Seite ziehen. „Es geht nicht um das Schaf. Es geht darum, dass das Brot knapp wird, und die essen mit. Und dass die Weberin Geld nimmt, das früher bei uns geblieben ist. Und dass meine Tochter mit einem von denen am Bach sitzt.“',
    O('„Das Brot ist knapp, weil die Ernte schlecht war. Nicht wegen ihnen.“', 'weiter'),
    O('„Und wenn deine Tochter den Jungen mag?“', 'b_tochter'),
    O('„Was müsste passieren, damit du sie akzeptierst?“', 'b_bedingung', folgen=F(weg=1)))
sz['b_tochter'] = S('dorf', '{B} sieht dich an, und für einen Augenblick ist er kein Hetzer, sondern nur ein Vater. „Dann mag sie ihn eben. Aber dann wohnt sie in einer Scheune.“',
    O('Weiter', 'weiter', folgen=F('tochter')))
sz['b_bedingung'] = S('dorf', '{B} denkt nach, wirklich. „Arbeit. Nicht Almosen. Eigene Hütten, nicht unsere Scheune. Und einer von ihnen im Dorfrat, damit man weiß, wer für sie redet.“ Er schnaubt. „Und kein Ostmärker Wort auf dem Dorfplatz.“',
    O('Weiter', 'weiter', folgen=F('b_bedingungen')))
sz['weiter_gut'] = S('dorf', 'Die Sache mit dem Schaf ist vorbei. Aber das, was darunter liegt, nicht.',
    O('Weiter', 'weiter'))
sz['weiter'] = S('dorf', 'Abends sitzt du mit Bertram am Feuer. „Wir sind dankbar“, sagt er. „Aber Dankbarkeit macht einen klein. Wir wollen nicht ewig die sein, die man gerettet hat. Wir wollen Land. Am Hang hinter dem Erlenwald liegt Brachland, keiner nutzt es. Wir würden es roden. In fünf Jahren wäre es Acker.“',
    O('„Ich rede mit dem Dorfrat.“', 'rat'),
    O('„Das Brachland gehört allen. Das wird schwer.“', 'rat'),
    O('„Ihr solltet weiterziehen, nach Süden. Es wird hier nicht leichter.“', 'weiterziehen', folgen=F(gnade=-1)))
sz['rat'] = S('dorf', 'Der Dorfrat tagt im Langhaus. {B} sitzt da, {A} auch. Bertram wartet draußen, weil Fremde im Rat nicht sitzen dürfen.',
    O('Bertram hereinholen, gegen den Brauch', 'rat_bertram'),
    O('Den Vorschlag selbst vortragen', 'rat_vortrag'),
    O('Die Bedingungen von {B} vorschlagen: Arbeit, eigene Hütten, ein Sitz im Rat', 'rat_bedingungen', wenn={'flag': 'b_bedingungen'}))
sz['rat_bertram'] = S('dorf', 'Ein paar murren. Aber Bertram redet gut, ruhig, ohne zu betteln. Er erzählt von dem Dorf, das sie verloren haben, nicht um Mitleid zu wecken, sondern damit man weiß, dass sie wissen, was Land wert ist.',
    P('Den Rat überzeugen', 'ueberreden', 14, B('Am Ende stimmt der Rat zu: Das Brachland am Hang, fünf Jahre steuerfrei, dann wie alle. Knapp, aber es reicht.', 'abrechnung', F('land', weg=2)),
      B('Der Rat vertagt. „Nächstes Jahr.“ Bertram nickt, als hätte er nichts anderes erwartet.', 'abrechnung')))
sz['rat_vortrag'] = S('dorf', 'Du trägst vor.',
    P('Den Rat überzeugen', 'ueberreden', 15, B('Mit knapper Mehrheit: Das Brachland am Hang soll ihnen gehören.', 'abrechnung', F('land', weg=1)),
      B('Die Mehrheit ist dagegen. „Erst sollen sie zeigen, dass sie bleiben.“', 'abrechnung')))
sz['rat_bedingungen'] = S('dorf', 'Als du die Bedingungen vorschlägst, die {B} genannt hat, sieht {B} dich an. Er kann jetzt schlecht dagegen stimmen. Er tut es nicht. Bertram bekommt einen Sitz im Rat. Am Ende stimmt sogar {B} zu – knurrend.',
    O('Weiter', 'abrechnung', folgen=F('land', 'b_dafuer', weg=2)))
sz['weiterziehen'] = S('dorf', 'Bertram sieht dich lange an. Dann nickt er. „Im Frühjahr.“ Im Frühjahr ziehen die meisten weiter. Die Weberin bleibt, weil sie zu alt ist, und weil ihre Lehrlinge aus dem Dorf sind.',
    O('Weiter', 'abrechnung', folgen=F('weg_gezogen')))
sz['abrechnung'] = ABR('dorf', 'Ein Jahr später.', 'ende_gut', 'ende_mittel', 'ende_schlecht', oben=3, unten=1)
sz['ende_gut'] = E('dorf', 'Am Hang hinter dem Erlenwald stehen drei neue Hütten, und das Brachland ist zur Hälfte gerodet. Bertram sitzt im Dorfrat und streitet mit {B} über Wegerechte, wie es sich gehört. Die Tochter von {B} heiratet im Herbst einen Jungen, der mit einem anderen Klang spricht. Auf der Hochzeit spielt Liesel aus dem Wirtshaus ein Lied aus der Ostmark, das sie von der Weberin gelernt hat.',
    {'sym': {'A': 4, 'B': 3}, 'chronik': ['t_ufer_gut', 'Die Flüchtlinge aus der Ostmark haben bei uns Land bekommen und gehören jetzt zum Dorf.'], 'dorf': {'stimmung': 5, 'nahrung': 6, 'waren': 4}})
sz['ende_mittel'] = E('dorf', 'Die Ostmärker sind noch da, aber sie wohnen noch immer in der Scheune. Man grüßt sich, man arbeitet zusammen, man heiratet nicht. Es ist kein schlechter Frieden. Es ist nur noch kein Zuhause.',
    {'sym': {'A': 2, 'B': 1}, 'chronik': ['t_ufer', 'Die Flüchtlinge aus der Ostmark leben noch bei uns, aber sie sind noch nicht angekommen.']})
sz['ende_schlecht'] = E('dorf', 'Im Frühjahr sind die meisten fort. Die Scheune steht leer, nur die Puppe mit dem Holzkopf liegt noch im Stroh. {B} sagt, es sei besser so. Die Weberin sitzt allein an ihrem Webstuhl und webt Muster, die keiner im Tal kennt.',
    {'sym': {'A': -1, 'B': 1}, 'chronik': ['t_ufer_fort', 'Die meisten Flüchtlinge aus der Ostmark haben unser Dorf wieder verlassen.'], 'dorf': {'stimmung': -2}})
Q.append(dict(id='t_ufer', titel='Die vom anderen Ufer', schwierigkeit=2, kurz='Die Flüchtlinge aus der Ostmark leben jetzt im Dorf. Als {A} ein Schaf fehlt, sagt {B} laut, was viele leise denken. Vor der Scheune der Fremden sammeln sich Leute.',
    rollen={'A': 'Wem ein Schaf fehlt', 'B': 'Wer den Fremden misstraut'}, start='auftrag', szenen=sz,
    voraus={'chronik': ['t_faehre_dorf'], 'von': 't_faehre'}))
