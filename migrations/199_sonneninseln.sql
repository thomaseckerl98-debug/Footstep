-- Die Sonneninseln: Kapitänsrat, Freibeuter, Seereisen, Inselgebäude
insert into public.welt_reiche (id, name, kurz, herrscher, farbe, wappen, herkunft) values
('kapitaensrat', 'Kapitänsrat der Sonneninseln', 'Kapitänsrat', 'Kapitänin Ilaria Windfang', '#9a5ab0', 'Goldene Sonne über zwei Wellen', 'alt'),
('freibeuter', 'Freibeuter vom Zackeneiland', 'Freibeuter', 'Käpten Jorna Dreifinger', '#5a4650', 'Drei weiße Finger auf Schwarz', 'alt')
on conflict (id) do nothing;
insert into public.herrscher_personas (name, ehrgeiz, ehre, gier, vorsicht, misstrauen, wesen) values
('Kapitänin Ilaria Windfang', 0.45, 0.75, 0.5, 0.6, 0.4, 'Lacht viel und vergisst nichts. Jede Entscheidung fällt nach dem Mittagsschlaf, und meistens ist es die richtige.'),
('Käpten Jorna Dreifinger', 0.75, 0.35, 0.8, 0.35, 0.65, 'Hat zwei Finger beim Kartenspiel verloren und erzählt jedes Mal eine andere Geschichte dazu. Ihr Wort gilt, solange sie es ausspricht.')
on conflict (name) do nothing;
insert into public.welt_orte (id, name, art, reich, x, y, stil, spezial, haeuser, mauer, tuerme, einwohner, wohlstand, wesen, landschaft, text, existenz) values
('sonnhafen', 'Sonnhafen', 'grossstadt', 'kapitaensrat', -1010, 1610, 'insel', array['hafen','markt','werft','suesswein']::text[], 42, 1, 4, 1180, 63, 'stolz', 'insel', 'Weiße Häuser steigen in Stufen vom Hafen den Hang hinauf, jede Tür in einer anderen Farbe. Mittags ist die Stadt leer, abends tanzt sie.', 'Der größte Hafen im Westen. Hier tagt der Kapitänsrat, immer im Schatten.'),
('nebelterrassen', 'Nebelterrassen', 'dorf', 'kapitaensrat', -1000, 1275, 'insel', array['suedfruechte','korn']::text[], 11, 0, 0, 84, 55, 'fleissig', 'insel', 'Jeden Morgen hängt der Passat eine Wolke an den Hang, und die Leute fangen das Wasser mit Tüchern auf. Dann scheint wieder die Sonne.', 'Obst und Gemüse, das ganze Jahr.'),
('mandelgrund', 'Mandelgrund', 'dorf', 'kapitaensrat', -890, 1865, 'insel', array['suedfruechte','weide']::text[], 10, 0, 0, 76, 54, 'bedaechtig', 'insel', 'Wenn die Mandeln blühen, ist das ganze Tal rosa und weiß. Dann arbeitet hier eine Woche lang keiner, und keiner entschuldigt sich.', 'Mandeln, Ziegenkäse und Öl.'),
('zitronenbucht', 'Zitronenbucht', 'dorf', 'kapitaensrat', -625, 1950, 'insel', array['suedfruechte','fischerei']::text[], 10, 0, 1, 72, 56, 'traege', 'insel', 'Man riecht das Dorf, bevor man es sieht. Die Bäume tragen Blüten und Früchte zugleich, als könnten sie sich nicht entscheiden.', 'Zitronen für jedes Schiff, das lange unterwegs ist.'),
('aschreben', 'Aschreben', 'dorf', 'kapitaensrat', -470, 1120, 'insel', array['suesswein','wein']::text[], 9, 0, 0, 64, 57, 'fleissig', 'insel', 'Jede Rebe steht allein in einer Mulde aus schwarzer Asche, mit einer kleinen Mauer gegen den Wind. Von oben sieht es aus, als hätte der Boden Sommersprossen.', 'Der süße Wein, den die Höfe am Festland „Sonne im Fass“ nennen.'),
('purpurstrand', 'Purpurstrand', 'dorf', 'kapitaensrat', -235, 1500, 'insel', array['purpur','fischerei']::text[], 9, 0, 0, 62, 55, 'stolz', 'insel', 'Vor den Häusern stehen Bottiche, und wer hier arbeitet, hat rote Hände, sein Leben lang. Sie sind stolz darauf.', 'Roter Farbstoff aus Flechten und Schildläusen, so teuer wie Silber.'),
('lorbeerhain', 'Lorbeerhain', 'dorf', 'kapitaensrat', -1215, 2155, 'insel', array['holz','kraeuter']::text[], 8, 0, 0, 52, 52, 'bedaechtig', 'insel', 'Ein Dorf unter Bäumen, die schon alt waren, als noch kein Schiff kam. Von einem Hang zum anderen verständigen sie sich mit Pfiffen.', 'Das einzige gute Bauholz der Inseln.'),
('klippennest', 'Klippennest', 'burg', 'freibeuter', -1040, 2540, 'insel', array['burg','hafen']::text[], 12, 2, 3, 260, 54, 'zerstritten', 'insel', 'Eine Festung, zusammengesetzt aus drei gestrandeten Schiffen und sehr viel Felsen. Über dem Tor hängt ein Steuerrad, das sich bei Sturm dreht.', 'Unterschlupf von Käpten Jorna Dreifinger.'),
('hakenbucht', 'Hakenbucht', 'dorf', 'freibeuter', -900, 2450, 'insel', array['werft','fischerei']::text[], 10, 1, 0, 88, 49, 'fleissig', 'insel', 'Die Bucht hat die Form eines Angelhakens, und wer hineinsegelt, ohne eingeladen zu sein, merkt schnell, warum.', 'Hier werden schnelle Schiffe gebaut und langsame ausgeschlachtet.'),
('rumpfheim', 'Rumpfheim', 'dorf', 'freibeuter', -500, 2540, 'insel', array['holz','fischerei']::text[], 9, 0, 1, 66, 47, 'zerstritten', 'insel', 'Alle Häuser sind umgedrehte Schiffsrümpfe. Wenn es regnet, klopft es hohl, und die Kinder schlafen davon besser.', 'Ausguck nach Osten, zur Küste von Salzwacht.'),
('schlupfloch', 'Schlupfloch', 'dorf', 'freibeuter', -1375, 1535, 'insel', array['markt','fischerei']::text[], 9, 1, 0, 70, 51, 'traege', 'insel', 'Auf der Rückseite des Feuerhaupts, wo der Kapitänsrat nicht gern nachsieht. Hier fragt niemand, woher die Ware kommt.', 'Der Markt, auf dem man seine gestohlenen Sachen zurückkaufen kann.'),
('teerfass', 'Teerfass', 'dorf', 'freibeuter', -300, 985, 'insel', array['kohle','fischerei']::text[], 8, 0, 1, 54, 46, 'fleissig', 'insel', 'Schwarzer Strand, schwarze Hütten, schwarze Kessel. Nur die Wäsche ist bunt, denn die stammt aus vielen Häfen.', 'Teer und Takelage für alle, die schnell weg müssen.'),
('salzauge', 'Salzauge', 'dorf', 'frei', -1290, 950, 'insel', array['salzgarten','salz']::text[], 7, 0, 0, 44, 50, 'bedaechtig', 'insel', 'Ein Dorf am Rand eines Kraters, in dem das Meer steht und glitzert. Die Salzbauern gehen barfuß und reden leise, weil das Echo alles weitersagt.', 'Salz, so fein wie Mehl.'),
('duenenruh', 'Dünenruh', 'dorf', 'frei', -335, 1745, 'insel', array['fischerei','weide']::text[], 7, 0, 0, 42, 51, 'traege', 'insel', 'Vier Straßen aus Sand, und jeden Morgen liegen sie woanders. Die Leute hier haben es aufgegeben, sich darüber zu ärgern.', 'Fisch, Ruhe und der beste Schlaf der Welt.'),
('heisse_quellen', 'Heiße Quellen', 'sonder', 'kapitaensrat', -790, 2125, 'insel', array['quelle']::text[], 1, 0, 0, 3, 45, null, null, 'Drei Becken im Lavagestein, jedes ein wenig wärmer als das davor. Jemand hat Zitronenscheiben ins mittlere gelegt.', 'Hier wäscht man sich die Reise ab und manchmal auch den Kummer.'),
('goldstrand', 'Goldstrand', 'sonder', 'frei', -239, 1622, 'insel', array['strand']::text[], 0, 0, 0, 0, 45, null, null, 'Ein Strand, so lang, dass man das Ende nur ahnt. Das Wasser ist warm und hell, und die Palmen stehen genau dort, wo man Schatten braucht.', 'Zum Nichtstun. Mehr braucht es nicht.'),
('bunter_markt', 'Bunter Markt', 'sonder', 'kapitaensrat', -1165, 1660, 'insel', array['inselmarkt','markt']::text[], 2, 0, 0, 9, 45, null, null, 'Purpurtuch flattert zwischen den Pfosten, Zitronen rollen über den Tisch, und die Händlerin kostet ihren Süßwein lieber einmal zu oft.', 'Auf den Inseln fehlt Holz. Wer welches bringt, macht hier gute Geschäfte.'),
('lavaroehre', 'Die Lavaröhre', 'sonder', 'kapitaensrat', -557, 1186, 'insel', array['lavahoehle']::text[], 0, 0, 0, 0, 45, null, null, 'Ein Tunnel, den die Lava gegraben hat, rund wie ein Fass und tausend Schritte lang. Am Ende liegt ein stiller Teich, so klar, dass man ihn für ein Loch hält.', 'Man geht leise hinein und noch leiser wieder heraus.'),
('kraterrand', 'Kraterrand am Feuerhaupt', 'sonder', 'kapitaensrat', -1031, 1480, 'insel', array['krater']::text[], 0, 0, 0, 0, 45, null, null, 'Oben liegt Schnee, unten blühen die Mandeln, und dazwischen dampft der Berg aus kleinen Ritzen. Über den Wolken ist es still.', 'Von hier sieht man alle Inseln auf einmal.'),
('schwarzer_strand', 'Schwarzer Strand', 'sonder', 'frei', -411, 2570, 'insel', array['schwarzstrand']::text[], 0, 0, 0, 0, 45, null, null, 'Der Sand ist schwarz und funkelt, als hätte jemand die Nacht gemahlen. Wenn die Welle zurückläuft, klingen die Steine wie ein Beutel Münzen.', 'Was hier antreibt, gehört dem, der es findet.'),
('alter_lorbeer', 'Der älteste Lorbeer', 'sonder', 'kapitaensrat', -1315, 2085, 'insel', array['baum']::text[], 0, 0, 0, 0, 45, null, null, 'Ein Baum mit elf Stämmen aus einer Wurzel. In seinem Schatten ist es kühl, selbst wenn draußen die Steine heiß sind.', 'Hier werden auf Lorbeerau alle Hochzeiten gefeiert.'),
('gallionsfigur', 'Die hölzerne Dame', 'sonder', 'freibeuter', -1130, 2440, 'insel', array['wrack']::text[], 0, 0, 0, 0, 45, null, null, 'Ein Bug ragt aus den Felsen, und daran eine Galionsfigur, der jemand jedes Jahr die Lippen nachmalt.', 'Die Freibeuter grüßen sie, bevor sie auslaufen.')
on conflict (id) do nothing;
update public.welt_reiche set sitz = case id when 'kapitaensrat' then 'sonnhafen' else 'klippennest' end where id in ('kapitaensrat', 'freibeuter') and sitz is null;
insert into public.welt_wege (a, b, typ, herkunft, laenge, umweg, halte) values
('nebelterrassen', 'sonnhafen', 'land', 'grund', 335.149, 1.310, '[]'::jsonb),
('schlupfloch', 'sonnhafen', 'land', 'grund', 372.626, 1.074, '[]'::jsonb),
('bunter_markt', 'sonnhafen', 'pfad', 'grund', 162.865, 1.045, '[]'::jsonb),
('kraterrand', 'sonnhafen', 'pfad', 'grund', 131.685, 1.009, '[]'::jsonb),
('mandelgrund', 'zitronenbucht', 'land', 'grund', 278.298, 1.028, '[]'::jsonb),
('heisse_quellen', 'zitronenbucht', 'pfad', 'grund', 240.520, 1.025, '[]'::jsonb),
('aschreben', 'teerfass', 'land', 'grund', 217.083, 1.024, '[]'::jsonb),
('aschreben', 'lavaroehre', 'pfad', 'grund', 109.202, 1.016, '[]'::jsonb),
('duenenruh', 'purpurstrand', 'land', 'grund', 264.622, 1.061, '[]'::jsonb),
('goldstrand', 'purpurstrand', 'pfad', 'grund', 122.066, 1.007, '[]'::jsonb),
('alter_lorbeer', 'lorbeerhain', 'pfad', 'grund', 122.066, 1.205, '[]'::jsonb),
('hakenbucht', 'klippennest', 'land', 'grund', 166.433, 1.355, '[]'::jsonb),
('gallionsfigur', 'klippennest', 'pfad', 'grund', 134.536, 1.399, '[]'::jsonb),
('rumpfheim', 'schwarzer_strand', 'pfad', 'grund', 93.920, 1.004, '[]'::jsonb)
on conflict (a, b) do nothing;
insert into public.welt_querfeld (a, b, gewaesser) values
('leuchtturm', 'sonnhafen', 'meer'),
('moewenkap', 'sonnhafen', 'meer'),
('salzwacht', 'sonnhafen', 'meer'),
('sonnhafen', 'v71', 'meer'),
('sonnhafen', 'teerhafen', 'meer'),
('sonnhafen', 'zitronenbucht', 'meer'),
('sonnhafen', 'teerfass', 'meer'),
('leuchtturm', 'nebelterrassen', 'meer'),
('moewenkap', 'nebelterrassen', 'meer'),
('nebelterrassen', 'salzwacht', 'meer'),
('nebelterrassen', 'v71', 'meer'),
('kienrode', 'nebelterrassen', 'meer'),
('nebelterrassen', 'teerhafen', 'meer'),
('nebelterrassen', 'zitronenbucht', 'meer'),
('nebelterrassen', 'purpurstrand', 'meer'),
('nebelterrassen', 'rumpfheim', 'meer'),
('nebelterrassen', 'teerfass', 'meer'),
('nebelterrassen', 'salzauge', 'meer'),
('nebelterrassen', 'schwarzer_strand', 'meer'),
('hohler_baum', 'mandelgrund', 'meer'),
('leuchtturm', 'mandelgrund', 'meer'),
('mandelgrund', 'moewenkap', 'meer'),
('mandelgrund', 'salzwacht', 'meer'),
('mandelgrund', 'v71', 'meer'),
('mandelgrund', 'sandwerder', 'meer'),
('mandelgrund', 'teerhafen', 'meer'),
('mandelgrund', 'sonnhafen', 'meer'),
('mandelgrund', 'nebelterrassen', 'meer'),
('mandelgrund', 'purpurstrand', 'meer'),
('mandelgrund', 'rumpfheim', 'meer'),
('mandelgrund', 'schlupfloch', 'meer'),
('mandelgrund', 'teerfass', 'meer'),
('mandelgrund', 'salzauge', 'meer'),
('mandelgrund', 'schwarzer_strand', 'meer'),
('foehrenbach', 'zitronenbucht', 'meer'),
('hirtenrast', 'zitronenbucht', 'meer'),
('hohler_baum', 'zitronenbucht', 'meer'),
('leuchtturm', 'zitronenbucht', 'meer'),
('moewenkap', 'zitronenbucht', 'meer'),
('pilzlichtung', 'zitronenbucht', 'meer'),
('salzwacht', 'zitronenbucht', 'meer'),
('tangfurt', 'zitronenbucht', 'meer'),
('v71', 'zitronenbucht', 'meer'),
('sandwerder', 'zitronenbucht', 'meer'),
('teerhafen', 'zitronenbucht', 'meer'),
('alte_mine', 'aschreben', 'meer'),
('aschreben', 'birkenrode', 'meer'),
('aschreben', 'foehrenbach', 'meer'),
('aschreben', 'hohler_baum', 'meer'),
('aschreben', 'leuchtturm', 'meer'),
('aschreben', 'moewenkap', 'meer'),
('aschreben', 'pilzlichtung', 'meer'),
('aschreben', 'rabenfels', 'meer'),
('aschreben', 'salzwacht', 'meer'),
('aschreben', 'v71', 'meer'),
('aschreben', 'haselgrund', 'meer'),
('aschreben', 'kienrode', 'meer'),
('aschreben', 'sandwerder', 'meer'),
('aschreben', 'teerhafen', 'meer'),
('aschreben', 'sonnhafen', 'meer'),
('aschreben', 'nebelterrassen', 'meer'),
('aschreben', 'mandelgrund', 'meer'),
('aschreben', 'zitronenbucht', 'meer'),
('aschreben', 'purpurstrand', 'meer'),
('aschreben', 'lorbeerhain', 'meer'),
('aschreben', 'klippennest', 'meer'),
('aschreben', 'hakenbucht', 'meer'),
('aschreben', 'rumpfheim', 'meer'),
('aschreben', 'schlupfloch', 'meer'),
('aschreben', 'salzauge', 'meer'),
('aschreben', 'duenenruh', 'meer'),
('aschreben', 'heisse_quellen', 'meer'),
('aschreben', 'goldstrand', 'meer'),
('aschreben', 'bunter_markt', 'meer'),
('aschreben', 'kraterrand', 'meer'),
('aschreben', 'schwarzer_strand', 'meer'),
('aschreben', 'gallionsfigur', 'meer'),
('alte_mine', 'purpurstrand', 'meer'),
('birkenrode', 'purpurstrand', 'meer'),
('butterau', 'purpurstrand', 'meer'),
('foehrenbach', 'purpurstrand', 'meer'),
('hirtenrast', 'purpurstrand', 'meer'),
('hohler_baum', 'purpurstrand', 'meer'),
('leuchtturm', 'purpurstrand', 'meer'),
('moewenkap', 'purpurstrand', 'meer'),
('pilzlichtung', 'purpurstrand', 'meer'),
('purpurstrand', 'rabenfels', 'meer'),
('purpurstrand', 'salzwacht', 'meer'),
('purpurstrand', 'tangfurt', 'meer'),
('purpurstrand', 'v71', 'meer'),
('haselgrund', 'purpurstrand', 'meer'),
('kienrode', 'purpurstrand', 'meer'),
('purpurstrand', 'sandwerder', 'meer'),
('purpurstrand', 'teerhafen', 'meer'),
('purpurstrand', 'sonnhafen', 'meer'),
('purpurstrand', 'zitronenbucht', 'meer'),
('purpurstrand', 'rumpfheim', 'meer'),
('purpurstrand', 'schlupfloch', 'meer'),
('purpurstrand', 'teerfass', 'meer'),
('purpurstrand', 'salzauge', 'meer'),
('purpurstrand', 'schwarzer_strand', 'meer'),
('leuchtturm', 'lorbeerhain', 'meer'),
('lorbeerhain', 'sonnhafen', 'meer'),
('lorbeerhain', 'nebelterrassen', 'meer'),
('lorbeerhain', 'mandelgrund', 'meer'),
('lorbeerhain', 'zitronenbucht', 'meer'),
('lorbeerhain', 'purpurstrand', 'meer'),
('lorbeerhain', 'rumpfheim', 'meer'),
('lorbeerhain', 'schlupfloch', 'meer'),
('lorbeerhain', 'teerfass', 'meer'),
('lorbeerhain', 'salzauge', 'meer'),
('lorbeerhain', 'schwarzer_strand', 'meer'),
('klippennest', 'leuchtturm', 'meer'),
('klippennest', 'sandwerder', 'meer'),
('klippennest', 'sonnhafen', 'meer'),
('klippennest', 'nebelterrassen', 'meer'),
('klippennest', 'mandelgrund', 'meer'),
('klippennest', 'zitronenbucht', 'meer'),
('klippennest', 'purpurstrand', 'meer'),
('klippennest', 'lorbeerhain', 'meer'),
('klippennest', 'rumpfheim', 'meer'),
('klippennest', 'schlupfloch', 'meer'),
('klippennest', 'teerfass', 'meer'),
('klippennest', 'salzauge', 'meer'),
('klippennest', 'lavaroehre', 'meer'),
('klippennest', 'kraterrand', 'meer'),
('klippennest', 'schwarzer_strand', 'meer'),
('hakenbucht', 'leuchtturm', 'meer'),
('hakenbucht', 'salzwacht', 'meer'),
('hakenbucht', 'sandwerder', 'meer'),
('hakenbucht', 'teerhafen', 'meer'),
('hakenbucht', 'sonnhafen', 'meer'),
('hakenbucht', 'nebelterrassen', 'meer'),
('hakenbucht', 'mandelgrund', 'meer'),
('hakenbucht', 'zitronenbucht', 'meer'),
('hakenbucht', 'purpurstrand', 'meer'),
('hakenbucht', 'lorbeerhain', 'meer'),
('hakenbucht', 'rumpfheim', 'meer'),
('hakenbucht', 'schlupfloch', 'meer'),
('hakenbucht', 'teerfass', 'meer'),
('hakenbucht', 'salzauge', 'meer'),
('hakenbucht', 'heisse_quellen', 'meer'),
('hakenbucht', 'lavaroehre', 'meer'),
('hakenbucht', 'kraterrand', 'meer'),
('hakenbucht', 'schwarzer_strand', 'meer'),
('hirtenrast', 'rumpfheim', 'meer'),
('hohler_baum', 'rumpfheim', 'meer'),
('leuchtturm', 'rumpfheim', 'meer'),
('moewenkap', 'rumpfheim', 'meer'),
('reusenwinkel', 'rumpfheim', 'meer'),
('rumpfheim', 'salzwacht', 'meer'),
('rumpfheim', 'tangfurt', 'meer'),
('rumpfheim', 'sandwerder', 'meer'),
('rumpfheim', 'teerhafen', 'meer'),
('rumpfheim', 'sonnhafen', 'meer'),
('rumpfheim', 'zitronenbucht', 'meer'),
('rumpfheim', 'schlupfloch', 'meer'),
('rumpfheim', 'teerfass', 'meer'),
('rumpfheim', 'salzauge', 'meer'),
('leuchtturm', 'schlupfloch', 'meer'),
('schlupfloch', 'zitronenbucht', 'meer'),
('schlupfloch', 'teerfass', 'meer'),
('schlupfloch', 'schwarzer_strand', 'meer'),
('alte_mine', 'teerfass', 'meer'),
('birkenrode', 'teerfass', 'meer'),
('foehrenbach', 'teerfass', 'meer'),
('hohler_baum', 'teerfass', 'meer'),
('leuchtturm', 'teerfass', 'meer'),
('moewenkap', 'teerfass', 'meer'),
('pilzlichtung', 'teerfass', 'meer'),
('rabenfels', 'teerfass', 'meer'),
('salzwacht', 'teerfass', 'meer'),
('teerfass', 'v71', 'meer'),
('haselgrund', 'teerfass', 'meer'),
('kienrode', 'teerfass', 'meer'),
('sandwerder', 'teerfass', 'meer'),
('teerfass', 'teerhafen', 'meer'),
('teerfass', 'zitronenbucht', 'meer'),
('moewenkap', 'salzauge', 'meer'),
('salzauge', 'sonnhafen', 'meer'),
('salzauge', 'zitronenbucht', 'meer'),
('salzauge', 'schlupfloch', 'meer'),
('salzauge', 'teerfass', 'meer'),
('alte_mine', 'duenenruh', 'meer'),
('birkenrode', 'duenenruh', 'meer'),
('butterau', 'duenenruh', 'meer'),
('duenenruh', 'foehrenbach', 'meer'),
('duenenruh', 'hirtenrast', 'meer'),
('duenenruh', 'hohler_baum', 'meer'),
('duenenruh', 'leuchtturm', 'meer'),
('duenenruh', 'moewenkap', 'meer'),
('duenenruh', 'pilzlichtung', 'meer'),
('duenenruh', 'salzwacht', 'meer'),
('duenenruh', 'tangfurt', 'meer'),
('duenenruh', 'v71', 'meer'),
('duenenruh', 'haselgrund', 'meer'),
('duenenruh', 'kienrode', 'meer'),
('duenenruh', 'sandwerder', 'meer'),
('duenenruh', 'teerhafen', 'meer'),
('duenenruh', 'sonnhafen', 'meer'),
('duenenruh', 'nebelterrassen', 'meer'),
('duenenruh', 'mandelgrund', 'meer'),
('duenenruh', 'zitronenbucht', 'meer'),
('duenenruh', 'lorbeerhain', 'meer'),
('duenenruh', 'klippennest', 'meer'),
('duenenruh', 'hakenbucht', 'meer'),
('duenenruh', 'rumpfheim', 'meer'),
('duenenruh', 'schlupfloch', 'meer'),
('duenenruh', 'teerfass', 'meer'),
('duenenruh', 'salzauge', 'meer'),
('duenenruh', 'heisse_quellen', 'meer'),
('duenenruh', 'lavaroehre', 'meer'),
('duenenruh', 'kraterrand', 'meer'),
('duenenruh', 'schwarzer_strand', 'meer'),
('duenenruh', 'gallionsfigur', 'meer'),
('heisse_quellen', 'hohler_baum', 'meer'),
('heisse_quellen', 'leuchtturm', 'meer'),
('heisse_quellen', 'moewenkap', 'meer'),
('heisse_quellen', 'salzwacht', 'meer'),
('heisse_quellen', 'tangfurt', 'meer'),
('heisse_quellen', 'v71', 'meer'),
('heisse_quellen', 'sandwerder', 'meer'),
('heisse_quellen', 'teerhafen', 'meer'),
('heisse_quellen', 'sonnhafen', 'meer'),
('heisse_quellen', 'nebelterrassen', 'meer'),
('heisse_quellen', 'purpurstrand', 'meer'),
('heisse_quellen', 'lorbeerhain', 'meer'),
('heisse_quellen', 'klippennest', 'meer'),
('heisse_quellen', 'rumpfheim', 'meer'),
('heisse_quellen', 'schlupfloch', 'meer'),
('heisse_quellen', 'teerfass', 'meer'),
('heisse_quellen', 'salzauge', 'meer'),
('heisse_quellen', 'lavaroehre', 'meer'),
('heisse_quellen', 'kraterrand', 'meer'),
('heisse_quellen', 'schwarzer_strand', 'meer'),
('alte_mine', 'goldstrand', 'meer'),
('birkenrode', 'goldstrand', 'meer'),
('butterau', 'goldstrand', 'meer'),
('foehrenbach', 'goldstrand', 'meer'),
('goldstrand', 'hirtenrast', 'meer'),
('goldstrand', 'hohler_baum', 'meer'),
('goldstrand', 'leuchtturm', 'meer'),
('goldstrand', 'moewenkap', 'meer'),
('goldstrand', 'pilzlichtung', 'meer'),
('goldstrand', 'rabenfels', 'meer'),
('goldstrand', 'ruine_hang', 'meer'),
('goldstrand', 'salzwacht', 'meer'),
('goldstrand', 'tangfurt', 'meer'),
('goldstrand', 'v71', 'meer'),
('goldstrand', 'haselgrund', 'meer'),
('goldstrand', 'kienrode', 'meer'),
('goldstrand', 'sandwerder', 'meer'),
('goldstrand', 'teerhafen', 'meer'),
('goldstrand', 'sonnhafen', 'meer'),
('goldstrand', 'nebelterrassen', 'meer'),
('goldstrand', 'mandelgrund', 'meer'),
('goldstrand', 'zitronenbucht', 'meer'),
('goldstrand', 'lorbeerhain', 'meer'),
('goldstrand', 'klippennest', 'meer'),
('goldstrand', 'hakenbucht', 'meer'),
('goldstrand', 'rumpfheim', 'meer'),
('goldstrand', 'schlupfloch', 'meer'),
('goldstrand', 'teerfass', 'meer'),
('goldstrand', 'salzauge', 'meer'),
('goldstrand', 'heisse_quellen', 'meer'),
('goldstrand', 'lavaroehre', 'meer'),
('goldstrand', 'kraterrand', 'meer'),
('goldstrand', 'schwarzer_strand', 'meer'),
('bunter_markt', 'leuchtturm', 'meer'),
('bunter_markt', 'moewenkap', 'meer'),
('bunter_markt', 'salzwacht', 'meer'),
('bunter_markt', 'teerhafen', 'meer'),
('bunter_markt', 'mandelgrund', 'meer'),
('bunter_markt', 'zitronenbucht', 'meer'),
('bunter_markt', 'purpurstrand', 'meer'),
('bunter_markt', 'lorbeerhain', 'meer'),
('bunter_markt', 'klippennest', 'meer'),
('bunter_markt', 'hakenbucht', 'meer'),
('bunter_markt', 'rumpfheim', 'meer'),
('bunter_markt', 'teerfass', 'meer'),
('bunter_markt', 'salzauge', 'meer'),
('bunter_markt', 'duenenruh', 'meer'),
('bunter_markt', 'heisse_quellen', 'meer'),
('bunter_markt', 'goldstrand', 'meer'),
('bunter_markt', 'lavaroehre', 'meer'),
('bunter_markt', 'schwarzer_strand', 'meer'),
('bunter_markt', 'gallionsfigur', 'meer'),
('alte_mine', 'lavaroehre', 'meer'),
('birkenrode', 'lavaroehre', 'meer'),
('foehrenbach', 'lavaroehre', 'meer'),
('hohler_baum', 'lavaroehre', 'meer'),
('lavaroehre', 'leuchtturm', 'meer'),
('lavaroehre', 'moewenkap', 'meer'),
('lavaroehre', 'pilzlichtung', 'meer'),
('lavaroehre', 'salzwacht', 'meer'),
('lavaroehre', 'v71', 'meer'),
('haselgrund', 'lavaroehre', 'meer'),
('kienrode', 'lavaroehre', 'meer'),
('lavaroehre', 'sandwerder', 'meer'),
('lavaroehre', 'teerhafen', 'meer'),
('lavaroehre', 'sonnhafen', 'meer'),
('lavaroehre', 'nebelterrassen', 'meer'),
('lavaroehre', 'mandelgrund', 'meer'),
('lavaroehre', 'zitronenbucht', 'meer'),
('lavaroehre', 'purpurstrand', 'meer'),
('lavaroehre', 'lorbeerhain', 'meer'),
('lavaroehre', 'rumpfheim', 'meer'),
('lavaroehre', 'schlupfloch', 'meer'),
('lavaroehre', 'salzauge', 'meer'),
('lavaroehre', 'schwarzer_strand', 'meer'),
('kraterrand', 'leuchtturm', 'meer'),
('kraterrand', 'moewenkap', 'meer'),
('kraterrand', 'salzwacht', 'meer'),
('kraterrand', 'v71', 'meer'),
('kraterrand', 'teerhafen', 'meer'),
('kraterrand', 'mandelgrund', 'meer'),
('kraterrand', 'zitronenbucht', 'meer'),
('kraterrand', 'purpurstrand', 'meer'),
('kraterrand', 'lorbeerhain', 'meer'),
('kraterrand', 'rumpfheim', 'meer'),
('kraterrand', 'teerfass', 'meer'),
('kraterrand', 'salzauge', 'meer'),
('kraterrand', 'lavaroehre', 'meer'),
('kraterrand', 'schwarzer_strand', 'meer'),
('hirtenrast', 'schwarzer_strand', 'meer'),
('hohler_baum', 'schwarzer_strand', 'meer'),
('leuchtturm', 'schwarzer_strand', 'meer'),
('moewenkap', 'schwarzer_strand', 'meer'),
('reusenwinkel', 'schwarzer_strand', 'meer'),
('salzwacht', 'schwarzer_strand', 'meer'),
('schwarzer_strand', 'tangfurt', 'meer'),
('sandwerder', 'schwarzer_strand', 'meer'),
('schwarzer_strand', 'teerhafen', 'meer'),
('schwarzer_strand', 'sonnhafen', 'meer'),
('schwarzer_strand', 'zitronenbucht', 'meer'),
('schwarzer_strand', 'teerfass', 'meer'),
('alter_lorbeer', 'leuchtturm', 'meer'),
('alter_lorbeer', 'sonnhafen', 'meer'),
('alter_lorbeer', 'nebelterrassen', 'meer'),
('alter_lorbeer', 'mandelgrund', 'meer'),
('alter_lorbeer', 'zitronenbucht', 'meer'),
('alter_lorbeer', 'aschreben', 'meer'),
('alter_lorbeer', 'purpurstrand', 'meer'),
('alter_lorbeer', 'klippennest', 'meer'),
('alter_lorbeer', 'hakenbucht', 'meer'),
('alter_lorbeer', 'rumpfheim', 'meer'),
('alter_lorbeer', 'schlupfloch', 'meer'),
('alter_lorbeer', 'teerfass', 'meer'),
('alter_lorbeer', 'salzauge', 'meer'),
('alter_lorbeer', 'duenenruh', 'meer'),
('alter_lorbeer', 'heisse_quellen', 'meer'),
('alter_lorbeer', 'goldstrand', 'meer'),
('alter_lorbeer', 'bunter_markt', 'meer'),
('alter_lorbeer', 'lavaroehre', 'meer'),
('alter_lorbeer', 'kraterrand', 'meer'),
('alter_lorbeer', 'schwarzer_strand', 'meer'),
('alter_lorbeer', 'gallionsfigur', 'meer'),
('gallionsfigur', 'leuchtturm', 'meer'),
('gallionsfigur', 'sandwerder', 'meer'),
('gallionsfigur', 'sonnhafen', 'meer'),
('gallionsfigur', 'nebelterrassen', 'meer'),
('gallionsfigur', 'mandelgrund', 'meer'),
('gallionsfigur', 'zitronenbucht', 'meer'),
('gallionsfigur', 'purpurstrand', 'meer'),
('gallionsfigur', 'lorbeerhain', 'meer'),
('gallionsfigur', 'rumpfheim', 'meer'),
('gallionsfigur', 'schlupfloch', 'meer'),
('gallionsfigur', 'teerfass', 'meer'),
('gallionsfigur', 'salzauge', 'meer'),
('gallionsfigur', 'heisse_quellen', 'meer'),
('gallionsfigur', 'goldstrand', 'meer'),
('gallionsfigur', 'lavaroehre', 'meer'),
('gallionsfigur', 'kraterrand', 'meer'),
('gallionsfigur', 'schwarzer_strand', 'meer')
on conflict (a, b) do nothing;
-- Seereisen: Kosten je Paar (zu Fuß zur nächsten Fluss- oder Küstenstelle, Boot, über See). winter = ohne zugefrorene Flüsse
create table if not exists public.welt_seewege (a text not null references public.welt_orte(id), b text not null references public.welt_orte(id), kab int not null, kba int not null, winter boolean not null, primary key (a, b, winter), check (a < b));
alter table public.welt_seewege enable row level security;
revoke all on public.welt_seewege from anon, authenticated;
insert into public.welt_seewege (a, b, kab, kba, winter) select split_part(z, ' ', 1), split_part(z, ' ', 2), split_part(z, ' ', 3)::int, split_part(z, ' ', 4)::int, split_part(z, ' ', 5) = '1' from regexp_split_to_table($see$adelheidsburg moewenwarft 2431 3440 0
adelheidsburg sonnhafen 4680 5689 0
adelheidsburg nebelterrassen 4973 5977 0
adelheidsburg mandelgrund 4692 5710 0
adelheidsburg zitronenbucht 4416 5425 0
adelheidsburg aschreben 4708 5717 0
adelheidsburg purpurstrand 4417 5420 0
adelheidsburg lorbeerhain 4649 5659 0
adelheidsburg klippennest 4525 5535 0
adelheidsburg hakenbucht 4470 5479 0
adelheidsburg rumpfheim 4349 5366 0
adelheidsburg schlupfloch 4945 5963 0
adelheidsburg teerfass 4697 5706 0
adelheidsburg salzauge 5092 6101 0
adelheidsburg duenenruh 4300 5309 0
adelheidsburg heisse_quellen 4509 5512 0
adelheidsburg goldstrand 4327 5330 0
adelheidsburg bunter_markt 4860 5878 0
adelheidsburg lavaroehre 4732 5742 0
adelheidsburg kraterrand 4805 5814 0
adelheidsburg schwarzer_strand 4134 5144 0
adelheidsburg alter_lorbeer 5001 6018 0
adelheidsburg gallionsfigur 4691 5708 0
alte_mine moewenwarft 4178 4651 0
alte_mine sonnhafen 1751 2224 0
alte_mine nebelterrassen 1817 2284 0
alte_mine mandelgrund 1764 2245 0
alte_mine zitronenbucht 1504 1977 0
alte_mine aschreben 1465 1938 0
alte_mine purpurstrand 1227 1700 0
alte_mine lorbeerhain 1878 2351 0
alte_mine klippennest 1887 2360 0
alte_mine hakenbucht 1740 2213 0
alte_mine rumpfheim 1808 2289 0
alte_mine schlupfloch 2017 2498 0
alte_mine teerfass 1420 1892 0
alte_mine salzauge 1935 2408 0
alte_mine duenenruh 1310 1791 0
alte_mine heisse_quellen 1710 2182 0
alte_mine goldstrand 1201 1673 0
alte_mine bunter_markt 1909 2390 0
alte_mine lavaroehre 1553 2026 0
alte_mine kraterrand 1827 2308 0
alte_mine schwarzer_strand 1558 2031 0
alte_mine alter_lorbeer 2106 2587 0
alte_mine gallionsfigur 1920 2401 0
beerenhang moewenwarft 3837 4820 0
beerenhang sonnhafen 3295 4279 0
beerenhang nebelterrassen 3589 4567 0
beerenhang mandelgrund 3308 4300 0
beerenhang zitronenbucht 3032 4015 0
aschreben beerenhang 4307 3323 0
beerenhang purpurstrand 3032 4010 0
beerenhang lorbeerhain 3265 4248 0
beerenhang klippennest 3141 4125 0
beerenhang hakenbucht 3086 4069 0
beerenhang rumpfheim 2964 3956 0
beerenhang schlupfloch 3561 4552 0
beerenhang teerfass 3313 4296 0
beerenhang salzauge 3708 4691 0
beerenhang duenenruh 2915 3899 0
beerenhang heisse_quellen 3125 4102 0
beerenhang goldstrand 2943 3920 0
beerenhang bunter_markt 3476 4468 0
beerenhang lavaroehre 3348 4332 0
beerenhang kraterrand 3421 4404 0
beerenhang schwarzer_strand 2750 3734 0
alter_lorbeer beerenhang 4608 3616 0
beerenhang gallionsfigur 3307 4298 0
binsenhain moewenwarft 1905 2078 0
binsenhain sonnhafen 3200 3373 0
binsenhain nebelterrassen 3494 3661 0
binsenhain mandelgrund 3212 3394 0
binsenhain zitronenbucht 2936 3109 0
aschreben binsenhain 3401 3228 0
binsenhain purpurstrand 2937 3104 0
binsenhain lorbeerhain 3170 3343 0
binsenhain klippennest 3046 3219 0
binsenhain hakenbucht 2990 3163 0
binsenhain rumpfheim 2869 3050 0
binsenhain schlupfloch 3465 3647 0
binsenhain teerfass 3218 3391 0
binsenhain salzauge 3612 3785 0
binsenhain duenenruh 2820 2993 0
binsenhain heisse_quellen 3029 3196 0
binsenhain goldstrand 2847 3014 0
binsenhain bunter_markt 3381 3562 0
binsenhain lavaroehre 3253 3426 0
binsenhain kraterrand 3325 3498 0
binsenhain schwarzer_strand 2655 2828 0
alter_lorbeer binsenhain 3702 3521 0
binsenhain gallionsfigur 3211 3393 0
birkenrode moewenwarft 4475 4947 0
birkenrode sonnhafen 2048 2520 0
birkenrode nebelterrassen 2114 2580 0
birkenrode mandelgrund 2061 2541 0
birkenrode zitronenbucht 1801 2273 0
aschreben birkenrode 2234 1762 0
birkenrode purpurstrand 1524 1996 0
birkenrode lorbeerhain 2175 2647 0
birkenrode klippennest 2184 2656 0
birkenrode hakenbucht 2037 2509 0
birkenrode rumpfheim 2105 2585 0
birkenrode schlupfloch 2314 2794 0
birkenrode teerfass 1717 2189 0
birkenrode salzauge 2232 2704 0
birkenrode duenenruh 1607 2087 0
birkenrode heisse_quellen 2007 2479 0
birkenrode goldstrand 1498 1969 0
birkenrode bunter_markt 2206 2686 0
birkenrode lavaroehre 1850 2322 0
birkenrode kraterrand 2124 2604 0
birkenrode schwarzer_strand 1855 2327 0
alter_lorbeer birkenrode 2883 2403 0
birkenrode gallionsfigur 2217 2697 0
brandenstein moewenwarft 1528 2259 0
brandenstein sonnhafen 3776 4508 0
brandenstein nebelterrassen 4070 4796 0
brandenstein mandelgrund 3789 4529 0
brandenstein zitronenbucht 3513 4244 0
aschreben brandenstein 4536 3804 0
brandenstein purpurstrand 3514 4239 0
brandenstein lorbeerhain 3746 4478 0
brandenstein klippennest 3622 4354 0
brandenstein hakenbucht 3567 4298 0
brandenstein rumpfheim 3445 4185 0
brandenstein schlupfloch 4042 4782 0
brandenstein teerfass 3794 4525 0
brandenstein salzauge 4189 4920 0
brandenstein duenenruh 3396 4128 0
brandenstein heisse_quellen 3606 4331 0
brandenstein goldstrand 3424 4149 0
brandenstein bunter_markt 3957 4697 0
brandenstein lavaroehre 3829 4561 0
brandenstein kraterrand 3902 4633 0
brandenstein schwarzer_strand 3231 3963 0
alter_lorbeer brandenstein 4837 4097 0
brandenstein gallionsfigur 3788 4527 0
butterau moewenwarft 3201 3602 0
butterau sonnhafen 2660 3061 0
butterau nebelterrassen 2954 3349 0
butterau mandelgrund 2672 3082 0
butterau zitronenbucht 2396 2797 0
aschreben butterau 3089 2688 0
butterau purpurstrand 2397 2792 0
butterau lorbeerhain 2630 3031 0
butterau klippennest 2506 2907 0
butterau hakenbucht 2450 2851 0
butterau rumpfheim 2329 2738 0
butterau schlupfloch 2925 3335 0
butterau teerfass 2678 3078 0
butterau salzauge 3072 3473 0
butterau duenenruh 2280 2681 0
butterau heisse_quellen 2489 2884 0
butterau goldstrand 2307 2702 0
bunter_markt butterau 3250 2841 0
butterau lavaroehre 2713 3114 0
butterau kraterrand 2785 3186 0
butterau schwarzer_strand 2115 2516 0
alter_lorbeer butterau 3390 2981 0
butterau gallionsfigur 2671 3080 0
einsiedelei moewenwarft 3883 5005 0
einsiedelei sonnhafen 3341 4463 0
einsiedelei nebelterrassen 3635 4751 0
einsiedelei mandelgrund 3354 4484 0
einsiedelei zitronenbucht 3078 4200 0
aschreben einsiedelei 4491 3369 0
einsiedelei purpurstrand 3079 4195 0
einsiedelei lorbeerhain 3311 4433 0
einsiedelei klippennest 3187 4309 0
einsiedelei hakenbucht 3132 4253 0
einsiedelei rumpfheim 3011 4141 0
einsiedelei schlupfloch 3607 4737 0
einsiedelei teerfass 3359 4481 0
einsiedelei salzauge 3754 4876 0
duenenruh einsiedelei 4083 2962 0
einsiedelei heisse_quellen 3171 4287 0
einsiedelei goldstrand 2989 4105 0
bunter_markt einsiedelei 4652 3522 0
einsiedelei lavaroehre 3394 4516 0
einsiedelei kraterrand 3467 4589 0
einsiedelei schwarzer_strand 2796 3918 0
alter_lorbeer einsiedelei 4792 3662 0
einsiedelei gallionsfigur 3353 4483 0
eisgrund moewenwarft 4412 5072 0
eisgrund sonnhafen 1985 2645 0
eisgrund nebelterrassen 2050 2705 0
eisgrund mandelgrund 1997 2666 0
eisgrund zitronenbucht 1738 2398 0
aschreben eisgrund 2359 1699 0
eisgrund purpurstrand 1461 2121 0
eisgrund lorbeerhain 2112 2772 0
eisgrund klippennest 2121 2781 0
eisgrund hakenbucht 1974 2634 0
eisgrund rumpfheim 2041 2710 0
eisgrund schlupfloch 2251 2919 0
eisgrund teerfass 1653 2314 0
eisgrund salzauge 2169 2829 0
duenenruh eisgrund 2212 1543 0
eisgrund heisse_quellen 1943 2604 0
eisgrund goldstrand 1434 2094 0
bunter_markt eisgrund 2811 2142 0
eisgrund lavaroehre 1787 2447 0
eisgrund kraterrand 2060 2729 0
eisgrund schwarzer_strand 1792 2452 0
alter_lorbeer eisgrund 3008 2339 0
eisgrund gallionsfigur 2153 2822 0
erlenbruch moewenwarft 2978 3781 0
erlenbruch sonnhafen 2437 3240 0
erlenbruch nebelterrassen 2731 3528 0
erlenbruch mandelgrund 2449 3261 0
erlenbruch zitronenbucht 2173 2977 0
aschreben erlenbruch 3268 2465 0
erlenbruch purpurstrand 2174 2971 0
erlenbruch lorbeerhain 2407 3210 0
erlenbruch klippennest 2283 3086 0
erlenbruch hakenbucht 2227 3030 0
erlenbruch rumpfheim 2106 2918 0
erlenbruch schlupfloch 2702 3514 0
erlenbruch teerfass 2455 3258 0
erlenbruch salzauge 2849 3652 0
duenenruh erlenbruch 2860 2057 0
erlenbruch heisse_quellen 2266 3064 0
erlenbruch goldstrand 2084 2882 0
bunter_markt erlenbruch 3429 2618 0
erlenbruch lavaroehre 2490 3293 0
erlenbruch kraterrand 2562 3365 0
erlenbruch schwarzer_strand 1892 2695 0
alter_lorbeer erlenbruch 3569 2758 0
erlenbruch gallionsfigur 2448 3260 0
erzklamm moewenwarft 3101 4061 0
erzklamm sonnhafen 2560 3520 0
erzklamm nebelterrassen 2853 3807 0
erzklamm mandelgrund 2572 3540 0
erzklamm zitronenbucht 2296 3256 0
aschreben erzklamm 3548 2588 0
erzklamm purpurstrand 2297 3251 0
erzklamm lorbeerhain 2529 3489 0
erzklamm klippennest 2406 3365 0
erzklamm hakenbucht 2350 3310 0
erzklamm rumpfheim 2229 3197 0
erzklamm schlupfloch 2825 3793 0
erzklamm teerfass 2577 3537 0
erzklamm salzauge 2972 3932 0
duenenruh erzklamm 3140 2180 0
erzklamm heisse_quellen 2389 3343 0
erzklamm goldstrand 2207 3161 0
bunter_markt erzklamm 3709 2740 0
erzklamm lavaroehre 2613 3572 0
erzklamm kraterrand 2685 3645 0
erzklamm schwarzer_strand 2015 2974 0
alter_lorbeer erzklamm 3849 2881 0
erzklamm gallionsfigur 2571 3539 0
faehrhaus leuchtturm 1223 1246 0
faehrhaus leuchtturm 1272 1272 1
faehrhaus moewenkap 1738 1764 0
faehrhaus moewenkap 1788 1790 1
faehrhaus reusenwinkel 437 469 0
faehrhaus reusenwinkel 486 494 1
faehrhaus salzwacht 1631 1613 0
faehrhaus salzwacht 1644 1638 1
faehrhaus tangfurt 722 754 0
faehrhaus tangfurt 771 780 1
faehrhaus v71 2053 2076 0
faehrhaus v71 2102 2102 1
faehrhaus heuhagen 3174 3140 0
faehrhaus heuhagen 3072 3072 1
faehrhaus wehrhaven 2233 2125 0
faehrhaus wehrhaven 2270 2275 1
faehrhaus morgendeich 2521 2538 0
faehrhaus morgendeich 2536 2536 1
faehrhaus salzwiesen 1973 1996 0
faehrhaus salzwiesen 1988 1994 1
faehrhaus moewenwarft 2338 2361 0
faehrhaus moewenwarft 2353 2359 1
faehrhaus teerhafen 1601 1618 0
faehrhaus teerhafen 1650 1644 1
faehrhaus sonnhafen 1797 1820 0
faehrhaus sonnhafen 1846 1846 1
faehrhaus nebelterrassen 2091 2108 0
faehrhaus nebelterrassen 2140 2134 1
faehrhaus mandelgrund 1809 1841 0
faehrhaus mandelgrund 1858 1867 1
faehrhaus zitronenbucht 1533 1557 0
faehrhaus zitronenbucht 1582 1582 1
aschreben faehrhaus 1848 1825 0
aschreben faehrhaus 1874 1874 1
faehrhaus purpurstrand 1534 1551 0
faehrhaus purpurstrand 1583 1577 1
faehrhaus lorbeerhain 1767 1790 0
faehrhaus lorbeerhain 1816 1816 1
faehrhaus klippennest 1643 1666 0
faehrhaus klippennest 1692 1692 1
faehrhaus hakenbucht 1587 1610 0
faehrhaus hakenbucht 1636 1636 1
faehrhaus rumpfheim 1466 1498 0
faehrhaus rumpfheim 1515 1523 1
faehrhaus schlupfloch 2062 2094 0
faehrhaus schlupfloch 2111 2120 1
faehrhaus teerfass 1814 1838 0
faehrhaus teerfass 1864 1864 1
faehrhaus salzauge 2209 2232 0
faehrhaus salzauge 2258 2258 1
duenenruh faehrhaus 1440 1417 0
duenenruh faehrhaus 1466 1466 1
faehrhaus heisse_quellen 1626 1644 0
faehrhaus heisse_quellen 1675 1669 1
faehrhaus goldstrand 1444 1462 0
faehrhaus goldstrand 1493 1487 1
bunter_markt faehrhaus 2009 1977 0
bunter_markt faehrhaus 2035 2027 1
faehrhaus lavaroehre 1850 1873 0
faehrhaus lavaroehre 1899 1899 1
faehrhaus kraterrand 1922 1945 0
faehrhaus kraterrand 1971 1971 1
faehrhaus schwarzer_strand 1252 1275 0
faehrhaus schwarzer_strand 1301 1301 1
alter_lorbeer faehrhaus 2149 2118 0
alter_lorbeer faehrhaus 2175 2167 1
faehrhaus gallionsfigur 1808 1840 0
faehrhaus gallionsfigur 1857 1866 1
felsueberhang moewenwarft 1901 2879 0
felsueberhang sonnhafen 4150 5127 0
felsueberhang nebelterrassen 4443 5415 0
felsueberhang mandelgrund 4162 5148 0
felsueberhang zitronenbucht 3886 4864 0
aschreben felsueberhang 5155 4178 0
felsueberhang purpurstrand 3887 4859 0
felsueberhang lorbeerhain 4119 5097 0
felsueberhang klippennest 3995 4973 0
felsueberhang hakenbucht 3940 4917 0
felsueberhang rumpfheim 3819 4805 0
felsueberhang schlupfloch 4415 5401 0
felsueberhang teerfass 4167 5145 0
felsueberhang salzauge 4562 5540 0
duenenruh felsueberhang 4747 3770 0
felsueberhang heisse_quellen 3979 4951 0
felsueberhang goldstrand 3797 4769 0
bunter_markt felsueberhang 5316 4330 0
felsueberhang lavaroehre 4202 5180 0
felsueberhang kraterrand 4275 5252 0
felsueberhang schwarzer_strand 3605 4582 0
alter_lorbeer felsueberhang 5456 4471 0
felsueberhang gallionsfigur 4161 5147 0
foehrenbach moewenwarft 4006 4342 0
foehrenbach sonnhafen 1579 1915 0
foehrenbach nebelterrassen 1644 1974 0
foehrenbach mandelgrund 1591 1935 0
foehrenbach zitronenbucht 1332 1668 0
aschreben foehrenbach 1628 1292 0
foehrenbach purpurstrand 1054 1390 0
foehrenbach lorbeerhain 1706 2042 0
foehrenbach klippennest 1714 2050 0
foehrenbach hakenbucht 1568 1904 0
foehrenbach rumpfheim 1635 1980 0
foehrenbach schlupfloch 1845 2189 0
foehrenbach teerfass 1247 1583 0
foehrenbach salzauge 1763 2099 0
duenenruh foehrenbach 1482 1137 0
foehrenbach heisse_quellen 1537 1873 0
foehrenbach goldstrand 1028 1364 0
bunter_markt foehrenbach 2081 1736 0
foehrenbach lavaroehre 1381 1717 0
foehrenbach kraterrand 1654 1999 0
foehrenbach schwarzer_strand 1385 1721 0
alter_lorbeer foehrenbach 2277 1933 0
foehrenbach gallionsfigur 1747 2092 0
funkenkap moewenwarft 3273 4152 0
funkenkap sonnhafen 2732 3610 0
funkenkap nebelterrassen 3026 3898 0
funkenkap mandelgrund 2744 3631 0
funkenkap zitronenbucht 2468 3347 0
aschreben funkenkap 3638 2760 0
funkenkap purpurstrand 2469 3342 0
funkenkap lorbeerhain 2702 3580 0
funkenkap klippennest 2578 3456 0
funkenkap hakenbucht 2522 3401 0
funkenkap rumpfheim 2401 3288 0
funkenkap schlupfloch 2997 3884 0
funkenkap teerfass 2750 3628 0
funkenkap salzauge 3144 4023 0
duenenruh funkenkap 3230 2352 0
funkenkap heisse_quellen 2561 3434 0
funkenkap goldstrand 2379 3252 0
bunter_markt funkenkap 3799 2913 0
funkenkap lavaroehre 2785 3663 0
funkenkap kraterrand 2857 3736 0
funkenkap schwarzer_strand 2187 3065 0
alter_lorbeer funkenkap 3940 3053 0
funkenkap gallionsfigur 2743 3630 0
furtenau moewenwarft 2855 3492 0
furtenau sonnhafen 2314 2950 0
furtenau nebelterrassen 2607 3238 0
furtenau mandelgrund 2326 2971 0
furtenau zitronenbucht 2050 2687 0
aschreben furtenau 2978 2342 0
furtenau purpurstrand 2051 2682 0
furtenau lorbeerhain 2283 2920 0
furtenau klippennest 2159 2796 0
furtenau hakenbucht 2104 2741 0
furtenau rumpfheim 1983 2628 0
furtenau schlupfloch 2579 3224 0
furtenau teerfass 2331 2968 0
furtenau salzauge 2726 3363 0
duenenruh furtenau 2570 1934 0
furtenau heisse_quellen 2143 2774 0
furtenau goldstrand 1961 2592 0
bunter_markt furtenau 3139 2494 0
furtenau lavaroehre 2367 3003 0
furtenau kraterrand 2439 3076 0
furtenau schwarzer_strand 1769 2405 0
alter_lorbeer furtenau 3280 2635 0
furtenau gallionsfigur 2325 2970 0
ginsterhof moewenwarft 2816 3452 0
ginsterhof sonnhafen 2274 2911 0
ginsterhof nebelterrassen 2568 3198 0
ginsterhof mandelgrund 2287 2931 0
ginsterhof zitronenbucht 2011 2647 0
aschreben ginsterhof 2939 2302 0
ginsterhof purpurstrand 2011 2642 0
ginsterhof lorbeerhain 2244 2880 0
ginsterhof klippennest 2120 2756 0
ginsterhof hakenbucht 2064 2701 0
ginsterhof rumpfheim 1943 2588 0
ginsterhof schlupfloch 2540 3184 0
ginsterhof teerfass 2292 2928 0
ginsterhof salzauge 2687 3323 0
duenenruh ginsterhof 2531 1894 0
ginsterhof heisse_quellen 2103 2734 0
ginsterhof goldstrand 1922 2552 0
bunter_markt ginsterhof 3100 2455 0
ginsterhof lavaroehre 2327 2963 0
ginsterhof kraterrand 2399 3036 0
ginsterhof schwarzer_strand 1729 2365 0
alter_lorbeer ginsterhof 3240 2595 0
gallionsfigur ginsterhof 2930 2286 0
goldacker moewenwarft 2906 3441 0
goldacker sonnhafen 2365 2900 0
goldacker nebelterrassen 2658 3188 0
goldacker mandelgrund 2377 2920 0
goldacker zitronenbucht 2101 2636 0
aschreben goldacker 2928 2392 0
goldacker purpurstrand 2102 2631 0
goldacker lorbeerhain 2334 2869 0
goldacker klippennest 2210 2746 0
goldacker hakenbucht 2155 2690 0
goldacker rumpfheim 2034 2577 0
goldacker schlupfloch 2630 3173 0
goldacker teerfass 2382 2917 0
goldacker salzauge 2777 3312 0
duenenruh goldacker 2520 1985 0
goldacker heisse_quellen 2194 2723 0
goldacker goldstrand 2012 2541 0
bunter_markt goldacker 3089 2545 0
goldacker lavaroehre 2417 2953 0
goldacker kraterrand 2490 3025 0
goldacker schwarzer_strand 1819 2355 0
alter_lorbeer goldacker 3229 2686 0
gallionsfigur goldacker 2919 2376 0
grenzstein moewenwarft 3280 3903 0
grenzstein sonnhafen 2739 3362 0
grenzstein nebelterrassen 3033 3650 0
grenzstein mandelgrund 2751 3383 0
grenzstein zitronenbucht 2475 3098 0
aschreben grenzstein 3390 2767 0
grenzstein purpurstrand 2476 3093 0
grenzstein lorbeerhain 2709 3332 0
grenzstein klippennest 2585 3208 0
grenzstein hakenbucht 2529 3152 0
grenzstein rumpfheim 2408 3039 0
grenzstein schlupfloch 3004 3636 0
grenzstein teerfass 2757 3380 0
grenzstein salzauge 3151 3774 0
duenenruh grenzstein 2982 2359 0
grenzstein heisse_quellen 2568 3185 0
goldstrand grenzstein 3003 2386 0
bunter_markt grenzstein 3551 2920 0
grenzstein lavaroehre 2792 3415 0
grenzstein kraterrand 2864 3487 0
grenzstein schwarzer_strand 2194 2817 0
alter_lorbeer grenzstein 3691 3060 0
gallionsfigur grenzstein 3382 2750 0
hexenkate moewenwarft 1767 1862 0
hexenkate sonnhafen 3063 3158 0
hexenkate nebelterrassen 3356 3445 0
hexenkate mandelgrund 3075 3178 0
hexenkate zitronenbucht 2799 2894 0
aschreben hexenkate 3185 3091 0
hexenkate purpurstrand 2800 2889 0
hexenkate lorbeerhain 3032 3127 0
hexenkate klippennest 2908 3003 0
hakenbucht hexenkate 2948 2853 0
hexenkate rumpfheim 2732 2835 0
hexenkate schlupfloch 3328 3431 0
hexenkate teerfass 3080 3175 0
hexenkate salzauge 3475 3570 0
duenenruh hexenkate 2778 2683 0
heisse_quellen hexenkate 2981 2892 0
goldstrand hexenkate 2799 2710 0
bunter_markt hexenkate 3346 3243 0
hexenkate lavaroehre 3115 3210 0
hexenkate kraterrand 3188 3283 0
hexenkate schwarzer_strand 2518 2612 0
alter_lorbeer hexenkate 3487 3384 0
gallionsfigur hexenkate 3177 3074 0
hirtenrast moewenwarft 3445 3436 0
hirtenrast sonnhafen 2130 2122 0
hirtenrast nebelterrassen 2423 2409 0
hirtenrast mandelgrund 2142 2142 0
hirtenrast zitronenbucht 1866 1858 0
aschreben hirtenrast 2149 2158 0
hirtenrast purpurstrand 1867 1853 0
hirtenrast lorbeerhain 2100 2091 0
hirtenrast klippennest 1992 1992 0
hakenbucht hirtenrast 1912 1920 0
hirtenrast rumpfheim 1807 1816 0
hirtenrast schlupfloch 2395 2395 0
hirtenrast teerfass 2147 2139 0
hirtenrast salzauge 2542 2534 0
duenenruh hirtenrast 1742 1750 0
heisse_quellen hirtenrast 1945 1959 0
goldstrand hirtenrast 1763 1777 0
bunter_markt hirtenrast 2310 2310 0
hirtenrast lavaroehre 2183 2174 0
hirtenrast kraterrand 2255 2247 0
hirtenrast schwarzer_strand 1593 1593 0
alter_lorbeer hirtenrast 2451 2451 0
gallionsfigur hirtenrast 2141 2141 0
hochalm moewenwarft 3459 4661 0
hochalm sonnhafen 2918 4120 0
hochalm nebelterrassen 3211 4408 0
hochalm mandelgrund 2930 4141 0
hochalm zitronenbucht 2654 3856 0
aschreben hochalm 4148 2945 0
hochalm purpurstrand 2655 3851 0
hochalm lorbeerhain 2887 4090 0
hochalm klippennest 2763 3966 0
hakenbucht hochalm 3910 2708 0
hochalm rumpfheim 2587 3797 0
hochalm schlupfloch 3183 4394 0
hochalm teerfass 2935 4138 0
hochalm salzauge 3330 4532 0
duenenruh hochalm 3740 2538 0
heisse_quellen hochalm 3943 2747 0
goldstrand hochalm 3762 2565 0
bunter_markt hochalm 4309 3098 0
hochalm lavaroehre 2970 4173 0
hochalm kraterrand 3043 4245 0
hochalm schwarzer_strand 2372 3575 0
alter_lorbeer hochalm 4449 3238 0
gallionsfigur hochalm 4140 2929 0
hohler_baum moewenwarft 4144 4144 0
hohler_baum sonnhafen 1729 1729 0
hohler_baum nebelterrassen 1811 1805 0
hohler_baum mandelgrund 1741 1750 0
hohler_baum zitronenbucht 1482 1482 0
aschreben hohler_baum 1459 1459 0
hohler_baum purpurstrand 1221 1221 0
hohler_baum lorbeerhain 1856 1856 0
hohler_baum klippennest 1865 1865 0
hakenbucht hohler_baum 1718 1718 0
hohler_baum rumpfheim 1785 1794 0
hohler_baum schlupfloch 1995 2003 0
hohler_baum teerfass 1414 1414 0
hohler_baum salzauge 1929 1929 0
duenenruh hohler_baum 1296 1287 0
heisse_quellen hohler_baum 1687 1687 0
goldstrand hohler_baum 1178 1178 0
bunter_markt hohler_baum 1895 1886 0
hohler_baum lavaroehre 1547 1547 0
hohler_baum kraterrand 1821 1829 0
hohler_baum schwarzer_strand 1524 1524 0
alter_lorbeer hohler_baum 2092 2083 0
gallionsfigur hohler_baum 1906 1897 0
hohlweg moewenwarft 2904 3356 0
hohlweg sonnhafen 2363 2815 0
hohlweg nebelterrassen 2656 3102 0
hohlweg mandelgrund 2375 2835 0
hohlweg zitronenbucht 2099 2551 0
aschreben hohlweg 2842 2391 0
hohlweg purpurstrand 2100 2546 0
hohlweg lorbeerhain 2332 2784 0
hohlweg klippennest 2208 2660 0
hakenbucht hohlweg 2605 2153 0
hohlweg rumpfheim 2032 2492 0
hohlweg schlupfloch 2628 3088 0
hohlweg teerfass 2380 2832 0
hohlweg salzauge 2775 3227 0
duenenruh hohlweg 2435 1983 0
heisse_quellen hohlweg 2638 2192 0
goldstrand hohlweg 2456 2010 0
bunter_markt hohlweg 3003 2543 0
hohlweg lavaroehre 2415 2867 0
hohlweg kraterrand 2488 2940 0
hohlweg schwarzer_strand 1817 2269 0
alter_lorbeer hohlweg 3144 2684 0
gallionsfigur hohlweg 2834 2374 0
hollerbrueck moewenwarft 2898 3599 0
hollerbrueck sonnhafen 2357 3058 0
hollerbrueck nebelterrassen 2651 3345 0
hollerbrueck mandelgrund 2369 3078 0
hollerbrueck zitronenbucht 2093 2794 0
aschreben hollerbrueck 3085 2385 0
hollerbrueck purpurstrand 2094 2789 0
hollerbrueck lorbeerhain 2327 3027 0
hollerbrueck klippennest 2203 2903 0
hakenbucht hollerbrueck 2848 2147 0
hollerbrueck rumpfheim 2026 2735 0
hollerbrueck schlupfloch 2622 3331 0
hollerbrueck teerfass 2375 3075 0
hollerbrueck salzauge 2769 3470 0
duenenruh hollerbrueck 2678 1977 0
heisse_quellen hollerbrueck 2881 2186 0
goldstrand hollerbrueck 2699 2004 0
bunter_markt hollerbrueck 3246 2538 0
hollerbrueck lavaroehre 2410 3110 0
hollerbrueck kraterrand 2482 3183 0
hollerbrueck schwarzer_strand 1812 2512 0
alter_lorbeer hollerbrueck 3387 2678 0
gallionsfigur hollerbrueck 3077 2368 0
huegelgrab moewenwarft 3289 4064 0
huegelgrab sonnhafen 2748 3523 0
huegelgrab nebelterrassen 3041 3811 0
huegelgrab mandelgrund 2760 3544 0
huegelgrab zitronenbucht 2484 3259 0
aschreben huegelgrab 3551 2775 0
huegelgrab purpurstrand 2485 3254 0
huegelgrab lorbeerhain 2717 3493 0
huegelgrab klippennest 2593 3369 0
hakenbucht huegelgrab 3313 2538 0
huegelgrab rumpfheim 2417 3200 0
huegelgrab schlupfloch 3013 3797 0
huegelgrab teerfass 2765 3541 0
huegelgrab salzauge 3160 3935 0
duenenruh huegelgrab 3143 2368 0
heisse_quellen huegelgrab 3346 2577 0
goldstrand huegelgrab 3164 2395 0
bunter_markt huegelgrab 3712 2928 0
huegelgrab lavaroehre 2800 3576 0
huegelgrab kraterrand 2873 3648 0
huegelgrab schwarzer_strand 2202 2978 0
alter_lorbeer huegelgrab 3852 3068 0
gallionsfigur huegelgrab 3543 2759 0
kalkgrube moewenwarft 3483 4646 0
kalkgrube sonnhafen 2942 4105 0
kalkgrube nebelterrassen 3236 4393 0
kalkgrube mandelgrund 2954 4126 0
kalkgrube zitronenbucht 2678 3841 0
aschreben kalkgrube 4133 2970 0
kalkgrube purpurstrand 2679 3836 0
kalkgrube lorbeerhain 2912 4074 0
kalkgrube klippennest 2788 3951 0
hakenbucht kalkgrube 3895 2732 0
kalkgrube rumpfheim 2611 3782 0
kalkgrube schlupfloch 3207 4379 0
kalkgrube teerfass 2960 4122 0
kalkgrube salzauge 3354 4517 0
duenenruh kalkgrube 3725 2562 0
heisse_quellen kalkgrube 3928 2771 0
goldstrand kalkgrube 3746 2589 0
bunter_markt kalkgrube 4294 3123 0
kalkgrube lavaroehre 2995 4158 0
kalkgrube kraterrand 3067 4230 0
kalkgrube schwarzer_strand 2397 3560 0
alter_lorbeer kalkgrube 4434 3263 0
gallionsfigur kalkgrube 4124 2953 0
kammwacht moewenwarft 1961 2650 0
kammwacht sonnhafen 4210 4899 0
kammwacht nebelterrassen 4503 5186 0
kammwacht mandelgrund 4222 4919 0
kammwacht zitronenbucht 3946 4635 0
aschreben kammwacht 4926 4238 0
kammwacht purpurstrand 3947 4630 0
kammwacht lorbeerhain 4180 4868 0
kammwacht klippennest 4056 4744 0
hakenbucht kammwacht 4689 4000 0
kammwacht rumpfheim 3879 4576 0
kammwacht schlupfloch 4475 5172 0
kammwacht teerfass 4227 4916 0
kammwacht salzauge 4622 5311 0
duenenruh kammwacht 4519 3830 0
heisse_quellen kammwacht 4722 4039 0
goldstrand kammwacht 4540 3857 0
bunter_markt kammwacht 5087 4390 0
kammwacht lavaroehre 4263 4951 0
kammwacht kraterrand 4335 5024 0
kammwacht schwarzer_strand 3665 4353 0
alter_lorbeer kammwacht 5228 4531 0
gallionsfigur kammwacht 4918 4221 0
kapelle moewenwarft 3508 4387 0
kapelle sonnhafen 2967 3845 0
kapelle nebelterrassen 3261 4133 0
kapelle mandelgrund 2980 3866 0
kapelle zitronenbucht 2703 3582 0
aschreben kapelle 3873 2995 0
kapelle purpurstrand 2704 3577 0
kapelle lorbeerhain 2937 3815 0
kapelle klippennest 2813 3691 0
hakenbucht kapelle 3636 2757 0
kapelle rumpfheim 2636 3523 0
kapelle schlupfloch 3232 4119 0
kapelle teerfass 2985 3863 0
kapelle salzauge 3379 4258 0
duenenruh kapelle 3466 2587 0
heisse_quellen kapelle 3669 2796 0
goldstrand kapelle 3487 2614 0
bunter_markt kapelle 4034 3148 0
kapelle lavaroehre 3020 3898 0
kapelle kraterrand 3092 3971 0
kapelle schwarzer_strand 2422 3300 0
alter_lorbeer kapelle 4175 3288 0
gallionsfigur kapelle 3865 2978 0
koehlerei moewenwarft 2179 3186 0
koehlerei sonnhafen 4427 5434 0
koehlerei nebelterrassen 4721 5722 0
koehlerei mandelgrund 4440 5455 0
koehlerei zitronenbucht 4164 5170 0
aschreben koehlerei 5462 4455 0
koehlerei purpurstrand 4165 5165 0
koehlerei lorbeerhain 4397 5404 0
klippennest koehlerei 5280 4273 0
hakenbucht koehlerei 5224 4218 0
koehlerei rumpfheim 4096 5111 0
koehlerei schlupfloch 4693 5708 0
koehlerei teerfass 4445 5452 0
koehlerei salzauge 4840 5846 0
duenenruh koehlerei 5054 4047 0
heisse_quellen koehlerei 5257 4257 0
goldstrand koehlerei 5075 4075 0
bunter_markt koehlerei 5623 4608 0
koehlerei lavaroehre 4480 5487 0
koehlerei kraterrand 4553 5559 0
koehlerei schwarzer_strand 3882 4889 0
alter_lorbeer koehlerei 5763 4748 0
gallionsfigur koehlerei 5454 4439 0
kraehenstieg moewenwarft 1563 1658 0
kraehenstieg sonnhafen 2858 2953 0
kraehenstieg nebelterrassen 3152 3241 0
kraehenstieg mandelgrund 2871 2974 0
kraehenstieg zitronenbucht 2595 2689 0
aschreben kraehenstieg 2981 2886 0
kraehenstieg purpurstrand 2595 2684 0
kraehenstieg lorbeerhain 2828 2923 0
klippennest kraehenstieg 2799 2704 0
hakenbucht kraehenstieg 2743 2648 0
kraehenstieg rumpfheim 2527 2630 0
kraehenstieg schlupfloch 3124 3227 0
kraehenstieg teerfass 2876 2971 0
kraehenstieg salzauge 3270 3365 0
duenenruh kraehenstieg 2573 2478 0
heisse_quellen kraehenstieg 2776 2687 0
goldstrand kraehenstieg 2594 2505 0
bunter_markt kraehenstieg 3142 3039 0
kraehenstieg lavaroehre 2911 3006 0
kraehenstieg kraterrand 2983 3078 0
kraehenstieg schwarzer_strand 2313 2408 0
alter_lorbeer kraehenstieg 3282 3179 0
gallionsfigur kraehenstieg 2973 2869 0
kreuzweg moewenwarft 3066 3810 0
kreuzweg sonnhafen 2524 3269 0
kreuzweg nebelterrassen 2818 3556 0
kreuzweg mandelgrund 2537 3289 0
kreuzweg zitronenbucht 2261 3005 0
aschreben kreuzweg 3296 2552 0
kreuzweg purpurstrand 2262 3000 0
kreuzweg lorbeerhain 2494 3238 0
klippennest kreuzweg 3114 2370 0
hakenbucht kreuzweg 3059 2315 0
kreuzweg rumpfheim 2194 2946 0
kreuzweg schlupfloch 2790 3542 0
kreuzweg teerfass 2542 3286 0
kreuzweg salzauge 2937 3681 0
duenenruh kreuzweg 2889 2145 0
heisse_quellen kreuzweg 3092 2354 0
goldstrand kreuzweg 2910 2172 0
bunter_markt kreuzweg 3457 2705 0
kreuzweg lavaroehre 2577 3321 0
kraterrand kreuzweg 3394 2650 0
kreuzweg schwarzer_strand 1979 2723 0
alter_lorbeer kreuzweg 3598 2845 0
gallionsfigur kreuzweg 3288 2536 0
lauterquell moewenwarft 4167 5369 0
lauterquell sonnhafen 3625 4828 0
lauterquell nebelterrassen 3919 5116 0
lauterquell mandelgrund 3638 4849 0
lauterquell zitronenbucht 3362 4564 0
aschreben lauterquell 4856 3653 0
lauterquell purpurstrand 3362 4559 0
lauterquell lorbeerhain 3595 4797 0
klippennest lauterquell 4674 3471 0
hakenbucht lauterquell 4618 3415 0
lauterquell rumpfheim 3294 4505 0
lauterquell schlupfloch 3891 5101 0
lauterquell teerfass 3643 4845 0
lauterquell salzauge 4037 5240 0
duenenruh lauterquell 4448 3245 0
heisse_quellen lauterquell 4651 3454 0
goldstrand lauterquell 4469 3272 0
bunter_markt lauterquell 5017 3806 0
lauterquell lavaroehre 3678 4881 0
kraterrand lauterquell 4953 3750 0
lauterquell schwarzer_strand 3080 4283 0
alter_lorbeer lauterquell 5157 3946 0
gallionsfigur lauterquell 4847 3636 0
leuchtturm moewenkap 807 810 0
leuchtturm moewenkap 807 810 1
leuchtturm reusenwinkel 1085 1085 0
leuchtturm reusenwinkel 1085 1085 1
leuchtturm salzwacht 700 659 0
leuchtturm salzwacht 664 658 1
leuchtturm tangfurt 904 912 0
leuchtturm tangfurt 904 912 1
leuchtturm v71 1097 1105 0
leuchtturm v71 1097 1105 1
heuhagen leuchtturm 4072 4130 0
heuhagen leuchtturm 4007 4013 1
leuchtturm wehrhaven 3189 3057 0
leuchtturm wehrhaven 3210 3210 1
leuchtturm morgendeich 3476 3471 0
leuchtturm morgendeich 3476 3471 1
leuchtturm salzwiesen 2928 2928 0
leuchtturm salzwiesen 2928 2928 1
leuchtturm moewenwarft 3294 3294 0
leuchtturm moewenwarft 3294 3294 1
leuchtturm teerhafen 670 664 0
leuchtturm teerhafen 670 664 1
leuchtturm sonnhafen 1016 1008 0
leuchtturm sonnhafen 1016 1008 1
leuchtturm nebelterrassen 1270 1264 0
leuchtturm nebelterrassen 1270 1264 1
leuchtturm mandelgrund 1028 1028 0
leuchtturm mandelgrund 1028 1028 1
leuchtturm zitronenbucht 752 744 0
leuchtturm zitronenbucht 752 744 1
aschreben leuchtturm 918 918 0
aschreben leuchtturm 918 918 1
leuchtturm purpurstrand 628 622 0
leuchtturm purpurstrand 628 622 1
leuchtturm lorbeerhain 1093 1093 0
leuchtturm lorbeerhain 1093 1093 1
klippennest leuchtturm 1102 1102 0
klippennest leuchtturm 1102 1102 1
hakenbucht leuchtturm 955 955 0
hakenbucht leuchtturm 955 955 1
leuchtturm rumpfheim 967 941 0
leuchtturm rumpfheim 967 941 1
leuchtturm schlupfloch 1282 1282 0
leuchtturm schlupfloch 1282 1282 1
leuchtturm teerfass 908 908 0
leuchtturm teerfass 908 908 1
leuchtturm salzauge 1389 1389 0
leuchtturm salzauge 1389 1389 1
duenenruh leuchtturm 616 624 0
duenenruh leuchtturm 616 624 1
heisse_quellen leuchtturm 925 925 0
heisse_quellen leuchtturm 925 925 1
goldstrand leuchtturm 573 581 0
goldstrand leuchtturm 573 581 1
bunter_markt leuchtturm 1174 1174 0
bunter_markt leuchtturm 1174 1174 1
lavaroehre leuchtturm 1007 1007 0
lavaroehre leuchtturm 1007 1007 1
kraterrand leuchtturm 1133 1141 0
kraterrand leuchtturm 1133 1141 1
leuchtturm schwarzer_strand 703 703 0
leuchtturm schwarzer_strand 703 703 1
alter_lorbeer leuchtturm 1370 1370 0
alter_lorbeer leuchtturm 1370 1370 1
gallionsfigur leuchtturm 1143 1135 0
gallionsfigur leuchtturm 1143 1135 1
moewenkap reusenwinkel 1603 1601 0
moewenkap reusenwinkel 1603 1601 1
moewenkap salzwacht 757 730 0
moewenkap salzwacht 729 735 1
moewenkap tangfurt 1422 1428 0
moewenkap tangfurt 1422 1428 1
moewenkap v71 728 728 0
moewenkap v71 728 728 1
heuhagen moewenkap 4587 4648 0
heuhagen moewenkap 4523 4531 1
moewenkap wehrhaven 3707 3573 0
moewenkap wehrhaven 3728 3726 1
moewenkap morgendeich 3995 3986 0
moewenkap morgendeich 3995 3986 1
moewenkap salzwiesen 3446 3444 0
moewenkap salzwiesen 3446 3444 1
moewenkap moewenwarft 3812 3809 0
moewenkap moewenwarft 3812 3809 1
moewenkap sonnhafen 1139 1139 0
moewenkap sonnhafen 1139 1139 1
moewenkap nebelterrassen 1199 1193 0
moewenkap nebelterrassen 1199 1193 1
mandelgrund moewenkap 1160 1160 0
mandelgrund moewenkap 1160 1160 1
moewenkap zitronenbucht 1085 1077 0
moewenkap zitronenbucht 1085 1077 1
aschreben moewenkap 789 797 0
aschreben moewenkap 789 797 1
moewenkap purpurstrand 685 676 0
moewenkap purpurstrand 685 676 1
lorbeerhain moewenkap 1380 1394 0
lorbeerhain moewenkap 1380 1394 1
klippennest moewenkap 1442 1436 0
klippennest moewenkap 1442 1436 1
hakenbucht moewenkap 1313 1327 0
hakenbucht moewenkap 1313 1327 1
moewenkap rumpfheim 1389 1395 0
moewenkap rumpfheim 1389 1395 1
moewenkap schlupfloch 1413 1413 0
moewenkap schlupfloch 1413 1413 1
moewenkap teerfass 699 699 0
moewenkap teerfass 699 699 1
moewenkap salzauge 1226 1226 0
moewenkap salzauge 1226 1226 1
duenenruh moewenkap 865 865 0
duenenruh moewenkap 865 865 1
heisse_quellen moewenkap 1282 1291 0
heisse_quellen moewenkap 1282 1291 1
goldstrand moewenkap 721 735 0
goldstrand moewenkap 721 735 1
bunter_markt moewenkap 1305 1305 0
bunter_markt moewenkap 1305 1305 1
lavaroehre moewenkap 900 908 0
lavaroehre moewenkap 900 908 1
kraterrand moewenkap 1182 1182 0
kraterrand moewenkap 1182 1182 1
moewenkap schwarzer_strand 1192 1189 0
moewenkap schwarzer_strand 1192 1189 1
alter_lorbeer moewenkap 1502 1502 0
alter_lorbeer moewenkap 1502 1502 1
gallionsfigur moewenkap 1501 1501 0
gallionsfigur moewenkap 1501 1501 1
moewenwarft moorhain 1926 1926 0
moorhain sonnhafen 2761 2761 0
moorhain nebelterrassen 3055 3049 0
mandelgrund moorhain 2782 2773 0
moorhain zitronenbucht 2497 2497 0
aschreben moorhain 2789 2789 0
moorhain purpurstrand 2498 2492 0
lorbeerhain moorhain 2731 2731 0
klippennest moorhain 2607 2607 0
hakenbucht moorhain 2551 2551 0
moorhain rumpfheim 2430 2438 0
moorhain schlupfloch 3026 3035 0
moorhain teerfass 2779 2779 0
moorhain salzauge 3173 3173 0
duenenruh moorhain 2381 2381 0
heisse_quellen moorhain 2584 2590 0
goldstrand moorhain 2402 2408 0
bunter_markt moorhain 2950 2942 0
lavaroehre moorhain 2814 2814 0
kraterrand moorhain 2886 2886 0
moorhain schwarzer_strand 2216 2216 0
alter_lorbeer moorhain 3090 3082 0
gallionsfigur moorhain 2781 2772 0
moewenwarft moosherz 2840 2587 0
moosherz sonnhafen 2046 2299 0
moosherz nebelterrassen 2339 2586 0
mandelgrund moosherz 2319 2058 0
moosherz zitronenbucht 1782 2035 0
aschreben moosherz 2327 2074 0
moosherz purpurstrand 1783 2030 0
lorbeerhain moosherz 2268 2015 0
klippennest moosherz 2144 1891 0
hakenbucht moosherz 2089 1836 0
moosherz rumpfheim 1715 1976 0
moosherz schlupfloch 2311 2572 0
moosherz teerfass 2063 2316 0
moosherz salzauge 2458 2711 0
duenenruh moosherz 1919 1666 0
heisse_quellen moosherz 2122 1875 0
goldstrand moosherz 1940 1693 0
bunter_markt moosherz 2488 2226 0
lavaroehre moosherz 2351 2098 0
kraterrand moosherz 2424 2171 0
moosherz schwarzer_strand 1501 1753 0
alter_lorbeer moosherz 2628 2367 0
gallionsfigur moosherz 2318 2057 0
moewenwarft morgenstern 3016 2630 0
morgenstern sonnhafen 2089 2474 0
morgenstern nebelterrassen 2382 2762 0
mandelgrund morgenstern 2495 2101 0
morgenstern zitronenbucht 1825 2211 0
aschreben morgenstern 2502 2116 0
morgenstern purpurstrand 1826 2206 0
lorbeerhain morgenstern 2444 2058 0
klippennest morgenstern 2320 1934 0
hakenbucht morgenstern 2265 1879 0
morgenstern rumpfheim 1758 2152 0
morgenstern schlupfloch 2354 2748 0
morgenstern teerfass 2106 2492 0
morgenstern salzauge 2501 2887 0
duenenruh morgenstern 2094 1709 0
heisse_quellen morgenstern 2298 1918 0
goldstrand morgenstern 2116 1736 0
bunter_markt morgenstern 2663 2269 0
lavaroehre morgenstern 2527 2141 0
kraterrand morgenstern 2600 2214 0
morgenstern schwarzer_strand 1543 1929 0
alter_lorbeer morgenstern 2804 2409 0
gallionsfigur morgenstern 2494 2100 0
moewenwarft muehle 3771 2973 0
muehle sonnhafen 2432 3230 0
muehle nebelterrassen 2725 3518 0
mandelgrund muehle 3251 2444 0
muehle zitronenbucht 2168 2966 0
aschreben muehle 3258 2460 0
muehle purpurstrand 2169 2961 0
lorbeerhain muehle 3200 2401 0
klippennest muehle 3076 2277 0
hakenbucht muehle 3020 2222 0
muehle rumpfheim 2101 2907 0
muehle schlupfloch 2697 3504 0
muehle teerfass 2449 3248 0
muehle salzauge 2844 3642 0
duenenruh muehle 2850 2052 0
heisse_quellen muehle 3053 2261 0
goldstrand muehle 2871 2079 0
bunter_markt muehle 3419 2612 0
lavaroehre muehle 3283 2484 0
kraterrand muehle 3355 2557 0
muehle schwarzer_strand 1887 2685 0
alter_lorbeer muehle 3559 2753 0
gallionsfigur muehle 3250 2443 0
moewenwarft ostkammpass 2960 2068 0
ostkammpass sonnhafen 4317 5208 0
nebelterrassen ostkammpass 5496 4610 0
mandelgrund ostkammpass 5229 4329 0
ostkammpass zitronenbucht 4053 4945 0
aschreben ostkammpass 5236 4345 0
ostkammpass purpurstrand 4054 4940 0
lorbeerhain ostkammpass 5178 4286 0
klippennest ostkammpass 5054 4162 0
hakenbucht ostkammpass 4999 4107 0
ostkammpass rumpfheim 3986 4886 0
ostkammpass schlupfloch 4582 5482 0
ostkammpass teerfass 4334 5226 0
ostkammpass salzauge 4729 5621 0
duenenruh ostkammpass 4829 3937 0
heisse_quellen ostkammpass 5032 4146 0
goldstrand ostkammpass 4850 3964 0
bunter_markt ostkammpass 5397 4497 0
lavaroehre ostkammpass 5261 4369 0
kraterrand ostkammpass 5334 4442 0
ostkammpass schwarzer_strand 3771 4663 0
alter_lorbeer ostkammpass 5538 4638 0
gallionsfigur ostkammpass 5228 4328 0
moewenwarft pilzlichtung 4147 3869 0
pilzlichtung sonnhafen 1442 1720 0
nebelterrassen pilzlichtung 1780 1508 0
mandelgrund pilzlichtung 1741 1455 0
pilzlichtung zitronenbucht 1195 1473 0
aschreben pilzlichtung 1434 1156 0
pilzlichtung purpurstrand 918 1196 0
lorbeerhain pilzlichtung 1847 1569 0
klippennest pilzlichtung 1856 1578 0
hakenbucht pilzlichtung 1709 1431 0
pilzlichtung rumpfheim 1499 1785 0
pilzlichtung schlupfloch 1708 1994 0
pilzlichtung teerfass 1111 1388 0
pilzlichtung salzauge 1626 1904 0
duenenruh pilzlichtung 1287 1001 0
heisse_quellen pilzlichtung 1679 1401 0
goldstrand pilzlichtung 1169 892 0
bunter_markt pilzlichtung 1886 1600 0
lavaroehre pilzlichtung 1522 1244 0
kraterrand pilzlichtung 1804 1518 0
pilzlichtung schwarzer_strand 1249 1527 0
alter_lorbeer pilzlichtung 2083 1797 0
gallionsfigur pilzlichtung 1897 1611 0
moewenwarft rabenfels 4481 3941 0
rabenfels sonnhafen 1515 2054 0
nebelterrassen rabenfels 2114 1580 0
mandelgrund rabenfels 2075 1527 0
rabenfels zitronenbucht 1267 1807 0
aschreben rabenfels 1768 1228 0
purpurstrand rabenfels 1530 990 0
lorbeerhain rabenfels 2181 1642 0
klippennest rabenfels 2190 1650 0
hakenbucht rabenfels 2043 1504 0
rabenfels rumpfheim 1571 2119 0
rabenfels schlupfloch 1780 2328 0
rabenfels teerfass 1183 1723 0
rabenfels salzauge 1699 2238 0
duenenruh rabenfels 1621 1073 0
heisse_quellen rabenfels 2013 1473 0
goldstrand rabenfels 1504 964 0
bunter_markt rabenfels 2220 1672 0
lavaroehre rabenfels 1856 1317 0
kraterrand rabenfels 2138 1590 0
rabenfels schwarzer_strand 1321 1861 0
alter_lorbeer rabenfels 2417 1869 0
gallionsfigur rabenfels 2231 1683 0
reusenwinkel salzwacht 1494 1453 0
reusenwinkel salzwacht 1458 1452 1
reusenwinkel tangfurt 585 593 0
reusenwinkel tangfurt 585 593 1
reusenwinkel v71 1915 1915 0
reusenwinkel v71 1915 1915 1
heuhagen reusenwinkel 3286 3352 0
heuhagen reusenwinkel 3221 3236 1
reusenwinkel wehrhaven 2411 2271 0
reusenwinkel wehrhaven 2433 2424 1
morgendeich reusenwinkel 2685 2699 0
morgendeich reusenwinkel 2685 2699 1
reusenwinkel salzwiesen 2151 2142 0
reusenwinkel salzwiesen 2151 2142 1
moewenwarft reusenwinkel 2508 2516 0
moewenwarft reusenwinkel 2508 2516 1
reusenwinkel teerhafen 1463 1458 0
reusenwinkel teerhafen 1463 1458 1
reusenwinkel sonnhafen 1659 1659 0
reusenwinkel sonnhafen 1659 1659 1
nebelterrassen reusenwinkel 1947 1953 0
nebelterrassen reusenwinkel 1947 1953 1
mandelgrund reusenwinkel 1680 1672 0
mandelgrund reusenwinkel 1680 1672 1
reusenwinkel zitronenbucht 1396 1396 0
reusenwinkel zitronenbucht 1396 1396 1
aschreben reusenwinkel 1687 1687 0
aschreben reusenwinkel 1687 1687 1
purpurstrand reusenwinkel 1391 1397 0
purpurstrand reusenwinkel 1391 1397 1
lorbeerhain reusenwinkel 1629 1629 0
lorbeerhain reusenwinkel 1629 1629 1
klippennest reusenwinkel 1505 1505 0
klippennest reusenwinkel 1505 1505 1
hakenbucht reusenwinkel 1450 1450 0
hakenbucht reusenwinkel 1450 1450 1
reusenwinkel rumpfheim 1328 1337 0
reusenwinkel rumpfheim 1328 1337 1
reusenwinkel schlupfloch 1925 1933 0
reusenwinkel schlupfloch 1925 1933 1
reusenwinkel teerfass 1677 1677 0
reusenwinkel teerfass 1677 1677 1
reusenwinkel salzauge 2072 2072 0
reusenwinkel salzauge 2072 2072 1
duenenruh reusenwinkel 1279 1279 0
duenenruh reusenwinkel 1279 1279 1
heisse_quellen reusenwinkel 1483 1489 0
heisse_quellen reusenwinkel 1483 1489 1
goldstrand reusenwinkel 1301 1307 0
goldstrand reusenwinkel 1301 1307 1
bunter_markt reusenwinkel 1848 1840 0
bunter_markt reusenwinkel 1848 1840 1
lavaroehre reusenwinkel 1712 1712 0
lavaroehre reusenwinkel 1712 1712 1
kraterrand reusenwinkel 1785 1785 0
kraterrand reusenwinkel 1785 1785 1
reusenwinkel schwarzer_strand 1114 1114 0
reusenwinkel schwarzer_strand 1114 1114 1
alter_lorbeer reusenwinkel 1989 1980 0
alter_lorbeer reusenwinkel 1989 1980 1
gallionsfigur reusenwinkel 1679 1671 0
gallionsfigur reusenwinkel 1679 1671 1
moewenwarft ruine_hang 3144 2884 0
ruine_hang sonnhafen 2343 2603 0
nebelterrassen ruine_hang 2890 2636 0
mandelgrund ruine_hang 2623 2355 0
ruine_hang zitronenbucht 2079 2339 0
aschreben ruine_hang 2630 2371 0
purpurstrand ruine_hang 2334 2080 0
lorbeerhain ruine_hang 2572 2313 0
klippennest ruine_hang 2448 2189 0
hakenbucht ruine_hang 2393 2133 0
ruine_hang rumpfheim 2012 2280 0
ruine_hang schlupfloch 2608 2876 0
ruine_hang teerfass 2360 2620 0
ruine_hang salzauge 2755 3015 0
duenenruh ruine_hang 2223 1963 0
heisse_quellen ruine_hang 2426 2172 0
goldstrand ruine_hang 2244 1990 0
bunter_markt ruine_hang 2791 2523 0
lavaroehre ruine_hang 2655 2396 0
kraterrand ruine_hang 2728 2468 0
ruine_hang schwarzer_strand 1798 2057 0
alter_lorbeer ruine_hang 2932 2664 0
gallionsfigur ruine_hang 2622 2354 0
moewenwarft russgrund 4677 3798 0
russgrund sonnhafen 3257 4135 0
nebelterrassen russgrund 4423 3551 0
mandelgrund russgrund 4156 3269 0
russgrund zitronenbucht 2993 3872 0
aschreben russgrund 4163 3285 0
purpurstrand russgrund 3867 2994 0
lorbeerhain russgrund 4105 3227 0
klippennest russgrund 3981 3103 0
hakenbucht russgrund 3926 3047 0
rumpfheim russgrund 3813 2926 0
russgrund schlupfloch 3522 4409 0
russgrund teerfass 3275 4153 0
russgrund salzauge 3669 4548 0
duenenruh russgrund 3755 2877 0
heisse_quellen russgrund 3959 3086 0
goldstrand russgrund 3777 2904 0
bunter_markt russgrund 4324 3438 0
lavaroehre russgrund 4188 3310 0
kraterrand russgrund 4261 3382 0
russgrund schwarzer_strand 2712 3590 0
alter_lorbeer russgrund 4465 3578 0
gallionsfigur russgrund 4155 3268 0
salzwacht tangfurt 1272 1321 0
salzwacht tangfurt 1271 1285 1
salzwacht v71 1019 1052 0
salzwacht v71 1024 1024 1
heuhagen salzwacht 4480 4497 0
heuhagen salzwacht 4379 4379 1
salzwacht wehrhaven 3556 3466 0
salzwacht wehrhaven 3577 3582 1
morgendeich salzwacht 3879 3844 0
morgendeich salzwacht 3843 3843 1
salzwacht salzwiesen 3296 3337 0
salzwacht salzwiesen 3295 3300 1
moewenwarft salzwacht 3702 3661 0
moewenwarft salzwacht 3666 3660 1
salzwacht sonnhafen 1234 1275 0
salzwacht sonnhafen 1239 1239 1
nebelterrassen salzwacht 1335 1300 0
nebelterrassen salzwacht 1299 1304 1
mandelgrund salzwacht 1296 1247 0
mandelgrund salzwacht 1260 1252 1
salzwacht zitronenbucht 987 1028 0
salzwacht zitronenbucht 992 992 1
aschreben salzwacht 989 948 0
aschreben salzwacht 953 953 1
purpurstrand salzwacht 751 710 0
purpurstrand salzwacht 715 715 1
lorbeerhain salzwacht 1403 1361 0
lorbeerhain salzwacht 1366 1366 1
klippennest salzwacht 1411 1370 0
klippennest salzwacht 1375 1375 1
hakenbucht salzwacht 1264 1223 0
hakenbucht salzwacht 1228 1228 1
rumpfheim salzwacht 1340 1291 0
rumpfheim salzwacht 1304 1296 1
salzwacht schlupfloch 1500 1550 0
salzwacht schlupfloch 1505 1513 1
salzwacht teerfass 902 944 0
salzwacht teerfass 907 907 1
salzauge salzwacht 1459 1418 0
salzauge salzwacht 1423 1423 1
duenenruh salzwacht 842 793 0
duenenruh salzwacht 806 798 1
heisse_quellen salzwacht 1234 1193 0
heisse_quellen salzwacht 1197 1197 1
goldstrand salzwacht 725 683 0
goldstrand salzwacht 688 688 1
bunter_markt salzwacht 1441 1392 0
bunter_markt salzwacht 1405 1397 1
lavaroehre salzwacht 1077 1036 0
lavaroehre salzwacht 1041 1041 1
kraterrand salzwacht 1359 1310 0
kraterrand salzwacht 1323 1315 1
salzwacht schwarzer_strand 1041 1082 0
salzwacht schwarzer_strand 1040 1046 1
alter_lorbeer salzwacht 1638 1589 0
alter_lorbeer salzwacht 1602 1594 1
gallionsfigur salzwacht 1452 1403 0
gallionsfigur salzwacht 1416 1408 1
moewenwarft steg 4101 3104 0
sonnhafen steg 3560 2562 0
nebelterrassen steg 3848 2856 0
mandelgrund steg 3581 2575 0
steg zitronenbucht 2299 3296 0
aschreben steg 3588 2590 0
purpurstrand steg 3291 2299 0
lorbeerhain steg 3529 2532 0
klippennest steg 3406 2408 0
hakenbucht steg 3350 2352 0
rumpfheim steg 3237 2231 0
schlupfloch steg 3833 2828 0
steg teerfass 2580 3577 0
salzauge steg 3972 2975 0
duenenruh steg 3180 2182 0
heisse_quellen steg 3383 2391 0
goldstrand steg 3201 2210 0
bunter_markt steg 3749 2743 0
lavaroehre steg 3613 2615 0
kraterrand steg 3685 2687 0
schwarzer_strand steg 3015 2017 0
alter_lorbeer steg 3889 2883 0
gallionsfigur steg 3579 2573 0
moewenwarft steinbruch 4872 4177 0
sonnhafen steinbruch 2446 1750 0
nebelterrassen steinbruch 2505 1815 0
mandelgrund steinbruch 2466 1762 0
steinbruch zitronenbucht 1503 2199 0
aschreben steinbruch 2159 1464 0
purpurstrand steinbruch 1921 1226 0
lorbeerhain steinbruch 2573 1877 0
klippennest steinbruch 2581 1886 0
hakenbucht steinbruch 2435 1739 0
rumpfheim steinbruch 2511 1807 0
schlupfloch steinbruch 2720 2016 0
steinbruch teerfass 1418 2114 0
salzauge steinbruch 2630 1934 0
duenenruh steinbruch 2013 1309 0
heisse_quellen steinbruch 2404 1708 0
goldstrand steinbruch 1895 1199 0
bunter_markt steinbruch 2612 1907 0
lavaroehre steinbruch 2248 1552 0
kraterrand steinbruch 2530 1825 0
schwarzer_strand steinbruch 2252 1557 0
alter_lorbeer steinbruch 2808 2104 0
gallionsfigur steinbruch 2623 1919 0
moewenwarft steinkreis 4527 3544 0
sonnhafen steinkreis 3986 3003 0
nebelterrassen steinkreis 4274 3296 0
mandelgrund steinkreis 4007 3015 0
steinkreis zitronenbucht 2739 3723 0
aschreben steinkreis 4014 3031 0
purpurstrand steinkreis 3717 2740 0
lorbeerhain steinkreis 3956 2972 0
klippennest steinkreis 3832 2848 0
hakenbucht steinkreis 3776 2793 0
rumpfheim steinkreis 3664 2672 0
schlupfloch steinkreis 4260 3268 0
steinkreis teerfass 3020 4004 0
salzauge steinkreis 4398 3415 0
duenenruh steinkreis 3606 2623 0
heisse_quellen steinkreis 3810 2832 0
goldstrand steinkreis 3628 2650 0
bunter_markt steinkreis 4175 3183 0
lavaroehre steinkreis 4039 3055 0
kraterrand steinkreis 4111 3128 0
schwarzer_strand steinkreis 3441 2458 0
alter_lorbeer steinkreis 4315 3324 0
gallionsfigur steinkreis 4006 3014 0
tangfurt v71 1743 1734 0
tangfurt v71 1743 1734 1
heuhagen tangfurt 3571 3638 0
heuhagen tangfurt 3507 3521 1
tangfurt wehrhaven 2697 2557 0
tangfurt wehrhaven 2718 2710 1
morgendeich tangfurt 2970 2984 0
morgendeich tangfurt 2970 2984 1
salzwiesen tangfurt 2428 2436 0
salzwiesen tangfurt 2428 2436 1
moewenwarft tangfurt 2793 2802 0
moewenwarft tangfurt 2793 2802 1
tangfurt teerhafen 1291 1277 0
tangfurt teerhafen 1291 1277 1
sonnhafen tangfurt 1478 1487 0
sonnhafen tangfurt 1478 1487 1
nebelterrassen tangfurt 1766 1780 0
nebelterrassen tangfurt 1766 1780 1
mandelgrund tangfurt 1499 1499 0
mandelgrund tangfurt 1499 1499 1
tangfurt zitronenbucht 1223 1215 0
tangfurt zitronenbucht 1223 1215 1
aschreben tangfurt 1506 1515 0
aschreben tangfurt 1506 1515 1
purpurstrand tangfurt 1210 1224 0
purpurstrand tangfurt 1210 1224 1
lorbeerhain tangfurt 1448 1456 0
lorbeerhain tangfurt 1448 1456 1
klippennest tangfurt 1349 1349 0
klippennest tangfurt 1349 1349 1
hakenbucht tangfurt 1269 1277 0
hakenbucht tangfurt 1269 1277 1
rumpfheim tangfurt 1172 1164 0
rumpfheim tangfurt 1172 1164 1
schlupfloch tangfurt 1752 1752 0
schlupfloch tangfurt 1752 1752 1
tangfurt teerfass 1504 1496 0
tangfurt teerfass 1504 1496 1
salzauge tangfurt 1891 1899 0
salzauge tangfurt 1891 1899 1
duenenruh tangfurt 1099 1107 0
duenenruh tangfurt 1099 1107 1
heisse_quellen tangfurt 1302 1316 0
heisse_quellen tangfurt 1302 1316 1
goldstrand tangfurt 1120 1134 0
goldstrand tangfurt 1120 1134 1
bunter_markt tangfurt 1667 1667 0
bunter_markt tangfurt 1667 1667 1
lavaroehre tangfurt 1531 1539 0
lavaroehre tangfurt 1531 1539 1
kraterrand tangfurt 1604 1612 0
kraterrand tangfurt 1604 1612 1
schwarzer_strand tangfurt 950 950 0
schwarzer_strand tangfurt 950 950 1
alter_lorbeer tangfurt 1808 1808 0
alter_lorbeer tangfurt 1808 1808 1
gallionsfigur tangfurt 1498 1498 0
gallionsfigur tangfurt 1498 1498 1
moewenwarft traubenhang 1888 1419 0
sonnhafen traubenhang 4136 3667 0
nebelterrassen traubenhang 4424 3961 0
mandelgrund traubenhang 4157 3680 0
traubenhang zitronenbucht 3404 3873 0
aschreben traubenhang 4164 3695 0
purpurstrand traubenhang 3867 3404 0
lorbeerhain traubenhang 4106 3637 0
klippennest traubenhang 3982 3513 0
hakenbucht traubenhang 3926 3457 0
rumpfheim traubenhang 3814 3336 0
schlupfloch traubenhang 4410 3933 0
teerfass traubenhang 4154 3685 0
salzauge traubenhang 4548 4080 0
duenenruh traubenhang 3756 3287 0
heisse_quellen traubenhang 3960 3496 0
goldstrand traubenhang 3778 3315 0
bunter_markt traubenhang 4325 3848 0
lavaroehre traubenhang 4189 3720 0
kraterrand traubenhang 4261 3792 0
schwarzer_strand traubenhang 3591 3122 0
alter_lorbeer traubenhang 4465 3988 0
gallionsfigur traubenhang 4156 3678 0
moewenwarft unkenpfuhl 1871 1628 0
sonnhafen unkenpfuhl 3166 2923 0
nebelterrassen unkenpfuhl 3454 3216 0
mandelgrund unkenpfuhl 3187 2935 0
unkenpfuhl zitronenbucht 2659 2902 0
aschreben unkenpfuhl 3194 2951 0
purpurstrand unkenpfuhl 2897 2660 0
lorbeerhain unkenpfuhl 3136 2892 0
klippennest unkenpfuhl 3012 2769 0
hakenbucht unkenpfuhl 2956 2713 0
rumpfheim unkenpfuhl 2843 2592 0
schlupfloch unkenpfuhl 3440 3188 0
teerfass unkenpfuhl 3184 2940 0
salzauge unkenpfuhl 3578 3335 0
duenenruh unkenpfuhl 2786 2543 0
heisse_quellen unkenpfuhl 2989 2752 0
goldstrand unkenpfuhl 2807 2570 0
bunter_markt unkenpfuhl 3355 3103 0
lavaroehre unkenpfuhl 3219 2976 0
kraterrand unkenpfuhl 3291 3048 0
schwarzer_strand unkenpfuhl 2621 2378 0
alter_lorbeer unkenpfuhl 3495 3244 0
gallionsfigur unkenpfuhl 3186 2934 0
moewenwarft v10 3354 2813 0
sonnhafen v10 2812 2272 0
nebelterrassen v10 3100 2566 0
mandelgrund v10 2833 2284 0
v10 zitronenbucht 2008 2549 0
aschreben v10 2840 2300 0
purpurstrand v10 2544 2009 0
lorbeerhain v10 2782 2242 0
klippennest v10 2658 2118 0
hakenbucht v10 2603 2062 0
rumpfheim v10 2490 1941 0
schlupfloch v10 3086 2537 0
teerfass v10 2830 2289 0
salzauge v10 3225 2684 0
duenenruh v10 2432 1892 0
heisse_quellen v10 2636 2101 0
goldstrand v10 2454 1919 0
bunter_markt v10 3001 2452 0
lavaroehre v10 2865 2325 0
kraterrand v10 2938 2397 0
schwarzer_strand v10 2267 1727 0
alter_lorbeer v10 3142 2593 0
gallionsfigur v10 2832 2283 0
moewenwarft v183 2455 1626 0
sonnhafen v183 4703 3875 0
nebelterrassen v183 4991 4168 0
mandelgrund v183 4724 3887 0
v183 zitronenbucht 3611 4440 0
aschreben v183 4731 3903 0
purpurstrand v183 4435 3612 0
lorbeerhain v183 4673 3844 0
klippennest v183 4549 3720 0
hakenbucht v183 4493 3665 0
rumpfheim v183 4381 3544 0
schlupfloch v183 4977 4140 0
teerfass v183 4721 3892 0
salzauge v183 5115 4287 0
duenenruh v183 4323 3495 0
heisse_quellen v183 4527 3704 0
goldstrand v183 4345 3522 0
bunter_markt v183 4892 4055 0
lavaroehre v183 4756 3927 0
kraterrand v183 4828 4000 0
schwarzer_strand v183 4158 3329 0
alter_lorbeer v183 5032 4196 0
gallionsfigur v183 4723 3886 0
moewenwarft v190 3906 3189 0
sonnhafen v190 3365 2648 0
nebelterrassen v190 3653 2941 0
mandelgrund v190 3386 2660 0
v190 zitronenbucht 2384 3101 0
aschreben v190 3393 2675 0
purpurstrand v190 3096 2385 0
lorbeerhain v190 3335 2617 0
klippennest v190 3211 2493 0
hakenbucht v190 3155 2438 0
rumpfheim v190 3042 2317 0
schlupfloch v190 3639 2913 0
teerfass v190 3383 2665 0
salzauge v190 3777 3060 0
duenenruh v190 2985 2268 0
heisse_quellen v190 3188 2477 0
goldstrand v190 3006 2295 0
bunter_markt v190 3554 2828 0
lavaroehre v190 3418 2700 0
kraterrand v190 3490 2773 0
schwarzer_strand v190 2820 2102 0
alter_lorbeer v190 3694 2968 0
gallionsfigur v190 3384 2659 0
moewenwarft v2 4357 3266 0
sonnhafen v2 3816 2725 0
nebelterrassen v2 4104 3019 0
mandelgrund v2 3837 2737 0
v2 zitronenbucht 2461 3552 0
aschreben v2 3844 2753 0
purpurstrand v2 3547 2462 0
lorbeerhain v2 3786 2695 0
klippennest v2 3662 2571 0
hakenbucht v2 3606 2515 0
rumpfheim v2 3493 2394 0
schlupfloch v2 4090 2990 0
teerfass v2 3834 2743 0
salzauge v2 4228 3137 0
duenenruh v2 3436 2345 0
heisse_quellen v2 3639 2554 0
goldstrand v2 3458 2372 0
bunter_markt v2 4005 2906 0
lavaroehre v2 3869 2778 0
kraterrand v2 3941 2850 0
schwarzer_strand v2 3271 2180 0
alter_lorbeer v2 4145 3046 0
gallionsfigur v2 3836 2736 0
moewenwarft v3 3944 3079 0
sonnhafen v3 3403 2537 0
nebelterrassen v3 3690 2831 0
mandelgrund v3 3423 2550 0
v3 zitronenbucht 2274 3139 0
aschreben v3 3430 2565 0
purpurstrand v3 3134 2274 0
lorbeerhain v3 3372 2507 0
klippennest v3 3248 2383 0
hakenbucht v3 3193 2328 0
rumpfheim v3 3080 2206 0
schlupfloch v3 3676 2803 0
teerfass v3 3420 2555 0
salzauge v3 3815 2950 0
duenenruh v3 3023 2157 0
heisse_quellen v3 3226 2367 0
goldstrand v3 3044 2185 0
bunter_markt v3 3591 2718 0
lavaroehre v3 3455 2590 0
kraterrand v3 3528 2663 0
schwarzer_strand v3 2857 1992 0
alter_lorbeer v3 3732 2858 0
gallionsfigur v3 3422 2549 0
moewenwarft v4 3948 3067 0
sonnhafen v4 3407 2526 0
nebelterrassen v4 3694 2820 0
mandelgrund v4 3427 2538 0
v4 zitronenbucht 2262 3143 0
aschreben v4 3434 2554 0
purpurstrand v4 3138 2263 0
lorbeerhain v4 3376 2496 0
klippennest v4 3252 2372 0
hakenbucht v4 3197 2316 0
rumpfheim v4 3084 2195 0
schlupfloch v4 3680 2791 0
teerfass v4 3424 2544 0
salzauge v4 3819 2938 0
duenenruh v4 3027 2146 0
heisse_quellen v4 3230 2355 0
goldstrand v4 3048 2173 0
bunter_markt v4 3595 2707 0
lavaroehre v4 3459 2579 0
kraterrand v4 3532 2651 0
schwarzer_strand v4 2861 1981 0
alter_lorbeer v4 3736 2847 0
gallionsfigur v4 3426 2537 0
moewenwarft v44 3451 2468 0
sonnhafen v44 5699 4716 0
nebelterrassen v44 5987 5010 0
mandelgrund v44 5720 4729 0
v44 zitronenbucht 4453 5436 0
aschreben v44 5727 4744 0
purpurstrand v44 5431 4453 0
lorbeerhain v44 5669 4686 0
klippennest v44 5545 4562 0
hakenbucht v44 5490 4506 0
rumpfheim v44 5377 4385 0
schlupfloch v44 5973 4982 0
teerfass v44 5717 4734 0
salzauge v44 6112 5129 0
duenenruh v44 5319 4336 0
heisse_quellen v44 5523 4545 0
goldstrand v44 5341 4364 0
bunter_markt v44 5888 4897 0
lavaroehre v44 5752 4769 0
kraterrand v44 5825 4841 0
schwarzer_strand v44 5154 4171 0
alter_lorbeer v44 6029 5037 0
gallionsfigur v44 5719 4728 0
heuhagen v71 4902 4960 0
heuhagen v71 4837 4843 1
v71 wehrhaven 4019 3887 0
v71 wehrhaven 4040 4040 1
morgendeich v71 4301 4307 0
morgendeich v71 4301 4307 1
salzwiesen v71 3758 3758 0
salzwiesen v71 3758 3758 1
moewenwarft v71 4124 4124 0
moewenwarft v71 4124 4124 1
teerhafen v71 818 818 0
teerhafen v71 818 818 1
sonnhafen v71 1313 1305 0
sonnhafen v71 1313 1305 1
nebelterrassen v71 1259 1265 0
nebelterrassen v71 1259 1265 1
mandelgrund v71 1334 1326 0
mandelgrund v71 1334 1326 1
v71 zitronenbucht 1280 1280 0
v71 zitronenbucht 1280 1280 1
aschreben v71 963 963 0
aschreben v71 963 963 1
purpurstrand v71 880 880 0
purpurstrand v71 880 880 1
lorbeerhain v71 1555 1560 0
lorbeerhain v71 1555 1560 1
klippennest v71 1698 1690 0
klippennest v71 1698 1690 1
hakenbucht v71 1517 1522 0
hakenbucht v71 1517 1522 1
rumpfheim v71 1651 1643 0
rumpfheim v71 1651 1643 1
schlupfloch v71 1588 1579 0
schlupfloch v71 1588 1579 1
teerfass v71 840 840 0
teerfass v71 840 840 1
salzauge v71 1293 1293 0
salzauge v71 1293 1293 1
duenenruh v71 1069 1060 0
duenenruh v71 1069 1060 1
heisse_quellen v71 1486 1486 0
heisse_quellen v71 1486 1486 1
goldstrand v71 924 930 0
goldstrand v71 924 930 1
bunter_markt v71 1479 1471 0
bunter_markt v71 1479 1471 1
lavaroehre v71 1074 1074 0
lavaroehre v71 1074 1074 1
kraterrand v71 1356 1348 0
kraterrand v71 1356 1348 1
schwarzer_strand v71 1446 1446 0
schwarzer_strand v71 1446 1446 1
alter_lorbeer v71 1676 1668 0
alter_lorbeer v71 1676 1668 1
gallionsfigur v71 1704 1696 0
gallionsfigur v71 1704 1696 1
moewenwarft wacholderhof 2239 1954 0
sonnhafen wacholderhof 3535 3250 0
nebelterrassen wacholderhof 3823 3543 0
mandelgrund wacholderhof 3555 3262 0
wacholderhof zitronenbucht 2986 3271 0
aschreben wacholderhof 3563 3277 0
purpurstrand wacholderhof 3266 2987 0
lorbeerhain wacholderhof 3504 3219 0
klippennest wacholderhof 3381 3095 0
hakenbucht wacholderhof 3325 3040 0
rumpfheim wacholderhof 3212 2919 0
schlupfloch wacholderhof 3808 3515 0
teerfass wacholderhof 3552 3267 0
salzauge wacholderhof 3947 3662 0
duenenruh wacholderhof 3155 2870 0
heisse_quellen wacholderhof 3358 3079 0
goldstrand wacholderhof 3176 2897 0
bunter_markt wacholderhof 3724 3430 0
lavaroehre wacholderhof 3588 3302 0
kraterrand wacholderhof 3660 3375 0
schwarzer_strand wacholderhof 2990 2704 0
alter_lorbeer wacholderhof 3864 3570 0
gallionsfigur wacholderhof 3554 3261 0
moewenwarft wachtturm 2441 2073 0
sonnhafen wachtturm 3736 3369 0
nebelterrassen wachtturm 4024 3662 0
mandelgrund wachtturm 3757 3381 0
wachtturm zitronenbucht 3105 3472 0
aschreben wachtturm 3764 3396 0
purpurstrand wachtturm 3467 3106 0
lorbeerhain wachtturm 3706 3338 0
klippennest wachtturm 3582 3214 0
hakenbucht wachtturm 3526 3159 0
rumpfheim wachtturm 3413 3038 0
schlupfloch wachtturm 4010 3634 0
teerfass wachtturm 3753 3386 0
salzauge wachtturm 4148 3781 0
duenenruh wachtturm 3356 2989 0
heisse_quellen wachtturm 3559 3198 0
goldstrand wachtturm 3377 3016 0
bunter_markt wachtturm 3925 3549 0
lavaroehre wachtturm 3789 3421 0
kraterrand wachtturm 3861 3494 0
schwarzer_strand wachtturm 3191 2823 0
alter_lorbeer wachtturm 4065 3689 0
gallionsfigur wachtturm 3755 3380 0
moewenwarft weisser_pass 5141 3939 0
sonnhafen weisser_pass 4600 3397 0
nebelterrassen weisser_pass 4888 3691 0
mandelgrund weisser_pass 4621 3410 0
weisser_pass zitronenbucht 3134 4336 0
aschreben weisser_pass 4628 3425 0
purpurstrand weisser_pass 4331 3135 0
lorbeerhain weisser_pass 4570 3367 0
klippennest weisser_pass 4446 3243 0
hakenbucht weisser_pass 4390 3188 0
rumpfheim weisser_pass 4277 3066 0
schlupfloch weisser_pass 4874 3663 0
teerfass weisser_pass 4618 3415 0
salzauge weisser_pass 5012 3810 0
duenenruh weisser_pass 4220 3017 0
heisse_quellen weisser_pass 4423 3227 0
goldstrand weisser_pass 4241 3045 0
bunter_markt weisser_pass 4789 3578 0
lavaroehre weisser_pass 4653 3450 0
kraterrand weisser_pass 4725 3523 0
schwarzer_strand weisser_pass 4055 2852 0
alter_lorbeer weisser_pass 4929 3718 0
gallionsfigur weisser_pass 4620 3409 0
moewenwarft weisswacht 4594 3422 0
sonnhafen weisswacht 4053 2881 0
nebelterrassen weisswacht 4340 3174 0
mandelgrund weisswacht 4073 2893 0
weisswacht zitronenbucht 2617 3789 0
aschreben weisswacht 4081 2909 0
purpurstrand weisswacht 3784 2618 0
lorbeerhain weisswacht 4022 2850 0
klippennest weisswacht 3898 2726 0
hakenbucht weisswacht 3843 2671 0
rumpfheim weisswacht 3730 2550 0
schlupfloch weisswacht 4326 3146 0
teerfass weisswacht 4070 2898 0
salzauge weisswacht 4465 3293 0
duenenruh weisswacht 3673 2501 0
heisse_quellen weisswacht 3876 2710 0
goldstrand weisswacht 3694 2528 0
bunter_markt weisswacht 4242 3061 0
lavaroehre weisswacht 4105 2933 0
kraterrand weisswacht 4178 3006 0
schwarzer_strand weisswacht 3508 2335 0
alter_lorbeer weisswacht 4382 3202 0
gallionsfigur weisswacht 4072 2892 0
moewenwarft wolfsheim 4909 4387 0
sonnhafen wolfsheim 2483 1960 0
nebelterrassen wolfsheim 2542 2026 0
mandelgrund wolfsheim 2503 1973 0
wolfsheim zitronenbucht 1713 2236 0
aschreben wolfsheim 2196 1674 0
purpurstrand wolfsheim 1958 1436 0
lorbeerhain wolfsheim 2610 2087 0
klippennest wolfsheim 2618 2096 0
hakenbucht wolfsheim 2472 1949 0
rumpfheim wolfsheim 2548 2017 0
schlupfloch wolfsheim 2757 2226 0
teerfass wolfsheim 2151 1629 0
salzauge wolfsheim 2667 2144 0
duenenruh wolfsheim 2050 1519 0
heisse_quellen wolfsheim 2441 1919 0
goldstrand wolfsheim 1932 1409 0
bunter_markt wolfsheim 2649 2118 0
lavaroehre wolfsheim 2285 1762 0
kraterrand wolfsheim 2567 2036 0
schwarzer_strand wolfsheim 2289 1767 0
alter_lorbeer wolfsheim 2845 2315 0
gallionsfigur wolfsheim 2660 2129 0
moewenwarft wrack 3246 2726 0
sonnhafen wrack 2705 2185 0
nebelterrassen wrack 2992 2479 0
mandelgrund wrack 2725 2197 0
wrack zitronenbucht 1921 2441 0
aschreben wrack 2733 2213 0
purpurstrand wrack 2436 1922 0
lorbeerhain wrack 2674 2155 0
klippennest wrack 2550 2031 0
hakenbucht wrack 2495 1975 0
rumpfheim wrack 2382 1854 0
schlupfloch wrack 2978 2450 0
teerfass wrack 2722 2203 0
salzauge wrack 3117 2597 0
duenenruh wrack 2325 1805 0
heisse_quellen wrack 2528 2014 0
goldstrand wrack 2346 1832 0
bunter_markt wrack 2894 2366 0
lavaroehre wrack 2757 2238 0
kraterrand wrack 2830 2310 0
schwarzer_strand wrack 2159 1640 0
alter_lorbeer wrack 3034 2506 0
gallionsfigur wrack 2724 2196 0
falbenstatt moewenwarft 1476 1808 0
falbenstatt sonnhafen 4883 5229 0
falbenstatt nebelterrassen 5177 5516 0
falbenstatt mandelgrund 4896 5249 0
falbenstatt zitronenbucht 4619 4965 0
aschreben falbenstatt 5257 4911 0
falbenstatt purpurstrand 4620 4960 0
falbenstatt lorbeerhain 4853 5198 0
falbenstatt klippennest 4729 5074 0
falbenstatt hakenbucht 4673 5019 0
falbenstatt rumpfheim 4552 4906 0
falbenstatt schlupfloch 5148 5502 0
falbenstatt teerfass 4901 5246 0
falbenstatt salzauge 5295 5641 0
duenenruh falbenstatt 4849 4503 0
falbenstatt heisse_quellen 4712 5052 0
falbenstatt goldstrand 4530 4870 0
bunter_markt falbenstatt 5418 5064 0
falbenstatt lavaroehre 4936 5281 0
falbenstatt kraterrand 5008 5354 0
falbenstatt schwarzer_strand 4338 4683 0
alter_lorbeer falbenstatt 5558 5204 0
falbenstatt gallionsfigur 4894 5248 0
moewenwarft striegelhof 2166 1673 0
sonnhafen striegelhof 5586 5079 0
nebelterrassen striegelhof 5874 5373 0
mandelgrund striegelhof 5607 5092 0
striegelhof zitronenbucht 4816 5323 0
aschreben striegelhof 5614 5107 0
purpurstrand striegelhof 5318 4817 0
lorbeerhain striegelhof 5556 5049 0
klippennest striegelhof 5432 4925 0
hakenbucht striegelhof 5377 4870 0
rumpfheim striegelhof 5264 4748 0
schlupfloch striegelhof 5860 5345 0
striegelhof teerfass 5097 5604 0
salzauge striegelhof 5999 5492 0
duenenruh striegelhof 5207 4699 0
heisse_quellen striegelhof 5410 4909 0
goldstrand striegelhof 5228 4727 0
bunter_markt striegelhof 5775 5260 0
lavaroehre striegelhof 5639 5132 0
kraterrand striegelhof 5712 5205 0
schwarzer_strand striegelhof 5041 4534 0
alter_lorbeer striegelhof 5916 5400 0
gallionsfigur striegelhof 5606 5091 0
moewenwarft sattelgrund 1708 1528 0
sattelgrund sonnhafen 4935 5129 0
nebelterrassen sattelgrund 5417 5229 0
mandelgrund sattelgrund 5150 4947 0
sattelgrund zitronenbucht 4671 4865 0
aschreben sattelgrund 5157 4963 0
purpurstrand sattelgrund 4860 4672 0
lorbeerhain sattelgrund 5099 4905 0
klippennest sattelgrund 4975 4781 0
hakenbucht sattelgrund 4919 4725 0
rumpfheim sattelgrund 4806 4604 0
sattelgrund schlupfloch 5200 5403 0
sattelgrund teerfass 4953 5147 0
salzauge sattelgrund 5541 5347 0
duenenruh sattelgrund 4749 4555 0
heisse_quellen sattelgrund 4952 4764 0
goldstrand sattelgrund 4770 4582 0
bunter_markt sattelgrund 5318 5116 0
lavaroehre sattelgrund 5182 4988 0
kraterrand sattelgrund 5254 5060 0
sattelgrund schwarzer_strand 4390 4584 0
alter_lorbeer sattelgrund 5458 5256 0
gallionsfigur sattelgrund 5149 4946 0
fohlenau moewenwarft 1515 1815 0
fohlenau sonnhafen 4922 5236 0
fohlenau nebelterrassen 5216 5523 0
fohlenau mandelgrund 4935 5256 0
fohlenau zitronenbucht 4659 4972 0
aschreben fohlenau 5264 4950 0
fohlenau purpurstrand 4659 4967 0
fohlenau lorbeerhain 4892 5205 0
fohlenau klippennest 4768 5081 0
fohlenau hakenbucht 4713 5026 0
fohlenau rumpfheim 4591 4913 0
fohlenau schlupfloch 5188 5509 0
fohlenau teerfass 4940 5253 0
fohlenau salzauge 5335 5648 0
duenenruh fohlenau 4856 4542 0
fohlenau heisse_quellen 4752 5059 0
fohlenau goldstrand 4570 4877 0
bunter_markt fohlenau 5425 5103 0
fohlenau lavaroehre 4975 5288 0
fohlenau kraterrand 5048 5361 0
fohlenau schwarzer_strand 4377 4691 0
alter_lorbeer fohlenau 5565 5243 0
fohlenau gallionsfigur 4934 5255 0
langzaum moewenwarft 1242 1327 0
langzaum sonnhafen 4649 4748 0
langzaum nebelterrassen 4943 5036 0
langzaum mandelgrund 4661 4769 0
langzaum zitronenbucht 4385 4484 0
aschreben langzaum 4776 4677 0
langzaum purpurstrand 4386 4479 0
langzaum lorbeerhain 4619 4718 0
klippennest langzaum 4594 4495 0
hakenbucht langzaum 4538 4439 0
langzaum rumpfheim 4318 4425 0
langzaum schlupfloch 4914 5022 0
langzaum teerfass 4667 4765 0
langzaum salzauge 5061 5160 0
duenenruh langzaum 4368 4269 0
heisse_quellen langzaum 4571 4478 0
goldstrand langzaum 4389 4296 0
bunter_markt langzaum 4937 4830 0
langzaum lavaroehre 4702 4801 0
kraterrand langzaum 4873 4774 0
langzaum schwarzer_strand 4104 4203 0
alter_lorbeer langzaum 5077 4970 0
gallionsfigur langzaum 4767 4660 0
moewenwarft windruh 2401 2023 0
sonnhafen windruh 5821 5430 0
nebelterrassen windruh 6109 5724 0
mandelgrund windruh 5842 5443 0
windruh zitronenbucht 5166 5558 0
aschreben windruh 5849 5458 0
purpurstrand windruh 5553 5167 0
lorbeerhain windruh 5791 5400 0
klippennest windruh 5667 5276 0
hakenbucht windruh 5612 5220 0
rumpfheim windruh 5499 5099 0
schlupfloch windruh 6095 5696 0
teerfass windruh 5839 5448 0
salzauge windruh 6234 5842 0
duenenruh windruh 5442 5050 0
heisse_quellen windruh 5645 5259 0
goldstrand windruh 5463 5077 0
bunter_markt windruh 6010 5611 0
lavaroehre windruh 5874 5483 0
kraterrand windruh 5947 5555 0
schwarzer_strand windruh 5276 4885 0
alter_lorbeer windruh 6151 5751 0
gallionsfigur windruh 5841 5441 0
grasmeer moewenwarft 1427 1584 0
grasmeer sonnhafen 4833 5005 0
grasmeer nebelterrassen 5127 5293 0
grasmeer mandelgrund 4846 5026 0
grasmeer zitronenbucht 4570 4741 0
aschreben grasmeer 5033 4861 0
grasmeer purpurstrand 4571 4736 0
grasmeer lorbeerhain 4803 4975 0
grasmeer klippennest 4679 4851 0
grasmeer hakenbucht 4624 4795 0
grasmeer rumpfheim 4502 4682 0
grasmeer schlupfloch 5099 5279 0
grasmeer teerfass 4851 5023 0
grasmeer salzauge 5246 5417 0
duenenruh grasmeer 4625 4453 0
grasmeer heisse_quellen 4663 4828 0
goldstrand grasmeer 4646 4481 0
bunter_markt grasmeer 5194 5014 0
grasmeer lavaroehre 4886 5058 0
grasmeer kraterrand 4959 5130 0
grasmeer schwarzer_strand 4288 4460 0
alter_lorbeer grasmeer 5334 5154 0
gallionsfigur grasmeer 5025 4845 0
glockenweide moewenwarft 1459 1923 0
glockenweide sonnhafen 4866 5344 0
glockenweide nebelterrassen 5160 5631 0
glockenweide mandelgrund 4878 5364 0
glockenweide zitronenbucht 4602 5080 0
aschreben glockenweide 5372 4894 0
glockenweide purpurstrand 4603 5075 0
glockenweide lorbeerhain 4836 5313 0
glockenweide klippennest 4712 5189 0
glockenweide hakenbucht 4656 5134 0
glockenweide rumpfheim 4535 5021 0
glockenweide schlupfloch 5131 5617 0
glockenweide teerfass 4883 5361 0
glockenweide salzauge 5278 5756 0
duenenruh glockenweide 4964 4486 0
glockenweide heisse_quellen 4695 5167 0
glockenweide goldstrand 4513 4985 0
bunter_markt glockenweide 5533 5047 0
glockenweide lavaroehre 4919 5396 0
glockenweide kraterrand 4991 5469 0
glockenweide schwarzer_strand 4321 4798 0
alter_lorbeer glockenweide 5673 5187 0
gallionsfigur glockenweide 5363 4877 0
heuhagen wehrhaven 1882 1780 0
heuhagen wehrhaven 1522 1522 1
heuhagen morgendeich 1111 1169 0
heuhagen morgendeich 1047 1052 1
heuhagen salzwiesen 1774 1832 0
heuhagen salzwiesen 1710 1716 1
heuhagen moewenwarft 1239 1283 0
heuhagen moewenwarft 1174 1166 1
heuhagen teerhafen 4450 4502 0
heuhagen teerhafen 4385 4385 1
heuhagen sonnhafen 4646 4704 0
heuhagen sonnhafen 4581 4587 1
heuhagen nebelterrassen 4939 4992 0
heuhagen nebelterrassen 4875 4875 1
heuhagen mandelgrund 4658 4725 0
heuhagen mandelgrund 4594 4608 1
heuhagen zitronenbucht 4382 4440 0
heuhagen zitronenbucht 4318 4323 1
aschreben heuhagen 4732 4674 0
aschreben heuhagen 4615 4609 1
heuhagen purpurstrand 4383 4435 0
heuhagen purpurstrand 4318 4318 1
heuhagen lorbeerhain 4616 4674 0
heuhagen lorbeerhain 4551 4557 1
heuhagen klippennest 4492 4550 0
heuhagen klippennest 4427 4433 1
hakenbucht heuhagen 4494 4436 0
hakenbucht heuhagen 4377 4371 1
heuhagen rumpfheim 4315 4381 0
heuhagen rumpfheim 4250 4265 1
heuhagen schlupfloch 4911 4978 0
heuhagen schlupfloch 4847 4861 1
heuhagen teerfass 4663 4721 0
heuhagen teerfass 4599 4605 1
heuhagen salzauge 5058 5116 0
heuhagen salzauge 4994 4999 1
duenenruh heuhagen 4324 4266 0
duenenruh heuhagen 4207 4201 1
heisse_quellen heuhagen 4527 4475 0
heisse_quellen heuhagen 4410 4410 1
goldstrand heuhagen 4345 4293 0
goldstrand heuhagen 4229 4229 1
bunter_markt heuhagen 4893 4826 0
bunter_markt heuhagen 4776 4762 1
heuhagen lavaroehre 4699 4757 0
heuhagen lavaroehre 4634 4640 1
heuhagen kraterrand 4771 4829 0
heuhagen kraterrand 4707 4712 1
heuhagen schwarzer_strand 4101 4159 0
heuhagen schwarzer_strand 4036 4042 1
alter_lorbeer heuhagen 5033 4967 0
alter_lorbeer heuhagen 4916 4902 1
gallionsfigur heuhagen 4723 4657 0
gallionsfigur heuhagen 4607 4593 1
moewenwarft zielstein 2084 1751 0
sonnhafen zielstein 5505 5157 0
nebelterrassen zielstein 5792 5451 0
mandelgrund zielstein 5525 5170 0
zielstein zitronenbucht 4894 5241 0
aschreben zielstein 5532 5185 0
purpurstrand zielstein 5236 4895 0
lorbeerhain zielstein 5474 5127 0
klippennest zielstein 5350 5003 0
hakenbucht zielstein 5295 4948 0
rumpfheim zielstein 5182 4826 0
schlupfloch zielstein 5778 5423 0
teerfass zielstein 5522 5175 0
salzauge zielstein 5917 5570 0
duenenruh zielstein 5125 4777 0
heisse_quellen zielstein 5328 4987 0
goldstrand zielstein 5146 4805 0
bunter_markt zielstein 5693 5338 0
lavaroehre zielstein 5557 5210 0
kraterrand zielstein 5630 5283 0
schwarzer_strand zielstein 4959 4612 0
alter_lorbeer zielstein 5834 5478 0
gallionsfigur zielstein 5524 5169 0
morgendeich wehrhaven 1281 1127 0
morgendeich wehrhaven 986 986 1
salzwiesen wehrhaven 858 727 0
salzwiesen wehrhaven 913 913 1
moewenwarft wehrhaven 1104 944 0
moewenwarft wehrhaven 809 803 1
teerhafen wehrhaven 3561 3435 0
teerhafen wehrhaven 3582 3588 1
sonnhafen wehrhaven 3763 3631 0
sonnhafen wehrhaven 3784 3784 1
nebelterrassen wehrhaven 4051 3925 0
nebelterrassen wehrhaven 4072 4078 1
mandelgrund wehrhaven 3784 3644 0
mandelgrund wehrhaven 3805 3797 1
wehrhaven zitronenbucht 3368 3499 0
wehrhaven zitronenbucht 3521 3521 1
aschreben wehrhaven 3791 3659 0
aschreben wehrhaven 3812 3812 1
purpurstrand wehrhaven 3494 3368 0
purpurstrand wehrhaven 3516 3521 1
lorbeerhain wehrhaven 3733 3601 0
lorbeerhain wehrhaven 3754 3754 1
klippennest wehrhaven 3609 3477 0
klippennest wehrhaven 3630 3630 1
hakenbucht wehrhaven 3553 3421 0
hakenbucht wehrhaven 3574 3574 1
rumpfheim wehrhaven 3440 3300 0
rumpfheim wehrhaven 3462 3453 1
schlupfloch wehrhaven 4037 3897 0
schlupfloch wehrhaven 4058 4050 1
teerfass wehrhaven 3781 3649 0
teerfass wehrhaven 3802 3802 1
salzauge wehrhaven 4175 4044 0
salzauge wehrhaven 4197 4197 1
duenenruh wehrhaven 3383 3251 0
duenenruh wehrhaven 3404 3404 1
heisse_quellen wehrhaven 3586 3461 0
heisse_quellen wehrhaven 3608 3613 1
goldstrand wehrhaven 3404 3279 0
goldstrand wehrhaven 3426 3432 1
bunter_markt wehrhaven 3952 3812 0
bunter_markt wehrhaven 3973 3965 1
lavaroehre wehrhaven 3816 3684 0
lavaroehre wehrhaven 3837 3837 1
kraterrand wehrhaven 3888 3757 0
kraterrand wehrhaven 3909 3909 1
schwarzer_strand wehrhaven 3218 3086 0
schwarzer_strand wehrhaven 3239 3239 1
alter_lorbeer wehrhaven 4092 3952 0
alter_lorbeer wehrhaven 4113 4105 1
gallionsfigur wehrhaven 3782 3643 0
gallionsfigur wehrhaven 3804 3796 1
moewenwarft schleusenau 1348 1027 0
schleusenau sonnhafen 3715 4007 0
nebelterrassen schleusenau 4295 4008 0
mandelgrund schleusenau 4028 3727 0
schleusenau zitronenbucht 3451 3743 0
aschreben schleusenau 4035 3743 0
purpurstrand schleusenau 3738 3452 0
lorbeerhain schleusenau 3977 3684 0
klippennest schleusenau 3853 3561 0
hakenbucht schleusenau 3797 3505 0
rumpfheim schleusenau 3684 3384 0
schleusenau schlupfloch 3980 4281 0
schleusenau teerfass 3732 4025 0
salzauge schleusenau 4419 4127 0
duenenruh schleusenau 3627 3335 0
heisse_quellen schleusenau 3830 3544 0
goldstrand schleusenau 3649 3362 0
bunter_markt schleusenau 4196 3895 0
lavaroehre schleusenau 4060 3768 0
kraterrand schleusenau 4132 3840 0
schleusenau schwarzer_strand 3170 3462 0
alter_lorbeer schleusenau 4336 4036 0
gallionsfigur schleusenau 4027 3726 0
kiebitzkoog moewenwarft 1366 1558 0
kiebitzkoog sonnhafen 3615 3806 0
kiebitzkoog nebelterrassen 3908 4094 0
kiebitzkoog mandelgrund 3627 3827 0
kiebitzkoog zitronenbucht 3351 3543 0
aschreben kiebitzkoog 3834 3643 0
kiebitzkoog purpurstrand 3352 3538 0
kiebitzkoog lorbeerhain 3584 3776 0
kiebitzkoog klippennest 3460 3652 0
hakenbucht kiebitzkoog 3597 3405 0
kiebitzkoog rumpfheim 3284 3484 0
kiebitzkoog schlupfloch 3880 4080 0
kiebitzkoog teerfass 3632 3824 0
kiebitzkoog salzauge 4027 4219 0
duenenruh kiebitzkoog 3426 3235 0
heisse_quellen kiebitzkoog 3630 3444 0
goldstrand kiebitzkoog 3448 3262 0
bunter_markt kiebitzkoog 3995 3795 0
kiebitzkoog lavaroehre 3667 3859 0
kiebitzkoog kraterrand 3740 3932 0
kiebitzkoog schwarzer_strand 3069 3261 0
alter_lorbeer kiebitzkoog 4136 3936 0
gallionsfigur kiebitzkoog 3826 3626 0
morgendeich salzwiesen 1173 1179 0
morgendeich salzwiesen 1173 1179 1
moewenwarft morgendeich 652 646 0
moewenwarft morgendeich 652 646 1
morgendeich teerhafen 3849 3849 0
morgendeich teerhafen 3849 3849 1
morgendeich sonnhafen 4045 4051 0
morgendeich sonnhafen 4045 4051 1
morgendeich nebelterrassen 4338 4338 0
morgendeich nebelterrassen 4338 4338 1
mandelgrund morgendeich 4071 4057 0
mandelgrund morgendeich 4071 4057 1
morgendeich zitronenbucht 3781 3787 0
morgendeich zitronenbucht 3781 3787 1
aschreben morgendeich 4079 4073 0
aschreben morgendeich 4079 4073 1
morgendeich purpurstrand 3782 3782 0
morgendeich purpurstrand 3782 3782 1
lorbeerhain morgendeich 4020 4014 0
lorbeerhain morgendeich 4020 4014 1
klippennest morgendeich 3896 3891 0
klippennest morgendeich 3896 3891 1
hakenbucht morgendeich 3841 3835 0
hakenbucht morgendeich 3841 3835 1
morgendeich rumpfheim 3714 3728 0
morgendeich rumpfheim 3714 3728 1
morgendeich schlupfloch 4310 4324 0
morgendeich schlupfloch 4310 4324 1
morgendeich teerfass 4062 4068 0
morgendeich teerfass 4062 4068 1
morgendeich salzauge 4457 4463 0
morgendeich salzauge 4457 4463 1
duenenruh morgendeich 3671 3665 0
duenenruh morgendeich 3671 3665 1
heisse_quellen morgendeich 3874 3874 0
heisse_quellen morgendeich 3874 3874 1
goldstrand morgendeich 3692 3692 0
goldstrand morgendeich 3692 3692 1
bunter_markt morgendeich 4240 4225 0
bunter_markt morgendeich 4240 4225 1
lavaroehre morgendeich 4103 4098 0
lavaroehre morgendeich 4103 4098 1
kraterrand morgendeich 4176 4170 0
kraterrand morgendeich 4176 4170 1
morgendeich schwarzer_strand 3500 3505 0
morgendeich schwarzer_strand 3500 3505 1
alter_lorbeer morgendeich 4380 4366 0
alter_lorbeer morgendeich 4380 4366 1
gallionsfigur morgendeich 4070 4056 0
gallionsfigur morgendeich 4070 4056 1
moewenwarft reetwarf 964 964 0
reetwarf sonnhafen 4362 4362 0
nebelterrassen reetwarf 4650 4656 0
mandelgrund reetwarf 4383 4375 0
reetwarf zitronenbucht 4099 4099 0
aschreben reetwarf 4390 4390 0
purpurstrand reetwarf 4093 4099 0
lorbeerhain reetwarf 4332 4332 0
klippennest reetwarf 4208 4208 0
hakenbucht reetwarf 4152 4152 0
reetwarf rumpfheim 4031 4040 0
reetwarf schlupfloch 4628 4636 0
reetwarf teerfass 4380 4380 0
reetwarf salzauge 4774 4774 0
duenenruh reetwarf 3982 3982 0
heisse_quellen reetwarf 4186 4191 0
goldstrand reetwarf 4004 4009 0
bunter_markt reetwarf 4551 4543 0
lavaroehre reetwarf 4415 4415 0
kraterrand reetwarf 4487 4487 0
reetwarf schwarzer_strand 3817 3817 0
alter_lorbeer reetwarf 4691 4683 0
gallionsfigur reetwarf 4382 4373 0
moewenwarft salzwiesen 996 996 0
moewenwarft salzwiesen 996 996 1
salzwiesen teerhafen 3306 3300 0
salzwiesen teerhafen 3306 3300 1
salzwiesen sonnhafen 3502 3502 0
salzwiesen sonnhafen 3502 3502 1
nebelterrassen salzwiesen 3790 3796 0
nebelterrassen salzwiesen 3790 3796 1
mandelgrund salzwiesen 3523 3515 0
mandelgrund salzwiesen 3523 3515 1
salzwiesen zitronenbucht 3239 3239 0
salzwiesen zitronenbucht 3239 3239 1
aschreben salzwiesen 3530 3530 0
aschreben salzwiesen 3530 3530 1
purpurstrand salzwiesen 3234 3239 0
purpurstrand salzwiesen 3234 3239 1
lorbeerhain salzwiesen 3472 3472 0
lorbeerhain salzwiesen 3472 3472 1
klippennest salzwiesen 3348 3348 0
klippennest salzwiesen 3348 3348 1
hakenbucht salzwiesen 3293 3293 0
hakenbucht salzwiesen 3293 3293 1
rumpfheim salzwiesen 3180 3171 0
rumpfheim salzwiesen 3180 3171 1
salzwiesen schlupfloch 3768 3776 0
salzwiesen schlupfloch 3768 3776 1
salzwiesen teerfass 3520 3520 0
salzwiesen teerfass 3520 3520 1
salzauge salzwiesen 3915 3915 0
salzauge salzwiesen 3915 3915 1
duenenruh salzwiesen 3122 3122 0
duenenruh salzwiesen 3122 3122 1
heisse_quellen salzwiesen 3326 3332 0
heisse_quellen salzwiesen 3326 3332 1
goldstrand salzwiesen 3144 3150 0
goldstrand salzwiesen 3144 3150 1
bunter_markt salzwiesen 3691 3683 0
bunter_markt salzwiesen 3691 3683 1
lavaroehre salzwiesen 3555 3555 0
lavaroehre salzwiesen 3555 3555 1
kraterrand salzwiesen 3628 3628 0
kraterrand salzwiesen 3628 3628 1
salzwiesen schwarzer_strand 2957 2957 0
salzwiesen schwarzer_strand 2957 2957 1
alter_lorbeer salzwiesen 3832 3823 0
alter_lorbeer salzwiesen 3832 3823 1
gallionsfigur salzwiesen 3522 3514 0
gallionsfigur salzwiesen 3522 3514 1
gansewarf moewenwarft 1230 1633 0
gansewarf sonnhafen 3918 4293 0
gansewarf nebelterrassen 4211 4580 0
gansewarf mandelgrund 3930 4313 0
gansewarf zitronenbucht 3654 4029 0
aschreben gansewarf 4320 3945 0
gansewarf purpurstrand 3655 4024 0
gansewarf lorbeerhain 3887 4262 0
gansewarf klippennest 3763 4138 0
gansewarf hakenbucht 3708 4083 0
gansewarf rumpfheim 3587 3970 0
gansewarf schlupfloch 4183 4566 0
gansewarf teerfass 3935 4310 0
gansewarf salzauge 4330 4705 0
duenenruh gansewarf 3913 3538 0
gansewarf heisse_quellen 3747 4116 0
gansewarf goldstrand 3565 3934 0
bunter_markt gansewarf 4481 4098 0
gansewarf lavaroehre 3970 4345 0
gansewarf kraterrand 4043 4418 0
gansewarf schwarzer_strand 3372 3747 0
alter_lorbeer gansewarf 4622 4238 0
gallionsfigur gansewarf 4312 3929 0
moewenwarft torfhude 1867 1529 0
sonnhafen torfhude 4116 3777 0
nebelterrassen torfhude 4403 4071 0
mandelgrund torfhude 4136 3790 0
torfhude zitronenbucht 3514 3852 0
aschreben torfhude 4143 3805 0
purpurstrand torfhude 3847 3514 0
lorbeerhain torfhude 4085 3747 0
klippennest torfhude 3961 3623 0
hakenbucht torfhude 3906 3568 0
rumpfheim torfhude 3793 3446 0
schlupfloch torfhude 4389 4043 0
teerfass torfhude 4133 3795 0
salzauge torfhude 4528 4190 0
duenenruh torfhude 3736 3397 0
heisse_quellen torfhude 3939 3607 0
goldstrand torfhude 3757 3425 0
bunter_markt torfhude 4304 3958 0
lavaroehre torfhude 4168 3830 0
kraterrand torfhude 4241 3903 0
schwarzer_strand torfhude 3570 3232 0
alter_lorbeer torfhude 4445 4098 0
gallionsfigur torfhude 4135 3789 0
moewenwarft schoepfmuehle 1373 1170 0
holzwende moewenwarft 1295 1833 0
frostweiler moewenwarft 1831 2406 0
moewenwarft strandgut 898 912 0
moewenwarft windlinde 1929 1396 0
haselgrund moewenwarft 3971 4400 0
kienrode moewenwarft 4381 4373 0
moewenwarft sandwerder 3184 3184 0
moewenwarft teerhafen 3672 3666 0
moewenwarft teerhafen 3672 3666 1
kelterbach moewenwarft 1595 2201 0
moewenwarft ostwacht 2946 2106 0
grenzhag moewenwarft 1444 1925 0
moewenwarft rohrdommel 2005 1669 0
erlenkamp moewenwarft 1726 1920 0
apfelried moewenwarft 2863 3237 0
moewenwarft weidenfurt 2587 2198 0
moewenwarft sonnhafen 3868 3868 0
moewenwarft sonnhafen 3868 3868 1
moewenwarft nebelterrassen 4161 4156 0
moewenwarft nebelterrassen 4161 4156 1
mandelgrund moewenwarft 3888 3880 0
mandelgrund moewenwarft 3888 3880 1
moewenwarft zitronenbucht 3604 3604 0
moewenwarft zitronenbucht 3604 3604 1
aschreben moewenwarft 3896 3896 0
aschreben moewenwarft 3896 3896 1
moewenwarft purpurstrand 3605 3599 0
moewenwarft purpurstrand 3605 3599 1
lorbeerhain moewenwarft 3837 3837 0
lorbeerhain moewenwarft 3837 3837 1
klippennest moewenwarft 3714 3714 0
klippennest moewenwarft 3714 3714 1
hakenbucht moewenwarft 3658 3658 0
hakenbucht moewenwarft 3658 3658 1
moewenwarft rumpfheim 3537 3545 0
moewenwarft rumpfheim 3537 3545 1
moewenwarft schlupfloch 4133 4141 0
moewenwarft schlupfloch 4133 4141 1
moewenwarft teerfass 3885 3885 0
moewenwarft teerfass 3885 3885 1
moewenwarft salzauge 4280 4280 0
moewenwarft salzauge 4280 4280 1
duenenruh moewenwarft 3488 3488 0
duenenruh moewenwarft 3488 3488 1
heisse_quellen moewenwarft 3691 3697 0
heisse_quellen moewenwarft 3691 3697 1
goldstrand moewenwarft 3509 3515 0
goldstrand moewenwarft 3509 3515 1
bunter_markt moewenwarft 4057 4048 0
bunter_markt moewenwarft 4057 4048 1
lavaroehre moewenwarft 3921 3921 0
lavaroehre moewenwarft 3921 3921 1
kraterrand moewenwarft 3993 3993 0
kraterrand moewenwarft 3993 3993 1
moewenwarft schwarzer_strand 3323 3323 0
moewenwarft schwarzer_strand 3323 3323 1
alter_lorbeer moewenwarft 4197 4189 0
alter_lorbeer moewenwarft 4197 4189 1
gallionsfigur moewenwarft 3887 3879 0
gallionsfigur moewenwarft 3887 3879 1
schoepfmuehle sonnhafen 3858 4032 0
nebelterrassen schoepfmuehle 4320 4151 0
mandelgrund schoepfmuehle 4053 3870 0
schoepfmuehle zitronenbucht 3594 3769 0
aschreben schoepfmuehle 4060 3886 0
purpurstrand schoepfmuehle 3763 3595 0
lorbeerhain schoepfmuehle 4002 3827 0
klippennest schoepfmuehle 3878 3703 0
hakenbucht schoepfmuehle 3822 3648 0
rumpfheim schoepfmuehle 3710 3527 0
schlupfloch schoepfmuehle 4306 4123 0
schoepfmuehle teerfass 3875 4050 0
salzauge schoepfmuehle 4444 4270 0
duenenruh schoepfmuehle 3652 3478 0
heisse_quellen schoepfmuehle 3856 3687 0
goldstrand schoepfmuehle 3674 3505 0
bunter_markt schoepfmuehle 4221 4038 0
lavaroehre schoepfmuehle 4085 3910 0
kraterrand schoepfmuehle 4157 3983 0
schoepfmuehle schwarzer_strand 3313 3487 0
alter_lorbeer schoepfmuehle 4361 4179 0
gallionsfigur schoepfmuehle 4052 3869 0
holzwende sonnhafen 3982 4492 0
holzwende nebelterrassen 4276 4780 0
holzwende mandelgrund 3994 4513 0
holzwende zitronenbucht 3718 4229 0
aschreben holzwende 4520 4010 0
holzwende purpurstrand 3719 4224 0
holzwende lorbeerhain 3952 4462 0
holzwende klippennest 3828 4338 0
hakenbucht holzwende 4283 3772 0
holzwende rumpfheim 3651 4170 0
holzwende schlupfloch 4247 4766 0
holzwende teerfass 4000 4510 0
holzwende salzauge 4394 4905 0
duenenruh holzwende 4112 3602 0
heisse_quellen holzwende 4316 3811 0
goldstrand holzwende 4134 3629 0
bunter_markt holzwende 4681 4163 0
holzwende lavaroehre 4035 4545 0
holzwende kraterrand 4107 4618 0
holzwende schwarzer_strand 3437 3947 0
alter_lorbeer holzwende 4822 4303 0
gallionsfigur holzwende 4512 3993 0
frostweiler sonnhafen 5238 5827 0
frostweiler nebelterrassen 5532 6114 0
frostweiler mandelgrund 5251 5847 0
frostweiler zitronenbucht 4975 5563 0
aschreben frostweiler 5855 5266 0
frostweiler purpurstrand 4975 5558 0
frostweiler lorbeerhain 5208 5796 0
frostweiler klippennest 5084 5672 0
frostweiler hakenbucht 5029 5617 0
frostweiler rumpfheim 4907 5504 0
frostweiler schlupfloch 5504 6100 0
frostweiler teerfass 5256 5844 0
frostweiler salzauge 5651 6239 0
duenenruh frostweiler 5447 4858 0
frostweiler heisse_quellen 5068 5650 0
frostweiler goldstrand 4886 5468 0
bunter_markt frostweiler 6016 5419 0
frostweiler lavaroehre 5291 5879 0
frostweiler kraterrand 5364 5952 0
frostweiler schwarzer_strand 4693 5282 0
alter_lorbeer frostweiler 6156 5559 0
frostweiler gallionsfigur 5250 5846 0
sonnhafen strandgut 4319 4319 0
nebelterrassen strandgut 4606 4612 0
mandelgrund strandgut 4339 4331 0
strandgut zitronenbucht 4055 4055 0
aschreben strandgut 4346 4346 0
purpurstrand strandgut 4050 4056 0
lorbeerhain strandgut 4288 4288 0
klippennest strandgut 4164 4164 0
hakenbucht strandgut 4109 4109 0
rumpfheim strandgut 3996 3988 0
schlupfloch strandgut 4592 4584 0
strandgut teerfass 4336 4336 0
salzauge strandgut 4731 4731 0
duenenruh strandgut 3939 3939 0
heisse_quellen strandgut 4142 4148 0
goldstrand strandgut 3960 3966 0
bunter_markt strandgut 4507 4499 0
lavaroehre strandgut 4371 4371 0
kraterrand strandgut 4444 4444 0
schwarzer_strand strandgut 3773 3773 0
alter_lorbeer strandgut 4648 4639 0
gallionsfigur strandgut 4338 4330 0
sonnhafen windlinde 4588 4083 0
nebelterrassen windlinde 4876 4377 0
mandelgrund windlinde 4609 4096 0
windlinde zitronenbucht 3820 4324 0
aschreben windlinde 4616 4111 0
purpurstrand windlinde 4319 3821 0
lorbeerhain windlinde 4558 4053 0
klippennest windlinde 4434 3929 0
hakenbucht windlinde 4378 3874 0
rumpfheim windlinde 4265 3752 0
schlupfloch windlinde 4862 4349 0
teerfass windlinde 4605 4101 0
salzauge windlinde 5000 4496 0
duenenruh windlinde 4208 3703 0
heisse_quellen windlinde 4411 3913 0
goldstrand windlinde 4229 3731 0
bunter_markt windlinde 4777 4264 0
lavaroehre windlinde 4641 4136 0
kraterrand windlinde 4713 4209 0
schwarzer_strand windlinde 4043 3538 0
alter_lorbeer windlinde 4917 4404 0
gallionsfigur windlinde 4607 4095 0
haselgrund sonnhafen 1544 1973 0
haselgrund nebelterrassen 1610 2033 0
haselgrund mandelgrund 1557 1994 0
haselgrund zitronenbucht 1297 1726 0
aschreben haselgrund 1687 1258 0
haselgrund purpurstrand 1020 1449 0
haselgrund lorbeerhain 1671 2100 0
haselgrund klippennest 1680 2109 0
hakenbucht haselgrund 1962 1533 0
haselgrund rumpfheim 1601 2038 0
haselgrund schlupfloch 1810 2247 0
haselgrund teerfass 1213 1642 0
haselgrund salzauge 1728 2157 0
duenenruh haselgrund 1540 1103 0
haselgrund heisse_quellen 1503 1932 0
goldstrand haselgrund 1423 994 0
bunter_markt haselgrund 2139 1702 0
haselgrund lavaroehre 1346 1775 0
haselgrund kraterrand 1620 2057 0
haselgrund schwarzer_strand 1351 1780 0
alter_lorbeer haselgrund 2336 1899 0
gallionsfigur haselgrund 2150 1713 0
kienrode sonnhafen 1516 1516 0
kienrode nebelterrassen 1402 1388 0
kienrode mandelgrund 1537 1537 0
kienrode zitronenbucht 1497 1489 0
aschreben kienrode 1166 1174 0
kienrode purpurstrand 1138 1129 0
kienrode lorbeerhain 1771 1757 0
kienrode klippennest 1948 1948 0
hakenbucht kienrode 1766 1780 0
kienrode rumpfheim 1900 1900 0
kienrode schlupfloch 1755 1747 0
kienrode teerfass 1051 1042 0
kienrode salzauge 1429 1421 0
duenenruh kienrode 1318 1318 0
heisse_quellen kienrode 1735 1744 0
goldstrand kienrode 1173 1188 0
bunter_markt kienrode 1682 1682 0
kienrode lavaroehre 1285 1277 0
kienrode kraterrand 1558 1558 0
kienrode schwarzer_strand 1703 1695 0
alter_lorbeer kienrode 1879 1879 0
gallionsfigur kienrode 1889 1889 0
sandwerder sonnhafen 1509 1509 0
nebelterrassen sandwerder 1796 1802 0
mandelgrund sandwerder 1529 1521 0
sandwerder zitronenbucht 1245 1245 0
aschreben sandwerder 1537 1537 0
purpurstrand sandwerder 1240 1246 0
lorbeerhain sandwerder 1478 1478 0
klippennest sandwerder 1451 1446 0
hakenbucht sandwerder 1299 1299 0
rumpfheim sandwerder 1275 1261 0
sandwerder schlupfloch 1774 1782 0
sandwerder teerfass 1526 1526 0
salzauge sandwerder 1921 1921 0
duenenruh sandwerder 1129 1129 0
heisse_quellen sandwerder 1332 1338 0
goldstrand sandwerder 1150 1156 0
bunter_markt sandwerder 1698 1689 0
lavaroehre sandwerder 1561 1561 0
kraterrand sandwerder 1634 1634 0
sandwerder schwarzer_strand 1038 1038 0
alter_lorbeer sandwerder 1838 1830 0
gallionsfigur sandwerder 1528 1520 0
sonnhafen teerhafen 1181 1172 0
sonnhafen teerhafen 1181 1172 1
nebelterrassen teerhafen 1199 1204 0
nebelterrassen teerhafen 1199 1204 1
mandelgrund teerhafen 1201 1193 0
mandelgrund teerhafen 1201 1193 1
teerhafen zitronenbucht 933 933 0
teerhafen zitronenbucht 933 933 1
aschreben teerhafen 853 853 0
aschreben teerhafen 853 853 1
purpurstrand teerhafen 615 615 0
purpurstrand teerhafen 615 615 1
lorbeerhain teerhafen 1308 1308 0
lorbeerhain teerhafen 1308 1308 1
klippennest teerhafen 1316 1308 0
klippennest teerhafen 1316 1308 1
hakenbucht teerhafen 1170 1170 0
hakenbucht teerhafen 1170 1170 1
rumpfheim teerhafen 1257 1243 0
rumpfheim teerhafen 1257 1243 1
schlupfloch teerhafen 1455 1446 0
schlupfloch teerhafen 1455 1446 1
teerfass teerhafen 748 748 0
teerfass teerhafen 748 748 1
salzauge teerhafen 1276 1276 0
salzauge teerhafen 1276 1276 1
duenenruh teerhafen 747 739 0
duenenruh teerhafen 747 739 1
heisse_quellen teerhafen 1139 1139 0
heisse_quellen teerhafen 1139 1139 1
goldstrand teerhafen 630 630 0
goldstrand teerhafen 630 630 1
bunter_markt teerhafen 1346 1338 0
bunter_markt teerhafen 1346 1338 1
lavaroehre teerhafen 941 941 0
lavaroehre teerhafen 941 941 1
kraterrand teerhafen 1223 1215 0
kraterrand teerhafen 1223 1215 1
schwarzer_strand teerhafen 1052 1046 0
schwarzer_strand teerhafen 1052 1046 1
alter_lorbeer teerhafen 1543 1535 0
alter_lorbeer teerhafen 1543 1535 1
gallionsfigur teerhafen 1357 1349 0
gallionsfigur teerhafen 1357 1349 1
kelterbach sonnhafen 3844 4450 0
kelterbach nebelterrassen 4137 4737 0
kelterbach mandelgrund 3856 4470 0
kelterbach zitronenbucht 3580 4186 0
aschreben kelterbach 4477 3871 0
kelterbach purpurstrand 3581 4181 0
kelterbach lorbeerhain 3813 4419 0
kelterbach klippennest 3689 4295 0
hakenbucht kelterbach 4240 3634 0
kelterbach rumpfheim 3513 4127 0
kelterbach schlupfloch 4109 4723 0
kelterbach teerfass 3861 4467 0
kelterbach salzauge 4256 4862 0
duenenruh kelterbach 4070 3464 0
heisse_quellen kelterbach 4273 3673 0
goldstrand kelterbach 4091 3491 0
bunter_markt kelterbach 4638 4024 0
kelterbach lavaroehre 3896 4502 0
kelterbach kraterrand 3969 4575 0
kelterbach schwarzer_strand 3298 3904 0
alter_lorbeer kelterbach 4779 4164 0
gallionsfigur kelterbach 4469 3855 0
ostwacht sonnhafen 4355 5195 0
nebelterrassen ostwacht 5482 4648 0
mandelgrund ostwacht 5215 4367 0
ostwacht zitronenbucht 4091 4931 0
aschreben ostwacht 5222 4383 0
ostwacht purpurstrand 4092 4926 0
lorbeerhain ostwacht 5164 4324 0
klippennest ostwacht 5040 4200 0
hakenbucht ostwacht 4985 4145 0
ostwacht rumpfheim 4024 4872 0
ostwacht schlupfloch 4620 5468 0
ostwacht teerfass 4372 5212 0
ostwacht salzauge 4767 5607 0
duenenruh ostwacht 4815 3975 0
heisse_quellen ostwacht 5018 4184 0
goldstrand ostwacht 4836 4002 0
bunter_markt ostwacht 5383 4535 0
lavaroehre ostwacht 5247 4407 0
kraterrand ostwacht 5320 4480 0
ostwacht schwarzer_strand 3809 4649 0
alter_lorbeer ostwacht 5524 4676 0
gallionsfigur ostwacht 5214 4366 0
grenzhag sonnhafen 3692 4173 0
grenzhag nebelterrassen 3986 4461 0
grenzhag mandelgrund 3705 4194 0
grenzhag zitronenbucht 3429 3909 0
aschreben grenzhag 4201 3720 0
grenzhag purpurstrand 3429 3904 0
grenzhag lorbeerhain 3662 4143 0
grenzhag klippennest 3538 4019 0
grenzhag hakenbucht 3483 3963 0
grenzhag rumpfheim 3361 3850 0
grenzhag schlupfloch 3958 4447 0
grenzhag teerfass 3710 4191 0
grenzhag salzauge 4105 4585 0
duenenruh grenzhag 3793 3312 0
grenzhag heisse_quellen 3522 3996 0
goldstrand grenzhag 3815 3340 0
bunter_markt grenzhag 4362 3873 0
grenzhag lavaroehre 3745 4226 0
grenzhag kraterrand 3818 4298 0
grenzhag schwarzer_strand 3147 3628 0
alter_lorbeer grenzhag 4502 4013 0
gallionsfigur grenzhag 4193 3704 0
rohrdommel sonnhafen 2964 3301 0
nebelterrassen rohrdommel 3588 3258 0
mandelgrund rohrdommel 3321 2977 0
rohrdommel zitronenbucht 2701 3037 0
aschreben rohrdommel 3329 2992 0
purpurstrand rohrdommel 3032 2701 0
lorbeerhain rohrdommel 3270 2934 0
klippennest rohrdommel 3146 2810 0
hakenbucht rohrdommel 3091 2754 0
rohrdommel rumpfheim 2633 2978 0
rohrdommel schlupfloch 3230 3574 0
rohrdommel teerfass 2982 3318 0
rohrdommel salzauge 3376 3713 0
duenenruh rohrdommel 2921 2584 0
heisse_quellen rohrdommel 3124 2793 0
goldstrand rohrdommel 2942 2611 0
bunter_markt rohrdommel 3490 3145 0
lavaroehre rohrdommel 3353 3017 0
kraterrand rohrdommel 3426 3089 0
rohrdommel schwarzer_strand 2419 2755 0
alter_lorbeer rohrdommel 3630 3285 0
gallionsfigur rohrdommel 3320 2975 0
erlenkamp sonnhafen 3021 3215 0
erlenkamp nebelterrassen 3315 3503 0
erlenkamp mandelgrund 3034 3236 0
erlenkamp zitronenbucht 2758 2951 0
aschreben erlenkamp 3243 3049 0
erlenkamp purpurstrand 2759 2946 0
erlenkamp lorbeerhain 2991 3185 0
erlenkamp klippennest 2867 3061 0
erlenkamp hakenbucht 2812 3005 0
erlenkamp rumpfheim 2690 2892 0
erlenkamp schlupfloch 3287 3489 0
erlenkamp teerfass 3039 3232 0
erlenkamp salzauge 3434 3627 0
duenenruh erlenkamp 2835 2641 0
erlenkamp heisse_quellen 2851 3038 0
erlenkamp goldstrand 2669 2856 0
bunter_markt erlenkamp 3404 3202 0
erlenkamp lavaroehre 3074 3268 0
erlenkamp kraterrand 3147 3340 0
erlenkamp schwarzer_strand 2476 2670 0
alter_lorbeer erlenkamp 3544 3342 0
erlenkamp gallionsfigur 3033 3234 0
apfelried sonnhafen 2322 2696 0
apfelried nebelterrassen 2616 2984 0
apfelried mandelgrund 2334 2717 0
apfelried zitronenbucht 2058 2432 0
apfelried aschreben 2350 2724 0
apfelried purpurstrand 2059 2427 0
apfelried lorbeerhain 2292 2666 0
apfelried klippennest 2168 2542 0
apfelried hakenbucht 2112 2486 0
apfelried rumpfheim 1991 2373 0
apfelried schlupfloch 2587 2970 0
apfelried teerfass 2340 2714 0
apfelried salzauge 2734 3108 0
apfelried duenenruh 1942 2316 0
apfelried heisse_quellen 2151 2519 0
apfelried goldstrand 1969 2337 0
apfelried bunter_markt 2503 2885 0
apfelried lavaroehre 2375 2749 0
apfelried kraterrand 2447 2821 0
apfelried schwarzer_strand 1777 2151 0
alter_lorbeer apfelried 3025 2643 0
apfelried gallionsfigur 2333 2716 0
sonnhafen weidenfurt 3883 3493 0
nebelterrassen weidenfurt 4170 3787 0
mandelgrund weidenfurt 3903 3506 0
weidenfurt zitronenbucht 3230 3619 0
aschreben weidenfurt 3911 3521 0
purpurstrand weidenfurt 3614 3231 0
lorbeerhain weidenfurt 3852 3463 0
klippennest weidenfurt 3728 3339 0
hakenbucht weidenfurt 3673 3284 0
rumpfheim weidenfurt 3560 3163 0
schlupfloch weidenfurt 4156 3759 0
teerfass weidenfurt 3900 3511 0
salzauge weidenfurt 4295 3906 0
duenenruh weidenfurt 3503 3113 0
heisse_quellen weidenfurt 3706 3323 0
goldstrand weidenfurt 3524 3141 0
bunter_markt weidenfurt 4072 3674 0
lavaroehre weidenfurt 3935 3546 0
kraterrand weidenfurt 4008 3619 0
schwarzer_strand weidenfurt 3337 2948 0
alter_lorbeer weidenfurt 4212 3814 0
gallionsfigur weidenfurt 3902 3505 0
mandelgrund sonnhafen 417 417 0
mandelgrund sonnhafen 417 417 1
sonnhafen zitronenbucht 652 652 0
sonnhafen zitronenbucht 652 652 1
aschreben sonnhafen 734 743 0
aschreben sonnhafen 734 743 1
purpurstrand sonnhafen 887 896 0
purpurstrand sonnhafen 887 896 1
lorbeerhain sonnhafen 621 627 0
lorbeerhain sonnhafen 621 627 1
klippennest sonnhafen 978 970 0
klippennest sonnhafen 978 970 1
hakenbucht sonnhafen 788 788 0
hakenbucht sonnhafen 788 788 1
rumpfheim sonnhafen 980 980 0
rumpfheim sonnhafen 980 980 1
sonnhafen teerfass 877 877 0
sonnhafen teerfass 877 877 1
salzauge sonnhafen 970 978 0
salzauge sonnhafen 970 978 1
duenenruh sonnhafen 713 713 0
duenenruh sonnhafen 713 713 1
heisse_quellen sonnhafen 765 757 0
heisse_quellen sonnhafen 765 757 1
goldstrand sonnhafen 830 836 0
goldstrand sonnhafen 830 836 1
lavaroehre sonnhafen 644 652 0
lavaroehre sonnhafen 644 652 1
schwarzer_strand sonnhafen 973 965 0
schwarzer_strand sonnhafen 973 965 1
alter_lorbeer sonnhafen 719 711 0
alter_lorbeer sonnhafen 719 711 1
gallionsfigur sonnhafen 753 745 0
gallionsfigur sonnhafen 753 745 1
mandelgrund nebelterrassen 898 884 0
mandelgrund nebelterrassen 898 884 1
nebelterrassen zitronenbucht 952 957 0
nebelterrassen zitronenbucht 952 957 1
aschreben nebelterrassen 744 730 0
aschreben nebelterrassen 744 730 1
nebelterrassen purpurstrand 914 920 0
nebelterrassen purpurstrand 914 920 1
lorbeerhain nebelterrassen 1112 1117 0
lorbeerhain nebelterrassen 1112 1117 1
klippennest nebelterrassen 1459 1445 0
klippennest nebelterrassen 1459 1445 1
hakenbucht nebelterrassen 1277 1277 0
hakenbucht nebelterrassen 1277 1277 1
nebelterrassen rumpfheim 1397 1411 0
nebelterrassen rumpfheim 1397 1411 1
nebelterrassen teerfass 895 909 0
nebelterrassen teerfass 895 909 1
nebelterrassen salzauge 536 536 0
nebelterrassen salzauge 536 536 1
duenenruh nebelterrassen 995 989 0
duenenruh nebelterrassen 995 989 1
heisse_quellen nebelterrassen 1264 1256 0
heisse_quellen nebelterrassen 1264 1256 1
goldstrand nebelterrassen 964 964 0
goldstrand nebelterrassen 964 964 1
lavaroehre nebelterrassen 593 579 0
lavaroehre nebelterrassen 593 579 1
nebelterrassen schwarzer_strand 1258 1272 0
nebelterrassen schwarzer_strand 1258 1272 1
alter_lorbeer nebelterrassen 1019 1019 0
alter_lorbeer nebelterrassen 1019 1019 1
gallionsfigur nebelterrassen 1223 1223 0
gallionsfigur nebelterrassen 1223 1223 1
aschreben mandelgrund 755 763 0
aschreben mandelgrund 755 763 1
mandelgrund purpurstrand 916 908 0
mandelgrund purpurstrand 916 908 1
lorbeerhain mandelgrund 608 613 0
lorbeerhain mandelgrund 608 613 1
klippennest mandelgrund 964 956 0
klippennest mandelgrund 964 956 1
hakenbucht mandelgrund 774 774 0
hakenbucht mandelgrund 774 774 1
mandelgrund rumpfheim 967 967 0
mandelgrund rumpfheim 967 967 1
mandelgrund schlupfloch 632 640 0
mandelgrund schlupfloch 632 640 1
mandelgrund teerfass 898 898 0
mandelgrund teerfass 898 898 1
mandelgrund salzauge 1017 1008 0
mandelgrund salzauge 1017 1008 1
duenenruh mandelgrund 726 734 0
duenenruh mandelgrund 726 734 1
goldstrand mandelgrund 843 857 0
goldstrand mandelgrund 843 857 1
bunter_markt mandelgrund 532 524 0
bunter_markt mandelgrund 532 524 1
lavaroehre mandelgrund 682 690 0
lavaroehre mandelgrund 682 690 1
kraterrand mandelgrund 663 663 0
kraterrand mandelgrund 663 663 1
mandelgrund schwarzer_strand 985 985 0
mandelgrund schwarzer_strand 985 985 1
alter_lorbeer mandelgrund 729 721 0
alter_lorbeer mandelgrund 729 721 1
gallionsfigur mandelgrund 740 732 0
gallionsfigur mandelgrund 740 732 1
aschreben zitronenbucht 751 751 0
aschreben zitronenbucht 751 751 1
purpurstrand zitronenbucht 681 687 0
purpurstrand zitronenbucht 681 687 1
lorbeerhain zitronenbucht 794 794 0
lorbeerhain zitronenbucht 794 794 1
klippennest zitronenbucht 838 830 0
klippennest zitronenbucht 838 830 1
hakenbucht zitronenbucht 656 662 0
hakenbucht zitronenbucht 656 662 1
rumpfheim zitronenbucht 791 782 0
rumpfheim zitronenbucht 791 782 1
schlupfloch zitronenbucht 926 918 0
schlupfloch zitronenbucht 926 918 1
teerfass zitronenbucht 876 868 0
teerfass zitronenbucht 876 868 1
salzauge zitronenbucht 1076 1076 0
salzauge zitronenbucht 1076 1076 1
duenenruh zitronenbucht 483 483 0
duenenruh zitronenbucht 483 483 1
goldstrand zitronenbucht 583 589 0
goldstrand zitronenbucht 583 589 1
bunter_markt zitronenbucht 818 810 0
bunter_markt zitronenbucht 818 810 1
lavaroehre zitronenbucht 717 717 0
lavaroehre zitronenbucht 717 717 1
kraterrand zitronenbucht 789 789 0
kraterrand zitronenbucht 789 789 1
schwarzer_strand zitronenbucht 680 666 0
schwarzer_strand zitronenbucht 680 666 1
alter_lorbeer zitronenbucht 1015 1007 0
alter_lorbeer zitronenbucht 1015 1007 1
gallionsfigur zitronenbucht 844 836 0
gallionsfigur zitronenbucht 844 836 1
aschreben purpurstrand 568 568 0
aschreben purpurstrand 568 568 1
aschreben lorbeerhain 990 984 0
aschreben lorbeerhain 990 984 1
aschreben klippennest 1235 1244 0
aschreben klippennest 1235 1244 1
aschreben hakenbucht 1068 1062 0
aschreben hakenbucht 1068 1062 1
aschreben rumpfheim 1188 1196 0
aschreben rumpfheim 1188 1196 1
aschreben schlupfloch 1008 1017 0
aschreben schlupfloch 1008 1017 1
aschreben salzauge 863 854 0
aschreben salzauge 863 854 1
aschreben duenenruh 749 757 0
aschreben duenenruh 749 757 1
aschreben heisse_quellen 1031 1031 0
aschreben heisse_quellen 1031 1031 1
aschreben goldstrand 618 612 0
aschreben goldstrand 618 612 1
aschreben bunter_markt 900 909 0
aschreben bunter_markt 900 909 1
aschreben kraterrand 777 785 0
aschreben kraterrand 777 785 1
aschreben schwarzer_strand 1049 1057 0
aschreben schwarzer_strand 1049 1057 1
alter_lorbeer aschreben 1105 1097 0
alter_lorbeer aschreben 1105 1097 1
aschreben gallionsfigur 1108 1116 0
aschreben gallionsfigur 1108 1116 1
lorbeerhain purpurstrand 1061 1055 0
lorbeerhain purpurstrand 1061 1055 1
klippennest purpurstrand 1105 1091 0
klippennest purpurstrand 1105 1091 1
hakenbucht purpurstrand 923 923 0
hakenbucht purpurstrand 923 923 1
purpurstrand rumpfheim 1044 1058 0
purpurstrand rumpfheim 1044 1058 1
purpurstrand schlupfloch 1162 1170 0
purpurstrand schlupfloch 1162 1170 1
purpurstrand teerfass 584 584 0
purpurstrand teerfass 584 584 1
purpurstrand salzauge 1038 1038 0
purpurstrand salzauge 1038 1038 1
heisse_quellen purpurstrand 893 887 0
heisse_quellen purpurstrand 893 887 1
bunter_markt purpurstrand 1062 1053 0
bunter_markt purpurstrand 1062 1053 1
lavaroehre purpurstrand 656 656 0
lavaroehre purpurstrand 656 656 1
kraterrand purpurstrand 938 930 0
kraterrand purpurstrand 938 930 1
purpurstrand schwarzer_strand 846 852 0
purpurstrand schwarzer_strand 846 852 1
alter_lorbeer purpurstrand 1258 1250 0
alter_lorbeer purpurstrand 1258 1250 1
gallionsfigur purpurstrand 1111 1097 0
gallionsfigur purpurstrand 1111 1097 1
klippennest lorbeerhain 756 748 0
klippennest lorbeerhain 756 748 1
hakenbucht lorbeerhain 566 566 0
hakenbucht lorbeerhain 566 566 1
lorbeerhain rumpfheim 759 759 0
lorbeerhain rumpfheim 759 759 1
lorbeerhain schlupfloch 687 701 0
lorbeerhain schlupfloch 687 701 1
lorbeerhain teerfass 1118 1132 0
lorbeerhain teerfass 1118 1132 1
lorbeerhain salzauge 1138 1144 0
lorbeerhain salzauge 1138 1144 1
duenenruh lorbeerhain 895 895 0
duenenruh lorbeerhain 895 895 1
heisse_quellen lorbeerhain 544 535 0
heisse_quellen lorbeerhain 544 535 1
goldstrand lorbeerhain 957 963 0
goldstrand lorbeerhain 957 963 1
bunter_markt lorbeerhain 616 602 0
bunter_markt lorbeerhain 616 602 1
lavaroehre lorbeerhain 917 911 0
lavaroehre lorbeerhain 917 911 1
kraterrand lorbeerhain 898 884 0
kraterrand lorbeerhain 898 884 1
lorbeerhain schwarzer_strand 811 819 0
lorbeerhain schwarzer_strand 811 819 1
gallionsfigur lorbeerhain 437 429 0
gallionsfigur lorbeerhain 437 429 1
klippennest rumpfheim 617 617 0
klippennest rumpfheim 617 617 1
klippennest schlupfloch 1052 1052 0
klippennest schlupfloch 1052 1052 1
klippennest teerfass 1361 1361 0
klippennest teerfass 1361 1361 1
klippennest salzauge 1503 1495 0
klippennest salzauge 1503 1495 1
duenenruh klippennest 930 938 0
duenenruh klippennest 930 938 1
heisse_quellen klippennest 657 665 0
heisse_quellen klippennest 657 665 1
goldstrand klippennest 993 1007 0
goldstrand klippennest 993 1007 1
bunter_markt klippennest 967 967 0
bunter_markt klippennest 967 967 1
klippennest lavaroehre 1218 1210 0
klippennest lavaroehre 1218 1210 1
klippennest kraterrand 1241 1241 0
klippennest kraterrand 1241 1241 1
klippennest schwarzer_strand 682 682 0
klippennest schwarzer_strand 682 682 1
alter_lorbeer klippennest 1107 1107 0
alter_lorbeer klippennest 1107 1107 1
hakenbucht rumpfheim 545 545 0
hakenbucht rumpfheim 545 545 1
hakenbucht schlupfloch 862 870 0
hakenbucht schlupfloch 862 870 1
hakenbucht teerfass 1179 1193 0
hakenbucht teerfass 1179 1193 1
hakenbucht salzauge 1313 1313 0
hakenbucht salzauge 1313 1313 1
duenenruh hakenbucht 762 757 0
duenenruh hakenbucht 762 757 1
hakenbucht heisse_quellen 475 475 0
hakenbucht heisse_quellen 475 475 1
goldstrand hakenbucht 825 825 0
goldstrand hakenbucht 825 825 1
bunter_markt hakenbucht 785 777 0
bunter_markt hakenbucht 785 777 1
hakenbucht lavaroehre 1036 1042 0
hakenbucht lavaroehre 1036 1042 1
hakenbucht kraterrand 1051 1059 0
hakenbucht kraterrand 1051 1059 1
hakenbucht schwarzer_strand 632 627 0
hakenbucht schwarzer_strand 632 627 1
alter_lorbeer hakenbucht 926 917 0
alter_lorbeer hakenbucht 926 917 1
rumpfheim schlupfloch 1054 1063 0
rumpfheim schlupfloch 1054 1063 1
rumpfheim teerfass 1313 1313 0
rumpfheim teerfass 1313 1313 1
rumpfheim salzauge 1506 1506 0
rumpfheim salzauge 1506 1506 1
duenenruh rumpfheim 883 891 0
duenenruh rumpfheim 883 891 1
heisse_quellen rumpfheim 667 667 0
heisse_quellen rumpfheim 667 667 1
goldstrand rumpfheim 945 960 0
goldstrand rumpfheim 945 960 1
bunter_markt rumpfheim 978 970 0
bunter_markt rumpfheim 978 970 1
lavaroehre rumpfheim 1162 1171 0
lavaroehre rumpfheim 1162 1171 1
kraterrand rumpfheim 1235 1243 0
kraterrand rumpfheim 1235 1243 1
alter_lorbeer rumpfheim 1118 1110 0
alter_lorbeer rumpfheim 1118 1110 1
gallionsfigur rumpfheim 808 800 0
gallionsfigur rumpfheim 808 800 1
schlupfloch teerfass 1151 1151 0
schlupfloch teerfass 1151 1151 1
salzauge schlupfloch 726 726 0
salzauge schlupfloch 726 726 1
duenenruh schlupfloch 979 987 0
duenenruh schlupfloch 979 987 1
heisse_quellen schlupfloch 839 839 0
heisse_quellen schlupfloch 839 839 1
goldstrand schlupfloch 1096 1110 0
goldstrand schlupfloch 1096 1110 1
lavaroehre schlupfloch 924 932 0
lavaroehre schlupfloch 924 932 1
schlupfloch schwarzer_strand 1115 1115 0
schlupfloch schwarzer_strand 1115 1115 1
alter_lorbeer schlupfloch 594 602 0
alter_lorbeer schlupfloch 594 602 1
gallionsfigur schlupfloch 832 832 0
gallionsfigur schlupfloch 832 832 1
salzauge teerfass 1017 1017 0
salzauge teerfass 1017 1017 1
duenenruh teerfass 772 764 0
duenenruh teerfass 772 764 1
heisse_quellen teerfass 1148 1156 0
heisse_quellen teerfass 1148 1156 1
goldstrand teerfass 628 634 0
goldstrand teerfass 628 634 1
bunter_markt teerfass 1043 1043 0
bunter_markt teerfass 1043 1043 1
kraterrand teerfass 920 920 0
kraterrand teerfass 920 920 1
schwarzer_strand teerfass 1149 1149 0
schwarzer_strand teerfass 1149 1149 1
alter_lorbeer teerfass 1240 1240 0
alter_lorbeer teerfass 1240 1240 1
gallionsfigur teerfass 1251 1251 0
gallionsfigur teerfass 1251 1251 1
duenenruh salzauge 1114 1114 0
duenenruh salzauge 1114 1114 1
heisse_quellen salzauge 1291 1282 0
heisse_quellen salzauge 1291 1282 1
goldstrand salzauge 1083 1088 0
goldstrand salzauge 1083 1088 1
bunter_markt salzauge 901 901 0
bunter_markt salzauge 901 901 1
lavaroehre salzauge 712 704 0
lavaroehre salzauge 712 704 1
kraterrand salzauge 986 977 0
kraterrand salzauge 986 977 1
salzauge schwarzer_strand 1383 1391 0
salzauge schwarzer_strand 1383 1391 1
alter_lorbeer salzauge 1045 1045 0
alter_lorbeer salzauge 1045 1045 1
gallionsfigur salzauge 1250 1250 0
gallionsfigur salzauge 1250 1250 1
duenenruh heisse_quellen 726 726 0
duenenruh heisse_quellen 726 726 1
bunter_markt duenenruh 879 871 0
bunter_markt duenenruh 879 871 1
duenenruh lavaroehre 754 754 0
duenenruh lavaroehre 754 754 1
duenenruh kraterrand 839 839 0
duenenruh kraterrand 839 839 1
duenenruh schwarzer_strand 686 686 0
duenenruh schwarzer_strand 686 686 1
alter_lorbeer duenenruh 1076 1068 0
alter_lorbeer duenenruh 1076 1068 1
duenenruh gallionsfigur 936 944 0
duenenruh gallionsfigur 936 944 1
goldstrand heisse_quellen 789 794 0
goldstrand heisse_quellen 789 794 1
bunter_markt heisse_quellen 755 755 0
bunter_markt heisse_quellen 755 755 1
heisse_quellen lavaroehre 1005 1005 0
heisse_quellen lavaroehre 1005 1005 1
heisse_quellen kraterrand 1028 1028 0
heisse_quellen kraterrand 1028 1028 1
heisse_quellen schwarzer_strand 665 679 0
heisse_quellen schwarzer_strand 665 679 1
alter_lorbeer heisse_quellen 895 895 0
alter_lorbeer heisse_quellen 895 895 1
gallionsfigur heisse_quellen 610 602 0
gallionsfigur heisse_quellen 610 602 1
bunter_markt goldstrand 1002 988 0
bunter_markt goldstrand 1002 988 1
goldstrand lavaroehre 701 706 0
goldstrand lavaroehre 701 706 1
goldstrand kraterrand 925 919 0
goldstrand kraterrand 925 919 1
goldstrand schwarzer_strand 748 754 0
goldstrand schwarzer_strand 748 754 1
alter_lorbeer goldstrand 1199 1185 0
alter_lorbeer goldstrand 1199 1185 1
gallionsfigur goldstrand 1013 999 0
gallionsfigur goldstrand 1013 999 1
bunter_markt lavaroehre 824 815 0
bunter_markt lavaroehre 824 815 1
bunter_markt schwarzer_strand 1030 1030 0
bunter_markt schwarzer_strand 1030 1030 1
alter_lorbeer bunter_markt 584 584 0
alter_lorbeer bunter_markt 584 584 1
bunter_markt gallionsfigur 734 734 0
bunter_markt gallionsfigur 734 734 1
kraterrand lavaroehre 665 651 0
kraterrand lavaroehre 665 651 1
lavaroehre schwarzer_strand 1023 1031 0
lavaroehre schwarzer_strand 1023 1031 1
alter_lorbeer lavaroehre 1021 1012 0
alter_lorbeer lavaroehre 1021 1012 1
gallionsfigur lavaroehre 1043 1035 0
gallionsfigur lavaroehre 1043 1035 1
kraterrand schwarzer_strand 1096 1104 0
kraterrand schwarzer_strand 1096 1104 1
alter_lorbeer kraterrand 994 994 0
alter_lorbeer kraterrand 994 994 1
gallionsfigur kraterrand 1016 1016 0
gallionsfigur kraterrand 1016 1016 1
alter_lorbeer schwarzer_strand 1171 1171 0
alter_lorbeer schwarzer_strand 1171 1171 1
gallionsfigur schwarzer_strand 861 861 0
gallionsfigur schwarzer_strand 861 861 1
alter_lorbeer gallionsfigur 775 775 0
alter_lorbeer gallionsfigur 775 775 1$see$, E'\n') z on conflict do nothing;
insert into public.welt_gegend (art, x, y, schnee, name) select * from (values
('berg', -1210, 1360, false, 'Feuerhaupt'),
('berg', -1150, 1360, false, 'Feuerhaupt'),
('berg', -1090, 1360, false, 'Feuerhaupt'),
('berg', -1030, 1360, false, 'Feuerhaupt'),
('berg', -970, 1360, false, 'Feuerhaupt'),
('berg', -910, 1360, false, 'Feuerhaupt'),
('berg', -1270, 1420, false, 'Feuerhaupt'),
('berg', -1210, 1420, false, 'Feuerhaupt'),
('berg', -1030, 1420, false, 'Feuerhaupt'),
('berg', -1270, 1480, false, 'Feuerhaupt'),
('berg', -1270, 1540, false, 'Feuerhaupt'),
('berg', -1210, 1540, false, 'Feuerhaupt'),
('berg', -1090, 1540, false, 'Feuerhaupt'),
('berg', -1030, 1540, false, 'Feuerhaupt'),
('berg', -1150, 1600, false, 'Feuerhaupt'),
('berg', -850, 1960, false, 'Mandelinsel'),
('berg', -790, 1960, false, 'Mandelinsel'),
('berg', -730, 1960, false, 'Mandelinsel'),
('berg', -850, 2020, false, 'Mandelinsel'),
('berg', -790, 2020, false, 'Mandelinsel'),
('berg', -730, 2020, false, 'Mandelinsel'),
('berg', -1090, 2500, false, 'Zackeneiland'),
('wald', -970, 1540, false, 'Feuerhaupt'),
('wald', -1270, 2020, false, 'Lorbeerau'),
('wald', -850, 2080, false, 'Mandelinsel'),
('offen', -1330, 1000, false, 'Salzauge'),
('offen', -370, 1000, false, 'Schwarzsand'),
('offen', -1270, 1060, false, 'Salzauge'),
('offen', -490, 1060, false, 'Schwarzsand'),
('offen', -430, 1060, false, 'Schwarzsand'),
('offen', -370, 1060, false, 'Schwarzsand'),
('offen', -550, 1120, false, 'Schwarzsand'),
('offen', -910, 1240, false, 'Feuerhaupt'),
('offen', -850, 1240, false, 'Feuerhaupt'),
('offen', -1150, 1300, false, 'Feuerhaupt'),
('offen', -1090, 1300, false, 'Feuerhaupt'),
('offen', -910, 1300, false, 'Feuerhaupt'),
('offen', -850, 1300, false, 'Feuerhaupt'),
('offen', -1330, 1420, false, 'Feuerhaupt'),
('offen', -250, 1420, false, 'Weißdüne'),
('offen', -310, 1480, false, 'Weißdüne'),
('offen', -310, 1540, false, 'Weißdüne'),
('offen', -1270, 1600, false, 'Feuerhaupt'),
('offen', -370, 1600, false, 'Weißdüne'),
('offen', -310, 1600, false, 'Weißdüne'),
('offen', -1090, 1660, false, 'Feuerhaupt'),
('offen', -370, 1660, false, 'Weißdüne'),
('offen', -310, 1660, false, 'Weißdüne'),
('offen', -790, 1840, false, 'Mandelinsel'),
('offen', -730, 1840, false, 'Mandelinsel'),
('offen', -790, 1900, false, 'Mandelinsel'),
('offen', -730, 1900, false, 'Mandelinsel'),
('offen', -670, 1900, false, 'Mandelinsel'),
('offen', -910, 1960, false, 'Mandelinsel'),
('offen', -1330, 2020, false, 'Lorbeerau'),
('offen', -1210, 2020, false, 'Lorbeerau'),
('offen', -910, 2020, false, 'Mandelinsel'),
('offen', -670, 2020, false, 'Mandelinsel'),
('offen', -1210, 2080, false, 'Lorbeerau'),
('offen', -910, 2080, false, 'Mandelinsel'),
('offen', -730, 2080, false, 'Mandelinsel'),
('offen', -670, 2080, false, 'Mandelinsel'),
('offen', -730, 2140, false, 'Mandelinsel'),
('offen', -970, 2440, false, 'Zackeneiland'),
('offen', -550, 2500, false, 'Möwenriff'),
('wasser', -310, 880, false, 'Schwarzsand'),
('wasser', -370, 940, false, 'Schwarzsand'),
('wasser', -250, 940, false, 'Schwarzsand'),
('wasser', -1390, 1000, false, 'Salzauge'),
('wasser', -1210, 1000, false, 'Salzauge'),
('wasser', -490, 1000, false, 'Schwarzsand'),
('wasser', -430, 1000, false, 'Schwarzsand'),
('wasser', -1330, 1060, false, 'Salzauge'),
('wasser', -1210, 1060, false, 'Salzauge'),
('wasser', -550, 1060, false, 'Schwarzsand'),
('wasser', -310, 1060, false, 'Schwarzsand'),
('wasser', -610, 1120, false, 'Schwarzsand'),
('wasser', -370, 1120, false, 'Schwarzsand'),
('wasser', -490, 1180, false, 'Schwarzsand'),
('wasser', -1090, 1240, false, 'Feuerhaupt'),
('wasser', -790, 1240, false, 'Feuerhaupt'),
('wasser', -1210, 1300, false, 'Feuerhaupt'),
('wasser', -790, 1300, false, 'Feuerhaupt'),
('wasser', -1330, 1360, false, 'Feuerhaupt'),
('wasser', -1270, 1360, false, 'Feuerhaupt'),
('wasser', -850, 1360, false, 'Feuerhaupt'),
('wasser', -250, 1360, false, 'Weißdüne'),
('wasser', -1390, 1420, false, 'Feuerhaupt'),
('wasser', -910, 1420, false, 'Feuerhaupt'),
('wasser', -310, 1420, false, 'Weißdüne'),
('wasser', -910, 1480, false, 'Feuerhaupt'),
('wasser', -370, 1480, false, 'Weißdüne'),
('wasser', -910, 1540, false, 'Feuerhaupt'),
('wasser', -370, 1540, false, 'Weißdüne'),
('wasser', -1330, 1600, false, 'Feuerhaupt'),
('wasser', -910, 1600, false, 'Feuerhaupt'),
('wasser', -1270, 1660, false, 'Feuerhaupt'),
('wasser', -1090, 1720, false, 'Feuerhaupt'),
('wasser', -250, 1720, false, 'Weißdüne'),
('wasser', -850, 1780, false, 'Mandelinsel'),
('wasser', -790, 1780, false, 'Mandelinsel'),
('wasser', -730, 1780, false, 'Mandelinsel'),
('wasser', -670, 1840, false, 'Mandelinsel'),
('wasser', -1330, 1960, false, 'Lorbeerau'),
('wasser', -1270, 1960, false, 'Lorbeerau'),
('wasser', -970, 1960, false, 'Mandelinsel'),
('wasser', -1390, 2020, false, 'Lorbeerau'),
('wasser', -610, 2020, false, 'Mandelinsel'),
('wasser', -1390, 2080, false, 'Lorbeerau'),
('wasser', -1150, 2080, false, 'Lorbeerau'),
('wasser', -970, 2080, false, 'Mandelinsel'),
('wasser', -610, 2080, false, 'Mandelinsel'),
('wasser', -1390, 2140, false, 'Lorbeerau'),
('wasser', -910, 2140, false, 'Mandelinsel'),
('wasser', -850, 2140, false, 'Mandelinsel'),
('wasser', -670, 2140, false, 'Mandelinsel'),
('wasser', -1330, 2200, false, 'Lorbeerau'),
('wasser', -1270, 2200, false, 'Lorbeerau'),
('wasser', -790, 2200, false, 'Mandelinsel'),
('wasser', -730, 2200, false, 'Mandelinsel'),
('wasser', -970, 2380, false, 'Zackeneiland'),
('wasser', -910, 2380, false, 'Zackeneiland'),
('wasser', -490, 2440, false, 'Möwenriff'),
('wasser', -1150, 2500, false, 'Zackeneiland'),
('wasser', -850, 2500, false, 'Zackeneiland'),
('wasser', -430, 2500, false, 'Möwenriff'),
('wasser', -970, 2560, false, 'Zackeneiland'),
('wasser', -1090, 2620, false, 'Zackeneiland'),
('wasser', -1030, 2620, false, 'Zackeneiland'),
('wasser', -970, 2620, false, 'Zackeneiland'),
('wasser', -550, 2620, false, 'Möwenriff'),
('wasser', -490, 2620, false, 'Möwenriff')
) v(art, x, y, schnee, name) where not exists (select 1 from public.welt_gegend g where g.x < 0);
create or replace function public.jahreszeit_ist_winter(p text) returns boolean language sql immutable as $$ select p = 'winter' $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.wege_berechnen()'::regprocedure);
  if position($n0$  -- Über See: von der nächsten Stelle mit Anschluss ans Meer, das ganze Jahr (im Winter nur ab der Küste)
  for w in select f.a, f.b, f.kab, f.kba from welt_seewege f where f.winter = jahreszeit_ist_winter(jz) loop
    ii := (idx->>w.a)::int; jj := (idx->>w.b)::int; continue when ii is null or jj is null;
    if w.kab < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := w.kab; nx[(ii - 1) * n + jj] := jj; end if;
    if w.kba < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.kba; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;
  -- Boote: flussab schneller als flussauf$n0$ in d) = 0 then
    if position($o0$  -- Boote: flussab schneller als flussauf$o0$ in d) = 0 then raise exception 'Patch wege_berechnen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Boote: flussab schneller als flussauf$o0$, $n0$  -- Über See: von der nächsten Stelle mit Anschluss ans Meer, das ganze Jahr (im Winter nur ab der Küste)
  for w in select f.a, f.b, f.kab, f.kba from welt_seewege f where f.winter = jahreszeit_ist_winter(jz) loop
    ii := (idx->>w.a)::int; jj := (idx->>w.b)::int; continue when ii is null or jj is null;
    if w.kab < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := w.kab; nx[(ii - 1) * n + jj] := jj; end if;
    if w.kba < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.kba; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;
  -- Boote: flussab schneller als flussauf$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$    'jz', jahreszeit(),
    -- Seereisen ab Küstenorten des Festlands (zwischen den Inseln und im Sommer rechnet die Karte den Kurs selbst)
    'see', (select coalesce(json_agg(json_build_array(f.a, f.b, f.kab, f.kba)), '[]'::json) from welt_seewege f join welt_orte oa on oa.id = f.a join welt_orte ob on ob.id = f.b
              where f.winter and not (oa.x < 0 and ob.x < 0) and (jahreszeit() = 'winter' or (oa.x > 0 and ob.x > 0))),
$n0$ in d) = 0 then
    if position($o0$    'jz', jahreszeit(),
$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    'jz', jahreszeit(),
$o0$, $n0$    'jz', jahreszeit(),
    -- Seereisen ab Küstenorten des Festlands (zwischen den Inseln und im Sommer rechnet die Karte den Kurs selbst)
    'see', (select coalesce(json_agg(json_build_array(f.a, f.b, f.kab, f.kba)), '[]'::json) from welt_seewege f join welt_orte oa on oa.id = f.a join welt_orte ob on ob.id = f.b
              where f.winter and not (oa.x < 0 and ob.x < 0) and (jahreszeit() = 'winter' or (oa.x > 0 and ob.x > 0))),
$n0$);
  end if;
  execute d;
end $p$;

insert into public.welt_beziehungen (a, b, art, grund) values
('sonnhafen', 'klippennest', 'rivalitaet', 'Jedes dritte Schiff kommt leer an'),
('sonnhafen', 'salzwacht', 'buendnis', 'Süßwein gegen Bauholz und Salz'),
('klippennest', 'salzwacht', 'rivalitaet', 'Der Rat der Reeder hat ein Kopfgeld ausgesetzt'),
('nebelterrassen', 'sonnhafen', 'handel', 'Obst und Gemüse'), ('aschreben', 'sonnhafen', 'handel', 'Süßwein'), ('purpurstrand', 'sonnhafen', 'handel', 'Roter Farbstoff'),
('purpurstrand', 'moosherz', 'handel', 'Purpur für den Hof'), ('zitronenbucht', 'salzwacht', 'handel', 'Zitronen für die Schiffe'), ('mandelgrund', 'sonnhafen', 'handel', 'Mandeln und Ziegenkäse'),
('lorbeerhain', 'sonnhafen', 'handel', 'Bauholz'), ('salzauge', 'sonnhafen', 'handel', 'Feines Salz'), ('schlupfloch', 'klippennest', 'handel', 'Ware ohne Papiere'), ('teerfass', 'hakenbucht', 'handel', 'Teer für die Werft')
on conflict (a, b, art) do nothing;
insert into public.reich_beziehungen (a, b, art, grund) select v.* from (values
('freibeuter', 'kapitaensrat', 'rivalitaet', 'Jedes dritte Schiff kommt leer an'), ('kapitaensrat', 'salzbund', 'buendnis', 'Süßwein gegen Bauholz und Salz'), ('freibeuter', 'salzbund', 'rivalitaet', 'Kopfgeld der Reeder')) v(a, b, art, grund)
where not exists (select 1 from public.reich_beziehungen r where r.a = v.a and r.b = v.b and r.art = v.art);
insert into public.reich_eigenheit (reich, taktik, taktik_text, brauch, brauch_text, brauch_at) values
('kapitaensrat', 'Landung im Morgengrauen', 'Sie kommen mit der Flut und sind an der Küste gefährlich (+6), im Landesinneren fehlen ihnen die Schiffe (−4). Wer ihre Inseln belagert, muss erst landen (+5). Gegenmittel: Kundschafter sehen die Segel rechtzeitig, ein Spion kennt eine stille Bucht.',
 'Nacht der Laternen', 'Alle zwei Wochen setzen sie Laternen aufs Wasser, eine für jeden, der gerade nicht da ist. Fremde Dörfer dürfen eine mitschicken, und jede bekommt eine Kiste Südfrüchte zurück.', now() - interval '12 days'),
('freibeuter', 'Falsche Flagge', 'Sie kommen als Händler und gehen als Sieger: Beim Angriff überraschen sie (+5). In ihren versteckten Buchten sind sie schwer zu fassen (+4). In offener Feldschlacht läuft jeder in eine andere Richtung (−5). Gegenmittel: Kundschafter oder ein Spion erkennen sie.',
 'Ehrliche Beute', 'Alle zwei Wochen verkaufen sie Schatzkarten. Etwa jede zweite stimmt, und darauf sind sie stolz. Der Kapitänsrat sieht solche Geschäfte nicht gern.', now() - interval '5 days')
on conflict (reich) do nothing;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_eigenheit(bigint)'::regprocedure);
  if position($n0$q.r in ('falbenbund', 'deichbund', 'kapitaensrat', 'freibeuter')$n0$ in d) = 0 then
    if position($o0$q.r in ('falbenbund', 'deichbund')$o0$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$q.r in ('falbenbund', 'deichbund')$o0$, $n0$q.r in ('falbenbund', 'deichbund', 'kapitaensrat', 'freibeuter')$n0$);
  end if;
  if position($n1$    pp := 0;
    if x.r = 'kapitaensrat' then
      if x.seite = 'A' then
        if exists (select 1 from welt_orte z where z.id = coalesce(s.v_ort, s.ort) and z.landschaft in ('insel', 'hafen', 'kueste', 'fjord')) then pp := case when gegen then 1 else 6 end; txt := 'Kapitänsrat: Landung im Morgengrauen' || case when gegen then ' – die Segel wurden früh gesehen' else ' (Kundschafter helfen dagegen)' end;
        else pp := -4; txt := 'Kapitänsrat: Weit weg von den Schiffen'; end if;
      elsif s.art = 'belagerung' then pp := case when spion then 2 else 5 end; txt := 'Kapitänsrat: Die Angreifer müssen erst landen' || case when spion then ' – in einer stillen Bucht' else ' (ein Spion könnte eine Bucht kennen)' end; end if;
    elsif x.r = 'freibeuter' then
      if s.art = 'feldschlacht' then pp := -5; txt := 'Freibeuter: Auf freiem Feld läuft jeder in eine andere Richtung';
      elsif x.seite = 'A' then pp := case when gegen then -1 else 5 end; txt := 'Freibeuter: Falsche Flagge' || case when gegen then ' – durchschaut' else ' (Kundschafter helfen dagegen)' end;
      else pp := case when gegen then 1 else 4 end; txt := 'Freibeuter: Versteckte Buchten' || case when gegen then ' – gefunden' else ' (Kundschafter helfen dagegen)' end; end if;
    elsif x.r = 'falbenbund' then$n1$ in d) = 0 then
    if position($o1$    pp := 0;
    if x.r = 'falbenbund' then$o1$ in d) = 0 then raise exception 'Patch sch_eigenheit(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    pp := 0;
    if x.r = 'falbenbund' then$o1$, $n1$    pp := 0;
    if x.r = 'kapitaensrat' then
      if x.seite = 'A' then
        if exists (select 1 from welt_orte z where z.id = coalesce(s.v_ort, s.ort) and z.landschaft in ('insel', 'hafen', 'kueste', 'fjord')) then pp := case when gegen then 1 else 6 end; txt := 'Kapitänsrat: Landung im Morgengrauen' || case when gegen then ' – die Segel wurden früh gesehen' else ' (Kundschafter helfen dagegen)' end;
        else pp := -4; txt := 'Kapitänsrat: Weit weg von den Schiffen'; end if;
      elsif s.art = 'belagerung' then pp := case when spion then 2 else 5 end; txt := 'Kapitänsrat: Die Angreifer müssen erst landen' || case when spion then ' – in einer stillen Bucht' else ' (ein Spion könnte eine Bucht kennen)' end; end if;
    elsif x.r = 'freibeuter' then
      if s.art = 'feldschlacht' then pp := -5; txt := 'Freibeuter: Auf freiem Feld läuft jeder in eine andere Richtung';
      elsif x.seite = 'A' then pp := case when gegen then -1 else 5 end; txt := 'Freibeuter: Falsche Flagge' || case when gegen then ' – durchschaut' else ' (Kundschafter helfen dagegen)' end;
      else pp := case when gegen then 1 else 4 end; txt := 'Freibeuter: Versteckte Buchten' || case when gegen then ' – gefunden' else ' (Kundschafter helfen dagegen)' end; end if;
    elsif x.r = 'falbenbund' then$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.herrscher_bote(text)'::regprocedure);
  if position($n0$    when 'kapitaensrat' then 'Ein braun gebrannter Matrose bringt einen Brief, der nach Zitronen riecht.'
    when 'freibeuter' then 'Jemand mit Ohrring und sehr gutem Gewissen lehnt am Tor.'
    when 'deichbund' then$n0$ in d) = 0 then
    if position($o0$    when 'deichbund' then$o0$ in d) = 0 then raise exception 'Patch herrscher_bote(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    when 'deichbund' then$o0$, $n0$    when 'kapitaensrat' then 'Ein braun gebrannter Matrose bringt einen Brief, der nach Zitronen riecht.'
    when 'freibeuter' then 'Jemand mit Ohrring und sehr gutem Gewissen lehnt am Tor.'
    when 'deichbund' then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.brauch_tick()'::regprocedure);
  if position($n0$      if e.reich = 'kapitaensrat' then
        titel := 'Die Nacht der Laternen';
        txt := 'Ein braun gebrannter Matrose stellt eine kleine Laterne auf den Brunnenrand. Auf den Sonneninseln schicken sie heute Nacht ein Licht aufs Meer für jeden, der nicht da ist. ' || e.herrscher || ' fragt, ob ' || v.name || ' eine mitschicken möchte.';
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Eine Laterne bauen und mitgeben (3 Waren)', jsonb_build_object('res', jsonb_build_object('waren', -3, 'nahrung', 12, 'stimmung', 2), 'gunst', 10, 'ansehen', 3, 'text', 'Eure Laterne ist die schiefste und schwimmt am weitesten. Zurück kommt eine Kiste voller Zitronen und Mandeln (+12 Vorräte), und im Dorf riecht es einen Tag lang nach Süden.')),
          jsonb_build_array('halb', 'Einen Namen nennen, für den sie ein Licht anzünden', jsonb_build_object('gunst', 3, 'text', 'Der Matrose schreibt den Namen auf und fragt nicht nach. In der Nacht brennt ein Licht mehr.')),
          jsonb_build_array('nein', 'Diesmal nicht', jsonb_build_object('gunst', 0, 'text', 'Er lässt die kleine Laterne trotzdem da. „Für das nächste Mal.“')));
      elsif e.reich = 'freibeuter' then
        titel := 'Eine ehrliche Schatzkarte';
        txt := 'Jemand mit Ohrring und sehr gutem Gewissen lehnt am Tor und hat eine Karte im Ärmel. „Von ' || e.herrscher || ' persönlich. Jede zweite stimmt, Ehrenwort. Nur welche, das weiß ich auch nicht.“';
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Die Karte kaufen (5 Waren, etwa jede zweite stimmt)', jsonb_build_object('res', jsonb_build_object('waren', -5), 'gunst', 5, 'neben', jsonb_build_object('reich', 'kapitaensrat', 'gunst', -2), 'chance', 0.5,
            'sieg', jsonb_build_object('res', jsonb_build_object('waren', 14), 'gunst', 5, 'ansehen', 3, 'text', 'Unter der dritten Palme von links liegt wirklich eine Kiste! Messingknöpfe, Tuch, ein silberner Löffel (+14 Waren). Die Karte hängt jetzt gerahmt im Langhaus.'),
            'text', 'Unter der dritten Palme von links liegt ein Zettel: „Zu langsam. Gruß, J.“ Immerhin ist die Karte hübsch gezeichnet.')),
          jsonb_build_array('halb', 'Nur einen Becher mit ihm trinken', jsonb_build_object('gunst', 2, 'text', 'Er erzählt drei Geschichten über den fehlenden Finger. Alle drei sind gelogen, und alle drei sind gut.')),
          jsonb_build_array('nein', 'Danke, nein', jsonb_build_object('gunst', 0, 'text', 'Er zuckt mit den Schultern und verkauft die Karte an einen Hirten, der nicht lesen kann.')));
      elsif e.reich = 'falbenbund' then
$n0$ in d) = 0 then
    if position($o0$      if e.reich = 'falbenbund' then
$o0$ in d) = 0 then raise exception 'Patch brauch_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      if e.reich = 'falbenbund' then
$o0$, $n0$      if e.reich = 'kapitaensrat' then
        titel := 'Die Nacht der Laternen';
        txt := 'Ein braun gebrannter Matrose stellt eine kleine Laterne auf den Brunnenrand. Auf den Sonneninseln schicken sie heute Nacht ein Licht aufs Meer für jeden, der nicht da ist. ' || e.herrscher || ' fragt, ob ' || v.name || ' eine mitschicken möchte.';
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Eine Laterne bauen und mitgeben (3 Waren)', jsonb_build_object('res', jsonb_build_object('waren', -3, 'nahrung', 12, 'stimmung', 2), 'gunst', 10, 'ansehen', 3, 'text', 'Eure Laterne ist die schiefste und schwimmt am weitesten. Zurück kommt eine Kiste voller Zitronen und Mandeln (+12 Vorräte), und im Dorf riecht es einen Tag lang nach Süden.')),
          jsonb_build_array('halb', 'Einen Namen nennen, für den sie ein Licht anzünden', jsonb_build_object('gunst', 3, 'text', 'Der Matrose schreibt den Namen auf und fragt nicht nach. In der Nacht brennt ein Licht mehr.')),
          jsonb_build_array('nein', 'Diesmal nicht', jsonb_build_object('gunst', 0, 'text', 'Er lässt die kleine Laterne trotzdem da. „Für das nächste Mal.“')));
      elsif e.reich = 'freibeuter' then
        titel := 'Eine ehrliche Schatzkarte';
        txt := 'Jemand mit Ohrring und sehr gutem Gewissen lehnt am Tor und hat eine Karte im Ärmel. „Von ' || e.herrscher || ' persönlich. Jede zweite stimmt, Ehrenwort. Nur welche, das weiß ich auch nicht.“';
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Die Karte kaufen (5 Waren, etwa jede zweite stimmt)', jsonb_build_object('res', jsonb_build_object('waren', -5), 'gunst', 5, 'neben', jsonb_build_object('reich', 'kapitaensrat', 'gunst', -2), 'chance', 0.5,
            'sieg', jsonb_build_object('res', jsonb_build_object('waren', 14), 'gunst', 5, 'ansehen', 3, 'text', 'Unter der dritten Palme von links liegt wirklich eine Kiste! Messingknöpfe, Tuch, ein silberner Löffel (+14 Waren). Die Karte hängt jetzt gerahmt im Langhaus.'),
            'text', 'Unter der dritten Palme von links liegt ein Zettel: „Zu langsam. Gruß, J.“ Immerhin ist die Karte hübsch gezeichnet.')),
          jsonb_build_array('halb', 'Nur einen Becher mit ihm trinken', jsonb_build_object('gunst', 2, 'text', 'Er erzählt drei Geschichten über den fehlenden Finger. Alle drei sind gelogen, und alle drei sind gut.')),
          jsonb_build_array('nein', 'Danke, nein', jsonb_build_object('gunst', 0, 'text', 'Er zuckt mit den Schultern und verkauft die Karte an einen Hirten, der nicht lesen kann.')));
      elsif e.reich = 'falbenbund' then
$n0$);
  end if;
  if position($n1$    if e.reich = 'kapitaensrat' then perform welt_ereignis(e.sitz, 'fest', 'Nacht der Laternen: Rund um die Sonneninseln schwimmen tausend kleine Lichter aufs Meer hinaus.', interval '1 day');
    elsif e.reich = 'freibeuter' then perform welt_ereignis(e.sitz, 'alltag', 'Im Klippennest werden wieder Schatzkarten gezeichnet. Die Tinte ist noch nass, das Papier schon alt.', interval '1 day');
    elsif e.reich = 'falbenbund' then perform welt_ereignis('zielstein'$n1$ in d) = 0 then
    if position($o1$    if e.reich = 'falbenbund' then perform welt_ereignis('zielstein'$o1$ in d) = 0 then raise exception 'Patch brauch_tick(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    if e.reich = 'falbenbund' then perform welt_ereignis('zielstein'$o1$, $n1$    if e.reich = 'kapitaensrat' then perform welt_ereignis(e.sitz, 'fest', 'Nacht der Laternen: Rund um die Sonneninseln schwimmen tausend kleine Lichter aufs Meer hinaus.', interval '1 day');
    elsif e.reich = 'freibeuter' then perform welt_ereignis(e.sitz, 'alltag', 'Im Klippennest werden wieder Schatzkarten gezeichnet. Die Tinte ist noch nass, das Papier schon alt.', interval '1 day');
    elsif e.reich = 'falbenbund' then perform welt_ereignis('zielstein'$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.brauch_anwenden(bigint, text, uuid, boolean)'::regprocedure);
  if position($n0$  if f ? 'neben' and not p_verfallen then perform herrscher_gunst_add(a.village_id, f->'neben'->>'reich', (f->'neben'->>'gunst')::int); end if;
  if p_wer is not null and$n0$ in d) = 0 then
    if position($o0$  if p_wer is not null and$o0$ in d) = 0 then raise exception 'Patch brauch_anwenden(bigint, text, uuid, boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if p_wer is not null and$o0$, $n0$  if f ? 'neben' and not p_verfallen then perform herrscher_gunst_add(a.village_id, f->'neben'->>'reich', (f->'neben'->>'gunst')::int); end if;
  if p_wer is not null and$n0$);
  end if;
  execute d;
end $p$;

-- Überfälle auf See: etwa alle fünf Tage ein Küstenort der KI, nie ein Spielerdorf und nie ein Lehen
create or replace function public.kaper_tick() returns text language plpgsql security definer set search_path to 'public' as $f$
declare z text;
begin
  if (select aufgeloest from welt_reiche where id = 'freibeuter') is not null or random() > 0.03 then return null; end if;
  if exists (select 1 from welt_ereignisse where art = 'ueberfall' and text like '%Freibeuter%' and von > now() - interval '3 days') then return null; end if;
  select o.id into z from welt_orte o where o.art = 'dorf' and o.village_id is null and o.herr is null and o.landschaft in ('insel', 'kueste', 'hafen') and o.reich not in ('freibeuter') and not exists (select 1 from welt_reiche r where r.sitz = o.id) order by random() limit 1;
  return case when z is not null then welt_ueberfall_auf(z, 'Freibeuter unter falscher Flagge') end;
end $f$;
revoke all on function public.kaper_tick() from public, anon, authenticated;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.herrscher_tick()'::regprocedure);
  if position($n0$  begin perform kaper_tick(); exception when others then perform tick_fehler_merken('kaper_tick', sqlerrm); end;
  begin n := n + brauch_tick();$n0$ in d) = 0 then
    if position($o0$  begin n := n + brauch_tick();$o0$ in d) = 0 then raise exception 'Patch herrscher_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  begin n := n + brauch_tick();$o0$, $n0$  begin perform kaper_tick(); exception when others then perform tick_fehler_merken('kaper_tick', sqlerrm); end;
  begin n := n + brauch_tick();$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.handel_ankunft()'::regprocedure);
  if position($n0$    if vid is not null then
      -- Wer bei den Freibeutern nicht beliebt ist, zahlt auf See manchmal „Zoll“
      if (select oa.x < 0 from welt_orte oa where oa.id = t.von_ort) is distinct from (select ob.x < 0 from welt_orte ob where ob.id = t.an_ort) and random() < 0.12 and herrscher_gunst_wert(vid, 'freibeuter') < 60 and t.menge >= 8 then
        t.menge := t.menge - greatest(1, round(t.menge * 0.2)); perform eco_log(vid, 'handel', 'Freibeuter haben das Schiff aus ' || ort_name(t.von_ort) || ' angehalten und ein Fünftel der Ladung als „Zoll“ behalten. Sie haben sich bedankt.', null, now());
      end if;
      perform eco_add(vid, jsonb_build_object(t.res, t.menge));$n0$ in d) = 0 then
    if position($o0$    if vid is not null then
      perform eco_add(vid, jsonb_build_object(t.res, t.menge));$o0$ in d) = 0 then raise exception 'Patch handel_ankunft(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if vid is not null then
      perform eco_add(vid, jsonb_build_object(t.res, t.menge));$o0$, $n0$    if vid is not null then
      -- Wer bei den Freibeutern nicht beliebt ist, zahlt auf See manchmal „Zoll“
      if (select oa.x < 0 from welt_orte oa where oa.id = t.von_ort) is distinct from (select ob.x < 0 from welt_orte ob where ob.id = t.an_ort) and random() < 0.12 and herrscher_gunst_wert(vid, 'freibeuter') < 60 and t.menge >= 8 then
        t.menge := t.menge - greatest(1, round(t.menge * 0.2)); perform eco_log(vid, 'handel', 'Freibeuter haben das Schiff aus ' || ort_name(t.von_ort) || ' angehalten und ein Fünftel der Ladung als „Zoll“ behalten. Sie haben sich bedankt.', null, now());
      end if;
      perform eco_add(vid, jsonb_build_object(t.res, t.menge));$n0$);
  end if;
  execute d;
end $p$;

create or replace function public.reich_abgabe_von(o welt_orte) returns jsonb language sql stable set search_path to 'public' as $f$
  select case
    when o.spezial && array['steinbruch'] then jsonb_build_object('stein', 4)
    when o.spezial && array['purpur', 'suesswein'] then jsonb_build_object('waren', 3)
    when o.spezial && array['suedfruechte'] then jsonb_build_object('nahrung', 7, 'waren', 1)
    when o.spezial && array['holz', 'harz', 'kohle', 'torf'] then jsonb_build_object('holz', 5)
    when o.spezial && array['salz', 'salzgarten', 'silber', 'wolle', 'pelz', 'markt', 'heiler'] then jsonb_build_object('waren', 2)
    else jsonb_build_object('nahrung', 6) end $f$;
create or replace function public.kueste_orte() returns text[] language sql immutable set search_path to 'public' as $f$
  select array['moewenkap', 'v71', 'salzwacht', 'tangfurt', 'reusenwinkel', 'faehrhaus', 'leuchtturm', 'wehrhaven', 'sonnhafen', 'zitronenbucht', 'purpurstrand', 'duenenruh']; $f$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.ort_bild(welt_orte)'::regprocedure);
  if position($n0$  select case when o.x < 0 and o.art <> 'burg' then case when o.spezial && array['lavahoehle'] then 'mine' when o.spezial && array['krater'] then 'berg' else 'insel' end when o.art in ('grossstadt', 'stadt') then 'stadt'$n0$ in d) = 0 then
    if position($o0$  select case when o.art in ('grossstadt', 'stadt') then 'stadt'$o0$ in d) = 0 then raise exception 'Patch ort_bild(welt_orte): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  select case when o.art in ('grossstadt', 'stadt') then 'stadt'$o0$, $n0$  select case when o.x < 0 and o.art <> 'burg' then case when o.spezial && array['lavahoehle'] then 'mine' when o.spezial && array['krater'] then 'berg' else 'insel' end when o.art in ('grossstadt', 'stadt') then 'stadt'$n0$);
  end if;
  execute d;
end $p$;

-- Auf den Inseln fehlt Holz: Dafür gibt es dort Purpur, Süßwein und Südfrüchte zu guten Kursen (Kurs wechselt wöchentlich, 1,10 bis 1,35)
create or replace function public.insel_angebote(p_ort text) returns jsonb language plpgsql stable security definer set search_path to 'public' as $f$
declare w text := to_char(now() at time zone 'Europe/Berlin', 'IYYY-IW'); f numeric; o jsonb := '[]'; x record; ba int;
begin
  for x in select * from (values ('purpur', 30, 'holz', 'waren', 'Purpurtuch', 0), ('fruechte', 25, 'holz', 'nahrung', 'Zitronen, Mandeln und Feigen', 0), ('wein', 30, 'stein', 'waren', 'Süßwein aus der Asche', 4)) v(id, ga, gib, bek, nm, st) loop
    f := 1.10 + sonder_zufall(p_ort || w || x.id) * 0.25; ba := greatest(1, round(x.ga * handel_wert(x.gib) / handel_wert(x.bek) * f * case when x.st > 0 then 0.75 else 1 end));
    o := o || jsonb_build_object('id', x.id, 'gib', x.gib, 'gib_menge', x.ga, 'bekomm', x.bek, 'bekomm_menge', ba, 'stimmung', x.st, 'titel', x.nm || ': ' || x.ga || ' ' || eco_res_name(x.gib) || ' gegen ' || ba || ' ' || eco_res_name(x.bek),
      'text', case when x.st > 0 then 'Beim ersten Fass wird im Dorf gesungen (Stimmung +' || x.st || ').' end, 'gut', f >= 1.25);
  end loop;
  return o;
end $f$;
revoke all on function public.insel_angebote(text) from public, anon;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sonder_info(text)'::regprocedure);
  if position($n0$    when 'quelle' then jsonb_build_array(jsonb_build_object('id', 'baden', 'titel', 'Einen Tag baden', 'text', 'Du kommst ausgeruht heim: nächster Kampf +35 Leben, und die gute Laune steckt dein Dorf an (Stimmung +4).'))
    when 'strand' then jsonb_build_array(jsonb_build_object('id', 'faulenzen', 'titel', 'Nichts tun', 'text', 'Muscheln sammeln, schwimmen, schlafen. Du bringst Mitbringsel für alle mit (Stimmung +6, +6 Vorräte).'))
    when 'inselmarkt' then insel_angebote(p_ort)
    else '[]'::jsonb end;$n0$ in d) = 0 then
    if position($o0$    else '[]'::jsonb end;$o0$ in d) = 0 then raise exception 'Patch sonder_info(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    else '[]'::jsonb end;$o0$, $n0$    when 'quelle' then jsonb_build_array(jsonb_build_object('id', 'baden', 'titel', 'Einen Tag baden', 'text', 'Du kommst ausgeruht heim: nächster Kampf +35 Leben, und die gute Laune steckt dein Dorf an (Stimmung +4).'))
    when 'strand' then jsonb_build_array(jsonb_build_object('id', 'faulenzen', 'titel', 'Nichts tun', 'text', 'Muscheln sammeln, schwimmen, schlafen. Du bringst Mitbringsel für alle mit (Stimmung +6, +6 Vorräte).'))
    when 'inselmarkt' then insel_angebote(p_ort)
    else '[]'::jsonb end;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sonder_aktion(text, text)'::regprocedure);
  if position($n0$'steinbruch', 'hexe', 'quelle', 'strand', 'inselmarkt') and v is null$n0$ in d) = 0 then
    if position($o0$'steinbruch', 'hexe') and v is null$o0$ in d) = 0 then raise exception 'Patch sonder_aktion(text, text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'steinbruch', 'hexe') and v is null$o0$, $n0$'steinbruch', 'hexe', 'quelle', 'strand', 'inselmarkt') and v is null$n0$);
  end if;
  if position($n1$  elsif typ = 'quelle' then
    update profiles set kampf_trank = '{"name": "Ausgeruht", "hp": 35}'::jsonb where id = uid; perform eco_add(v, '{"stimmung": 4}');
    perform eco_log(v, 'gut', (select character_name from profiles where id = uid) || ' schreibt aus den Heißen Quellen. Der Brief ist gewellt und riecht nach Zitrone.', null, now());
    txt := 'Du steigst vom kühlen ins warme ins heiße Becken und wieder zurück. Irgendwann weißt du nicht mehr, worüber du dir Sorgen gemacht hast. Du bist ausgeruht wie lange nicht.';
  elsif typ = 'strand' then
    perform eco_add(v, '{"stimmung": 6, "nahrung": 6}');
    perform eco_log(v, 'gut', (select character_name from profiles where id = uid) || ' schickt Muscheln und Feigen vom Goldstrand. Die Kinder halten die Muscheln ans Ohr und hören das Meer.', null, now());
    txt := 'Du tust nichts, und zwar gründlich. Gegen Abend sammelst du Muscheln für die Kinder und einen Korb Feigen für alle anderen.';
  elsif typ = 'inselmarkt' then
    select a.x into d from jsonb_array_elements(insel_angebote(p_ort)) a(x) where a.x->>'id' = p_wahl;
    if d is null then raise exception 'Dieses Angebot gibt es nicht.'; end if;
    select * into e from village_eco where village_id = v;
    if coalesce((e.res->>(d->>'gib'))::numeric, 0) < (d->>'gib_menge')::numeric then raise exception 'In deinem Dorf ist nicht genug % übrig.', eco_res_name(d->>'gib'); end if;
    perform eco_add(v, jsonb_build_object(d->>'gib', -(d->>'gib_menge')::numeric, d->>'bekomm', (d->>'bekomm_menge')::numeric, 'stimmung', coalesce((d->>'stimmung')::numeric, 0)));
    perform eco_log(v, 'handel', 'Vom Bunten Markt auf den Sonneninseln: ' || (d->>'titel') || '.', null, now());
    txt := 'Die Händlerin schlägt ein und kostet zur Sicherheit noch einmal den Wein. ' || (d->>'titel') || '.';
  else
    raise exception 'Hier gibt es nichts Besonderes zu tun.';$n1$ in d) = 0 then
    if position($o1$  else
    raise exception 'Hier gibt es nichts Besonderes zu tun.';$o1$ in d) = 0 then raise exception 'Patch sonder_aktion(text, text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  else
    raise exception 'Hier gibt es nichts Besonderes zu tun.';$o1$, $n1$  elsif typ = 'quelle' then
    update profiles set kampf_trank = '{"name": "Ausgeruht", "hp": 35}'::jsonb where id = uid; perform eco_add(v, '{"stimmung": 4}');
    perform eco_log(v, 'gut', (select character_name from profiles where id = uid) || ' schreibt aus den Heißen Quellen. Der Brief ist gewellt und riecht nach Zitrone.', null, now());
    txt := 'Du steigst vom kühlen ins warme ins heiße Becken und wieder zurück. Irgendwann weißt du nicht mehr, worüber du dir Sorgen gemacht hast. Du bist ausgeruht wie lange nicht.';
  elsif typ = 'strand' then
    perform eco_add(v, '{"stimmung": 6, "nahrung": 6}');
    perform eco_log(v, 'gut', (select character_name from profiles where id = uid) || ' schickt Muscheln und Feigen vom Goldstrand. Die Kinder halten die Muscheln ans Ohr und hören das Meer.', null, now());
    txt := 'Du tust nichts, und zwar gründlich. Gegen Abend sammelst du Muscheln für die Kinder und einen Korb Feigen für alle anderen.';
  elsif typ = 'inselmarkt' then
    select a.x into d from jsonb_array_elements(insel_angebote(p_ort)) a(x) where a.x->>'id' = p_wahl;
    if d is null then raise exception 'Dieses Angebot gibt es nicht.'; end if;
    select * into e from village_eco where village_id = v;
    if coalesce((e.res->>(d->>'gib'))::numeric, 0) < (d->>'gib_menge')::numeric then raise exception 'In deinem Dorf ist nicht genug % übrig.', eco_res_name(d->>'gib'); end if;
    perform eco_add(v, jsonb_build_object(d->>'gib', -(d->>'gib_menge')::numeric, d->>'bekomm', (d->>'bekomm_menge')::numeric, 'stimmung', coalesce((d->>'stimmung')::numeric, 0)));
    perform eco_log(v, 'handel', 'Vom Bunten Markt auf den Sonneninseln: ' || (d->>'titel') || '.', null, now());
    txt := 'Die Händlerin schlägt ein und kostet zur Sicherheit noch einmal den Wein. ' || (d->>'titel') || '.';
  else
    raise exception 'Hier gibt es nichts Besonderes zu tun.';$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.bauauftrag_ki(welt_orte)'::regprocedure);
  if position($n0$o.haeuser >= 11 and not 'markt' = any(o.spezial)),
    (8, 'zitrusgarten', 'Zitrusgarten', 'einen Zitrusgarten', 1.6, '{"holz":60,"stein":40}'::jsonb, false, 'Südfrüchte das ganze Jahr: mehr Vorräte und Waren als Abgabe.', o.landschaft = 'insel' and not 'suedfruechte' = any(o.spezial)),
    (9, 'purpurkueche', 'Purpurküche', 'eine Purpurküche', 2.0, '{"holz":70,"stein":50}'::jsonb, false, 'Roter Farbstoff, so teuer wie Silber: mehr Waren als Abgabe.', o.landschaft = 'insel' and not 'purpur' = any(o.spezial)),
    (10, 'aschereben', 'Aschereben', 'Weinmulden in der Asche', 1.8, '{"holz":20,"stein":90}'::jsonb, false, 'Süßer Wein: mehr Waren als Abgabe.', o.landschaft = 'insel' and not 'suesswein' = any(o.spezial)),
    (11, 'bootswerft', 'Bootswerft', 'eine Bootswerft', 2.2, '{"holz":150,"stein":30}'::jsonb, false, 'Hebt den Wohlstand deutlich.', o.landschaft = 'insel' and not 'werft' = any(o.spezial))
$n0$ in d) = 0 then
    if position($o0$o.haeuser >= 11 and not 'markt' = any(o.spezial))
$o0$ in d) = 0 then raise exception 'Patch bauauftrag_ki(welt_orte): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$o.haeuser >= 11 and not 'markt' = any(o.spezial))
$o0$, $n0$o.haeuser >= 11 and not 'markt' = any(o.spezial)),
    (8, 'zitrusgarten', 'Zitrusgarten', 'einen Zitrusgarten', 1.6, '{"holz":60,"stein":40}'::jsonb, false, 'Südfrüchte das ganze Jahr: mehr Vorräte und Waren als Abgabe.', o.landschaft = 'insel' and not 'suedfruechte' = any(o.spezial)),
    (9, 'purpurkueche', 'Purpurküche', 'eine Purpurküche', 2.0, '{"holz":70,"stein":50}'::jsonb, false, 'Roter Farbstoff, so teuer wie Silber: mehr Waren als Abgabe.', o.landschaft = 'insel' and not 'purpur' = any(o.spezial)),
    (10, 'aschereben', 'Aschereben', 'Weinmulden in der Asche', 1.8, '{"holz":20,"stein":90}'::jsonb, false, 'Süßer Wein: mehr Waren als Abgabe.', o.landschaft = 'insel' and not 'suesswein' = any(o.spezial)),
    (11, 'bootswerft', 'Bootswerft', 'eine Bootswerft', 2.2, '{"holz":150,"stein":30}'::jsonb, false, 'Hebt den Wohlstand deutlich.', o.landschaft = 'insel' and not 'werft' = any(o.spezial))
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ki_vorhaben_waehlen(welt_orte)'::regprocedure);
  if position($n0$  if o.landschaft = 'insel' then
    k := k || coalesce((select jsonb_agg(jsonb_build_object('art', e->>'gebaeude', 'name', e->>'was', 'aufwand', (e->>'aufwand')::numeric, 'w', 0.6)) from jsonb_array_elements(bauauftrag_ki(o)) e where e->>'gebaeude' in ('zitrusgarten', 'purpurkueche', 'aschereben', 'bootswerft')), '[]'::jsonb);
  end if;
  -- Ausbau der eigenen Spezialität$n0$ in d) = 0 then
    if position($o0$  -- Ausbau der eigenen Spezialität$o0$ in d) = 0 then raise exception 'Patch ki_vorhaben_waehlen(welt_orte): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Ausbau der eigenen Spezialität$o0$, $n0$  if o.landschaft = 'insel' then
    k := k || coalesce((select jsonb_agg(jsonb_build_object('art', e->>'gebaeude', 'name', e->>'was', 'aufwand', (e->>'aufwand')::numeric, 'w', 0.6)) from jsonb_array_elements(bauauftrag_ki(o)) e where e->>'gebaeude' in ('zitrusgarten', 'purpurkueche', 'aschereben', 'bootswerft')), '[]'::jsonb);
  end if;
  -- Ausbau der eigenen Spezialität$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ki_doerfer_leben()'::regprocedure);
  if position($n0$          elsif v->>'art' in ('zitrusgarten', 'purpurkueche', 'aschereben', 'bootswerft') then wl := wl + case v->>'art' when 'bootswerft' then 7 else 4 end;
            update welt_orte set spezial = array_append(spezial, case v->>'art' when 'zitrusgarten' then 'suedfruechte' when 'purpurkueche' then 'purpur' when 'aschereben' then 'suesswein' else 'werft' end) where id = o.id;
            txt := o.name || ' hat ' || (v->>'name') || ' fertig' || case v->>'art' when 'zitrusgarten' then '. Die Kinder zählen schon die Blüten.' when 'purpurkueche' then '. Ab heute haben dort alle rote Hände.' when 'aschereben' then '. In ein paar Jahren wird man den Wein kennen.' else '. Der erste Kahn schwimmt, wenn auch etwas schief.' end;
          elsif v->>'art' = 'palisade' then$n0$ in d) = 0 then
    if position($o0$          elsif v->>'art' = 'palisade' then$o0$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$          elsif v->>'art' = 'palisade' then$o0$, $n0$          elsif v->>'art' in ('zitrusgarten', 'purpurkueche', 'aschereben', 'bootswerft') then wl := wl + case v->>'art' when 'bootswerft' then 7 else 4 end;
            update welt_orte set spezial = array_append(spezial, case v->>'art' when 'zitrusgarten' then 'suedfruechte' when 'purpurkueche' then 'purpur' when 'aschereben' then 'suesswein' else 'werft' end) where id = o.id;
            txt := o.name || ' hat ' || (v->>'name') || ' fertig' || case v->>'art' when 'zitrusgarten' then '. Die Kinder zählen schon die Blüten.' when 'purpurkueche' then '. Ab heute haben dort alle rote Hände.' when 'aschereben' then '. In ein paar Jahren wird man den Wein kennen.' else '. Der erste Kahn schwimmt, wenn auch etwas schief.' end;
          elsif v->>'art' = 'palisade' then$n0$);
  end if;
  execute d;
end $p$;

insert into public.ort_funde (ort, nr, titel, text) values
('lavaroehre', 1, 'Der stille Teich', 'Du beugst dich über das Loch am Ende des Tunnels und siehst in eine zweite Höhle hinunter. Dann fällt dir ein Steinchen aus der Hand, und die zweite Höhle schlägt Wellen.'),
('lavaroehre', 2, 'Die blinden Krebse', 'Im Wasser sitzen winzige weiße Krebse, kaum größer als ein Reiskorn. Sie haben keine Augen. Sie weichen deinem Schatten trotzdem aus.'),
('kraterrand', 1, 'Das gekochte Ei', 'Neben einer dampfenden Ritze liegt eine Eierschale auf einem flachen Stein, dazu eine Prise Salz in einem Blatt. Jemand hat hier oben sehr zufrieden gefrühstückt.'),
('kraterrand', 2, 'Der Schatten des Berges', 'Die Sonne geht auf, und der Schatten des Feuerhaupts legt sich über das Meer, ein Dreieck bis zum Horizont. Ganz an der Spitze winkst du. Man weiß ja nie.'),
('schwarzer_strand', 1, 'Die Flaschenpost', 'In der Flasche steckt ein Zettel: „Falls du das liest: Mir geht es gut. Falls du Ilvi bist: Ich habe den Topf kaputt gemacht.“'),
('schwarzer_strand', 2, 'Die grünen Steine', 'Zwischen dem schwarzen Sand funkeln grüne Körner. Du füllst eine Hand voll in die Tasche, und am Abend sind es nur noch drei. Der Strand gibt ungern etwas her.'),
('alter_lorbeer', 1, 'Die elf Stämme', 'In jeden Stamm ist ein Paar Anfangsbuchstaben geschnitten, nur in den elften nicht. An dem hängt ein Schild: „Frei.“'),
('alter_lorbeer', 2, 'Der Pfiff', 'Von drüben pfeift jemand, lang, kurz, kurz. Von hier antwortet einer. Später erfährst du, was es hieß: „Suppe ist fertig.“ – „Komme.“'),
('gallionsfigur', 1, 'Der frische Anstrich', 'Die Lippen der hölzernen Dame sind heute erst gemalt, die Farbe klebt noch. Am Boden liegt ein Pinsel und daneben ein sehr kleiner Handabdruck.'),
('gallionsfigur', 2, 'Was sie ansieht', 'Du stellst dich neben sie und schaust, wohin sie schaut. Genau zwischen zwei Felsen hindurch, aufs offene Meer. Sie wurde nicht angespült. Man hat sie so hingestellt.')
on conflict do nothing;
-- ── Gebäude, die es nur in Inseldörfern gibt ──
alter table public.eco_buildings add column if not exists nur_land text;
insert into public.eco_buildings (id, name, dat, size, kosten, arbeit, max_stufe, wohnraum, stimmung, schutz, lager, benoetigt, laut, zuzug, rolle, mehrfach, bonus, nur_land) values
('zitrusgarten', 'Zitrusgarten', 'einen Zitrusgarten', 'M', '{"holz": 40, "stein": 50}', 160, 5, 0, 1, 0, '{}', '{}', false, 0, 'nahrung', false, '{"nahrung": 10}', 'insel'),
('purpurkueche', 'Purpurküche', 'eine Purpurküche', 'M', '{"holz": 60, "stein": 60}', 210, 5, 0, 0, 0, '{}', '{}', true, 0, 'waren', false, '{"waren": 14}', 'insel'),
('aschereben', 'Aschereben', 'Aschereben', 'M', '{"holz": 15, "stein": 90}', 190, 5, 0, 3, 0, '{}', '{}', false, 0.5, 'gemeinschaft', false, '{"waren": 5}', 'insel'),
('bootswerft', 'Bootswerft', 'eine Bootswerft', 'L', '{"holz": 150, "stein": 30}', 260, 4, 0, 0, 0, '{"nahrung": 60}', '{}', true, 0.5, 'nahrung', false, '{"nahrung": 5}', 'insel')
on conflict (id) do nothing;
create or replace function public.reise_tempo_dorf(p_v bigint) returns numeric language sql stable security definer set search_path to 'public' as $f$
  select case when p_v is null then 1.0
              when layout_plot((select layout from villages where id = p_v), 'pferdestall') is null then case when layout_plot((select layout from villages where id = p_v), 'bootswerft') is not null then 1.8 else 1.0 end
              when exists (select 1 from npcs n where n.village_id = p_v and n.tot_at is null and n.job = 'Pferdeknecht') then 2.5
              else 2.0 end $f$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_candidates(bigint, jsonb, jsonb, numeric, integer, integer)'::regprocedure);
  if position($n0$  for b in select * from eco_buildings loop
    continue when b.nur_land is not null and b.nur_land is distinct from v.gegend;
$n0$ in d) = 0 then
    if position($o0$  for b in select * from eco_buildings loop
$o0$ in d) = 0 then raise exception 'Patch eco_candidates(bigint, jsonb, jsonb, numeric, integer, integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  for b in select * from eco_buildings loop
$o0$, $n0$  for b in select * from eco_buildings loop
    continue when b.nur_land is not null and b.nur_land is distinct from v.gegend;
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$from eco_buildings b where (b.nur_land is null or b.nur_land = v.gegend) and (b.mehrfach or not b.id = any(types))$n0$ in d) = 0 then
    if position($o0$from eco_buildings b where (b.mehrfach or not b.id = any(types))$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from eco_buildings b where (b.mehrfach or not b.id = any(types))$o0$, $n0$from eco_buildings b where (b.nur_land is null or b.nur_land = v.gegend) and (b.mehrfach or not b.id = any(types))$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_anlegen(text)'::regprocedure);
  if position($n0$when o.landschaft in ('kueste', 'hafen', 'insel') then 'fjord'$n0$ in d) = 0 then
    if position($o0$when o.landschaft in ('kueste', 'hafen') then 'fjord'$o0$ in d) = 0 then raise exception 'Patch dorf_anlegen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$when o.landschaft in ('kueste', 'hafen') then 'fjord'$o0$, $n0$when o.landschaft in ('kueste', 'hafen', 'insel') then 'fjord'$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_rates(bigint, text)'::regprocedure);
  if position($n0$  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;
  if v.gegend = 'insel' then p_season := 'sommer'; end if;
$n0$ in d) = 0 then
    if position($o0$  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;
$o0$ in d) = 0 then raise exception 'Patch eco_rates(bigint, text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;
$o0$, $n0$  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;
  if v.gegend = 'insel' then p_season := 'sommer'; end if;
$n0$);
  end if;
  if position($n1$  if v.gegend = 'insel' then ph := ph * 0.65; bh := bh * 0.65; end if;  -- Bauholz ist auf den Inseln knapp
  bau := bau * (1 + (bon->>'bau')::numeric);
$n1$ in d) = 0 then
    if position($o1$  bau := bau * (1 + (bon->>'bau')::numeric);
$o1$ in d) = 0 then raise exception 'Patch eco_rates(bigint, text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  bau := bau * (1 + (bon->>'bau')::numeric);
$o1$, $n1$  if v.gegend = 'insel' then ph := ph * 0.65; bh := bh * 0.65; end if;  -- Bauholz ist auf den Inseln knapp
  bau := bau * (1 + (bon->>'bau')::numeric);
$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_tick(bigint)'::regprocedure);
  if position($n0$      + case r->>'season' when 'winter' then -5$n0$ in d) = 0 then
    if position($o0$      + case season when 'winter' then -5$o0$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      + case season when 'winter' then -5$o0$, $n0$      + case r->>'season' when 'winter' then -5$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_beugen(text)'::regprocedure);
  if position($n0$('Kapitänsrat der Sonneninseln', 'dem Kapitänsrat der Sonneninseln', 'den Kapitänsrat der Sonneninseln'), ('Freibeuter vom Zackeneiland', 'den Freibeutern vom Zackeneiland', 'die Freibeuter vom Zackeneiland'), ('Falbenbund der Weite', $n0$ in d) = 0 then
    if position($o0$('Falbenbund der Weite', $o0$ in d) = 0 then raise exception 'Patch reich_beugen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$('Falbenbund der Weite', $o0$, $n0$('Kapitänsrat der Sonneninseln', 'dem Kapitänsrat der Sonneninseln', 'den Kapitänsrat der Sonneninseln'), ('Freibeuter vom Zackeneiland', 'den Freibeutern vom Zackeneiland', 'die Freibeuter vom Zackeneiland'), ('Falbenbund der Weite', $n0$);
  end if;
  if position($n1$(Salzbund|Kapitänsrat|Falbenbund|$n1$ in d) = 0 then
    if position($o1$(Salzbund|Falbenbund|$o1$ in d) = 0 then raise exception 'Patch reich_beugen(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$(Salzbund|Falbenbund|$o1$, $n1$(Salzbund|Kapitänsrat|Falbenbund|$n1$);
  end if;
  execute d;
end $p$;

update public.welt_lore set text = text || ' Im Westen, vor der Küste von Salzwacht, liegen die Sonneninseln: warm zu jeder Jahreszeit, mit dem Vulkan Feuerhaupt. Der Kapitänsrat (Sitz Sonnhafen, Kapitänin Ilaria Windfang; Südfrüchte, Purpur, Süßwein, Nacht der Laternen) streitet dort mit den Freibeutern vom Zackeneiland (Sitz Klippennest, Käpten Jorna Dreifinger; falsche Flaggen, Schatzkarten). Auf dem Meer gibt es keine Straßen: Man geht zum nächsten Fluss oder zur Küste und segelt.'
  where id = 'kurz' and position('Sonneninseln' in text) = 0;
do $n$ begin
  if not exists (select 1 from welt_taten where daten->>'migration' = '199') then
    perform welt_tat_neu('reich', 'sonnhafen', 'Segel aus dem Westen', 'Ein Schiff mit gelben Segeln hat in Salzwacht angelegt, voll mit Zitronen, und das mitten im Winter. Draußen im Westen liegen Inseln, auf denen es nie schneit, sagt die Mannschaft. Sie sagt auch, man solle sich vor freundlichen Händlern mit Ohrring hüten.',
      'Man sagt, auf den Sonneninseln schlafen sie mittags, und keiner schämt sich dafür.', 3, null, '{"migration": "199"}'::jsonb);
  end if;
  perform wege_berechnen();
end $n$;