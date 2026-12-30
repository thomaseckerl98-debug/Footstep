// Zwanzig weitere Minispiel-Arten – jede mit eigener Mechanik. Eingebunden in minigames.js.
const el = (tag, cls, txt) => { const e = document.createElement(tag); if (cls) e.className = cls; if (txt != null) e.textContent = txt; return e; };
const rnd = (a, b) => a + Math.random() * (b - a);
const ri = (a, b) => Math.floor(rnd(a, b + 1));
const pick = (a) => a[Math.floor(Math.random() * a.length)];
const shuffle = (a) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
function onKey(ctx, fn, typ = 'keydown') { const k = (e) => { if (!ctx.cleanups.done) fn(e); }; window.addEventListener(typ, k); ctx.cleanups.push(() => window.removeEventListener(typ, k)); }
function loop(ctx, fn) { let id, last = performance.now(); const f = (t) => { if (ctx.cleanups.done) return; const dt = Math.min(0.05, (t - last) / 1000); last = t; if (fn(dt * (ctx.tempo || 1), t) !== false && !ctx.cleanups.done) id = requestAnimationFrame(f); }; id = requestAnimationFrame(f); ctx.cleanups.push(() => cancelAnimationFrame(id)); }
const spaeter = (ctx, ms, fn) => { const id = setTimeout(() => { if (!ctx.cleanups.done) fn(); }, ms); ctx.cleanups.push(() => clearTimeout(id)); };
const warte = (ctx, ms) => new Promise((r) => spaeter(ctx, ms, r));
const herzen = (n) => (n > 0 ? '♥'.repeat(n) : '');
const knopf = (txt, fn, cls = 'px-btn mg-main') => { const b = el('button', cls, txt); b.onpointerdown = (e) => { e.preventDefault(); fn(); }; return b; };
const ZAHL = ['null', 'eins', 'zwei', 'drei', 'vier', 'fünf', 'sechs', 'sieben', 'acht', 'neun', 'zehn', 'elf', 'zwölf'];

/* ───────── Themen (Bild, Texte, Inhalte) ───────── */
export const THEMEN2 = {
  // abwechseln
  melken: { titel: 'Die Kuh melken', hilfe: 'Immer abwechselnd links und rechts – gleichmäßig, nicht hastig, nicht stocken.', bild: '🐄', links: '◀ links', rechts: 'rechts ▶', treffer: 'Ein sauberer Strahl.', ok: 'Der Eimer ist voll.', fehl: 'Die Kuh tritt nach dem Eimer.' },
  pumpe: { titel: 'Am Brunnen pumpen', hilfe: 'Hebel hoch, Hebel runter – im gleichmäßigen Wechsel.', bild: '🪣', links: '▲ hoch', rechts: 'runter ▼', treffer: 'Wasser schwappt.', ok: 'Der Trog ist voll.', fehl: 'Die Pumpe zieht nur noch Luft.' },
  saege: { titel: 'Die Zweimannsäge', hilfe: 'Ziehen, dann loslassen und den anderen ziehen lassen – immer im Wechsel.', bild: '🪚', links: '◀ ziehen', rechts: 'nachgeben ▶', treffer: 'Die Säge frisst sich durch.', ok: 'Der Stamm ist durch.', fehl: 'Das Sägeblatt verklemmt sich.' },
  // halten
  blasebalg: { titel: 'Die Glut halten', hilfe: 'Halte „Pumpen“ gedrückt, damit die Glut steigt, lass los, damit sie sinkt. Bleib im hellen Feld.', knopf: 'Pumpen', bild: '🔥' },
  kessel: { titel: 'Den Sud köcheln', hilfe: 'Leg nach, solange es zu kalt ist – sonst kocht der Kessel über. Bleib im hellen Feld.', knopf: 'Nachlegen', bild: '🍲' },
  rauch: { titel: 'Die Bienen beruhigen', hilfe: 'Gib Rauch, aber nicht zu viel – die Bienen sollen ruhig werden, nicht fliehen.', knopf: 'Rauch geben', bild: '🐝' },
  // werfen
  hufeisen: { titel: 'Hufeisenwerfen', hilfe: 'Stell den Winkel mit ▲ ▼ ein, halte „Ausholen“ und lass im richtigen Moment los.', ding: 'Ω', ziel: '🪵', knopf: 'Ausholen' },
  sack: { titel: 'Säcke auf den Wagen', hilfe: 'Winkel einstellen, Schwung holen, loslassen – der Sack soll auf der Ladefläche landen.', ding: '🎒', ziel: '🛒', knopf: 'Schwung holen' },
  seil: { titel: 'Das Seil über den Ast', hilfe: 'Winkel einstellen, ausholen, loslassen – das Seilende soll über den Ast fallen.', ding: '🪢', ziel: '🌳', knopf: 'Ausholen' },
  // knoten (Reaktion)
  knoten: { titel: 'Knoten binden', hilfe: 'Drück die Richtung, die erscheint – schnell, bevor die Zeit abläuft.', namen: { '←': 'links herum', '→': 'rechts herum', '↑': 'durchziehen', '↓': 'festziehen' }, ok: 'Der Knoten hält.' },
  klettern: { titel: 'Die Felswand hinauf', hilfe: 'Greif dorthin, wo der nächste Halt ist – schnell, die Arme werden müde.', namen: { '←': 'linke Hand', '→': 'rechte Hand', '↑': 'hochziehen', '↓': 'Fuß setzen' }, ok: 'Oben. Die Arme zittern.' },
  fechten: { titel: 'Übungskampf', hilfe: 'Pariere in die Richtung, aus der der Hieb kommt.', namen: { '←': 'Parade links', '→': 'Parade rechts', '↑': 'Hoch decken', '↓': 'Tief decken' }, ok: 'Kein Hieb kam durch.' },
  // sortieren
  ernte: { titel: 'Die Ernte sortieren', hilfe: 'Lies genau: Gutes in den Korb, Verdorbenes auf den Kompost.', links: { name: 'Korb', dinge: ['🍎 roter Apfel', '🍐 reife Birne', '🥕 feste Möhre', '🧅 Zwiebel', '🥔 Kartoffel', '🍎 gelber Apfel'] }, rechts: { name: 'Kompost', dinge: ['🍎 Apfel mit Wurm', '🍐 faule Birne', '🥕 schimmlige Möhre', '🥔 grüne Kartoffel', '🧅 matschige Zwiebel', '🍎 Fallobst, braun'] } },
  fang: { titel: 'Den Fang sortieren', hilfe: 'Große Fische behalten, kleine und Laichfische zurück ins Wasser.', links: { name: 'Behalten', dinge: ['großer Hecht', 'dicker Karpfen', 'Forelle, armlang', 'fette Schleie', 'großer Barsch'] }, rechts: { name: 'Zurück', dinge: ['kleiner Hecht', 'Barsch, fingerlang', 'Forelle mit Laich', 'junge Schleie', 'winziger Karpfen'] } },
  brennholz: { titel: 'Brennholz sortieren', hilfe: 'Trockenes Holz zum Ofen, frisches erst zum Trocknen.', links: { name: 'Zum Ofen', dinge: ['trockene Buche', 'abgelagerte Eiche', 'trockene Birke', 'alte Esche', 'graues Scheit'] }, rechts: { name: 'Zum Trocknen', dinge: ['frische Buche', 'nasse Eiche', 'grüne Birke', 'Fichte, harzig frisch', 'Scheit mit Saft'] } },
  // zählen
  schafe: { titel: 'Schafe zählen', hilfe: 'Zähl die Schafe, die vorbeilaufen – die Ziegen nicht.', ziel: ['🐑', 'Schafe'], falsch: ['🐐', 'Ziegen'] },
  enten: { titel: 'Enten zählen', hilfe: 'Zähl die Enten auf dem Weg zum Teich – nicht die Hühner.', ziel: ['🦆', 'Enten'], falsch: ['🐓', 'Hühner'] },
  // rechnen
  markt: { titel: 'Die Marktrechnung', hilfe: 'Rechne schnell und richtig – der Händler wartet nicht ewig.' },
  zoll: { titel: 'Den Zoll berechnen', hilfe: 'Fässer, Wagen, Torgeld – was muss der Fuhrmann zahlen?' },
  lager: { titel: 'Das Lagerbuch', hilfe: 'Was kam, was ging, was bleibt? Rechne nach.' },
  // rinne
  rinne: { titel: 'Das Wasser umleiten', hilfe: 'Dreh die Rinnen, bis das Wasser von links bis zum Ziel rechts fließt.' },
  wetter: { titel: 'Frische Luft im Stollen', hilfe: 'Dreh die Holzschächte, bis die Luft vom Eingang bis zum Ort vor Kopf zieht.' },
  // laternen
  laternen: { titel: 'Die Laternen am Fest', hilfe: 'Jede Laterne schaltet auch ihre Nachbarn um. Zünde alle an.', an: '🏮' },
  fackeln: { titel: 'Die Fackeln im Gang', hilfe: 'Jede Fackel lässt auch die Nachbarn auflodern oder verlöschen. Alle sollen brennen.', an: '🔥' },
  // veränderung
  vorrat: { titel: 'Wer war in der Vorratskammer?', hilfe: 'Präg dir die Kammer ein. Dann such, was sich verändert hat.', dinge: ['🧀', '🍞', '🥩', '🍎', '🧅', '🥕', '🍯', '🥚', '🐟', '🍷', '🧂', '🌰', '🥔', '🍐', '🥖', '🫙'] },
  stube: { titel: 'Die Stube des Toten', hilfe: 'Merk dir genau, was wo liegt. Was ist danach anders?', dinge: ['🕯️', '📜', '🗝️', '🪶', '🧪', '📕', '🔪', '🪙', '🪞', '⌛', '🧶', '🍷', '🥄', '🪵', '🧺', '🔔'] },
  werkstatt: { titel: 'In der Werkstatt', hilfe: 'Präg dir das Werkzeug ein. Was fehlt oder ist neu?', dinge: ['🔨', '🪚', '🪓', '🔧', '⛏️', '🪝', '🧰', '🪵', '🧱', '🔩', '⚙️', '🪜', '🗜️', '📏', '🧲', '🪣'] },
  // fallobst
  aepfel: { titel: 'Äpfel auffangen', hilfe: 'Fang die Äpfel mit dem Korb – aber nicht die Wespen.', gut: '🍎', schlecht: '🐝', korb: '🧺' },
  eier: { titel: 'Eier aus dem Nest', hilfe: 'Fang die Eier, die aus dem Nest kullern – keine Steine.', gut: '🥚', schlecht: '🪨', korb: '🧺' },
  // reflex
  duell: { titel: 'Wer zieht schneller?', hilfe: 'Warte auf das Zeichen – dann sofort! Wer zu früh zieht, verliert die Runde.', warten: ['🤺', 'Lauern …'], jetzt: ['⚔️', 'JETZT!'], knopf: 'Ziehen' },
  fliege: { titel: 'Die Fliege', hilfe: 'Warte, bis sie sich setzt – dann schlag zu.', warten: ['🪰', 'Sie summt herum …'], jetzt: ['🪰', 'Sie sitzt!'], knopf: 'Zuschlagen' },
  forelle: { titel: 'Forellen greifen', hilfe: 'Die Hand ruhig im Wasser – und erst zugreifen, wenn der Fisch darüber steht.', warten: ['🌊', 'Ruhig …'], jetzt: ['🐟', 'Jetzt!'], knopf: 'Greifen' },
  // armdrücken
  armdruecken: { titel: 'Armdrücken', hilfe: 'Drück so schnell du kannst – dein Gegenüber gibt nicht auf.', gegner: 'der Schmied', knopf: 'Drücken!' },
  tauziehen: { titel: 'Tauziehen am Fest', hilfe: 'Zieh, zieh, zieh! Die andere Mannschaft hält dagegen.', gegner: 'die andere Seite', knopf: 'Ziehen!' },
  karren: { titel: 'Der Karren steckt fest', hilfe: 'Schieb mit aller Kraft – der Schlamm zieht ihn zurück.', gegner: 'der Schlamm', knopf: 'Schieben!' },
  // rätsel
  raetsel: { titel: 'Der Rätselmann', hilfe: 'Er stellt dir Rätsel. Denk nach – geraten wird nicht belohnt.' },
  // steinchen
  steinchen: { titel: 'Steinchen nehmen', hilfe: 'Nehmt abwechselnd 1, 2 oder 3 Steine. Wer den letzten nehmen muss, verliert.', stein: '●' },
  hoelzchen: { titel: 'Hölzchen ziehen', hilfe: 'Zieht abwechselnd 1, 2 oder 3 Hölzchen. Wer das letzte zieht, zahlt die Runde.', stein: '|' },
  // schatten
  dammer: { titel: 'Im Dämmerlicht', hilfe: 'Etwas huscht am Waldrand vorbei. Was war das?', dinge: [['🦌', 'Hirsch'], ['🐗', 'Keiler'], ['🦊', 'Fuchs'], ['🐺', 'Wolf'], ['🐻', 'Bär'], ['🐇', 'Hase'], ['🦡', 'Dachs'], ['🦔', 'Igel'], ['🐿️', 'Eichhörnchen'], ['🐄', 'Kuh'], ['🐐', 'Ziege'], ['🐎', 'Pferd']] },
  voegel: { titel: 'Vögel am Himmel', hilfe: 'Nur der Umriss gegen das Licht – welcher Vogel ist das?', dinge: [['🦉', 'Eule'], ['🦅', 'Adler'], ['🦆', 'Ente'], ['🐓', 'Hahn'], ['🦢', 'Schwan'], ['🐦', 'Sperling'], ['🕊️', 'Taube'], ['🦩', 'Reiher']] },
  // suchen
  schatz: { titel: 'Der vergrabene Beutel', hilfe: 'Grab an einer Stelle. Die Erde verrät, ob du nah dran bist: kalt, lau, warm, heiß.', ding: '💰' },
  ring: { titel: 'Der Ring im Heu', hilfe: 'Such im Heu. Je näher, desto wärmer – findest du ihn rechtzeitig?', ding: '💍' },
  // höher/tiefer
  karten: { titel: 'Höher oder tiefer?', hilfe: 'Rate, ob die nächste Karte höher oder tiefer ist.' },
  // weben
  weben: { titel: 'Am Webstuhl', hilfe: 'Präg dir das Muster ein und web es nach.', farbe: '#b84a3a' },
  beet: { titel: 'Das Beet anlegen', hilfe: 'Merk dir, wo gesät werden soll, und setz die Saat genau dorthin.', farbe: '#5a8a3a' },
  // planke
  planke: { titel: 'Über den Graben', einheit: 'Gräben', hilfe: 'Halte gedrückt, damit das Brett wächst. Lass los – es soll genau bis zum nächsten Ufer reichen.', knopf: 'Brett' },
  stange: { titel: 'Die Spalte im Fels', einheit: 'Spalten', hilfe: 'Halte gedrückt, um die Stange auszufahren, und lass sie über die Spalte fallen.', knopf: 'Stange' },
};
export const SPIEL2 = {
  melken: 'abwechseln', pumpe: 'abwechseln', saege: 'abwechseln', blasebalg: 'halten', kessel: 'halten', rauch: 'halten',
  hufeisen: 'werfen', sack: 'werfen', seil: 'werfen', knoten: 'reaktion', klettern: 'reaktion', fechten: 'reaktion',
  ernte: 'sortieren', fang: 'sortieren', brennholz: 'sortieren', schafe: 'zaehlen', enten: 'zaehlen', markt: 'rechnen', zoll: 'rechnen', lager: 'rechnen',
  rinne: 'rinne', wetter: 'rinne', laternen: 'laternen', fackeln: 'laternen', vorrat: 'veraenderung', stube: 'veraenderung', werkstatt: 'veraenderung',
  aepfel: 'fallobst', eier: 'fallobst', duell: 'reflex', fliege: 'reflex', forelle: 'reflex', armdruecken: 'kraft', tauziehen: 'kraft', karren: 'kraft',
  raetsel: 'raetsel', steinchen: 'steinchen', hoelzchen: 'steinchen', dammer: 'schatten', voegel: 'schatten', schatz: 'suchen', ring: 'suchen',
  karten: 'hoeher', weben: 'weben', beet: 'weben', planke: 'planke', stange: 'planke',
};
export const ART2 = { abwechseln: 'melken', halten: 'blasebalg', werfen: 'hufeisen', reaktion: 'knoten', sortieren: 'ernte', zaehlen: 'schafe', rechnen: 'markt', rinne: 'rinne', laternen: 'laternen', veraenderung: 'vorrat', fallobst: 'aepfel', reflex: 'duell', kraft: 'armdruecken', raetsel: 'raetsel', steinchen: 'steinchen', schatten: 'dammer', suchen: 'schatz', hoeher: 'karten', weben: 'weben', planke: 'planke' };

/* ───────── Erklärungen ───────── */
export const ERK2 = {
  abwechseln: ['Drück abwechselnd links und rechts (oder ← →).', 'Gleichmäßig zählt: zweimal dieselbe Seite, zu hastig oder zu lange Pause kostet ein Herz.', 'Ist der Balken voll, hast du es geschafft.'],
  halten: ['Halte den Knopf (oder die Leertaste) gedrückt: der Pegel steigt. Loslassen: er sinkt.', 'Das helle Feld wandert langsam. Bleib mit dem Pegel darin.', 'Solange du drin bist, füllt sich der Balken.'],
  werfen: ['Mit ▲ ▼ stellst du den Wurfwinkel ein.', 'Halte „Ausholen“ – die Kraft schwillt an und ab. Lass im richtigen Moment los.', 'Triff das Ziel oft genug.'],
  reaktion: ['Ein Pfeil erscheint.', 'Drück dieselbe Richtung (Knopf oder Pfeiltaste), bevor der Balken leer ist.', 'Falsch oder zu langsam kostet ein Herz.'],
  sortieren: ['Ein Ding nach dem anderen erscheint.', 'Lies genau und schick es nach links oder rechts (Knopf oder ← →).', 'Wartest du zu lange oder irrst dich, kostet das ein Herz.'],
  zaehlen: ['Tiere laufen schnell vorbei.', 'Zähl nur die gesuchten – die anderen nicht.', 'Danach wählst du die richtige Zahl.'],
  rechnen: ['Eine Rechenaufgabe aus dem Alltag.', 'Wähle die richtige Antwort, bevor die Zeit um ist.'],
  rinne: ['Tipp ein Teil an, um es zu drehen.', 'Das Wasser fließt von links durch alle verbundenen Teile.', 'Erreicht es das Ziel rechts, hast du es geschafft.'],
  laternen: ['Tipp eine Laterne an: sie und ihre direkten Nachbarn wechseln zwischen an und aus.', 'Bring alle zum Leuchten – mit wenigen Zügen.'],
  veraenderung: ['Präg dir das Bild ein.', 'Kurz wird es verdeckt – dann ist eine Sache anders.', 'Tipp an, was sich verändert hat.'],
  fallobst: ['Bewege den Korb mit ◀ ▶.', 'Fang das Gute auf, weich dem Schlechten aus.', 'Lässt du zu viel fallen, ist es vorbei.'],
  reflex: ['Warte auf das Zeichen.', 'Dann sofort drücken (oder Leertaste)!', 'Zu früh – die Runde ist verloren. Zwei von drei Runden musst du gewinnen.'],
  kraft: ['Drück den Knopf so schnell du kannst (oder hämmere die Leertaste).', 'Dein Gegenüber drückt dagegen – manchmal mit einem Ruck.', 'Bring den Zeiger ganz auf deine Seite.'],
  raetsel: ['Ein Rätsel, vier Antworten.', 'Denk nach und wähle – geraten wird selten belohnt.'],
  steinchen: ['Ihr nehmt abwechselnd 1, 2 oder 3.', 'Wer das letzte nehmen muss, verliert.', 'Tipp: Wer es schafft, dem anderen genau eins übrig zu lassen, gewinnt.'],
  schatten: ['Du siehst nur einen Umriss.', 'Wähle, was es ist, bevor die Zeit um ist.'],
  suchen: ['Tipp ein Feld an, um dort zu suchen.', 'Die Farbe verrät die Nähe: kalt, lau, warm, heiß.', 'Finde es, bevor die Versuche aus sind.'],
  hoeher: ['Eine Karte liegt offen (1 bis 12).', 'Rate, ob die nächste höher oder tiefer ist.', 'Liegst du oft genug richtig, gewinnst du.'],
  weben: ['Ein Muster wird kurz gezeigt.', 'Tipp die Felder an, um es nachzubilden. „Ansehen“ zeigt es noch einmal – nur selten.', 'Dann „Fertig“.'],
  planke: ['Halte den Knopf (oder die Leertaste): das Brett wächst nach oben.', 'Lass los – es kippt über den Graben.', 'Zu kurz oder zu lang, und du fällst.'],
};

/* ───────── Vorschau-Animationen ───────── */
function demoLoop(lebt, fn) { const t0 = performance.now(); const f = (t) => { if (!lebt()) return; fn(Math.max(0, (t - t0) / 1000)); requestAnimationFrame(f); }; requestAnimationFrame(f); }
const fing = () => el('div', 'mg-demo-finger', '👆');
export const DEMO2 = {
  abwechseln(d, lebt) { const r = el('div', 'mg-demo-zeile'); const a = el('span', 'mg-demo-taste', '◀'), b = el('span', 'mg-demo-taste', '▶'); const pg = el('div', 'mg-prog'), pi = el('span'); pg.append(pi); r.append(a, b); d.append(r, pg);
    demoLoop(lebt, (t) => { const s = Math.floor(t * 2.2) % 2; a.classList.toggle('an', s === 0); b.classList.toggle('an', s === 1); pi.style.width = ((t * 12) % 100) + '%'; }); },
  halten(d, lebt) { const r = el('div', 'mg-reel klein'), z = el('div', 'mg-zone'), m = el('div', 'mg-marker v'); r.append(z, m); const f = fing(); d.append(r, f); z.style.bottom = '45%'; z.style.height = '25%';
    demoLoop(lebt, (t) => { const y = 0.55 + Math.sin(t * 1.5) * 0.18; m.style.bottom = y * 100 + '%'; f.classList.toggle('tipp', Math.cos(t * 1.5) > 0); }); },
  werfen(d, lebt) { const f = el('div', 'mg-wurf klein'), ding = el('div', 'mg-wurf-ding', 'Ω'), ziel = el('div', 'mg-wurf-ziel', '🪵'); ziel.style.left = '72%'; f.append(ziel, ding); d.append(f);
    demoLoop(lebt, (t) => { const u = (t % 1.6) / 1.2; if (u > 1) { ding.style.left = '72%'; ding.style.bottom = '6px'; return; } ding.style.left = (8 + u * 64) + '%'; ding.style.bottom = (6 + 4 * 50 * u * (1 - u)) + 'px'; }); },
  reaktion(d, lebt) { const p = el('div', 'mg-pfeil-gross', '←'); const pg = el('div', 'mg-prog'), pi = el('span'); pg.append(pi); d.append(p, pg);
    demoLoop(lebt, (t) => { const i = Math.floor(t / 1.2); p.textContent = '←↑→↓'[i % 4]; pi.style.width = (100 - ((t % 1.2) / 1.2) * 100) + '%'; }); },
  sortieren(d, lebt) { const k = el('div', 'mg-sort-karte', ''); const r = el('div', 'mg-demo-zeile small'); r.innerHTML = '<span>◀ Korb</span><span>Kompost ▶</span>'; d.append(k, r); const s = [['🍎 roter Apfel', '◀'], ['🍐 faule Birne', '▶'], ['🥕 feste Möhre', '◀']];
    demoLoop(lebt, (t) => { const i = Math.floor(t / 1.3) % 3; k.textContent = s[i][0]; k.style.transform = (t % 1.3) > 0.9 ? `translateX(${s[i][1] === '◀' ? -40 : 40}px)` : ''; }); },
  zaehlen(d, lebt) { const w = el('div', 'mg-weide klein'); d.append(w); const tiere = [0, 0.4, 0.9, 1.3].map((o, i) => { const e = el('span', 'mg-weide-tier', i === 2 ? '🐐' : '🐑'); e.style.top = (20 + (i % 2) * 30) + '%'; w.append(e); return [e, o]; });
    demoLoop(lebt, (t) => { tiere.forEach(([e, o]) => { e.style.left = (((t * 0.35 + o * 0.3) % 1.2) * 100 - 10) + '%'; }); }); },
  rechnen(d, lebt) { const b = el('div', 'small'); d.append(b); demoLoop(lebt, (t) => { const i = Math.floor(t / 1.6) % 2; b.innerHTML = i ? '2 Brot zu je 3 Kupfer und 1 Käse zu 5 = <b>11 Kupfer</b>' : '2 Brot zu je 3 Kupfer und 1 Käse zu 5 = ?'; }); },
  rinne(d, lebt) { const g = el('div', 'mg-rohr-grid'); g.style.gridTemplateColumns = 'repeat(3, 30px)'; d.append(g); const m = [10, 12, 0, 0, 3, 10, 0, 0, 0]; const zellen = m.map((x) => { const c = el('div', 'mg-rohr'); g.append(c); return c; });
    demoLoop(lebt, (t) => { const fertig = Math.floor(t / 1.4) % 2; zellen.forEach((c, i) => { const mk = i === 4 && !fertig ? 6 : m[i]; c.className = 'mg-rohr' + (mk && (fertig || i < 2) ? ' nass' : ''); c.innerHTML = rohrArme(mk); }); }); },
  laternen(d, lebt) { const g = el('div', 'mg-lat-grid'); g.style.gridTemplateColumns = 'repeat(3, 30px)'; d.append(g); const c = Array.from({ length: 9 }, () => { const x = el('div', 'mg-lat'); g.append(x); return x; });
    demoLoop(lebt, (t) => { const fertig = Math.floor(t / 1.4) % 2; c.forEach((x, i) => { const an = fertig || ![1, 3, 4, 5, 7].includes(i); x.classList.toggle('an', an); x.textContent = an ? '🏮' : ''; }); }); },
  veraenderung(d, lebt) { const g = el('div', 'mg-grid'); d.append(g); const c = ['🧀', '🍞', '🍎', '🥕', '🍯', '🥚'].map((s) => { const x = el('div', 'mg-cell', s); g.append(x); return x; });
    demoLoop(lebt, (t) => { const ph = t % 4; c.forEach((x, i) => { x.textContent = ph > 1.6 && ph < 2.2 ? '?' : (ph >= 2.2 && i === 2 ? '🍐' : ['🧀', '🍞', '🍎', '🥕', '🍯', '🥚'][i]); x.classList.toggle('ok', ph > 3.2 && i === 2); }); }); },
  fallobst(d, lebt) { const f = el('div', 'mg-obst klein'); const k = el('div', 'mg-obst-korb', '🧺'), a = el('div', 'mg-obst-ding', '🍎'); f.append(a, k); d.append(f);
    demoLoop(lebt, (t) => { const u = (t * 0.6) % 1; a.style.top = u * 90 + '%'; a.style.left = '70%'; k.style.left = (u > 0.4 ? 70 : 30) + '%'; }); },
  reflex(d, lebt) { const b = el('div', 'mg-reflex klein'); const f = fing(); d.append(b, f); demoLoop(lebt, (t) => { const ph = t % 3; const jetzt = ph > 2 && ph < 2.6; b.textContent = jetzt ? '⚔️ JETZT!' : '🤺 Lauern …'; b.classList.toggle('jetzt', jetzt); f.classList.toggle('tipp', jetzt && ph > 2.1); }); },
  kraft(d, lebt) { const bar = el('div', 'mg-bar'), m = el('div', 'mg-marker'), mitte = el('div', 'mg-mitte'); bar.append(mitte, m); const f = fing(); d.append(bar, f); demoLoop(lebt, (t) => { m.style.left = (50 + Math.sin(t * 0.8) * 30 + Math.sin(t * 9) * 2) + '%'; f.classList.toggle('tipp', Math.floor(t * 8) % 2 === 0); }); },
  raetsel(d, lebt) { const b = el('div', 'small'); d.append(b); demoLoop(lebt, (t) => { const i = Math.floor(t / 1.8) % 2; b.innerHTML = '„Je länger es steht, desto kürzer wird es.“<br>' + (i ? '<b>✓ Eine Kerze</b>' : 'Ein Baum · Eine Kerze · Ein Turm · Ein Zaun'); }); },
  steinchen(d, lebt) { const b = el('div', 'mg-stein-reihe'); d.append(b); demoLoop(lebt, (t) => { const i = Math.floor(t / 1.1) % 5; const n = [7, 5, 4, 1, 1][i]; b.innerHTML = '●'.repeat(n) + `<div class="small">${['Du nimmst 2 …', 'Er nimmt 1 …', 'Du nimmst 3 …', 'Nur noch einer – den muss er nehmen.', ''][i]}</div>`; }); },
  schatten(d, lebt) { const b = el('div', 'mg-big schatten', '🦊'); const s = el('div', 'small'); d.append(b, s); demoLoop(lebt, (t) => { const i = Math.floor(t / 1.6) % 2; b.classList.toggle('schatten', !i); s.textContent = i ? 'Fuchs!' : 'Hirsch · Fuchs · Wolf · Hase'; }); },
  suchen(d, lebt) { const g = el('div', 'mg-such-grid'); g.style.gridTemplateColumns = 'repeat(4, 22px)'; d.append(g); const c = Array.from({ length: 16 }, () => { const x = el('div', 'mg-such'); g.append(x); return x; }); const zuege = [[0, 'kalt'], [10, 'warm'], [14, 'heiss'], [15, 'fund']];
    demoLoop(lebt, (t) => { const n = Math.floor(t / 0.9) % 6; c.forEach((x) => { x.className = 'mg-such'; x.textContent = ''; }); zuege.slice(0, n).forEach(([i, k]) => { c[i].classList.add(k); if (k === 'fund') c[i].textContent = '💰'; }); }); },
  hoeher(d, lebt) { const b = el('div', 'mg-karte-gross klein'); const s = el('div', 'small'); d.append(b, s); demoLoop(lebt, (t) => { const i = Math.floor(t / 1.3) % 3; b.textContent = ['3', '3', '9'][i]; s.textContent = ['Eine 3 liegt …', '… also: höher!', 'Eine 9 – richtig.'][i]; }); },
  weben(d, lebt) { const g = el('div', 'mg-web-grid'); g.style.gridTemplateColumns = 'repeat(3, 24px)'; d.append(g); const ziel = [1, 0, 1, 0, 1, 0, 1, 0, 1]; const c = ziel.map(() => { const x = el('div', 'mg-web'); g.append(x); return x; });
    demoLoop(lebt, (t) => { const ph = t % 5; c.forEach((x, i) => x.classList.toggle('an', ph < 1.4 ? !!ziel[i] : ph < 1.8 ? false : (ziel[i] && i <= (ph - 1.8) * 3))); }); },
  planke(d, lebt) { const f = el('div', 'mg-planke klein'); const a = el('div', 'mg-ufer'), b = el('div', 'mg-ufer'), p = el('div', 'mg-brett'); a.style.cssText = 'left:0;width:30%'; b.style.cssText = 'left:62%;width:25%'; p.style.left = '30%'; f.append(a, b, p); d.append(f);
    demoLoop(lebt, (t) => { const ph = t % 3; if (ph < 1.2) { p.style.transform = 'rotate(0deg)'; p.style.height = (ph / 1.2) * 70 + 'px'; } else p.style.transform = 'rotate(90deg)'; }); },
};

/* ───────── Hilfen ───────── */
// Rinnen: Verbindungen als Bitmaske N=1, O=2, S=4, W=8
function rohrArme(m) { return (m & 1 ? '<i class="n"></i>' : '') + (m & 2 ? '<i class="o"></i>' : '') + (m & 4 ? '<i class="s"></i>' : '') + (m & 8 ? '<i class="w"></i>' : '') + (m ? '<i class="m"></i>' : ''); }
const dreh = (m) => ((m << 1) | (m >> 3)) & 15;

/* ───────── Die Spiele ───────── */
export const GAMES2 = {
  // 1) Abwechseln: links, rechts, links, rechts – gleichmäßig
  abwechseln(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const bild = el('div', 'mg-big', T.bild || '🐄'), pg = el('div', 'mg-prog'), pgi = el('span'), info = el('div', 'mg-pins'); pg.append(pgi); stage.append(bild, pg, info);
    const ziel = 14 + 5 * schwer, maxF = Math.max(2, 5 - schwer), zeit = 14 + 3 * schwer;
    let voll = 0, fehler = 0, letzte = null, tLetzt = 0, t = 0;
    const zeichne = () => { pgi.style.width = Math.min(1, voll / ziel) * 100 + '%'; info.textContent = `${herzen(maxF - fehler)}   ·   noch ${Math.max(0, Math.ceil(zeit - t))} Sek.`; };
    const fehl = (m) => { fehler++; voll = Math.max(0, voll - 2); status.textContent = m; bild.classList.add('wackel'); spaeter(ctx, 220, () => bild.classList.remove('wackel')); zeichne(); if (fehler >= maxF) finish(false, T.fehl || 'Daneben.'); };
    const zug = (s) => {
      if (ctx.cleanups.done) return;
      if (letzte === s) return fehl('Immer abwechselnd!');
      if (letzte !== null && t - tLetzt < 0.13) return fehl('Zu hastig.');
      letzte = s; tLetzt = t; voll++; status.textContent = T.treffer || 'Gut so.'; bild.classList.toggle('kipp', s === 1); zeichne();
      if (voll >= ziel) finish(true, T.ok || 'Geschafft.');
    };
    btns.append(knopf(T.links || '◀ links', () => zug(0)), knopf(T.rechts || 'rechts ▶', () => zug(1)), ctx.give);
    onKey(ctx, (e) => { if (e.repeat) return; if (['ArrowLeft', 'KeyA', 'ArrowUp'].includes(e.code)) { e.preventDefault(); zug(0); } if (['ArrowRight', 'KeyD', 'ArrowDown'].includes(e.code)) { e.preventDefault(); zug(1); } });
    status.textContent = 'Los – gleichmäßig.'; zeichne();
    loop(ctx, (dt) => {
      t += dt;
      if (letzte !== null && t - tLetzt > 1.3) { letzte = null; tLetzt = t; fehl('Nicht aufhören – im Fluss bleiben!'); }
      if (t >= zeit) { finish(voll >= ziel, voll >= ziel ? T.ok : 'Die Zeit ist um.'); return false; }
      zeichne();
    });
  },

  // 2) Halten: Pegel im wandernden Feld halten
  halten(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const wrap = el('div', 'mg-halten'), reel = el('div', 'mg-reel'), z = el('div', 'mg-zone'), m = el('div', 'mg-marker v'), bild = el('div', 'mg-big', T.bild || '🔥');
    reel.append(z, m); wrap.append(reel, bild); const pg = el('div', 'mg-prog'), pgi = el('span'); pg.append(pgi); stage.append(wrap, pg);
    const need = 6 + 2 * schwer, limit = need * 2.4 + 4, w = 0.3 - 0.05 * schwer;
    let y = 0.25, v = 0, an = false, prog = 0, t = 0;
    const b = el('button', 'px-btn mg-main', T.knopf || 'Halten');
    b.onpointerdown = (e) => { e.preventDefault(); an = true; b.classList.add('gedrueckt'); };
    const los = () => { an = false; b.classList.remove('gedrueckt'); };
    b.onpointerup = los; b.onpointerleave = los; b.onpointercancel = los; btns.append(b, ctx.give);
    onKey(ctx, (e) => { if (e.code === 'Space') { e.preventDefault(); an = true; } });
    onKey(ctx, (e) => { if (e.code === 'Space') { e.preventDefault(); an = false; } }, 'keyup');
    status.textContent = 'Halten – und wieder loslassen.';
    loop(ctx, (dt) => {
      t += dt; v += (an ? 1.7 : -1.2) * dt; v *= Math.pow(0.3, dt); y += v * dt;
      if (y < 0) { y = 0; v = 0; } if (y > 1) { y = 1; v = 0; }
      const zc = 0.5 + 0.26 * Math.sin(t * (0.45 + 0.15 * schwer)) + 0.07 * Math.sin(t * 1.9), z0 = Math.max(0, zc - w / 2);
      z.style.bottom = z0 * 100 + '%'; z.style.height = w * 100 + '%'; m.style.bottom = y * 100 + '%';
      const drin = y >= z0 && y <= z0 + w; z.classList.toggle('treffer', drin);
      prog = Math.max(0, Math.min(1, prog + (drin ? dt / need : -dt / (need * 2.5)))); pgi.style.width = prog * 100 + '%';
      bild.style.transform = `scale(${0.8 + y * 0.5})`;
      status.textContent = drin ? 'Genau so.' : y < z0 ? 'Zu wenig …' : 'Zu viel!';
      if (prog >= 1) { finish(true, 'Gleichmäßig gehalten.'); return false; }
      if (t > limit) { finish(false, 'Es wollte nicht gelingen.'); return false; }
    });
  },

  // 3) Werfen: Winkel + Kraft
  werfen(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const feld = el('div', 'mg-wurf'), ding = el('div', 'mg-wurf-ding', T.ding || 'Ω'), ziel = el('div', 'mg-wurf-ziel', T.ziel || '🪵'), linie = el('div', 'mg-wurf-linie'), zone = el('div', 'mg-wurf-zone');
    feld.append(zone, ziel, linie, ding); const kraft = el('div', 'mg-bar'), km = el('div', 'mg-marker'); kraft.append(km); const info = el('div', 'mg-pins'); stage.append(feld, kraft, info);
    const wuerfe = schwer >= 3 ? 5 : 4, need = schwer >= 3 ? 3 : 2, breite = 0.13 - 0.025 * schwer;
    let winkel = 45, laden = false, p = 0, pt = 0, geworfen = 0, treffer = 0, flug = null, zx = 0.6;
    const neuesZiel = () => { zx = rnd(0.42, 0.88); ziel.style.left = zx * 100 + '%'; zone.style.left = (zx - breite / 2) * 100 + '%'; zone.style.width = breite * 100 + '%'; };
    const zeichne = () => { linie.style.transform = `rotate(${-winkel}deg)`; info.textContent = `Winkel: ${winkel}°   ·   Würfe: ${'●'.repeat(wuerfe - geworfen)}   ·   Treffer: ${treffer} von ${need}`; };
    neuesZiel(); zeichne(); ding.style.left = '6%'; ding.style.bottom = '8px';
    const L = knopf('▲ steiler', () => { if (!flug) { winkel = Math.min(75, winkel + 5); zeichne(); } }, 'px-btn mg-pfeil'), R = knopf('▼ flacher', () => { if (!flug) { winkel = Math.max(15, winkel - 5); zeichne(); } }, 'px-btn mg-pfeil');
    const W = el('button', 'px-btn mg-main', T.knopf || 'Ausholen');
    const start = () => { if (flug || geworfen >= wuerfe) return; laden = true; pt = 0; };
    const loslassen = () => { if (!laden) return; laden = false; geworfen++; const weite = p * Math.sin((2 * winkel * Math.PI) / 180) * 0.92; flug = { u: 0, weite, hoch: weite * Math.tan((winkel * Math.PI) / 180) / 4 }; };
    W.onpointerdown = (e) => { e.preventDefault(); start(); }; W.onpointerup = loslassen; W.onpointerleave = loslassen; btns.append(L, W, R, ctx.give);
    onKey(ctx, (e) => { if (e.code === 'ArrowUp' || e.code === 'ArrowLeft') { e.preventDefault(); L.onpointerdown(e); } if (e.code === 'ArrowDown' || e.code === 'ArrowRight') { e.preventDefault(); R.onpointerdown(e); } if (e.code === 'Space' && !e.repeat) { e.preventDefault(); start(); } });
    onKey(ctx, (e) => { if (e.code === 'Space') { e.preventDefault(); loslassen(); } }, 'keyup');
    status.textContent = 'Winkel wählen, dann ausholen.';
    loop(ctx, (dt) => {
      if (laden) { pt += dt * (0.75 + 0.2 * schwer); p = 1 - Math.abs(1 - (pt % 2)); km.style.left = p * 100 + '%'; }
      if (flug) {
        flug.u += dt / 0.9; const u = Math.min(1, flug.u), x = 0.06 + flug.weite * u;
        ding.style.left = x * 100 + '%'; ding.style.bottom = (8 + Math.min(110, 4 * flug.hoch * 150 * u * (1 - u))) + 'px';
        if (u >= 1) {
          const ok = Math.abs(x - zx) <= breite / 2; if (ok) treffer++;
          status.textContent = ok ? 'Treffer!' : x < zx ? 'Zu kurz.' : 'Zu weit.';
          flug = null; zeichne();
          if (treffer >= need) { finish(true, 'Sauber geworfen.'); return false; }
          if (wuerfe - geworfen < need - treffer) { finish(false, 'Keine Würfe mehr.'); return false; }
          spaeter(ctx, 650, () => { ding.style.left = '6%'; ding.style.bottom = '8px'; if (ok) neuesZiel(); });
        }
      }
    });
  },

  // 4) Reaktion: Richtung nachdrücken
  reaktion(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const pf = el('div', 'mg-pfeil-gross', '…'), name = el('div', 'mg-pfeil-name small', ''), pg = el('div', 'mg-prog'), pgi = el('span'), info = el('div', 'mg-pins'); pg.append(pgi); stage.append(pf, name, pg, info);
    const N = 8 + 2 * schwer, maxF = Math.max(1, 4 - schwer), fenster = 1.7 - 0.3 * schwer; const DIR = ['←', '↑', '→', '↓'];
    let soll = null, rest = 0, ok = 0, fehler = 0, pause = 0.8;
    const zeichne = () => { info.textContent = `${ok} von ${N}   ·   ${herzen(maxF - fehler)}`; };
    const naechster = () => { soll = pick(DIR); rest = fenster * (1 - ok * 0.025); pf.textContent = soll; pf.className = 'mg-pfeil-gross an'; name.textContent = T.namen?.[soll] || ''; };
    const druecke = (d) => {
      if (!soll) return;
      if (d === soll) { ok++; status.textContent = 'Gut!'; pf.className = 'mg-pfeil-gross ok'; } else { fehler++; status.textContent = 'Falsch!'; pf.className = 'mg-pfeil-gross bad'; }
      soll = null; pause = 0.32; zeichne();
      if (ok >= N) finish(true, T.ok || 'Geschafft.'); else if (fehler >= maxF) finish(false, 'Zu viele Fehler.');
    };
    btns.append(...DIR.map((d) => knopf(d, () => druecke(d), 'px-btn mg-pfeil')), ctx.give);
    onKey(ctx, (e) => { const d = { ArrowLeft: '←', KeyA: '←', ArrowUp: '↑', KeyW: '↑', ArrowRight: '→', KeyD: '→', ArrowDown: '↓', KeyS: '↓' }[e.code]; if (d && !e.repeat) { e.preventDefault(); druecke(d); } });
    zeichne(); status.textContent = 'Achtung …';
    loop(ctx, (dt) => {
      if (soll) { rest -= dt; pgi.style.width = Math.max(0, rest / fenster) * 100 + '%'; if (rest <= 0) { fehler++; soll = null; pause = 0.4; pf.className = 'mg-pfeil-gross bad'; status.textContent = 'Zu langsam!'; zeichne(); if (fehler >= maxF) { finish(false, 'Zu langsam.'); return false; } } }
      else { pause -= dt; if (pause <= 0) naechster(); }
    });
  },

  // 5) Sortieren: links oder rechts
  sortieren(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const Lk = T.links || THEMEN2.ernte.links, Rk = T.rechts || THEMEN2.ernte.rechts;
    const karte = el('div', 'mg-sort-karte', ''), pg = el('div', 'mg-prog'), pgi = el('span'), info = el('div', 'mg-pins'); pg.append(pgi); stage.append(karte, pg, info);
    const N = 12 + 3 * schwer, maxF = Math.max(1, 4 - schwer), zeit = 3 - 0.55 * schwer;
    let n = 0, fehler = 0, akt = null, rest = 0;
    const zeichne = () => { info.textContent = `${n} von ${N}   ·   ${herzen(maxF - fehler)}`; };
    const neu = () => { const seite = Math.random() < 0.5 ? 0 : 1; akt = { seite, text: pick((seite ? Rk : Lk).dinge) }; karte.textContent = akt.text; karte.style.transform = ''; karte.className = 'mg-sort-karte'; rest = zeit; };
    const wahl = (s) => {
      if (!akt) return;
      const ok = s === akt.seite; karte.style.transform = `translateX(${s ? 60 : -60}px)`; karte.className = 'mg-sort-karte ' + (ok ? 'ok' : 'bad');
      if (ok) { n++; status.textContent = 'Richtig.'; } else { fehler++; status.textContent = `Falsch – das gehört ${akt.seite ? 'nach rechts' : 'nach links'}.`; }
      akt = null; zeichne();
      if (n >= N) return finish(true, 'Alles sortiert.'); if (fehler >= maxF) return finish(false, 'Zu viel durcheinandergebracht.');
      spaeter(ctx, 260, neu);
    };
    btns.append(knopf('◀ ' + Lk.name, () => wahl(0)), knopf(Rk.name + ' ▶', () => wahl(1)), ctx.give);
    onKey(ctx, (e) => { if (e.repeat) return; if (e.code === 'ArrowLeft' || e.code === 'KeyA') { e.preventDefault(); wahl(0); } if (e.code === 'ArrowRight' || e.code === 'KeyD') { e.preventDefault(); wahl(1); } });
    zeichne(); neu();
    loop(ctx, (dt) => { if (!akt) return; rest -= dt; pgi.style.width = Math.max(0, rest / zeit) * 100 + '%'; if (rest <= 0) { fehler++; status.textContent = 'Zu langsam.'; akt = null; zeichne(); if (fehler >= maxF) { finish(false, 'Zu langsam.'); return false; } spaeter(ctx, 200, neu); } });
  },

  // 6) Zählen: Tiere laufen vorbei
  zaehlen(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const [zE, zN] = T.ziel || ['🐑', 'Schafe'], [fE, fN] = T.falsch || ['🐐', 'Ziegen'];
    const weide = el('div', 'mg-weide'), wahlen = el('div', 'mg-grid'), info = el('div', 'mg-pins'); stage.append(weide, wahlen, info); btns.append(ctx.give);
    const runden = 3, need = 2; let runde = 0, gut = 0;
    const zeichne = () => { info.textContent = `Runde ${Math.min(runden, runde + 1)} von ${runden}   ·   richtig: ${gut}`; };
    const spiele = async () => {
      wahlen.innerHTML = ''; zeichne(); status.textContent = `Zähl die ${zN}${schwer > 1 ? ` – nicht die ${fN}` : ''}.`;
      await warte(ctx, 700);
      const dauer = 4 + schwer * 1.4; let t = 0, zahl = 0; const tiere = [];
      await new Promise((fertig) => {
        let next = 0;
        loop(ctx, (dt) => {
          t += dt;
          if (t < dauer && t > next) {
            const echt = schwer === 1 || Math.random() < 0.68, e = el('span', 'mg-weide-tier', echt ? zE : fE);
            if (echt) zahl++; e.style.top = rnd(8, 72) + '%'; weide.append(e); tiere.push({ e, x: -0.1, v: rnd(0.32, 0.5) + 0.06 * schwer });
            next = t + rnd(0.28, 0.75) / (0.8 + 0.2 * schwer);
          }
          for (let i = tiere.length - 1; i >= 0; i--) { const a = tiere[i]; a.x += a.v * dt; a.e.style.left = a.x * 100 + '%'; if (a.x > 1.1) { a.e.remove(); tiere.splice(i, 1); } }
          if (t >= dauer && !tiere.length) { fertig(); return false; }
        });
      });
      if (ctx.cleanups.done) return;
      status.textContent = `Wie viele ${zN} waren es?`;
      const opts = shuffle([...new Set([zahl, zahl + 1, Math.max(0, zahl - 1), zahl + 2, Math.max(0, zahl - 2)])].slice(0, 4));
      if (!opts.includes(zahl)) opts[0] = zahl;
      shuffle(opts).forEach((o) => { const b = el('button', 'mg-cell', String(o)); b.onclick = () => {
        [...wahlen.children].forEach((c) => { c.disabled = true; if (+c.textContent === zahl) c.classList.add('ok'); }); if (o !== zahl) b.classList.add('bad');
        if (o === zahl) gut++; runde++; status.textContent = o === zahl ? 'Genau.' : `Es waren ${zahl}.`;
        if (gut >= need) return finish(true, 'Gut gezählt.'); if (runde - gut > runden - need) return finish(false, 'Verzählt.');
        spaeter(ctx, 1100, spiele);
      }; wahlen.append(b); });
    };
    spiele();
  },

  // 7) Rechnen
  rechnen(ctx) {
    const { stage, status, btns, schwer, thema, finish } = ctx;
    const frage = el('div', 'mg-rechnen'), wahlen = el('div', 'mg-grid'), pg = el('div', 'mg-prog'), pgi = el('span'), info = el('div', 'mg-pins'); pg.append(pgi); stage.append(frage, pg, wahlen, info); btns.append(ctx.give);
    const ges = schwer >= 3 ? 4 : 3, maxF = 1, zeit = 20 - 4 * schwer;
    let n = 0, gut = 0, rest = 0, offen = false, aktLsg = 0;
    const WAREN = [['Brote', 'Brot', 2], ['Käselaibe', 'Käselaib', 5], ['Krüge Bier', 'Krug Bier', 3], ['Würste', 'Wurst', 4], ['Säcke Mehl', 'Sack Mehl', 6]];
    const aufgabe = () => {
      if (thema === 'zoll') { const f = ri(2, 4 + schwer), z = ri(2, 4), tor = ri(1, 5); return [`Ein Fuhrwerk mit ${f} Fässern. Je Fass ${z} Kupfer Zoll, dazu ${tor} Kupfer Torgeld. Was zahlt der Fuhrmann?`, f * z + tor]; }
      if (thema === 'lager') { const a = ri(12, 30), b = ri(3, 12), c = ri(4, 15); return schwer >= 2 ? [`Im Lager liegen ${a} Säcke. ${b} werden gebracht, ${c} verkauft, und ein Drittel des Rests geht an den Grafen – aufgerundet. Wie viele bleiben?`, (a + b - c) - Math.ceil((a + b - c) / 3)] : [`Im Lager liegen ${a} Säcke. ${b} werden gebracht, ${c} verkauft. Wie viele bleiben?`, a + b - c]; }
      const [w1, w2] = shuffle(WAREN).slice(0, 2), m1 = ri(1, 3), m2 = ri(1, 3), s = m1 * w1[2] + m2 * w2[2];
      const t = `${m1} ${m1 > 1 ? w1[0] : w1[1]} zu je ${w1[2]} Kupfer und ${m2} ${m2 > 1 ? w2[0] : w2[1]} zu je ${w2[2]}`;
      if (schwer >= 2) { const bez = Math.ceil((s + 1) / 10) * 10; return [`${t}. Der Kunde zahlt mit ${bez} Kupfer. Wie viel bekommt er zurück?`, bez - s]; }
      return [`${t}. Was kostet das zusammen?`, s];
    };
    const neu = () => {
      const [txt, lsg] = aufgabe(); aktLsg = lsg; frage.textContent = txt; wahlen.innerHTML = ''; rest = zeit; offen = true;
      const opts = new Set([lsg]); while (opts.size < 4) { const d = ri(1, 5) * (Math.random() < 0.5 ? -1 : 1); if (lsg + d >= 0) opts.add(lsg + d); }
      shuffle([...opts]).forEach((o) => { const b = el('button', 'mg-cell', String(o)); b.onclick = () => antwort(o, lsg, b); wahlen.append(b); });
      info.textContent = `Aufgabe ${n + 1} von ${ges}`;
    };
    const antwort = (o, lsg, b) => {
      if (!offen) return; offen = false; n++;
      [...wahlen.children].forEach((c) => { c.disabled = true; if (+c.textContent === lsg) c.classList.add('ok'); });
      if (o === lsg) { gut++; status.textContent = 'Stimmt.'; } else { if (b) b.classList.add('bad'); status.textContent = `Richtig wäre ${lsg}.`; }
      if (n - gut > maxF) return finish(false, 'Verrechnet.'); if (n >= ges) return finish(true, 'Alles richtig gerechnet.');
      spaeter(ctx, 1200, neu);
    };
    neu();
    loop(ctx, (dt) => { if (!offen) return; rest -= dt; pgi.style.width = Math.max(0, rest / zeit) * 100 + '%'; if (rest <= 0) antwort(null, aktLsg, null); });
  },

  // 8) Rinnen drehen
  rinne(ctx) {
    const { stage, status, btns, schwer, finish } = ctx;
    const n = schwer === 1 ? 3 : schwer === 2 ? 4 : 5; let m, ziel, r0;
    // Weg erzeugen (zufällig, ohne sich selbst zu kreuzen)
    for (let versuch = 0; versuch < 200; versuch++) {
      m = Array(n * n).fill(0); r0 = ri(0, n - 1); let x = 0, y = r0, rein = 8; const besucht = new Set([`${x},${y}`]); let ok = false;
      for (let schritt = 0; schritt < n * n * 2; schritt++) {
        const wege = []; if (x === n - 1 && Math.random() < 0.5) { m[y * n + x] = rein | 2; ziel = y; ok = true; break; }
        if (x < n - 1 && !besucht.has(`${x + 1},${y}`)) wege.push([1, 0, 2, 8], [1, 0, 2, 8]);
        if (y > 0 && !besucht.has(`${x},${y - 1}`)) wege.push([0, -1, 1, 4]); if (y < n - 1 && !besucht.has(`${x},${y + 1}`)) wege.push([0, 1, 4, 1]);
        if (!wege.length) { if (x === n - 1) { m[y * n + x] = rein | 2; ziel = y; ok = true; } break; }
        const [dx, dy, aus, gegen] = pick(wege); m[y * n + x] = rein | aus; x += dx; y += dy; rein = gegen; besucht.add(`${x},${y}`);
      }
      if (ok && besucht.size >= n + 1) break;
    }
    const loesung = m.slice();
    for (let i = 0; i < m.length; i++) { if (!m[i]) m[i] = pick([5, 10, 3, 6, 12, 9]); const k = ri(1, 3); for (let j = 0; j < k; j++) m[i] = dreh(m[i]); }
    const grid = el('div', 'mg-rohr-grid'); grid.style.gridTemplateColumns = `repeat(${n}, 1fr)`; const wrap = el('div', 'mg-rohr-wrap'); const ein = el('div', 'mg-rohr-ein', '💧'), aus = el('div', 'mg-rohr-aus', '⌂');
    wrap.append(ein, grid, aus); stage.append(wrap); const info = el('div', 'mg-pins'); stage.append(info); btns.append(ctx.give);
    ein.style.top = ((r0 + 0.5) / n) * 100 + '%'; aus.style.top = ((ziel + 0.5) / n) * 100 + '%';
    const zellen = m.map((_, i) => { const c = el('button', 'mg-rohr'); c.onclick = () => { m[i] = dreh(m[i]); pruefe(); }; grid.append(c); return c; });
    const pruefe = () => {
      const nass = new Set(); const q = []; if (m[r0 * n] & 8) { nass.add(r0 * n); q.push(r0 * n); }
      while (q.length) { const i = q.pop(), x = i % n, y = Math.floor(i / n); for (const [b, dx, dy, g] of [[1, 0, -1, 4], [2, 1, 0, 8], [4, 0, 1, 1], [8, -1, 0, 2]]) { const nx = x + dx, ny = y + dy, j = ny * n + nx; if (m[i] & b && nx >= 0 && nx < n && ny >= 0 && ny < n && m[j] & g && !nass.has(j)) { nass.add(j); q.push(j); } } }
      zellen.forEach((c, i) => { c.innerHTML = rohrArme(m[i]); c.classList.toggle('nass', nass.has(i)); });
      if (nass.has(ziel * n + n - 1) && m[ziel * n + n - 1] & 2) { aus.classList.add('ok'); finish(true, 'Es fließt!'); }
    };
    if (loesung.every((x, i) => x === m[i])) m[0] = dreh(m[0]);
    pruefe(); let rest = 40 + 15 * (3 - schwer) + n * 4; status.textContent = 'Tipp Teile an, um sie zu drehen.';
    loop(ctx, (dt) => { rest -= dt; info.textContent = `noch ${Math.ceil(rest)} Sek.`; if (rest <= 0) { finish(false, 'Die Zeit ist um – das Wasser versickert.'); return false; } });
  },

  // 9) Laternen (alle an)
  laternen(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const n = schwer === 1 ? 3 : 4, an = Array(n * n).fill(true); const kipp = (i) => { const x = i % n, y = Math.floor(i / n); for (const [dx, dy] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = x + dx, ny = y + dy; if (nx >= 0 && nx < n && ny >= 0 && ny < n) an[ny * n + nx] = !an[ny * n + nx]; } };
    const k = 2 + schwer; shuffle([...Array(n * n).keys()]).slice(0, k).forEach(kipp); if (an.every(Boolean)) kipp(0);
    let zuege = k + 6 - schwer; const grid = el('div', 'mg-lat-grid'); grid.style.gridTemplateColumns = `repeat(${n}, 1fr)`; const info = el('div', 'mg-pins'); stage.append(grid, info); btns.append(ctx.give);
    const zellen = an.map((_, i) => { const c = el('button', 'mg-lat'); c.onclick = () => { if (zuege <= 0) return; kipp(i); zuege--; zeichne(); if (an.every(Boolean)) finish(true, 'Alles leuchtet.'); else if (zuege <= 0) finish(false, 'Keine Züge mehr.'); }; grid.append(c); return c; });
    const zeichne = () => { zellen.forEach((c, i) => { c.classList.toggle('an', an[i]); c.textContent = an[i] ? T.an || '🏮' : ''; }); info.textContent = `Züge übrig: ${zuege}`; };
    zeichne(); status.textContent = 'Bring alle zum Leuchten.';
  },

  // 10) Was hat sich verändert?
  veraenderung(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const pool = T.dinge || THEMEN2.vorrat.dinge, anz = schwer === 1 ? 6 : schwer === 2 ? 9 : 12;
    const grid = el('div', 'mg-grid'); grid.style.gridTemplateColumns = `repeat(${anz > 9 ? 4 : 3}, 1fr)`; const info = el('div', 'mg-pins'); stage.append(grid, info); btns.append(ctx.give);
    const runden = 3, need = 2; let runde = 0, gut = 0;
    const spiele = async () => {
      info.textContent = `Runde ${runde + 1} von ${runden}   ·   richtig: ${gut}`;
      const bild = shuffle(pool).slice(0, anz), rest = pool.filter((x) => !bild.includes(x)), idx = ri(0, anz - 1);
      grid.innerHTML = ''; const zellen = bild.map((s) => { const c = el('button', 'mg-cell gross', s); c.disabled = true; grid.append(c); return c; });
      status.textContent = 'Präg es dir ein …'; await warte(ctx, 3600 - 600 * schwer + anz * 150);
      zellen.forEach((c) => { c.textContent = '·'; }); status.textContent = '…'; await warte(ctx, 900);
      bild[idx] = pick(rest); zellen.forEach((c, i) => { c.textContent = bild[i]; c.disabled = false; c.onclick = () => {
        zellen.forEach((z) => { z.disabled = true; }); zellen[idx].classList.add('ok'); if (i !== idx) c.classList.add('bad');
        if (i === idx) gut++; runde++; status.textContent = i === idx ? 'Genau das.' : 'Nein – das hier war anders.';
        if (gut >= need) return finish(true, 'Dir entgeht nichts.'); if (runde - gut > runden - need) return finish(false, 'Es ist dir entgangen.');
        spaeter(ctx, 1200, spiele);
      }; });
      status.textContent = 'Was ist anders?';
    };
    spiele();
  },

  // 11) Auffangen
  fallobst(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const f = el('div', 'mg-obst'), korb = el('div', 'mg-obst-korb', T.korb || '🧺'); f.append(korb); const info = el('div', 'mg-pins'); stage.append(f, info);
    const need = 10 + 3 * schwer, maxMiss = 6 - schwer, leben = Math.max(1, 4 - schwer); let spur = 2, got = 0, miss = 0, aua = 0, t = 0, next = 0.5; const dinge = [];
    const setz = () => { korb.style.left = (10 + spur * 20) + '%'; info.textContent = `${T.gut || '🍎'} ${got} von ${need}   ·   fallen gelassen: ${miss}/${maxMiss}   ·   ${herzen(leben - aua)}`; };
    const L = knopf('◀', () => { spur = Math.max(0, spur - 1); setz(); }), R = knopf('▶', () => { spur = Math.min(4, spur + 1); setz(); }); btns.append(L, R, ctx.give);
    onKey(ctx, (e) => { if (e.code === 'ArrowLeft' || e.code === 'KeyA') { e.preventDefault(); spur = Math.max(0, spur - 1); setz(); } if (e.code === 'ArrowRight' || e.code === 'KeyD') { e.preventDefault(); spur = Math.min(4, spur + 1); setz(); } });
    setz(); status.textContent = 'Fang auf!';
    loop(ctx, (dt) => {
      t += dt;
      if (t > next) { const gut = Math.random() < 0.75 - 0.05 * schwer, e = el('div', 'mg-obst-ding', gut ? T.gut || '🍎' : T.schlecht || '🐝'), s = ri(0, 4); e.style.left = (10 + s * 20) + '%'; f.append(e); dinge.push({ e, s, y: -0.08, gut, v: rnd(0.38, 0.55) + 0.08 * schwer + t * 0.006 }); next = t + rnd(0.45, 0.9) / (0.85 + 0.15 * schwer); }
      for (let i = dinge.length - 1; i >= 0; i--) {
        const d = dinge[i]; d.y += d.v * dt; d.e.style.top = d.y * 100 + '%';
        if (d.y > 0.8 && d.y < 0.95 && d.s === spur && !d.weg) { d.weg = true; d.e.remove(); dinge.splice(i, 1); if (d.gut) { got++; status.textContent = 'Gefangen.'; } else { aua++; status.textContent = 'Autsch!'; } setz(); continue; }
        if (d.y > 1.02) { if (d.gut) { miss++; setz(); } d.e.remove(); dinge.splice(i, 1); }
      }
      if (got >= need) { finish(true, 'Der Korb ist voll.'); return false; }
      if (miss >= maxMiss || aua >= leben) { finish(false, aua >= leben ? 'Genug gestochen für heute.' : 'Zu viel ist heruntergefallen.'); return false; }
    });
  },

  // 12) Reflex: auf das Zeichen warten
  reflex(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const b = el('div', 'mg-reflex'), info = el('div', 'mg-pins'); stage.append(b, info);
    const runden = 3, need = 2, fenster = 0.62 - 0.11 * schwer; let runde = 0, gut = 0, zustand = 'pause', t = 0, ab = 0;
    const [wE, wT] = T.warten || ['🤺', 'Lauern …'], [jE, jT] = T.jetzt || ['⚔️', 'JETZT!'];
    const zeichne = () => { info.textContent = `Runde ${Math.min(runden, runde + 1)} von ${runden}   ·   gewonnen: ${gut}`; };
    const start = () => { zustand = 'warte'; t = 0; ab = rnd(1.1, 3.6); b.textContent = `${wE} ${wT}`; b.className = 'mg-reflex'; status.textContent = 'Warte …'; zeichne(); };
    const ende = (ok, msg) => { zustand = 'pause'; runde++; if (ok) gut++; status.textContent = msg; zeichne(); if (gut >= need) return finish(true, 'Schneller als jeder andere.'); if (runde - gut > runden - need) return finish(false, 'Zu langsam – oder zu ungeduldig.'); spaeter(ctx, 1100, start); };
    const druck = () => { if (zustand === 'warte') { b.className = 'mg-reflex bad'; ende(false, 'Zu früh!'); } else if (zustand === 'jetzt') { const ms = Math.round(t * 1000); b.className = 'mg-reflex ok'; ende(true, `Schnell! (${ms} ms)`); } };
    btns.append(knopf(T.knopf || 'Jetzt!', druck), ctx.give);
    onKey(ctx, (e) => { if ((e.code === 'Space' || e.code === 'Enter') && !e.repeat) { e.preventDefault(); druck(); } });
    start();
    loop(ctx, (dt) => {
      t += dt;
      if (zustand === 'warte' && t >= ab) { zustand = 'jetzt'; t = 0; b.textContent = `${jE} ${jT}`; b.className = 'mg-reflex jetzt'; }
      else if (zustand === 'jetzt' && t > fenster) { b.className = 'mg-reflex bad'; ende(false, 'Zu langsam.'); }
    });
  },

  // 13) Kraft: Knopf hämmern gegen Widerstand
  kraft(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const bar = el('div', 'mg-bar kraft'), m = el('div', 'mg-marker'), mitte = el('div', 'mg-mitte'); bar.append(mitte, m);
    const seiten = el('div', 'mg-demo-zeile small'); seiten.innerHTML = `<span>${(T.gegner || 'Gegner').replace(/^./, (c) => c.toUpperCase())}</span><span>Du</span>`; const info = el('div', 'mg-pins'); stage.append(seiten, bar, info);
    let p = 0.5, t = 0, ruck = 0; const zeit = 25, schub = 0.05 - 0.005 * schwer;
    const druck = () => { if (ctx.cleanups.done) return; p = Math.min(1, p + schub); m.style.left = p * 100 + '%'; m.classList.add('stoss'); spaeter(ctx, 60, () => m.classList.remove('stoss')); if (p >= 1) finish(true, 'Gewonnen – mit letzter Kraft.'); };
    btns.append(knopf(T.knopf || 'Drücken!', druck), ctx.give);
    onKey(ctx, (e) => { if ((e.code === 'Space' || e.code === 'Enter') && !e.repeat) { e.preventDefault(); druck(); } });
    status.textContent = 'Los!';
    loop(ctx, (dt) => {
      t += dt; ruck -= dt; const gegen = 0.12 + 0.04 * schwer + t * 0.003 + (ruck > 0 ? 0.2 : 0);
      if (ruck < -rnd(2, 4)) { ruck = 0.5; status.textContent = `${(T.gegner || 'Er').replace(/^./, (c) => c.toUpperCase())} legt nach!`; }
      p -= gegen * dt; m.style.left = p * 100 + '%'; info.textContent = `noch ${Math.max(0, Math.ceil(zeit - t))} Sek.`;
      if (p >= 1) { finish(true, 'Gewonnen – mit letzter Kraft.'); return false; }
      if (p <= 0) { finish(false, 'Überwältigt.'); return false; }
      if (t >= zeit) { finish(p > 0.5, p > 0.5 ? 'Knapp, aber gewonnen.' : 'Die Kraft reicht nicht.'); return false; }
    });
  },

  // 14) Rätsel
  raetsel(ctx) {
    const { stage, status, btns, schwer, finish } = ctx;
    const POOL = [
      ['Je mehr man davon wegnimmt, desto größer wird es.', 'Ein Loch', ['Ein Berg', 'Ein Feuer', 'Ein Schatten']],
      ['Es hat Zähne und beißt doch nicht.', 'Ein Kamm', ['Ein Hund', 'Ein Fisch', 'Ein Messer']],
      ['Es läuft und läuft und hat doch keine Füße.', 'Ein Bach', ['Ein Stein', 'Ein Baum', 'Ein Haus']],
      ['Wer es macht, verkauft es. Wer es kauft, braucht es nicht. Wer es braucht, sieht es nicht.', 'Ein Sarg', ['Ein Bett', 'Ein Brot', 'Ein Mantel']],
      ['Ich habe Städte, aber keine Häuser, Flüsse, aber kein Wasser, Wälder, aber keine Bäume.', 'Eine Karte', ['Ein Traum', 'Ein Lied', 'Ein Gemälde']],
      ['Je länger es steht, desto kürzer wird es.', 'Eine Kerze', ['Ein Baum', 'Ein Turm', 'Ein Zaun']],
      ['Was wird nass, während es trocknet?', 'Ein Tuch', ['Ein Feld', 'Ein Fluss', 'Ein Fass']],
      ['Es hat ein Auge und sieht doch nichts.', 'Eine Nadel', ['Ein Fisch', 'Ein Wurm', 'Ein Stein']],
      ['Man wirft es weg, wenn man es braucht, und holt es ein, wenn man es nicht mehr braucht.', 'Ein Anker', ['Ein Ball', 'Ein Seil', 'Ein Eimer']],
      ['Es gehört dir, und doch gebrauchen es andere öfter als du.', 'Dein Name', ['Dein Haus', 'Dein Messer', 'Dein Pferd']],
      ['Ich bin leichter als eine Feder, und doch kann der Stärkste mich nicht lange halten.', 'Der Atem', ['Ein Blatt', 'Ein Funke', 'Ein Haar']],
      ['Ohne Flügel fliegt es, ohne Augen weint es.', 'Eine Wolke', ['Ein Vogel', 'Ein Pfeil', 'Ein Blatt']],
      ['Je mehr davon da ist, desto weniger siehst du.', 'Die Dunkelheit', ['Das Gold', 'Die Freunde', 'Die Sorgen']],
      ['Es hat einen Hals, aber keinen Kopf, und trägt doch einen Hut aus Kork.', 'Eine Flasche', ['Ein Hemd', 'Ein Pilz', 'Ein Krug ohne Henkel']],
      ['Vorne hat es einen Rücken, hinten einen Bauch, und in der Mitte ist es offen.', 'Ein Buch', ['Ein Schiff', 'Ein Sack', 'Ein Stuhl']],
    ];
    const ges = schwer >= 3 ? 3 : 2, maxF = schwer === 1 ? 1 : 0; const fragen = shuffle(POOL).slice(0, ges);
    const box = el('div', 'mg-rechnen'), wahlen = el('div', 'mg-grid zwei'), info = el('div', 'mg-pins'); stage.append(box, wahlen, info); btns.append(ctx.give);
    let n = 0, fehler = 0;
    const neu = () => {
      const [frage, lsg, falsch] = fragen[n]; box.textContent = `„${frage}“`; wahlen.innerHTML = ''; info.textContent = `Rätsel ${n + 1} von ${ges}`; status.textContent = 'Was ist das?';
      shuffle([lsg, ...falsch]).forEach((o) => { const b = el('button', 'mg-cell', o); b.onclick = () => {
        [...wahlen.children].forEach((c) => { c.disabled = true; if (c.textContent === lsg) c.classList.add('ok'); }); n++;
        if (o === lsg) status.textContent = 'Er nickt anerkennend.'; else { fehler++; b.classList.add('bad'); status.textContent = `„${lsg}“, sagt er und grinst.`; }
        if (fehler > maxF) return finish(false, 'Er lacht dich aus.'); if (n >= ges) return finish(true, 'Er verneigt sich vor dir.');
        spaeter(ctx, 1500, neu);
      }; wahlen.append(b); });
    };
    neu();
  },

  // 15) Steinchen nehmen (wer den letzten nimmt, verliert)
  steinchen(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const reihe = el('div', 'mg-stein-reihe'), info = el('div', 'mg-pins'); stage.append(reihe, info);
    const stein = T.stein || '●', klug = 0.35 + 0.22 * schwer; let rest = 0, partie = 0, sieg = 0, amZug = false;
    const k = [1, 2, 3].map((x) => { const b = knopf(`${x} nehmen`, () => nimm(x)); return b; }); btns.append(...k, ctx.give);
    const zeichne = () => { reihe.textContent = stein.repeat(rest); info.textContent = `Partie ${partie + 1} von 3   ·   gewonnen: ${sieg}   ·   noch ${rest}`; k.forEach((b, i) => { b.disabled = !amZug || i + 1 > rest; }); };
    const neu = () => { do { rest = ri(11, 17); } while (rest % 4 === 1); amZug = true; status.textContent = 'Du fängst an.'; zeichne(); };
    const vorbei = (duVerlierst) => { partie++; if (!duVerlierst) sieg++; status.textContent = duVerlierst ? 'Du musstest das letzte nehmen.' : 'Er muss das letzte nehmen – gewonnen!'; amZug = false; zeichne();
      if (sieg >= 2) return finish(true, 'Du hast ihn durchschaut.'); if (partie - sieg >= 2) return finish(false, 'Er war gerissener.'); spaeter(ctx, 1300, neu); };
    const nimm = (x) => {
      if (!amZug || x > rest) return; rest -= x; amZug = false; zeichne();
      if (rest === 0) return vorbei(true);
      if (rest === 1) { spaeter(ctx, 600, () => { rest = 0; zeichne(); vorbei(false); }); return; }
      status.textContent = 'Er überlegt …';
      spaeter(ctx, 750, () => {
        let z = (rest - 1) % 4; if (!z || Math.random() > klug) z = ri(1, Math.min(3, rest)); z = Math.min(z, rest);
        rest -= z; status.textContent = `Er nimmt ${ZAHL[z]}.`; if (rest === 0) return vorbei(false); amZug = true; zeichne();
      });
    };
    neu();
  },

  // 16) Schatten erkennen
  schatten(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const pool = T.dinge || THEMEN2.dammer.dinge, runden = 5, need = schwer === 1 ? 3 : 4, zeit = 9 - 1.5 * schwer;
    const bild = el('div', 'mg-big schatten'), pg = el('div', 'mg-prog'), pgi = el('span'), wahlen = el('div', 'mg-grid zwei'), info = el('div', 'mg-pins'); pg.append(pgi); stage.append(bild, pg, wahlen, info); btns.append(ctx.give);
    let n = 0, gut = 0, rest = 0, offen = false, lsg = null; const reihe = shuffle(pool);
    const antwort = (o, b) => {
      if (!offen) return; offen = false; n++; bild.classList.remove('schatten');
      [...wahlen.children].forEach((c) => { c.disabled = true; if (c.textContent === lsg[1]) c.classList.add('ok'); });
      if (o === lsg[1]) { gut++; status.textContent = 'Richtig erkannt.'; } else { if (b) b.classList.add('bad'); status.textContent = `Das war ${/e$/.test(lsg[1]) ? 'eine' : 'ein'} ${lsg[1]}.`; }
      if (gut >= need) return finish(true, 'Scharfe Augen.'); if (n - gut > runden - need) return finish(false, 'Das Licht war zu schlecht.');
      spaeter(ctx, 1100, neu);
    };
    const neu = () => {
      lsg = reihe[n % reihe.length]; bild.textContent = lsg[0]; bild.className = 'mg-big schatten'; wahlen.innerHTML = ''; rest = zeit; offen = true;
      shuffle([lsg[1], ...shuffle(pool.filter((x) => x !== lsg).map((x) => x[1])).slice(0, 3)]).forEach((o) => { const b = el('button', 'mg-cell', o); b.onclick = () => antwort(o, b); wahlen.append(b); });
      info.textContent = `${n + 1} von ${runden}   ·   richtig: ${gut}`; status.textContent = 'Was ist das?';
    };
    neu();
    loop(ctx, (dt) => { if (!offen) return; rest -= dt; pgi.style.width = Math.max(0, rest / zeit) * 100 + '%'; if (rest <= 0) antwort(null, null); });
  },

  // 17) Suchen: heiß oder kalt
  suchen(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const n = schwer >= 3 ? 6 : 5, ziel = ri(0, n * n - 1), zx = ziel % n, zy = Math.floor(ziel / n); let versuche = 7 - schwer + (n - 5);
    const grid = el('div', 'mg-such-grid'); grid.style.gridTemplateColumns = `repeat(${n}, 1fr)`; const info = el('div', 'mg-pins'); stage.append(grid, info); btns.append(ctx.give);
    const WORT = { heiss: 'Heiß!', warm: 'Warm.', lau: 'Lau.', kalt: 'Kalt.' };
    const zeichne = () => { info.textContent = `Versuche: ${'●'.repeat(Math.max(0, versuche))}`; };
    for (let i = 0; i < n * n; i++) {
      const c = el('button', 'mg-such'); c.onclick = () => {
        if (c.disabled || versuche <= 0) return; c.disabled = true; versuche--;
        const d = Math.abs((i % n) - zx) + Math.abs(Math.floor(i / n) - zy);
        if (d === 0) { c.classList.add('fund'); c.textContent = T.ding || '💰'; zeichne(); return finish(true, 'Gefunden!'); }
        const k = d === 1 ? 'heiss' : d === 2 ? 'warm' : d <= 4 ? 'lau' : 'kalt'; c.classList.add(k); status.textContent = WORT[k]; zeichne();
        if (versuche <= 0) { grid.children[ziel].classList.add('fund'); grid.children[ziel].textContent = T.ding || '💰'; finish(false, 'Da lag es. Knapp vorbei.'); }
      }; grid.append(c);
    }
    zeichne(); status.textContent = 'Wo fängst du an?';
  },

  // 18) Höher oder tiefer
  hoeher(ctx) {
    const { stage, status, btns, schwer, finish } = ctx;
    const karte = el('div', 'mg-karte-gross'), info = el('div', 'mg-pins'); stage.append(karte, info);
    const zuege = 6 + schwer, need = 3 + schwer; let akt = ri(1, 12), n = 0, gut = 0;
    const zeichne = () => { karte.textContent = String(akt); info.textContent = `Runde ${Math.min(zuege, n + 1)} von ${zuege}   ·   richtig: ${gut} von ${need}`; };
    const rate = (hoch) => {
      if (n >= zuege) return; let neu; do { neu = ri(1, 12); } while (neu === akt);
      const ok = hoch ? neu > akt : neu < akt; n++; if (ok) gut++; status.textContent = `${neu} – ${ok ? 'richtig!' : 'daneben.'}`; akt = neu;
      karte.className = 'mg-karte-gross ' + (ok ? 'ok' : 'bad'); spaeter(ctx, 300, () => { karte.className = 'mg-karte-gross'; }); zeichne();
      if (gut >= need) return finish(true, 'Das Glück ist mit dir.'); if (zuege - n < need - gut) return finish(false, 'Heute nicht dein Abend.');
    };
    btns.append(knopf('▲ Höher', () => rate(true)), knopf('▼ Tiefer', () => rate(false)), ctx.give);
    onKey(ctx, (e) => { if (e.repeat) return; if (e.code === 'ArrowUp') { e.preventDefault(); rate(true); } if (e.code === 'ArrowDown') { e.preventDefault(); rate(false); } });
    zeichne(); status.textContent = 'Höher oder tiefer?';
  },

  // 19) Muster nachweben
  weben(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const n = schwer === 1 ? 3 : 4, muster = Array.from({ length: n * n }, () => Math.random() < 0.45); if (muster.filter(Boolean).length < 3) muster[0] = muster[n + 1] = muster[n * n - 1] = true;
    const meins = Array(n * n).fill(false); let blicke = 3 - schwer, zeigt = false;
    const grid = el('div', 'mg-web-grid gross'); grid.style.gridTemplateColumns = `repeat(${n}, 1fr)`; grid.style.setProperty('--web', T.farbe || '#b84a3a'); const info = el('div', 'mg-pins'); stage.append(grid, info);
    const zellen = meins.map((_, i) => { const c = el('button', 'mg-web'); c.onclick = () => { if (zeigt) return; meins[i] = !meins[i]; zeichne(); }; grid.append(c); return c; });
    const zeichne = () => { zellen.forEach((c, i) => { c.classList.toggle('an', zeigt ? muster[i] : meins[i]); c.classList.toggle('vorlage', zeigt); }); info.textContent = `Noch ${blicke}× ansehen`; };
    const zeige = async (ms) => { zeigt = true; zeichne(); status.textContent = 'Präg dir das Muster ein …'; await warte(ctx, ms); zeigt = false; zeichne(); status.textContent = 'Jetzt du.'; };
    const ansehen = el('button', 'px-btn', 'Ansehen'); ansehen.onclick = () => { if (blicke <= 0 || zeigt) return; blicke--; zeige(1300); };
    const fertig = el('button', 'px-btn mg-main', 'Fertig'); fertig.onclick = () => { if (zeigt) return; const f = muster.filter((x, i) => x !== meins[i]).length; zellen.forEach((c, i) => c.classList.toggle('bad', muster[i] !== meins[i])); if (f <= (schwer === 1 ? 1 : 0)) finish(true, f ? 'Fast fehlerlos.' : 'Genau wie die Vorlage.'); else finish(false, `${f} Felder stimmen nicht.`); };
    btns.append(fertig, ansehen, ctx.give); zeige(3200 - 400 * schwer + n * n * 60);
  },

  // 20) Brett über den Graben
  planke(ctx) {
    const { stage, status, btns, schwer, T, finish } = ctx;
    const f = el('div', 'mg-planke'), info = el('div', 'mg-pins'); stage.append(f, info);
    const ziel = 3 + schwer, maxLeben = Math.max(1, 4 - schwer); let geschafft = 0, leben = maxLeben, W = 0, a = null, b = null, brett = null, held = el('div', 'mg-planke-held', '🧍'), laenge = 0, waechst = false, fertig = true;
    const zeichne = () => { info.textContent = `${T.einheit || 'Gräben'}: ${geschafft} von ${ziel}   ·   ${herzen(leben)}`; };
    const szene = () => {
      W = f.getBoundingClientRect().width || 400; f.innerHTML = '';
      const aw = 0.18, bw = rnd(0.16, 0.24) - 0.025 * schwer, gap = rnd(0.16, 0.5);
      a = el('div', 'mg-ufer'); a.style.left = '0'; a.style.width = aw * 100 + '%';
      b = el('div', 'mg-ufer'); b.style.left = (aw + gap) * 100 + '%'; b.style.width = bw * 100 + '%'; b.dataset.l = aw + gap; b.dataset.r = aw + gap + bw;
      brett = el('div', 'mg-brett'); brett.style.left = aw * 100 + '%'; brett.style.height = '0px';
      held.style.left = (aw * 100 - 6) + '%'; f.append(a, b, brett, held); laenge = 0; fertig = false; zeichne();
    };
    const start = () => { if (fertig) return; waechst = true; };
    const los = () => {
      if (!waechst) return; waechst = false; fertig = true; brett.style.transform = 'rotate(90deg)';
      const ende = 0.18 + laenge / W, ok = ende >= +b.dataset.l && ende <= +b.dataset.r;
      spaeter(ctx, 380, () => {
        held.style.left = ((ok ? +b.dataset.l + 0.02 : ende) * 100) + '%';
        if (ok) { geschafft++; status.textContent = 'Drüben.'; zeichne(); if (geschafft >= ziel) return finish(true, 'Sicher hinüber.'); spaeter(ctx, 700, szene); }
        else { leben--; held.classList.add('faellt'); status.textContent = ende < +b.dataset.l ? 'Zu kurz – platsch!' : 'Zu lang – das Brett kippt!'; zeichne(); if (leben <= 0) return finish(false, 'Nass bis auf die Knochen.'); spaeter(ctx, 900, () => { held.classList.remove('faellt'); szene(); }); }
      });
    };
    const k = el('button', 'px-btn mg-main', 'Halten'); k.onpointerdown = (e) => { e.preventDefault(); start(); }; k.onpointerup = los; k.onpointerleave = los; btns.append(k, ctx.give);
    onKey(ctx, (e) => { if (e.code === 'Space' && !e.repeat) { e.preventDefault(); start(); } }); onKey(ctx, (e) => { if (e.code === 'Space') { e.preventDefault(); los(); } }, 'keyup');
    spaeter(ctx, 30, szene); status.textContent = 'Halten, bis das Brett lang genug ist.';
    loop(ctx, (dt) => { if (waechst) { laenge += dt * W * (0.42 + 0.08 * schwer); brett.style.height = laenge + 'px'; if (laenge > W) los(); } });
  },
};
