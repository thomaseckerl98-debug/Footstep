-- Der Osten: neue Orte, Falbenbund und Deichbund
insert into public.welt_reiche (id, name, kurz, herrscher, farbe, wappen, herkunft) values
('falbenbund', 'Falbenbund der Weite', 'Falbenbund', 'Hedda Langzügel', '#c9903f', 'Laufendes Pferd auf Sandgelb', 'alt'),
('deichbund', 'Deichbund am Morgensee', 'Deichbund', 'Deichgräfin Imke Bohlen', '#4a6fb0', 'Weißer Kiebitz auf drei Wellen', 'alt')
on conflict (id) do nothing;
insert into public.herrscher_personas (name, ehrgeiz, ehre, gier, vorsicht, misstrauen, wesen) values
('Hedda Langzügel', 0.65, 0.8, 0.3, 0.3, 0.4, 'Laut, großzügig und schnell beleidigt. Sie achtet, wer sie beim Reiten schlägt, und verachtet, wer sich hinter Mauern versteckt.'),
('Deichgräfin Imke Bohlen', 0.35, 0.7, 0.45, 0.85, 0.5, 'Redet wenig und rechnet viel. Wer einmal mit ihr am Deich gestanden hat, den vergisst sie nicht.')
on conflict (name) do nothing;
insert into public.welt_orte (id, name, art, reich, x, y, stil, spezial, haeuser, mauer, tuerme, einwohner, wohlstand, wesen, landschaft, text, existenz) values
('falbenstatt', 'Falbenstatt', 'stadt', 'falbenbund', 4790, 905, 'stroh', array['pferde','markt','weide']::text[], 46, 0, 2, 880, 58, 'stolz', 'heide', 'Eine Stadt ohne Mauer, mitten im Gras. Die Gassen sind so breit, dass zwei Herden aneinander vorbeikommen, und vor jeder Tür steht ein Trog.', 'Hier werden die Falben verkauft, die schnellsten Pferde weit und breit.'),
('striegelhof', 'Striegelhof', 'dorf', 'falbenbund', 4360, 860, 'stroh', array['pferde','weide']::text[], 10, 0, 0, 74, 52, 'fleissig', 'heide', 'Lange Ställe, kurze Häuser. Wer hier zu Besuch kommt, dessen Pferd wird zuerst versorgt.', 'Zieht die Arbeitspferde für den halben Osten.'),
('sattelgrund', 'Sattelgrund', 'dorf', 'falbenbund', 5110, 930, 'holz', array['leder']::text[], 9, 0, 0, 68, 55, 'bedaechtig', 'birken', 'In jeder Werkstatt riecht es nach Leder und Bienenwachs. Ein guter Sattel braucht hier einen Winter.', 'Sättel und Zaumzeug für den ganzen Falbenbund.'),
('fohlenau', 'Fohlenau', 'dorf', 'falbenbund', 4680, 1180, 'stroh', array['pferde','weide']::text[], 8, 0, 0, 58, 50, 'bedaechtig', 'aue', 'Feuchte Wiesen an der Großen Tränke. Im Frühjahr stehen hier mehr Fohlen als Menschen.', 'Hier kommen die Herden zum Fohlen her.'),
('langzaum', 'Langzaum', 'dorf', 'falbenbund', 5200, 1110, 'holz', array['fischerei']::text[], 8, 0, 0, 55, 48, 'traege', 'aue', 'Ein Dorf am Falbenstrom. Die Kinder lernen erst reiten und dann laufen, sagen die Alten.', 'Die letzte Furt vor dem Meer.'),
('windruh', 'Windruh', 'dorf', 'falbenbund', 4270, 1210, 'stroh', array['schafe']::text[], 7, 0, 1, 46, 46, 'zerstritten', 'heide', 'Ein paar Höfe im Windschatten eines Hügels. Nirgends sonst in der Weite hängt Wäsche ruhig auf der Leine.', 'Wolle und Filz für die Zelte der Hirten.'),
('grasmeer', 'Grasmeer', 'dorf', 'falbenbund', 4980, 1340, 'stroh', array['schafe','weide']::text[], 7, 0, 0, 44, 47, 'fleissig', 'heide', 'Von weitem sieht man nur Rauch über dem hohen Gras. Erst wer absitzt, findet die Häuser.', 'Winterheu für alle Herden.'),
('glockenweide', 'Glockenweide', 'dorf', 'falbenbund', 4560, 760, 'holz', array['kuehe','kaese']::text[], 7, 0, 0, 47, 49, 'bedaechtig', 'birken', 'Jede Leitkuh trägt hier eine eigene Glocke. Die Hirten hören, wer fehlt.', 'Käse und Häute.'),
('heuhagen', 'Heuhagen', 'dorf', 'falbenbund', 5230, 1340, 'stroh', array['weide','schafe']::text[], 7, 0, 0, 42, 48, 'fleissig', 'heide', 'Heuhaufen, so hoch wie Häuser, und Häuser, die aussehen wie Heuhaufen. Fremde klopfen öfter an der falschen Stelle.', 'Das letzte Dorf vor der Steilküste.'),
('zielstein', 'Zielstein der Langen Bahn', 'sonder', 'falbenbund', 4900, 760, 'stroh', array['grenzstein']::text[], 0, 0, 0, 0, 45, null, null, 'Ein schmaler Stein mitten in der Ebene, oben blank von vielen Händen. Wer im Wettritt als Erster die Hand darauf legt, hat gewonnen.', 'Hier endet der Große Ritt.'),
('wehrhaven', 'Wehrhaven', 'grossstadt', 'deichbund', 4760, 2540, 'ziegelrot', array['hafen','markt','werft']::text[], 48, 2, 5, 1480, 62, 'fleissig', 'hafen', 'Backsteinhäuser mit Treppengiebeln, dazwischen Kanäle statt Gassen. Über dem Hafentor steht, wie hoch das Wasser in schlimmen Jahren stand.', 'Der Hafen des Ostens und Sitz der Deichgräfin.'),
('schleusenau', 'Schleusenau', 'stadt', 'deichbund', 4500, 2250, 'ziegelrot', array['bruecke','muehle']::text[], 24, 1, 2, 390, 57, 'bedaechtig', 'flussstadt', 'Eine Stadt um eine Schleuse herum. Dreimal am Tag läutet der Schleusenmeister, und dann bleibt alles stehen, auch der Bäcker.', 'Wer hier die Tore öffnet, setzt das halbe Land unter Wasser.'),
('kiebitzkoog', 'Kiebitzkoog', 'dorf', 'deichbund', 4250, 2330, 'stroh', array['kuehe','kaese']::text[], 10, 0, 0, 82, 55, 'fleissig', 'aue', 'Schnurgerade Gräben, schwarze Erde, und im Frühjahr rufen die Kiebitze über den Wiesen.', 'Butter und Käse für Wehrhaven.'),
('morgendeich', 'Morgendeich', 'dorf', 'deichbund', 5130, 2210, 'stroh', array['schafe','fischerei']::text[], 9, 0, 1, 70, 52, 'stolz', 'kueste', 'Das östlichste Dorf am Festland. Auf dem Deich stehen Schafe, hinter dem Deich stehen Häuser, und beide schauen aufs Meer.', 'Hält den Deich am Morgensee.'),
('reetwarf', 'Reetwarf', 'dorf', 'deichbund', 4960, 2110, 'schilf', array['schilf','fischerei']::text[], 8, 0, 0, 56, 50, 'bedaechtig', 'aue', 'Die Häuser stehen auf einem aufgeschütteten Hügel, dicht beieinander wie Hühner auf der Stange.', 'Reet für alle Dächer zwischen hier und Brandenstein.'),
('salzwiesen', 'Salzwiesen', 'dorf', 'deichbund', 4340, 2650, 'ziegelrot', array['salz','salzgarten']::text[], 8, 0, 0, 60, 51, 'traege', 'kueste', 'Flache Becken vor dem Deich, in denen das Meer zu Salz trocknet. Im Winter kratzt man es vom Eis.', 'Salz, das dem Salzbund ein Dorn im Auge ist.'),
('gansewarf', 'Gänsewarf', 'dorf', 'deichbund', 4760, 2100, 'stroh', array['gaense','weide']::text[], 7, 0, 0, 48, 49, 'zerstritten', 'aue', 'Mehr Gänse als Leute, und die Gänse haben das lautere Wort im Rat.', 'Federn, Fett und Wachgänse.'),
('torfhude', 'Torfhude', 'dorf', 'deichbund', 4160, 2070, 'schilf', array['torf']::text[], 7, 0, 0, 45, 47, 'fleissig', 'moor', 'Ein Dorf am Ostbach, umgeben von schwarzen Torfstapeln. Wer den Wind abbekommt, riecht es bis Traubenhang.', 'Torf für die Ziegelöfen.'),
('moewenwarft', 'Möwenwarft', 'dorf', 'deichbund', 5440, 2660, 'stroh', array['fischerei']::text[], 6, 0, 0, 34, 48, 'stolz', 'kueste', 'Eine Insel, ein Hügel, sechs Häuser. Bei Sturmflut schaut nur noch der Hügel aus dem Wasser.', 'Meldet jedes Segel, lange bevor man es in Wehrhaven sieht.'),
('schoepfmuehle', 'Schöpfmühle am Langen Graben', 'sonder', 'deichbund', 4906, 2400, 'stroh', array['muehle']::text[], 1, 0, 0, 4, 45, null, null, 'Eine Windmühle, die kein Korn mahlt. Sie hebt das Wasser aus den Gräben über den Deich, Tag und Nacht, solange Wind geht.', 'Steht sie still, steigen die Gräben.'),
('holzwende', 'Holzwende', 'dorf', 'frei', 4640, 1640, 'holz', array['holz','harz']::text[], 8, 0, 0, 50, 48, 'bedaechtig', 'urwald', 'In der Senke des Windrückens, genau zwischen Reitern und Deichleuten. Hier verkauft man beiden Holz und schwört keinem etwas.', 'Der einzige Karrenweg über den Windrücken.'),
('frostweiler', 'Frostweiler', 'dorf', 'frei', 4650, 530, 'schiefer', array['weiler','pelz']::text[], 5, 0, 0, 30, 45, 'traege', 'alm', 'Fünf Häuser unter dem Graukamm, am Ursprung des Falbenstroms. Der Schnee geht hier als Letzter und kommt als Erster.', 'Felle und eine warme Stube für Verirrte.'),
('strandgut', 'Wrack am Morgensee', 'sonder', 'frei', 5240, 1700, 'holz', array['wrack']::text[], 0, 0, 0, 0, 45, null, null, 'Ein dreimastiges Schiff, das der Sturm weit auf den Strand gesetzt hat. Die Masten fehlen, der Rumpf steht aufrecht wie eine Scheune.', 'Niemand weiß, aus welchem Hafen es kam.'),
('windlinde', 'Die schiefe Linde', 'sonder', 'frei', 4360, 1840, 'holz', array['baum']::text[], 0, 0, 0, 0, 45, null, null, 'Eine Linde, die der Wind über hundert Jahre nach Osten gedrückt hat. Ihre Krone berührt fast den Boden.', 'Ein Dach für alle, die der Regen überrascht.'),
('haselgrund', 'Haselgrund', 'dorf', 'rabenfels', 1230, 1060, 'holz', array['holz','jagd']::text[], 9, 1, 0, 66, 50, 'fleissig', 'birken', 'Ein Dorf zwischen Haselhecken. Im Herbst knackt es auf jedem Weg unter den Schuhen.', 'Nüsse, Wild und Brennholz für die Burg.'),
('kienrode', 'Kienrode', 'dorf', 'rabenfels', 620, 610, 'holz', array['harz','kohle']::text[], 7, 1, 0, 48, 47, 'zerstritten', 'alm', 'Pechsieder und Köhler im äußersten Nordwesten. Die Gesichter sind schwarz, die Stuben blank.', 'Pech für die Dächer und Fackeln von Rabenfels.'),
('sandwerder', 'Sandwerder', 'dorf', 'salzbund', 660, 2290, 'ziegelrot', array['fischerei','salzgarten']::text[], 9, 0, 0, 62, 52, 'bedaechtig', 'kueste', 'Niedrige Häuser hinter Dünen. Der Sand kommt jeden Winter bis an die Türen, und jeden Frühling schaufelt man ihn zurück.', 'Räucherfisch für Salzwacht.'),
('teerhafen', 'Teerhafen', 'dorf', 'salzbund', 480, 1390, 'ziegelrot', array['werft','holz']::text[], 8, 1, 0, 58, 53, 'fleissig', 'kueste', 'Hier werden die Boote des Salzbunds kalfatert. Man riecht das Dorf, bevor man es sieht.', 'Was in Salzwacht leckt, kommt nach Teerhafen.'),
('kelterbach', 'Kelterbach', 'dorf', 'ostmark', 3960, 1640, 'ziegel', array['wein']::text[], 9, 0, 0, 67, 54, 'stolz', 'weinhang', 'Reben bis an die Haustüren. Der Wein ist herb, und wer das laut sagt, bekommt keinen zweiten.', 'Der Hofwein der Markgräfin.'),
('ostwacht', 'Ostwacht', 'burg', 'ostmark', 4030, 1060, 'schiefer', array['burg','zoll']::text[], 9, 2, 3, 150, 55, 'fleissig', 'kalk', 'Eine junge Feste mit Blick über die ganze Falbenweite. Der Mörtel ist noch hell.', 'Soll die Reiter zählen, bevor sie vor Brandenstein stehen.'),
('grenzhag', 'Grenzhag', 'dorf', 'ostmark', 3980, 1890, 'ziegel', array['schafe','wein']::text[], 8, 1, 0, 57, 50, 'bedaechtig', 'weinhang', 'Eine Dornenhecke, hoch wie ein Haus, läuft einmal ums Dorf. Es gibt nur ein Tor, und das knarrt mit Absicht.', 'Hält die Straße nach Osten offen.'),
('rohrdommel', 'Rohrdommel', 'dorf', 'nebelmoor', 2998, 2292, 'schilf', array['moor','kraeuter']::text[], 8, 1, 0, 58, 49, 'bedaechtig', 'moor', 'Hütten im Schilf am Nordrand des Moors. Abends ruft der Vogel, nach dem sie heißen, und alle werden leise.', 'Der nördlichste Posten der Moorstämme.'),
('erlenkamp', 'Erlenkamp', 'dorf', 'nebelmoor', 2985, 2650, 'schilf', array['moor','torf']::text[], 7, 1, 0, 50, 48, 'zerstritten', 'moor', 'Ein Dorf auf einer trockenen Kuppe, um die sich drei Bäche streiten.', 'Aale, Torf und Erlenholz.'),
('apfelried', 'Apfelried', 'dorf', 'moosherz', 1560, 2130, 'stroh', array['korn','obst']::text[], 9, 0, 0, 70, 54, 'fleissig', 'aue', 'Streuobstwiesen bis zum Bach. Im Frühling ist das ganze Dorf weiß, im Herbst ist es betrunken.', 'Most und Dörrobst für die Hauptstadt.'),
('weidenfurt', 'Weidenfurt', 'dorf', 'frei', 3160, 1880, 'holz', array['holz','jagd']::text[], 7, 0, 0, 46, 46, 'traege', 'urwald', 'Ein Dorf am Rand des Moderwalds, das sich keinem Herrn verpflichtet fühlt und dafür niemandem einen Boten schickt.', 'Korbweiden und Bauholz.')
on conflict (id) do nothing;
update public.welt_reiche set sitz = case id when 'falbenbund' then 'falbenstatt' else 'wehrhaven' end where id in ('falbenbund', 'deichbund') and sitz is null;
insert into public.welt_wege (a, b, typ, herkunft, laenge, umweg, halte) values
('brandenstein', 'ostwacht', 'haupt', 'grund', 460.109, 1.020, '[]'::jsonb),
('falbenstatt', 'ostwacht', 'haupt', 'grund', 775.645, 1.042, '[]'::jsonb),
('schleusenau', 'wehrhaven', 'haupt', 'grund', 389.487, 1.001, '[]'::jsonb),
('grenzhag', 'schleusenau', 'haupt', 'grund', 632.456, 1.028, '[]'::jsonb),
('moewenwarft', 'wehrhaven', 'faehre', 'faehre', 690.507, 1.324, '[]'::jsonb),
('birkenrode', 'kienrode', 'land', 'grund', 281.603, 1.008, '[]'::jsonb),
('brandenstein', 'kelterbach', 'stein', 'grund', 339.411, 1.000, '[]'::jsonb),
('apfelried', 'butterau', 'land', 'grund', 233.238, 1.003, '[]'::jsonb),
('foehrenbach', 'haselgrund', 'land', 'grund', 355.106, 1.180, '[]'::jsonb),
('kammwacht', 'weidenfurt', 'land', 'grund', 364.005, 1.159, '[]'::jsonb),
('erlenkamp', 'kraehenstieg', 'land', 'grund', 289.353, 1.112, '[]'::jsonb),
('moewenkap', 'teerhafen', 'land', 'grund', 243.311, 1.058, '[]'::jsonb),
('erlenkamp', 'moorhain', 'land', 'grund', 154.029, 1.103, '[]'::jsonb),
('apfelried', 'moosherz', 'stein', 'grund', 306.992, 1.245, '[]'::jsonb),
('haselgrund', 'rabenfels', 'land', 'grund', 266.833, 1.267, '[]'::jsonb),
('russgrund', 'weidenfurt', 'land', 'grund', 378.021, 1.475, '[]'::jsonb),
('salzwacht', 'sandwerder', 'land', 'grund', 707.107, 1.246, '[]'::jsonb),
('salzwacht', 'teerhafen', 'stein', 'grund', 215.407, 1.021, '[]'::jsonb),
('sandwerder', 'tangfurt', 'land', 'grund', 376.431, 1.016, '[]'::jsonb),
('grenzhag', 'traubenhang', 'land', 'grund', 223.607, 1.014, '[]'::jsonb),
('rohrdommel', 'unkenpfuhl', 'land', 'grund', 209.160, 1.054, '[]'::jsonb),
('erlenkamp', 'unkenpfuhl', 'land', 'grund', 154.029, 1.114, '[]'::jsonb),
('ostwacht', 'v183', 'land', 'grund', 314.875, 1.160, '[]'::jsonb),
('kienrode', 'v71', 'land', 'grund', 306.757, 1.029, '[]'::jsonb),
('haselgrund', 'wolfsheim', 'land', 'grund', 290.689, 1.089, '[]'::jsonb),
('falbenstatt', 'sattelgrund', 'stein', 'grund', 320.975, 1.002, '[]'::jsonb),
('falbenstatt', 'fohlenau', 'stein', 'grund', 296.184, 1.015, '[]'::jsonb),
('falbenstatt', 'glockenweide', 'stein', 'grund', 271.892, 1.004, '[]'::jsonb),
('striegelhof', 'windruh', 'land', 'grund', 361.386, 1.146, '[]'::jsonb),
('glockenweide', 'striegelhof', 'land', 'grund', 223.607, 1.062, '[]'::jsonb),
('langzaum', 'sattelgrund', 'land', 'grund', 201.246, 1.019, '[]'::jsonb),
('fohlenau', 'windruh', 'land', 'grund', 411.096, 1.054, '[]'::jsonb),
('fohlenau', 'grasmeer', 'land', 'grund', 340.000, 1.023, '[]'::jsonb),
('heuhagen', 'langzaum', 'land', 'grund', 231.948, 1.030, '[]'::jsonb),
('ostwacht', 'windruh', 'land', 'grund', 283.019, 1.077, '[]'::jsonb),
('grasmeer', 'heuhagen', 'land', 'grund', 250.000, 1.005, '[]'::jsonb),
('grasmeer', 'holzwende', 'land', 'grund', 453.431, 1.081, '[]'::jsonb),
('frostweiler', 'glockenweide', 'land', 'grund', 246.982, 1.042, '[]'::jsonb),
('kiebitzkoog', 'schleusenau', 'stein', 'grund', 262.488, 1.009, '[]'::jsonb),
('gansewarf', 'schleusenau', 'stein', 'grund', 300.167, 1.005, '[]'::jsonb),
('kiebitzkoog', 'salzwiesen', 'land', 'grund', 332.415, 1.093, '[]'::jsonb),
('kiebitzkoog', 'torfhude', 'land', 'grund', 275.136, 1.045, '[]'::jsonb),
('morgendeich', 'reetwarf', 'land', 'grund', 197.231, 1.005, '[]'::jsonb),
('gansewarf', 'reetwarf', 'land', 'grund', 200.250, 1.002, '[]'::jsonb),
('gansewarf', 'holzwende', 'land', 'grund', 475.395, 1.095, '[]'::jsonb),
('grenzhag', 'torfhude', 'land', 'grund', 254.558, 1.076, '[]'::jsonb),
('grenzhag', 'kelterbach', 'land', 'grund', 250.799, 1.054, '[]'::jsonb),
('rohrdommel', 'weidenfurt', 'land', 'grund', 442.705, 1.050, '[]'::jsonb),
('falbenstatt', 'zielstein', 'pfad', 'grund', 182.003, 1.082, '[]'::jsonb),
('schoepfmuehle', 'wehrhaven', 'pfad', 'grund', 202.277, 1.017, '[]'::jsonb),
('heuhagen', 'strandgut', 'pfad', 'grund', 360.139, 1.072, '[]'::jsonb),
('torfhude', 'windlinde', 'pfad', 'grund', 304.795, 1.137, '[]'::jsonb),
('apfelried', 'hohlweg', 'kandidat', 'grund', 243.516, null, null),
('koehlerei', 'ostwacht', 'kandidat', 'grund', 427.200, null, null),
('leuchtturm', 'sandwerder', 'kandidat', 'grund', 411.272, null, null),
('haselgrund', 'pilzlichtung', 'kandidat', 'grund', 332.415, null, null),
('apfelried', 'ruine_hang', 'kandidat', 'grund', 178.045, null, null),
('rohrdommel', 'wachtturm', 'kandidat', 'grund', 316.809, null, null),
('wachtturm', 'weidenfurt', 'kandidat', 'grund', 237.697, null, null),
('sattelgrund', 'zielstein', 'kandidat', 'grund', 270.185, null, null),
('frostweiler', 'zielstein', 'kandidat', 'grund', 339.706, null, null),
('morgendeich', 'schoepfmuehle', 'kandidat', 'grund', 293.728, null, null),
('reetwarf', 'strandgut', 'kandidat', 'grund', 496.488, null, null),
('holzwende', 'windlinde', 'kandidat', 'grund', 344.093, null, null)
on conflict (a, b) do nothing;
insert into public.welt_flusswege (a, b, kab, kba, laenge) values
('kraehenstieg', 'rohrdommel', 722.8, 481.2, 514.1),
('falbenstatt', 'langzaum', 647.7, 894.4, 525),
('falbenstatt', 'glockenweide', 597.7, 465.5, 281.2),
('glockenweide', 'langzaum', 630.5, 1009.4, 806.2),
('schleusenau', 'wehrhaven', 547.2, 707.9, 341.8),
('rohrdommel', 'unkenpfuhl', 305.9, 399.1, 198.4)
on conflict (a, b) do nothing;
insert into public.welt_querfeld (a, b, gewaesser) values
('apfelried', 'beerenhang', 'see'),
('brandenstein', 'sattelgrund', 'see'),
('brandenstein', 'fohlenau', 'see'),
('butterau', 'kienrode', 'see'),
('erlenbruch', 'weidenfurt', 'see'),
('erzklamm', 'rohrdommel', 'see'),
('erlenkamp', 'erzklamm', 'see'),
('erzklamm', 'weidenfurt', 'see'),
('felsueberhang', 'fohlenau', 'see'),
('felsueberhang', 'grasmeer', 'see'),
('apfelried', 'foehrenbach', 'see'),
('funkenkap', 'windruh', 'see'),
('funkenkap', 'torfhude', 'see'),
('funkenkap', 'kelterbach', 'see'),
('funkenkap', 'ostwacht', 'see'),
('funkenkap', 'grenzhag', 'see'),
('funkenkap', 'rohrdommel', 'see'),
('erlenkamp', 'funkenkap', 'see'),
('apfelried', 'funkenkap', 'see'),
('funkenkap', 'weidenfurt', 'see'),
('furtenau', 'teerhafen', 'see'),
('grenzstein', 'teerhafen', 'see'),
('hexenkate', 'morgendeich', 'see'),
('hexenkate', 'rohrdommel', 'see'),
('haselgrund', 'hirtenrast', 'see'),
('huegelgrab', 'weidenfurt', 'see'),
('kalkgrube', 'rohrdommel', 'see'),
('falbenstatt', 'kammwacht', 'see'),
('fohlenau', 'kammwacht', 'see'),
('kapelle', 'torfhude', 'see'),
('grenzhag', 'kapelle', 'see'),
('kapelle', 'rohrdommel', 'see'),
('erlenkamp', 'kapelle', 'see'),
('apfelried', 'kapelle', 'see'),
('kapelle', 'weidenfurt', 'see'),
('koehlerei', 'strandgut', 'see'),
('kraehenstieg', 'rohrdommel', 'see'),
('kraehenstieg', 'weidenfurt', 'see'),
('kreuzweg', 'teerhafen', 'see'),
('kienrode', 'leuchtturm', 'meer'),
('leuchtturm', 'teerhafen', 'meer'),
('kelterbach', 'moorhain', 'see'),
('grenzhag', 'moorhain', 'see'),
('fohlenau', 'ostkammpass', 'see'),
('apfelried', 'pilzlichtung', 'see'),
('fohlenau', 'russgrund', 'see'),
('haselgrund', 'russgrund', 'see'),
('rohrdommel', 'steg', 'see'),
('steg', 'weidenfurt', 'see'),
('rohrdommel', 'steinkreis', 'see'),
('erlenkamp', 'steinkreis', 'see'),
('haselgrund', 'tangfurt', 'see'),
('falbenstatt', 'traubenhang', 'see'),
('traubenhang', 'zielstein', 'see'),
('erlenkamp', 'traubenhang', 'see'),
('unkenpfuhl', 'wehrhaven', 'see'),
('schleusenau', 'unkenpfuhl', 'see'),
('kiebitzkoog', 'unkenpfuhl', 'see'),
('gansewarf', 'unkenpfuhl', 'see'),
('torfhude', 'unkenpfuhl', 'see'),
('unkenpfuhl', 'windlinde', 'see'),
('fohlenau', 'v183', 'see'),
('langzaum', 'v183', 'see'),
('schoepfmuehle', 'v183', 'see'),
('rohrdommel', 'v2', 'see'),
('kelterbach', 'v3', 'see'),
('ostwacht', 'v3', 'see'),
('rohrdommel', 'v4', 'see'),
('erlenkamp', 'v4', 'see'),
('v4', 'weidenfurt', 'see'),
('fohlenau', 'v44', 'see'),
('apfelried', 'v71', 'see'),
('salzwiesen', 'wacholderhof', 'see'),
('sandwerder', 'wolfsheim', 'see'),
('falbenstatt', 'windruh', 'see'),
('falbenstatt', 'schoepfmuehle', 'see'),
('falbenstatt', 'kelterbach', 'see'),
('falbenstatt', 'grenzhag', 'see'),
('striegelhof', 'wehrhaven', 'see'),
('schleusenau', 'striegelhof', 'see'),
('morgendeich', 'striegelhof', 'see'),
('reetwarf', 'striegelhof', 'see'),
('gansewarf', 'striegelhof', 'see'),
('schoepfmuehle', 'striegelhof', 'see'),
('holzwende', 'striegelhof', 'see'),
('sattelgrund', 'windruh', 'see'),
('moewenwarft', 'sattelgrund', 'meer'),
('sattelgrund', 'schoepfmuehle', 'see'),
('fohlenau', 'windruh', 'see'),
('fohlenau', 'moewenwarft', 'meer'),
('fohlenau', 'schoepfmuehle', 'see'),
('fohlenau', 'ostwacht', 'see'),
('langzaum', 'windruh', 'see'),
('langzaum', 'moewenwarft', 'meer'),
('langzaum', 'schoepfmuehle', 'see'),
('heuhagen', 'windruh', 'see'),
('windruh', 'zielstein', 'see'),
('schoepfmuehle', 'windruh', 'see'),
('grasmeer', 'moewenwarft', 'meer'),
('grasmeer', 'schoepfmuehle', 'see'),
('grasmeer', 'ostwacht', 'see'),
('glockenweide', 'schleusenau', 'see'),
('glockenweide', 'kiebitzkoog', 'see'),
('glockenweide', 'torfhude', 'see'),
('glockenweide', 'schoepfmuehle', 'see'),
('glockenweide', 'windlinde', 'see'),
('heuhagen', 'wehrhaven', 'see'),
('heuhagen', 'moewenwarft', 'meer'),
('heuhagen', 'schoepfmuehle', 'see'),
('heuhagen', 'ostwacht', 'see'),
('schoepfmuehle', 'zielstein', 'see'),
('kelterbach', 'zielstein', 'see'),
('grenzhag', 'zielstein', 'see'),
('reetwarf', 'wehrhaven', 'see'),
('moewenwarft', 'wehrhaven', 'meer'),
('strandgut', 'wehrhaven', 'see'),
('moewenwarft', 'schleusenau', 'meer'),
('kiebitzkoog', 'moewenwarft', 'meer'),
('morgendeich', 'salzwiesen', 'see'),
('moewenwarft', 'morgendeich', 'meer'),
('moewenwarft', 'reetwarf', 'meer'),
('reetwarf', 'schoepfmuehle', 'see'),
('moewenwarft', 'salzwiesen', 'meer'),
('gansewarf', 'moewenwarft', 'meer'),
('gansewarf', 'schoepfmuehle', 'see'),
('moewenwarft', 'torfhude', 'meer'),
('frostweiler', 'torfhude', 'see'),
('moewenwarft', 'schoepfmuehle', 'meer'),
('holzwende', 'moewenwarft', 'meer'),
('moewenwarft', 'strandgut', 'meer'),
('moewenwarft', 'windlinde', 'meer'),
('kelterbach', 'moewenwarft', 'meer'),
('grenzhag', 'moewenwarft', 'meer'),
('holzwende', 'schoepfmuehle', 'see'),
('schoepfmuehle', 'strandgut', 'see'),
('ostwacht', 'schoepfmuehle', 'see'),
('frostweiler', 'windlinde', 'see'),
('erlenkamp', 'windlinde', 'see'),
('haselgrund', 'sandwerder', 'see'),
('apfelried', 'kienrode', 'see'),
('erlenkamp', 'kelterbach', 'see'),
('erlenkamp', 'grenzhag', 'see')
on conflict (a, b) do nothing;
insert into public.welt_gegend (art, x, y, schnee, name) select * from (values
('berg', 3920, 400, true, 'Graukamm'),
('berg', 3990, 400, true, 'Graukamm'),
('berg', 4060, 400, true, 'Graukamm'),
('berg', 4130, 400, true, 'Graukamm'),
('berg', 4200, 400, true, 'Graukamm'),
('berg', 4270, 400, true, 'Graukamm'),
('berg', 4340, 400, true, 'Graukamm'),
('berg', 4410, 400, true, 'Graukamm'),
('berg', 4480, 400, true, 'Graukamm'),
('berg', 4550, 400, true, 'Graukamm'),
('berg', 4620, 400, true, 'Graukamm'),
('berg', 4690, 400, true, 'Graukamm'),
('berg', 4760, 400, true, 'Graukamm'),
('berg', 4830, 400, true, 'Graukamm'),
('berg', 4900, 400, true, 'Graukamm'),
('berg', 4970, 400, true, 'Graukamm'),
('berg', 5110, 400, true, 'Graukamm'),
('berg', 5320, 400, true, 'Graukamm'),
('berg', 5390, 400, true, 'Graukamm'),
('berg', 4200, 470, false, 'Graukamm'),
('berg', 4270, 470, false, 'Graukamm'),
('berg', 4340, 470, false, 'Graukamm'),
('berg', 4410, 470, false, 'Graukamm'),
('berg', 4480, 470, false, 'Graukamm'),
('berg', 4550, 470, false, 'Graukamm'),
('berg', 4760, 470, false, 'Graukamm'),
('berg', 4830, 470, false, 'Graukamm'),
('berg', 4900, 470, false, 'Graukamm'),
('berg', 4970, 470, false, 'Graukamm'),
('berg', 5040, 470, false, 'Graukamm'),
('berg', 5110, 470, false, 'Graukamm'),
('berg', 5180, 470, false, 'Graukamm'),
('berg', 5250, 470, false, 'Graukamm'),
('berg', 5180, 540, false, 'Graukamm'),
('berg', 4130, 1520, false, 'Windrücken'),
('berg', 4200, 1520, false, 'Windrücken'),
('berg', 4270, 1520, false, 'Windrücken'),
('berg', 4130, 1590, false, 'Windrücken'),
('berg', 4200, 1590, false, 'Windrücken'),
('berg', 4270, 1590, false, 'Windrücken'),
('berg', 4340, 1590, false, 'Windrücken'),
('berg', 4410, 1590, false, 'Windrücken'),
('berg', 4480, 1590, false, 'Windrücken'),
('berg', 4760, 1590, false, 'Windrücken'),
('berg', 4830, 1590, false, 'Windrücken'),
('berg', 4900, 1590, false, 'Windrücken'),
('berg', 4970, 1590, false, 'Windrücken'),
('berg', 4200, 1660, false, 'Windrücken'),
('berg', 4270, 1660, false, 'Windrücken'),
('berg', 4340, 1660, false, 'Windrücken'),
('berg', 4410, 1660, false, 'Windrücken'),
('berg', 4480, 1660, false, 'Windrücken'),
('berg', 4830, 1660, false, 'Windrücken'),
('berg', 4900, 1660, false, 'Windrücken'),
('berg', 4970, 1660, false, 'Windrücken'),
('berg', 5040, 1660, false, 'Windrücken'),
('wald', 3990, 540, false, 'Ostforst'),
('wald', 4550, 540, false, 'Nordtann'),
('wald', 4900, 540, false, 'Nordtann'),
('wald', 3920, 610, false, 'Ostforst'),
('wald', 3990, 610, false, 'Ostforst'),
('wald', 3920, 680, false, 'Nordtann'),
('wald', 3990, 680, false, 'Nordtann'),
('wald', 4830, 680, false, 'Nordtann'),
('wald', 3920, 750, false, 'Nordtann'),
('wald', 3990, 750, false, 'Nordtann'),
('wald', 3920, 820, false, 'Nordtann'),
('wald', 3990, 820, false, 'Nordtann'),
('wald', 3920, 890, false, 'Ostforst'),
('wald', 3990, 890, false, 'Ostforst'),
('wald', 3920, 960, false, 'Ostforst'),
('wald', 3990, 960, false, 'Ostforst'),
('wald', 3990, 1450, false, 'Windbruch'),
('wald', 4060, 1450, false, 'Windbruch'),
('wald', 4130, 1450, false, 'Windbruch'),
('wald', 3920, 1520, false, 'Windbruch'),
('wald', 3990, 1520, false, 'Windbruch'),
('wald', 4340, 1520, false, 'Windbruch'),
('wald', 4410, 1520, false, 'Windbruch'),
('wald', 4620, 1520, false, 'Windbruch'),
('wald', 4690, 1520, false, 'Windbruch'),
('wald', 4760, 1520, false, 'Windbruch'),
('wald', 4060, 1590, false, 'Windbruch'),
('wald', 4550, 1590, false, 'Windbruch'),
('wald', 4550, 1660, false, 'Windbruch'),
('wald', 4760, 1660, false, 'Windbruch'),
('wald', 4340, 1730, false, 'Windbruch'),
('wald', 4410, 1730, false, 'Windbruch'),
('wald', 4900, 1730, false, 'Windbruch'),
('wald', 5110, 1800, false, 'Windbruch'),
('offen', 3990, 470, false, null),
('offen', 4130, 610, false, null),
('offen', 4060, 680, false, null),
('offen', 4410, 680, false, null),
('offen', 5110, 680, false, null),
('offen', 4270, 750, false, 'Falbenweite'),
('offen', 5110, 750, false, null),
('offen', 4480, 820, false, 'Falbenweite'),
('offen', 5040, 820, false, 'Falbenweite'),
('offen', 4270, 890, false, 'Falbenweite'),
('offen', 4970, 890, false, 'Falbenweite'),
('offen', 4340, 960, false, 'Falbenweite'),
('offen', 4200, 1030, false, 'Falbenweite'),
('offen', 4900, 1030, false, 'Falbenweite'),
('offen', 4200, 1100, false, 'Falbenweite'),
('offen', 4550, 1100, false, 'Falbenweite'),
('offen', 3920, 1170, false, null),
('offen', 4900, 1170, false, 'Falbenweite'),
('offen', 4410, 1240, false, 'Falbenweite'),
('offen', 4970, 1240, false, 'Falbenweite'),
('offen', 4270, 1310, false, null),
('offen', 4620, 1310, false, 'Falbenweite'),
('offen', 3920, 1380, false, null),
('offen', 4690, 1380, false, 'Falbenweite'),
('offen', 4550, 1450, false, null),
('offen', 4900, 1450, false, null),
('offen', 5110, 1520, false, null),
('offen', 4270, 1730, false, null),
('offen', 3990, 1800, false, null),
('offen', 4480, 1800, false, null),
('offen', 4900, 1800, false, null),
('offen', 4480, 1870, false, null),
('offen', 4900, 1870, false, null),
('offen', 4340, 1940, false, null),
('offen', 4760, 1940, false, null),
('offen', 5110, 1940, false, null),
('offen', 4690, 2010, false, null),
('offen', 5040, 2010, false, null),
('offen', 4340, 2080, false, null),
('offen', 4340, 2150, false, 'Deichlande'),
('offen', 4060, 2220, false, null),
('offen', 4760, 2220, false, 'Deichlande'),
('offen', 4060, 2290, false, null),
('offen', 4830, 2290, false, 'Deichlande'),
('offen', 4480, 2360, false, 'Deichlande'),
('offen', 3990, 2430, false, null),
('offen', 5040, 2430, false, 'Deichlande'),
('offen', 4550, 2500, false, 'Deichlande'),
('offen', 4270, 2570, false, 'Deichlande'),
('offen', 4200, 2640, false, 'Deichlande'),
('wasser', 4410, 540, false, null),
('wasser', 4410, 610, false, null),
('wasser', 4480, 680, false, null),
('wasser', 4620, 960, false, null),
('wasser', 4690, 960, false, null),
('wasser', 4830, 1030, false, null),
('wasser', 4900, 1100, false, null),
('wasser', 5110, 1170, false, null),
('wasser', 5180, 1240, false, null),
('wasser', 5250, 1240, false, null),
('wasser', 4550, 1730, false, null),
('wasser', 4550, 1800, false, null),
('wasser', 4620, 1870, false, null),
('wasser', 4620, 1940, false, null),
('wasser', 3920, 2220, false, null),
('wasser', 4620, 2220, false, null),
('wasser', 4620, 2290, false, null),
('wasser', 3990, 2360, false, null),
('wasser', 4620, 2360, false, null),
('wasser', 4620, 2430, false, null),
('wasser', 4690, 2430, false, null),
('wasser', 4060, 2500, false, null),
('wasser', 4130, 2500, false, null),
('wasser', 4620, 2500, false, null),
('wasser', 4130, 2640, false, null)
) v(art, x, y, schnee, name) where not exists (select 1 from public.welt_gegend g where g.x > 3920);
insert into public.welt_beziehungen (a, b, art, grund) values
('falbenstatt', 'brandenstein', 'rivalitaet', 'Die Ostmark baut eine Burg auf altes Weideland'),
('wehrhaven', 'salzwacht', 'rivalitaet', 'Zwei Häfen, ein Salzpreis'),
('falbenstatt', 'wehrhaven', 'buendnis', 'Heu gegen Räucherfisch, seit drei Generationen'),
('salzwiesen', 'wehrhaven', 'handel', 'Salz'), ('kiebitzkoog', 'wehrhaven', 'handel', 'Butter und Käse'), ('torfhude', 'wehrhaven', 'handel', 'Torf für die Ziegelöfen'),
('reetwarf', 'brandenstein', 'handel', 'Reet für die Dächer'), ('striegelhof', 'falbenstatt', 'handel', 'Junge Pferde'), ('sattelgrund', 'falbenstatt', 'handel', 'Sättel und Zaumzeug'),
('holzwende', 'schleusenau', 'handel', 'Bauholz für die Schleusen'), ('apfelried', 'moosherz', 'handel', 'Most und Dörrobst'), ('haselgrund', 'rabenfels', 'handel', 'Wild und Brennholz'),
('teerhafen', 'salzwacht', 'handel', 'Pech und Bootsarbeit'), ('sandwerder', 'salzwacht', 'handel', 'Räucherfisch'), ('kelterbach', 'brandenstein', 'handel', 'Wein')
on conflict (a, b, art) do nothing;
insert into public.reich_beziehungen (a, b, art, grund) select v.* from (values
('falbenbund', 'ostmark', 'rivalitaet', 'Streit um altes Weideland'), ('deichbund', 'salzbund', 'rivalitaet', 'Zwei Häfen, ein Salzpreis'), ('deichbund', 'falbenbund', 'buendnis', 'Heu gegen Räucherfisch')) v(a, b, art, grund)
where not exists (select 1 from public.reich_beziehungen r where r.a = v.a and r.b = v.b and r.art = v.art);

-- ── Eigenheiten: wie ein Reich kämpft und was ihm heilig ist ──
create table if not exists public.reich_eigenheit (
  reich text primary key references public.welt_reiche(id), taktik text not null, taktik_text text not null, brauch text not null, brauch_text text not null, brauch_at timestamptz);
alter table public.reich_eigenheit enable row level security;
revoke all on public.reich_eigenheit from anon, authenticated;
insert into public.reich_eigenheit (reich, taktik, taktik_text, brauch, brauch_text, brauch_at) values
('falbenbund', 'Scheinflucht', 'Sie reiten davon, locken den Gegner aus der Ordnung und kehren um. Auf offenem Feld sind sie gefährlich (+6), beim Verteidigen fallen sie dem Angreifer in den Rücken (+5). Vor fremden Mauern taugen ihre Pferde wenig (−5). Gegenmittel: Kundschafter oder ein Spion durchschauen die List.',
 'Der Große Ritt', 'Alle zwei Wochen reiten sie um die Wette bis zum Zielstein. Eingeladen ist jeder, auch der Feind. Wer mitreitet, gewinnt Achtung, selbst als Letzter.', now() - interval '13 days'),
('deichbund', 'Die Flutung', 'Werden sie belagert, öffnen sie die Schleusen und setzen die Wiesen unter Wasser (+8). Im Winter müssen sie erst das Eis aufhacken (+3). Fern vom Deich kämpfen sie ungern (−3). Gegenmittel: Ein Spion, der die Schleuse blockiert, halbiert die Flut.',
 'Deichpflicht', 'Wer am Deich mitschaufelt, gehört dazu. Alle zwei Wochen geht der Ruf auch an fremde Dörfer, und Helfer vergisst man hier nie.', now() - interval '7 days')
on conflict (reich) do nothing;

create or replace function public.sch_eigenheit(p_id bigint) returns jsonb language plpgsql stable security definer set search_path to 'public' as $f$
declare s schlachten; f jsonb := '[]'; x record; gegen boolean; spion boolean; pp int; txt text;
begin
  select * into s from schlachten where id = p_id;
  if s.id is null or s.art = 'zweikampf' then return f; end if;
  for x in select q.seite, q.r from (select 'A' seite, coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) r
                                       union all select 'V', (select reich from welt_orte where id = s.v_ort)) q where q.r in ('falbenbund', 'deichbund') loop
    spion := exists (select 1 from schlacht_aufgaben a where a.schlacht_id = p_id and a.seite <> x.seite and a.aufgabe = 'spion' and a.fertig and a.erfolg);
    gegen := spion or exists (select 1 from schlacht_aufgaben a where a.schlacht_id = p_id and a.seite <> x.seite and a.aufgabe = 'kundschaft' and a.fertig and a.erfolg);
    pp := 0;
    if x.r = 'falbenbund' then
      if s.art = 'belagerung' and x.seite = 'A' then pp := -5; txt := 'Falbenbund: Pferde klettern nicht über Mauern';
      elsif gegen then pp := -1; txt := 'Falbenbund: Scheinflucht durchschaut';
      elsif s.art = 'belagerung' then pp := 5; txt := 'Falbenbund: Reiter im Rücken der Belagerer (Kundschafter helfen dagegen)';
      else pp := 6; txt := 'Falbenbund: Scheinflucht (Kundschafter helfen dagegen)'; end if;
    elsif s.art = 'belagerung' and x.seite = 'V' then
      if jahreszeit() = 'winter' then pp := case when spion then 1 else 3 end; txt := 'Deichbund: Aufgehacktes Eis in den Gräben';
      else pp := case when spion then 4 else 8 end; txt := 'Deichbund: Die Wiesen stehen unter Wasser' || case when spion then ' – aber die Schleuse klemmt' else ' (ein Spion könnte die Schleuse blockieren)' end; end if;
    elsif x.seite = 'A' then pp := -3; txt := 'Deichbund: Fern vom Deich kämpfen sie ungern'; end if;
    if pp <> 0 then f := f || jsonb_build_object('text', txt, 'pp', case when x.seite = 'V' then pp else -pp end); end if;
  end loop;
  return f;
end $f$;
revoke all on function public.sch_eigenheit(bigint) from public, anon, authenticated;

-- ── Bräuche: eine Einladung je Reich alle 14 Tage, nur an Dörfer mit Spielern, die da sind; Schweigen kostet nichts ──
create or replace function public.brauch_tick() returns integer language plpgsql security definer set search_path to 'public' as $f$
declare e record; v record; n int := 0; m int; aid bigint; u uuid; titel text; txt text; opt jsonb; stall boolean; sz text := jahreszeit();
begin
  for e in select x.*, r.herrscher, r.name rname, r.sitz from reich_eigenheit x join welt_reiche r on r.id = x.reich where r.aufgeloest is null and r.sitz is not null and coalesce(x.brauch_at, '-infinity') < now() - interval '14 days' for update of x skip locked loop
    update reich_eigenheit set brauch_at = now() where reich = e.reich; m := 0;
    for v in select w.id, w.name, w.layout, (select id from welt_orte where village_id = w.id) ort from villages w
              where exists (select 1 from dorf_spieler(w.id) ds join profiles p on p.id = ds where p.zuletzt_da > now() - interval '7 days') and exists (select 1 from welt_orte where village_id = w.id)
                and not exists (select 1 from herrscher_anliegen h where h.village_id = w.id and h.status = 'offen') loop
      if e.reich = 'falbenbund' then
        stall := layout_plot(v.layout, 'pferdestall') is not null; titel := 'Einladung zum Großen Ritt';
        txt := 'Eine Reiterin in Sandgelb hält am Brunnen, ohne abzusitzen. ' || e.herrscher || ' lädt ' || v.name || ' zum Großen Ritt ein, '
          || case sz when 'winter' then 'über hart gefrorenes Gras' when 'fruehling' then 'durch das erste hohe Gras' when 'sommer' then 'im Staub der Weite' else 'gegen den Herbstwind' end || ' bis zum Zielstein. '
          || case when stall then 'Aus eurem Stall hättet ihr ein gutes Pferd.' else 'Einen eigenen Pferdestall habt ihr nicht, aber man leiht euch ein Pony.' end;
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Jemanden mitreiten lassen (4 Vorräte)', jsonb_build_object('res', jsonb_build_object('nahrung', -4), 'gunst', 6, 'ansehen', 2, 'chance', case when stall then 0.55 else 0.25 end,
            'sieg', jsonb_build_object('res', jsonb_build_object('waren', 8), 'gunst', 8, 'ansehen', 6, 'text', 'Eure Reiterin legt als Erste die Hand auf den Zielstein! Die Falben heben sie vom Pferd und hören nicht auf zu singen. Ein neuer Sattel und gutes Tuch kommen mit nach Hause.'),
            'text', 'Nicht gewonnen, aber durchgehalten, und am Feuer fragt niemand nach dem Platz. ' || e.herrscher || ' trinkt auf ' || v.name || '.')),
          jsonb_build_array('halb', 'Nur Grüße und ein Hufeisen schicken', jsonb_build_object('gunst', 2, 'text', 'Das Hufeisen hängt jetzt über einer Stalltür in Falbenstatt.')),
          jsonb_build_array('nein', 'Diesmal nicht', jsonb_build_object('gunst', 0, 'text', 'Die Reiterin zuckt mit den Schultern. „Dann beim nächsten Mal“, ruft sie und ist schon fort.')));
      else
        titel := 'Der Deich ruft';
        txt := 'Ein Junge in zu großen Stiefeln bringt einen nassen Brief. ' || e.herrscher || ' schreibt: '
          || case sz when 'winter' then '„Das Eis drückt gegen den Deich.' when 'fruehling' then '„Nach der Schneeschmelze ist der Deich weich wie Brot.' when 'sommer' then '„Jetzt ist er trocken, jetzt wird geflickt.' else '„Die Herbststürme kommen.' end || ' Wer Holz oder Stein übrig hat, hilft uns mehr als mit schönen Worten.“';
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Holz und Stein schicken (14 Holz, 8 Stein)', jsonb_build_object('res', jsonb_build_object('holz', -14, 'stein', -8, 'nahrung', 10), 'gunst', 12, 'ansehen', 3, 'text', 'Der Deich hält. Euer Karren kommt nicht leer zurück: Räucherfisch und Käse (+10 Vorräte). In Wehrhaven steht ' || v.name || ' jetzt auf der Tafel der Helfer.')),
          jsonb_build_array('halb', 'Ein paar Bretter schicken (6 Holz)', jsonb_build_object('res', jsonb_build_object('holz', -6), 'gunst', 5, 'text', 'Die Bretter werden noch am selben Abend verbaut. Man lässt danken.')),
          jsonb_build_array('nein', 'Diesmal nicht', jsonb_build_object('gunst', 0, 'text', 'Der Junge nickt, isst eine Schale Suppe und macht sich auf den langen Heimweg.')));
      end if;
      insert into herrscher_anliegen (reich, herrscher, village_id, art, titel, text, optionen, bis) values (e.reich, e.herrscher, v.id, 'brauch', titel, txt, opt, now() + interval '3 days') returning id into aid;
      for u in select herrscher_empfaenger(v.id) loop
        perform hinweis_neu(u, 'entscheide', titel, txt || ' (Antwort bis ' || to_char((now() + interval '3 days') at time zone 'Europe/Berlin', 'DD.MM.') || '. Wer nicht antwortet, verliert nichts.)',
          jsonb_build_object('herrscher', aid, 'optionen', (select jsonb_agg(jsonb_build_array(o->>0, o->>1)) from jsonb_array_elements(opt) o)));
      end loop;
      n := n + 1; m := m + 1;
    end loop;
    if e.reich = 'falbenbund' then perform welt_ereignis('zielstein', 'fest', 'Der Große Ritt: Von Falbenstatt bis zum Zielstein stehen die Leute im Gras und schreien sich heiser.', interval '1 day');
    else perform welt_ereignis(e.sitz, 'alltag', 'Der Deich ruft: In allen Dörfern am Morgensee wird geschaufelt, und abends gibt es Fischsuppe für alle.', interval '1 day'); end if;
  end loop;
  return n;
end $f$;
revoke all on function public.brauch_tick() from public, anon, authenticated;

create or replace function public.brauch_anwenden(p_id bigint, p_wahl text, p_wer uuid, p_verfallen boolean) returns text language plpgsql security definer set search_path to 'public' as $f$
declare a herrscher_anliegen; o jsonb; f jsonb; g jsonb; txt text;
begin
  select * into a from herrscher_anliegen where id = p_id for update;
  if a.id is null or a.status <> 'offen' then return null; end if;
  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1); if o is null then raise exception 'Diese Antwort gibt es nicht.'; end if;
  f := o->2; g := f;
  if f ? 'res' and not p_verfallen then
    if exists (select 1 from jsonb_each_text(f->'res') r where r.value::numeric < 0 and coalesce((select (ve.res->>r.key)::numeric from village_eco ve where ve.village_id = a.village_id), 0) < -r.value::numeric) then raise exception 'Dafür reichen die Vorräte im Dorf gerade nicht.'; end if;
    perform eco_add(a.village_id, f->'res');
  end if;
  if f ? 'sieg' and random() < (f->>'chance')::numeric then g := f->'sieg'; perform eco_add(a.village_id, g->'res'); end if;
  perform herrscher_gunst_add(a.village_id, a.reich, coalesce((g->>'gunst')::int, 0));
  if p_wer is not null and coalesce((g->>'ansehen')::int, 0) > 0 then perform ansehen_add(p_wer, (g->>'ansehen')::int, a.titel); end if;
  txt := case when p_verfallen then 'Die Einladung ist verstrichen. Man nimmt es euch nicht übel.' else g->>'text' end;
  update herrscher_anliegen set status = case when p_verfallen then 'verfallen' else 'beantwortet' end, wahl = p_wahl, wer = p_wer, ergebnis = txt where id = p_id;
  update hinweise set erledigt = true where ref->>'herrscher' = p_id::text;
  if not p_verfallen then perform eco_log(a.village_id, 'amt', a.titel || ': ' || txt); end if;
  return txt;
end $f$;
revoke all on function public.brauch_anwenden(bigint, text, uuid, boolean) from public, anon, authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.herrscher_anwenden(bigint, text, uuid, boolean)'::regprocedure);
  if position($n0$  if a.art = 'brauch' then return brauch_anwenden(p_id, p_wahl, p_wer, p_verfallen); end if;
  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1);$n0$ in d) = 0 then
    if position($o0$  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1);$o0$ in d) = 0 then raise exception 'Patch herrscher_anwenden(bigint, text, uuid, boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1);$o0$, $n0$  if a.art = 'brauch' then return brauch_anwenden(p_id, p_wahl, p_wer, p_verfallen); end if;
  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.herrscher_tick()'::regprocedure);
  if position($n0$    n := n + 1;
  end loop;
  begin n := n + brauch_tick(); exception when others then perform tick_fehler_merken('brauch_tick', sqlerrm); end;
  return n;$n0$ in d) = 0 then
    if position($o0$    n := n + 1;
  end loop;
  return n;$o0$ in d) = 0 then raise exception 'Patch herrscher_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    n := n + 1;
  end loop;
  return n;$o0$, $n0$    n := n + 1;
  end loop;
  begin n := n + brauch_tick(); exception when others then perform tick_fehler_merken('brauch_tick', sqlerrm); end;
  return n;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$  f := f || sch_eigenheit(p_id);
  -- Militärgebäude beider Seiten
$n0$ in d) = 0 then
    if position($o0$  -- Militärgebäude beider Seiten
$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Militärgebäude beider Seiten
$o0$, $n0$  f := f || sch_eigenheit(p_id);
  -- Militärgebäude beider Seiten
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_schlacht(bigint)'::regprocedure);
  if position($n0$  -- Der Falbenbund belagert nicht, er stellt den Gegner auf dem Feld
  art := case when ar = 'falbenbund' then 'feldschlacht' when ziel.art in ('dorf', 'burg') or random() < 0.4 then$n0$ in d) = 0 then
    if position($o0$  art := case when ziel.art in ('dorf', 'burg') or random() < 0.4 then$o0$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  art := case when ziel.art in ('dorf', 'burg') or random() < 0.4 then$o0$, $n0$  -- Der Falbenbund belagert nicht, er stellt den Gegner auf dem Feld
  art := case when ar = 'falbenbund' then 'feldschlacht' when ziel.art in ('dorf', 'burg') or random() < 0.4 then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.herrscher_info()'::regprocedure);
  if position($n0$'worte', herrscher_worte(herrscher_wesen(r.id)), 'eigenheit', (select json_build_object('taktik', e.taktik, 'taktik_text', e.taktik_text, 'brauch', e.brauch, 'brauch_text', e.brauch_text) from reich_eigenheit e where e.reich = r.id),$n0$ in d) = 0 then
    if position($o0$'worte', herrscher_worte(herrscher_wesen(r.id)),$o0$ in d) = 0 then raise exception 'Patch herrscher_info(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'worte', herrscher_worte(herrscher_wesen(r.id)),$o0$, $n0$'worte', herrscher_worte(herrscher_wesen(r.id)), 'eigenheit', (select json_build_object('taktik', e.taktik, 'taktik_text', e.taktik_text, 'brauch', e.brauch, 'brauch_text', e.brauch_text) from reich_eigenheit e where e.reich = r.id),$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'stufe', einfluss_stufe(id), 'sitz', sitz, 'taktik', (select e.taktik from reich_eigenheit e where e.reich = welt_reiche.id), 'brauch', (select e.brauch from reich_eigenheit e where e.reich = welt_reiche.id)))$n0$ in d) = 0 then
    if position($o0$'stufe', einfluss_stufe(id), 'sitz', sitz))$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'stufe', einfluss_stufe(id), 'sitz', sitz))$o0$, $n0$'stufe', einfluss_stufe(id), 'sitz', sitz, 'taktik', (select e.taktik from reich_eigenheit e where e.reich = welt_reiche.id), 'brauch', (select e.brauch from reich_eigenheit e where e.reich = welt_reiche.id)))$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.herrscher_bote(text)'::regprocedure);
  if position($n0$    when 'falbenbund' then 'Eine Reiterin in Sandgelb hält am Brunnen, ohne abzusitzen.'
    when 'deichbund' then 'Ein Junge in zu großen Stiefeln bringt einen nassen Brief mit dem Kiebitz im Siegel.'
    else 'Ein Bote von '$n0$ in d) = 0 then
    if position($o0$    else 'Ein Bote von '$o0$ in d) = 0 then raise exception 'Patch herrscher_bote(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    else 'Ein Bote von '$o0$, $n0$    when 'falbenbund' then 'Eine Reiterin in Sandgelb hält am Brunnen, ohne abzusitzen.'
    when 'deichbund' then 'Ein Junge in zu großen Stiefeln bringt einen nassen Brief mit dem Kiebitz im Siegel.'
    else 'Ein Bote von '$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_beugen(text)'::regprocedure);
  if position($n0$('Wellige Gesellen', 'den Welligen Gesellen', 'die Welligen Gesellen'),
      ('Falbenbund der Weite', 'dem Falbenbund der Weite', 'den Falbenbund der Weite'), ('Deichbund am Morgensee', 'dem Deichbund am Morgensee', 'den Deichbund am Morgensee'))$n0$ in d) = 0 then
    if position($o0$('Wellige Gesellen', 'den Welligen Gesellen', 'die Welligen Gesellen'))$o0$ in d) = 0 then raise exception 'Patch reich_beugen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$('Wellige Gesellen', 'den Welligen Gesellen', 'die Welligen Gesellen'))$o0$, $n0$('Wellige Gesellen', 'den Welligen Gesellen', 'die Welligen Gesellen'),
      ('Falbenbund der Weite', 'dem Falbenbund der Weite', 'den Falbenbund der Weite'), ('Deichbund am Morgensee', 'dem Deichbund am Morgensee', 'den Deichbund am Morgensee'))$n0$);
  end if;
  if position($n1$(Salzbund|Falbenbund|Deichbund|Königreich|Bund von)$n1$ in d) = 0 then
    if position($o1$(Salzbund|Königreich|Bund von)$o1$ in d) = 0 then raise exception 'Patch reich_beugen(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$(Salzbund|Königreich|Bund von)$o1$, $n1$(Salzbund|Falbenbund|Deichbund|Königreich|Bund von)$n1$);
  end if;
  execute d;
end $p$;

insert into public.ort_funde (ort, nr, titel, text) values
('zielstein', 1, 'Die blanke Stelle', 'Oben ist der Stein so glatt wie ein Löffel. Darunter, auf Kinderhöhe, ist eine zweite glatte Stelle. Hier wurde schon gewonnen, als noch keiner zusah.'),
('zielstein', 2, 'Das Hufeisen', 'Im Gras liegt ein Hufeisen, klein wie deine Handfläche. Ein Fohlen hat es verloren und ist ohne weitergelaufen.'),
('strandgut', 1, 'Der Name im Rumpf', 'Innen, wo ihn keiner sah, hat der Schiffsbauer seinen Namen ins Holz geschnitten und dahinter: „Sie schwimmt.“ Es klingt, als hätte er gewettet.'),
('strandgut', 2, 'Die Schwalben', 'Unter dem Deck kleben elf Schwalbennester. Das Schiff fährt nirgends mehr hin, aber seine Gäste kommen jedes Jahr von weit her.'),
('windlinde', 1, 'Die Bank', 'Ein Ast liegt so tief, dass man darauf sitzen kann. Er ist blank gescheuert und gerade breit genug für drei, die zusammenrücken.'),
('windlinde', 2, 'Die Bänder', 'An den Zweigen hängen ausgeblichene Bänder. An einem ist ein Zettel: „Wir haben hier den Regen abgewartet. Er hätte länger dauern dürfen.“')
on conflict do nothing;
update public.welt_lore set text = text || ' Im Osten, jenseits der Ostmark, liegen zwei junge Nachbarn: der Falbenbund (Reiter im Grasland der Falbenweite, Sitz Falbenstatt, Anführerin Hedda Langzügel; kämpft mit Scheinflucht, feiert den Großen Ritt) und der Deichbund (eingedeichtes Land am Morgensee, Sitz Wehrhaven, Deichgräfin Imke Bohlen; flutet bei Belagerung die Wiesen, lebt nach der Deichpflicht). Beide sind miteinander verbündet; der Falbenbund streitet mit der Ostmark um Weideland, der Deichbund mit dem Salzbund um den Salzpreis.'
  where id = 'kurz' and position('Falbenbund' in text) = 0;
do $n$ begin
  if not exists (select 1 from welt_taten where daten->>'migration' = '198') then
    perform welt_tat_neu('reich', 'falbenstatt', 'Neue Karten vom Osten', 'Händler bringen neue Karten: Hinter der Ostmark geht das Land weiter. In der Falbenweite reiten Leute, die keine Mauern kennen, und am Morgensee leben andere, die dem Meer ihre Felder abgerungen haben. Auch im alten Land sind Höfe zu Dörfern geworden.',
      'Man sagt, im Osten sei das Gras so hoch, dass man die Häuser erst beim Absitzen findet.', 3, null, '{"migration": "198"}'::jsonb);
  end if;
  perform wege_berechnen();
end $n$;