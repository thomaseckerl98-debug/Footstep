// Quest-Fenster: Szenenbild (Held + Begleiter), bei Reisen ein Ausschnitt der Weltkarte mit deiner Position, Wahlmöglichkeiten, Würfelzeilen.
// Gewürfelt und entschieden wird nur auf dem Server (quest_choose); hier wird nur gezeigt.
import { sheetData, SW, SH } from './chars.js?v=24';
import { playMinigame } from './minigames.js?v=5';
import { playBattle } from './horde.js?v=39';
import { iconURL } from './kampf_icons.js?v=4';

const LW = 240, LH = 100, GROUND = 88;
const esc = (t) => String(t ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
function rng(seed) { let a = seed >>> 0; return () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const sheetCanvas = (plan) => { const sh = sheetData(plan), cv = document.createElement('canvas'); cv.width = sh.w; cv.height = sh.h; cv.getContext('2d').putImageData(new ImageData(sh.data, sh.w, sh.h), 0, 0); return cv; };

/* ───────── Hintergründe (einfache Pixel-Formen, schnell genug für jedes Bild) ───────── */
const SKY = { dorf: ['#9cb8c8', '#e8d8b0'], wald: ['#7fa0a8', '#c8d0a8'], mine: ['#8a98a8', '#c8c0a8'], stollen: ['#0c0a0a', '#1a1412'], feuer: ['#0a1020', '#24304a'], berg: ['#a8b8c8', '#e8eef0'], fluss: ['#8cb0c0', '#d8e0c8'], ruine: ['#8a94a0', '#c8c4b0'], hoehle: ['#0c0a0a', '#1a1412'], stadt: ['#9ab4c8', '#e8dcc0'], burg: ['#1c1814', '#2e2620'], insel: ['#4a9ad4', '#d4eef0'] };
function grad(c, a, b) { const g = c.createLinearGradient(0, 0, 0, LH); g.addColorStop(0, a); g.addColorStop(1, b); c.fillStyle = g; c.fillRect(0, 0, LW, LH); }
function conifer(c, x, base, h, col) { c.fillStyle = col; for (let i = 0; i < h; i++) { const w = Math.max(1, Math.round((i / h) * h * 0.42)); c.fillRect(Math.round(x - w / 2), base - h + i, w, 1); } }
function treeRow(c, off, seed, base, hMin, hMax, col, gap) {
  const r = rng(seed), list = []; for (let x = 0; x < LW + 400; x += gap) list.push([x + r() * gap * 0.8, hMin + r() * (hMax - hMin)]);
  const span = LW + 400; for (const [x, h] of list) { const xx = ((x - off) % span + span) % span - 40; conifer(c, xx, base, Math.round(h), col); }
}
function hills(c, off, base, amp, col, k) { c.fillStyle = col; for (let x = 0; x < LW; x++) { const y = base - Math.round(amp * (0.5 + 0.5 * Math.sin((x + off) * k) * Math.cos((x + off) * k * 0.37))); c.fillRect(x, y, 1, LH - y); } }
function house(c, x, y, w, h, wall, roof) { c.fillStyle = wall; c.fillRect(x, y - h, w, h); c.fillStyle = roof; for (let i = 0; i < 7; i++) c.fillRect(x + 4 - i, y - h - 7 + i, w - 8 + i * 2, 1); c.fillStyle = '#e8b860'; c.fillRect(x + 3, y - h + 3, 2, 2); }

function drawBackground(c, ort, t, travel) {
  const sky = SKY[ort] || SKY.wald; grad(c, sky[0], sky[1]);
  const off = travel ? t * 0.018 : 0;
  if (ort === 'stollen') {
    const r = rng(9); c.fillStyle = '#2a2420'; for (let i = 0; i < 70; i++) { const x = r() * LW, y = r() * LH, s = 3 + r() * 9; c.fillRect(x, y, s, s * 0.7); }
    c.fillStyle = '#5a3c22'; for (const x of [30, 120, 210]) { c.fillRect(x, 20, 4, GROUND - 20); c.fillRect(x - 10, 18, 24, 4); }
    c.fillStyle = '#1e1814'; c.fillRect(0, GROUND, LW, LH - GROUND);
    return;
  }
  if (ort === 'burg') {
    // Thronsaal: Steinwände, Säulen, Banner mit dem goldenen Hirsch, Fackeln
    const r = rng(5); for (let y = 0; y < GROUND; y += 6) for (let x = (y / 6) % 2 ? -6 : 0; x < LW; x += 12) { c.fillStyle = r() < 0.5 ? '#3a3228' : '#433a2e'; c.fillRect(x, y, 11, 5); }
    for (const x of [20, 70, 170, 220]) { c.fillStyle = '#5a5044'; c.fillRect(x - 5, 8, 10, GROUND - 8); c.fillStyle = '#6e6456'; c.fillRect(x - 5, 8, 3, GROUND - 8); c.fillStyle = '#4a4034'; c.fillRect(x - 7, 6, 14, 4); }
    for (const x of [45, 195]) { c.fillStyle = '#2e5a2a'; c.fillRect(x - 7, 10, 14, 34); c.fillStyle = '#d8a531'; c.fillRect(x - 2, 18, 4, 9); c.fillRect(x - 5, 16, 2, 4); c.fillRect(x + 3, 16, 2, 4); c.beginPath(); c.moveTo(x - 7, 44); c.lineTo(x, 50); c.lineTo(x + 7, 44); c.fill(); }
    for (const x of [95, 145]) { const f = 0.6 + 0.4 * Math.sin(t * 0.012 + x); c.fillStyle = `rgba(255,170,70,${0.18 * f})`; c.beginPath(); c.arc(x, 30, 22, 0, 7); c.fill(); c.fillStyle = '#5a3a22'; c.fillRect(x - 1, 30, 2, 8); c.fillStyle = f > 0.7 ? '#ffd060' : '#ff8a30'; c.fillRect(x - 2, 25, 4, 5); }
    c.fillStyle = '#6a1e1a'; c.fillRect(100, GROUND - 2, 40, LH - GROUND + 2); c.fillStyle = '#2a221a'; c.fillRect(0, GROUND, 100, LH - GROUND); c.fillRect(140, GROUND, LW - 140, LH - GROUND);
    c.fillStyle = '#8a6a2a'; c.fillRect(112, 40, 16, 22); c.fillStyle = '#d8a531'; c.fillRect(110, 36, 20, 5); c.fillRect(112, 62, 16, 4);
    return;
  }
  if (ort === 'insel') {
    // Sonneninsel: Vulkan mit Schneehaube, türkises Meer, weiße Häuser, Palmen
    const vx = 168 - off * 0.05;
    for (let x = 0; x < LW; x++) { const d = Math.abs(x - vx), h = d < 72 ? Math.pow(1 - d / 72, 1.5) * 46 : 0; if (h > 0) { c.fillStyle = '#8c86a0'; c.fillRect(x, Math.round(58 - h), 1, Math.ceil(h)); if (h > 30) { c.fillStyle = '#f4f6fa'; c.fillRect(x, Math.round(58 - h), 1, Math.ceil((h - 30) * 0.7 + (x % 3))); } } }
    c.fillStyle = '#2a86b0'; c.fillRect(0, 56, LW, 14); c.fillStyle = '#4cc0c0'; c.fillRect(0, 66, LW, 10);
    for (let i = 0; i < 16; i++) { const x = (i * 37 + t * 0.006) % (LW + 20) - 10; c.fillStyle = 'rgba(255,255,255,.45)'; c.fillRect(Math.round(x), 58 + (i * 5) % 14, 6, 1); }
    { const sx = (t * 0.003) % (LW + 40) - 20; c.fillStyle = '#6a4628'; c.fillRect(sx, 60, 10, 2); c.fillStyle = '#f4ead0'; for (let i = 0; i < 8; i++) c.fillRect(sx + 5, 52 + i, 1 + i * 0.6, 1); }
    c.fillStyle = '#efdca6'; c.fillRect(0, 74, LW, LH - 74); c.fillStyle = '#f8f4e6'; c.fillRect(0, 74, LW, 1);
    const r = rng(21), hx = (x) => ((x - off) % 420 + 420) % 420 - 60;
    for (const [x0, w, h, dach] of [[20, 24, 16, 0], [50, 18, 12, 1], [196, 26, 18, 1], [300, 22, 15, 0]]) { const x = Math.round(hx(x0)); c.fillStyle = '#f8f2e4'; c.fillRect(x, GROUND - h, w, h); c.fillStyle = '#dccfb4'; c.fillRect(x + w - 5, GROUND - h, 5, h); if (dach) { c.fillStyle = '#c9704a'; for (let i = 0; i < 6; i++) c.fillRect(x - 2 + i, GROUND - h - 6 + i, w + 4 - i * 2 + 0, 1); } else { c.fillStyle = '#e8dcc2'; c.fillRect(x - 1, GROUND - h - 2, w + 2, 3); } c.fillStyle = '#3a8a9a'; c.fillRect(x + 4, GROUND - 9, 5, 9); c.fillRect(x + 12, GROUND - h + 5, 3, 4); }
    for (const [x0, h] of [[86, 42], [148, 34], [244, 46], [352, 38]]) { const x = hx(x0), nx = (k) => x + 5 * (k / h) ** 2; for (let k = 0; k < h; k++) { c.fillStyle = k % 4 ? '#93704c' : '#6a4c34'; c.fillRect(Math.round(nx(k)), GROUND - k, 2, 1); } for (let f = 0; f < 8; f++) { const a = -Math.PI * (0.03 + 0.94 * f / 7); for (let q = 0; q < 15; q++) { c.fillStyle = q < 10 ? '#5a8a42' : '#86a84e'; c.fillRect(Math.round(nx(h) + Math.cos(a) * q), Math.round(GROUND - h + Math.sin(a) * q * 0.7 + q * q * 0.05 + Math.sin(t * 0.001 + f) * q * 0.05), 1, 2); } } }
    c.fillStyle = '#d8c088'; c.fillRect(0, GROUND, LW, LH - GROUND); for (let i = 0; i < 60; i++) { c.fillStyle = r() < 0.5 ? '#c8ae78' : '#e8d29c'; c.fillRect((r() * LW) | 0, GROUND + 1 + ((r() * 10) | 0), 3, 1); }
    return;
  }
  if (ort === 'stadt') {
    // Stadtgasse: Fachwerkhäuser mit roten Dächern, Domturm, Markt
    hills(c, off * 0.3, 50, 6, '#8aa0a8', 0.03);
    c.fillStyle = '#9a9488'; c.fillRect(150, 6, 16, 50); for (let i = 0; i < 9; i++) c.fillRect(158 - i, -3 + i, i * 2 + 1, 1); c.fillStyle = '#d8a531'; c.fillRect(157, -4, 2, 3);
    const r = rng(11); let x = -((off * 2) % 34);
    while (x < LW + 30) { const w = 24 + Math.floor(r() * 10), h = 26 + Math.floor(r() * 16), top = GROUND - h;
      c.fillStyle = r() < 0.5 ? '#dccdb2' : '#e6d8bc'; c.fillRect(x, top, w, h); c.fillStyle = '#4a3424'; c.fillRect(x, top, w, 2); c.fillRect(x, top + Math.floor(h / 2), w, 1); c.fillRect(x + Math.floor(w / 2), top, 1, h);
      c.fillStyle = r() < 0.6 ? '#a8573c' : '#86412c'; for (let i = 0; i < 9; i++) c.fillRect(x - 2 + i, top - 9 + i, w + 4 - i * 2, 1);
      c.fillStyle = '#3a2a1c'; c.fillRect(x + 4, top + 6, 4, 5); c.fillRect(x + w - 8, top + 6, 4, 5); c.fillRect(x + Math.floor(w / 2) - 3, GROUND - 9, 6, 9);
      x += w + 4; }
    c.fillStyle = '#8a8070'; c.fillRect(0, GROUND, LW, LH - GROUND); c.fillStyle = '#9a9080'; for (let i = 0; i < LW; i += 6) c.fillRect(i + ((off * 2) % 6), GROUND + 2 + (i % 12 ? 0 : 3), 4, 2);
    return;
  }
  if (ort === 'feuer') {
    const r = rng(3); c.fillStyle = '#d8dcf0'; for (let i = 0; i < 40; i++) { const x = Math.floor(r() * LW), y = Math.floor(r() * 55); if (Math.sin(t * 0.002 + i * 1.7) < 0.7) c.fillRect(x, y, 1, 1); }
    hills(c, 0, 70, 10, '#141c28', 0.03); treeRow(c, 0, 5, 82, 14, 30, '#0c1410', 9);
    c.fillStyle = '#1c2418'; c.fillRect(0, GROUND, LW, LH - GROUND);
    return;
  }
  if (ort === 'mine') {
    hills(c, 0, 40, 14, '#8a8c94', 0.02);
    c.fillStyle = '#6a6c72'; c.beginPath(); c.moveTo(70, GROUND); c.lineTo(110, 22); c.lineTo(150, 30); c.lineTo(200, GROUND); c.fill();
    c.fillStyle = '#0a0808'; c.fillRect(124, 52, 26, GROUND - 52); c.fillStyle = '#6a4626'; c.fillRect(120, 48, 34, 5); c.fillRect(120, 48, 5, GROUND - 48); c.fillRect(149, 48, 5, GROUND - 48);
    treeRow(c, 0, 11, GROUND, 12, 24, '#3a5232', 26);
    c.fillStyle = '#6a6250'; c.fillRect(0, GROUND, LW, LH - GROUND);
    return;
  }
  if (ort === 'hoehle') return drawBackground(c, 'stollen', t, travel);
  if (ort === 'berg') {
    hills(c, off * 0.15, 30, 22, '#c8d0d8', 0.015); hills(c, off * 0.3, 52, 16, '#9aa4ac', 0.025);
    c.fillStyle = '#f4f6f8'; for (let x = 0; x < LW; x++) { const y = 30 - Math.round(22 * (0.5 + 0.5 * Math.sin((x + off * 0.15) * 0.015) * Math.cos((x + off * 0.15) * 0.015 * 0.37))); c.fillRect(x, y, 1, 4); }
    treeRow(c, off * 0.6, 61, 84, 12, 22, '#3a4a40', 23);
    c.fillStyle = '#e8ecef'; c.fillRect(0, GROUND - 2, LW, LH - GROUND + 2);
    return;
  }
  if (ort === 'ruine') {
    hills(c, 0, 50, 10, '#8a9690', 0.02); treeRow(c, 0, 71, 74, 10, 18, '#4a6250', 15);
    c.fillStyle = '#7a766c'; for (const [x, w, h] of [[120, 14, 34], [140, 8, 20], [176, 16, 44], [200, 6, 14]]) c.fillRect(x, GROUND - h, w, h);
    c.fillStyle = '#5a564e'; c.fillRect(176, GROUND - 44, 16, 3); c.fillRect(120, GROUND - 34, 14, 2);
    c.fillStyle = '#5a6a3c'; c.fillRect(0, GROUND - 2, LW, LH - GROUND + 2);
    return;
  }
  if (ort === 'fluss') {
    hills(c, off * 0.2, 46, 12, '#8aa0a0', 0.02); treeRow(c, off * 0.35, 81, 70, 10, 20, '#5a7a62', 11);
    c.fillStyle = '#4a6a34'; c.fillRect(0, GROUND - 10, LW, LH - GROUND + 10);
    c.fillStyle = '#3e6a88'; c.fillRect(0, GROUND - 4, LW, 8); c.fillStyle = '#9cc4dc'; for (let x = 0; x < LW; x += 9) c.fillRect((x + Math.floor(t / 90)) % LW, GROUND - 2, 4, 1);
    return;
  }
  // wald / dorf
  hills(c, off * 0.2, 46, 12, '#8aa0a0', 0.02);
  treeRow(c, off * 0.35, 21, 70, 10, 20, '#5a7a62', 11);
  if (ort === 'dorf') { house(c, 150, 80, 16, 10, '#a08a6a', '#5a3a2a'); house(c, 178, 82, 20, 12, '#9a8060', '#4a3024'); house(c, 128, 84, 12, 9, '#a89070', '#5a3a2a'); }
  treeRow(c, off * 0.6, 33, 84, 16, 30, '#3a5a3c', 17);
  c.fillStyle = ort === 'dorf' ? '#6a8a44' : '#4a6a34'; c.fillRect(0, GROUND - 2, LW, LH - GROUND + 2);
  c.fillStyle = '#8a7650'; c.fillRect(0, GROUND + 3, LW, 4);
  if (travel) treeRow(c, off * 1.4, 47, LH + 6, 26, 40, '#1e3220', 60);
}

// Ortsbild für Ortsbesuche (Stadt, Burg, Dorf)
export function ortBildCanvas(art, jz) {
  const cv = document.createElement('canvas'); cv.width = LW; cv.height = LH; cv.className = 'q-scene ort-bild'; const c = cv.getContext('2d'); drawBackground(c, art || 'dorf', 0, false);
  if (jz && jz !== 'sommer' && !['insel', 'stollen', 'hoehle', 'feuer', 'burg'].includes(art)) jahresFarben(c, jz);
  return cv;
}
// Jahreszeit im Ortsbild: alles Grüne wird weiß, rotgolden oder frisch; im Winter liegt Schnee auf den Kanten, Wasser trägt Eis
function jahresFarben(c, jz) {
  const im = c.getImageData(0, 0, LW, LH), d = im.data, src = new Uint8ClampedArray(d), r = rng(77), gruen = (i) => src[i + 1] > src[i] + 6 && src[i + 1] > src[i + 2] + 6 && src[i + 1] < 150;
  for (let y = 0; y < LH; y++) for (let x = 0; x < LW; x++) {
    const i = (y * LW + x) * 4, hell = (src[i] + src[i + 1] + src[i + 2]) / 3, boden = y >= GROUND - 10;
    let z = null, k = 1;
    if (gruen(i)) {
      if (jz === 'winter') { if (boden) z = [226, 233, 241]; else { z = y > 0 && !gruen(i - LW * 4) ? [240, 244, 250] : r() < 0.3 ? [214, 224, 234] : [70 + hell * 0.3, 92 + hell * 0.3, 96 + hell * 0.3]; } }
      else if (jz === 'herbst') { if (boden) { z = r() < 0.08 ? [196, 120, 52] : [134, 122, 66]; } else { const f = [[176, 92, 42], [198, 138, 52], [150, 66, 38], [122, 112, 58]][((x / 9) | 0) * 7 % 4]; const m = hell / 92; z = f.map((v) => v * m); } }
      else { z = boden ? (r() < 0.05 ? [244, 232, 176] : [126, 168, 78]) : [src[i] * 1.12 + 14, src[i + 1] * 1.18 + 14, src[i + 2] * 0.95]; }
    } else if (jz === 'winter' && src[i + 2] > src[i] + 40 && y > GROUND - 12) z = [176, 204, 222];
    else if (jz === 'winter' && y > 2 && y < GROUND - 2 && src[i] > src[i + 2] + 12 && hell < 170) { const o = i - LW * 4; if (src[o + 2] >= src[o] - 4) z = [242, 246, 251]; }
    else if (jz === 'winter' && y < 46) k = 0.25, z = [206, 214, 224];
    if (z) for (let q = 0; q < 3; q++) d[i + q] = src[i + q] * (1 - k) + z[q] * k;
  }
  c.putImageData(im, 0, 0);
}
export function dauerText(min) { min = Math.round(Number(min) || 0); if (min < 60) return `${Math.max(1, min)} Min.`; const h = Math.floor(min / 60), m = Math.round((min % 60) / 5) * 5; return m === 60 ? `${h + 1} Std.` : `${h} Std.${m ? ' ' + m + ' Min.' : ''}`; }
function drawFire(c, x, y, t) {
  c.fillStyle = '#4a3020'; c.fillRect(x - 6, y - 1, 12, 2);
  const f = (t * 0.012) | 0, r = rng(f);
  for (let i = 0; i < 14; i++) { const h = 3 + r() * 9, xx = x - 4 + r() * 8; c.fillStyle = h > 8 ? '#ffe08a' : h > 5 ? '#f0a040' : '#c04a20'; c.fillRect(Math.round(xx), Math.round(y - h), 1, Math.round(h * 0.6)); }
  const g = c.createRadialGradient(x, y - 4, 2, x, y - 4, 60); g.addColorStop(0, 'rgba(255,170,80,.35)'); g.addColorStop(1, 'rgba(255,170,80,0)'); c.fillStyle = g; c.fillRect(0, 0, LW, LH);
}

/* ───────── Fenster ───────── */
export function openQuest({ db, box, view, heroPlan, companionCv, CHECKS, ATTRS, onClose, reiseKarte }) {
  document.body.classList.add('im-dialog');
  let mapDraw = null, mapReq = false;
  let v = view, busy = false, raf = 0, closed = false, autoTimer = 0, tickTimer = 0;
  const hero = sheetCanvas(heroPlan);
  box.innerHTML = ''; box.hidden = false;
  const head = document.createElement('div'); head.className = 'q-head';
  const title = document.createElement('b'); const pause = document.createElement('button'); pause.type = 'button'; pause.className = 'px-btn icon'; pause.title = 'Später weiterspielen'; pause.textContent = '✕';
  head.append(title, pause);
  const cv = document.createElement('canvas'); cv.width = LW; cv.height = LH; cv.className = 'q-scene'; const c = cv.getContext('2d');
  const log = document.createElement('div'); log.className = 'dl-log q-log';
  const opts = document.createElement('ol'); opts.className = 'dl-opts';
  const foot = document.createElement('div'); foot.className = 'q-foot';
  box.append(head, cv, log, opts, foot);

  const add = (cls, html) => { const el = document.createElement('p'); el.className = cls + ' neu'; el.innerHTML = html; log.append(el); log.scrollTop = log.scrollHeight; return el; };
  // Neuer Text erscheint Zeichen für Zeichen (in ein paar Sekunden), erst danach kommen die Antworten
  let tipp = null;
  const addTyped = (cls, text) => { const el = add(cls, ''); (tipp ||= { teile: [] }).teile.push({ el, text: String(text || '') }); return el; };
  function tippen(fertig) {
    if (!tipp || !tipp.teile.length) { tipp = null; fertig(); return; }
    const t = tipp; t.fertig = fertig; const total = t.teile.reduce((n, x) => n + x.text.length, 0);
    const cps = Math.max(42, total / 4.2); let i = 0, pos = 0, last = performance.now();
    opts.classList.add('q-wartet'); foot.classList.add('q-wartet');
    const schritt = (now) => {
      if (closed || tipp !== t) return;
      let n = Math.max(1, Math.round(((now - last) / 1000) * cps)); last = now;
      while (n > 0 && i < t.teile.length) { const tl = t.teile[i], k = Math.min(n, tl.text.length - pos); pos += k; n -= k; tl.el.textContent = tl.text.slice(0, pos); if (pos >= tl.text.length) { i++; pos = 0; } }
      log.scrollTop = log.scrollHeight;
      if (i >= t.teile.length) return ende();
      t.raf = requestAnimationFrame(schritt);
    };
    const ende = () => { cancelAnimationFrame(t.raf); t.teile.forEach((x) => { x.el.textContent = x.text; }); tipp = null; opts.classList.remove('q-wartet'); foot.classList.remove('q-wartet'); log.scrollTop = log.scrollHeight; t.fertig(); };
    t.ende = ende; t.raf = requestAnimationFrame(schritt);
  }
  const sofort = () => { if (tipp && tipp.ende) { tipp.ende(); return true; } return false; };
  log.addEventListener('click', sofort);
  const probeLine = (pr) => {
    const name = CHECKS[pr.id]?.name || pr.id, parts = [ATTRS[pr.eigenschaft] ? `${ATTRS[pr.eigenschaft]} ${pr.mod >= 0 ? '+' : '−'}${Math.abs(pr.mod)}` : `Übung +${pr.mod || 0}`];
    if (pr.herkunft) parts.push(pr.beruf !== undefined ? `Beruf +${pr.herkunft}` : `Herkunft +${pr.herkunft}`); if (pr.items) parts.push(`Ausrüstung ${pr.items > 0 ? '+' : '−'}${Math.abs(pr.items)}`);
    if (pr.begleiter) parts.push(`Begleiter +${pr.begleiter}`); if (pr.gilde) parts.push(pr.gilde >= 99 ? 'Gilde: gelingt sicher' : `Gilde +${pr.gilde}`); if (pr.wunde) parts.push(`Wunde ${pr.wunde}`);
    const res = pr.wurf === 20 ? 'Kritischer Erfolg' : pr.wurf === 1 ? 'Patzer' : pr.erfolg ? 'Erfolg' : 'Misserfolg';
    return `${esc(name)} · Wurf <b>${pr.wurf}</b> (${esc(parts.join(', '))}) = ${pr.gesamt} gegen ${pr.dc} · <b class="${pr.erfolg ? 'ok' : 'bad'}">${res}</b>${pr.xp ? `<br><span class="q-xp">+${String(pr.xp).replace('.', ',')} Erfahrung ${esc(name)}${pr.gruende?.length ? ' · ' + esc(pr.gruende.join(', ')) : ''}</span>` : ''}${pr.hilfe ? `<br><span class="muted">${esc(pr.hilfe)}</span>` : ''}`;
  };
  const SPEZ = { neuwurf: 'Glücksbringer: einmal pro Abenteuer neu würfeln', unverwuestlich: 'nutzt sich nicht ab', erster_sicher_flink: 'erster Versuch (Flink) gelingt sicher' };
  const lootCard = (g) => {
    const eff = [Object.entries(g.bonus || {}).map(([k, n]) => `${CHECKS[k]?.name || k} ${n > 0 ? '+' : '−'}${Math.abs(n)}`).join(', '), g.schutz ? `Schutz ${g.schutz}` : '', ...(g.spezial || []).map((x) => SPEZ[x] || x)].filter(Boolean).join(' · ');
    return `<span class="loot r-${esc(g.seltenheit)}"><span class="loot-r">${esc(g.stufe)}</span> <b>${esc(g.name)}</b>${eff ? `<br><span class="small">${esc(eff)}</span>` : ''}${g.legendaer ? `<br><i class="small">${esc(g.beschreibung)}</i>` : ''}</span>`;
  };
  const own = new Map();
  const compCv = (b) => companionCv(b.id) || own.get(b.id) || (b.look ? (own.set(b.id, sheetCanvas({ ...b.look, name: b.name, beruf: b.beruf })), own.get(b.id)) : null);
  const party = () => [hero, ...(v.begleiter || []).map(compCv).filter(Boolean)];

  function frame(t) {
    if (closed) return;
    const travel = !!v.reise && !v.reise.bereit, ort = v.ort || 'wald';
    if (travel && reiseKarte && !mapReq) { mapReq = true; reiseKarte().then((f) => { mapDraw = f; }).catch(() => {}); }
    if (travel && mapDraw && mapDraw(c, LW, LH, t)) { if (v.gefahr && !v.ende) { c.fillStyle = `rgba(160,30,20,${0.1 + 0.06 * Math.sin(t * 0.006)})`; c.fillRect(0, 0, LW, LH); } raf = requestAnimationFrame(frame); return; }
    drawBackground(c, ort, t, travel);
    const ps = party(), fire = ort === 'feuer';
    if (fire) drawFire(c, 150, GROUND, t);
    ps.forEach((s, i) => {
      const x = fire ? [118, 168, 186][i] : 70 + i * 17 - (ps.length - 1) * 4, row = fire ? (i === 0 ? 2 : 3) : 2;
      const col = travel ? Math.floor(t / 160 + i) % 4 : 4 + (Math.floor(t / 700 + i) % 2);
      c.drawImage(s, col * SW, row * SH, SW, SH, Math.round(x), GROUND - SH + 3, SW, SH);
    });
    if (ort === 'stollen') { const g = c.createRadialGradient(80, 70, 10, 80, 70, 120); g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(0,0,0,.75)'); c.fillStyle = g; c.fillRect(0, 0, LW, LH); }
    if (v.gefahr && !v.ende) { c.fillStyle = `rgba(160,30,20,${0.12 + 0.08 * Math.sin(t * 0.006)})`; c.fillRect(0, 0, LW, LH); }
    raf = requestAnimationFrame(frame);
  }

  const leftText = () => {
    const ms = new Date(v.reise.bis) - Date.now(); if (ms <= 0) return null; const s = Math.ceil(ms / 1000);
    if (s >= 5400) { const h = Math.round(s / 3600); return `etwa ${h} Stunden (Ankunft ${new Date(v.reise.bis).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' })} Uhr)`; }
    if (s >= 600) return `etwa ${Math.round(s / 60)} Minuten`;
    return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
  };
  function render(first) {
    title.textContent = v.quest; if (v.kampf_quest) { const kb = document.createElement('span'); kb.className = 'q-kampfbadge'; kb.innerHTML = `<img class="q-kicon" src="${iconURL('kampf')}" alt="">Kampf · ca. ${v.kampf_quest} Min.`; kb.title = 'In diesem Abenteuer kommt es zu einem Kampf.'; title.append(' ', kb); }
    if (tipp && tipp.ende) tipp.ende();
    log.querySelectorAll('p.neu').forEach((e) => { e.classList.remove('neu'); e.classList.add('alt'); });
    if (!first && v.letztes) {
      const l = v.letztes;
      if (l.wahl) add('me', esc(l.wahl));
      if (l.minispiel) add('note', l.minispiel.erfolg ? '<b class="ok">Geschafft!</b>' : '<b class="bad">Nicht geschafft.</b>');
      if (l.probe) add('note', probeLine(l.probe));
      if (l.text) addTyped('npc', l.text);
      if (l.extra) add('note', esc(l.extra.replace(/ ?Gefunden: [^.]*\([^)]*\)\./g, '')));
      if (l.beute) add('note', lootCard(l.beute));
    }
    addTyped('scene', v.text);
    opts.innerHTML = ''; foot.innerHTML = ''; clearInterval(tickTimer); clearTimeout(autoTimer);
    tippen(() => {});
    if (v.ende) {
      if (v.heimweg) { heimweg(v.heimweg); return; }
      const li = document.createElement('li'); const b = document.createElement('button'); b.type = 'button'; b.className = 'px-btn'; b.textContent = 'Abenteuer abschließen'; b.onclick = () => close(true, { abschluss: v.abschluss }); li.append(b); opts.append(li); return;
    }
    if (v.reise) {
      const st = document.createElement('p'); st.className = 'small q-travel'; foot.append(st);
      const tick = () => {
        const lt = leftText();
        if (lt) { st.textContent = `${v.reise.text ? v.reise.text + ' ' : ''}Unterwegs … noch ${lt}. Du kannst das Fenster schließen – die Reise läuft weiter.`; return; }
        clearInterval(tickTimer); st.textContent = 'Ihr seid angekommen.'; autoTimer = setTimeout(() => choose(0), 700);
      };
      tick(); tickTimer = setInterval(tick, 500); return;
    }
    // Eigenes Abenteuer: Die Erzählerin schreibt noch – kurz warten und dann von selbst weitermachen
    if (v.szene === '__ki_start' && v.quest === 'Eigenes Abenteuer') {
      const st = document.createElement('p'); st.className = 'small q-travel'; st.textContent = 'Die Geschichte nimmt Gestalt an …'; foot.append(st);
      const poll = async () => {
        if (closed) return;
        const { data } = await db.rpc('quest_view', { p_run: v.run });
        if (closed) return;
        if (data && (data.quest !== 'Eigenes Abenteuer' || data.szene !== '__ki_start')) { v = data; v.letztes = data.letztes && data.letztes.text ? data.letztes : null; render(!v.letztes); return; }
        autoTimer = setTimeout(poll, 4000);
      };
      autoTimer = setTimeout(poll, 3000);
      return;
    }
    if (v.minispiel) {
      const mg = v.minispiel, li = document.createElement('li'); const b = document.createElement('button'); b.type = 'button'; b.className = 'dl-opt check';
      const kampf = mg.art === 'kampf';
      if (kampf) b.classList.add('kampf');
      b.innerHTML = kampf ? `<img class="q-kampficon" src="${iconURL('kampf')}" alt=""> <span class="txt"><b>${esc(mg.titel || 'Kämpfen')}</b><br><span class="small">Kampf · ca. ${Math.round((mg.dauer || 900) / 60)} Minuten · jederzeit pausierbar</span></span>` : `<span class="tag">[Geschick]</span> <span class="txt">${esc(mg.titel || 'Versuchen')}</span>`;
      b.onclick = async () => {
        if (busy) return; busy = true;
        let ok;
        if (kampf) {
          const { data: kw } = await db.rpc('kampf_werte');
          const helfer = [...(v.begleiter || []).filter((x) => x.look), ...((kw && kw.helfer) || [])].filter((x, i, a) => a.findIndex((y) => y.id === x.id) === i);
          const res = await playBattle({ titel: mg.titel, text: mg.text || v.text, dauer: mg.dauer || 900, schwer: mg.schwer || 2, gegner: mg.gegner, ort: mg.kampfort || v.ort, boss: mg.boss, modus: mg.modus, heroPlan, helfer, meta: kw || {} });
          ok = res.sieg;
        } else ok = await playMinigame(mg.art, { schwer: mg.schwer, titel: mg.titel, text: mg.text });
        busy = false; send('quest_minigame', { p_run: v.run, p_erfolg: ok });
      };
      li.append(b); opts.append(li);
    }
    if (v.raetsel) {
      const rz = v.raetsel, wrap = document.createElement('div'); wrap.className = 'q-raetsel';
      wrap.innerHTML = `<p class="q-frage">${esc(rz.frage)}</p>${(rz.hinweise || []).map((h) => `<p class="small muted">Hinweis: ${esc(h)}</p>`).join('')}<p class="small muted">Noch ${rz.uebrig} ${rz.uebrig === 1 ? 'Versuch' : 'Versuche'}.</p>`;
      const f = document.createElement('form'); f.className = 'q-answer'; const inp = document.createElement('input'); inp.maxLength = 60; inp.placeholder = 'Deine Antwort …'; inp.autocomplete = 'off';
      const sb = document.createElement('button'); sb.type = 'submit'; sb.className = 'px-btn'; sb.textContent = 'Antworten';
      f.append(inp, sb); f.onsubmit = (e) => { e.preventDefault(); const t = inp.value.trim(); if (t) send('quest_answer', { p_run: v.run, p_text: t }); };
      wrap.append(f); opts.append(wrap); setTimeout(() => inp.focus(), 50);
    }
    v.optionen.forEach((o, i) => {
      const li = document.createElement('li'); const b = document.createElement('button'); b.type = 'button'; b.className = 'dl-opt' + (o.probe ? ' check' : '') + (o.gilde ? ' gilde' : '');
      b.innerHTML = `<span class="num">${i + 1}.</span> ${o.tag ? `<span class="tag">${esc(o.tag)}</span> ` : ''}<span class="txt">${esc(o.text)}</span>${o.hint ? ` <span class="hint">(${esc(o.hint)})</span>` : ''}${o.reise_min ? ` <span class="hint weg">· Weg ca. ${esc(dauerText(o.reise_min))}</span>` : ''}`;
      b.onclick = () => {
        if (o.reise_min && !b.dataset.sure) { b.dataset.sure = '1'; b.insertAdjacentHTML('beforeend', ` <span class="hint warn">Damit brichst du auf und bist ca. ${esc(dauerText(o.reise_min))} unterwegs. Nochmal klicken.</span>`); return; }
        choose(o.nr);
      };
      li.append(b); opts.append(li);
    });
    const ab = document.createElement('button'); ab.type = 'button'; ab.className = 'px-btn small q-abort'; ab.textContent = 'Abenteuer abbrechen';
    ab.onclick = async () => { if (!confirmAbort(ab)) return; const { data } = await db.rpc('quest_abort', { p_run: v.run }); close(true); window.__abbruchFolge?.(data); };
    foot.append(ab);
  }
  // Am Ende einer Reise: heimkehren, bleiben oder weiterziehen
  function heimweg(h) {
    const kopf = document.createElement('p'); kopf.className = 'q-weg-kopf'; kopf.innerHTML = `<b>Wie geht es weiter?</b> <span class="small muted">${h.von_name ? 'Du bist in ' + esc(h.von_name) + '.' : 'Du bist irgendwo draußen im Land.'} Deine Begleiter gehen schon heim.</span>`;
    opts.append(kopf);
    const wahl = (txt, sub, ziel, lang) => {
      const li = document.createElement('li'); const b = document.createElement('button'); b.type = 'button'; b.className = 'dl-opt q-weg';
      b.innerHTML = `<span class="txt">${esc(txt)}</span>${sub ? ` <span class="hint">(${esc(sub)})</span>` : ''}`;
      b.onclick = async () => {
        if (busy) return;
        if (lang && !b.dataset.sure) { b.dataset.sure = '1'; b.querySelector('.hint')?.remove(); b.insertAdjacentHTML('beforeend', ` <span class="hint warn">Du bist dann ca. ${esc(sub)} unterwegs. Nochmal klicken zum Aufbrechen.</span>`); return; }
        busy = true; opts.querySelectorAll('button').forEach((x) => (x.disabled = true));
        const { data, error } = await db.rpc('quest_heimweg', { p_run: v.run, p_ziel: ziel });
        busy = false;
        if (error) { add('note', `<b class="bad">Fehler:</b> ${esc(error.message)}`); opts.querySelectorAll('button').forEach((x) => (x.disabled = false)); return; }
        close(true, { abschluss: v.abschluss, weg: data });
      };
      li.append(b); opts.append(li);
    };
    wahl(`Heimkehren nach ${h.heim.name}`, h.heim.minuten ? 'ca. ' + dauerText(h.heim.minuten) : '', 'heim', h.heim.minuten >= 60);
    if (h.hier) wahl(`In ${h.hier.name} bleiben und sich umsehen`, '', 'hier', false);
    (h.weiter || []).slice(0, 6).forEach((o) => wahl(`Weiterziehen nach ${o.name}`, 'ca. ' + dauerText(o.minuten), o.id, o.minuten >= 60));
  }
  // zweistufig statt Browser-Dialog: erster Klick fragt, zweiter bestätigt
  function confirmAbort(b) { if (b.dataset.sure) return true; b.dataset.sure = '1'; b.textContent = 'Wirklich abbrechen? Wer draußen ist, läuft dann heim. Nochmal klicken.'; setTimeout(() => { if (!closed) { delete b.dataset.sure; b.textContent = 'Abenteuer abbrechen'; } }, 4000); return false; }

  async function send(fn, args) {
    if (busy || closed) return; busy = true; opts.querySelectorAll('button,input').forEach((b) => (b.disabled = true));
    const { data, error } = await db.rpc(fn, args);
    busy = false; if (closed) return;
    if (error) { add('note', `<b class="bad">Fehler:</b> ${esc(error.message)}`); opts.querySelectorAll('button,input').forEach((b) => (b.disabled = false)); return; }
    v = data; render(false);
  }
  async function choose(nr) {
    if (busy || closed) return; busy = true; opts.querySelectorAll('button').forEach((b) => (b.disabled = true));
    const { data, error } = await db.rpc('quest_choose', { p_run: v.run, p_nr: nr });
    busy = false;
    if (closed) return;
    if (error) {
      if (/unterwegs/i.test(error.message)) { autoTimer = setTimeout(() => choose(0), 3000); return; } // Uhr des Geräts geht etwas vor
      add('note', `<b class="bad">Fehler:</b> ${esc(error.message)}`); opts.querySelectorAll('button').forEach((b) => (b.disabled = false)); return;
    }
    v = data; render(false);
  }
  const onKey = (e) => { if (busy || e.target.tagName === 'INPUT') return; if (tipp && (e.key === ' ' || e.key === 'Enter' || /^[1-9]$/.test(e.key))) { e.preventDefault(); sofort(); return; } const n = Number(e.key); if (n >= 1 && n <= 9) opts.querySelectorAll('button.dl-opt')[n - 1]?.click(); if (e.key === 'Escape') close(false); };
  function close(changed, extra) { if (closed) return; closed = true; if (tipp?.raf) cancelAnimationFrame(tipp.raf); cancelAnimationFrame(raf); clearInterval(tickTimer); clearTimeout(autoTimer); document.removeEventListener('keydown', onKey); document.body.classList.remove('im-dialog'); box.hidden = true; box.innerHTML = ''; onClose?.(changed, extra); }
  pause.onclick = () => close(false);
  document.addEventListener('keydown', onKey);
  if (v.letztes && v.letztes.text) render(false); else render(true);
  raf = requestAnimationFrame(frame);
  return { close };
}
