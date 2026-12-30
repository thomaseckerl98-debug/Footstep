// Minispiele für Quests, Tagwerk und Erkundungen. playMinigame(art, { schwer, titel, text, thema }) → Promise<boolean>
// Alles DOM-basiert, bedienbar per Tippen/Klicken und Leertaste bzw. Pfeiltasten.

const THEMEN = {
  schloss: { titel: 'Schloss knacken', hilfe: 'Drücke, wenn der Zeiger im hellen Feld steht – Stift für Stift.', treffer: 'Ein Stift rastet ein.', fehl: 'Der Dietrich rutscht ab.', knopf: 'Drehen' },
  axt: { titel: 'Holz spalten', hilfe: 'Schlag zu, wenn die Axt über der Kerbe steht.', treffer: 'Krach – sauber gespalten.', fehl: 'Die Axt prallt ab.', knopf: 'Zuschlagen' },
  hammer: { titel: 'Am Amboss', hilfe: 'Schlag im richtigen Moment, solange das Eisen glüht.', treffer: 'Der Schlag sitzt.', fehl: 'Daneben – das Eisen kühlt ab.', knopf: 'Schlagen' },
  meissel: { titel: 'Stein behauen', hilfe: 'Setz den Meißel genau an der Ader an.', treffer: 'Ein sauberer Block löst sich.', fehl: 'Der Stein splittert.', knopf: 'Schlagen' },
  nadel: { titel: 'Feine Arbeit', hilfe: 'Stich zu, wenn die Nadel über der Markierung ist.', treffer: 'Ein sauberer Stich.', fehl: 'Verrutscht.', knopf: 'Stechen' },
  spuren: { titel: 'Fährte lesen', hilfe: 'Merk dir die Spuren in der richtigen Reihenfolge.', symbole: ['Reh', 'Fuchs', 'Wolf', 'Hase', 'Dachs', 'Keiler'] },
  bestellung: { titel: 'Bestellungen merken', hilfe: 'Merk dir, wer was bestellt hat – in der richtigen Reihenfolge.', symbole: ['Bier', 'Brot', 'Eintopf', 'Met', 'Käse', 'Most'] },
  runen: { titel: 'Zeichen merken', hilfe: 'Merk dir die Zeichen in der Reihenfolge, in der sie aufleuchten.', symbole: ['ᚠ', 'ᚢ', 'ᚦ', 'ᚨ', 'ᚱ', 'ᚲ'] },
  lied: { titel: 'Das alte Lied', hilfe: 'Merk dir die Töne in der richtigen Reihenfolge.', symbole: ['tief', 'hell', 'lang', 'kurz', 'hoch', 'leise'] },
  kraeuter: { titel: 'Kräuter erkennen', ding: 'Pflanze', blatt: ['gezahnte Blätter', 'runde Blätter', 'raue Blätter', 'gefiederte Blätter'], farbe: ['weiße Blüten', 'gelbe Blüten', 'blaue Blüten', 'rote Beeren'] },
  pilze: { titel: 'Pilze sammeln', ding: 'Pilz', blatt: ['brauner Hut', 'roter Hut', 'heller Hut', 'flacher Hut'], farbe: ['mit Ring', 'ohne Ring', 'mit Lamellen', 'mit Schwamm'] },
  huehner: { titel: 'Hühner einfangen', hilfe: 'Tippe auf die Hühner, bevor sie wieder verschwinden.', tier: 'Huhn' },
  laemmer: { titel: 'Lämmer zusammentreiben', hilfe: 'Tippe auf die Lämmer, bevor sie davonspringen.', tier: 'Lamm' },
  ratten: { titel: 'Ratten jagen', hilfe: 'Erwisch die Ratten, bevor sie im Loch verschwinden.', tier: 'Ratte' },
  steg: { titel: 'Über den Baumstamm', hilfe: 'Halte das Gleichgewicht: ◀ und ▶ (oder Pfeiltasten) gegen das Schwanken.' },
  eis: { titel: 'Über das Eis', hilfe: 'Halte das Gleichgewicht auf dem glatten Sims: ◀ und ▶.' },
  seil: { titel: 'Am Seil', hilfe: 'Halte dich ruhig am Seil: ◀ und ▶ gegen das Pendeln.' },
  // neue Spiele
  schleichen: { titel: 'Ungesehen vorbei', hilfe: 'Halte „Schleichen“ gedrückt, solange die Wache wegsieht. Flackert die Laterne, lass sofort los.', wache: 'Wache' },
  dieb: { titel: 'Hinter dem Rücken', hilfe: 'Rück nur vor, wenn niemand hinsieht.', wache: 'Händler' },
  feilschen: { titel: 'Feilschen', hilfe: 'Biete weniger – aber reiz ihn nicht zu sehr. Seine Miene verrät, wie nah du bist.', ware: 'die Ware', haendler: 'Der Händler' },
  floss: { titel: 'Den Fluss hinab', hilfe: 'Weich den Felsen und Treibholz aus: ◀ und ▶.', hindernis: ['Fels', 'Treibholz', 'Strudel'] },
  schlitten: { titel: 'Den Hang hinab', hilfe: 'Lenk um Bäume und Steine herum: ◀ und ▶.', hindernis: ['Tanne', 'Stein', 'Wurzel'] },
  rudern: { titel: 'Im Takt rudern', hilfe: 'Tipp die Spur, wenn das Zeichen die Linie erreicht.', zeichen: ['⟵', '•', '⟶'] },
  tanz: { titel: 'Der Erntetanz', hilfe: 'Tritt im Takt: Tipp die Spur, wenn der Schritt die Linie erreicht.', zeichen: ['links', 'dreh', 'rechts'] },
  trommel: { titel: 'Die Trommel', hilfe: 'Schlag, wenn der Ton die Linie erreicht.', zeichen: ['dumpf', 'hell', 'dumpf'] },
  huetchen: { titel: 'Das Hütchenspiel', hilfe: 'Folge dem Becher mit dem Stein mit den Augen – dann tipp ihn an.', ding: 'Stein', becher: 'Becher' },
  beutel: { titel: 'Wo ist der Beutel?', hilfe: 'Behalte im Auge, wer den Beutel weiterreicht.', ding: 'Beutel', becher: 'Mantel' },
  paare: { titel: 'Siegel zuordnen', hilfe: 'Deck immer zwei Karten auf. Findest du alle Paare, ehe dir die Fehler ausgehen?', symbole: ['🦌', '🐺', '🦅', '🐗', '🐻', '🦊', '🐟', '🌾'] },
  kraeuterpaare: { titel: 'Kräuter sortieren', hilfe: 'Finde die zusammengehörigen Bündel.', symbole: ['🌿', '🍄', '🌼', '🫐', '🌰', '🍂', '🌱', '🥀'] },
  stapeln: { titel: 'Holz stapeln', hilfe: 'Lass das Scheit fallen, wenn es genau über dem Stapel ist. Was übersteht, fällt herunter.', teil: 'Scheit' },
  mauer: { titel: 'Die Mauer setzen', hilfe: 'Setz den Stein genau auf die Reihe darunter.', teil: 'Stein' },
  hoehle: { titel: 'Durch die Höhle', hilfe: 'Finde den Ausgang, bevor die Fackel erlischt. Du siehst nur, was das Licht erreicht.', licht: 'Fackel' },
  nebel: { titel: 'Im Nebel', hilfe: 'Finde den Weg hinaus, bevor es dunkel wird.', licht: 'Tageslicht' },
  schiebe: { titel: 'Das zerbrochene Mosaik', hilfe: 'Schieb die Teile ins freie Feld, bis das Bild wieder stimmt.', bild: 'Mosaik' },
  karte: { titel: 'Die zerrissene Karte', hilfe: 'Schieb die Stücke zurecht, bis die Karte wieder stimmt.', bild: 'Karte' },
  waage: { titel: 'Das falsche Silberstück', hilfe: 'Eine Münze ist schwerer als die anderen. Leg Münzen auf beide Schalen, wiege – und finde sie mit wenigen Wägungen.', ding: 'Münze' },
};
import { stufeFuer, koennenMelden } from './koennen.js?v=2';
import { THEMEN2, SPIEL2, ART2, ERK2, DEMO2, GAMES2 } from './minigames2.js?v=2';
Object.assign(THEMEN, THEMEN2);
const ART_THEMA = { timing: 'schloss', merken: 'spuren', finden: 'kraeuter', fangen: 'huehner', balance: 'steg', schleichen: 'schleichen', feilschen: 'feilschen', floss: 'floss', takt: 'rudern', huetchen: 'huetchen', paare: 'paare', stapeln: 'stapeln', hoehle: 'hoehle', schiebe: 'schiebe', waage: 'waage' };
const THEMA_SPIEL = { schloss: 'timing', axt: 'timing', hammer: 'timing', meissel: 'timing', nadel: 'timing', spuren: 'merken', bestellung: 'merken', runen: 'merken', lied: 'merken', kraeuter: 'finden', pilze: 'finden', huehner: 'fangen', laemmer: 'fangen', ratten: 'fangen', steg: 'balance', eis: 'balance', seil: 'balance',
  dieb: 'schleichen', schlitten: 'floss', rudern: 'takt', tanz: 'takt', trommel: 'takt', beutel: 'huetchen', kraeuterpaare: 'paare', mauer: 'stapeln', nebel: 'hoehle', karte: 'schiebe' };
Object.assign(ART_THEMA, ART2); Object.assign(THEMA_SPIEL, SPIEL2);
export const MINISPIELE = ['timing', 'bogen', 'angeln', 'merken', 'finden', 'fangen', 'wuerfel', 'balance', 'schleichen', 'feilschen', 'floss', 'takt', 'huetchen', 'paare', 'stapeln', 'hoehle', 'schiebe', 'waage', ...Object.keys(GAMES2)];

const el = (tag, cls, txt) => { const e = document.createElement(tag); if (cls) e.className = cls; if (txt != null) e.textContent = txt; return e; };
const rnd = (a, b) => a + Math.random() * (b - a);
const pick = (a) => a[Math.floor(Math.random() * a.length)];
const shuffle = (a) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };

export function playMinigame(art, opts = {}) {
  const thema = THEMEN[opts.thema] ? opts.thema : (THEMEN[art] ? art : ART_THEMA[art] || art);
  art = THEMA_SPIEL[art] || art;
  const T = THEMEN[thema] || {}, stufe = stufeFuer(art, opts.schwer || 2), schwer = stufe.schwer;
  return new Promise((resolve) => {
    const ov = el('div', 'mg-overlay ui'); const box = el('div', 'mg-box');
    const h = el('h3', 'mg-title', opts.titel || T.titel || 'Geschick');
    h.append(' ', el('span', 'mg-stufe', stufe.name));
    const intro = el('p', 'mg-text', opts.text || ''); if (!opts.text) intro.hidden = true;
    const help = el('p', 'mg-help small', T.hilfe || '');
    const stage = el('div', 'mg-stage'); const status = el('p', 'mg-status', ''); const btns = el('div', 'mg-btns');
    box.append(h, intro, help, stage, status, btns); ov.append(box); document.body.append(ov);
    let done = false; const cleanups = [];
    const finish = (ok, msg) => {
      if (done) return; done = true; cleanups.done = true; cleanups.forEach((f) => f());
      status.textContent = msg || (ok ? 'Geschafft!' : 'Nicht geschafft.'); status.className = 'mg-status ' + (ok ? 'ok' : 'nok');
      btns.innerHTML = ''; const w = el('button', 'px-btn', 'Weiter'); w.onclick = () => { ov.remove(); resolve(ok); }; btns.append(w); w.focus();
      const vor = stufe.name; koennenMelden(art, ok); const nach = stufeFuer(art, opts.schwer || 2).name;
      if (nach !== vor) status.after(el('p', 'mg-anpassung small', ok ? 'Das hast du raus – beim nächsten Mal wird es etwas kniffliger.' : 'Beim nächsten Mal geht es etwas ruhiger zu.'));
    };
    const give = el('button', 'px-btn mg-giveup', 'Aufgeben'); give.onclick = () => finish(false, 'Du lässt es bleiben.');
    const ctx = { stage, status, btns, schwer, tempo: stufe.tempo, T, thema, finish, cleanups, give };
    const games = { timing, bogen, angeln, merken, finden, fangen, wuerfel, balance, schleichen, feilschen, floss, takt, huetchen, paare, stapeln, hoehle, schiebe, waage, ...GAMES2 };
    const spiel = games[art] ? art : 'timing';
    const los = () => { help.hidden = false; games[spiel](ctx); };
    // Erklärung mit Vorschau – bis man sagt, dass man sie nicht mehr braucht
    if (!erklaert(spiel)) { help.hidden = true; zeigeErklaerung(ctx, spiel, los); } else los();
  });
}

/* ───────── Erklärung mit kleiner Vorschau ───────── */
const ERK_KEY = 'mh_mg_erklaert';
function erklaert(art) { try { return (JSON.parse(localStorage.getItem(ERK_KEY) || '[]')).includes(art); } catch { return false; } }
function merkErklaert(art, an) { try { const l = new Set(JSON.parse(localStorage.getItem(ERK_KEY) || '[]')); if (an) l.add(art); else l.delete(art); localStorage.setItem(ERK_KEY, JSON.stringify([...l])); } catch { /* egal */ } }
export function erklaerungenZuruecksetzen() { try { localStorage.removeItem(ERK_KEY); } catch { /* egal */ } }
const ERKLAERUNG = {
  timing: ['Ein Zeiger pendelt hin und her.', 'Drück (oder Leertaste), wenn er im hellen Feld steht.', 'Jeder Treffer macht ihn schneller – daneben kostet ein Herz.'],
  bogen: ['Die Scheibe wandert, der Wind versetzt den Pfeil.', 'Schieß, wenn die Scheibe dort ist, wo der Wind den Pfeil hinträgt.', 'Ein paar Treffer reichen.'],
  angeln: ['Warte, bis der Schwimmer zuckt – dann sofort anschlagen.', 'Danach halte die Schnur gedrückt, damit der Strich beim Fisch bleibt. Loslassen gibt nach.', 'Bleibt der Strich beim Fisch, füllt sich der Balken.'],
  merken: ['Zeichen leuchten nacheinander auf.', 'Tipp sie danach in derselben Reihenfolge an.'],
  finden: ['Oben steht, was gesucht ist.', 'Tipp nur die Karten an, die genau passen – eine falsche ist schon zu viel.'],
  fangen: ['Tiere tauchen in den Löchern auf.', 'Tipp sie an, bevor sie verschwinden. Die Zeit läuft.'],
  wuerfel: ['Würfle so oft du willst – die Augen kommen in den Topf.', 'Behalten sichert den Topf. Eine Eins nimmt dir alles im Topf.', 'Wer zuerst 20 hat, gewinnt.'],
  balance: ['Der Punkt schwankt von selbst.', 'Halte ◀ oder ▶ gedrückt, um gegenzusteuern. Verlässt er die Mitte zu weit, fällst du.'],
  schleichen: ['Halte „Schleichen“ gedrückt, um vorwärtszukommen.', 'Flackert die Laterne gelb, dreht sich die Wache um – lass los!', 'Wer bei hellem Licht geht, wird gesehen und muss zurück.'],
  feilschen: ['Der Händler nennt einen Preis. Du bietest weniger.', 'Seine Miene verrät, wie nah du an seiner Grenze bist – zu frech, und seine Geduld schwindet.', 'Nimmt er dein Gebot an und es ist ein guter Preis, hast du gewonnen.'],
  floss: ['Du fährst den Fluss hinab, Hindernisse kommen dir entgegen.', 'Wechsle mit ◀ und ▶ die Spur.', 'Ein paar Stöße hält das Floß aus.'],
  takt: ['Zeichen fallen in drei Spuren nach unten.', 'Tipp die Spur (oder die Tasten A, S, D), wenn das Zeichen die Linie erreicht.', 'Triffst du genug im Takt, hast du es geschafft.'],
  huetchen: ['Unter einem Becher liegt der Stein. Dann werden die Becher vertauscht.', 'Folge ihm mit den Augen und tipp den richtigen an.', 'Zwei von drei Runden musst du gewinnen.'],
  paare: ['Deck zwei Karten auf. Passen sie zusammen, bleiben sie offen.', 'Sonst drehen sie sich wieder um – merk dir, was wo liegt.', 'Zu viele Fehlgriffe, und es ist vorbei.'],
  stapeln: ['Ein Teil gleitet hin und her.', 'Tipp, um es fallen zu lassen. Was über den Stapel hinausragt, bricht ab.', 'Erreich die nötige Höhe, bevor nichts mehr übrig ist.'],
  hoehle: ['Du siehst nur, was das Licht erreicht.', 'Geh mit den Pfeilen (oder Pfeiltasten) zum Ausgang ⌂.', 'Das Licht wird schwächer – trödel nicht.'],
  schiebe: ['Ein Bild ist in Teile zerfallen, ein Feld ist frei.', 'Tipp ein Teil neben dem freien Feld, um es hineinzuschieben.', 'Bring alle Teile in die richtige Reihenfolge.'],
  waage: ['Eine Münze ist schwerer als die anderen.', 'Tipp Münzen an, um sie auf die linke oder rechte Schale zu legen, und wiege.', 'Die Waage zeigt, welche Seite schwerer ist. Danach: Münze wählen. Mit wenigen Wägungen findet man sie.'],
};
Object.assign(ERKLAERUNG, ERK2);
function zeigeErklaerung(ctx, art, los) {
  const { stage, btns } = ctx;
  const wrap = el('div', 'mg-erk'), demo = el('div', 'mg-demo'), liste = el('ul', 'mg-erk-liste');
  for (const t of ERKLAERUNG[art] || []) liste.append(el('li', '', t));
  if (ctx.T.hilfe) liste.append(el('li', 'mg-erk-thema', ctx.T.hilfe));
  const lab = el('label', 'mg-erk-nie small'); const cb = document.createElement('input'); cb.type = 'checkbox'; lab.append(cb, ' Dieses Minispiel künftig nicht mehr erklären');
  wrap.append(el('div', 'mg-erk-kopf', 'So geht’s'), demo, liste, lab); stage.append(wrap);
  let an = true; const stopp = () => { an = false; };
  DEMO[art]?.(demo, () => an);
  const b = el('button', 'px-btn mg-main', 'Los geht’s'); btns.append(b, ctx.give); b.focus();
  b.onclick = () => { stopp(); if (cb.checked) merkErklaert(art, true); wrap.remove(); btns.innerHTML = ''; los(); };
  ctx.cleanups.push(stopp);
}
// Kleine Vorschau-Animationen (laufen, solange die Erklärung offen ist)
function demoLoop(lebt, fn) { const t0 = performance.now(); const f = (t) => { if (!lebt()) return; fn(Math.max(0, (t - t0) / 1000)); requestAnimationFrame(f); }; requestAnimationFrame(f); }
const finger = () => el('div', 'mg-demo-finger', '👆');
const DEMO = {
  timing(d, lebt) { const bar = el('div', 'mg-bar'), z = el('div', 'mg-zone'), m = el('div', 'mg-marker'), f = finger(); z.style.left = '58%'; z.style.width = '16%'; bar.append(z, m); d.append(bar, f);
    demoLoop(lebt, (t) => { const x = (Math.sin(t * 1.6) + 1) / 2; m.style.left = x * 100 + '%'; const drin = x > 0.58 && x < 0.74; f.classList.toggle('tipp', drin); z.classList.toggle('treffer', drin); }); },
  bogen(d, lebt) { const fl = el('div', 'mg-field'), tg = el('div', 'mg-target'), aim = el('div', 'mg-aim'), f = finger(); fl.append(tg, aim); d.append(fl, f);
    demoLoop(lebt, (t) => { const x = 0.5 + Math.sin(t * 1.1) * 0.35; tg.style.left = x * 100 + '%'; f.classList.toggle('tipp', Math.abs(x - 0.58) < 0.04); }); },
  angeln(d, lebt) { const w = el('div', 'mg-water'), bob = el('div', 'mg-bob'), f = finger(); w.append(bob); d.append(w, f);
    demoLoop(lebt, (t) => { const ph = t % 3; const biss = ph > 2 && ph < 2.6; bob.classList.toggle('biss', biss); f.classList.toggle('tipp', biss); }); },
  merken(d, lebt) { const g = el('div', 'mg-grid'); const c = ['Reh', 'Fuchs', 'Wolf', 'Hase'].map((s) => { const b = el('div', 'mg-cell', s); g.append(b); return b; }); d.append(g);
    demoLoop(lebt, (t) => { const i = Math.floor(t * 1.4) % 6; c.forEach((x, k) => x.classList.toggle('lit', [0, 2, 1, -1, -1, -1][i] === k)); }); },
  finden(d, lebt) { const g = el('div', 'mg-grid cards'); const k = [['gezahnt', 'weiß', 1], ['rund', 'gelb', 0], ['gezahnt', 'gelb', 0], ['gezahnt', 'weiß', 1]].map(([a, b, ok]) => { const x = el('div', 'mg-cell card', a + '\n' + b); x.dataset.ok = ok; g.append(x); return x; });
    d.append(el('div', 'small', 'Gesucht: gezahnt, weiß'), g); demoLoop(lebt, (t) => { const i = Math.floor(t) % 5; k.forEach((x, j) => x.classList.toggle('ok', (j === 0 && i >= 1) || (j === 3 && i >= 3))); }); },
  fangen(d, lebt) { const g = el('div', 'mg-grid holes'); const h = Array.from({ length: 6 }, () => { const b = el('div', 'mg-cell hole', ''); g.append(b); return b; }); d.append(g);
    demoLoop(lebt, (t) => { const i = Math.floor(t * 1.5) % 6; h.forEach((x, k) => { const up = k === (i * 4) % 6; x.classList.toggle('up', up); x.textContent = up ? 'Huhn' : ''; }); }); },
  wuerfel(d, lebt) { const b = el('div', 'mg-dice'); d.append(b); demoLoop(lebt, (t) => { const i = Math.floor(t * 1.2) % 5; b.innerHTML = `<div class="mg-die">${'⚂⚄⚃⚀⚅'[i]}</div><div>Topf: <b>${[3, 8, 12, 0, 6][i]}</b>${i === 3 ? ' – Eins! Alles weg.' : ''}</div>`; }); },
  balance(d, lebt) { const bar = el('div', 'mg-bar balance'), z = el('div', 'mg-zone'), m = el('div', 'mg-marker'), hint = el('div', 'small', ''); z.style.left = '20%'; z.style.width = '60%'; bar.append(z, m); d.append(bar, hint);
    demoLoop(lebt, (t) => { const x = Math.sin(t * 1.3) * 0.5; m.style.left = (0.5 + x / 2) * 100 + '%'; hint.textContent = x > 0.2 ? 'jetzt ◀ halten' : x < -0.2 ? 'jetzt ▶ halten' : ''; }); },
  schleichen(d, lebt) { const tr = el('div', 'mg-schleich'), du = el('div', 'mg-schleich-du', '🧍'), w = el('div', 'mg-schleich-wache', '💂'), l = el('div', 'mg-schleich-licht'); tr.append(l, du, w); const hint = el('div', 'small'); d.append(tr, hint);
    demoLoop(lebt, (t) => { const ph = t % 4; const zust = ph < 2.2 ? 'weg' : ph < 2.8 ? 'dreht' : 'sieht'; l.className = 'mg-schleich-licht ' + zust; du.style.left = (8 + ((t * 9) % 60)) + '%'; hint.textContent = zust === 'weg' ? 'Gedrückt halten – sie sieht weg' : zust === 'dreht' ? 'Flackern: loslassen!' : 'Stillhalten'; }); },
  feilschen(d, lebt) { const b = el('div', 'mg-feilsch'); d.append(b); const s = [['Er will 60 Silber.', '😐', ''], ['Du bietest 40.', '😠', '„Lächerlich!“'], ['Du bietest 48.', '🤨', '„Hm. Nein.“'], ['Du bietest 52.', '😏', '„Abgemacht.“']];
    demoLoop(lebt, (t) => { const i = Math.floor(t / 1.3) % 4; b.innerHTML = `<div class="mg-feilsch-gesicht">${s[i][1]}</div><div>${s[i][2]}</div><div class="small">${s[i][0]}</div>`; }); },
  floss(d, lebt) { const f = el('div', 'mg-fluss'); const raft = el('div', 'mg-fluss-floss', '🛶'), r1 = el('div', 'mg-fluss-hin', '🪨'); f.append(r1, raft); d.append(f);
    demoLoop(lebt, (t) => { const ph = (t * 0.5) % 1; r1.style.top = ph * 100 + '%'; r1.style.left = '50%'; raft.style.left = (ph > 0.45 ? 83 : 50) + '%'; }); },
  takt(d, lebt) { const f = el('div', 'mg-takt'); const n = el('div', 'mg-takt-note', '•'), lin = el('div', 'mg-takt-linie'), fi = finger(); f.append(lin, n); d.append(f, fi);
    demoLoop(lebt, (t) => { const ph = (t * 0.7) % 1; n.style.top = ph * 100 + '%'; n.style.left = '50%'; fi.classList.toggle('tipp', ph > 0.78 && ph < 0.9); }); },
  huetchen(d, lebt) { const f = el('div', 'mg-huet'); const c = [0, 1, 2].map((i) => { const x = el('div', 'mg-huet-becher', '⛉'); f.append(x); return x; }); d.append(f);
    demoLoop(lebt, (t) => { const ph = t % 5; const pos = ph < 1.5 ? [0, 1, 2] : ph < 2.5 ? [1, 0, 2] : ph < 3.5 ? [2, 0, 1] : [2, 0, 1]; c.forEach((x, i) => { x.style.left = (15 + pos[i] * 35) + '%'; x.classList.toggle('stein', i === 0 && (ph < 1 || ph > 4)); }); }); },
  paare(d, lebt) { const g = el('div', 'mg-grid paare'); const k = ['🦌', '🐺', '🦌', '🐺'].map((s) => { const x = el('div', 'mg-cell karte', ''); x.dataset.s = s; g.append(x); return x; }); d.append(g);
    demoLoop(lebt, (t) => { const i = Math.floor(t / 0.9) % 6; const offen = [[], [0], [0, 1], [], [0], [0, 2]][i]; k.forEach((x, j) => { const o = offen.includes(j) || (i === 5 && (j === 0 || j === 2)); x.textContent = o ? x.dataset.s : ''; x.classList.toggle('offen', o); }); }); },
  stapeln(d, lebt) { const f = el('div', 'mg-stapel'); const unten = el('div', 'mg-stapel-teil'), oben = el('div', 'mg-stapel-teil bewegt'); unten.style.cssText = 'left:30%;width:40%;bottom:0'; f.append(unten, oben); d.append(f);
    demoLoop(lebt, (t) => { const ph = t % 3; if (ph < 2) { oben.style.bottom = '22px'; oben.style.left = (10 + (Math.sin(ph * 3) + 1) * 20) + '%'; } else oben.style.bottom = '12px'; oben.style.width = '40%'; }); },
  hoehle(d, lebt) { const f = el('div', 'mg-hoehle-demo'); d.append(f); const weg = [[0, 0], [1, 0], [1, 1], [2, 1], [2, 2]];
    demoLoop(lebt, (t) => { const i = Math.floor(t * 1.2) % 6; const [x, y] = weg[Math.min(4, i)]; f.innerHTML = Array.from({ length: 9 }, (_, k) => { const cx = k % 3, cy = Math.floor(k / 3); const nah = Math.abs(cx - x) + Math.abs(cy - y) <= 1; return `<span class="${nah ? 'hell' : ''}">${cx === x && cy === y ? '🔥' : cx === 2 && cy === 2 ? '⌂' : ''}</span>`; }).join(''); }); },
  schiebe(d, lebt) { const f = el('div', 'mg-schiebe klein'); d.append(f); const z = [[1, 2, 3, 4, 5, 6, 7, 0, 8], [1, 2, 3, 4, 5, 6, 7, 8, 0]];
    demoLoop(lebt, (t) => { const s = z[Math.floor(t / 1.5) % 2]; f.innerHTML = s.map((n) => `<span class="${n ? '' : 'leer'}">${n ? ['', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII'][n] : ''}</span>`).join(''); }); },
  waage(d, lebt) { const f = el('div', 'mg-waage-demo'); d.append(f);
    demoLoop(lebt, (t) => { const i = Math.floor(t / 1.6) % 3; f.innerHTML = `<div class="mg-waage-balken" style="transform:rotate(${[0, -8, 0][i]}deg)"><span>${['🪙🪙🪙', '🪙🪙🪙', ''][i]}</span><span>${['🪙🪙🪙', '🪙🪙🪙', ''][i]}</span></div><div class="small">${['Drei gegen drei …', '… links ist schwerer!', 'Jetzt nur noch unter den drei linken suchen.'][i]}</div>`; }); },
};
Object.assign(DEMO, DEMO2);

function onKey(ctx, fn) { const k = (e) => fn(e); window.addEventListener('keydown', k); ctx.cleanups.push(() => window.removeEventListener('keydown', k)); }
function loop(ctx, fn) { let id, last = performance.now(); const f = (t) => { const dt = Math.min(0.05, (t - last) / 1000); last = t; if (fn(dt * (ctx.tempo || 1), t) !== false) id = requestAnimationFrame(f); }; id = requestAnimationFrame(f); ctx.cleanups.push(() => cancelAnimationFrame(id)); }

// Zeiger pendelt, im hellen Feld drücken
function timing(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const rounds = 2 + schwer, maxMiss = Math.max(1, 4 - schwer);
  let hits = 0, miss = 0, pos = 0, dir = 1, speed = 0.55 + 0.25 * schwer, zone = null;
  const bar = el('div', 'mg-bar'), z = el('div', 'mg-zone'), m = el('div', 'mg-marker'), pins = el('div', 'mg-pins');
  bar.append(z, m); stage.append(bar, pins);
  const newZone = () => { const w = 0.2 - 0.04 * schwer + Math.random() * 0.04; const s = rnd(0.05, 0.95 - w); zone = [s, s + w]; z.style.left = s * 100 + '%'; z.style.width = w * 100 + '%'; };
  const drawPins = () => { pins.textContent = '●'.repeat(hits) + '○'.repeat(rounds - hits) + '   ' + (maxMiss - miss > 0 ? '♥'.repeat(maxMiss - miss) : ''); };
  newZone(); drawPins();
  const act = () => {
    if (pos >= zone[0] && pos <= zone[1]) { hits++; status.textContent = T.treffer || 'Treffer!'; speed *= 1.12; if (hits >= rounds) return finish(true); newZone(); }
    else { miss++; status.textContent = T.fehl || 'Daneben.'; if (miss >= maxMiss) return finish(false); }
    drawPins();
  };
  const b = el('button', 'px-btn mg-main', T.knopf || 'Jetzt!'); b.onclick = act; btns.append(b, ctx.give);
  onKey(ctx, (e) => { if (e.code === 'Space' || e.code === 'Enter') { e.preventDefault(); act(); } });
  loop(ctx, (dt) => { pos += dir * speed * dt; if (pos > 1) { pos = 1; dir = -1; } if (pos < 0) { pos = 0; dir = 1; } m.style.left = pos * 100 + '%'; });
}

// Ziel wandert, Wind versetzt den Pfeil
function bogen(ctx) {
  const { stage, status, btns, schwer, finish } = ctx;
  const shots = schwer >= 3 ? 4 : 3, need = schwer >= 3 ? 3 : 2;
  let fired = 0, hits = 0, t = 0, wind = 0, target = 0.5;
  const field = el('div', 'mg-field'), tgt = el('div', 'mg-target'), aim = el('div', 'mg-aim'), info = el('div', 'mg-pins');
  field.append(tgt, aim); stage.append(field, info);
  const newWind = () => { wind = rnd(-0.12, 0.12) * schwer / 2; info.textContent = `Wind: ${Math.abs(wind) < 0.02 ? 'still' : (wind < 0 ? '← ' : '→ ') + (Math.abs(wind) > 0.08 ? 'stark' : 'leicht')}   Pfeile: ${'➶'.repeat(shots - fired)}   Treffer: ${'●'.repeat(hits)}`; };
  newWind();
  const shoot = () => {
    if (fired >= shots) return;
    fired++; const impact = 0.5 + wind; const ok = Math.abs(impact - target) < 0.065 - 0.008 * schwer;
    if (ok) hits++; status.textContent = ok ? 'Treffer!' : (impact < target ? 'Zu weit links.' : 'Zu weit rechts.');
    const arrow = el('div', 'mg-arrow ' + (ok ? 'hit' : '')); arrow.style.left = impact * 100 + '%'; field.append(arrow); setTimeout(() => arrow.remove(), 900);
    if (hits >= need) return finish(true, 'Ins Schwarze!');
    if (shots - fired < need - hits) return finish(false, 'Die Pfeile sind aus.');
    newWind();
  };
  const b = el('button', 'px-btn mg-main', 'Schießen'); b.onclick = shoot; btns.append(b, ctx.give);
  onKey(ctx, (e) => { if (e.code === 'Space' || e.code === 'Enter') { e.preventDefault(); shoot(); } });
  loop(ctx, (dt) => { t += dt * (0.8 + 0.35 * schwer); target = 0.5 + Math.sin(t) * 0.38 * Math.cos(t * 0.37); tgt.style.left = target * 100 + '%'; });
}

// Biss abwarten, dann die Schnur auf Spannung halten
function angeln(ctx) {
  const { stage, status, btns, schwer, finish } = ctx;
  const water = el('div', 'mg-water'), bob = el('div', 'mg-bob'); water.append(bob); stage.append(water);
  status.textContent = 'Du wirfst die Leine aus und wartest …';
  let phase = 'warten', biteAt = performance.now() + rnd(1500, 4200), biteWin = 950 - 180 * schwer, tries = 0;
  const b = el('button', 'px-btn mg-main', 'Anschlagen'); btns.append(b, ctx.give);
  let holding = false, mk = 0.3, mv = 0, fish = 0.5, fv = 0, prog = 0.3;
  const reel = el('div', 'mg-reel'), fz = el('div', 'mg-zone'), mm = el('div', 'mg-marker v'), pg = el('div', 'mg-prog'); const pgi = el('span'); pg.append(pgi);
  const strike = () => {
    if (phase === 'warten') { tries++; status.textContent = 'Zu früh – der Fisch ist weg. Neuer Wurf …'; biteAt = performance.now() + rnd(1500, 4000); if (tries >= 3) finish(false, 'Heute beißt nichts an.'); return; }
    if (phase === 'biss') {
      phase = 'drill'; status.textContent = 'Er hängt! Halte gedrückt, um die Schnur zu straffen – lass los, um nachzugeben.';
      water.remove(); reel.append(fz, mm); stage.append(reel, pg); b.textContent = 'Halten';
    }
  };
  b.onpointerdown = (e) => { e.preventDefault(); if (phase === 'drill') holding = true; else strike(); };
  b.onpointerup = b.onpointerleave = () => { holding = false; };
  onKey(ctx, (e) => { if (e.code === 'Space') { e.preventDefault(); if (phase === 'drill') holding = true; else if (!e.repeat) strike(); } });
  const up = (e) => { if (e.code === 'Space') holding = false; }; window.addEventListener('keyup', up); ctx.cleanups.push(() => window.removeEventListener('keyup', up));
  loop(ctx, (dt, now) => {
    if (phase === 'warten') { bob.style.transform = `translateY(${Math.sin(now / 400) * 2}px)`; if (now > biteAt) { phase = 'biss'; status.textContent = 'Biss!'; bob.classList.add('biss'); biteAt = now; } }
    else if (phase === 'biss') { if (now - biteAt > biteWin) { phase = 'warten'; tries++; bob.classList.remove('biss'); status.textContent = 'Zu spät – er hat den Köder geklaut.'; biteAt = now + rnd(1500, 4000); if (tries >= 3) finish(false, 'Heute beißt nichts an.'); } }
    else if (phase === 'drill') {
      fv += rnd(-1, 1) * (1.2 + 0.6 * schwer) * dt; fv *= 0.98; fish += fv * dt * 2.2; if (fish < 0.1) { fish = 0.1; fv = Math.abs(fv); } if (fish > 0.9) { fish = 0.9; fv = -Math.abs(fv); }
      mv += (holding ? 2.4 : -2.2) * dt; mv *= 0.9; mk += mv * dt * 3; if (mk < 0) { mk = 0; mv = 0; } if (mk > 1) { mk = 1; mv = 0; }
      const zw = 0.24 - 0.04 * schwer; fz.style.bottom = (fish - zw / 2) * 100 + '%'; fz.style.height = zw * 100 + '%'; mm.style.bottom = mk * 100 + '%';
      prog += (Math.abs(mk - fish) < zw / 2 ? 0.22 : -0.16 - 0.03 * schwer) * dt; pgi.style.width = Math.max(0, Math.min(1, prog)) * 100 + '%';
      if (prog >= 1) return finish(true, 'Ein prächtiger Fang!'); if (prog <= 0) return finish(false, 'Die Schnur ist gerissen.');
    }
  });
}

// Reihenfolge merken (Simon)
function merken(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const sym = (T.symbole || THEMEN.spuren.symbole).slice(0, 4 + Math.min(2, schwer - 1));
  const len = 3 + schwer; const seq = Array.from({ length: len }, () => pick(sym)); let erlaubt = schwer === 1 ? 1 : 0, idx = 0, zeigen = true;
  const grid = el('div', 'mg-grid'); const cells = sym.map((s) => { const c = el('button', 'mg-cell', s); grid.append(c); return c; }); stage.append(grid);
  btns.append(ctx.give); status.textContent = 'Pass gut auf …';
  const flash = (i) => new Promise((r) => { const c = cells[sym.indexOf(seq[i])]; c.classList.add('lit'); setTimeout(() => { c.classList.remove('lit'); setTimeout(r, 180); }, 620 - 80 * schwer); });
  (async () => { await new Promise((r) => setTimeout(r, 700)); for (let i = 0; i < len; i++) { if (ctx.cleanups.done) return; await flash(i); } zeigen = false; status.textContent = 'Jetzt du – in der richtigen Reihenfolge.'; })();
  cells.forEach((c, i) => { c.onclick = () => {
    if (zeigen) return;
    if (sym[i] === seq[idx]) { c.classList.add('ok'); setTimeout(() => c.classList.remove('ok'), 200); idx++; status.textContent = `${idx} von ${len}`; if (idx >= len) finish(true, 'Alles richtig behalten.'); }
    else if (erlaubt > 0) { erlaubt--; c.classList.add('bad'); setTimeout(() => c.classList.remove('bad'), 300); status.textContent = 'Hm, nicht ganz – versuch es weiter.'; }
    else { c.classList.add('bad'); finish(false, `Falsch. Richtig wäre gewesen: ${seq.join(' · ')}`); }
  }; });
}

// Die richtigen Pflanzen/Pilze anhand der Beschreibung finden
function finden(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const A = T.blatt || THEMEN.kraeuter.blatt, B = T.farbe || THEMEN.kraeuter.farbe;
  const ga = pick(A), gb = pick(B), n = 9 + 3 * Math.min(1, schwer - 1), richtig = 2 + (schwer >= 2 ? 1 : 0);
  const cards = [];
  for (let i = 0; i < richtig; i++) cards.push({ a: ga, b: gb, ok: true });
  while (cards.length < n) { const a = Math.random() < 0.5 ? ga : pick(A.filter((x) => x !== ga)); const b = a === ga ? pick(B.filter((x) => x !== gb)) : (Math.random() < 0.5 ? gb : pick(B)); cards.push({ a, b, ok: false }); }
  status.textContent = `Gesucht: ${richtig}× ${T.ding || 'Pflanze'} – ${ga}, ${gb}.`;
  let found = 0, fehler = 0; const maxF = schwer === 1 ? 2 : 1;
  const grid = el('div', 'mg-grid cards');
  shuffle(cards).forEach((c) => { const b = el('button', 'mg-cell card', `${c.a}\n${c.b}`); b.onclick = () => {
    if (b.disabled) return; b.disabled = true;
    if (c.ok) { b.classList.add('ok'); found++; if (found >= richtig) finish(true, 'Alle gefunden – und nichts Giftiges dabei.'); }
    else { b.classList.add('bad'); fehler++; if (fehler >= maxF) finish(false, 'Das war das Falsche. Lieber nichts mitnehmen.'); else status.textContent = `Vorsicht – das passt nicht. Gesucht: ${ga}, ${gb}.`; }
  }; grid.append(b); });
  stage.append(grid); btns.append(ctx.give);
}

// Tiere tauchen auf – rechtzeitig antippen
function fangen(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const need = 5 + 2 * schwer, zeit = 16; let got = 0, left = zeit;
  const grid = el('div', 'mg-grid holes'); const holes = Array.from({ length: 9 }, () => { const b = el('button', 'mg-cell hole', ''); grid.append(b); return b; });
  stage.append(grid); btns.append(ctx.give);
  let next = 0;
  holes.forEach((h) => { h.onclick = () => { if (h.classList.contains('up')) { h.classList.remove('up'); h.textContent = ''; got++; if (got >= need) finish(true, 'Alle beisammen!'); } }; });
  loop(ctx, (dt, now) => {
    left -= dt; status.textContent = `${T.tier || 'Tier'}: ${got} von ${need} · noch ${Math.ceil(left)} Sek.`;
    if (left <= 0) return finish(false, 'Die Zeit ist um.');
    if (now > next) {
      const free = holes.filter((h) => !h.classList.contains('up')); const h = pick(free);
      if (h) { h.classList.add('up'); h.textContent = T.tier || '!'; const stay = 1100 - 180 * schwer + rnd(0, 300); setTimeout(() => { h.classList.remove('up'); h.textContent = ''; }, stay); }
      next = now + 520 - 70 * schwer + rnd(0, 250);
    }
  });
}

// Bauernknobeln gegen einen Bewohner: würfeln, bei einer 1 ist alles weg – oder behalten
function wuerfel(ctx) {
  const { stage, status, btns, schwer, finish } = ctx;
  const ziel = 20; let me = 0, du = 0, topf = 0, amZug = 'me';
  const board = el('div', 'mg-dice'); stage.append(board);
  const draw = (wurf) => { board.innerHTML = `<div>Du: <b>${me}</b> · Gegenüber: <b>${du}</b> · Ziel: ${ziel}</div><div class="mg-die">${wurf ? '⚀⚁⚂⚃⚄⚅'[wurf - 1] : '🎲'}</div><div>Im Topf: <b>${topf}</b></div>`; };
  draw();
  const rollB = el('button', 'px-btn mg-main', 'Würfeln'), keepB = el('button', 'px-btn', 'Behalten'); btns.append(rollB, keepB, ctx.give);
  const enable = (on) => { rollB.disabled = keepB.disabled = !on; };
  const gegner = async () => {
    enable(false); topf = 0; const grenze = schwer === 1 ? 8 : schwer === 2 ? 12 : 15;
    status.textContent = 'Dein Gegenüber würfelt …';
    while (true) {
      await new Promise((r) => setTimeout(r, 650)); const w = 1 + Math.floor(Math.random() * 6); draw(w);
      if (w === 1) { status.textContent = 'Eine Eins! Alles weg für dein Gegenüber.'; topf = 0; break; }
      topf += w; draw(w);
      const eile = me >= ziel - 6 ? 4 : 0;   // liegt man hinten, riskiert man mehr
      if (du + topf >= ziel || topf >= grenze + eile) { du += topf; status.textContent = `Behält ${topf}.`; topf = 0; break; }
    }
    draw(); if (du >= ziel) return finish(false, 'Verloren – aber es war knapp.');
    await new Promise((r) => setTimeout(r, 500)); amZug = 'me'; status.textContent = 'Du bist dran.'; enable(true);
  };
  rollB.onclick = () => { if (amZug !== 'me') return; const w = 1 + Math.floor(Math.random() * 6); if (w === 1) { topf = 0; draw(w); status.textContent = 'Eine Eins! Dein Topf ist weg.'; amZug = 'du'; gegner(); return; } topf += w; draw(w); status.textContent = `${w} – weiter oder behalten?`; if (me + topf >= ziel) { me += topf; topf = 0; draw(); finish(true, 'Gewonnen! Die Runde geht auf dich.'); } };
  keepB.onclick = () => { if (amZug !== 'me' || topf === 0) return; me += topf; topf = 0; draw(); if (me >= ziel) return finish(true, 'Gewonnen!'); amZug = 'du'; gegner(); };
  status.textContent = 'Du fängst an. Wer zuerst 20 hat, gewinnt – eine Eins nimmt dir den Topf.';
}

// Gleichgewicht halten
function balance(ctx) {
  const { stage, status, btns, schwer, finish } = ctx;
  const dauer = 6 + 2 * schwer; let x = 0, v = 0, t = 0, left = false, right = false;
  const bar = el('div', 'mg-bar balance'), safe = el('div', 'mg-zone'), m = el('div', 'mg-marker'); safe.style.left = '20%'; safe.style.width = '60%'; bar.append(safe, m);
  const pg = el('div', 'mg-prog'); const pgi = el('span'); pg.append(pgi); stage.append(bar, pg);
  const lb = el('button', 'px-btn mg-main', '◀'), rb = el('button', 'px-btn mg-main', '▶');
  const bind = (b, set) => { b.onpointerdown = (e) => { e.preventDefault(); set(true); }; b.onpointerup = b.onpointerleave = () => set(false); };
  bind(lb, (s) => { left = s; }); bind(rb, (s) => { right = s; }); btns.append(lb, rb, ctx.give);
  onKey(ctx, (e) => { if (e.code === 'ArrowLeft') { left = true; e.preventDefault(); } if (e.code === 'ArrowRight') { right = true; e.preventDefault(); } });
  const up = (e) => { if (e.code === 'ArrowLeft') left = false; if (e.code === 'ArrowRight') right = false; }; window.addEventListener('keyup', up); ctx.cleanups.push(() => window.removeEventListener('keyup', up));
  status.textContent = 'Los geht’s – ruhig bleiben.';
  loop(ctx, (dt) => {
    t += dt; const sturm = 0.6 + 0.35 * schwer + t * 0.05;
    v += (rnd(-1, 1) * sturm + x * (0.9 + 0.3 * schwer)) * dt; v += ((right ? 1.6 : 0) - (left ? 1.6 : 0)) * dt; v *= 0.985; x += v * dt;
    m.style.left = (0.5 + x / 2) * 100 + '%'; pgi.style.width = Math.min(1, t / dauer) * 100 + '%';
    if (Math.abs(x) > 0.6) safe.classList.add('warn'); else safe.classList.remove('warn');
    if (Math.abs(x) >= 1) return finish(false, 'Du verlierst den Halt!');
    if (t >= dauer) return finish(true, 'Sicher drüben.');
  });
}

/* ═════════ Neue Minispiele ═════════ */

// Schleichen: vorrücken, solange die Wache wegsieht
function schleichen(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const tr = el('div', 'mg-schleich'), du = el('div', 'mg-schleich-du', '🧍'), w = el('div', 'mg-schleich-wache', T.wache === 'Händler' ? '🧔' : '💂'), licht = el('div', 'mg-schleich-licht weg');
  tr.append(licht, du, w); const pins = el('div', 'mg-pins'); stage.append(tr, pins);
  let pos = 0, gehen = false, leben = Math.max(1, 4 - schwer), zust = 'weg', bis = performance.now() + rnd(1800, 3200);
  const speed = 0.085 - 0.01 * schwer, warn = [700, 520, 380][schwer - 1];
  const draw = () => { du.style.left = (4 + pos * 80) + '%'; du.classList.toggle('geht', gehen); pins.textContent = '♥'.repeat(leben) + '   ' + Math.round(pos * 100) + ' %'; };
  const b = el('button', 'px-btn mg-main', 'Schleichen'); btns.append(b, ctx.give);
  b.onpointerdown = (e) => { e.preventDefault(); gehen = true; }; b.onpointerup = b.onpointerleave = () => { gehen = false; };
  onKey(ctx, (e) => { if (e.code === 'Space') { e.preventDefault(); gehen = true; } });
  const up = (e) => { if (e.code === 'Space') gehen = false; }; window.addEventListener('keyup', up); ctx.cleanups.push(() => window.removeEventListener('keyup', up));
  status.textContent = `${T.wache || 'Die Wache'} sieht weg. Los.`; draw();
  loop(ctx, (dt, now) => {
    if (now > bis) {
      if (zust === 'weg') { zust = 'dreht'; bis = now + warn; status.textContent = 'Das Licht flackert …'; }
      else if (zust === 'dreht') { zust = 'sieht'; bis = now + rnd(900, 1700); status.textContent = `${T.wache || 'Die Wache'} sieht her!`; }
      else { zust = 'weg'; bis = now + rnd(1400, 3000) - 300 * schwer; status.textContent = 'Sie sieht wieder weg.'; }
      licht.className = 'mg-schleich-licht ' + zust;
    }
    if (gehen) {
      if (zust === 'sieht') {
        leben--; gehen = false; pos = Math.max(0, pos - 0.25); status.textContent = 'Gesehen! Zurück in den Schatten.'; bis = now + 900; zust = 'weg'; licht.className = 'mg-schleich-licht weg';
        if (leben <= 0) return finish(false, 'Man hat dich entdeckt.');
      } else pos += speed * dt * 4;
    }
    if (pos >= 1) return finish(true, 'Ungesehen vorbei.');
    draw();
  });
}

// Feilschen: Gebote mit Hinweisen aus der Miene des Händlers
function feilschen(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const start = 40 + Math.round(rnd(0, 6)) * 5, grenze = Math.round(start * rnd(0.62, 0.74)), gut = Math.round(start * (0.9 - 0.04 * schwer));
  let geduld = 6 - schwer, gebot = Math.round(start * 0.6), letzte = start;
  const box = el('div', 'mg-feilsch'), gesicht = el('div', 'mg-feilsch-gesicht', '😐'), info = el('div', 'small'), ged = el('div', 'mg-pins');
  const zahl = el('div', 'mg-feilsch-zahl'); box.append(gesicht, info, zahl, ged); stage.append(box);
  const draw = () => { zahl.innerHTML = `Dein Gebot: <b>${gebot}</b> Silber`; ged.textContent = 'Geduld ' + '●'.repeat(Math.max(0, geduld)) + '○'.repeat(Math.max(0, 6 - schwer - geduld)); info.textContent = `${T.haendler || 'Der Händler'} will ${letzte} Silber. Ein guter Preis wäre ${gut} oder weniger.`; };
  const minus = el('button', 'px-btn', '− 5'), minus1 = el('button', 'px-btn', '− 1'), plus1 = el('button', 'px-btn', '+ 1'), plus = el('button', 'px-btn', '+ 5'), biet = el('button', 'px-btn mg-main', 'Anbieten');
  minus.onclick = () => { gebot = Math.max(1, gebot - 5); draw(); }; minus1.onclick = () => { gebot = Math.max(1, gebot - 1); draw(); };
  plus.onclick = () => { gebot = Math.min(letzte, gebot + 5); draw(); }; plus1.onclick = () => { gebot = Math.min(letzte, gebot + 1); draw(); };
  biet.onclick = () => {
    if (gebot >= grenze) {
      gesicht.textContent = '😏';
      if (gebot <= gut) return finish(true, `„Abgemacht.“ Für ${gebot} Silber – ein guter Handel.`);
      return finish(false, `„Abgemacht.“ ${gebot} Silber – er reibt sich die Hände. Da wäre mehr drin gewesen.`);
    }
    const abstand = (grenze - gebot) / start;
    if (abstand > 0.18) { geduld -= 2; gesicht.textContent = '😠'; status.textContent = '„Lächerlich! Wollt Ihr mich beleidigen?“'; }
    else if (abstand > 0.08) { geduld -= 1; gesicht.textContent = '🤨'; status.textContent = '„Hm. Nein. So nicht.“'; letzte = Math.max(grenze, letzte - Math.round(rnd(1, 4))); }
    else { geduld -= 1; gesicht.textContent = '🤔'; status.textContent = '„Ihr seid nah dran … aber nein.“'; letzte = Math.max(grenze, letzte - Math.round(rnd(2, 6))); }
    if (geduld <= 0) return finish(false, '„Genug. Sucht Euch einen anderen Dummen.“ Er wendet sich ab.');
    draw();
  };
  btns.append(minus, minus1, plus1, plus, biet, ctx.give); status.textContent = `${T.haendler || 'Der Händler'} verschränkt die Arme und wartet.`; draw();
}

// Flussfahrt: Spur wechseln, Hindernissen ausweichen
function floss(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const fl = el('div', 'mg-fluss' + (T.hindernis?.[0] === 'Tanne' ? ' schnee' : '')), boot = el('div', 'mg-fluss-floss', T.hindernis?.[0] === 'Tanne' ? '🛷' : '🛶'); fl.append(boot);
  const pins = el('div', 'mg-pins'), pg = el('div', 'mg-prog'), pgi = el('span'); pg.append(pgi); stage.append(fl, pins, pg);
  const ICON = { Fels: '🪨', Treibholz: '🪵', Strudel: '🌀', Tanne: '🌲', Stein: '🪨', Wurzel: '🪵' };
  let spur = 1, leben = Math.max(1, 4 - schwer), t = 0, next = 0.6; const dauer = 18 + 4 * schwer, hin = [];
  const setz = () => { boot.style.left = (17 + spur * 33) + '%'; pins.textContent = '♥'.repeat(Math.max(0, leben)); };
  const L = el('button', 'px-btn mg-main', '◀'), R = el('button', 'px-btn mg-main', '▶');
  L.onclick = () => { spur = Math.max(0, spur - 1); setz(); }; R.onclick = () => { spur = Math.min(2, spur + 1); setz(); }; btns.append(L, R, ctx.give);
  onKey(ctx, (e) => { if (e.code === 'ArrowLeft') { e.preventDefault(); L.onclick(); } if (e.code === 'ArrowRight') { e.preventDefault(); R.onclick(); } });
  setz(); status.textContent = 'Die Strömung packt dich.';
  loop(ctx, (dt) => {
    t += dt; pgi.style.width = Math.min(1, t / dauer) * 100 + '%';
    if (t >= dauer) return finish(true, 'Heil unten angekommen.');
    if (t > next) {
      const frei = Math.floor(Math.random() * 3), n = schwer >= 3 && Math.random() < 0.35 ? 2 : 1;
      const spuren = [0, 1, 2].filter((x) => x !== frei).sort(() => Math.random() - 0.5).slice(0, n);
      for (const s2 of spuren) { const name = pick(T.hindernis || ['Fels']); const e = el('div', 'mg-fluss-hin', ICON[name] || '🪨'); e.title = name; fl.append(e); hin.push({ e, s: s2, y: -0.12 }); }
      next = t + Math.max(0.55, 1.3 - 0.15 * schwer - t * 0.012);
    }
    const v = 0.42 + 0.1 * schwer + t * 0.008;
    for (let i = hin.length - 1; i >= 0; i--) {
      const h = hin[i]; h.y += v * dt; h.e.style.top = h.y * 100 + '%'; h.e.style.left = (17 + h.s * 33) + '%';
      if (!h.hit && h.y > 0.74 && h.y < 0.9 && h.s === spur) { h.hit = true; leben--; h.e.classList.add('treffer'); status.textContent = `Rums – ${h.e.title}!`; setz(); if (leben <= 0) return finish(false, 'Das Floß zerbricht unter dir. Du rettest dich ans Ufer.'); }
      if (h.y > 1.1) { h.e.remove(); hin.splice(i, 1); }
    }
  });
}

// Takt: Zeichen fallen in drei Spuren
function takt(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const f = el('div', 'mg-takt'), lin = el('div', 'mg-takt-linie'); f.append(lin); stage.append(f);
  const pins = el('div', 'mg-pins'); stage.append(pins);
  const zeichen = T.zeichen || ['⟵', '•', '⟶'], gesamt = 14 + 4 * schwer, need = Math.ceil(gesamt * (0.55 + 0.08 * schwer));
  let erzeugt = 0, treffer = 0, fehl = 0, t = 0, next = 0.8; const noten = [], tempo = 0.32 + 0.08 * schwer;
  const draw = () => { pins.textContent = `Im Takt: ${treffer} von ${need}   ·   noch ${gesamt - erzeugt + noten.length} Zeichen`; };
  const hau = (s2) => {
    const n = noten.filter((x) => x.s === s2 && !x.weg).sort((a, b) => b.y - a.y)[0];
    if (n && Math.abs(n.y - 0.84) < 0.085) { n.weg = true; n.e.classList.add('ok'); setTimeout(() => n.e.remove(), 160); treffer++; status.textContent = 'Im Takt!'; }
    else { fehl++; status.textContent = 'Aus dem Takt.'; }
    draw(); if (treffer >= need) finish(true, 'Wie aus einem Guss.');
  };
  const tasten = zeichen.map((z, i) => { const b = el('button', 'px-btn mg-main mg-takt-knopf', z); b.onpointerdown = (e) => { e.preventDefault(); hau(i); }; return b; });
  btns.append(...tasten, ctx.give);
  onKey(ctx, (e) => { const i = { KeyA: 0, ArrowLeft: 0, KeyS: 1, ArrowDown: 1, Space: 1, KeyD: 2, ArrowRight: 2 }[e.code]; if (i != null && !e.repeat) { e.preventDefault(); hau(i); } });
  draw(); status.textContent = 'Hör auf den Takt …';
  loop(ctx, (dt) => {
    t += dt;
    if (erzeugt < gesamt && t > next) { const s2 = Math.floor(Math.random() * 3); const e = el('div', 'mg-takt-note', zeichen[s2]); e.style.left = (17 + s2 * 33) + '%'; f.append(e); noten.push({ e, s: s2, y: 0 }); erzeugt++; next = t + (Math.random() < 0.25 ? 0.45 : 0.9) / (0.8 + 0.2 * schwer); }
    for (let i = noten.length - 1; i >= 0; i--) { const n = noten[i]; if (n.weg) { noten.splice(i, 1); continue; } n.y += tempo * dt; n.e.style.top = n.y * 100 + '%'; if (n.y > 1) { n.e.remove(); noten.splice(i, 1); fehl++; draw(); } }
    if (erzeugt >= gesamt && !noten.length) return finish(treffer >= need, treffer >= need ? 'Wie aus einem Guss.' : 'Zu oft aus dem Takt.');
  });
}

// Hütchenspiel: dem Stein folgen
function huetchen(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const f = el('div', 'mg-huet'); stage.append(f); const pins = el('div', 'mg-pins'); stage.append(pins);
  const n = schwer >= 3 ? 4 : 3, becher = Array.from({ length: n }, () => { const b = el('button', 'mg-huet-becher', T.becher === 'Mantel' ? '🧥' : '⛉'); f.append(b); return b; });
  let platz = becher.map((_, i) => i), stein = 0, runde = 0, siege = 0, wahl = false;
  const setz = (ms = 260) => becher.forEach((b, i) => { b.style.transition = `left ${ms}ms ease-in-out`; b.style.left = (8 + platz[i] * (84 / (n - 1))) + '%'; b.style.marginLeft = '-24px'; });
  const draw = () => { pins.textContent = `Runde ${runde + 1} von 3   ·   gewonnen: ${siege}`; };
  const warte = (ms) => new Promise((r) => setTimeout(r, ms));
  btns.append(ctx.give);
  const runde_ = async () => {
    wahl = false; draw(); stein = Math.floor(Math.random() * n); platz = becher.map((_, i) => i); setz(0);
    becher.forEach((b, i) => b.classList.toggle('stein', i === stein)); status.textContent = `Hier liegt der ${T.ding || 'Stein'} …`; await warte(1300);
    becher.forEach((b) => b.classList.remove('stein')); status.textContent = 'Augen auf!';
    const zuege = 4 + 2 * schwer + runde * 2, ms = Math.max(180, 480 - 90 * schwer - runde * 40);
    for (let z = 0; z < zuege; z++) { if (ctx.cleanups.done) return; const a = Math.floor(Math.random() * n); let b = Math.floor(Math.random() * (n - 1)); if (b >= a) b++; const ia = platz.indexOf(a), ib = platz.indexOf(b); platz[ia] = b; platz[ib] = a; setz(ms); await warte(ms + 40); }
    status.textContent = `Wo ist der ${T.ding || 'Stein'}?`; wahl = true;
  };
  becher.forEach((b, i) => { b.onclick = async () => {
    if (!wahl) return; wahl = false; b.classList.add('auf'); becher[stein].classList.add('stein');
    const ok = i === stein; if (ok) siege++; status.textContent = ok ? 'Richtig!' : 'Daneben.'; runde++;
    await warte(1100); becher.forEach((x) => x.classList.remove('auf', 'stein'));
    if (siege >= 2) return finish(true, 'Dir entgeht nichts.'); if (runde - siege >= 2) return finish(false, 'Die Hände waren schneller als deine Augen.');
    runde_();
  }; });
  setz(0); runde_();
}

// Paare finden
function paare(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const n = schwer === 1 ? 4 : schwer === 2 ? 6 : 8, sym = shuffle(T.symbole || THEMEN.paare.symbole).slice(0, n), karten = shuffle([...sym, ...sym]);
  const g = el('div', 'mg-grid paare' + (n === 8 ? ' gross' : '')); stage.append(g); const pins = el('div', 'mg-pins'); stage.append(pins);
  let offen = [], gefunden = 0, fehler = 0, sperre = false; const maxF = n + 4 - schwer;
  const draw = () => { pins.textContent = `Paare: ${gefunden} von ${n}   ·   Fehlgriffe: ${fehler} von ${maxF}`; };
  karten.forEach((s2) => { const b = el('button', 'mg-cell karte', ''); b.onclick = () => {
    if (sperre || b.classList.contains('offen')) return;
    b.textContent = s2; b.classList.add('offen'); offen.push([b, s2]);
    if (offen.length < 2) return;
    const [[b1, x1], [b2, x2]] = offen; offen = [];
    if (x1 === x2) { gefunden++; b1.classList.add('ok'); b2.classList.add('ok'); status.textContent = 'Ein Paar!'; draw(); if (gefunden >= n) finish(true, 'Alles richtig zugeordnet.'); return; }
    fehler++; draw(); status.textContent = 'Passt nicht.'; sperre = true;
    if (fehler >= maxF) { setTimeout(() => finish(false, 'Du kommst durcheinander.'), 500); return; }
    setTimeout(() => { b1.textContent = b2.textContent = ''; b1.classList.remove('offen'); b2.classList.remove('offen'); sperre = false; }, 800);
  }; g.append(b); });
  btns.append(ctx.give); draw(); status.textContent = 'Deck zwei Karten auf.';
}

// Stapeln: Teil gleitet, im richtigen Moment fallen lassen
function stapeln(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const f = el('div', 'mg-stapel' + (T.teil === 'Stein' ? ' stein' : '')); stage.append(f); const pins = el('div', 'mg-pins'); stage.append(pins);
  const ziel = 6 + 2 * schwer, H = 16; let lage = [{ l: 0.3, w: 0.4 }], x = 0, dir = 1, w = 0.4, v = 0.45 + 0.12 * schwer;
  const teile = [];
  const neu = (st) => { const e = el('div', 'mg-stapel-teil'); e.style.left = st.l * 100 + '%'; e.style.width = st.w * 100 + '%'; f.append(e); teile.push(e); return e; };
  neu(lage[0]); const bew = el('div', 'mg-stapel-teil bewegt'); f.append(bew);
  const sicht = () => { const ab = Math.max(0, lage.length - 7); teile.forEach((e, i) => { e.style.bottom = (i - ab) * H + 'px'; e.hidden = i < ab; }); bew.style.bottom = (lage.length - ab) * H + 'px'; };
  const draw = () => { pins.textContent = `Höhe: ${lage.length - 1} von ${ziel}`; bew.style.width = w * 100 + '%'; };
  const fall = () => {
    const unten = lage[lage.length - 1], l = Math.max(x, unten.l), r = Math.min(x + w, unten.l + unten.w);
    if (r - l <= 0.01) return finish(false, `Das ${T.teil || 'Teil'} fällt daneben – der Stapel ist fertig.`);
    const ab = w - (r - l); w = r - l; lage.push({ l, w }); neu({ l, w }); status.textContent = ab < 0.012 ? 'Genau drauf!' : 'Ein Stück bricht ab.';
    if (ab < 0.012) { w = Math.min(0.4, w + 0.01); }
    if (lage.length - 1 >= ziel) { sicht(); return finish(true, 'Hoch und gerade.'); }
    v *= 1.05; x = Math.random() < 0.5 ? 0 : 1 - w; dir = x === 0 ? 1 : -1; sicht(); draw();
  };
  const b = el('button', 'px-btn mg-main', 'Fallen lassen'); b.onclick = fall; btns.append(b, ctx.give);
  onKey(ctx, (e) => { if ((e.code === 'Space' || e.code === 'Enter') && !e.repeat) { e.preventDefault(); fall(); } });
  sicht(); draw(); status.textContent = 'Im richtigen Moment loslassen.';
  loop(ctx, (dt) => { x += dir * v * dt; if (x + w > 1) { x = 1 - w; dir = -1; } if (x < 0) { x = 0; dir = 1; } bew.style.left = x * 100 + '%'; });
}

// Höhle: Labyrinth im Fackelschein
function hoehle(ctx) {
  const { stage, status, btns, schwer, T, finish } = ctx;
  const N = 5 + 2 * schwer, wand = Array.from({ length: N }, () => Array.from({ length: N }, () => ({ o: true, u: true, r: true, l: true })));
  // Labyrinth (Tiefensuche)
  const st = [[0, 0]], seen = new Set(['0,0']);
  while (st.length) {
    const [x, y] = st[st.length - 1], nb = [[1, 0, 'r', 'l'], [-1, 0, 'l', 'r'], [0, 1, 'u', 'o'], [0, -1, 'o', 'u']].map(([dx, dy, a, b]) => [x + dx, y + dy, a, b]).filter(([nx, ny]) => nx >= 0 && ny >= 0 && nx < N && ny < N && !seen.has(nx + ',' + ny));
    if (!nb.length) { st.pop(); continue; }
    const [nx, ny, a, b] = pick(nb); wand[y][x][a] = false; wand[ny][nx][b] = false; seen.add(nx + ',' + ny); st.push([nx, ny]);
  }
  for (let k = 0; k < N; k++) { const x = Math.floor(rnd(1, N - 1)), y = Math.floor(rnd(1, N - 1)); if (x + 1 < N) { wand[y][x].r = false; wand[y][x + 1].l = false; } }  // ein paar Schleifen
  const g = el('div', 'mg-hoehle'); g.style.gridTemplateColumns = `repeat(${N}, 1fr)`; stage.append(g); const pg = el('div', 'mg-prog'), pgi = el('span'); pg.append(pgi); stage.append(pg);
  const zellen = []; for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const c = el('div', 'mg-h-zelle'); const w2 = wand[y][x]; c.style.borderWidth = `${w2.o ? 2 : 0}px ${w2.r ? 2 : 0}px ${w2.u ? 2 : 0}px ${w2.l ? 2 : 0}px`; g.append(c); zellen.push(c); }
  let px0 = 0, py0 = 0, licht = 1, gesehen = new Set(); const dauer = 22 + 9 * N / 5 - 3 * schwer, radius = schwer >= 3 ? 1 : 2;
  const draw = () => { for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const c = zellen[y * N + x], d = Math.abs(x - px0) + Math.abs(y - py0), nah = d <= radius; if (nah) gesehen.add(x + ',' + y); c.className = 'mg-h-zelle' + (nah ? ' hell' : gesehen.has(x + ',' + y) ? ' gesehen' : ''); c.textContent = x === px0 && y === py0 ? '🔥' : x === N - 1 && y === N - 1 && (nah || gesehen.has(x + ',' + y)) ? '⌂' : ''; } };
  const geh = (dx, dy) => { const w2 = wand[py0][px0]; if ((dx === 1 && w2.r) || (dx === -1 && w2.l) || (dy === 1 && w2.u) || (dy === -1 && w2.o)) { status.textContent = 'Fels.'; return; } px0 += dx; py0 += dy; status.textContent = ''; draw(); if (px0 === N - 1 && py0 === N - 1) finish(true, 'Frische Luft – du bist draußen.'); };
  const mk = (t, dx, dy) => { const b = el('button', 'px-btn mg-main mg-pfeil', t); b.onclick = () => geh(dx, dy); return b; };
  btns.append(mk('◀', -1, 0), mk('▲', 0, -1), mk('▼', 0, 1), mk('▶', 1, 0), ctx.give);
  onKey(ctx, (e) => { const m = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[e.code]; if (m) { e.preventDefault(); geh(...m); } });
  draw(); status.textContent = `Der Ausgang liegt irgendwo unten rechts. ${T.licht || 'Die Fackel'} brennt.`;
  loop(ctx, (dt) => { licht -= dt / dauer; pgi.style.width = Math.max(0, licht) * 100 + '%'; if (licht <= 0) return finish(false, 'Das Licht erlischt. Du tastest dich zurück, wie du gekommen bist.'); });
}

// Schiebebild 3×3 (bei schwer 4×4 nicht – das wäre zu lang; dafür weniger Zeit)
function schiebe(ctx) {
  const { stage, status, btns, schwer, finish } = ctx;
  const R = ['', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII'];
  let feld = [1, 2, 3, 4, 5, 6, 7, 8, 0];
  const nachbarn = (i) => [i - 3, i + 3, i % 3 ? i - 1 : -1, i % 3 < 2 ? i + 1 : -1].filter((j) => j >= 0 && j < 9);
  for (let k = 0, leer = 8, alt = -1; k < 14 + 10 * schwer; k++) { const nb = nachbarn(leer).filter((j) => j !== alt); const j = pick(nb); feld[leer] = feld[j]; feld[j] = 0; alt = leer; leer = j; }
  const g = el('div', 'mg-schiebe'); stage.append(g); const pg = el('div', 'mg-prog'), pgi = el('span'); pg.append(pgi); stage.append(pg);
  let zuege = 0, t = 0; const dauer = 120 - 25 * schwer;
  const draw = () => { g.innerHTML = ''; feld.forEach((n, i) => { const b = el('button', n ? (n === i + 1 ? 'richtig' : '') : 'leer', n ? R[n] : ''); b.onclick = () => { const leer = feld.indexOf(0); if (!nachbarn(leer).includes(i)) return; feld[leer] = feld[i]; feld[i] = 0; zuege++; draw(); if (feld.join() === '1,2,3,4,5,6,7,8,0') finish(true, `Wieder ganz – nach ${zuege} Zügen.`); }; g.append(b); }); status.textContent = `Züge: ${zuege}`; };
  btns.append(ctx.give); draw();
  loop(ctx, (dt) => { t += dt; pgi.style.width = Math.max(0, 1 - t / dauer) * 100 + '%'; if (t >= dauer) return finish(false, 'Die Zeit ist um.'); });
}

// Waage: die schwerere Münze finden
function waage(ctx) {
  const { stage, status, btns, schwer, finish } = ctx;
  const n = schwer === 1 ? 6 : 9, falsch = Math.floor(Math.random() * n); let max = schwer === 3 ? 2 : 3, gewogen = 0, wahlModus = false;
  const lage = Array(n).fill(0);   // 0 = Tisch, 1 = links, 2 = rechts
  const box = el('div', 'mg-waage'), balken = el('div', 'mg-waage-balken'), sl = el('span'), sr = el('span'); balken.append(sl, sr);
  const tisch = el('div', 'mg-waage-tisch'), log = el('div', 'small mg-waage-log'); box.append(balken, tisch, log); stage.append(box);
  const muenzen = Array.from({ length: n }, (_, i) => { const b = el('button', 'mg-muenze', String.fromCharCode(65 + i)); b.onclick = () => klick(i); return b; });
  const draw = () => {
    tisch.innerHTML = ''; sl.innerHTML = ''; sr.innerHTML = '';
    muenzen.forEach((b, i) => { (lage[i] === 1 ? sl : lage[i] === 2 ? sr : tisch).append(b); });
    wiegB.textContent = `Wiegen (${max - gewogen} übrig)`; wiegB.disabled = wahlModus || gewogen >= max;
  };
  const klick = (i) => {
    if (wahlModus) { const ok = i === falsch; muenzen[falsch].classList.add('falsch'); return finish(ok, ok ? `Münze ${String.fromCharCode(65 + i)} – sie ist es. Bleiern unter dem Silber.` : `Leider nein. Es war Münze ${String.fromCharCode(65 + falsch)}.`); }
    lage[i] = (lage[i] + 1) % 3; balken.style.transform = 'rotate(0deg)'; draw();
  };
  const wiegB = el('button', 'px-btn mg-main', 'Wiegen'), waehlB = el('button', 'px-btn', 'Münze wählen');
  wiegB.onclick = () => {
    const L = lage.map((x, i) => x === 1 ? i : -1).filter((i) => i >= 0), Rr = lage.map((x, i) => x === 2 ? i : -1).filter((i) => i >= 0);
    if (!L.length || !Rr.length) { status.textContent = 'Leg auf beide Schalen etwas.'; return; }
    const wl = L.length + (L.includes(falsch) ? 0.3 : 0), wr = Rr.length + (Rr.includes(falsch) ? 0.3 : 0); gewogen++;
    const erg = wl > wr ? 'links schwerer' : wr > wl ? 'rechts schwerer' : 'im Gleichgewicht';
    balken.style.transform = `rotate(${wl > wr ? -9 : wr > wl ? 9 : 0}deg)`;
    log.innerHTML += `<div>${L.map((i) => String.fromCharCode(65 + i)).join('')} gegen ${Rr.map((i) => String.fromCharCode(65 + i)).join('')}: <b>${erg}</b></div>`;
    status.textContent = gewogen >= max ? 'Keine Wägung mehr. Welche ist es?' : 'Gewogen. Leg neu oder wähle.'; if (gewogen >= max) { wahlModus = true; muenzen.forEach((b) => b.classList.add('waehlbar')); } draw();
  };
  waehlB.onclick = () => { wahlModus = true; muenzen.forEach((b) => b.classList.add('waehlbar')); status.textContent = 'Tipp die Münze an, die du für falsch hältst.'; draw(); };
  btns.append(wiegB, waehlB, ctx.give); status.textContent = 'Tipp Münzen an: einmal = linke Schale, zweimal = rechte, dreimal = zurück.'; draw();
}
