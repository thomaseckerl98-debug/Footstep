# Mossheart – Erweiterungen 09.–14.12.2026 (Migrationen 110–159)

Ergänzt die übrigen Projekt-Dokumente. Bei Widerspruch gilt der Code.

## Kampf und Krieg
- **Kampfdauer** (110): Story-Kämpfe 10/15/20 Min. je nach Schwierigkeit; Auto-Level-Haken wählt die seltenste Karte.
- **Ruhm** (111): aus allen ruhmreichen Taten (Brett 1/2/4, Haupt 2/4/6, Chronik 5/8/12, Kartenkämpfe, Siedlung, geheime Gildenaufträge); Nachzahlung erfolgt.
- **Belagerung** (112–114): Heer marschiert sichtbar die halbe Vorbereitung, dann Belagerung; Heimreise und Vorbereitungsaufgaben blockieren nicht mehr; Haken „rechtzeitig automatisch zur Schlacht reisen“; eigene Seite immer links.
- **Orden und Titel** (116): Orden für höchste Kombo (Bronze 100 … Sternenkette 10 000); Titel Anführer, Lebensretter, Schlachtensieger, Lehnsherr, Stadtgründer, Chronist, Abenteurer, Ruhmreich. Schlacht entschieden spätestens 12 Std. nach dem ersten Kampf; wer nicht kämpft, zählt nicht.
- **Kriegsbericht** (121) am Kriegsende ins Weltgeschehen.
- **Seiten bei Verbündeten** (125): Greift ein fremdes, verbündetes Reich an, kämpft es für die Gegenseite des angegriffenen Orts.
- **Krieg auf der Karte** (127): Stand, Zahl der Schlachten, spätestes Ende.
- **Militärgebäude** (128), Punkte auf die Siegchance, je Seite gedeckelt (Angriff 10, Verteidigung einer Belagerung 14), es zählt das stärkste Dorf der Seite:
  Kaserne +3–5, Rüstkammer +2–4, Schießplatz +2–4 (auf Mauern mehr), Turnierplatz +2–3; nur Verteidigung: Torhaus +3–4 (gegen Rammbock +1), Steinturm +2–3, Wassergraben +3–4.
- **Erobern ohne Feindschaft** (143): Feindschaft ≤ −4 ist keine Bedingung mehr. Ohne Krieg und ohne Feindschaft kostet der Feldzug zusätzlich 5 Ansehen (zum Angriff selbst), der Ort und die Nachbarn nehmen es übel; der Dialog warnt.
- **Krieg erklären** (146): Wer ein eigenes Reich anführt, kann einem fremden Reich den Krieg erklären (Diplomatie → Reiche → „⚔ Krieg erklären“ oder Rechtsklick auf einen Ort des Reichs). Nur mit Kriegsgrund: Bündnistreue (ein Verbündeter ist mit dem Ziel verfeindet), offene Feindschaft (Beziehung ≤ −4 zwischen Orten), Überfall in den letzten 14 Tagen oder alte Rivalität. Verbündete, die selbst mit dem Gegner verfeindet sind, ziehen mit (`a_mit`); Verbündete des Gegners kommen ihm zu Hilfe (`b_mit`), außer sie sind auch mit deiner Seite verbündet. Kriegsziel: Ort erobern (wird bei Sieg dein Lehen), Tribut (120 Holz, 80 Stein, 25 Waren, 150 Nahrung) oder Ehre (+20 Ansehen, Ruhm); jeder Sieg +12 Ruhm, mit Moosherz an der Seite +15 Königsgunst (+5 schon bei der Erklärung). Niederlage: −10 Ansehen, Tribut aus dem eigenen Dorf. Höchstens ein Krieg je Reich und zwei im Land. Im Krieg gilt Erobern als gerecht, auch gegen Verbündete des Gegners (`krieg_zwischen`). Die Kriegs-KI startet Schlachten nur aus KI-Reichen (147); Spieler-Reiche greifen nur an, wenn der Spieler es selbst tut. Hat eine Seite kein KI-Reich, greift in dieser Runde die andere Seite an. Kriegsmeldungen an den Kriegsführer (148): „Angriff auf X“, wenn die Gegenseite einen Ort der eigenen Seite angreift, sonst „Dein Krieg: Verbündeter greift X an“.
- **Gefolgschaft** (148): Lehen gehören ihrem Herrn. Sie zetteln keine Fehden an und stellen Truppen für seine Kämpfe (Angriff und Verteidigung, 3 Punkte je Lehen im Umkreis 1800, höchstens 9; der umkämpfte Ort selbst nicht). Im Krieg helfen die KI-Orte des eigenen Reichs auch beim Angriff des Spielers (2 je Ort, höchstens 6). Orte im Reich eines Spielers beginnen keine Fehden; niemand befehdet einen Ort im selben oder einem verbündeten Reich oder einen Kriegsgegner nebenbei.
- **Beistand verbündeter Höfe** (159): Der Herrscher eines Reichs im erklärten Krieg kann jeden KI-Verbündeten dieses Kriegs einmal je Schlacht um Truppen bitten (Schlachtfenster → „Beistand verbündeter Höfe“). Zusage mit Gunst + 10 % (15–90), Stärke 6 % + Gunst/1000 der Hauptstadt des Hofs, Anmarsch nach Reisezeit (kämen sie nach Kampfbeginn, sagt der Hof gleich ab). Zusage −8 Gunst, Absage −2. Danach ruft die Gegenseite ihre Verbündeten (je 60 %, 5 % ihrer Hauptstadt). Beispiel Lauterquell: Moosherz schickt etwa 200 Mann, die Chance steigt von 10 auf rund 42 %.
- **Vorbereitung aus der Ferne** (159): Wer zu einer Seite gehört, kann jede Vorbereitung auch von unterwegs angehen; Boten richten es aus, das dauert 25 % länger.
- **Belagerungswerkstatt** (126): 180 Holz, 40 Stein, 10 Waren, braucht Zimmerei; Beruf Zeugmeister. Rammbock beim Angriff für 60 Holz: Kampf erst nach 18 statt 12 Std., Verteidiger −5 und −2 je Mauerstufe, mit Zeugmeister weitere −3.
- **Waffenhilfe aus dem Reich** (139/140): Belagertes Spielerdorf in einem Reich bekommt +2 je Reichsort im Umkreis, höchstens +8.
- **Vorkriegsstimmung** (Client): Wird das eigene Dorf belagert, trüber Himmel, Feuerkörbe, Krähen, Schützen auf der Mauer, Bewohner rüsten sich.

## Weltkarte
- **Reiche** (Client): Einfluss breitet sich über das Gelände aus (Dijkstra auf 10er-Raster, Start bei −(26 + Gewicht × 24); Gewicht Großstadt 3, Stadt 2,3, Burg 1,9, Dorf 1, Kloster 0,75, Questort 0,45). Höhe macht teurer, Flüsse +9, Moore +1,2, Seen und Meer unpassierbar, dazu leichtes Rauschen. Freie Siedlungen behaupten ihr Umland ohne Farbe (freie Questorte nicht), Splitter unter 25 Zellen werden geschluckt, neutrale Lücken ohne eigenen freien Ort, die ganz von Reichen umschlossen sind (unter 600 Zellen), gehen an das umgebende Reich. Seen gehören dem Reich mit dem meisten Ufer, das Meer dem nächsten Küstenreich (keine Linien um Seen und an Küsten). Grenzlinie: weichgezeichnete Zugehörigkeit, Marching Squares bei 0,56, feine durchgezogene Linie in der Reichsfarbe. Fläche und Namen nur weit herausgezoomt; je näher, desto blasser die Fläche (ab Maßstab 0,87 nur noch 12 %), Namen bis 0,62. Standardmäßig eingeblendet.
- **Straßennetz mit Wirkung** (145): `welt_wege` (Server) mit Typen Pflaster (`stein`, Ausfallstraßen der Städte bis 1200), Reichsstraße (`haupt`, Spannbaum der Städte und Burgen), Landweg (`land`, Nachbarschaftsgraph der Siedlungen bis 1500), Pfad (`pfad`, Questort zur nächsten Siedlung), Fähre (`faehre`: Nebelfjord–Möwenkap–Salzwacht–Leuchtturm–Tangfurt–Reusenwinkel–Fährhaus, Fährhaus–Moosherz auf dem Fluss, Seewinkel–Rußgrund über den Spiegelsee) und 67 vorberechnete `kandidat`en.
  - Reisezeit: `reise_minuten` liest `welt_reisezeit` (Floyd–Warshall, `wege_berechnen()`, ca. 0,3 s). Kosten je Luftlinie: Pflaster 0,76, Reichsstraße 0,84–0,92, Landweg 0,90–0,97 (je weiter von einer Stadt, desto schlechter), Pfad 0,95, querfeldein 1,0, Fähre 0,55 + 24 Min. Anlegen.
  - Wege entstehen durch Nutzung: Spielerreisen (+1, Trigger auf `profiles.weg_ab`) und Handelszüge (+0,25, Trigger auf `welt_ereignisse`) treten jeden Abschnitt des schnellsten Wegs aus (`weg_nutzen`). `wege_tick()` täglich 03:53: Kandidat ab 8 → Trampelpfad, Pfad ab 30 → Landweg, Land-/Reichsstraße ab 80 nahe einer Stadt → Pflaster; Nutzung −7 % am Tag; ungenutzte neue Pfade wachsen nach 7 Tagen wieder zu. Jede Änderung steht im Weltgeschehen.
  - Karte: Linien kommen vom Server, Verlauf rechnet der Kartenrechner im Hintergrund (A* mit Vorliebe für vorhandene Straßen, Fähren übers Wasser, Zickzack begradigt, ortsfestes Rauschen für einen natürlichen Verlauf). Läuft ein Weg zu mindestens 60 % auf einer schon gezeichneten Straße, werden nur die Zubringer bis zur Einmündung gezeichnet. Pfade und Trampelspuren (Kandidaten ab Nutzung 3) nur ganz dezent.

## Reisen
- **Weg = Reisezeit** (Client 14.12.): Die Karte zeichnet genau den Weg, mit dem der Server die Zeit rechnet (`route()` in `weltkarte.js` spiegelt `wege_berechnen`; Kosten je Weg kommen als `k` aus `welt_karte`). Trampelspuren zählen erst als Pfad.
- **Querfeldein** (156/157): 1,5 × Luftlinie (im Winter 1,725), nur bis 1800. Nie übers Meer, über Seen nur im Winter (`welt_querfeld`, vorgerechnet mit `tools/flusswege.mjs`).
- **Boote auf Flüssen** (156): `welt_flusswege` zwischen Orten mit Anleger (`game/fluesse.js`): flussab 0,38, flussauf 0,85 je Flusslänge, +120 Einsteigen, Fußweg zum Ufer ×1,5. Figur sitzt auf dem Wasser im Boot („unterwegs im Boot“), Anleger als kleine Boote auf der Karte. Beispiel Sommer: Tannhöhe → Moosherz 60 Min. im Boot (zurück zu Fuß 96).
- **Jahreszeiten** (156/157): `jahreszeit()` wie im Spiel (Dez–Feb Winter). Winter: Flüsse, Flussfähre Fährhaus–Moosherz und Fähre über den Spiegelsee frieren ein (`welt_wege.friert`), man geht übers Eis; Schnee auf Pfaden +15 %, Landwegen +5 %; Pflaster und Reichsstraßen geräumt. Meeresfähren fahren immer. `wege_tick` rechnet beim Wechsel neu und meldet Eis bzw. Tauwetter (`wege_jahreszeit`, `welt_wege_stand`).
- **Echte Weglänge** (157): `welt_wege.umweg` = gezeichnete Länge / Luftlinie, normiert je Wegart (Pflaster 1,07, Reichsstraße 1,05, Landweg 1,25, Pfad 1,4, Fähre 1,37). Kurvige Bergwege dauern länger (Kalkgrube → Lauterquell 56 statt 35 Min.).
- **Haltestellen** (158): Führt eine Straße durch einen Ort, kann man dort auf- und absteigen (`welt_wege.halte`, Teilstrecken anteilig). Beispiel: Reichsstraße Kammwacht–Furtenau durch Rußgrund und Seewinkel (Seewinkel → Rußgrund 24 statt 51 Min.).
- **Selbstabgleich**: Die Karte meldet geänderte Weglängen und Haltestellen (`wege_umweg_melden`, z. B. neuer Pfad, Pflaster); der Server rechnet dann neu.
- **Straßenführung** (`game/strassen.js`, Worker und Node gleich): Reihenfolge Pflaster → Reichsstraße → Landweg → Pfad → Trampelspur. Jede Wegart hat ihren Charakter: Hauptstraßen gestreckt und ruhig, Pfade folgen dem Gelände und schlängeln sich. Spätere Wege münden in vorhandene Straßen (echte Kreuzungen) und gehen dann genau auf deren Linie, aber nur, wenn das höchstens 25 % plus ein kurzes Stück länger ist als der eigene Weg. Schleifen werden gekappt. Jeder Weg des Servers bekommt eine Linie.
- **Abenteuer-Reisen auf Straßen** (163): `welt_spieler` liefert bei Quests `start_pos`, `ziel_pos`, `u0`, `u1`. Die Karte legt die ganze Strecke Startort → Ort der Geschichte über das Wegnetz (`route()`, mit Jahreszeit, Booten, Querfeldein-Regeln) und setzt die Figur anteilig darauf (`teilRoute()`); vorher lag jeder Reiseabschnitt auf der Luftlinie, und die Figur lief z. B. von Tannhöhe querfeldein über Erzklamm statt die Straße nach Süden. Server-Position (`q_jetzt_pos`) und Reisezeiten der Geschichten bleiben unverändert.
- **Umplanen unterwegs** (124): neues Ziel ab der aktuellen Position.
- **Pferdestall** (126): alles aus dem Dorf reist doppelt so schnell (Pferdeknecht 2,5×): Wege, Quest-Reisen, Heimwege, Anwerbung, Gildenaufträge (nur Hin- und Rückweg), Karren, Handelszüge, Hilfstruppen, Belagerungsmarsch. Reiter in Feldschlachten +4 je Dorf mit Stall (+6 mit Pferdeknecht), höchstens +12; bei Belagerungen nichts. Auf der Karte reitet die Figur.
- **Alle Orte bereisbar** (138), auch Questorte; Ortsbild je Landschaft (`ort_bild`).
- **Rastrecht** (139): zwischen zwei Orten des eigenen Reichs −20 % Reisezeit.

## Reiche, Einladungen, Lehen
- **Eigenes Reich** (117/118/120): Orte einladen (Dörfer, Kloster, Questorte, Spielerdörfer über ihren Dorfmeister); Abwägung ab 25 Punkten; Wellige Gesellen ist mit Moosherz befreundet; Kurzname auf der Karte.
- **Überzeugungsarbeit** (132–134): Geschenke in jedem Rohstoff (einmal am Tag, +4/+5, gebraucht +3), Missionen mit Rückkehrzeit: Bauhilfe, Handwerker, Heiler, Wache, Fest, Streit schlichten (vor Ort). Gespräch vor Ort +4, Aufträge im Ort +8; Überzeugung zählt höchstens 40.
- **Treue** (135): zu einem befreundeten Reich nur −15 (sonst −35).
- **Lehen** (136/137): auch verlassene Spielerdörfer (kein Spieler, kein Dorfmeister); „Neutral“ zählt als „nicht feind“; Bedingungen nennen Zahlen.
- **Lehen in der Ferne** (144): Lehenseid bis etwa 100 Min. Fußweg (vorher 42). Nachbarn bis 42 Min.: Schultheiß +1. Ab etwa 66 Min.: Schultheiß −1. Ab 42 Min. braucht es mehr Stärke (×1,3 bis ×1,7), die Gemeinde stimmt seltener zu (bis −20 %), und ferne Lehen und Eroberungen werden schneller unruhig (bis +0,2 Unruhe pro Stunde).
- **Freie Orte und Reiche** (144): Freie Dörfer zählen „Was ein Reich bietet“ (+1, +2 je Siedlung im Reich, höchstens +9). Bedächtige Dörfer −4, zerstrittene −3.
- **Reichsvorteile** (139): tägliche Abgaben der KI-Reichsorte ohne Lehnsherrn an den Gründer (Stein 4, Holz 5, Waren 2 oder Nahrung 6 je nach Spezialität, nach Wohlstand); Handel im Reich eher angenommen, bis 6 Std. Weg, keine Wartezeit nach Ablehnung; Beziehungen zu Reichsorten erholen sich täglich bis „Freundlich“; Gäste aus dem Reich +10.
- **Einflussstufen** (150), für jedes Reich: Punkte aus den Orten (Großstadt 6, Stadt 4, Burg 3, Dorf/Kloster 2, besonderer Ort 1, Spielerdorf +1). Bund unter 12, Herrschaft ab 12, Fürstentum ab 20, Königreich ab 32 (Stand 14.12.: Moosherz 39, Geselligen 18, Rabenfels 17, Salzbund/Ostmark 13, Nebelmoor 6). Je Stufe: Abgaben +25 %, Gewicht in Schlachten 2 Punkte („Gewicht des Reichs“), Beitritt +3. Auf- und Abstieg (`einfluss_tick`, alle 15 Min.) melden sich als Welt-Tat. Steigt ein Spielerreich auf, gibt es einen Hinweis, und verbündete KI-Höfe schicken Geschenke (2 Waren und 4 Nahrung je Stufe). Auf der Karte stehen größere Namen und der Rang darunter.
- **Abgaben** (150): Alle KI-Orte ohne Lehnsherrn zahlen, auch Burgen, Städte und besondere Orte (`reich_abgabe2`: besonderer Ort 1 Ware oder die halbe Spezialität, Burg 3 Stein und 2 Nahrung, Stadt ×1,5 plus 2 Waren, Großstadt ×2 plus 3 Waren).
- **Friedensbitte mit Tribut** (150): Ein KI-Reich, das im Krieg gegen ein Spielerreich hinten liegt, bittet um Frieden (stündlich 25 %, höchstens alle 48 Std., verfällt nach 24 Std.). Voraussetzung: Die Spielerseite ist nicht hoffnungslos unterlegen (Macht mindestens 60 % oder gleiche Stufe). Wer annimmt, gewinnt den Krieg mit Kriegsziel, die Feindschaft „Krieg“ endet, und es gibt +3 Ansehen. Der Tribut kommt täglich, solange Frieden herrscht: Holz 2+P/3, Stein 1+P/6, Waren 1+P/8, Nahrung 3+P/3 (P = Einflusspunkte des Zahlenden). Greift eine Seite die andere an (Schlacht oder Kriegserklärung), endet der Tribut. Bricht das Spielerreich den Frieden, kostet das −10 Ansehen. Tabelle `friedensbitten`.
- **Sitz** (150): Der Sitz der Welligen Gesellen ist Tannhöhe (v2).
- **Lehen gehören ins Reich** (154): Bekommt ein Ort einen neuen Lehnsherrn (Eroberung, Lehenseid, Kriegsziel), wechselt er in dessen Reich (`lehen_ins_reich`, Trigger auf `welt_orte.herr`), mit Welt-Tat und Hinweis. Traubenhang wurde nachgeholt.
- **Name** (155): Das Reich von Tommi heißt „Wellige Gesellen“ (vorher „Bund der welligen Geselligen“); alte Chronik-, Hinweis- und Schlachttexte wurden mit umbenannt.

## Politik stimmig (149)
- Maßgeblich ist die Reichsebene (`reich_beziehungen`). KI-Herrscher schließen Bündnisse und Feindschaften nur noch mit Reichen, zu denen es noch keine offizielle Beziehung gibt, nie ungefragt mit Spielerreichen, und das Ergebnis gilt offiziell. Kriege gegen Verbündete gibt es nicht. Intrigen treffen keine Spielerreiche und zerbrechen keine Bündnisse („Doch der Bund hält“). `krieg_beginnen` startet keinen Krieg zwischen Verbündeten oder mit Spielerreichen.
- Bereinigt: Fehde Eisgrund–Brandenstein (Rabenfels und Ostmark sind verbündet) beigelegt. Einseitiger „Bund“ des Nebelmoors mit Kalkgrube wird zum Handel. Abspaltungsfeindschaft Kalkgrube–Moosherz wird zum Bündnis. Bund Nebelmoor–Rabenfels gilt offiziell. Das Misstrauen des Salzbunds hat jetzt einen Grund (Handel mit der Ostmark).
- **Lage der Reiche** (Diplomatie → Reiche, `politische_lage()`): Kriege mit Seiten, Ziel und Stand; Lager; wer zwischen den Fronten steht; Rang, Tribut und Spannungen für das eigene Reich; wer mit wem und warum; wer regiert; Meldungen der letzten drei Wochen (Beitritte zusammengefasst).
- **Tagebuch statt Glocke**: Die Hinweise stehen im Tagebuch unter „Zu tun“ (Entscheidungen, zu lösen, Infos). Der Zähler am Tagebuch zählt sie mit. Die Farben passen zum hellen Grund.

## Begrenzter Krieg (152)
- In erklärten Kriegen mit Ziel (Ort erobern, Tribut, Ehre) greifen nur die beiden Kriegsführer an, und nur Orte des anderen. Verbündete ziehen nicht selbst los, sondern schicken Hilfstruppen in jede Schlacht ihrer Seite („Hilfstruppen aus …“, 2 je Verbündetem, höchstens 4). Ein Gegenangriff hat einen Grund: „X will Y als Faustpfand nehmen – wer Z will, soll dafür bezahlen.“
- Die Belagerung von Kalkgrube durch Rabenfels (Schlacht 46) wurde abgeblasen: „Rabenfels zögert“.

## Handlungsfäden und Lage je Rolle (153)
- **Rollen** (`politik_rolle`): Herrscher (hat ein Reich gegründet), Vorsteher (Dorfmeister oder Lehnsherr), Bürger. `politische_lage()` liefert je Rolle anderes:
  - Herrscher: Gründe aller Beziehungen, Spannungen und Annäherungen, Einschätzung der Herrscher, Berichte zu allem.
  - Vorsteher: Gründe und Berichte zum eigenen Reich.
  - Bürger: Bekanntmachungen (Krieg, Frieden, Bündnis, Reich, Aufstand) und Gerede (`geruecht`). Tribute nur als Gerücht.
  - Ränge ohne Zahlen (`einfluss_oeffentlich`), auch in `reiche_status` und beim Aufstieg.
- **Handlungsfäden** (`faden_vorlagen`, `politik_faeden`, `faden_wissen`, `faden_missionen`, `faden_effekte`, Takt `faeden_tick` alle 15 Min.). Sie entstehen aus der echten Lage: Krieg Spielerreich gegen KI-Reich, beide Seiten haben einen KI-Verbündeten.
  - „Das Silber der Krone“ (`faesser`):
    1. Schwere Fässer zwischen den Sitzen des Feinds und seines Verbündeten.
    2. Wendung: Es ist Silber des eigenen Verbündeten, der Kämmerer verrät die Krone. Entscheidung: warnen, erpressen oder den Verbündeten des Feinds abwerben (er verlässt den Krieg).
    3. Späte Wendung beim Erpressen (35 %): Der Kämmerer redet.
  - „Die Krone des Moorkönigs“ (`moor`, 12 Std. später, nur mit einem Moor-Reich, das mit der Gegenseite verbündet ist):
    1. Die Alte vom Moor bietet Verrat an ihrem Verbündeten an.
    2. Ein Pfad am Grab im eigenen Reich.
    3. Wendung: Sie wollte nur die Krone aus dem Grab. Ende: Feindschaft oder Bund mit dem Moor.
  - Herrscher bekommen „Geheimer Bericht“ mit Entscheidungen. Missionen dauern 1–4 Std. Die Aussicht wird nur in Worten gezeigt; intern Grundwert + 6 je Stufe der besten passenden Fertigkeit + 8 je gefundener Spur, 10–90 %. Wer nicht entscheidet, dem geschieht nach der Frist der Standard.
  - Vorsteher hören es „aus dem Amt“. Bürger schnappen es beim Üben in der Schenke auf (`faden_schenke`).
  - Wer davon gehört hat, kann „der Sache nachgehen“ (1 Std.). Erfolg: Hinweis ins Tagebuch, +3 Waren, +2 Ansehen, Übung, und bessere Aussichten für den Herrscher.
  - Folgen wirken in Schlachten (`faden_effekte`, z. B. „Söldner laufen davon“, „Hinterhalt im Moor“), auf Bündnisse, Ruhm, Gunst des Königs und Ressourcen.
- **Oberfläche**: Diplomatie → Reiche beginnt mit der eigenen Sicht und den Geschichten (Entscheidungen und „Der Sache nachgehen“ direkt dort und im Tagebuch). Die Regeln der Reiche stehen aufklappbar. Am Handy ist die Statusleiste einzeilig, und die Fenster rutschen darunter.

## Beruf statt Klasse (151)
- Jeder Spieler wählt frei einen Dorfberuf aus allen Berufen (`eco_jobs`, 88 Stück). Das geht im Charakter-Editor, bei der ersten Erschaffung als Pflicht, und im Charakter-Reiter. Wechsel alle 7 Tage (`beruf_waehlen`, `profiles.beruf`/`beruf_seit`). Die Herkunft bleibt als Hintergrund und Startausrüstung.
- **Wirkung im Dorf**: Ein Spieler mit Beruf zählt in `eco_rates` wie ein Bewohner mit diesem Beruf: volle Kraft mit eigenem Arbeitsplatz (+15 % je Ausbaustufe), sonst halbe Kraft, ohne Werkstatt 0,8 (`spieler_berufe`). Im Dorfbild arbeitet und wohnt er dort (z. B. Emmi als Heilerin im Heilerhaus: Stimmung aus Berufen 5,7 → 8,7).
- **Üben im eigenen Beruf** (`beruf_uebungen`: die Übungen mit dem Beruf, sonst eine mit seiner Hauptfertigkeit): doppelte Erfahrung und doppelte Wirkung (Ertrag, Bau, Heilen, Stimmung). Im Üben-Reiter mit „×2 Beruf“ markiert.
- **Eigenschaften abgeschafft**: Würfe in Gesprächen (`talk_check`) und Quests (`q_mods`) = W20 + Fertigkeitsstufe (0–6) + 2, wenn die Fertigkeit zum Beruf gehört (`beruf_fert`, zwei je Beruf) + Ausrüstung/Begleiter/Wunde. Der alte Zusatz „Übung“ (+1 bis +3) ist darin aufgegangen. Quest-Bedingungen `attr`, Kampfboni und Erzähler-Kontext nutzen `fert_werte()` (2 + beste passende Stufe, höchstens 6).
- Umstellung ohne Verlust: Wer eine Eigenschaft über 2 hatte, bekam die passenden Fertigkeiten auf Stufe (Eigenschaft − 2, höchstens 4). Emmi ist Heilerin (Heilkunde, Spuren lesen); ihr erster Wechsel bleibt frei.

## Oberfläche
- **Statusleiste oben rechts**: Schlacht, Reise und Beschäftigung stehen untereinander, jeweils mit × ausblendbar (gemerkt im Browser). Im Tagebuch unter „Zu tun → Läuft gerade“ stehen sie mit „Öffnen“ und „Oben wieder anzeigen“. Beim breiten Quest-Brett rutscht die Leiste nach unten rechts.
- Kachel-Titel im Dorf brechen um statt abgeschnitten zu werden. „Vorräte“ heißt auch im Handel „Nahrung“.

## Lebendige Welt
- **KI-Dörfer** (131): Wesen (fleißig, stolz, bedächtig, träge, zerstritten), Vorhaben mit Baugerüst auf der Karte, Weiler bleiben klein, Armut, Alltag, Schutzsuche und Überlaufen (höchstens einmal in 5 Tagen). Details in `mossheart-welt-im-wandel.md`.
- **Balance-Messung** (142): `balance_messen(anlass)` speichert Zählerstände in `balance_messung`; Grundlinie 13.12.2026, Nachprüfung geplant 20.12.2026.

## Dorf und Oberfläche
- **Baustellen-Hilfe** (119): „Auf der Baustelle mitarbeiten“ (Üben) zählt je Stunde wie 3 Std. Dorfarbeit; „Mit anpacken“ führt seit 13.12. dorthin.
- **Baustellen-Hilfe laufend** (162): Die Mitarbeit wird alle 30 Minuten gutgeschrieben (`baustelle_tick()`, cron `mossheart-baustelle` alle 10 Min., `bau_gutschrift()`, Spalten `beschaeftigung.bau_verrechnet_h/bau_log`), beim Feierabend nur noch der Rest. Gesamtmenge unverändert (Tannhöhe: 28,5 × 1,15 = 32,8 Bauarbeit/Std. für Tommi). Wird ein Bau während der Schicht fertig, geht die weitere Arbeit in den nächsten Bau; der Abschluss nennt, was fertig wurde. „Gerade im Bau“ zeigt „Mit aktueller Arbeitslast fertig heute gegen … Uhr“ (`bau_eta()`: Dorf-Bautempo + alle Mithelfenden bis zu ihrem Feierabend), wer mithilft und „ohne weitere Hilfe erst …“. Beispiel 14.12.: Holzfällerhütte Stufe 4 mit Tommi gegen 20:00 statt morgen 08:28.
- **Mehr Platz im Dorf** (164): Die Dorfwelt ist links und rechts je 240 Pixel breiter (1440 statt 960, `RAND`/`WX0`/`WX1`/`WW` in `core.js`; Ebenen zeichnen x = −240 … 1199, Dorf-Koordinaten bleiben gleich). Gelände, Stufen, Wälder, Berge, Felswände, Meer und Seen laufen in allen sechs Gegenden und vier Jahreszeiten weiter; West- und Ostweg führen ins Umland, Wanderer kommen von dort. Der große Vordergrund (Tanne, Felsen) sitzt am neuen Rand. Herauszoomen bis zur ganzen Breite (Mausrad/zwei Finger, im Dorf-Menü „Mit Umland“); am Handy bis Welt + Vorstadt + etwas Himmel. Neue Bauplätze (`eco_plots` 48–80): Umland neben dem Dorf 73–80 (Lage je Gegend aus dem Gelände, `makeSidePlots`), je Vorstadtreihe zwei links und zwei rechts (48–63, 69–72) und eine fünfte Vorstadtreihe 64–68 (Vorstadt-Boden 380 statt 300 hoch). Bauplätze: Dorf 23 → 27, Marktflecken 29 → 41, Stadt 37 → 53, Großstadt 47 → 80. Die Kosten der Gebäude und das Lager bremsen weiter; Bewohner kommen über die zusätzlichen Wohnhäuser.
- **Held hebt sich ab** (Client 16.12., `hero.js`): Die Figur samt Ausrüstung bekommt eine dunkle Pixel-Kontur rundherum (vor Fels, Stamm und Gras weicher) und ein Streiflicht auf der Lichtseite und oben; dahinter ein weicher dunkler Hof (`.herowrap::before`), dazu ein knapper Schatten und etwas mehr Kontrast (`.hero.held`, im Sparmodus aus). Seit dem Mittag sitzt die Figur auf einem eigenen kleinen Hügel (`huegel()` in `heroSprite`, Schnee/Gras/Erde je Jahreszeit, dunkle Kante und heller Grat oben, nach unten dunkler), Fels und Gras am linken Bildrand folgen der Hügelkante statt senkrecht abgeschnitten zu sein. Im Dorf wird die große Fassung gezeichnet (`heroSprite(…, gross = true)`, 900 × 690 statt 480 × 270: `HERO_OXL` 360 links, 60 rechts, `HERO_UNTEN` 420 unten): Der Hügel läuft mit derselben Formel nahtlos weiter, wird nach außen flach und nach unten zur Vorderfläche, und reicht so bei jeder Zoomstufe, Auflösung und jedem Gerät sicher bis zum unteren Bildrand (rechnerisch: unten mindestens 420 × Heldenmaßstab, sichtbar höchstens 380 × Weltmaßstab bzw. die Bildschirmhöhe). Kein Ausblenden mehr. Der Charakter-Editor nutzt weiter die kleine Fassung. Form seit 16.12. nachmittags: keine spitze Kuppe mehr, sondern eine runde Kuppe am Hang. Links läuft sie als breiter Hang ins Umland, rechts fällt sie sanft zum Dorf ab, beide Seiten erst weit draußen unter den Bildrand. Die Schattierung kommt aus der echten Hangneigung.
- **Wolkenschatten** (Client 16.12., `drawAnim` in `scene.js`): Bei bewölktem Wetter und Regen wanderten sechs harte, gleichmäßig dunkle Ellipsen durchs Dorf und sahen wie runde Schatten aus. Jetzt sind es vier weiche, ausgefranste Flecken (`wolkenFleck()`: Rauschen, drei Deckungsstufen, höchstens 11 % dunkler, vierfach vergrößert im Pixel-Stil), weiter verteilt.
- **Berge ohne Streifen** (Client 16.12., `mountain()` in `core.js`): Auf der linken Bergflanke liefen die Koordinaten des Felsmusters fast parallel, daher lange Streifen (besonders herausgezoomt sichtbar). Jetzt sind beide Flanken gleich gebaut, links mit eigenem Versatz (weich über 420 Pixel), überall Fels statt Streifen.
- **Gilde** (119): bis 5 Leute je Auftrag; Gildenbrett zeigt Dauer mit Pferde-Tempo (141).
- **Gäste** (122): Aushang für gesuchte Berufe (10 Waren, 3 Tage), Chance mit Gründen.
- **Familien** (159): Jedes belegte Bett ist ein Haushalt: Neben den ansprechbaren Bewohnern leben dort ihre Familien (je Bett Dorf 2,6 Leute, Marktflecken 3,4, Stadt 4,5, Großstadt 6; `einwohner_gesamt`, `familie_je_bett`). Sie versorgen sich selbst, zählen aber für Einwohnerzahl, Karte und Kriegsstärke (0,3 Wehrfähige je Kopf wie in KI-Dörfern). Tannhöhe: 27 Bewohner → 70 Einwohner, Stärke 64,5 → 79,7.
- **Dorfzustand** (129): Essen nach Ertrag minus Verbrauch, Werkzeug nach Lagergröße; „Vorräte“ heißt „Nahrung“.
- **Dorf-Übersicht neu** (143): Kennzahlen in einer Zeile (Bewohner/Betten, Stimmung, Schutz, Stärke, Fokus); Tabelle „Rohstoffe am Tag“ nach Quellen (`dorf_bilanz()`: Gebäude & Berufe, Bewohner nebenbei, Essen & Heizen, Lehen, Reich, Unterm Strich) mit Hinweis auf volle Lager und Rationen; Baustelle und Plan in einem Kasten; Abschnitt „Lehen, Reich & Handel“. Siedlungsstufe, Zustand, Güter, Chronik und Ansicht anfangs zugeklappt. `lehen_abgabe(o)` rechnet die Abgaben (nebendoerfer_tick nutzt sie); `eco_nahrung_netto` entspricht jetzt der echten Tagesrechnung.
- **Klappbare Abschnitte** (143): Jede Überschrift in den Menüs (außer Quest-Brett) klappt ihren Abschnitt; auch alle anderen Aufklapper werden gemerkt. Zustand je Spieler in `profiles.ui.klapp` (`ui_zustand()`, `ui_klapp_setzen(jsonb)`), dazu Zwischenspeicher im Browser. `h3zu()` = Abschnitt anfangs zu; Klasse `no-klapp` oder Eltern mit „kopf“ im Klassennamen = nicht klappbar.
- **Lagerleiste**: in allen Dorf-Reitern gleich, mit Symbolen 🌲 Holz, 🪨 Stein, 🛠️ Waren, 🌾 Nahrung.
- **Berufe-Tooltips**, Profession bei Gästen, Handelsabkommen nicht doppelt anbieten.

## Lehen führen (165)
- **Lehen wachsen wieder**: KI-Lehen (ohne Spielerdorf) bauen wie freie Dörfer (`ki_doerfer_leben` läuft jetzt auch mit Lehnsherrn). Tempo × Führung des Statthalters (`lehen_fuehrung`: Spieler 1,0 · Bewohner 0,85–1,0 nach Vertrauen +7…+10 · ohne Statthalter nur der Dorfrat 0,6); ein guter Statthalter dämpft auch den Streit in zerstrittenen Dörfern.
- **Leitlinie** je Lehen (`welt_orte.leitlinie`, `lehen_ll_gewicht`): Ausgewogen · Wachstum (Häuser ×3) · Wohlstand (Brunnen/Scheune/Mühle/Markt/Kapelle ×2,5, Wohlstand +0,15 je 3 Std. bis 75, Unruhe −0,1/Std.) · Wehr (Palisade und neu Wachtürme ×4, `tuerme` bis 2) · Abgaben eintreiben (+25 % Abgaben, Bau ×0,7, Unruhe +0,15/Std.) · Spezialität (×3,5).
- **Anliegen** (`lehen_anliegen`, `lehen_anliegen_neu/auto/aufloesen/antwort/tick`; Takt stündlich aus `nebendoerfer_tick`): frühestens 48 Std. nach dem letzten, dann 1/12 je Stunde (im Schnitt etwa 60 Std.), das erste mit 25 % je Stunde. Sieben Arten: Missernte, Fremde im Wald, Flüchtlinge, Kaufmann, Statthalter bittet um Material (ein Lehen); Weidestreit, Wegebau, gemeinsames Fest (mehrere). Antworten wirken auf Wohlstand, Unruhe, Häuser, Bau, Abgabenpause (`abgaben_pause`, 72 Std.) und kosten oder bringen Rohstoffe (12–40, Fest 15+10 je Lehen Nahrung und 3+3 je Lehen Waren). Ohne Antwort entscheidet nach 24 Std. der Statthalter: nur kostenlose Antworten, passend zur Leitlinie, sonst die vorsichtige; Hinweis „Entschieden: …“.
- **Reiter „Lehen“ im Dorf-Tab** (nur für Lehnsherren, `lehen_uebersicht`, `lehen_leitlinie_setzen`): offene Anliegen mit Antworten und Frist, je Lehen ein Ortsbild (`game/lehenbild.js`: Häuser in Schrägsicht nach Zahl und Dachstil, Palisade/Mauer, Wachtürme, Kapelle, Mühle, Markt, Weinberg/Steinbruch/Felder/Wasser, Baustelle nach Fortschritt, Leute, bei Unruhe Fackeln; alle Jahreszeiten), Häuser, Leute, Wohlstand, Unruhe, Statthalter und Führung, laufender Bau, Abgaben am Tag, was zuletzt geschah; Leitlinie, Statthalter, Haltung und Abgaben direkt einstellbar. Tagebuch-Knöpfe für Anliegen. Stand 17.12.: Kalkgrube 35,8 Holz + 43 Nahrung am Tag, Traubenhang 19,4 + 23,5.

## Fehden sichtbar, Tagebuch ohne Doppelungen (166)
- **Fehden** (Kämpfe zwischen zwei Orten, 2–5 Tage, ohne Eroberung; auf der Karte rote Linie mit Schwertern): Bricht eine aus, bekommt jeder Betroffene einen Hinweis (`fehde_melden`, `fehde_bezug`: eigener Ort, eigenes Lehen, Ort des eigenen Reichs, Ort eines verbündeten Reichs). Diplomatie → Reiche → Lage zeigt laufende Fehden (`fehden_aktiv`), die eigene markiert. Nachgemeldet: Moosherz gegen Brandenstein (bis 20.12.) an 7 Spieler.
- **Tagebuch**: Offene Hinweise stehen nur unter „Zu tun“; „Du“ ist das Archiv erledigter Hinweise und zählt nicht mehr mit. Gildenaufträge stehen nur unter „Gilde“ (`hinweis_neu` legt „Gildenauftrag erfüllt“ gleich erledigt an; 49 alte wurden erledigt). Weltgeschehen lässt eigene Taten weg, zu denen es schon einen Hinweis gab. Prüfung: 0 Meldungen doppelt in zwei Reitern.
- **Fehde und Frieden** (168): Wer in einer Fehde gegen einen Ort kämpft, mit dessen Reich sein Reich Frieden mit Tribut hat, bricht diesen Frieden (`frieden_brechen` in `welt_kampf_ende`: Tribut endet, −10 Ansehen, wie bei Angriff oder Kriegserklärung). Vorher fragt das Spiel nach (`fehde_friede_pruefen`, „Den Frieden mit … brechen?“ mit „Trotzdem kämpfen“ / „Lieber raushalten“). Sich herauszuhalten kostet nichts.

## Das Reich zusammentrommeln (167)
- Wer ein Reich führt, kann bei jedem Kampf, an dem ein Ort seines Reichs beteiligt ist, auch ohne selbst mitzukämpfen, im Schlachtfenster Brieftauben an die Orte des Reichs schicken (`reich_aufgebot_info`, `reich_aufgebot_rufen`; Schieber: wie viele Orte, die nächsten zuerst; später weitere Tauben möglich). Spielerdörfer werden nicht angefordert, ihre Spieler bekommen den Aufruf „Das Reich ruft zu den Waffen“.
- Ablauf (`reich_aufgebot`, Takt `reich_aufgebot_tick` alle 5 Min., cron `mossheart-aufgebot`): Taube fliegt vom Sitz (5 Min. + 30 % des Fußwegs; auf der Karte als Vogel im Bogen, `welt_unterwegs.tauben`), der Ort berät je nach Wesen (fleißig 10–40 Min., bedächtig 60–150), dann entscheidet er. Bereitschaft (`aufgebot_bereit`): Lehen 0,9, kleine Orte 0,6, Dörfer 0,55 + Beziehung + Wohlstand − Unruhe, ± Wesen. Absagen haben Gründe (Rat dagegen, Ernte, selbst bedroht, käme zu spät, schon genug unterwegs).
- Stärke: Anteil der eigenen Stärke (`aufgebot_anteil`: Lehen 18 %, Dörfer/Kloster 12 %, Burgen/Städte 8 %, kleine Orte 1–2 Leute) × Dringlichkeit √(Gegner/eigene Stärke), 0,8–2,0, × 0,6–1,2. Das ganze Aufgebot bringt höchstens die Hälfte der Gegnerstärke. Zusagen marschieren sichtbar über die Karte und zählen, wenn sie vor dem Kampf ankommen.
- Gegenseite in einem KI-Reich ruft beim ersten Ruf bis zu 4 eigene Orte (Bereitschaft × 0,7, höchstens 35 % unserer Stärke). Wenn alle geantwortet haben: Hinweis „Das Reich hat geantwortet“.
- Probe (Rückroll-Test): Banden gegen Rotklamm 20,7 : 30,5 → 9 von 19 Orten schicken 12 Leute, 30,5 → 41,3, Siegchance 71 → 81 %. Ostmark 240 gegen Kalkgrube 30 → 13 von 18 Orten schicken 28 Leute, Chance 15 → 21 %, die Ostmark bekommt 3 Leute dazu.

## Logbuch, Echo-Quest, Brett mit 5 Plätzen (169)
- **Verborgenes Logbuch** `spieler_logbuch` (für Spieler unlesbar: RLS ohne Policy, Rechte entzogen). `logbuch_sammeln()` (cron `mossheart-logbuch` alle 20 Min., rückwirkend gefüllt: 367 Einträge, Tommi 311) liest Chronik, fertige Aufträge samt Beteiligten, bedeutsame Erinnerungen der Figuren, Lebensretter, Welt-Taten, Dorf-Taten, Schlachten, Lehens-Entscheidungen, Beruf, Hochzeiten und Zeitvertreib (Schwellen 3/10/25/50). Bereiche: menschen, orte, tiere (Wortliste `lb_tier`), politik, kampf, handel, selbst, zeitvertreib; Wertung −2…+2, Gewicht 1–5.
- **Echo-Quest einmal pro Woche** (`logbuch_echo`): ab 5 Einträgen mit Gewicht ≥ 2, an einem Tag Mo–Do je Spieler. `echo_waehlen` nimmt einen 2–90 Tage alten, ungenutzten Eintrag (Gewicht, Wertung, jüngere bevorzugt, Abwechslung bei Bereich, Figur, Ort und Tier). Die KI schreibt sie über den bestehenden Nachschub (`quest_nachschub_context` → `echo_ki_kontext` mit Aufhänger aus `echo_thema` und verborgener Vorgeschichte, `quest_nachschub_install` → `echo_ki_install` als Brett-Auftrag Mittel). Der Client stößt das still an (`quest_board.nachladen` → `brettNachladen()`), ohne Hinweis bei den Geschichten. Scheitert die KI oder hängt sie über 15 Min., kommt eine Vorlage (`quests/echo.py`: e_menschen_gut, e_menschen_schlecht, e_tier, e_ort) mit Namen, Ort und Tier aus dem Logbuch.
- **Quest-Brett**: höchstens 5 Aushänge (laufende zählen mit), bunt gemischt (Ziel 2 leicht, 2 mittel, 1 schwer; Vorlagen nur mit `q_welt_ok`). Ist Platz frei, kommt alle 3–5 Std. ein neuer (`quest_brett_stand.naechste_at`); Reihenfolge Echo → Folgeauftrag → Zufall. Beim ersten Öffnen wird bis 5 aufgefüllt. Wegen der Tabellenregel für Aushang-Namen höchstens 5 neue je Tag (einfach, einfach2, mittel, mittel2, schwer).

- **Brett-Optik** (Client 17.12. abends): Erledigte Aufträge (auch das erledigte eigene Abenteuer) werden nicht mehr gezeigt. Die Zettel hängen an einem dunklen Holzbrett (`.brett-holz`: Bretterfugen, Maserung, Rahmen, Nägel in den Ecken), mit Eisennägeln statt roter Stecknadeln, leicht versetzt und schief, in leicht verschiedenen Papiertönen.

- **Aufgeräumtes Brett** (Client 20.12.): Der Quest-Reiter ist ein einziges Holzbrett. Mittig oben die Hauptquest (Chronik), darunter links und rechts höchstens 4 Zettel nach Wichtigkeit (`brettWert`: laufend > Entscheidung/Krise > Brieftaube/Schlacht > Folgeauftrag > Weltquest > Auftrag > Geschichte > Bitte > eigenes Abenteuer > Streifzug). Alles Weitere liegt eingeklappt hinter „Weitere Zettel ansehen (n)“ (`brettOrdnen`).

## Balance nach einer Woche (170, 20.12.2026)
Messung „Nach einer Woche 20.12.2026“ gegen die Grundlinie vom 13.12.: KI-Dörfer 178 → 186 Häuser (+4,5 %), Einwohner 1094 → 1149, Mauern 4 → 8, Wohlstand 56,5 → 58,8; Lehen 1 → 3; Feste 13 → 43, Krisen 11 → 19, Seuchen 8; Beitritte 5 → 21 (Wellige Gesellen 7 → 24 Orte, freie Orte 22 → 9); Gemini 4 Anfragen ohne Probleme; erste Echo-Quest („Der Stein des Anstoßes“) von der KI geschrieben.
- **Beitritte bremsen**: Hat das Reich schon 10 oder mehr Orte, zögert ein überzeugter Rat in der Hälfte der Fälle (`reich_einladung_tick`, Ergebnis `zu_gross`, Hinweis „… zögert“, nach 2 Tagen erneut fragen).
- **Weniger Feste**: Zufallsfest in `welt_tick` 0,004 → 0,002 je Stunde; fertige Vorhaben in `ki_doerfer_leben` zeigen nur noch zur Hälfte ein Fest, sonst „bau“.
- **Notversorgung** `dorf_notversorgung()` (stündlich aus `schlachten_pruefen`): Spielerdörfer mit einem Gut unter 10 bekommen 1 je Stunde dazu (höchstens bis etwa 10, also bis 24 am Tag).
- **Fehler behoben**: `schlachten_pruefen` „o.id ist mehrdeutig“ bei Feldschlachten (Alias `wo`).

## Fähre nur im Winter, späte Gebäude im Bauplan (171, 20.12.2026)
- **Spiegelsee**: Die Fähre Seewinkel–Rußgrund gibt es außerhalb des Winters nicht mehr (`welt_wege.nur_winter`; `wege_berechnen` und `welt_karte` lassen sie dann weg). Im Winter bleibt der Weg übers Eis wie bisher. Die Reichsstraße durch beide Orte (24 Min.) bleibt die Verbindung.
- **Bauplan Phase 5** (`eco_bauplan` 61–64): Viehstall, Zimmerei, Pferdestall, Belagerungswerkstatt. Bisher hatte sie kein Dorf, weil sie nur auf Vorschlag entstanden.
- Tannhöhes hohe Einnahmen (Tribut + 3 Lehen) bleiben auf Wunsch unverändert; bei der Prüfung am 27.12. wieder anschauen, ebenso die Seuchen (8 in der Woche bis 20.12.).

## Neue Gegenden, Städte zum Einziehen, Funkenkap (172, 20.12.2026)
- **10 neue Gegenden** (Client `lands.js`, `backdrops.js`, `world.js`; je Gelände mit 23 Bauplätzen, Ferne, Waldsaum, Vordergrund, alle Jahreszeiten): Moor, Dünenküste (`kueste`), Flussaue (`aue`), Weinhang, Kalkbruch (`kalk`), Birkenhain (`birken`), Alm, Stadt am Fluss (`flussstadt`: Fluss, Stadtmauer, Türme, Dom, Steinbrücke), Hafenstadt (`hafen`: Molen, Schiffe, Leuchtturm), Stadt am See (`seestadt`: vier Bau-Ebenen übereinander, türkiser See, steile grüne Hänge, Terrassenfestung auf einer Landzunge mit Rauch aus den Essen, bunte Dächer).
- **Zuordnung** (`welt_orte.landschaft`): alle 20 KI-Dörfer und alle Städte haben jetzt eine passende Gegend (vorher bekam jeder Einzug „Hochtal“). `villages.gegend` speichert die neue Gegend (die alte Spalte `landschaft` hat eine feste Liste und bekommt die nächstähnliche alte Gegend), `get_my_village` liefert `coalesce(gegend, landschaft)`.
- **Einziehen in Städte und Großstädte** (`dorf_einziehen`, `dorf_einzug_info`): `dorf_anlegen` legt für Städte gleich 11 Grundgebäude an (Langhaus, 2 Wohnhäuser, Schmiede, Lagerhaus, Scheune, Wachturm, Gasthaus, Feld, Markt, Holzfäller), Siedlungsstufe Stadt (2) bzw. Großstadt (3), Stadtrecht König im Reich Moosherz, sonst frei; 4 statt 2 benannte Bewohner, bis 14 Namenlose. Probe Funkenkap: 18 Bewohner, Stufe 2.
- **Funkenkap** (`welt_orte` 'funkenkap', Stadt, frei, x 2486 y 1416, Gegend `seestadt`): Schmiedestadt am Nordufer des Spiegelsees, Landwege nach Seewinkel (13 Min.) und zur Versunkenen Kapelle; von Tannhöhe 47 Min. Auf der Karte neue Erhebung „Funkenhöhen“ hinter dem Nordufer (`GEBIRGE` in `welt_daten.js`).
- **Zugewachsene Bauplätze** (`zeichneHindernisse` in `scene.js`): Alle Bauplätze bis zur Großstadt gibt es in jedem Dorf von Anfang an. Noch gesperrte (Vorstadt-Reihen und Umland, `ab` > Siedlungsstufe) sind mit Tannen, Büschen und Felsen zugewachsen; mit der nächsten Stufe sind sie gerodet. Man sieht immer die nächste, noch zugewachsene Vorstadtreihe (`unterH`).

- **Bauebenen zurückgenommen** (Client 20.12., 12:40): Die verwinkelten Stufen (`zz()`) gefielen Thomas nicht; `lands.js` ist wieder auf dem ruhigen Stil der alten Dörfer (Stand Migration 172). Geblieben sind die Korrekturen im Hintergrund: keine harten senkrechten Abbrüche (Weinhang-Hügel, Landzunge der Hafenstadt, Kalkwände, Hänge am See), gedämpfte Kalkfelsen, keine Terrassenfestung hinter der Stadt am See.

## Migration 173: König der Welligen Geselligen, Funkenkap im Reich
- **Funkenkap** (Dorf 189, Stadtstufe 2) gehört dem Bund der welligen Geselligen (`r_f2c706b2`). Tommi ist Herr des Ortes und Dorfmeister dort. Ein Statthalter ist noch nicht gewählt (Lehen-Reiter).
- **Umziehen** nimmt einem Reichsgründer das Dorfmeister-Amt am alten Ort nicht mehr weg (Patch an `dorf_einziehen`: `reich_meins_gegruendet(uid)` gleich Reich des alten Dorfes).
- Wohnort von Tommi bleibt Tannhöhe (`profiles.dorf_id` = 2). Er hat Ämter in Tannhöhe (2) und Funkenkap (189).
- Vier Orte in seiner Herrschaft: Kalkgrube, Lauterquell, Traubenhang, Funkenkap. Bündnis Kalkgrube–Moosherz bleibt bestehen.
- Rückroll-Test per Transaktion bestanden (Funkenkap danach wieder frei ohne Dorf). Balance für Funkenkap noch nicht gemessen.
- Quelle: `tools/m173.py`, `migrations/173_koenig_reich_funkenkap.sql`.

## Überwachung
- **KI** (141): `ki_protokoll` (Limit, Gesprächsfehler, gescheiterte eigene Geschichten), `ki_status()`, Hinweis an Tommi bei Sperre oder 3+ Fehlern in 24 Std. (höchstens alle 12 Std.).
- **Abläufe**: Fehler in `tick_fehler`.

## 23./24.12.2026 – Palisade, Grafik-Fixes, Plätze umstellen, Handel (174–176)
- **Dorf-Anordnung** (174): „Plätze umstellen“ speichert serverseitig (`dorf_layout_speichern`); Palisade/Mauer auf Sonderplatz 90 am Dorfrand.
- **Grafik:** Vordergrund-Bäume als eigene Ebene vor der Mauer (world.js v=19); Mauer zieht um alle Bauplätze (umfassung.js v=17).
- **Bauliste** war verschwunden (undefinierte Variable in `renderBauen`) → behoben.
- **Plätze umstellen** (175): Speichern scheiterte an Platz 90 → behoben; Ausbauten, Wohnplätze, Aufträge und Extras ziehen mit; zwei Gebäude lassen sich tauschen.
- **Handelsabkommen** (176): scheiterte mit „duplicate key … welt_beziehungen“, wenn aus der Story schon eine Handelsbeziehung bestand (z. B. Furtenau) → `handel_aktiviert` verwendet sie weiter. Rückroll-Test bestanden.

## 27.12.2026 – Horde-Kampf (nur Client, horde.js v=29, app.js v=156)
- Rote Angriffskreise erscheinen/bleiben nur, solange ein Gegner innerhalb von 150 px ist (`GEFAHR_NAH`).
- Magnetstein ab Stufe 8: alle 60 s fliegt alle Erfahrung der Karte zur Figur (`MAGNET_SOG_AB`).
- Aufstieg: 3 Karten (mit Glück 4), mind. 1 neues Item und 1 Upgrade; höchstens 15 Items (`MAX_ITEMS`), auch aus Truhen.
- **Veralteter Hinweis „Zur Schlacht“** (27.12.): Hinweise auf beendete Schlachten zeigen jetzt „Dieser Kampf ist vorbei.“ und verschwinden (app.js v=157). Die Hinweise selbst entstehen weiterhin auf dem Server; das bleibt zu prüfen.

## 28.12.2026 – Statthalter nimmt Leute auf (Migration 177, nur Datenbank)
- `lehen_statthalter_zuzug()` läuft stündlich (Cron `mossheart-statthalter`, Minute 23).
- Nur Lehen mit Statthalter (Spieler oder NPC), nicht Tannhöhe (Heimatdorf des Herrn).
- Zieht höchstens eine Person pro Ort und Lauf nach, mit mindestens 12 Std. Abstand (`village_eco.zuzug_at`).
- Bedingungen: unter der Mindestzahl der Stadtstufe (Stufe 2 = 24, Stufe 1 = 12), freier Wohnraum, kein Hunger, Stimmung ≥ 45.
- Rollback-Test mit Funkenkap: 18 → 19 Bewohner (Test zurückgerollt). Erwartung im Spiel: etwa 6 Zuzüge für Funkenkap, also rund 3 Tage.
- Offen: Mängel über Handelsabkommen automatisch ausgleichen (bestehende Handelsabkommen laufen schon automatisch; neue Abkommen müssen Spieler anstoßen).

## 28.12. – Migration 178: Hinweis-Fix und NPC-Handel
- Ursache „Das Reich hat geantwortet“ (immer wieder neu, auch bei beendeten Schlachten): Die Duplikat-Prüfung in `reich_aufgebot_tick` verglich jsonb auf Gleichheit, der Hinweis hatte aber zusätzlich den Schlüssel `schlacht`. Dadurch entstand alle 5 Min. ein neuer Hinweis (Schlacht 60: 13 Stück). Jetzt Prüfung mit `@>`, beendete Schlachten werden übersprungen, offene Altlasten werden erledigt (nur Markierung, nichts gelöscht).
- NPC-Handel (`npc_handel_tick`, Cron `mossheart-npc-handel`, stündlich bei Minute 37): Nur Dörfer ohne Spielerherr und ohne Spielerdorf. Abkommen entsteht nur, wenn A bietet, was B braucht, und umgekehrt, Reise ≤ 240 Min., kein Krieg, keine Rivalität/Furcht, Dorf-Limit (`handel_max`) nicht erreicht. Höchstens ein Abkommen pro Lauf, mit 1/3 Wahrscheinlichkeit. Abkommen: Status `aktiv`, `von` leer, Grund „NPC-Handel“, danach `handel_aktiviert`.
- Rollback-Test: Hinweise stabil (13 → 13), Altlasten offen 1 → 0. NPC-Handel in 40 Läufen 0 Abkommen, weil es derzeit nur drei NPC-Dörfer gibt (Lerchenfeld 190, Seewinkel 3, Rebhügel 183) und keines der drei Paare die Bedarfsbedingung erfüllt. Die Regel greift, sobald sich die Vorräte so verschieben, dass ein passendes Paar entsteht.
- Offen: Statt nur Dörfer auch die 54 Händler-Orte (ohne Dorf) einbeziehen; braucht eigene Obergrenze statt `handel_max`.

## 28.12. – Migration 179: NPC-Handel zwischen allen NPC-Orten
- Grund: Migration 178 fand nur drei NPC-Dörfer mit Dorf-Limit, deshalb 0 Abkommen. Jetzt zählen alle herrenlosen Orte (Dörfer, Städte, Burgen, Klöster, Großstädte) ohne Spielerdorf.
- Obergrenze pro Ort: Dorf-Limit (`handel_max`), für Orte ohne Dorf 2 Abkommen.
- Passung wie gehabt: A bietet, was B braucht, und umgekehrt. Sperren: Krieg, Rivalität, Furcht, Reise über 240 Min.
- Rollback-Test (200 Läufe): 18 neue Abkommen, 0 Orte über der Obergrenze, 0 doppelte Paare. Zurückgerollt, danach live angewendet.

## 28.12. – Migration 180: Suchpfad festgelegt (Sicherheit)
- Der Supabase-Sicherheitsberater meldete 77 Funktionen ohne festen Suchpfad. Jetzt bekommen alle Funktionen im Schema public `search_path = public`, das ist der Pfad, den sie schon nutzen.
- Ergebnis: 0 Funktionen ohne Suchpfad, 20 Cron-Jobs unverändert, 66 Orte unverändert.
- Offen: 268 Funktionen für Gäste und 395 für angemeldete Nutzer sind direkt aufrufbar. Erst nach Prüfung, welche der Client wirklich per RPC braucht. Außerdem muss Thomas den Leaked-Password-Schutz im Dashboard einschalten.

## 28.12. – Migration 181: Bevölkerungszähler pro Dorf (Schritt 1 von 4)
- Ziel: Dörfer sollen auf Hunderte oder Tausende Bewohner kommen können, ohne eine Datenbankzeile pro Person. Benannte NPCs bleiben Zeilen in `npcs`, unbenannte Bewohner werden als Masse in `dorf_bevoelkerung.masse` gezählt.
- Schritt 1 (diese Migration): Tabelle angelegt, für alle Dörfer mit Masse 0, `einwohner_gesamt` rechnet Zeilen + Masse + Familien. Verhalten unverändert (Tannhöhe 129 Einwohner, im Rückroll-Test mit Masse 100 → 246).
- Schritt 2: Zuzug und Geburten (`npc_neu_namenlos`, `eco_zuzug`) erhöhen die Masse statt neue Zeilen anzulegen. Abgänge (Hunger, Tod) senken die Masse.
- Schritt 3: Kampfkraft (`dorf_staerke`) und Aufgebot (`aufgebot_anteil`) nutzen Zeilen + Masse.
- Schritt 4: Anzeige „Bewohner“ (heute 38 = nur Zeilen) auf die Gesamtzahl umstellen. Balance mit Zahlen prüfen.

## 28.12. – Migration 182: Bevölkerungswachstum über den Zähler (Schritt 2 von 4)
- `eco_rates`: unbenannte Bewohner (Masse) zählen als Bewohner. Pro Kopf: Essen 0,3/h, Nahrung +0,08/h, Holz +0,02/h, Waren −0,006/h. Verbrauch, Wohnraum und Stimmung folgen automatisch.
- `eco_zuzug`: unbenannter Zuzug erhöht die Masse statt eine Zeile anzulegen. Rückgabe 0 (kein Name).
- `eco_tick`: Wegzug wegen Hunger senkt die Masse um 1, wenn keine benannte Person betroffen ist.
- Rollback-Test: Tannhöhe 38 Bewohner / 11,4 Essen (Masse 0) → 138 Bewohner / 41,4 Essen (Masse 100). Fünf Zuzüge erhöhen die Masse auf 5.
- Balance-Hinweis: Eine Masse-Person verbraucht 0,3 Essen/h, erzeugt aber nur 0,08 Nahrung/h. Große Masse ohne Nahrungsgebäude führt zu Hunger. Das ist gewollt als Obergrenze, muss aber in Schritt 3 gegen die Jobs der benannten Bewohner abgewogen werden.
- Wohnraum begrenzt die Gesamtzahl weiterhin (Tannhöhe 45 Betten). Für Tausende braucht es mehr Wohnraum (Häuser), das ist ein eigener Schritt.
- Noch offen: Kampfkraft (`dorf_staerke`) und Aufgebot zählen weiter nur Zeilen (Schritt 3). Die Anzeige ist durch Schritt 2 bereits die Gesamtzahl.

- 2026-12-29: Migration 183 (durchreise_bedarf): Durchreisende schließen namenlose freie Leute nicht mehr aus; Berufe, die das Dorf braucht (Gebäude da, Beruf frei), kommen in der Liste zuerst. Zaun: Steinhang ohne Zaun, Tor-/Innenmauer-Torhaus (Frontend, scene/umfassung v23).
- 2026-12-29: Migration 184 (brieftaube): Aushang von unterwegs per Taube (Ankunft nach Entfernung zum Dorf, Cron mossheart-taube alle 5 Min.). Quests starten nur im eigenen Dorf; eine Quest gleichzeitig gilt weiter. Noch offen: Einladen und Dorfentscheidungen per Taube.
- 2026-12-29: Migration 185 (brieftaube_dorf): Einladen, Aufnahme neuer Familien und Ereignis-Entscheidungen des Dorfmeisters per Taube. Ergebnis kommt als Hinweis. Quest-Start nur im Dorf (Laufwege gibt es nicht).
- 2026-12-29: Migration 186 (gaeste_nur_moegliche): Gästeliste zeigt nur einladbare Leute (nicht namenlos, nicht reserviert) mit Aussicht mindestens 50 %. Durchreise-Liste dadurch wieder ohne namenlose Leute.

## 29.12.2026 – Weltkarte
- Taubenflüge und eigene Karren ohne Zielschild, fremde Handelskarawanen unsichtbar (nur Client).

## 30.12.2026 – Stadtbild 2.0 (Client) und Migration 187
- **Befestigung** (`game/umfassung.js` neu): Steinmauer = innerer Ring um Bauplätze 1–23, Palisade = äußerer Ring um Kern und freigeschaltete Vorstadt (24–47, 64–68). Höfe/Felder (48–63, 69–80) liegen davor. Ein Torhaus je Wegkreuzung, Wassertor am Bach, Türme, Licht je Tageszeit, Schnee. Keine von Hand eingemessenen Punkte mehr, gilt für alle 16 Gegenden.
- **Vorstadt** (`game/unten_wege.js`, `filler.js`): Boden ohne Naht, Hauptstraße/Nebenwege/Bach laufen weiter, Stege, Streifenfelder nach Jahreszeit.
- **Bewohner** (`life.js`): gehen in die Vorstadt, nur durch Tore, werden von Mauern verdeckt; je Stadtstufe bis zu 4 namenlose Leute mehr (nur Optik).
- **Gebäude** (`world.js`): Fenster mit Rahmen und Läden, helle Giebel, Dachschatten, fünf Wohnhaus-Varianten je Bauplatz, neuer Steinbruch.
- **Migration 187** `bauplatz_lage()`: neue Bauprojekte wählen den Platz nach Lage (Landwirtschaft/Gruben außen, Verwaltung innen, Wohnen/Handwerk innen oder Vorstadt), erst ab Stadtstufe 1. Kosten, Ertrag und Kampfwerte unverändert; bestehende Gebäude bleiben, wo sie sind. Rückroll-Test Funkenkap: Bauernhof 2→48, Feld 12→49.
- **Bevölkerung Schritt 3** ist erledigt: `dorf_staerke` rechnet mit `einwohner_gesamt` (unbenannte Bewohner zählen 0,3 je Kopf), `aufgebot_anteil` baut darauf auf.
- **Proben**: 472 Ansichts-Aufrufe ohne Fehler, 42 Quests zufällig bis zum Ende gespielt, 30 bis zu einem Minispiel, 0 Sackgassen (`tools/proben/`).
- Ladezeit unverändert (Szenenaufbau 1,3 s statt 1,4 s), Figuren 0,5 statt 0,1 ms je Bild.

## 30.12.2026 – Außenring weiter außen (Migration 188)
- Palisade umschließt jetzt auch die Umland-Plätze 73–80 und die inneren Seitenplätze (49, 51 … 63, 70, 72). Davor liegen nur noch die äußersten Hof- und Feldplätze: 48, 50 … 62, 69, 71 (`istAussen` in `umfassung.js`, gleich in `bauplatz_lage()` am Server).
- Rückroll-Test: Funkenkap Bauernhof und Feld → Platz 48, Hühnerhof → 54. Kosten, Ertrag, Kampfwerte unverändert. Alle 16 Gegenden und Stadtstufe 3 angesehen.

## 30.12.2026 – Held, Schwierigkeit, Dorfgeflüster (Migration 189)
- **Held** sitzt klein unten links fest am Bildschirm (PC 17 %, Handy 12 % der Bildhöhe), beim Schieben/Zoomen durchscheinend.
- **Schwierigkeit** (`game/koennen.js`, Tabelle `spiel_koennen`, `koennen_laden()`, `koennen_melden()`): je Spieler und Spielart Wert −2…+2, Sieg +0,175, Niederlage −0,325 → Gleichgewicht bei rund 65 % Erfolg. Wirksame Stufe immer zwischen 0,5 und 3,5: ganze Stufe 1–3 für die Regeln plus bis 12,5 % Tempo. Kampf: nach Niederlagen bis 22 % milder, nach Siegen nie härter. Simulation: mittlere Spieler 64–69 % Erfolg. Test: 38 Spielarten × 5 Stufen starten ohne Fehler (`tools/spieltest.py`).
- **Dorfgeflüster** (`game/gerede.js`): Bewohner im Bild sagen alle 11–18 s einen Satz, 60 % über echte Einträge der Dorfchronik der letzten 48 Stunden. Keine KI, nur Lesen.
- Obstgarten, Beete, Grünflächen und Teich folgen der Jahreszeit (kahl mit Schnee, Eis mit Angelloch, Herbstlaub, Blüte).

## 30.12.2026 – Bauaufträge per Brieftaube (Migration 190)
- Reichsgründer (alle Dörfer und Klöster des Reichs) und Lehnsherren (eigene Lehen) schicken Bauaufträge: Dorf → Lehen → „Bauaufträge im Reich“ oder Weltkarte → Ort → „Bauauftrag schicken“. Angegriffene Orte ohne Mauer stehen oben.
- `bauauftrag_info()`, `bauauftrag_optionen(ort)`, `bauauftrag_senden(ort, gebaeude, material)`; Ankunft über `dorf_taube_tick()` (`bauauftrag_ankunft`, `baumaterial_ankunft`).
- **Nur Auftrag:** kommt an die Spitze der Bauliste. Führt ein Mitspieler das Dorf, ist es eine Bitte am Ende seiner Liste. Orte ohne Spieldorf merken sich den Auftrag in `welt_orte.auftrag`, bis der laufende Bau fertig ist.
- **Mit Rohstoffen:** 25 % der Kosten aus dem eigenen Lager (nur Dorfmeister), der Karren kommt nach der Taube. Zielort: Material, Stimmung +4, Zuneigung +4, Treue +3 (Orte ohne Spieldorf: Unruhe −8, Wohlstand +1, Bau +25 %). Eigenes Dorf: Zuneigung +1, Ansehen +3 höchstens einmal in 20 Std.
- **Grenzen:** ein Auftrag je Ort gleichzeitig, Material je Ort höchstens alle 3 Tage. Rückroll-Test: Rotklamm 107,9 → 145,9 Holz (Palisade kostet 150), Tannhöhe zahlt 38 Holz.

## 30.12.2026 – Dorf zur Schlacht rufen, Truppen, Vermummte, Bauliste (Migration 191)
- **Aufruf** `schlacht_aufruf(id, seite, modus, wer, npcs, ich, geheim)`: wer = `fragen` (jeder entscheidet: 30 % + 5 % je Beziehungsstufe + Mut/Treue, fester Wurf je Kampf), `alle` (nur Dorfmeister; Unwillige zählen halb, Zuneigung −3, Stimmung −2 bis −10), `auswahl`, `allein`. Kostet 2 Nahrung je Kopf. Vorschau: `schlacht_dorf_info`. Niemand steht in zwei Kämpfen zugleich. Kämpft das eigene Dorf selbst, sind seine Leute schon in der Grundstärke.
- **Eigene Teilnahme** hier / nach / direkt, jederzeit änderbar mit `schlacht_teilnahme`. `sch_aufbruch` beendet Üben, Nebenquest, Anwerbereise, Gildenauftrag und lenkt laufende Reisen um; nur `art = 'haupt'` geht vor (dann Aufbruch direkt danach, kein Abzug). Alter Fehler: `gestartet` wurde schon beim ersten Hinweg gesetzt, danach brach man nie wieder auf.
- **Karte:** eine Truppe je Herkunft und Aufbruch, Symbole Truppe (bis 5), Schar (bis 15), Armee. `welt_vermummte`: Hinterhalt, Geheimaktionen und geheime Gilde für alle sichtbar, Außenstehende bekommen nur ein 3-Minuten-Wegstück und die Größe, kein Ziel, keinen Namen. Sie warten 165–215 Punkte abseits. Die geheime Gilde marschiert jetzt wirklich (vorher sofort da).
- **Balance:** Hinterhalt gibt je Seite einmal 4 bis höchstens 10 Punkte (vorher 4 je Kopf, bei 21 Leuten 84). Probe: Heidrun 25 gegen 30 → 48 mit Freiwilligen (23 von 38) oder 59, wenn alle müssen und Tommi mitgeht.
- **Bauliste:** `bau_nachruecken` startet den nächsten Auftrag sofort nach dem Fertigwerden (vorher bis zu 60 Minuten Leerlauf, in zwei Fällen am 25.12. fast 5 und 6 Stunden).
- Proben: `tools/proben/schlacht.sql` (Rückrollen), `tools/kartenbild.py` (Karte mit Mustertruppen).

## 30.12.2026 – Namen im Dorf (Migration 192)
- `npc_benennen(dorf)`: Dörfer haben von Anfang an so viele Leute mit Namen, wie `npc_namen_cap` erlaubt (9 Bewohner: 3, vorher 0). Bestehende Dörfer einmalig aufgefüllt (je 1 bis 2 mehr, Tannhöhe unverändert 26 von 41).
- `tagwerk_fertig`: Namenlose, denen man erfolgreich hilft, stellen sich vor (höchstens zwei über der üblichen Zahl). Keine Wirkung auf Kampf oder Lager.
- Tägliches Probespiel mit eigener Figur: `tools/proben/neuer_spieler.sql`, Ergebnisse in `docs/SPIELTAGEBUCH.md`.

## 30.12.2026 – Boten und Karren auf der Weltkarte (Migration 193)
- Tabelle `welt_boten` (nur Kartenbild, keine Wirkung auf Lager oder Politik), gefüllt über Trigger `boten_*` und `bote_los()`; ausgegeben in `welt_unterwegs()->'boten'`. Alte Zeilen werden wiederverwendet. Fehler landen in `tick_fehler` und stören die Aktion nie.
- **Tauben:** alle Brieftauben der Spieler samt Antwort bei Bauaufträgen, Handelsanfragen, Hilferufe, Reichs-, Gilden- und Umzugsbriefe, Boten vor Schlachten; Orte der Welt melden Ereignisse an ihren Herrscher. Weiß = Dorf, ocker = Handel, rötlich = Krieg, flieder = Reich, grau = Welt und Gilde.
- **Karren:** ziegelrot = Baumaterial, blau = Hilfe an Freunde, gold = Abgaben der Lehen, grün = Spenden; Welthandel in acht Planenfarben, dazu Material für Bauten der KI-Orte (nur Bild).
- Tauben, Karren, Händler und Packesel ohne Schild und ohne Ziellinie; fremde Karren sind wieder sichtbar (Wunsch vom 30.12., hebt den vom 29.12. auf).

## 30.12.2026 – Ankommen: Wegweiser, erstes Feuer, erster Bau (Migration 194)
- **Wegweiser** (`naechster_schritt()`, Client `wegweiser()` in `app.js`): eine Karte oben, genau ein Vorschlag mit Knopf, „Etwas anderes“ und × (für heute aus). Ganz aus: ⚙ → „Vorschläge anzeigen“. Reihenfolge: Angefangenes, erstes Feuer, Fertiges ansehen, Reden, Helfen, Brett, gut aufhören. Nach 3 Tagen Pause ein Gruß mit zwei echten Neuigkeiten. In fremden Orten Knopf „Nach Hause“. Verschwindet, solange ein Fenster offen ist.
- Die Lernliste öffnet sich nicht mehr von selbst (weiter unter ⚙ → Einführung & Hilfe).
- **Geschichte „Das erste Feuer“** (`erstes_feuer`, `erstes_feuer_start()`): etwa 5 Minuten, zwei echte Bewohner, drei gute Enden, die Bewohner erinnern sich. Nur für Spieler mit höchstens einer beendeten Quest. Wirkung: Stimmung +4/+5, Zuneigung +4 bis +7.
- **Erster Bau** (`erster_bau()`): neue Dörfer beginnen am ersten Abend ein kleines Gebäude aus dem Startlager, Arbeit auf 8 Stunden begrenzt. Bestehende Dörfer unverändert.
- `heute()`: keine zwei gleichen Bitten am selben Tag.
- Proben: `tools/proben/wegweiser.sql` (folgt nur den Vorschlägen), `tools/appbild.py` (echte App mit Musterdaten, Handy und PC).

## 31.12.2026 – Gespräche nur mit Anlass (Migration 195)
- Rückmeldung von Thomas: „Das mit dem Zuwinken ist sinnlos.“ Der Wegweiser schlägt keine Plaudereien ohne Grund mehr vor. Ein Gespräch kommt nur noch, wenn ein Bewohner ein Gerücht oder eine Spur kennt, die noch nicht im Tagebuch steht, höchstens einmal in 12 Stunden. „Nachfragen“ beginnt direkt bei diesem Thema (`startTalk(p, thema)`).
- Regel für alle künftigen Vorschläge: Der Satz muss sagen, was man davon hat.

## 31.12.2026 – Nachhall: Briefe und Besuche nach einer Geschichte (Migration 196)
- **Was:** Ein bis drei Tage nach einer beendeten Geschichte meldet sich jemand daraus und erzählt, was aus der Entscheidung wurde. Der allererste kommt nach 16 Stunden, danach nie zwei innerhalb von 20 Stunden. Nichts verfällt.
- **Texte:** Tabelle `nachhall_texte` (Geschichte, Ende, Art, Absender, Text), 51 Enden aus 18 Geschichten, von Hand geschrieben, ohne KI. Neue Texte: Zeile ergänzen, fertig. Regeln stehen oben in `tools/m196.py`.
- **Ablauf:** `nachhall_planen()` läuft beim Laden des Wegweisers und des Tagebuchs (Geschichten der letzten 14 Tage), `nachhall_da()` liefert Angekommenes. Ist eine beteiligte Figur gestorben, kommt nichts mehr von ihr. Gelesen steht in `news_gelesen` (Schlüssel `b:<id>`).
- **Client:** Wegweiser-Karte (`showNachhall()`), zum Nachlesen im Tagebuch unter „Du“. Bild: `python3 tools/appbild.py nachhall`.
- **Balance:** keine Wirkung auf Lager, Erfahrung, Zuneigung oder Kampf.
- Dazu: Willkommensgruß nur einmal je Besuch; „im Land der Alten vom Moor“ statt „von Die Alte“.

## 01.01.2027 – Stille Orte und Fundbuch (Migration 197)
- **Was:** An 20 stillen Orten der Weltkarte findet man beim Ankommen etwas Kleines (40 Funde, von Hand geschrieben, Tabelle `ort_funde`). Je Ort und Tag höchstens ein neuer Fund, nichts verfällt. Davor steht ein Satz passend zur Jahreszeit. Sammlung: Tagebuch → „Du“ → „Fundbuch aufschlagen“.
- **Ablauf:** `ort_umsehen()`, `fundbuch_liste()`, gespeichert in `fundbuch`. Der Wegweiser schlägt ab der ersten Geschichte einen unbesuchten Ort bis 60 Minuten Weg vor (weit hinten in der Reihe). Ohne KI.
- **Balance:** keine Wirkung auf Lager, Erfahrung oder Kampf. Weg von den Spielerdörfern gemessen: 10 bis 54 Minuten.
- **Fehler:** `sonder_info()` zeigte im eigenen Reich 7 statt 3 Tage Sperre (die Regel selbst ist unverändert). `reich_beugen()` beugt Reichsnamen beim Eintragen von Weltmeldungen und Hinweisen (Auslöser `reich_beugen_*`). Neues KI-Reich: dort ergänzen. Neuigkeiten im Ort haben Überschriften. Ende von `b_hohlweg` erklärt Erzklamm.
- **Proben:** `tools/proben/reise_handel.sql`, Bild: `ORTBILD='"fluss"' python3 tools/appbild.py fund`.

## Migration 198 (01.01.2027): Der Osten
Wunsch von Thomas: nicht mehr so dominant sein, ohne etwas abzugeben. Darum ist die Welt größer geworden.
- **Karte** 5600 × 3000 statt 4000 × 3000 (`WELT` in `game/welt_daten.js`). Neu: Falbenweite (`WEITEN`, hohes Gras), Deichlande (`KOOGE`, Gräben und Deiche), Windrücken, Falbenstrom, Lange Ach, Morgensee, Inseln. Alle vier Jahreszeiten. Das alte Land hat unveränderte Koordinaten; die Küste am früheren Ostrand ist jetzt Festland.
- **35 neue Orte:** im Osten Siedlungen und vier Questorte (drei mit Fundbuch), dazu Dörfer im alten Land für Rabenfels, Salzbund, Ostmark, Moorstämme und Moosherz. Positionen, Straßen, Sperren rechnet `tools/orte_osten.mjs` vor.
- **Falbenbund der Weite** (Hedda Langzügel, Falbenstatt): Scheinflucht – Feldschlacht +6, Verteidigung +5, Angriff auf Mauern −5; Kundschafter oder Spion heben sie auf. Greift als KI nur auf offenem Feld an. Brauch: Großer Ritt.
- **Deichbund am Morgensee** (Deichgräfin Imke Bohlen, Wehrhaven): Flutung – belagert +8, im Winter +3, Angriff −3; ein Spion halbiert sie. Brauch: Deichpflicht.
- Tabelle `reich_eigenheit`, `sch_eigenheit()` in `sch_faktoren`, `brauch_tick()` in `herrscher_tick`, `brauch_anwenden()`. Einladung je Reich alle 14 Tage, nur an Dörfer mit Spielern der letzten 7 Tage; keine Antwort kostet nichts.
- **Balance:** Anteil der Welligen Gesellen an allen Siedlungen 31 % → 17,4 % (12 Orte, nichts verloren). Macht: Gesellen 1337, Falbenbund 1599, Deichbund 2486, Moosherz 4083. `wege_berechnen` 0,8 s bei 100 Orten.
- Offen: Als Startheimat sind die neuen Reiche noch nicht wählbar (dafür fehlen Auftakt-Geschichten).

## Migration 199 (01.01.2027): Die Sonneninseln und Seereisen
- **Karte** reicht jetzt nach Westen bis x = −1536 (`WELT.x0`, `SONNENINSELN` in `game/welt_daten.js`). Acht warme Inseln, das ganze Jahr grün; Schnee nur auf dem Vulkan Feuerhaupt. Alte Koordinaten sind unverändert.
- **22 Orte** (`tools/orte_inseln.mjs/.json`): **Kapitänsrat der Sonneninseln** (Ilaria Windfang, Sonnhafen; „Landung im Morgengrauen“ Küste +6, Inland −4, belagert +5; Brauch: Nacht der Laternen) und **Freibeuter vom Zackeneiland** (Jorna Dreifinger, Klippennest; „Falsche Flagge“ Angriff +5, belagert +4, Feldschlacht −5; Brauch: Schatzkarten). Kundschafter oder Spion helfen.
- **Seereisen** ohne Straßen: `game/seewege.js` sucht die nächste Fluss- oder Küstenstelle, dann geht es mit dem Boot in Bögen je nach Wind (`windBei`, alle 6 Stunden neu). Im Winter sind Flüsse zu, dann ab der Küste. Server: `welt_seewege` (Kosten je Ortspaar, vorberechnet), eingerechnet in `wege_berechnen()`. Neuer Küstenort: `tools/orte_inseln.mjs` neu rechnen.
- **Freibeuter auf See:** `kaper_tick()` überfällt etwa alle fünf Tage einen KI-Küstenort, nie Spielerdörfer oder Lehen. Lieferungen übers Meer: 12 % Risiko, ein Fünftel der Ladung, entfällt ab Gunst 60.
- **Urlaub:** Heiße Quellen (+35 Leben im nächsten Kampf, Stimmung +4), Goldstrand (Stimmung +6, +6 Vorräte), Bunter Markt (Holz/Stein gegen Inselwaren, Kurs 1,10 bis 1,35). Je einmal pro Woche. Zehn Funde fürs Fundbuch.
- **Landschaft `insel`** für Dörfer und Lehen (immer Sommer, Kalkwände, Ziegel, Palmen). Vier Gebäude nur dort (`eco_buildings.nur_land`): Zitrusgarten (Nahrung +10 %), Purpurküche (Waren +14 %), Aschereben (Stimmung 3, Waren +5 %), Bootswerft (Reisetempo 1,8, Nahrung +5 %).
- **Balance:** Inseldorf im Winter: Nahrung 16,4 statt 12,1, kein Heizholz, dafür 35 % weniger Holz. Wege: Tannhöhe–Sonnhafen 190 Min., Salzwacht–Goldstrand 41 Min. `wege_berechnen` 1,2 s bei 123 Orten, Karte 164 kB.
- Bilder: `python3 tools/kartenbild.py winter inseln,sonnhafen,zacken`, `python3 tools/dorfbilder.py eins insel --s winter`.

## Migration 200 (01.01.2027): Wetter
- **Server:** `welt_wetter` (Gegend, Stunde, Art), gefüllt von `wetter_tick()` (stündlich, Aufgabe `mossheart-wetter`), immer mindestens drei Tage im Voraus. Eine Wetterlage („front“) zieht von Westen nach Osten: Sonneninseln −4 Std., Meer −3, Norden und Mitte 0, Süden +2, Osten +5. Zehn Arten je nach Jahreszeit, Sturm höchstens sechs Stunden, dazwischen mindestens ein Tag.
- **Wirkung** (`wetter_wirkung`, Faktor auf die Arbeit je Stunde in `eco_tick`): Sonne Nahrung +10 %, Holz/Stein +6 %, Bauen +8 %, Stimmung +2. Regen Holz/Stein −10 %, Bauen −15 %, Waren +6 %. Schneesturm Nahrung −45 %, Holz −65 %, Bauen −80 %, Heizen +40 %, Waren +10 %, Wege +20 %.
- **Balance:** Über eine ganze Jahreszeit gleicht es sich aus (gerechnet: Nahrung 0,99 bis 1,05, Holz/Stein 0,97 bis 1,02, Bauen 0,96 bis 1,03).
- **Stürme auf See:** `reise_start()` lässt niemanden ablegen, wenn in die Überfahrt ein Sturm fällt, und nennt die nächste ruhige Abfahrt (`see_frei_ab`). `welt_reisezeit.see` = Weg führt übers Meer (`see_kennzeichnen()`, läuft mit `wege_berechnen()`). Aufbruch zur Schlacht wird vor den Sturm gelegt (`see_los_vor`), Lieferungen und Karren warten. Auf der Karte liegen Schiffe bei Sturm im Hafen (`imHafen` in `game/weltkarte.js`).
- **Client:** `game/wetter.js`; Anzeige oben links (antippen: Vorhersage, Wirkung, alle Gegenden), Dorfszene mit Gewitter, Sturm und Schneesturm, Bewohner bleiben bei Unwetter drinnen oder sitzen im Gasthaus, Wolken und Wetterzeichen auf der Weltkarte (Schalter „Wetter“).
- Bilder: `python3 tools/appbild.py wetter schneesturm`, `python3 tools/dorfbilder.py spieler --dorf Tannhoehe --s winter --wt schneesturm`, `python3 tools/kartenbild.py winter ganz seesturm`.
- Noch offen: Wetter wirkt nicht auf Schlachten, Lehen und KI-Dörfer.

## Migration 201 (01.01.2027): Lebendige Welt
Wunsch von Thomas: Die Welt soll leben, aber langsam; man schaut immer mal kurz hinein. Eigenheiten zeigen, nicht beschriften.
- **Geschichten zwischen zwei Orten** (`welt_geschichten`, Vorlagen in `welt_geschichten_vorlagen` und `welt_geschichten_schritte`, Texte in `tools/m201.py`): 18 Geschichten mit 2 bis 5 Schritten über mehrere Tage, zum Teil mit verschiedenem Ausgang. Auslöser sind echte Ereignisse (Brand, Seuche, Überfall, Schneesturm, Sturm auf See, Armut) oder Nachbarschaft, Handel, Streit, Bündnis der Reiche. Folgen sind echt: Wohlstand, Häuser, Beziehungen, Straßen, Ende einer Seuche, Streit oder Versöhnung von Reichen. Reisende sind auf der Karte unterwegs. Nicht verwechseln mit den politischen `politik_faeden`/`faeden_tick`.
- **Takt** (`geschichten_tick()`, stündlich, Aufgabe `mossheart-geschichten`): höchstens ein Schritt alle fünf Stunden, höchstens drei Geschichten zugleich, nach großen Taten zwei Stunden Pause. Was in der Nähe aktiver Spieler liegt, kommt öfter dran. Orte von Spielern sind nie Schauplatz.
- **Weniger Rauschen:** `welt_ruhe()` (jetzt 0,65) macht kleine Zufälle je Ort seltener, seit es mehr Orte gibt. Handelszüge pendeln sich bei etwa 9 gleichzeitig ein (vorher bis 52), jeder zählt dafür viermal so viel für die Straßen.
- **Feste der Reiche** (`reich_feste`): sechs Reiche feiern alle 15 bis 17 Tage, dazu die vier Bräuche aus 198/199; nie zwei innerhalb von 40 Stunden.
- **Karte** (`game/leben.js`): Tag und Nacht, Lichter in den Häusern, Fischerboote nach Uhrzeit, Möwen, Zugvögel, ein Wal. Jedes Reich hat seinen Alltag (Reiter, Deicharbeiter, Laternen, Schiffe mit wechselnder Flagge, Glocken, Turmfeuer, Leuchtfeuer, Fackelwache, Nebelkähne) und am Festtag eine große Fassung. Alles aus der Uhrzeit berechnet, keine Datenbank.
- **Kampf** (`opts.eigen` in `game/horde.js`, `schlacht_status()->gegner_reich, wetter`): Jedes Reich kämpft anders und trägt seine Farben. Falben täuschen Flucht vor, am Deich steigt Wasser, der Kapitänsrat landet im Morgengrauen vom Strand, Freibeuter kommen verkleidet, Moosherz in Schildreihe, Rabenfels mit Pfeilsalven, Söldner des Salzbunds laufen weg, wenn der Hauptmann fällt, Ostmark im Reiterkeil, Moorstämme im Nebel. Dazu Regen, Schnee und Nacht.
- **Texte:** Ortskarten und Nachbarschaften stehen in Sätzen statt in Listen. Statt „Kampfweise/Brauch“ steht im Reiche-Fenster, was man sich erzählt (`reich_feste.hoeren`).
- **Balance:** Kämpfe im Zeitraffer, je 8 Läufe (`python3 tools/kampftest.py werte 8`): ohne Eigenart 198 s überlebt, mit 195 bis 241 s. Alle 16 möglichen Geschichten einmal durchgespielt: Wohlstand im Mittel +1,0.
- Bilder: `python3 tools/kartenbild.py winter falben,sonnhafen leben fest h=18.6`, Handy mit `handy`; Kämpfe: `python3 tools/kampftest.py bilder`.

## Migration 210 (01.01.2027): Flüsse im Winter
Thomas: „Hätte ich nicht den Fluss nehmen sollen mit einem Boot um direkt zum Meer zu kommen?“ Ja. Vorher galten im Winter alle Flüsse als zugefroren.
- **Breite Ströme** (Breite ab 20, `STROM` in `game/welt_gelaende.js`: Silberlauf, Rabenwasser, Ostbach, Falbenstrom, Lange Ach) bleiben das ganze Jahr offen. **Bäche** frieren im Winter zu und liegen auf der Karte sichtbar unter Eis (`punkt().bach`).
- Seereisen beginnen auch im Winter an der nächsten offenen Flussstelle oder Küste (`einstieg`, `flussZurSee(x, y, winter)`); die Karte zeichnet den Weg in jeder Jahreszeit direkt. Server: `welt_seewege` (winter) neu aus `tools/seewege_winter.mjs`, `welt_flusswege.offen` (12 Fahrten auch im Winter).
- **Balance** (Wegekosten im Winter): Festland im Mittel 2014 → 2002, Festland zu den Inseln 3139 → 2993 (−5 %). Tannhöhe–Sonnhafen 182 → 160 Min. ohne Pferde. Zurück gegen den Strom unverändert 183 Min. Karte 170 → 163 kB.
- Bild: `python3 tools/kartenbild.py winter reise,moosherz`.

## Migration 202 bis 205 (01.01.2027, Chat A): Verbesserungsliste
- **202 Menschen:** 118 ansässige Leute mit Namen in 59 bisher leeren Orten (`npcs.reserviert = true`, lassen sich nicht abwerben; Texte in `tools/m202.py`). `durchreisende_tick()` (täglich): höchstens acht freie Leute zugleich, höchstens einer je Dorf und Woche, bevorzugt mit fehlendem Beruf. Eigene Enden für `b_brand`, `b_hohlweg`, `b_grenzstein`, `b_woelfe`. `nachhall_texte` jetzt 213. `reich_beugen()` kann Einzahl, Mehrzahl und Artikel. Sicherung außer Haus: 30 Sekunden Verbindungszeit und zweiter Versuch um 4:45 Uhr (UTC).
- **203 Feuer und Freunde:** `feuer_geschichten` (10 Geschichten zu je 4 Abenden), `feuer_hoeren()`: ein Kapitel am Tag, nichts verfällt; stirbt die erzählende Person, erzählt jemand anderes weiter. `freund_moment()`: bei Zuneigung 25, 45 und 70 ein eigener Augenblick, ein Geheimnis, ein Andenken; höchstens einer in 20 Stunden. `brief_antworten()`: 44 Briefe bekommen zwei bis vier Tage später einen zweiten. **Balance:** Zuneigung +1 je Abend, +2 je Augenblick, sonst nichts.
- **204 Sicherheit:** Ohne Anmeldung waren 273 interne Funktionen aufrufbar, jetzt drei (Name prüfen, zwei für Benachrichtigungen). Angemeldete Spieler: nur noch, was das Spiel aufruft. Werkzeug: `tools/rechte.py`.
- **205 Natur und Werk:** `natur_arten` (41), nach jeder Arbeit ab einer Stunde eine Beobachtung, passend zu Jahreszeit und Tätigkeit. Gemeinsames Werk (`werke`, fünf nacheinander): höchstens 30 Güter je Spieler und Tag, nie mehr als 30 % des Lagers; Nachbarn bringen täglich 3 bis 5 % (`werk_tick`), ohne Spieler dauert die Brücke etwa 25 Tage. Lohn: Name auf der Tafel, Stimmung +3.
- **Spielansicht:** Ausbaustufen an Häusern (ab 3 Steinsockel, 5 Wimpel, 6 Anbau, 8 Ecksteine), eigene Dächer für acht Werkstätten, Ortsbilder nach Jahreszeit, Langhaus rückt vom Haus dahinter ab, Infofenster blenden nach 10 Sekunden aus (`game/ausblenden.js`), Bilder in `game/fundbilder.js`.
- **Bilder:** `python3 tools/appbild.py feuer|werk|neu`, `python3 tools/baubogen.py sommer mittag "cols=7&cw=285&ch=250&sc=1.7&ids=wohnhaus&stufen=1,3,5,8"`.

## Migration 211 (01.01.2027): Umplanen immer vom aktuellen Punkt
Thomas: „ich hab das Ziel geändert als ich auf see war und wurde plötzlich ganz wo anders hin teleportiert“. Der Server rechnete die Stelle auf der geraden Luftlinie, die Karte zeichnet den echten Weg.
- **Gemeldeter Weg:** Die Karte rechnet den Weg (`route`), `streckeMelden()` schickt ihn einmal je Reise an `reise_strecke(von, nach, punkte)` → Tabelle `reise_strecken` (höchstens 240 Punkte, geprüft auf Anfang, Ende, Reihenfolge und Länge). `strecke_punkt(...)` liefert die Stelle. Ohne Meldung gilt wie früher die gerade Linie.
- Gilt für Reisen, Aufbruch zur Schlacht, Gildenaufträge, Anwerbung (`anwerbung_lage`) und abgebrochene Quests (`q_jetzt_pos`).
- **Reisezeit beim Umplanen** neu in `reise_umleiten_alle(uid)` (alle Ziele in einer Rechnung, `reise_ziele` 15 bis 320 ms): weiterfahren, umkehren, von See zu jedem Ort mit `welt_orte.am_meer`, vom Fluss zu Orten am Ufer. **Neue Küstenorte brauchen `am_meer = true`.**
- Auf dem Fluss bleibt man im Boot, wenn das neue Ziel am selben Fluss liegt (`bootVonHier`).
- **Geprüft:** Abweichung zwischen Karte und Server höchstens 2 Schritte (vorher mehrere hundert). Auf halber Strecke Tannhöhe–Sonnhafen (55 %): weiter 36 Min., Tangfurt 6, Salzwacht 24, umkehren 22.
- Probe: `node tools/proben/strecke.mjs 2445 905 -1010 1610`.

## Karte (01.01.2027, ohne Migration): Mündungen und Küste
- Flüsse laufen in einem Bogen bis ins offene Meer und werden dabei breiter (`trichter`), ihr Wasser mischt sich mit dem Meer. Bäche haben eine Mindestbreite (keine Lücken mehr). An Einmündungen bleibt der Strom im Winter eisfrei.
- Relief aus weichgezeichneten Feldern (`tal`, `kweich`): keine harten Schattenkanten mehr. Küstenlinie und Ortslagen unverändert.
- Neue Werkzeuge: `tools/weltpruefung.mjs` (findet solche Fehler automatisch), `tools/gelaendebild.mjs` (nahe Ausschnitte ohne Browser). Wöchentliche Durchsicht: `docs/WOCHENPRUEFUNG.md`.

## Migration 212 (01.01.2027): Äcker am Dorfrand, Wetter immer sichtbar
- **Feld ohne Bauplatz** (`game/aecker.js`): Das Feld steht im Layout auf Platz 92 („Flur“, wie 90/91 bei den Mauern). Jede Stufe legt ein weiteres Ackerstück an den äußersten Rand, in die freien Flächen zwischen Gebäuden, Wegen, Bächen, Stufen und Mauern. Wächst das Dorf, rücken die Äcker mit hinaus. Sechs Feldfrüchte, alle Jahreszeiten, Ausbau ist als wachsender Acker zu sehen. `feld` ist nicht mehr mehrfach baubar; die Zierfelder auf freien Außenplätzen sind weg.
- **Fehler behoben:** `dorf_layout_speichern` nahm beim Umstellen die Ausbaustufen nicht mit (Tannhöhe: Feld 3 und Langhaus 2 waren verloren, zurückgegeben). Zufällig geerbte Stufen (Markt 2, Fischteich 3) blieben.
- **Balance:** jedes Dorf hat einen Bauplatz mehr, Kosten und Ertrag des Feldes gleich. Tannhöhe Nahrung 12,1 → 12,8 je Stunde durch die zurückgegebenen Stufen.
- **Weltkarte:** Wolken, Regen, Schnee und Nebel sind immer und in jedem Zoom zu sehen; der Knopf heißt „Vorhersage“ und schaltet nur die Zeichen.

## Gemaltes Dorfbild (01.01.2027, ohne Migration): zuerst nur Tannhöhe
- **Schalter:** `scene.setStil(true)`, in `app.js` nur für Dorf 2. Alle anderen Dörfer sehen aus wie vorher. Nächster Schritt nach Thomas' Ja: alle 16 Landschaften mit eigener Vegetation (`JZ`, `LB` in `game/malerisch.js`).
- **Maler** `game/malerisch.js` (`rechneDorf`, ohne Zeichenfläche) läuft in `game/malworker.js`, Ergebnis liegt in IndexedDB (`mal`). Wird nur neu gemalt, wenn sich Dorf oder Jahreszeit ändern; die Tageszeit ist ein Farbton (`malTon`). Bei sichtbaren Änderungen am Maler `MAL_VERSION` in `game/scene.js` hochzählen.
- **Nutzflächen** (`flaechenListe`, `legeFlaechen`): Obstwiese, Teich, Bienenkörbe, Weiden mit Tieren, Beete, Holzschlag, Schonung liegen vor der innersten Mauer; Steinbruch, Gruben, Festwiese und Turnierplatz rücken als Ganzes nach draußen. Betriebe bleiben auf ihrem Platz. Reine Flächen belegen auf dem Server weiter ihren Bauplatz (Lösung wie Feld/Platz 92 folgt mit der großen Umstellung).
- **Wege** entstehen aus den Türen, **Häuser** leicht versetzt (`setzePlaetze`, Original in `p.o`; die Mauer rechnet mit dem Original), Bewohner gehen auf den neuen Pfaden (`nav.geh`).
- **Geprüft:** vier Jahreszeiten, Mittag/Abend/Nacht, Dorfstufen 0 bis 3, alle Arbeitsplätze erreichbar, Umstellen, Baustelle. Keine Änderung an Ertrag und Kosten.

## Karte ohne schwebende Zeichen (02.01.2027, ohne Migration)
- **Szenen statt Symbole** (`game/szenen.js`): 23 kleine Bilder am Dorfrand für Geschichten und Ereignisse (leere Karren bei „Korn auf Vertrauen“, Gerüst, Kessel, Gaukler, Kuh, Maibaum …). Antippen erzählt wie bisher den Text. `platzAm` sucht eine trockene Stelle neben der Straße. Neue Geschichte: Titel in `BILD` eintragen.
- **Nachtwache der Ostmark** geht zu siebt auf der echten Straße (`wegStelle`), im Schritt eines Reisenden, antippbar.
- **Licht:** Fensterlicht an den gezeichneten Häusern, Turmfeuer auf dem Turm, Leuchtturm in Salzwacht, warmer Schein statt weißer Kugeln auf Schnee. Figuren und Szenen werden nachts dunkler (`ton`).
- **Tempo:** einheitlich `GANG`, `RITT`, `RUDER`.

## 02.01.2027 – Wochenprüfung: Bäche in den Dörfern (ohne Migration)
- Bäche fließen in der Vorstadt neben den Häusern vorbei statt darunter durch, mit Steg an jeder Gasse (`baecheUnten` in `game/unten_wege.js`). Gilt für alle 16 Gegenden und alle Jahreszeiten.
- Seeufer, Flussstadt, Hafen, Seestadt: Der Bach kommt jetzt von unten ins Dorf und beginnt nicht mehr mitten in der Wiese.
- Nur Darstellung und Laufwege der Bewohner; keine Werte, Kosten oder Serverfunktionen geändert, Balance unverändert.
- `tools/weltpruefung.mjs` prüft die Dorfbäche mit. Frische Layouts von Tannhöhe und Seewinkel in `tools/dorf_layouts.json`.
