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
- **Gilde** (119): bis 5 Leute je Auftrag; Gildenbrett zeigt Dauer mit Pferde-Tempo (141).
- **Gäste** (122): Aushang für gesuchte Berufe (10 Waren, 3 Tage), Chance mit Gründen.
- **Familien** (159): Jedes belegte Bett ist ein Haushalt: Neben den ansprechbaren Bewohnern leben dort ihre Familien (je Bett Dorf 2,6 Leute, Marktflecken 3,4, Stadt 4,5, Großstadt 6; `einwohner_gesamt`, `familie_je_bett`). Sie versorgen sich selbst, zählen aber für Einwohnerzahl, Karte und Kriegsstärke (0,3 Wehrfähige je Kopf wie in KI-Dörfern). Tannhöhe: 27 Bewohner → 70 Einwohner, Stärke 64,5 → 79,7.
- **Dorfzustand** (129): Essen nach Ertrag minus Verbrauch, Werkzeug nach Lagergröße; „Vorräte“ heißt „Nahrung“.
- **Dorf-Übersicht neu** (143): Kennzahlen in einer Zeile (Bewohner/Betten, Stimmung, Schutz, Stärke, Fokus); Tabelle „Rohstoffe am Tag“ nach Quellen (`dorf_bilanz()`: Gebäude & Berufe, Bewohner nebenbei, Essen & Heizen, Lehen, Reich, Unterm Strich) mit Hinweis auf volle Lager und Rationen; Baustelle und Plan in einem Kasten; Abschnitt „Lehen, Reich & Handel“. Siedlungsstufe, Zustand, Güter, Chronik und Ansicht anfangs zugeklappt. `lehen_abgabe(o)` rechnet die Abgaben (nebendoerfer_tick nutzt sie); `eco_nahrung_netto` entspricht jetzt der echten Tagesrechnung.
- **Klappbare Abschnitte** (143): Jede Überschrift in den Menüs (außer Quest-Brett) klappt ihren Abschnitt; auch alle anderen Aufklapper werden gemerkt. Zustand je Spieler in `profiles.ui.klapp` (`ui_zustand()`, `ui_klapp_setzen(jsonb)`), dazu Zwischenspeicher im Browser. `h3zu()` = Abschnitt anfangs zu; Klasse `no-klapp` oder Eltern mit „kopf“ im Klassennamen = nicht klappbar.
- **Lagerleiste**: in allen Dorf-Reitern gleich, mit Symbolen 🌲 Holz, 🪨 Stein, 🛠️ Waren, 🌾 Nahrung.
- **Berufe-Tooltips**, Profession bei Gästen, Handelsabkommen nicht doppelt anbieten.

## Überwachung
- **KI** (141): `ki_protokoll` (Limit, Gesprächsfehler, gescheiterte eigene Geschichten), `ki_status()`, Hinweis an Tommi bei Sperre oder 3+ Fehlern in 24 Std. (höchstens alle 12 Std.).
- **Abläufe**: Fehler in `tick_fehler`.
