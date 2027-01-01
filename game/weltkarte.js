// Die große Weltkarte: zoombar, live, für alle Spieler gleich.
// Gelände aus welt_gelaende.js (im Worker gerechnet), Orte als Pixel-Bilder, die mit Häusern, Mauern und Türmen wachsen,
// Straßen, Reiche, Beziehungen, Ereignisse (Feuer, Feste, Fehden, Handelszüge) und Spieler unterwegs.
import { selbstAus } from './ausblenden.js?v=2';
import { WELT, BESCHRIFTUNG, ORT_ZIEL, WAELDER, MOORE, HEIDEN, GEBIRGE } from './welt_daten.js?v=8';
import { punkt, hash2, zeichneAusschnitt, jahreszeit } from './welt_gelaende.js?v=12';
import { wetterLaden, wetterJetzt, wetterDaten, wetterAb, sturmAufSee, zeichneWetterBild, WETTER_NAME, ZONEN, ZONEN_FELD, STURM } from './wetter.js?v=2';
import { szene, platzAm, bildZu } from './szenen.js?v=2';
import { Leben } from './leben.js?v=5';
import { seeReise, landmasse, windBei } from './seewege.js?v=6';
import { flussVerbindung, bootVonHier } from './fluesse.js?v=11';
import { wegPaare } from './strassen.js?v=10';

const MITTE = (WELT.x0 + WELT.w) / 2; // Kartenmitte von West nach Ost
export const ART_NAME = { dorf: 'Dorf', stadt: 'Stadt', grossstadt: 'Großstadt', burg: 'Burg', kloster: 'Kloster', sonder: 'Ort' };
// Sonderorte: mit Aktion (einmal pro Woche) oder reine Quest-Orte (nur der Name)
export const SONDER_AKTION = new Set(['klause', 'markt', 'koehlerei', 'steinbruch', 'hexe', 'turm', 'faehre', 'leuchtturm', 'quelle', 'strand', 'inselmarkt']);
export const SONDER_NAME = { quelle: 'Heiße Quellen', strand: 'Strand', inselmarkt: 'Inselmarkt', lavahoehle: 'Lavahöhle', krater: 'Vulkankrater', schwarzstrand: 'Schwarzer Strand', klause: 'Einsiedelei', markt: 'Markt', koehlerei: 'Köhlerei', steinbruch: 'Steinbruch', hexe: 'Hexenkate', turm: 'Turmruine', faehre: 'Fährhaus', leuchtturm: 'Leuchtturm',
  grab: 'Hügelgrab', steinkreis: 'Steinkreis', bruch: 'Bruchwald', beeren: 'Beerenhang', pilze: 'Lichtung', alm: 'Alm', fels: 'Felsen', wrack: 'Wrack', ruine: 'Ruine', baum: 'Alter Baum',
  hohlweg: 'Hohlweg', muehle: 'Mühle', steg: 'Steg', grenzstein: 'Grenzstein', klamm: 'Klamm', mine: 'Mine', pass: 'Pass', burgruine: 'Burgruine', kapelle: 'Kapellenruine' };
export const istQuestOrt = (o) => o?.art === 'sonder' && !SONDER_AKTION.has((o.spezial || [])[0]);
const MAUER_NAME = ['keine Mauer', 'eine Palisade', 'eine Steinmauer', 'mächtige Wehrmauern'];
const BEZ_NAME = { handel: 'Handel', buendnis: 'Bündnis', rivalitaet: 'Rivalität', furcht: 'Furcht', nachbar: 'Nachbarn', vasall: 'Untertan' };
const ESC = (t) => String(t ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
function rng(seed) { let a = seed >>> 0; return () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const hstr = (s) => { let h = 2166136261; for (const ch of String(s)) h = Math.imul(h ^ ch.charCodeAt(0), 16777619); return h >>> 0; };
const inPoly = (x, y, pts) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; };

// nur zum Testen auf dem eigenen Rechner: Jahreszeit erzwingen
const jzTest = () => { try { return location.hostname === 'localhost' ? localStorage.getItem('mossheart_jz') : null; } catch { return null; } };

export function ortRadius(o) {
  if (o.spieler?.ausbau) return dorfRadius(o);
  const h = Math.max(0, o.haeuser || 0);
  return o.art === 'sonder' ? 10 : o.art === 'grossstadt' ? 40 + h * 0.55 : o.art === 'stadt' ? 26 + h * 0.72 : o.art === 'burg' ? 24 + h * 0.6 : o.art === 'kloster' ? 24 : 17 + Math.min(h, 30) * 1.1;
}

/* ───────── Worker ───────── */
let worker = null, wid = 0; const wait = new Map();
function startWorker() {
  if (worker !== null) return;
  try {
    worker = new Worker(new URL('./welt_worker.js?v=20', import.meta.url), { type: 'module' });
    worker.onmessage = (e) => { const r = wait.get(e.data.id); wait.delete(e.data.id); r?.(e.data); };
    worker.onerror = () => { worker = false; for (const [, r] of wait) r({ fehler: 'worker' }); wait.clear(); };
  } catch { worker = false; }
}
function job(msg) { return new Promise((res) => { if (!worker) return res({ fehler: 'worker' }); const id = ++wid; wait.set(id, res); worker.postMessage({ ...msg, id }); }); }
async function raster(x0, y0, w, h, u, orte, jz = 'sommer') {
  startWorker();
  if (worker) { const r = await job({ typ: 'raster', x0, y0, w, h, u, orte, jz }); if (r.buf) return r.buf; }
  await new Promise((r) => setTimeout(r, 0));
  return zeichneAusschnitt(x0, y0, w, h, u, orte, jz);
}
// Winter: Schnee auf allen oberen Kanten der Ortsbilder (Dächer, Türme, Mauern)
function winterKante(cv) {
  const c = cv.getContext('2d'), w = cv.width, h = cv.height, d = c.getImageData(0, 0, w, h), a = d.data;
  for (let y = h - 1; y >= 1; y--) for (let x = 0; x < w; x++) {
    const i = (y * w + x) * 4, o = ((y - 1) * w + x) * 4;
    if (a[i + 3] > 200 && a[o + 3] < 60) { a[i] = 238; a[i + 1] = 243; a[i + 2] = 248; const j = i + w * 4; if (y + 1 < h && a[j + 3] > 200) { a[j] = (a[j] + 230) / 2; a[j + 1] = (a[j + 1] + 236) / 2; a[j + 2] = (a[j + 2] + 244) / 2; } }
  }
  c.putImageData(d, 0, 0); return cv;
}
function ortBildJz(o, reiche, jz) { if (o.x < 0) jz = 'sommer'; // auf den Sonneninseln liegt nie Schnee
  const b = ortBild(o, reiche, jz); if (jz === 'winter') winterKante(b.cv); return b; }
const toCanvas = (buf, w, h) => { const cv = document.createElement('canvas'); cv.width = w; cv.height = h; cv.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(buf.buffer || buf), w, h), 0, 0); return cv; };

/* ───────── Orts-Bilder (1 Pixel = 1 Welteinheit) ───────── */
const DACH = { insel: ['#c9704a', '#a8553a', '#e08c60'], stroh: ['#c9a45a', '#a8853e', '#e0c27a'], holz: ['#6e4a2e', '#563822', '#8a6240'], schiefer: ['#5a6676', '#434d5a', '#7a8696'], ziegel: ['#a8573c', '#86412c', '#c8704e'], ziegelrot: ['#b9623f', '#954a30', '#d8805a'], schilf: ['#8a7a4a', '#6c5e36', '#a8975e'] };
const WAND = { insel: '#f6f0e2', stroh: '#d9ccae', holz: '#8f7252', schiefer: '#a8a294', ziegel: '#dccdb2', ziegelrot: '#e0d2b8', schilf: '#7e6c4c' };
function px(c, x, y, w, h, col) { c.fillStyle = col; c.fillRect(Math.round(x), Math.round(y), w, h); }
function haus(c, x, y, w, hh, stil, r, gross = false) {
  if (stil === 'insel' && r < 0.55) { // weißer Würfel mit Flachdach, blaue Tür
    const rh = Math.max(2, Math.round(w / 2)), y0 = y + rh - 1;
    px(c, x + 1, y0 + 1, w, hh + 1, 'rgba(20,24,16,.35)'); px(c, x, y0, w, hh + 1, '#f6f0e2'); px(c, x + Math.ceil(w * 0.6), y0 + 2, w - Math.ceil(w * 0.6), hh - 1, '#dccfb4'); px(c, x, y0, w, 1, '#fffaf0'); px(c, x, y0 + 1, w, 1, '#e4d8bc');
    px(c, x + Math.floor(w / 2) - 1, y0 + hh - 1, 1, 2, '#3a7a9a'); return;
  }
  const d = DACH[stil] || DACH.stroh, wand = WAND[stil] || WAND.stroh, rh = Math.max(2, Math.round(w / 2));
  px(c, x + 1, y + 1, w, hh + rh, 'rgba(20,24,16,.35)');
  px(c, x, y + rh, w, hh, wand); px(c, x, y + rh + hh - 1, w, 1, 'rgba(0,0,0,.25)');
  for (let i = 0; i < rh; i++) { const ww = Math.max(1, w - Math.round((rh - 1 - i) * (w / rh) * 0.5)); px(c, x + (w - ww) / 2, y + i, ww, 1, i === 0 ? d[2] : d[0]); }
  px(c, x, y + rh - 1, Math.ceil(w / 2), 1, d[2]); px(c, x + Math.ceil(w / 2), y + rh - 1, Math.floor(w / 2), 1, d[1]);
  if (w >= 5) px(c, x + Math.floor(w / 2) - (r < 0.5 ? 1 : 0), y + rh + hh - 2, 1, 2, '#3a2a1c');
  if (gross && w >= 6) px(c, x + 1, y + rh + 1, 1, 1, '#f0d890');
}
function turm(c, x, y, stil, farbe) {
  px(c, x + 1, y + 2, 5, 9, 'rgba(20,24,16,.35)'); px(c, x, y + 3, 4, 8, '#9a958a'); px(c, x, y + 3, 1, 8, '#b8b3a8'); px(c, x + 3, y + 3, 1, 8, '#7a756a');
  for (let i = 0; i < 4; i++) px(c, x + 2 - Math.floor(i / 2), y + i - 1, 1 + Math.floor(i / 2) * 2, 1, farbe || (DACH[stil] || DACH.schiefer)[0]);
  px(c, x + 1, y + 6, 1, 1, '#2a2420');
}
function kirche(c, x, y, stil) {
  haus(c, x, y + 4, 10, 6, stil, 0.3, true);
  px(c, x + 7, y - 3, 4, 13, '#c8c0ae'); px(c, x + 7, y - 3, 1, 13, '#e0d8c6');
  for (let i = 0; i < 5; i++) px(c, x + 9 - Math.floor(i / 2), y - 8 + i, 1 + Math.floor(i / 2) * 2 > 4 ? 4 : 1 + Math.floor(i / 2) * 2, 1, '#5a6676');
  px(c, x + 9, y - 10, 1, 2, '#e8c25a');
}
function burg(c, x, y, farbe) {
  px(c, x - 1, y + 1, 18, 14, 'rgba(20,24,16,.4)');
  px(c, x, y + 3, 16, 11, '#a39d90'); px(c, x, y + 3, 16, 1, '#c4beb2'); for (let i = 0; i < 16; i += 2) px(c, x + i, y + 2, 1, 1, '#c4beb2');
  turm(c, x - 2, y - 2, 'schiefer'); turm(c, x + 14, y - 2, 'schiefer');
  px(c, x + 5, y - 4, 6, 8, '#b4aea2'); px(c, x + 5, y - 4, 6, 1, '#d0cabe'); for (let i = 0; i < 6; i += 2) px(c, x + 5 + i, y - 5, 1, 1, '#d0cabe');
  px(c, x + 7, y + 9, 2, 5, '#3a2a1c'); px(c, x + 8, y - 11, 1, 7, '#4a3a2a'); px(c, x + 9, y - 11, 4, 3, farbe || '#c04030');
}
function sonderBild(c, cx, cy, typ, R) {
  // Kleine Pixelbilder im Maßstab der Dorfhäuser (Häuser 5–7, Bäume ~7 Einheiten) – gleiche Farben, Licht von links oben
  cx = Math.round(cx); cy = Math.round(cy);
  const SH = 'rgba(20,24,16,.35)';
  const tanne = (x, y, h = 7) => { const w = Math.round(h / 2); px(c, x + 1, y + h, 2, 1, SH); for (let j = 0; j < h; j++) { const ww = Math.max(0, Math.round((j / (h - 1)) * w)); px(c, x - ww, y + j, ww, 1, '#2f5636'); px(c, x, y + j, ww + 1, 1, '#24452c'); } px(c, x, y + h, 1, 1, '#4a3424'); };
  const laub = (x, y, r = 3) => { px(c, x, y + r, 1, 2, '#4a3424'); c.fillStyle = '#2f5a2c'; c.beginPath(); c.arc(x + 0.5, y + 0.5, r, 0, 7); c.fill(); px(c, x - r + 1, y - 1, 2, 2, '#3f6c33'); px(c, x - 1, y - r + 1, 2, 1, '#5d8d3f'); };
  const fels = (x, y, w, h) => { // unregelmäßiger Fels
    for (let i = 0; i < w; i++) { const hh = Math.max(1, Math.round(h * (0.55 + 0.45 * Math.sin((i + 0.5) / w * Math.PI)) - (R() < 0.3 ? 1 : 0))); px(c, x + i, y + h - hh, 1, hh, i < w * 0.35 ? '#a8a294' : i > w * 0.7 ? '#6f6a5e' : '#8c877b'); px(c, x + i, y + h - hh, 1, 1, '#c4beb0'); }
    px(c, x, y + h, w, 1, SH);
  };
  const stein = (x, y, w, h) => { px(c, x + 1, y + h, w, 1, SH); px(c, x, y, w, h, '#9a958a'); px(c, x, y, 1, h, '#b8b3a8'); px(c, x + w - 1, y, 1, h, '#7a756a'); px(c, x, y, w, 1, '#c8c2b4'); };
  const wasser = (x, y, w) => { px(c, x, y, w, 2, '#4a7f9e'); px(c, x + 1, y, Math.max(1, w - 3), 1, '#7ab0c8'); };
  const kuh = (x, y) => { px(c, x, y, 3, 2, '#f0ede4'); px(c, x + 2, y, 1, 1, '#2a2620'); px(c, x, y + 2, 1, 1, '#3a2a1e'); px(c, x + 2, y + 2, 1, 1, '#3a2a1e'); };
  const rauch = (x, y) => { px(c, x, y, 1, 1, 'rgba(225,225,220,.7)'); px(c, x + 1, y - 2, 2, 1, 'rgba(225,225,220,.5)'); px(c, x, y - 4, 2, 1, 'rgba(225,225,220,.3)'); };
  switch (typ) {
    case 'klause': haus(c, cx - 3, cy - 4, 6, 3, 'schiefer', 0.2); px(c, cx - 1, cy - 8, 1, 3, '#c8b070'); px(c, cx - 2, cy - 7, 3, 1, '#c8b070'); tanne(cx + 6, cy - 6); tanne(cx - 7, cy - 4, 6); break;
    case 'quelle': for (const [x, y, w] of [[-7, -3, 7], [1, 0, 8], [-5, 3, 6]]) { c.fillStyle = '#6a5a54'; c.beginPath(); c.ellipse(cx + x + w / 2, cy + y, w / 2 + 1.5, 2.6, 0, 0, 7); c.fill(); c.fillStyle = '#6fd0c8'; c.beginPath(); c.ellipse(cx + x + w / 2, cy + y, w / 2, 1.7, 0, 0, 7); c.fill(); rauch(cx + x + 2, cy + y - 2); } px(c, cx + 8, cy - 5, 1, 6, '#8a6238'); px(c, cx + 5, cy - 7, 3, 2, '#5d9a48'); px(c, cx + 9, cy - 7, 3, 2, '#5d9a48'); break;
    case 'strand': c.fillStyle = '#ecd6a0'; c.beginPath(); c.ellipse(cx, cy + 1, 10, 5, 0, 0, 7); c.fill(); px(c, cx - 9, cy + 4, 18, 2, '#68c8c4'); px(c, cx - 7, cy + 4, 9, 1, '#e8f8f4'); for (const [x, f] of [[-6, '#d8604a'], [2, '#4a8ac8']]) { px(c, cx + x + 2, cy - 2, 1, 4, '#8a6238'); px(c, cx + x, cy - 3, 5, 1, f); px(c, cx + x + 1, cy - 4, 3, 1, '#f4ecd8'); } px(c, cx + 8, cy - 7, 1, 8, '#8a6238'); px(c, cx + 5, cy - 9, 3, 2, '#5d9a48'); px(c, cx + 9, cy - 9, 3, 2, '#5d9a48'); break;
    case 'lavahoehle': fels(cx - 8, cy - 6, 16, 9); px(c, cx - 4, cy - 2, 8, 5, '#1c1618'); px(c, cx - 3, cy - 3, 6, 1, '#1c1618'); px(c, cx - 2, cy + 1, 4, 1, '#58b0b8'); px(c, cx - 7, cy - 4, 2, 1, '#8a4a3a'); px(c, cx + 5, cy - 3, 2, 1, '#8a4a3a'); break;
    case 'krater': c.fillStyle = '#6a4a42'; c.beginPath(); c.ellipse(cx, cy, 10, 5, 0, 0, 7); c.fill(); c.fillStyle = '#2a2022'; c.beginPath(); c.ellipse(cx, cy - 1, 7, 3, 0, 0, 7); c.fill(); px(c, cx - 3, cy, 5, 1, '#c8603a'); px(c, cx - 1, cy + 1, 3, 1, '#f0a050'); rauch(cx - 1, cy - 4); rauch(cx + 2, cy - 6); break;
    case 'schwarzstrand': c.fillStyle = '#3a3638'; c.beginPath(); c.ellipse(cx, cy + 1, 10, 5, 0, 0, 7); c.fill(); for (let k = 0; k < 9; k++) px(c, cx - 8 + R() * 16, cy - 1 + R() * 4, 1, 1, '#a8a4b0'); px(c, cx - 9, cy + 4, 18, 2, '#4aa8b0'); px(c, cx - 5, cy + 4, 8, 1, '#e8f8f4'); px(c, cx - 3, cy, 5, 2, '#8a6238'); px(c, cx - 2, cy - 1, 2, 1, '#8a6238'); break;
    case 'inselmarkt': for (let k = 0; k < 3; k++) { const x = cx - 8 + k * 6, y = cy - 2 + (k % 2) * 2, f = ['#a8305a', '#f0c040', '#f4ecd8'][k]; px(c, x + 1, y + 4, 4, 1, SH); px(c, x, y + 1, 5, 3, '#8a6238'); px(c, x, y, 5, 1, f); px(c, x, y - 1, 5, 1, '#f8f2e4'); px(c, x + 1, y + 1, 1, 1, '#f0d040'); px(c, x + 3, y + 1, 1, 1, '#d84a5a'); } px(c, cx + 9, cy - 6, 1, 8, '#8a6238'); px(c, cx + 6, cy - 8, 3, 2, '#5d9a48'); px(c, cx + 10, cy - 8, 3, 2, '#5d9a48'); break;
    case 'markt': for (let k = 0; k < 3; k++) { const x = cx - 8 + k * 6, y = cy - 2 + (k % 2) * 2, f = ['#c84a3a', '#e8c25a', '#4a7ac8'][k]; px(c, x + 1, y + 4, 4, 1, SH); px(c, x, y + 1, 5, 3, '#8a6238'); px(c, x, y, 5, 1, f); for (let i = 0; i < 5; i += 2) px(c, x + i, y, 1, 1, '#f0ece0'); px(c, x, y - 1, 5, 1, f); } px(c, cx - 2, cy + 4, 2, 1, '#e8c25a'); px(c, cx + 1, cy + 5, 2, 1, '#6a9a4a'); break;
    case 'koehlerei': for (let k = 0; k < 2; k++) { const x = cx - 7 + k * 7, y = cy + 1 + k; px(c, x - 2, y + 1, 7, 1, SH); px(c, x - 1, y - 1, 5, 2, '#3e342a'); px(c, x, y - 2, 3, 1, '#4e4236'); px(c, x - 2, y, 7, 1, '#2a2420'); rauch(x + 1, y - 4); } haus(c, cx + 4, cy - 6, 5, 3, 'holz', 0.6); for (let j = 0; j < 3; j++) px(c, cx - 8, cy - 4 + j, 4, 1, j % 2 ? '#8a6238' : '#a07448'); break;
    case 'steinbruch': for (let k = 0; k < 3; k++) px(c, cx - 8 + k * 2, cy - 5 + k * 3, 16 - k * 3, 3, ['#d0cabe', '#bdb7a9', '#a8a294'][k]); px(c, cx - 8, cy - 5, 16, 1, '#e4dfd2'); px(c, cx - 8, cy + 4, 16, 1, SH); stein(cx - 5, cy + 3, 3, 2); stein(cx + 4, cy + 2, 4, 2); px(c, cx + 7, cy - 8, 1, 5, '#6a4a2a'); px(c, cx + 4, cy - 8, 4, 1, '#6a4a2a'); px(c, cx + 4, cy - 7, 1, 2, '#3a3434'); break;
    case 'hexe': px(c, cx - 3, cy + 1, 1, 2, '#3a2a1e'); px(c, cx + 2, cy + 1, 1, 2, '#3a2a1e'); haus(c, cx - 4, cy - 6, 7, 3, 'schilf', 0.8); px(c, cx + 1, cy - 2, 1, 1, '#c8e070'); laub(cx + 7, cy - 3, 3); px(c, cx - 7, cy + 2, 2, 1, '#c84a3a'); px(c, cx - 7, cy + 3, 1, 1, '#e8e0cc'); px(c, cx - 4, cy + 4, 2, 1, 'rgba(140,200,110,.7)'); break;
    case 'turm': stein(cx - 2, cy - 9, 5, 12); px(c, cx - 2, cy - 10, 2, 1, '#9a958a'); px(c, cx + 2, cy - 11, 1, 2, '#9a958a'); px(c, cx, cy - 5, 1, 2, '#2a2420'); stein(cx + 4, cy + 1, 3, 2); stein(cx - 6, cy + 2, 2, 1); laub(cx - 7, cy - 4, 2); break;
    case 'burgruine': stein(cx - 9, cy - 3, 4, 7); stein(cx + 5, cy - 6, 4, 10); stein(cx - 5, cy + 1, 10, 3); px(c, cx + 5, cy - 7, 1, 1, '#9a958a'); px(c, cx + 8, cy - 7, 1, 1, '#9a958a'); px(c, cx - 9, cy - 4, 1, 1, '#9a958a'); px(c, cx - 1, cy - 1, 2, 2, '#2a2420'); laub(cx, cy - 6, 2); break;
    case 'faehre': wasser(cx - 9, cy + 3, 18); px(c, cx - 6, cy + 1, 9, 2, '#8a6238'); px(c, cx - 6, cy + 1, 9, 1, '#a07448'); px(c, cx - 5, cy + 3, 1, 2, '#5a3a20'); px(c, cx + 1, cy + 3, 1, 2, '#5a3a20'); px(c, cx + 4, cy + 4, 5, 1, '#6a4a2a'); px(c, cx + 5, cy + 3, 3, 1, '#8a6238'); haus(c, cx - 7, cy - 7, 6, 3, 'holz', 0.3); break;
    case 'leuchtturm': px(c, cx - 2, cy + 3, 6, 1, SH); for (let i = 0; i < 11; i++) px(c, cx - 1, cy - 8 + i, 3, 1, Math.floor(i / 3) % 2 ? '#c84a3a' : '#f0ece0'); px(c, cx - 2, cy - 9, 5, 1, '#3a3434'); px(c, cx - 1, cy - 11, 3, 2, '#ffe890'); px(c, cx, cy - 12, 1, 1, '#3a3434'); fels(cx - 6, cy + 1, 12, 3); break;
    case 'grab': px(c, cx - 7, cy + 2, 14, 1, SH); for (let i = 0; i < 13; i++) { const hh = Math.round(4 * Math.sin((i + 0.5) / 13 * Math.PI)); px(c, cx - 6 + i, cy + 2 - hh, 1, hh, i < 5 ? '#6f9a52' : '#5a8444'); } stein(cx - 1, cy - 1, 3, 3); px(c, cx, cy, 1, 2, '#1a1612'); break;
    case 'steinkreis': for (let k = 0; k < 8; k++) { const a = (k / 8) * 6.28 + 0.2; stein(Math.round(cx + Math.cos(a) * 7) - 1, Math.round(cy + Math.sin(a) * 4) - 3, 2, k % 3 ? 4 : 3); } px(c, cx - 1, cy - 1, 2, 1, '#8a7a5a'); break;
    case 'bruch': px(c, cx - 7, cy + 3, 14, 2, '#4a6a5a'); px(c, cx - 5, cy + 3, 6, 1, '#6a8a7a'); for (const [x, y] of [[-6, -4], [0, -6], [5, -3]]) { px(c, cx + x, cy + y, 1, 7, '#4a3a2a'); px(c, cx + x - 1, cy + y + 1, 1, 1, '#4a3a2a'); px(c, cx + x + 1, cy + y + 2, 1, 1, '#4a3a2a'); } laub(cx + 8, cy - 2, 2); break;
    case 'beeren': case 'pilze': for (let k = 0; k < 9; k++) { const x = cx + Math.round((R() - 0.5) * 16), y = cy + Math.round((R() - 0.5) * 8); if (typ === 'pilze') { px(c, x, y + 1, 1, 1, '#e8e0cc'); px(c, x - 1, y, 3, 1, k % 3 ? '#c84a3a' : '#d8b070'); } else { px(c, x, y, 3, 2, '#3f6a30'); px(c, x + 1, y, 1, 1, '#7a3a8a'); } } if (typ === 'beeren') laub(cx + 8, cy - 4, 3); else tanne(cx - 8, cy - 7); break;
    case 'alm': haus(c, cx - 5, cy - 6, 6, 3, 'holz', 0.4); px(c, cx + 2, cy - 3, 7, 1, '#7a5a36'); px(c, cx + 2, cy - 3, 1, 3, '#7a5a36'); px(c, cx + 8, cy - 3, 1, 3, '#7a5a36'); kuh(cx + 3, cy + 1); kuh(cx - 7, cy + 3); kuh(cx + 1, cy + 4); break;
    case 'fels': fels(cx - 7, cy - 6, 14, 9); px(c, cx - 3, cy - 2, 2, 1, '#c84a3a'); px(c, cx + 1, cy - 4, 1, 1, '#c84a3a'); break;
    case 'wrack': wasser(cx - 8, cy + 2, 16); px(c, cx - 6, cy, 11, 2, '#6a4a2a'); px(c, cx - 5, cy - 1, 2, 1, '#6a4a2a'); px(c, cx + 2, cy - 1, 3, 1, '#6a4a2a'); px(c, cx - 1, cy - 7, 1, 7, '#5a3a20'); px(c, cx, cy - 6, 3, 1, '#5a3a20'); break;
    case 'ruine': stein(cx - 6, cy - 4, 3, 7); stein(cx + 3, cy - 6, 3, 9); stein(cx - 3, cy + 1, 6, 2); laub(cx + 8, cy - 1, 2); break;
    case 'kapelle': stein(cx - 5, cy - 3, 3, 6); stein(cx + 2, cy - 5, 3, 8); stein(cx - 2, cy + 1, 4, 2); px(c, cx + 3, cy - 9, 1, 4, '#c8b070'); px(c, cx + 2, cy - 8, 3, 1, '#c8b070'); break;
    case 'baum': px(c, cx - 1, cy + 1, 3, 4, '#4a3424'); px(c, cx - 3, cy + 5, 7, 1, SH); c.fillStyle = '#2f5a2c'; c.beginPath(); c.arc(cx + 0.5, cy - 3, 6, 0, 7); c.fill(); c.fillStyle = '#3f6c33'; c.beginPath(); c.arc(cx - 1.5, cy - 5, 3.5, 0, 7); c.fill(); px(c, cx - 3, cy - 7, 2, 1, '#5d8d3f'); break;
    case 'hohlweg': for (let i = -8; i <= 8; i++) { const y = cy + Math.round(Math.abs(i) / 3); px(c, cx + i, y, 1, 2, '#9a7a50'); px(c, cx + i, y - 1, 1, 1, '#6a8a3a'); } tanne(cx - 6, cy - 8, 6); tanne(cx + 6, cy - 9, 6); break;
    case 'muehle': wasser(cx - 9, cy + 3, 18); haus(c, cx - 6, cy - 5, 7, 3, 'stroh', 0.5); c.strokeStyle = '#5a3a20'; c.lineWidth = 1; c.beginPath(); c.arc(cx + 4.5, cy + 0.5, 3, 0, 7); c.stroke(); px(c, cx + 4, cy - 3, 1, 7, '#5a3a20'); px(c, cx + 1, cy, 7, 1, '#5a3a20'); break;
    case 'steg': wasser(cx - 9, cy + 1, 18); px(c, cx - 7, cy - 1, 14, 2, '#8a6238'); px(c, cx - 7, cy - 1, 14, 1, '#a07448'); for (let k = -6; k <= 6; k += 4) px(c, cx + k, cy + 1, 1, 2, '#5a3a20'); break;
    case 'grenzstein': stein(cx - 1, cy - 4, 3, 6); px(c, cx, cy - 3, 1, 1, '#e8c25a'); px(c, cx - 4, cy + 2, 9, 1, '#9a7a50'); break;
    case 'klamm': fels(cx - 9, cy - 5, 7, 9); fels(cx + 2, cy - 6, 7, 10); px(c, cx - 2, cy - 5, 4, 10, '#3a3a34'); wasser(cx - 2, cy + 2, 4); px(c, cx - 3, cy - 2, 6, 1, '#8a6238'); tanne(cx + 6, cy - 11, 5); break;
    case 'mine': fels(cx - 8, cy - 5, 16, 9); px(c, cx - 2, cy - 1, 4, 5, '#1a1612'); px(c, cx - 3, cy - 2, 6, 1, '#6a4a2a'); px(c, cx - 3, cy - 2, 1, 6, '#6a4a2a'); px(c, cx + 2, cy - 2, 1, 6, '#6a4a2a'); px(c, cx + 4, cy + 4, 5, 1, '#5a4a36'); px(c, cx + 5, cy + 2, 3, 2, '#7a6a5a'); break;
    case 'pass': for (const [x0, h, w] of [[-8, 8, 8], [1, 10, 8]]) for (let i = 0; i < w; i++) { const hh = Math.round(h * (1 - Math.abs(i - w / 2) / (w / 2))); px(c, cx + x0 + i, cy + 3 - hh, 1, hh, i < w / 2 ? '#8c877b' : '#6f6a5e'); px(c, cx + x0 + i, cy + 3 - hh, 1, Math.min(3, hh), '#eef2f6'); } px(c, cx, cy - 1, 1, 5, '#8a6238'); px(c, cx - 2, cy - 1, 4, 1, '#c84a3a'); px(c, cx - 8, cy + 3, 18, 1, SH); break;
    default: stein(cx - 2, cy - 2, 4, 4);
  }
}

/* ───────── Äcker, Weiden, Steinbrüche, Wagen (Ansicht von oben, Farben wie das Gelände) ───────── */
const FELD_JZ = {
  sommer: ['#c9b45a', '#a9b852', '#b89a52', '#93a84c', '#d1c06a'], fruehling: ['#8fbf55', '#7a5c3c', '#9cc85e', '#86ad4c', '#8a6a46'],
  herbst: ['#8a6640', '#a5824e', '#c9a95a', '#7a5c3c', '#b39255'], winter: ['#dfe6ee', '#d6dee8', '#e3e9f0', '#d2dbe6', '#e6ecf2'],
};
// Ein Acker: Fläche mit Furchen und Rain; „reihen“ = Pflanzreihen wie bei großen Gütern
function acker(c, x, y, w, h, jz, R, reihen = false) {
  const pal = FELD_JZ[jz] || FELD_JZ.sommer, col = pal[Math.floor(R() * pal.length)], win = jz === 'winter';
  x = Math.round(x); y = Math.round(y);
  px(c, x, y, w, h, col);
  for (let k = 1; k < h; k += 2) px(c, x, y + k, w, 1, win ? 'rgba(118,136,162,.38)' : 'rgba(70,55,30,.22)');
  if (reihen && !win) for (let row = 0; row < h; row += 2) for (let k = (row / 2) % 2; k < w; k += 2) px(c, x + k, y + row, 1, 1, jz === 'herbst' ? '#8a6a2a' : row % 4 ? '#4a6a2a' : '#3a5a22');
  c.fillStyle = win ? 'rgba(96,110,130,.55)' : 'rgba(90,70,40,.45)';
  c.fillRect(x, y + h, w, 1); c.fillRect(x + w, y, 1, h + 1); if (win) { c.fillRect(x - 1, y, 1, h + 1); }
}
// Gemüse- und Kräuterbeete: schmale Streifen
function beet(c, x, y, w, h, jz, kraut) {
  x = Math.round(x); y = Math.round(y); const win = jz === 'winter';
  for (let k = 0; k < w; k++) px(c, x + k, y, 1, h, win ? (k % 2 ? '#e6ecf2' : '#d6dee8') : k % 2 ? '#7a5c3c' : kraut ? '#6a9a4a' : '#5a8a3a');
  if (kraut && !win) for (let k = 0; k < w; k += 2) px(c, x + k, y + (k % 3), 1, 1, '#c8a0d0');
  c.fillStyle = win ? 'rgba(130,145,165,.55)' : 'rgba(90,70,40,.45)'; c.fillRect(x, y + h, w, 1);
}
// Eingezäunte Weide mit Tieren (Schafe: hell mit dunklem Kopf)
function weide(c, x, y, w, h, jz, R, tiere = 4, kuehe = false) {
  x = Math.round(x); y = Math.round(y); const win = jz === 'winter';
  px(c, x, y, w, h, win ? 'rgba(232,238,245,.9)' : jz === 'herbst' ? 'rgba(150,150,80,.55)' : 'rgba(120,170,70,.55)');
  c.strokeStyle = '#6a4a2a'; c.lineWidth = 1; c.strokeRect(x + 0.5, y + 0.5, w - 1, h - 1);
  for (let k = 0; k < w; k += 3) { px(c, x + k, y - 1, 1, 2, '#5a3e24'); px(c, x + k, y + h - 1, 1, 2, '#5a3e24'); }
  for (let k = 0; k < tiere; k++) {
    const tx = x + 2 + Math.floor(R() * (w - 6)), ty = y + 2 + Math.floor(R() * (h - 5)), rechts = R() < 0.5;
    px(c, tx, ty + 2, 3, 1, 'rgba(20,24,16,.3)');
    px(c, tx, ty, 3, 2, kuehe ? '#f0ede4' : win ? '#d8d2c4' : '#f2eee4'); px(c, rechts ? tx + 3 : tx - 1, ty, 1, 1, '#2a2620');
    if (kuehe) px(c, tx + 1, ty, 1, 1, '#3a2a1e');
  }
}
// Steinbruch / Kalkgrube: getreppte Grube von oben
function grube(c, x, y, w, h, R, hell = false) {
  // unregelmäßige, getreppte Grube: oben liegt die Wand im Schatten, unten fällt Licht auf die Stufen
  x = Math.round(x); y = Math.round(y);
  const t = hell ? ['#8c7f62', '#d8d3c4', '#bdb7a6', '#9a9483', '#77715f'] : ['#7a6e54', '#b4ae9e', '#9d9787', '#857f70', '#625d50'];
  const rand = Array.from({ length: w + 4 }, () => R());
  x -= 2; y -= 1; w += 4; h += 2;
  for (let k = 0; k < 5; k++) {
    const ix = x + k * 2, iw = w - k * 4, cy0 = y + k, ih = h - k * 2; if (iw < 3 || ih < 2) break;
    for (let i = 0; i < iw; i++) {
      const e = Math.sin(((i + 0.5) / iw) * Math.PI), o1 = Math.round((1 - e) * ih * 0.35 + rand[(i + k * 3) % w] * 1.2), o2 = Math.round((1 - e) * ih * 0.3 + rand[(i * 7 + k) % w]);
      const top = cy0 + o1, bot = cy0 + ih - o2; if (bot <= top) continue;
      px(c, ix + i, top, 1, bot - top, t[k]);
      px(c, ix + i, top, 1, 1, k > 1 ? 'rgba(40,36,30,.4)' : k === 1 ? '#ece7da' : '#6a5e46');
    }
  }
  px(c, x + Math.round(w * 0.35), y + h - 1, Math.round(w * 0.3), 1, 'rgba(20,24,16,.3)');
  // Abraumhalde und Steine daneben
  for (let k = 0; k < 5; k++) { const sx = x + w + 1 + Math.floor(R() * 4), sy = y + Math.floor(h * 0.4) + Math.floor(R() * 4); px(c, sx, sy, 2, 1, k % 2 ? '#9a958a' : '#b8b2a4'); }
  px(c, x + w + 2, y + Math.floor(h * 0.4) - 1, 2, 1, '#c8c2b4');
  // kleiner Kran
  px(c, x + 1, y - 3, 1, 4, '#6a4a2a'); px(c, x + 1, y - 3, 4, 1, '#6a4a2a'); px(c, x + 4, y - 2, 1, 2, '#3a3434');
}
// Planwagen mit Ochse (Handelszüge und Karren) – am Ursprung, Blick nach rechts
// Planen der Karren: jeder Händler hat seine Farbe
const PLANEN = ['#e8dcc0', '#b9634a', '#5f7fa8', '#7d9a5a', '#c79a3e', '#8d6a9c', '#c9b48a', '#5f9a94'];
const ton = (hex, f) => { const n = parseInt(hex.slice(1), 16), q = (v) => Math.max(0, Math.min(255, Math.round(v * f))); return `rgb(${q(n >> 16)},${q((n >> 8) & 255)},${q(n & 255)})`; };
// Brieftaube, Blick nach rechts; vier Flügelstellungen: oben, halb, unten, halb
function taube(c, g, f) {
  const fl = [[[-2, -6, 2, 1], [-3, -5, 4, 1], [-2, -4, 4, 1], [-1, -3, 4, 2]], [[-5, -4, 3, 1], [-4, -3, 5, 1], [-2, -2, 4, 1]], [[-1, 0, 4, 1], [-2, 1, 4, 1], [-3, 2, 3, 1], [-3, 3, 2, 1]]][[0, 1, 2, 1][f]];
  const leib = [[-3, -1, 6, 2], [2, -2, 3, 2], [-6, -1, 3, 1]], alle = [...leib, ...fl];
  c.fillStyle = 'rgba(38,28,22,.85)'; for (const [x, y, w, h] of alle) c.fillRect(x - 0.6, y - 0.6, w + 1.2, h + 1.2);
  c.fillStyle = g; for (const [x, y, w, h] of leib) c.fillRect(x, y, w, h);
  c.fillStyle = ton(g, 0.88); for (const [x, y, w, h] of fl) c.fillRect(x, y, w, h);
  c.fillStyle = '#e0953a'; c.fillRect(5, -1.4, 1, 0.8); c.fillStyle = '#2a2018'; c.fillRect(3.6, -1.7, 0.7, 0.7);
  c.fillStyle = '#c04a34'; c.fillRect(0, 1, 1, 1); // das Briefröllchen am Bein
}
function wagen(c, m, jetzt, gold = false, plane = null) {
  const rad = Math.floor(jetzt / 220) % 2, bein = Math.floor(jetzt / 260) % 2;
  c.fillStyle = 'rgba(0,0,0,.28)'; c.beginPath(); c.ellipse(0.5 * m, 3.2 * m, 8.5 * m, 1.6 * m, 0, 0, 7); c.fill();
  c.fillStyle = '#7a5434'; c.fillRect(4.5 * m, -2.2 * m, 4.5 * m, 2.6 * m);
  c.fillStyle = '#5e3e24'; c.fillRect(8.4 * m, -3 * m, 1.8 * m, 2 * m);
  c.fillStyle = '#e8dcc0'; c.fillRect(8.6 * m, -3.6 * m, 0.6 * m, 0.7 * m); c.fillRect(9.8 * m, -3.6 * m, 0.6 * m, 0.7 * m);
  c.fillStyle = '#3a2618'; for (const [bx, o] of [[4.9, bein], [6, 1 - bein], [7.4, bein], [8.4, 1 - bein]]) c.fillRect(bx * m, (0.4 + o * 0.3) * m, 0.7 * m, (1.6 - o * 0.3) * m);
  c.fillStyle = '#5a3e24'; c.fillRect(3 * m, -1.2 * m, 2 * m, 0.6 * m);
  c.fillStyle = '#6e4628'; c.fillRect(-5.5 * m, -1.8 * m, 8.6 * m, 2.6 * m);
  c.fillStyle = '#8a5a34'; c.fillRect(-5.5 * m, -1.8 * m, 8.6 * m, 0.7 * m);
  c.fillStyle = plane || (gold ? '#f2e2b4' : '#e8dcc0'); c.beginPath(); c.moveTo(-5.2 * m, -1.8 * m); c.lineTo(-5.2 * m, -4.4 * m); c.quadraticCurveTo(-0.9 * m, -7.6 * m, 2.8 * m, -4.4 * m); c.lineTo(2.8 * m, -1.8 * m); c.closePath(); c.fill();
  c.fillStyle = plane ? ton(plane, 0.78) : '#c8b890'; c.fillRect(-5.2 * m, -2.4 * m, 8 * m, 0.6 * m);
  c.fillStyle = 'rgba(120,96,60,.55)'; for (const sx of [-3.4, -1, 1.3]) c.fillRect(sx * m, -5.8 * m + Math.abs(sx + 1) * 0.35 * m, 0.5 * m, 3.4 * m);
  for (const wx of [-3.6, 1.4]) {
    c.fillStyle = '#3a2618'; c.beginPath(); c.arc(wx * m, 1.2 * m, 1.6 * m, 0, 7); c.fill();
    c.fillStyle = '#8a6238'; c.beginPath(); c.arc(wx * m, 1.2 * m, 0.55 * m, 0, 7); c.fill();
    if (rad) c.fillRect((wx - 1.3) * m, 1.05 * m, 2.6 * m, 0.3 * m); else c.fillRect((wx - 0.15) * m, -0.1 * m, 0.3 * m, 2.6 * m);
  }
}
function ortBild(o, reiche, jz = 'sommer') {
  if (o.spieler?.ausbau) return spielerDorfBild(o, reiche, jz);
  if (o.art === 'sonder') {
    const S = 32, c0 = document.createElement('canvas'); c0.width = S; c0.height = S;
    const c = c0.getContext('2d'); c.fillStyle = 'rgba(150,130,90,.22)'; c.beginPath(); c.ellipse(S / 2, S / 2 + 3, 11, 5, 0, 0, 7); c.fill();
    sonderBild(c, S / 2, S / 2, (o.spezial || [])[0], rng(hstr(o.id)));
    return { cv: c0, S, r: ortRadius(o) };
  }
  const r = ortRadius(o), S = Math.ceil(r * 2.6), c0 = document.createElement('canvas'); c0.width = S; c0.height = S;
  const c = c0.getContext('2d'), R = rng(hstr(o.id)), cx = S / 2, cy = S / 2, stil = o.stil || 'stroh', sp = new Set(o.spezial || []);
  const farbe = reiche?.[o.reich]?.farbe || '#c04030', gross = o.art === 'stadt' || o.art === 'grossstadt';
  const vis = o.art === 'grossstadt' ? 2.6 : o.art === 'stadt' ? 1.8 : o.art === 'burg' ? 1.3 : 1, n = Math.max(3, Math.min(260, Math.round((o.haeuser || 0) * vis)));
  // Platz und Wege in der Mitte
  c.fillStyle = gross ? 'rgba(190,170,130,.55)' : 'rgba(160,140,100,.35)'; c.beginPath(); c.ellipse(cx, cy, r * (gross ? 0.32 : 0.22), r * (gross ? 0.24 : 0.16), 0, 0, 7); c.fill();
  c.strokeStyle = 'rgba(150,125,85,.6)'; c.lineWidth = gross ? 2 : 1;
  for (let k = 0; k < (gross ? 4 : 2); k++) { const a = R() * 6.28; c.beginPath(); c.moveTo(cx, cy); c.quadraticCurveTo(cx + Math.cos(a + 0.4) * r * 0.5, cy + Math.sin(a + 0.4) * r * 0.4, cx + Math.cos(a) * r * 1.05, cy + Math.sin(a) * r * 0.9); c.stroke(); }
  // Sonderflächen hinter den Häusern
  const seite = R() < 0.5 ? 1 : -1;
  if (sp.has('kuehe') || sp.has('weide')) weide(c, cx + seite * r * 0.95 - 11, cy + r * 0.2, 22, 13, jz, R, sp.has('kuehe') ? 6 : 3, sp.has('kuehe'));
  if (sp.has('schafe')) weide(c, cx - seite * r * 0.95 - 10, cy + r * 0.35, 20, 11, jz, R, 6);
  if (sp.has('wein')) { const fx = cx - seite * r * 1.0 - 10, fy = cy - r * 0.5; for (let row = 0; row < 6; row++) for (let k = 0; k < 18; k += 2) px(c, fx + k + (row % 2), fy + row * 3, 1, 2, row % 2 ? '#4a6a2a' : '#3a5a22'); }
  if (sp.has('steinbruch')) grube(c, cx + seite * r * 0.9 - 9, cy - r * 0.6 - 4, 18, 9, R, (o.name || '').includes('Kalk'));
  if (sp.has('mine') || sp.has('silber')) { const mx = cx - seite * r * 0.9, my = cy - r * 0.55; c.fillStyle = '#7f786c'; c.beginPath(); c.ellipse(mx, my + 3, 10, 6, 0, 0, 7); c.fill(); px(c, mx - 3, my - 1, 6, 5, '#2a2420'); px(c, mx - 4, my - 2, 8, 1, '#5a4a36'); px(c, mx + 6, my + 4, 3, 2, '#5a4a36'); }
  if (sp.has('kohle')) for (let k = 0; k < 4; k++) { const mx = cx + (R() - 0.5) * r * 1.6, my = cy + r * 0.6 + R() * 6; c.fillStyle = '#3e342a'; c.beginPath(); c.ellipse(mx, my, 4, 2.5, 0, 0, 7); c.fill(); }
  if (sp.has('holz') || sp.has('harz')) for (let k = 0; k < 3; k++) { const mx = cx + (R() - 0.5) * r * 1.4, my = cy + r * 0.55; for (let j = 0; j < 3; j++) px(c, mx, my - j * 2, 6 - j, 2, j % 2 ? '#8a6238' : '#a07448'); }
  if (sp.has('salzgarten') || sp.has('salz')) for (let k = 0; k < 6; k++) px(c, cx - r * 0.9 + k * 6, cy + r * 0.75, 5, 4, k % 2 ? '#e8e8e0' : '#d0dcd8');
  if (sp.has('suedfruechte')) { const fx = cx + seite * r * 0.9 - 9, fy = cy - r * 0.35; px(c, fx, fy, 18, 11, '#a8824e'); for (let k = 0; k < 8; k++) { const x = fx + 1 + (k % 4) * 4, y = fy + 1 + Math.floor(k / 4) * 5; px(c, x, y, 3, 3, '#4f8040'); px(c, x + k % 2, y + 1, 1, 1, k % 3 ? '#f0c040' : '#f08a30'); } }
  if (sp.has('suesswein')) for (let k = 0; k < 10; k++) { const x = cx - seite * r * 0.95 - 10 + (k % 5) * 5 + (k > 4 ? 2 : 0), y = cy + r * 0.25 + Math.floor(k / 5) * 5; px(c, x, y, 4, 3, '#3a3234'); px(c, x, y, 4, 1, '#7a6c66'); px(c, x + 1, y + 1, 2, 1, '#8ab04e'); }
  if (sp.has('purpur')) for (let k = 0; k < 4; k++) { const x = cx - seite * r * 0.5 + k * 5 - 8, y = cy + r * 0.62; px(c, x, y, 4, 3, '#584c4a'); px(c, x, y, 4, 1, ['#a8305a', '#c8405a', '#7a2048', '#d8507a'][k]); }
  if (sp.has('kraeuter') || sp.has('pilze') || sp.has('heiler')) for (let k = 0; k < 10; k++) px(c, cx + seite * r * 0.7 + (k % 5) * 3, cy + r * 0.45 + Math.floor(k / 5) * 3, 2, 2, k % 3 ? '#6a9a4a' : '#c8a0d0');
  // Häuser
  const list = [], inner = gross ? r * 0.3 : r * 0.18;
  for (let k = 0; k < n; k++) {
    const a = k * 2.39996 + R() * 0.5, d = inner + (r * 0.92 - inner) * Math.sqrt((k + 0.5) / n) * (0.88 + R() * 0.2);
    const w = gross && k < n * 0.3 ? 6 + Math.round(R() * 3) : 5 + Math.round(R() * 2);
    const hx = cx + Math.cos(a) * d, hy = cy + Math.sin(a) * d * 0.78;
    if (!sp.has('stelzen') && punkt(o.x + hx - cx, o.y + hy - cy).wasser) continue;
    list.push({ x: hx - w / 2, y: hy - 4, w, h: gross && k < n * 0.25 ? 4 : 3, r: R() });
  }
  list.sort((a, b) => a.y - b.y);
  const stelzen = sp.has('stelzen');
  for (const hs of list) { if (stelzen) { px(c, hs.x + 1, hs.y + 6, 1, 3, '#4a3a26'); px(c, hs.x + hs.w - 2, hs.y + 6, 1, 3, '#4a3a26'); } haus(c, hs.x, hs.y - (stelzen ? 2 : 0), hs.w, hs.h, stil, hs.r, gross); }
  // Bauten in der Mitte
  if (sp.has('hof') || o.art === 'burg' || sp.has('burg')) {
    if (sp.has('fels')) { c.fillStyle = '#7a7366'; c.beginPath(); c.ellipse(cx, cy + 6, 16, 9, 0, 0, 7); c.fill(); px(c, cx - 14, cy + 6, 28, 2, '#5f594e'); }
    burg(c, cx - 8, cy - 10, farbe);
  }
  if (sp.has('dom') || sp.has('kloster')) kirche(c, cx + (sp.has('hof') ? 14 : -5), cy - 12, stil === 'stroh' ? 'ziegel' : stil);
  if (sp.has('gilde')) { px(c, cx - 3, cy - 14, 7, 16, '#3a3434'); px(c, cx - 3, cy - 14, 1, 16, '#4e4646'); for (let i = 0; i < 7; i += 2) px(c, cx - 3 + i, cy - 15, 1, 1, '#4e4646'); px(c, cx, cy - 22, 1, 8, '#2a2420'); px(c, cx + 1, cy - 22, 5, 3, '#1a1616'); px(c, cx - 1, cy - 8, 2, 2, '#c84a2a'); }
  if (sp.has('markt')) for (let k = 0; k < 7; k++) { const a = k * 0.9, d = r * 0.16; px(c, cx + Math.cos(a) * d * 1.3 - 1, cy + Math.sin(a) * d, 3, 2, ['#c84a3a', '#e8c25a', '#4a7ac8', '#f0ece0'][k % 4]); }
  if (sp.has('muehle') || sp.has('korn')) for (let k = 0; k < (sp.has('korn') ? 3 : 1); k++) { const mx = cx + seite * (r * 0.85 + k * 9), my = cy - r * 0.35 + k * 6; px(c, mx, my, 4, 7, '#e0d8c6'); px(c, mx, my, 4, 1, '#8a6a4a'); px(c, mx + 1, my - 4, 2, 4, '#5a4a36'); px(c, mx - 2, my - 3, 8, 1, '#5a4a36'); }
  if (sp.has('leuchtturm')) { const lx = cx - r * 0.9, ly = cy - r * 0.2; for (let i = 0; i < 12; i++) px(c, lx, ly + i, 3, 1, Math.floor(i / 3) % 2 ? '#c84a3a' : '#f0ece0'); px(c, lx - 1, ly - 2, 5, 2, '#3a3434'); px(c, lx, ly - 4, 3, 2, '#ffe890'); }
  if (sp.has('zoll') || sp.has('pass')) { px(c, cx - r * 0.9, cy + 6, r * 1.8, 1, '#c84a3a'); px(c, cx - r * 0.9, cy + 6, 2, 1, '#f0ece0'); }
  // Mauern
  if (o.mauer > 0) {
    const mr = r * 0.98;
    c.save(); c.translate(cx, cy + 2); c.scale(1, 0.8);
    if (o.mauer === 1) { for (let a = 0; a < 6.28; a += 2.2 / mr) { const x = Math.cos(a) * mr, y = Math.sin(a) * mr; c.fillStyle = '#6e4e2e'; c.fillRect(Math.round(x), Math.round(y) - 2, 1, 3); c.fillStyle = '#9a7448'; c.fillRect(Math.round(x), Math.round(y) - 3, 1, 1); } }
    else { c.strokeStyle = 'rgba(30,26,20,.45)'; c.lineWidth = o.mauer === 3 ? 5 : 4; c.beginPath(); c.arc(1, 2, mr, 0, 7); c.stroke(); c.strokeStyle = o.mauer === 3 ? '#b8b2a4' : '#a39d90'; c.lineWidth = o.mauer === 3 ? 3.2 : 2.2; c.beginPath(); c.arc(0, 0, mr, 0, 7); c.stroke();
      c.fillStyle = '#d0cabe'; for (let a = 0; a < 6.28; a += 3 / mr) c.fillRect(Math.round(Math.cos(a) * mr), Math.round(Math.sin(a) * mr) - 2, 1, 1); }
    c.restore();
    const gate = [0.4, 3.6].map((a) => [cx + Math.cos(a) * mr, cy + 2 + Math.sin(a) * mr * 0.8]);
    if (o.mauer >= 2) for (const [gx, gy] of gate) { px(c, gx - 3, gy - 6, 7, 7, '#a39d90'); px(c, gx - 1, gy - 3, 3, 4, '#2a2420'); }
  }
  // Türme
  const tz = Math.min(12, o.tuerme || 0);
  for (let k = 0; k < tz; k++) { const a = (k / Math.max(1, tz)) * 6.28 + 0.8, mr = r * (o.mauer ? 0.98 : 0.85); turm(c, cx + Math.cos(a) * mr - 2, cy + 2 + Math.sin(a) * mr * 0.8 - 10, o.mauer >= 2 ? 'schiefer' : stil, farbe); }
  // Fenster und höchster Turm: dort brennt nachts Licht
  const tuerme = Array.from({ length: tz }, (_, k) => { const a = (k / Math.max(1, tz)) * 6.28 + 0.8, mr = r * (o.mauer ? 0.98 : 0.85); return [Math.cos(a) * mr, 2 + Math.sin(a) * mr * 0.8 - 10]; });
  return { cv: c0, S, r, fenster: list.map((h) => [h.x + h.w / 2 - cx, h.y + h.w / 2 + 1 - cy]), turm: sp.has('hof') || o.art === 'burg' || sp.has('burg') ? [0, -15] : tuerme.sort((a, b) => a[1] - b[1])[0] || null };
}

/* ───────── Spielerdörfer: Bild aus den echten Gebäuden, 16 Ausbaustufen ───────── */
export const AUSBAU_NAME = ['', 'Siedlerlager', 'Gehöft', 'Weiler', 'Großer Weiler', 'Dörfchen', 'Dorf', 'Stattliches Dorf', 'Großes Dorf', 'Blühendes Dorf',
  'Handelsdorf', 'Marktdorf', 'Flecken', 'Großer Flecken', 'Landstädtchen', 'Städtchen', 'Landstadt'];
const AUSBAU_PKT = [0, 0, 3, 5, 7, 9, 11, 13, 16, 19, 22, 26, 30, 35, 41, 48, 56];
const NICHT_HAUS = new Set(['feld', 'palisade', 'steinmauer', 'gemuesegarten', 'obstgarten', 'bewaesserung', 'fischteich', 'festwiese', 'turnierplatz', 'schiessplatz', 'kraeutergarten', 'markt', 'dorfbrunnen', 'gerichtslinde', 'lehmgrube', 'wassergraben']);
export function ausbauInfo(o) {
  const ab = o.spieler?.ausbau || []; let p = 0;
  for (const [t, l] of ab) {
    const lv = Math.max(1, l || 1);
    if (t === 'palisade') p += 2; else if (t === 'steinmauer') p += 4; else if (t === 'feld' || NICHT_HAUS.has(t)) p += 0.6 + 0.3 * (lv - 1); else p += 1 + 0.5 * (lv - 1);
  }
  p += (o.spieler?.bewohner || o.einwohner || 0) / 6;
  let st = 1; while (st < 16 && p >= AUSBAU_PKT[st + 1]) st++;
  const naechste = st < 16 ? AUSBAU_PKT[st + 1] : null;
  return { stufe: st, name: AUSBAU_NAME[st], punkte: Math.round(p * 10) / 10, naechste, anteil: naechste ? Math.max(0, Math.min(1, (p - AUSBAU_PKT[st]) / (naechste - AUSBAU_PKT[st]))) : 1 };
}
export const dorfRadius = (o) => 13 + ausbauInfo(o).stufe * 1.5;

export function spielerDorfBild(o, reiche, jz = 'sommer') {
  const info = ausbauInfo(o), st = info.stufe, r = dorfRadius(o), S = Math.ceil(r * 2.7);
  const c0 = document.createElement('canvas'); c0.width = S; c0.height = S;
  const c = c0.getContext('2d'), R = rng(hstr(o.id)), cx = Math.round(S / 2), cy = Math.round(S / 2);
  const farbe = reiche?.[o.reich]?.farbe || '#c04030', stil0 = o.stil || 'stroh', SHD = 'rgba(20,24,16,.35)';
  const ab = (o.spieler?.ausbau || []).map(([t, l]) => ({ t, l: Math.max(1, l || 1) }));
  const hat = (t) => ab.some((b) => b.t === t), mauer = hat('steinmauer') ? 2 : hat('palisade') ? 1 : 0;
  const laub = (x, y, rr = 2) => { px(c, x, y + rr, 1, 2, '#4a3424'); c.fillStyle = '#2f5a2c'; c.beginPath(); c.arc(x + 0.5, y + 0.5, rr, 0, 7); c.fill(); px(c, x - rr + 1, y - 1, 2, 1, '#4f7c3a'); };
  const rauch = (x, y) => { px(c, x, y, 1, 1, 'rgba(225,225,220,.75)'); px(c, x + 1, y - 2, 2, 1, 'rgba(225,225,220,.5)'); px(c, x, y - 4, 2, 1, 'rgba(225,225,220,.3)'); };
  const fahne = (x, y, h = 6) => { px(c, x, y, 1, h, '#4a3a2a'); px(c, x + 1, y, 3, 2, farbe); px(c, x + 1, y + 2, 2, 1, farbe); };
  // 1) Grund: Dorfplatz und Wege wachsen mit der Stufe
  const platz = 0.16 + st * 0.012;
  c.fillStyle = st >= 10 ? 'rgba(200,190,165,.7)' : 'rgba(160,140,100,.4)'; c.beginPath(); c.ellipse(cx, cy, r * platz * 1.4, r * platz, 0, 0, 7); c.fill();
  if (st >= 10) for (let k = 0; k < 14; k++) { const a = R() * 6.28, d = R() * r * platz; px(c, cx + Math.cos(a) * d * 1.3, cy + Math.sin(a) * d, 1, 1, 'rgba(120,110,95,.6)'); }
  const wege = st >= 12 ? 4 : st >= 8 ? 3 : st >= 3 ? 2 : 1, wegA = [];
  c.strokeStyle = st >= 8 ? 'rgba(185,175,150,.85)' : 'rgba(150,125,85,.6)'; c.lineWidth = st >= 8 ? 2 : 1;
  for (let k = 0; k < wege; k++) { const a = (k / wege) * 6.28 + R() * 0.6 + 0.3; wegA.push(a); c.beginPath(); c.moveTo(cx, cy); c.quadraticCurveTo(cx + Math.cos(a + 0.35) * r * 0.5, cy + Math.sin(a + 0.35) * r * 0.4, cx + Math.cos(a) * r * 1.25, cy + Math.sin(a) * r * 1.0); c.stroke(); }
  // 2) Felder, Gärten, Weiden außen herum
  const felder = ab.filter((b) => ['feld', 'bauernhof', 'gemuesegarten', 'obstgarten', 'bewaesserung', 'kraeutergarten'].includes(b.t));
  felder.forEach((b, i) => {
    const a = 2.2 + i * 1.3 + R() * 0.4, d = r * (mauer ? 1.14 : 0.98), ox = Math.round(cx + Math.cos(a) * d * 1.1), oy = Math.round(cy + Math.sin(a) * d * 0.75);
    if (b.t === 'obstgarten') { for (let k = 0; k < 3 + b.l; k++) laub(ox - 5 + (k % 3) * 4, oy - 3 + Math.floor(k / 3) * 4, 1.6); return; }
    if (b.t === 'gemuesegarten' || b.t === 'kraeutergarten') { beet(c, ox - 4, oy - 3, 7 + Math.min(4, b.l), 4 + Math.min(2, b.l - 1), jz, b.t === 'kraeutergarten'); return; }
    // Feld, Bauernhof, Bewässerung: kleine Äcker, mit der Stufe mehr und größer; ab Stufe 3 mit Pflanzreihen
    const n = b.t === 'bauernhof' ? 2 + Math.min(2, b.l - 1) : Math.min(6, 1 + b.l), pw = 7 + Math.min(4, b.l), ph = 4 + Math.min(2, Math.floor(b.l / 2));
    for (let k = 0; k < n; k++) { const col = k % 2, row = Math.floor(k / 2); acker(c, ox - pw - 1 + col * (pw + 1) + (row % 2) * 2, oy - ph + row * (ph + 1), pw, ph, jz, R, b.l >= 3); }
  });
  if (o.spezial?.includes('weide') || o.spezial?.includes('schafe') || hat('stall')) { const a = 0.5 + R() * 0.6, d = r * (mauer ? 1.2 : 1.05); weide(c, cx + Math.cos(a) * d * 1.1 - 9, cy + Math.sin(a) * d * 0.75 - 4, 18, 10, jz, R, hat('stall') ? 5 : 4); }
  // 3) Gebäude auf einer Spirale um den Platz (Langhaus in die Mitte nach oben)
  const haeuser = ab.filter((b) => !NICHT_HAUS.has(b.t) && b.t !== 'langhaus'), list = [];
  const n = Math.max(1, haeuser.length), inner = r * (platz + 0.12);
  haeuser.forEach((b, k) => {
    const a = k * 2.39996 + 0.9 + R() * 0.3, d = inner + (r * 0.86 - inner) * Math.sqrt((k + 0.5) / n);
    const x = cx + Math.cos(a) * d * 1.15, y = cy + Math.sin(a) * d * 0.72;
    list.push({ b, x, y });
  });
  if (hat('langhaus')) list.push({ b: ab.find((x) => x.t === 'langhaus'), x: cx, y: cy - r * platz - 2, mitte: true });
  // Vorstadt außerhalb der Mauer ab Stufe 13
  if (st >= 13) for (let k = 0; k < (st - 12) * 2; k++) { const a = R() * 6.28, d = r * (1.08 + R() * 0.12); list.push({ b: { t: 'huette', l: 1 }, x: cx + Math.cos(a) * d, y: cy + Math.sin(a) * d * 0.75 }); }
  list.sort((p, q) => p.y - q.y);
  const STEIN = new Set(['steinhaus', 'herrenhaus', 'steinmetz', 'steinturm', 'kaserne', 'ruestkammer', 'badehaus', 'bibliothek', 'kontor', 'gildenhaus', 'schreibstube', 'dorfschule', 'heilerhaus', 'torhaus', 'alchemistenturm']);
  const RAUCH = new Set(['schmiede', 'koehlerei', 'baeckerei', 'brauerei', 'toepferei', 'glashuette', 'ziegelei', 'pechsiederei', 'raeucherkammer', 'salzsiede', 'gerberei', 'gasthaus']);
  for (const { b, x, y, mitte } of list) {
    const t = b.t, lv = b.l;
    if (t === 'wachturm' || t === 'steinturm') { turm(c, x - 2, y - 10 - (t === 'steinturm' ? 2 : 0), t === 'steinturm' || st >= 9 ? 'schiefer' : stil0, farbe); if (lv >= 3) px(c, x, y - 13, 1, 1, '#ffe080'); continue; }
    if (t === 'muehle') { px(c, x - 2, y - 5, 4, 7, '#e0d8c6'); px(c, x - 2, y - 5, 4, 1, '#8a6a4a'); px(c, x - 1, y - 9, 2, 4, '#5a4a36'); px(c, x - 4, y - 8, 8, 1, '#5a4a36'); px(c, x - 0.5, y - 12, 1, 8, '#5a4a36'); continue; }
    if (t === 'imkerei') { for (let k = 0; k < 3; k++) { px(c, x - 4 + k * 3, y - 1, 2, 2, '#d8b050'); px(c, x - 4 + k * 3, y - 2, 2, 1, '#8a6a3a'); } continue; }
    if (t === 'holzplatz' || t === 'holzfaeller' || t === 'saegewerk') { for (let j = 0; j < 3; j++) px(c, x - 3, y - j * 2, 6 - j, 2, j % 2 ? '#8a6238' : '#a07448'); if (t === 'holzplatz') continue; }
    // Hausgröße wächst mit der Ausbaustufe, ab Stufe 4 zweistöckig
    let w = 5 + Math.min(3, lv - 1) + (mitte ? 5 + Math.min(4, lv) : 0) + (['scheune', 'lagerhaus', 'kaserne', 'herrenhaus', 'gasthaus', 'bauernhof'].includes(t) ? 2 : 0);
    const hh = (lv >= 4 || mitte) ? 4 : 3;
    let stil = stil0; if (STEIN.has(t) || (st >= 10 && lv >= 3)) stil = st >= 12 ? 'ziegel' : 'schiefer'; if (t === 'scheune' || t === 'stall' || t === 'pferdestall' || t === 'belagerungswerkstatt') stil = 'holz';
    const hx = Math.round(x - w / 2), hy = Math.round(y - 4);
    if (t === 'scheune') { haus(c, hx, hy, w, hh, 'holz', 0.5); px(c, hx + 1, hy + Math.round(w / 2) + 1, w - 2, hh - 1, '#9a3a2a'); px(c, hx + Math.floor(w / 2) - 1, hy + Math.round(w / 2) + hh - 2, 2, 2, '#3a2a1c'); }
    else haus(c, hx, hy, w, hh, stil, 0.5, st >= 9 || mitte);
    if (STEIN.has(t)) px(c, hx, hy + Math.round(w / 2) + hh - 1, w, 1, '#8a857a');
    if (RAUCH.has(t)) rauch(hx + w - 2, hy - 2);
    if (t === 'gasthaus') { px(c, hx + w, hy + Math.round(w / 2), 1, 2, '#4a3a2a'); px(c, hx + w + 1, hy + Math.round(w / 2) + 1, 2, 2, '#e8c25a'); }
    if (t === 'kaserne' || t === 'ruestkammer') fahne(hx + w - 1, hy - 6, 6);
    if (t === 'lagerhaus' || t === 'kornspeicher') px(c, hx + 1, hy + Math.round(w / 2) + 1, 2, 2, '#c8a050');
    if (mitte) { if (st >= 6) fahne(hx + w - 2, hy - 7, 7); if (st >= 12) fahne(hx + 1, hy - 7, 7); if (st >= 14) { px(c, hx + Math.floor(w / 2) - 1, hy - 8, 3, 9, '#c8c0ae'); px(c, hx + Math.floor(w / 2) - 1, hy - 10, 3, 2, '#5a6676'); px(c, hx + Math.floor(w / 2), hy - 6, 1, 1, '#2a2420'); } }
    if (st >= 9 && R() < 0.35) px(c, hx + 1, hy + Math.round(w / 2) + 1, 1, 1, '#ffe8a0');
  }
  // 4) Platz-Schmuck: Brunnen, Marktstände, Festwiese, Linde
  if (hat('dorfbrunnen') || st >= 5) { px(c, cx - 2, cy + 1, 5, 3, '#8a857a'); px(c, cx - 1, cy + 2, 3, 1, '#4a7f9e'); px(c, cx - 2, cy - 2, 1, 3, '#5a4a36'); px(c, cx + 2, cy - 2, 1, 3, '#5a4a36'); px(c, cx - 2, cy - 3, 5, 1, '#6e4a2e'); }
  if (hat('markt') || st >= 11) for (let k = 0; k < 3 + Math.min(4, st - 9); k++) { const a = k * 1.1 + 0.4, d = r * platz * 1.05, x = cx + Math.cos(a) * d * 1.3, y = cy + Math.sin(a) * d; px(c, x, y + 1, 4, 2, '#8a6238'); px(c, x, y, 4, 1, ['#c84a3a', '#e8c25a', '#4a7ac8', '#f0ece0'][k % 4]); }
  if (hat('festwiese') || hat('turnierplatz')) { const fx = cx + r * 0.55, fy = cy + r * 0.55; for (let k = 0; k < 4; k++) fahne(fx + k * 4, fy - 5, 5); }
  if (hat('gerichtslinde') || st >= 7) laub(cx - r * platz * 1.3, cy - 2, 3);
  if (st >= 7) for (let k = 0; k < Math.min(6, st - 5); k++) { const a = R() * 6.28, d = r * (0.5 + R() * 0.35); laub(cx + Math.cos(a) * d * 1.15, cy + Math.sin(a) * d * 0.72, 1.6); }
  if (st >= 11) for (let k = 0; k < 10; k++) { const a = R() * 6.28, d = r * (0.3 + R() * 0.5); px(c, cx + Math.cos(a) * d * 1.2, cy + Math.sin(a) * d * 0.7, 1, 1, ['#e85a7a', '#f0d040', '#9a6ad8'][k % 3]); }
  if (st >= 15) { px(c, cx - 1, cy + 6, 3, 1, '#8a857a'); px(c, cx, cy + 3, 1, 3, '#c8c0ae'); px(c, cx - 1, cy + 2, 3, 1, '#d8d0be'); }
  if (st >= 9) for (const a of wegA) for (let k = 2; k <= 4; k++) { const d = r * 0.25 * k; px(c, cx + Math.cos(a) * d - 1, cy + Math.sin(a) * d * 0.8 - 1, 1, 1, '#ffe08a'); }
  // 5) Mauern: Palisade oder Steinmauer mit Toren (Torhaus = Tortürme)
  if (mauer) {
    const mr = r * 0.98; c.save(); c.translate(cx, cy + 2); c.scale(1.15, 0.8);
    if (mauer === 1) { for (let a = 0; a < 6.28; a += 2 / mr) { const x = Math.cos(a) * mr, y = Math.sin(a) * mr; if (wegA.some((w) => Math.abs(((a - w + 9.42) % 6.28) - 3.14) < 0.12)) continue; c.fillStyle = '#6e4e2e'; c.fillRect(Math.round(x), Math.round(y) - 2, 1, 3); c.fillStyle = '#9a7448'; c.fillRect(Math.round(x), Math.round(y) - 3, 1, 1); } }
    else { c.strokeStyle = 'rgba(30,26,20,.45)'; c.lineWidth = 4; c.beginPath(); c.arc(1, 2, mr, 0, 7); c.stroke(); c.strokeStyle = '#a39d90'; c.lineWidth = 2.4; c.beginPath(); c.arc(0, 0, mr, 0, 7); c.stroke(); c.fillStyle = '#d0cabe'; for (let a = 0; a < 6.28; a += 3 / mr) c.fillRect(Math.round(Math.cos(a) * mr), Math.round(Math.sin(a) * mr) - 2, 1, 1); }
    c.restore();
    const tor = hat('torhaus') || mauer === 2;
    for (const a of wegA.slice(0, tor ? 4 : 2)) { const gx = cx + Math.cos(a) * mr * 1.15, gy = cy + 2 + Math.sin(a) * mr * 0.8; if (mauer === 2) { px(c, gx - 3, gy - 6, 7, 7, '#a39d90'); px(c, gx - 1, gy - 3, 3, 4, '#2a2420'); if (hat('torhaus')) { turm(c, gx - 6, gy - 12, 'schiefer', farbe); turm(c, gx + 3, gy - 12, 'schiefer', farbe); } } else { px(c, gx - 2, gy - 4, 1, 5, '#5a3e24'); px(c, gx + 2, gy - 4, 1, 5, '#5a3e24'); px(c, gx - 2, gy - 5, 5, 1, '#8a6238'); } }
  }
  // Siedlerlager: Zelte und Lagerfeuer, solange kaum gebaut ist
  if (st <= 2) { for (let k = 0; k < 2; k++) { const x = cx - 8 + k * 12, y = cy + 4; for (let i = 0; i < 4; i++) px(c, x + 2 - i, y + i, 1 + i * 2, 1, i ? '#c8b89a' : '#e0d4b8'); } px(c, cx, cy + 6, 2, 1, '#c84a2a'); px(c, cx, cy + 5, 1, 1, '#ffd060'); rauch(cx, cy + 3); }
  return { cv: c0, S, r, fenster: list.map((h) => [h.x - cx, h.y - cy]) };
}

/* ───────── Wegnetz: Figuren nehmen denselben Weg, mit dem der Server die Reisezeit rechnet ─────────
   (wege_berechnen/weg_kosten): Straßen kosten je Luftlinie Pflaster 0,76, Reichsstraße ~0,88, Landweg ~0,93,
   Pfad 0,95, Fähre 0,55 + Anlegen; Boote auf Flüssen flussab schneller als flussauf (welt_flusswege);
   querfeldein zwischen zwei Orten bis 1800 kostet das 1,5-Fache der Luftlinie (im Schnee 1,725) – nie übers Meer, über Seen nur im Winter.
   Trampelspuren zählen (wie am Server) noch nicht als Weg; im Winter frieren Flüsse und Seefähren ein. */
const lerp = (a, b, t) => a + (b - a) * t;
let NETZ = null; const ROUTEN = new Map();
const plen = (pts) => { let L = 0; for (let i = 1; i < pts.length; i++) L += Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]); return L; };
const FAKTOR = { stein: 0.756, haupt: 0.882, land: 0.934, pfad: 0.945 }, QUER = 1800;
let QF = 1.5; // querfeldein je Luftlinie; im Schnee 1,725
const stk = (pts, boot) => ({ pts, boot: Array.isArray(boot) ? boot : pts.slice(1).map(() => !!boot) });
const umgedreht = (t) => ({ pts: t.pts.slice().reverse(), boot: t.boot.slice().reverse() });
export function setzeWegnetz(wege, orte, extra = {}) {
  if (!wege?.length) return;
  const knoten = new Map(orte.map((o) => [o.id, { id: o.id, x: o.x, y: o.y, r: ortRadius(o), kanten: [] }])), kanten = [];
  const winter = !!extra.winter, dazu = (A, B, k) => { kanten.push(k); A.kanten.push(k); B.kanten.push(k); };
  for (const w of wege) {
    const A = knoten.get(w.a), B = knoten.get(w.b); if (!A || !B || w.pts.length < 2) continue;
    if (w.typ === 'faehre' && (extra.see || []).some((q) => (q[0] === w.a && q[1] === w.b) || (q[0] === w.b && q[1] === w.a))) continue; // übers Meer wird gesegelt
    if (winter && w.friert) continue; // Fähre liegt im Eis
    if (!FAKTOR[w.typ] && w.typ !== 'faehre') continue; // Trampelspur: noch kein Weg
    // Kosten genau wie am Server (weg_kosten: Wegart, Länge, Schnee); ohne Angabe die Grundformel
    const luft = Math.hypot(A.x - B.x, A.y - B.y), c = w.k != null ? +w.k : w.typ === 'faehre' ? luft * 0.55 + 400 : luft * FAKTOR[w.typ];
    dazu(A, B, { a: w.a, b: w.b, ...stk(w.pts, w.typ === 'faehre'), L: plen(w.pts), cab: c, cba: c, typ: w.typ });
    // Haltestellen: Orte, durch die die Straße führt – Teilstrecken dazwischen, anteilig wie am Server
    // Server speichert die Haltestellen in Richtung a→b mit a < b; die Linie hier kann andersherum laufen
    const halte = w.halteServer ? (w.a < w.b ? w.halteServer : w.halteServer.map((h) => ({ ort: h.ort, t: 1 - h.t })).reverse()) : w.halte;
    if (halte?.length) {
      const cum = [0]; for (let i = 1; i < w.pts.length; i++) cum.push(cum[i - 1] + Math.hypot(w.pts[i][0] - w.pts[i - 1][0], w.pts[i][1] - w.pts[i - 1][1]));
      const L = cum[cum.length - 1] || 1, idx = (t) => { let i = 0; while (i < cum.length - 1 && cum[i + 1] < t * L) i++; return i; };
      const stops = [{ ort: w.a, t: 0 }, ...halte.filter((h) => knoten.has(h.ort)), { ort: w.b, t: 1 }];
      for (let i = 0; i < stops.length - 1; i++) {
        const u = stops[i], v = stops[i + 1]; if (u.ort === v.ort || (i === 0 && i + 1 === stops.length - 1)) continue;
        const U = knoten.get(u.ort), V = knoten.get(v.ort), i0 = idx(u.t), i1 = idx(v.t);
        const pts = [[U.x, U.y], ...w.pts.slice(i0 + 1, i1 + 1), [V.x, V.y]], kc = c * Math.max(0, v.t - u.t);
        dazu(U, V, { a: u.ort, b: v.ort, ...stk(pts, false), L: plen(pts), cab: kc, cba: kc, typ: w.typ });
      }
    }
  }
  for (const f of extra.fluesse || []) {
    const A = knoten.get(f.a), B = knoten.get(f.b); if (!A || !B || !f.pts) continue;
    dazu(A, B, { a: f.a, b: f.b, pts: f.pts, boot: f.boot, L: plen(f.pts), cab: +f.kab, cba: +f.kba, typ: 'fluss' });
  }
  // Seereisen zwischen Küstenorten: Der Kurs wird erst gerechnet, wenn ihn jemand fährt
  for (const [a, b, kab, kba] of extra.see || []) { const A = knoten.get(a), B = knoten.get(b); if (A && B) dazu(A, B, { a, b, pts: [[A.x, A.y], [B.x, B.y]], boot: [true], L: 1, cab: +kab, cba: +kba, typ: 'see' }); }
  NETZ = { knoten, kanten, orte, liste: [...knoten.values()], sperr: extra.sperr || new Set(), winter }; QF = winter ? 1.725 : 1.5; ROUTEN.clear();
}
const gesperrt = (a, b) => NETZ.sperr.has(a < b ? a + '|' + b : b + '|' + a);
// Querfeldein von einem freien Punkt aus: nicht übers Meer, über Seen nur im Winter
function querOk(x0, y0, x1, y1) {
  const d = Math.hypot(x1 - x0, y1 - y0), n = Math.ceil(d / 12); let meer = 0, see = 0;
  for (let k = 1; k < n; k++) { const p = punkt(x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n); if (p.wasser === 1) meer++; else if (p.wasser === 3) see++; if (meer > 2 || (!NETZ.winter && see > 2)) return false; }
  return true;
}
// Ort, in dem man steht, oder nächster Punkt auf einer Straße (nicht auf dem Wasser)
function andocken(x, y) {
  for (const n of NETZ.liste) if (Math.hypot(n.x - x, n.y - y) < n.r * 1.1) return { ort: n.id, d: 0 };
  let best = null;
  for (const k of NETZ.kanten) { if (k.typ === 'fluss' || k.typ === 'faehre' || k.typ === 'see') continue; for (let i = 0; i < k.pts.length - 1; i++) {
    const [ax, ay] = k.pts[i], [bx, by] = k.pts[i + 1], dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy || 1, u = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / l2));
    const qx = ax + dx * u, qy = ay + dy * u, d = Math.hypot(qx - x, qy - y);
    if (!best || d < best.d) best = { k, i, q: [qx, qy], d };
  } }
  return best;
}
// Schnellster Weg von (x0,y0) nach (x1,y1) – als Punktliste; route.boot[i] = Stück i→i+1 im Boot
export function route(x0, y0, x1, y1, ab = Date.now()) {
  const direkt = [[x0, y0], [x1, y1]], D = Math.hypot(x1 - x0, y1 - y0);
  let erg = direkt;
  if (NETZ && D >= 40) {
    const wk = Math.floor(ab / 21600000), key = [x0, y0, x1, y1].map(Math.round).join(',') + '|' + wk; const alt = ROUTEN.get(key); if (alt) return alt;
    // Auf eine andere Insel: zum nächsten Wasser mit Anschluss ans Meer und von dort im Boot (im Winter sind nur die breiten Ströme offen)
    const m0 = landmasse(x0, y0), m1 = landmasse(x1, y1), anders = m0 !== m1 || m0 === 'see';
    if (anders) {
      const q = seeReise(x0, y0, x1, y1, { winter: NETZ.winter, wind: windBei(ab) });
      if (q) { erg = q.pts; erg.boot = q.boot; laengen(erg); if (ROUTEN.size > 300) ROUTEN.clear(); ROUTEN.set(key, erg); return erg; }
    }
    // Anschlüsse eines Punkts: der Ort selbst, die Straße darunter (anteilig) und querfeldein zu Orten in Reichweite
    const anschluesse = (x, y) => {
      const h = andocken(x, y), out = [];
      if (h?.ort) { out.push({ zu: h.ort, c: 0, t: stk([[x, y]], false) }); return out; }
      if (h && h.d < 60) {
        const p = h.k.pts, vorne = [h.q, ...p.slice(0, h.i + 1).reverse()], hinten = [h.q, ...p.slice(h.i + 1)], f = h.k.cab / (h.k.L || 1);
        out.push({ zu: h.k.a, c: h.d * QF + plen(vorne) * f, t: stk([[x, y], ...vorne], false) }, { zu: h.k.b, c: h.d * QF + plen(hinten) * f, t: stk([[x, y], ...hinten], false) });
      }
      for (const n of NETZ.liste) { const d = Math.hypot(n.x - x, n.y - y); if (d <= QUER && querOk(x, y, n.x, n.y)) out.push({ zu: n.id, c: d * QF, t: stk([[x, y], [n.x, n.y]], false) }); }
      return out;
    };
    const dist = new Map(), vor = new Map(), fertig = new Set();
    const start = anschluesse(x0, y0); if (!NETZ.liste.some((n) => Math.hypot(n.x - x0, n.y - y0) < n.r * 1.1)) start.push(...bootVonHier(x0, y0, NETZ.orte, NETZ.winter).map((b) => ({ zu: b.zu, c: b.c, t: { pts: b.pts, boot: b.boot } })));
    for (const a of start) if (a.c < (dist.get(a.zu) ?? Infinity)) { dist.set(a.zu, a.c); vor.set(a.zu, { von: null, t: a.t }); }
    const ziel = new Map(); for (const a of anschluesse(x1, y1)) if (a.c < (ziel.get(a.zu)?.c ?? Infinity)) ziel.set(a.zu, { c: a.c, t: umgedreht(a.t) });
    let bestC = D <= QUER && querOk(x0, y0, x1, y1) ? D * QF : Infinity, bestId = null;
    for (;;) {
      let id = null, dm = Infinity; for (const [k, v] of dist) if (!fertig.has(k) && v < dm) { dm = v; id = k; }
      if (id == null || dm >= bestC) break; fertig.add(id);
      const z = ziel.get(id); if (z && dm + z.c < bestC) { bestC = dm + z.c; bestId = id; }
      const n = NETZ.knoten.get(id), weiter = (zu, c, t) => { if (!fertig.has(zu) && dm + c < (dist.get(zu) ?? Infinity)) { dist.set(zu, dm + c); vor.set(zu, { von: id, t }); } };
      for (const k of n.kanten) { if (k.a === id) weiter(k.b, k.cab, k); else weiter(k.a, k.cba, k.typ === 'see' ? { see: true, a: k.b, b: k.a } : umgedreht(k)); }
      for (const m of NETZ.liste) if (m !== n && !gesperrt(n.id, m.id)) { const d = Math.hypot(m.x - n.x, m.y - n.y); if (d <= QUER) weiter(m.id, d * QF, stk([[n.x, n.y], [m.x, m.y]], false)); }
    }
    const teile = [stk([[x0, y0]], false)];
    if (bestId) { const kette = [ziel.get(bestId).t]; let id = bestId; while (id) { const v = vor.get(id); kette.unshift(v.t); id = v.von; } teile.push(...kette.map((t) => { if (!t.see && t.typ !== 'see') return t; const A = NETZ.knoten.get(t.a), B = NETZ.knoten.get(t.b), q = seeReise(A.x, A.y, B.x, B.y, { winter: NETZ.winter, wind: windBei(ab) }); return q ? { pts: q.pts, boot: q.boot } : stk([[A.x, A.y], [B.x, B.y]], true); })); }
    teile.push(stk([[x1, y1]], false));
    // Stücke aneinanderhängen: jede Strecke behält, ob sie im Boot gefahren wird
    const pts = [], boot = [];
    for (const t of teile) t.pts.forEach((p, i) => { const l = pts[pts.length - 1]; if (l && Math.hypot(p[0] - l[0], p[1] - l[1]) <= 0.5) return; if (l) boot.push(i > 0 ? !!t.boot[i - 1] : false); pts.push(p); });
    erg = pts.length > 1 ? pts : direkt; erg.boot = pts.length > 1 ? boot : [false];
    if (ROUTEN.size > 300) ROUTEN.clear(); ROUTEN.set(key, erg);
  }
  laengen(erg); return erg;
}
function laengen(p) { if (!p.cum) { const cum = [0]; for (let i = 1; i < p.length; i++) cum.push(cum[i - 1] + Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1])); p.cum = cum; } }
// Ausschnitt einer Route zwischen den Anteilen t0 und t1 (rückwärts, wenn t1 < t0), mit Boot-Kennung und Längen
function teilRoute(r, t0, t1) {
  const cum = r.cum, L = cum[cum.length - 1] || 1, rw = t1 < t0, s0 = Math.max(0, Math.min(t0, t1)) * L, s1 = Math.min(1, Math.max(t0, t1)) * L;
  const bei = (sv) => { let i = 0; while (i < cum.length - 2 && cum[i + 1] < sv) i++; const g = cum[i + 1] - cum[i] || 1, f = Math.max(0, Math.min(1, (sv - cum[i]) / g)); return [[lerp(r[i][0], r[i + 1][0], f), lerp(r[i][1], r[i + 1][1], f)], i]; };
  const [p0, i0] = bei(s0), [p1, i1] = bei(s1), pts = [p0], boot = [];
  for (let i = i0 + 1; i <= i1; i++) { pts.push(r[i]); boot.push(!!r.boot?.[i - 1]); }
  pts.push(p1); boot.push(!!r.boot?.[i1]);
  if (rw) { pts.reverse(); boot.reverse(); }
  const cum2 = [0]; for (let i = 1; i < pts.length; i++) cum2.push(cum2[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]));
  pts.boot = boot; pts.cum = cum2; return pts;
}
// Punkt bei Anteil t (0…1) entlang der Route, dazu Laufrichtung und der schon gegangene Teil
function aufRoute(r, t) {
  const cum = r.cum || [0, Math.hypot(r[1][0] - r[0][0], r[1][1] - r[0][1])], L = cum[cum.length - 1] || 1, ziel = t * L;
  let i = 0; while (i < cum.length - 2 && cum[i + 1] < ziel) i++;
  const seg = cum[i + 1] - cum[i] || 1, u = Math.max(0, Math.min(1, (ziel - cum[i]) / seg)), x = lerp(r[i][0], r[i + 1][0], u), y = lerp(r[i][1], r[i + 1][1], u);
  return { x, y, dx: r[i + 1][0] - r[i][0], i, gegangen: [...r.slice(0, i + 1), [x, y]], rest: [[x, y], ...r.slice(i + 1)], L };
}

// Straßen zwischen den Orten (im Worker gerechnet) – für Karte und Reisefenster gleich
let wegeLaeuft = null;
export function wegeBerechnen(daten) {
  if (wegeLaeuft) return wegeLaeuft;
  wegeLaeuft = (async () => {
    // Straßennetz vom Server (welt_wege: wächst mit der Nutzung); Reihenfolge und Verlauf wie in game/strassen.js
    const orte = daten.orte, list = wegPaare(orte, daten.wege || []);
    startWorker(); if (!worker) return null;
    const r = await job({ typ: 'wege', orte: orte.map((o) => ({ id: o.id, x: o.x, y: o.y, art: o.art })), paare: list, w: WELT.w, h: WELT.h });
    if (r.fehler || !r.wege) { console.warn('Wege:', r.fehler); wegeLaeuft = null; return null; }
    const friert = new Set((daten.wege || []).filter((w) => w.friert).map((w) => w.a + '|' + w.b)), winter = daten.jz === 'winter';
    const vomServer = new Map((daten.wege || []).map((w) => [w.a < w.b ? w.a + '|' + w.b : w.b + '|' + w.a, w]));
    for (const w of r.wege) { const sv = vomServer.get(w.a < w.b ? w.a + '|' + w.b : w.b + '|' + w.a); w.friert = !!sv?.friert; w.k = sv?.k; w.umwegServer = sv?.umweg; w.halteServer = sv?.halte; }
    const fluesse = (daten.fluesse || []).map((f) => { const l = flussVerbindung(orte, f.a, f.b); return l && { ...f, ...l }; }).filter(Boolean);
    const sperr = new Set((daten.quer_gesperrt || []).map(([a, b]) => (a < b ? a + '|' + b : b + '|' + a)));
    setzeWegnetz(r.wege, orte, { fluesse, sperr, winter, see: daten.see });
    r.wege.anleger = []; { const gesehen = new Set(); for (const f of fluesse) for (const p of [f.pts[1], f.pts[f.pts.length - 2]]) { const k = p.map(Math.round).join(','); if (!gesehen.has(k)) { gesehen.add(k); r.wege.anleger.push(p); } } }
    return r.wege;
  })();
  return wegeLaeuft;
}

/* ───────── Position eines Spielers unterwegs ───────── */
// Der Server kennt nur Anfang und Ende einer Reise. Damit man beim Umplanen genau dort weitergeht, wo die Figur steht,
// bekommt er den gezeichneten Weg einmal je Reise gemeldet: [x, y, Anteil, 0 Land | 1 Fluss | 2 Meer]
let gemeldet = null;
export async function streckeMelden(db, daten) {
  const me = daten?.spieler?.find((p) => p.ich), u = me?.unterwegs; if (!u) return false;
  const quest = u.start_pos && u.ziel_pos && u.u0 != null, a = quest ? u.start_pos : u.von_pos, b = quest ? u.ziel_pos : u.nach_pos; if (!a || !b) return false;
  const ab = u.ab ? Date.parse(u.ab) : undefined, key = [a.x, a.y, b.x, b.y, ab].join('|'); if (gemeldet === key) return true;
  if (Math.hypot(a.x - b.x, a.y - b.y) < 40) return false;
  if (!NETZ && !(await wegeBerechnen(daten))) return false;
  const pts = streckePunkte(route(a.x, a.y, b.x, b.y, ab)), { data, error } = await db.rpc('reise_strecke', { p_von: [a.x, a.y], p_nach: [b.x, b.y], p_pts: pts });
  if (!error && data) gemeldet = key; else console.warn('Strecke:', error?.message || 'nicht angenommen');
  return !error && !!data;
}
// Route auf höchstens 240 Punkte eindampfen; die Anteile stammen vom vollen Weg, damit die Stelle auf den Schritt stimmt
export function streckePunkte(r) {
  const n = r.length, L = r.cum[n - 1] || 1, art = (i) => r.boot?.[i] ? (punkt((r[i][0] + r[Math.min(n - 1, i + 1)][0]) / 2, (r[i][1] + r[Math.min(n - 1, i + 1)][1]) / 2).wasser === 1 ? 2 : 1) : 0, K = r.map((_, i) => art(Math.min(i, n - 2)));
  for (let eps = 1.5; ; eps *= 1.6) {
    const keep = new Set([0, n - 1]); for (let i = 1; i < n - 1; i++) if (K[i] !== K[i - 1]) keep.add(i);
    const teile = [...keep].sort((p, q) => p - q).map((v, i, l) => [v, l[i + 1]]).filter((t) => t[1] != null);
    while (teile.length) { const [s, e] = teile.pop(); let m = -1, md = eps; const [ax, ay] = r[s], dx = r[e][0] - ax, dy = r[e][1] - ay, c = r.cum[e] - r.cum[s] || 1;
      for (let i = s + 1; i < e; i++) { const t = (r.cum[i] - r.cum[s]) / c, d = Math.hypot(ax + dx * t - r[i][0], ay + dy * t - r[i][1]); if (d > md) { md = d; m = i; } } // Abstand zur Stelle bei gleichem Anteil, nicht nur zur Linie
      if (m > 0) { keep.add(m); teile.push([s, m], [m, e]); } }
    if (keep.size <= 240) return [...keep].sort((p, q) => p - q).map((i) => [+r[i][0].toFixed(1), +r[i][1].toFixed(1), i === n - 1 ? 1 : +(r.cum[i] / L).toFixed(5), K[i]]);
  }
}
// Ein Ort in Worten statt in Zahlenreihen
const ZAHL = ['keine', 'eine', 'zwei', 'drei', 'vier', 'fünf', 'sechs', 'sieben', 'acht', 'neun', 'zehn', 'elf', 'zwölf'];
function leuteText(o) {
  const n = o.spieler ? (o.spieler.bewohner ?? o.einwohner) : Math.round(o.einwohner / 10) * 10, h = o.spieler ? (o.spieler.ausbau || []).length : o.haeuser, t = o.tuerme || 0, tw = t === 1 ? 'einem Turm' : `${{ 2: 'zwei', 3: 'drei', 4: 'vier', 5: 'fünf', 6: 'sechs' }[t] || t} Türmen`;
  const wo = o.mauer > 0 ? `hinter ${['', 'einer Palisade', 'einer Steinmauer', 'mächtigen Wehrmauern'][o.mauer]}${t ? ` mit ${tw}` : ''}` : t ? `unter den Augen von ${tw}, ohne Mauer` : 'ganz ohne Mauer';
  const gut = { 'in Not': 'Das Brot reicht nicht für alle.', karg: 'Man kommt knapp über den Winter.', 'gut versorgt': 'Man hat, was man braucht.', wohlhabend: 'In den Fenstern hängen Vorhänge, und die Keller sind voll.', blühend: 'Hier klingelt es in den Taschen.' }[o.wohlstand] || '';
  return `${o.spieler ? '' : 'Etwa '}${n} Menschen leben hier in ${o.spieler ? '' : 'rund '}${ZAHL[h] || h} ${o.spieler ? 'Gebäuden' : 'Häusern'}, ${wo}.${gut ? ' ' + gut : ''}`;
}
function nachbarnText(o, liste, byId) {
  const g = { hin: [], her: [], freund: [], feind: [], fern: [] }, und = (l) => l.length < 2 ? l.join('') : l.slice(0, -1).join(', ') + ' und ' + l[l.length - 1];
  for (const b of liste) {
    if (b.a !== o.id && b.b !== o.id) continue; const z = byId.get(b.a === o.id ? b.b : b.a); if (!z) continue; const L = `<a data-ort="${ESC(z.id)}">${ESC(z.name)}</a>`, gr = ESC(b.grund || '');
    if (b.art === 'handel') (b.a === o.id ? g.hin : g.her).push([L, gr]); else if (b.art === 'buendnis' || b.art === 'nachbar') g.freund.push([L, gr]); else if (b.art === 'rivalitaet') g.feind.push([L, gr]);
    else if (b.art === 'furcht') g.fern.push(b.a === o.id ? `In ${L} wird man leise, wenn der Name ${ESC(o.name)} fällt.` : `Über ${L} spricht man hier nur leise.`); else g.fern.push(b.a === o.id ? `Die Abgaben gehen nach ${L}.` : `${L} zahlt hierher Abgaben.`);
  }
  const ware = (l) => und(l.slice(0, 4).map(([L, gr]) => /abkommen|^$/i.test(gr) ? L : `${L} <span class="muted">(${gr})</span>`)) + (l.length > 4 ? ' und noch weiter' : ''), t = [];
  if (g.hin.length) t.push(`Die Wagen fahren nach ${ware(g.hin)}.`); if (g.her.length) t.push(`${g.hin.length ? 'Zurück kommen' : 'Hierher kommen'} Waren aus ${ware(g.her)}.`);
  for (const [L, gr] of g.freund.slice(0, 2)) t.push(gr ? `Mit ${L} ist man gut Freund. „${gr}“, sagt man dazu.` : `Mit ${L} ist man gut Freund.`);
  for (const [L, gr] of g.feind.slice(0, 2)) t.push(gr ? `Den Namen ${L} hört man hier nicht gern. „${gr}“, heißt es.` : `Den Namen ${L} hört man hier nicht gern.`);
  return [...t, ...g.fern.slice(0, 2)].join(' ');
}
// Bei Sturm segelt niemand: Wer gerade auf See wäre, liegt im Hafen am näheren Ufer
function imHafen(q, r, i) {
  if (!q.boot || q.gegend !== 'auf See' || !sturmAufSee()) return q;
  const M = r.meer || (r.meer = r.map((p) => punkt(p[0], p[1]).wasser === 1)); // Flussfahrten zählen nicht: der Hafen liegt an der Mündung
  let a = i, b = i; while (a > 0 && r.boot[a - 1] && M[a]) a--; while (b < r.boot.length - 1 && r.boot[b + 1] && M[b + 1]) b++;
  const d = (p) => Math.hypot(p[0] - q.x, p[1] - q.y), P = d(r[a]) <= d(r[b + 1]) ? r[a] : r[b + 1];
  return { ...q, x: P[0], y: P[1], gegend: 'im Hafen, wartet den Sturm ab', hafen: true };
}
export function spielerPos(sp, orte, jetzt = Date.now()) {
  const home = orte.find((o) => o.id === sp.ort); if (!home) return null;
  const u = sp.unterwegs; if (!u || u.daheim) return { x: home.x, y: home.y + 8, home, unterwegs: false, daheim: true, gegend: 'zu Hause in ' + home.name };
  // Live: Start- und Zielpunkt mit Zeiten → Position wird jeden Frame aus der Uhrzeit berechnet, entlang der Straßen
  // Abenteuer: die ganze Strecke vom Startort zum Ort der Geschichte folgt den Straßen; u0/u1 sind Anteile davon
  if (u.start_pos && u.ziel_pos && u.u0 != null && u.u1 != null) {
    const ganz = route(u.start_pos.x, u.start_pos.y, u.ziel_pos.x, u.ziel_pos.y, u.ab ? Date.parse(u.ab) : undefined), u0 = +u.u0, u1 = +u.u1;
    const ab = u.ab ? Date.parse(u.ab) : 0, bis = u.bis ? Date.parse(u.bis) : 0, live = ab && bis > ab && jetzt < bis;
    const t = live ? Math.max(0, Math.min(1, (jetzt - ab) / (bis - ab))) : 1;
    if (u0 === u1 || !live) { const a = aufRoute(ganz, Math.max(0, Math.min(1, u1))); return { x: a.x, y: a.y, richtung: a.dx < -0.01 ? -1 : 1, home, ziel: [a.x, a.y], t: 1, route: ganz, pfad: a.gegangen, unterwegs: true, gegend: gegend(a.x, a.y, orte) }; }
    const r = teilRoute(ganz, u0, u1), a = aufRoute(r, t), e = r[r.length - 1];
    return imHafen({ x: a.x, y: a.y, richtung: a.dx < -0.01 ? -1 : 1, boot: !!r.boot?.[a.i] && t < 1, home, ziel: [e[0], e[1]], von: [r[0][0], r[0][1]], t, live: t < 1, bis, route: r, gegangen: a.gegangen, rest: a.rest, pfad: a.gegangen, unterwegs: true, gegend: r.boot?.[a.i] && t < 1 ? (punkt(a.x, a.y).wasser === 1 ? 'auf See' : 'im Boot') : gegend(a.x, a.y, orte) }, r, a.i);
  }
  if (u.von_pos && u.nach_pos && u.ab && u.bis) {
    const ab = Date.parse(u.ab), bis = Date.parse(u.bis), t = bis > ab ? Math.max(0, Math.min(1, (jetzt - ab) / (bis - ab))) : 1;
    const r = route(u.von_pos.x, u.von_pos.y, u.nach_pos.x, u.nach_pos.y, ab), a = aufRoute(r, t);
    return imHafen({ x: a.x, y: a.y, richtung: a.dx < -0.01 ? -1 : 1, boot: !!r.boot?.[a.i] && t < 1, home, ziel: [u.nach_pos.x, u.nach_pos.y], von: [u.von_pos.x, u.von_pos.y], t, live: t < 1, bis, route: r, gegangen: a.gegangen, rest: a.rest, pfad: a.gegangen, unterwegs: true, gegend: r.boot?.[a.i] && t < 1 ? (punkt(a.x, a.y).wasser === 1 ? 'auf See' : 'im Boot') : gegend(a.x, a.y, orte) }, r, a.i);
  }
  if (u.pos) { const x = u.pos.x, y = u.pos.y; return { x, y, home, ziel: [x, y], t: 1, pfad: [[x, y]], unterwegs: true, gegend: gegend(x, y, orte) }; }
  const seed = u.seed || 0.5, a = seed * Math.PI * 2, dist = u.dist || 150;
  let tx = home.x + Math.cos(a) * dist, ty = home.y + Math.sin(a) * dist * 0.85;
  const want = ORT_ZIEL[u.ziel_art] || 'wald', fest = u.ziel_ort && orte.find((o) => o.id === u.ziel_ort);
  if (fest) {
    const d = Math.max(1, Math.hypot(fest.x - home.x, fest.y - home.y)), rr = ortRadius(fest) * 0.9; tx = fest.x - (fest.x - home.x) / d * rr; ty = fest.y - (fest.y - home.y) / d * rr;
  } else if (want === 'ort') {
    const n = orte.filter((o) => o.id !== home.id && !o.spieler).sort((p, q) => Math.hypot(p.x - tx, p.y - ty) - Math.hypot(q.x - tx, q.y - ty))[0];
    if (n && dist > 60) { const d = Math.hypot(n.x - home.x, n.y - home.y), rr = ortRadius(n) * 1.1; tx = n.x - (n.x - home.x) / d * rr; ty = n.y - (n.y - home.y) / d * rr; }
  } else {
    let best = null, bs = -1e9;
    for (let k = 0; k < 28; k++) {
      const aa = k * 2.39996, dd = 18 + Math.sqrt(k / 28) * 170, x = Math.max(WELT.x0 + 40, Math.min(WELT.w - 40, tx + Math.cos(aa) * dd)), y = Math.max(40, Math.min(WELT.h - 40, ty + Math.sin(aa) * dd));
      const p = punkt(x, y); if (p.wasser) continue;
      let sc = -dd / 400;
      if (want === 'wald') sc += p.wald * 2; else if (want === 'berg') sc += (p.h > 0.32 && p.h < 0.62 ? 1.5 : 0) + p.h; else if (want === 'wasser') sc += Math.max(0, 1 - Math.abs(p.rsd) / 60); else sc += 1 - p.wald;
      if (sc > bs) { bs = sc; best = [x, y]; }
    }
    if (best) [tx, ty] = best;
  }
  const t = Math.max(0, Math.min(1, u.t ?? 1)), mx = (home.x + tx) / 2 + (ty - home.y) * 0.18 * (seed - 0.5) * 2, my = (home.y + ty) / 2 - (tx - home.x) * 0.18 * (seed - 0.5) * 2;
  const bez = (tt) => [lerp(lerp(home.x, mx, tt), lerp(mx, tx, tt), tt), lerp(lerp(home.y, my, tt), lerp(my, ty, tt), tt)];
  const [x, y] = bez(t), pfad = []; for (let k = 0; k <= 24; k++) pfad.push(bez((k / 24) * t));
  return { x, y, home, ziel: [tx, ty], t, pfad, unterwegs: true, gegend: gegend(x, y, orte) };
}
export function gegend(x, y, orte) {
  for (const w of WAELDER) if (inPoly(x, y, w.pts)) return 'im ' + w.name;
  for (const m of MOORE) if (inPoly(x, y, m.pts)) return 'im ' + m.name;
  for (const h of HEIDEN) if (inPoly(x, y, h.pts)) return 'auf der ' + h.name;
  const p = punkt(x, y);
  if (p.h > 0.36) { let g = null, bd = 1e9; for (const m of GEBIRGE) for (const [gx, gy] of m.pts) { const d = Math.hypot(gx - x, gy - y); if (d < bd) { bd = d; g = m; } } if (g && bd < 500) return 'in den Bergen des ' + g.name + (g.name.endsWith('e') ? 'n' : 's'); }
  if (p.wald > 0.4) return 'in einem Wald';
  const n = orte.slice().sort((a, b) => Math.hypot(a.x - x, a.y - y) - Math.hypot(b.x - x, b.y - y));
  if (n.length > 1) return Math.hypot(n[0].x - x, n[0].y - y) < ortRadius(n[0]) * 1.4 ? 'in ' + n[0].name : 'zwischen ' + n[0].name + ' und ' + n[1].name;
  return 'unterwegs';
}

/* ───────── Kleine Pixel-Figur ───────── */
function figur(c, x, y, t, farbe) {
  // läuft: Schritte im Wechsel, leichtes Wippen; steht: ruhig
  const geht = t > 0, schritt = geht ? Math.floor(t / 170) % 2 : 0, b = geht ? (schritt ? 0 : -1) : 0;
  px(c, x - 2, y + 4, 5, 1, 'rgba(0,0,0,.35)'); px(c, x - 1, y - 4 + b, 3, 3, '#f0c8a0'); px(c, x - 2, y - 1 + b, 5, 4, farbe || '#3f6a3a');
  if (geht) { px(c, x - 1 - schritt, y + 3, 1, 2, '#3a2a1e'); px(c, x + 1 + (1 - schritt), y + 3, 1, 2, '#3a2a1e'); } else { px(c, x - 1, y + 3, 1, 2, '#3a2a1e'); px(c, x + 1, y + 3, 1, 2, '#3a2a1e'); }
  px(c, x + 3, y - 3 + b, 1, 7, '#7a5a36');
}

// Im Boot: sitzt hinten im Kahn, das Segel bläht sich vor ihm, leichtes Schaukeln und Bugwelle
function imBoot(c, t, farbe) {
  const w = Math.round(Math.sin(t / 420) * 0.6);
  px(c, -8, 5, 17, 1, 'rgba(230,245,250,.55)'); px(c, 9, 4 + w, 2, 1, 'rgba(240,250,255,.8)');
  // Figur (nur Oberkörper über der Bordwand)
  px(c, -5, -4 + w, 3, 3, '#f0c8a0'); px(c, -6, -1 + w, 5, 3, farbe);
  // Mast und Segel
  px(c, 1, -10 + w, 1, 12, '#3a2a1a');
  for (let i = 0; i < 7; i++) px(c, 2, -9 + i + w, 1 + Math.round(i * 0.8), 1, i % 3 ? '#efe6d0' : '#dcd0b4');
  // Rumpf
  px(c, -8, 2 + w, 17, 1, '#8a6238'); px(c, -7, 3 + w, 15, 1, '#6a4a2a'); px(c, -6, 4 + w, 13, 1, '#4a3420');
}

// Ein Schiff unter Segeln: Rumpf mit heller Kante, geblähtes Segel in der Farbe des Besitzers, Kielwasser
function segler(c, x, y, s, dir, t, farbe) {
  const m = Math.max(0.9, Math.min(2.4, s * 1.5)), w = Math.sin(t / 520) * 0.7;
  c.save(); c.translate(Math.round(x), Math.round(y)); c.scale(m * dir, m);
  for (let i = 0; i < 4; i++) px(c, -11 - i * 4 - ((t / 160) % 4), 4 + (i % 2), 3, 1, `rgba(235,248,252,${0.5 - i * 0.11})`);
  px(c, -8, 5, 17, 1, 'rgba(18,48,70,.35)');
  c.translate(0, Math.round(w)); px(c, -8, 1, 16, 1, '#9a7044'); px(c, -7, 2, 15, 1, '#7a5230'); px(c, -6, 3, 13, 1, '#553a22'); px(c, -5, 4, 10, 1, '#3e2a1a'); px(c, 8, 0, 3, 1, '#9a7044'); px(c, -8, -1, 3, 2, '#7a5230');
  px(c, 0, -15, 1, 16, '#3a2a1a'); for (let i = 0; i < 10; i++) { const b = Math.round(Math.sin(((i + 1) / 11) * Math.PI) * 5); px(c, 1, -13 + i, 2 + b, 1, farbe); px(c, 2 + b, -13 + i, 1, 1, 'rgba(255,255,255,.45)'); px(c, -3 + Math.round(i * 0.1), -13 + i, 3, 1, farbe); }
  px(c, 1, -17, 4, 2, farbe); c.restore();
}

// Reiter auf seinem Pferd (für Spieler mit Pferdestall): Galopp mit wechselnden Beinen, Mähne und Schweif wehen
function reiter(c, x, y, t, farbe, fell = '#7a5234') {
  const geht = t > 0, ph = geht ? Math.floor(t / 110) % 4 : 0, hub = geht ? [0, -1, -1, 0][ph] : 0, dunkel = '#4a3220';
  px(c, x - 5, y + 4, 11, 1, 'rgba(0,0,0,.35)');
  // Beine (Galopp: vorne und hinten gegenläufig)
  const bein = (bx, vor) => { const o = geht ? (vor ? [1, 0, -1, 0] : [-1, 0, 1, 0])[ph] : 0; px(c, x + bx + o, y + 1 + hub, 1, 3 - hub, dunkel); };
  bein(-4, false); bein(-3, true); bein(2, true); bein(3, false);
  px(c, x - 5, y - 2 + hub, 9, 3, fell); px(c, x - 5, y - 2 + hub, 9, 1, '#9a6a44');     // Rumpf
  px(c, x + 4, y - 4 + hub, 2, 3, fell); px(c, x + 5, y - 5 + hub, 2, 2, fell);       // Hals und Kopf
  px(c, x + 6, y - 4 + hub, 1, 1, '#2a1a10');                                          // Nüstern
  px(c, x + 3, y - 5 + hub + (geht && ph % 2 ? 1 : 0), 2, 1, '#2a1a10');               // Mähne
  px(c, x - 6, y - 2 + hub + (geht ? (ph % 2) : 1), 1, 3, '#2a1a10');                  // Schweif
  // Reiter
  px(c, x - 2, y - 6 + hub, 4, 4, farbe || '#3f6a3a'); px(c, x - 1, y - 9 + hub, 3, 3, '#f0c8a0');
  px(c, x + 1, y - 3 + hub, 1, 2, '#3a2a1e');                                          // Bein im Steigbügel
  px(c, x + 2, y - 5 + hub, 3, 1, '#6b4a2e');                                          // Zügel
}

// Zelt eines Heerlagers (Spitze oben, Eingang vorn), Stoff in Lagerfarbe mit Streifen in Wappenfarbe
function zelt(c, x, y, m, farbe, winter) {
  const w = Math.round(7 * m), h = Math.round(6 * m);
  c.fillStyle = 'rgba(20,16,10,.35)'; c.fillRect(Math.round(x - w / 2 + 1), Math.round(y), w, Math.max(1, Math.round(m)));
  for (let i = 0; i < h; i++) { const ww = Math.max(1, Math.round(w * (i + 1) / h)); c.fillStyle = i < h * 0.35 ? farbe : i % 2 ? '#d6caa8' : '#c8bb98'; c.fillRect(Math.round(x - ww / 2), Math.round(y - h + i), ww, 1); }
  c.fillStyle = '#3a2a1a'; c.fillRect(Math.round(x - Math.max(1, m * 0.6)), Math.round(y - h * 0.5), Math.max(1, Math.round(m * 1.2)), Math.round(h * 0.5));
  if (winter) { c.fillStyle = '#eef3f8'; c.fillRect(Math.round(x - 1), Math.round(y - h), 2, 1); }
}
function banner(c, x, y, m, farbe, t = 0) {
  const hh = Math.round(9 * m), wv = Math.sin(t / 300) * 0.6 * m;
  c.fillStyle = '#4a3624'; c.fillRect(Math.round(x), Math.round(y - hh), Math.max(1, Math.round(m * 0.7)), hh);
  c.fillStyle = farbe; c.beginPath(); c.moveTo(x + m, y - hh); c.lineTo(x + 5 * m + wv, y - hh + 1.5 * m); c.lineTo(x + m, y - hh + 3.4 * m); c.fill();
}
// ───────── Truppen auf der Karte: 1 Truppe (bis 5), 2 Schar (bis 15), 3 Armee ─────────
const TRUPP_NAME = ['', 'Truppe', 'Schar', 'Armee'];
function vermummter(c, x, y, t) {
  const geht = t > 0, sch = geht ? Math.floor(t / 190) % 2 : 0, b = geht && !sch ? -1 : 0;
  px(c, x - 2, y + 4, 5, 1, 'rgba(0,0,0,.4)'); px(c, x - 1, y - 5 + b, 3, 1, '#2c2836'); px(c, x - 2, y - 4 + b, 5, 3, '#2c2836'); px(c, x, y - 3 + b, 2, 1, '#0c0a10'); px(c, x - 1, y - 5 + b, 1, 1, '#6a6284');
  px(c, x - 2, y - 1 + b, 5, 4, '#3e3854'); px(c, x - 2, y - 1 + b, 1, 4, '#6a6284'); px(c, x - 3, y + 2 + b, 6, 1, '#2c2836'); px(c, x - 1 + sch, y + 3, 1, 1, '#1a1620');
}
function speerreiter(c, x, y, t, farbe) {
  const s2 = t > 0 ? Math.floor(t / 130) % 2 : 0;
  px(c, x - 4, y + 4, 9, 1, 'rgba(0,0,0,.35)'); px(c, x - 4, y, 7, 3, '#6a4528'); px(c, x + 3, y - 3, 2, 4, '#6a4528'); px(c, x + 4, y - 3, 2, 2, '#7a5232'); px(c, x - 5, y, 1, 3, '#3a2616');
  px(c, x - 4 + s2, y + 3, 1, 2, '#4a2e1a'); px(c, x + 2 - s2, y + 3, 1, 2, '#4a2e1a'); px(c, x - 1, y - 7, 3, 3, '#f0c8a0'); px(c, x - 1, y - 8, 3, 1, '#9aa0a8'); px(c, x - 1, y - 4, 3, 4, farbe); px(c, x + 3, y - 10, 1, 8, '#7a5a36'); px(c, x + 3, y - 11, 1, 2, '#d8d8e0');
}
// Aufstellung je Größe: [nach hinten, zur Seite]
const REIHEN = [[], [[0, 0], [7, -3], [9, 4]], [[0, -3], [3, 4], [9, -4], [12, 3], [18, -3], [21, 4]], [[0, -4], [4, 4], [11, -4], [15, 4], [21, -5], [23, 1], [28, -3], [30, 5], [35, -5], [37, 1], [42, -2], [44, 5]]];
function truppe(c, x, y, s, gr, t, o) {
  const m = Math.max(0.9, Math.min(3, s * 1.45)), dir = o.dir || 1, reihen = REIHEN[gr], lang = reihen[reihen.length - 1][0];
  if (s < 0.3) { // weit herausgezoomt: ein, zwei oder drei Spitzen
    for (let i = 0; i < gr; i++) { const qx = x + (i - (gr - 1) / 2) * 5; c.fillStyle = 'rgba(20,14,8,.75)'; c.beginPath(); c.moveTo(qx, y - 6); c.lineTo(qx + 4, y + 3); c.lineTo(qx - 4, y + 3); c.fill(); c.fillStyle = o.vermummt ? '#4a4260' : o.farbe; c.beginPath(); c.moveTo(qx, y - 4); c.lineTo(qx + 2.6, y + 2); c.lineTo(qx - 2.6, y + 2); c.fill(); }
    return;
  }
  c.save(); c.translate(Math.round(x), Math.round(y)); c.scale(m * dir, m); c.translate(lang / 2, 0);
  if (o.schein) { c.fillStyle = o.schein; c.beginPath(); c.ellipse(-lang / 2, 1, lang / 2 + 8, 5 + gr * 2, 0, 0, 7); c.fill(); }
  const leute = reihen.map((q, i) => ({ q, i })).sort((a, b) => a.q[1] - b.q[1]);
  for (const { q, i } of leute) {
    const ph = t ? t + i * 97 : 0, fx = -q[0], fy = q[1];
    if (o.vermummt) vermummter(c, fx, fy, ph);
    else if (gr === 3 && q[0] === 0) speerreiter(c, fx + 2, fy, ph, o.rock);
    else { figur(c, fx, fy, ph, o.rock); px(c, fx - 1, fy - 5, 3, 1, '#9aa0a8'); if (i % 2) { px(c, fx - 3, fy - 1, 2, 4, o.farbe); px(c, fx - 3, fy + 1, 2, 1, '#e8dcc0'); } else { px(c, fx + 3, fy - 8, 1, 5, '#7a5a36'); px(c, fx + 3, fy - 9, 1, 2, '#d8d8e0'); } }
  }
  if (!o.vermummt) { banner(c, gr === 3 ? -9 : 5, gr === 3 ? -5 : 1, gr === 1 ? 1 : 1.35, o.farbe, t); if (gr === 3) banner(c, -39, -6, 1.35, o.farbe, t + 400); }
  c.restore();
}
function feuer(c, x, y, m, t) {
  const f = Math.sin(t / 90 + x) * 0.5 + 0.5;
  c.fillStyle = '#5a3a22'; c.fillRect(Math.round(x - 2 * m), Math.round(y), Math.round(4 * m), Math.max(1, Math.round(m)));
  c.fillStyle = '#e8601e'; c.fillRect(Math.round(x - m), Math.round(y - 2 * m - f * m), Math.round(2 * m), Math.round(2 * m + f * m));
  c.fillStyle = '#ffc040'; c.fillRect(Math.round(x - m * 0.4), Math.round(y - m - f * m), Math.max(1, Math.round(m * 0.8)), Math.round(m + f * m * 0.6));
}
function rauchsaeule(c, x, y, m, t, dunkel = false, n = 5) {
  for (let k = 0; k < n; k++) { const ph = (t / 1400 + k / n) % 1; c.fillStyle = dunkel ? `rgba(60,54,50,${0.5 * (1 - ph)})` : `rgba(190,186,178,${0.45 * (1 - ph)})`; c.beginPath(); c.arc(x + ph * 8 * m + Math.sin(k) * m, y - ph * 26 * m, (1.5 + ph * 4) * m, 0, 7); c.fill(); }
}
// Packesel mit Last je nach Gut, Blick nach rechts; ein Treiber geht nebenher
const LAST = { holz: ['#7a5232', '#9a6a3e'], stein: ['#8a8c90', '#a6a8ac'], waren: ['#9a3a30', '#c8a040'], nahrung: ['#c8b078', '#a88c58'] };
function esel(c, m, t, res, ich) {
  const sch = Math.floor(t / 200) % 2, L = LAST[res] || LAST.waren;
  px(c, -5 * m, 1 * m, 10 * m, m, 'rgba(0,0,0,.3)');
  px(c, -4 * m, -4 * m, 7 * m, 3 * m, '#7e7064'); px(c, 3 * m, -6 * m, 2 * m, 3 * m, '#7e7064'); px(c, 4 * m, -7 * m, m, m, '#5e5248'); px(c, 5 * m, -5 * m, m, m, '#3a302a');
  px(c, -4 * m + sch * m, -1 * m, m, 2 * m, '#4e443c'); px(c, -2 * m - sch * m, -1 * m, m, 2 * m, '#4e443c'); px(c, m + sch * m, -1 * m, m, 2 * m, '#4e443c'); px(c, 2 * m - sch * m, -1 * m, m, 2 * m, '#4e443c');
  px(c, -4 * m, -7 * m, 3 * m, 3 * m, L[0]); px(c, -1 * m, -7 * m, 3 * m, 3 * m, L[1]); px(c, -4 * m, -7 * m, 6 * m, m, 'rgba(255,255,255,.18)');
  if (ich) px(c, -m, -9 * m, 2 * m, m, '#ffd860');
}
/* ───────── Die Karte ───────── */
export class Weltkarte {
  constructor({ db, onClose, aktion, kontext }) {
    this.db = db; this.onClose = onClose; this.aktion = aktion; this.kontext = kontext; this.daten = null; this.bilder = new Map(); this.kacheln = new Map(); this.queue = []; this.busy = 0;
    this.zeige = { reiche: true, handel: false, spannung: true, ereignisse: true, spieler: true, wege: true, wetter: true };
    try { Object.assign(this.zeige, JSON.parse(localStorage.getItem('mh_karte_zeige') || '{}')); if (!localStorage.getItem('mh_karte_v2')) { this.zeige.reiche = true; localStorage.setItem('mh_karte_v2', '1'); } } catch { /* egal */ }
    this.cx = MITTE; this.cy = WELT.h / 2; this.s = 0.3; this.sel = null; this.offen = false; this.pointers = new Map();
    globalThis.__weltkarte = this;
  }
  baue() {
    if (this.el) return;
    const el = document.createElement('div'); el.className = 'wk ui'; el.hidden = true;
    el.innerHTML = `<canvas class="wk-cv"></canvas>
      <div class="wk-top"><div class="wk-titel"><b>${ESC(WELT.name)}</b><span class="small">Die Weltkarte – für alle gleich, und sie lebt</span></div>
        <div class="wk-chips"></div>
        <div class="wk-zoom"><button class="px-btn icon" data-z="in" title="Näher">+</button><button class="px-btn icon" data-z="out" title="Weiter weg">−</button><button class="px-btn icon" data-z="all" title="Ganze Karte">◎</button><button class="px-btn icon wk-close" title="Schließen">✕</button></div></div>
      <div class="wk-wo"><div class="wk-wo-txt" data-z="ich" title="Zu dir springen"></div><div class="wk-wo-knoepfe"><button class="px-btn" data-z="ich" title="Zu dir – die Karte folgt dir dann">⌖ Wo bin ich?</button><button class="px-btn" data-z="home" title="Zu deinem Dorf">⌂ Mein Dorf</button></div></div>
      <div class="wk-karte" hidden></div><div class="wk-chronik" hidden></div><div class="wk-laden small">Die Karte wird gezeichnet …</div><div class="wk-tip" hidden></div>`;
    document.body.append(el); this.el = el; this.cv = el.querySelector('.wk-cv'); this.c = this.cv.getContext('2d');
    el.querySelector('.wk-close').onclick = () => this.schliessen();
    el.querySelector('.wk-wo').onclick = (e) => { const z = e.target.closest('[data-z]')?.dataset.z; if (z === 'home') { this.folgen = false; this.zuMeinemDorf(); } else if (z === 'ich') this.michZentrieren(); };
    el.querySelector('.wk-zoom').onclick = (e) => { const z = e.target.closest('[data-z]')?.dataset.z; if (!z) return; if (z === 'in') this.zoomUm(1.6); else if (z === 'out') this.zoomUm(1 / 1.6); else if (z === 'home') { this.folgen = false; this.zuMeinemDorf(); } else if (z === 'ich') this.michZentrieren(); else { this.folgen = false; this.alles(); } };
    const chips = el.querySelector('.wk-chips');
    const mehr = document.createElement('button'); mehr.type = 'button'; mehr.className = 'px-btn icon wk-mehr'; mehr.textContent = '☰'; mehr.title = 'Was die Karte zeigt'; mehr.onclick = () => { el.classList.toggle('wk-offen'); }; el.querySelector('.wk-zoom').prepend(mehr);
    const CH = [['reiche', 'Reiche'], ['handel', 'Handel & Bündnisse'], ['spannung', 'Spannungen'], ['ereignisse', 'Ereignisse'], ['spieler', 'Spieler'], ['wege', 'Straßen'], ['wetter', 'Vorhersage']];
    for (const [k, n] of CH) { const b = document.createElement('button'); b.type = 'button'; b.className = 'wk-chip' + (this.zeige[k] ? ' on' : ''); b.textContent = n; b.onclick = () => { this.zeige[k] = !this.zeige[k]; b.classList.toggle('on', this.zeige[k]); try { localStorage.setItem('mh_karte_zeige', JSON.stringify(this.zeige)); } catch { /* egal */ } }; chips.append(b); }
    const ch = document.createElement('button'); ch.type = 'button'; ch.className = 'wk-chip'; ch.textContent = 'Weltgeschehen'; ch.onclick = () => { el.classList.remove('wk-offen'); const p = el.querySelector('.wk-chronik'); p.hidden = !p.hidden; ch.classList.toggle('on', !p.hidden); if (!p.hidden) this.chronik(); }; chips.append(ch);
    selbstAus(this.el.querySelector('.wk-tip'));
    // Bedienung: ziehen, Mausrad, zwei Finger, tippen
    const cv = this.cv;
    cv.addEventListener('wheel', (e) => { e.preventDefault(); this.zoomUm(Math.exp(-e.deltaY * 0.0016), e.offsetX, e.offsetY); }, { passive: false });
    // Rechtsklick bzw. langes Drücken auf einen Ort: Was könnte ich dort tun?
    const kontextAuf = (sx, sy, cx, cy) => { const h = this.treffer(sx, sy); if (h?.ort && this.kontext) { this.sel = h.ort.id; this.kontext(h.ort, cx, cy); return true; } return false; };
    cv.addEventListener('contextmenu', (e) => { e.preventDefault(); kontextAuf(e.offsetX, e.offsetY, e.clientX, e.clientY); });
    cv.addEventListener('pointerdown', (e) => {
      cv.setPointerCapture(e.pointerId); const p = { x: e.offsetX, y: e.offsetY, x0: e.offsetX, y0: e.offsetY, t0: performance.now() }; this.pointers.set(e.pointerId, p);
      if (e.pointerType === 'touch') p.lt = setTimeout(() => { if (this.pointers.size === 1 && Math.hypot(p.x - p.x0, p.y - p.y0) < 8 && kontextAuf(p.x0, p.y0, e.clientX, e.clientY)) p.lang = true; }, 550);
    });
    cv.addEventListener('pointermove', (e) => {
      const p = this.pointers.get(e.pointerId);
      if (!p) { this.hover(e.offsetX, e.offsetY); return; }
      if (this.pointers.size === 2) {
        const [a, b] = [...this.pointers.values()], d0 = Math.hypot(a.x - b.x, a.y - b.y); p.x = e.offsetX; p.y = e.offsetY;
        const [a2, b2] = [...this.pointers.values()], d1 = Math.hypot(a2.x - b2.x, a2.y - b2.y); if (d0 > 0) this.zoomUm(d1 / d0, (a2.x + b2.x) / 2, (a2.y + b2.y) / 2);
      } else { if (Math.hypot(e.offsetX - p.x0, e.offsetY - p.y0) > 6) this.folgen = false; this.cx -= (e.offsetX - p.x) / this.s; this.cy -= (e.offsetY - p.y) / this.s; p.x = e.offsetX; p.y = e.offsetY; this.klemmen(); }
    });
    const up = (e) => { const p = this.pointers.get(e.pointerId); this.pointers.delete(e.pointerId); if (p) clearTimeout(p.lt); if (p?.lang || e.button === 2) return; if (p && Math.hypot(e.offsetX - p.x0, e.offsetY - p.y0) < 6 && performance.now() - p.t0 < 500) this.tippen(e.offsetX, e.offsetY); };
    cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', (e) => { clearTimeout(this.pointers.get(e.pointerId)?.lt); this.pointers.delete(e.pointerId); });
    cv.addEventListener('dblclick', (e) => this.zoomUm(2, e.offsetX, e.offsetY));
    this.keys = (e) => { if (!this.offen) return; if (e.key === 'Escape') this.schliessen(); if (e.key === '+') this.zoomUm(1.4); if (e.key === '-') this.zoomUm(1 / 1.4); };
    window.addEventListener('keydown', this.keys);
    window.addEventListener('resize', () => this.offen && this.groesse());
  }
  groesse() { const d = Math.min(2, window.devicePixelRatio || 1); this.dpr = d; this.W = this.cv.clientWidth; this.H = this.cv.clientHeight; this.cv.width = Math.round(this.W * d); this.cv.height = Math.round(this.H * d); this.klemmen(); }
  minS() { return Math.min(this.W / WELT.b, this.H / WELT.h) * 0.92; }
  klemmen() { this.s = Math.max(this.minS(), Math.min(3.6, this.s)); const hw = this.W / 2 / this.s, hh = this.H / 2 / this.s; this.cx = Math.max(Math.min(WELT.x0 + hw - 150, MITTE), Math.min(Math.max(WELT.w - hw + 150, MITTE), this.cx)); this.cy = Math.max(Math.min(hh - 150, WELT.h / 2), Math.min(Math.max(WELT.h - hh + 150, WELT.h / 2), this.cy)); }
  zoomUm(f, sx = this.W / 2, sy = this.H / 2) { const wx = this.cx + (sx - this.W / 2) / this.s, wy = this.cy + (sy - this.H / 2) / this.s; this.s *= f; this.klemmen(); this.cx = wx - (sx - this.W / 2) / this.s; this.cy = wy - (sy - this.H / 2) / this.s; this.klemmen(); }
  flieg(x, y, s) { const d = Math.hypot(x - this.cx, y - this.cy) * Math.min(this.s, s ?? this.s); this.ziel = { x, y, s: s ?? this.s, t0: performance.now(), x0: this.cx, y0: this.cy, s0: this.s, dauer: Math.max(700, Math.min(1600, 500 + d * 0.6)) }; return this.ziel.dauer; }
  alles() { this.flieg(MITTE, WELT.h / 2, this.minS()); }
  michZentrieren() {
    const me = this.daten?.spieler.find((x) => x.ich), pos = me && spielerPos(me, this.daten.orte, Date.now() + (this.zeit || 0)); if (!pos) return;
    this.folgen = false; const ms = this.flieg(pos.x, pos.y, Math.max(this.s, 1.6)); setTimeout(() => { if (!this.pointers.size) this.folgen = true; }, ms + 20);
  }
  meinOrt() { return this.daten?.orte.find((o) => o.spieler?.ich); }
  zuMeinemDorf() { const p = this.daten?.spieler.find((x) => x.ich); const o = this.meinOrt() || (p && this.byId?.get(p.ort)); if (o) { this.folgen = false; this.flieg(o.x, o.y, Math.max(this.s, 1.4)); } }
  sx(x) { return (x - this.cx) * this.s + this.W / 2; } sy(y) { return (y - this.cy) * this.s + this.H / 2; }

  async oeffnen() {
    wetterLaden(this.db);
    this.baue(); this.el.hidden = false; this.offen = true; this.groesse();
    const erst = !this.daten; if (erst) { this.s = this.minS(); this.cx = MITTE; this.cy = WELT.h / 2; }
    await this.laden();
    // Auf dem Handy wäre die ganze Welt nur ein schmaler Streifen: dort beginnt die Karte rund um das eigene Dorf
    if (erst && this.W < 700) { const o = this.meinOrt(); if (o) { this.s = Math.max(this.minS(), this.W / 2300); this.cx = o.x; this.cy = o.y; this.klemmen(); } }
    if (!this.base) this.grundbild();
    clearInterval(this.timer); this.timer = setInterval(() => this.laden(), 30000);
    cancelAnimationFrame(this.raf); const loop = (t) => { if (!this.offen) return; this.raf = requestAnimationFrame(loop); try { this.zeichne(t); } catch (e) { if (!this.fehlerGemeldet) { this.fehlerGemeldet = true; console.warn('Weltkarte:', e); } } }; this.raf = requestAnimationFrame(loop);
  }
  schliessen() { this.offen = false; clearInterval(this.timer); cancelAnimationFrame(this.raf); if (this.el) this.el.hidden = true; this.onClose?.(); }
  async laden() {
    const { data, error } = await this.db.rpc('welt_karte');
    if (error || !data) { this.el.querySelector('.wk-laden').textContent = 'Die Karte konnte nicht geladen werden.'; return; }
    const alt = this.daten; this.daten = data; this.zeit = Date.parse(data.jetzt) - Date.now();
    const jz = jzTest() || jahreszeit(new Date(Date.parse(data.jetzt) || Date.now()));
    if (this.jz && this.jz !== jz) { this.kacheln.clear(); this.queue = []; this.base = null; }
    this.jz = jz;
    this.db.rpc('welt_unterwegs').then(({ data: u }) => { if (u) this.unterwegs = u; });
    this.byId = new Map(data.orte.map((o) => [o.id, o]));
    for (const o of data.orte) { const k = [o.haeuser, o.mauer, o.tuerme, o.art, (o.spezial || []).join(), jz, JSON.stringify(o.spieler?.ausbau || ''), o.spieler?.bewohner || ''].join('|'); if (this.bilder.get(o.id)?.k !== k) this.bilder.set(o.id, { k, ...ortBildJz(o, data.reiche, jz) }); }
    this.posCache = new Map(data.spieler.map((p) => [p.name, spielerPos(p, data.orte)]));
    const rk = data.orte.map((o) => o.reich).join() + Object.keys(data.reiche || {}).join();
    if (!alt) { this.reicheBild(); this.berechneWege(); } else if (rk !== this.reichKey) this.reicheBild();
    this.reichKey = rk;
    streckeMelden(this.db, data).catch(() => {});
    if (this.sel) { const o = this.byId.get(this.sel); if (o) this.karte(o); }
    if (!this.el.querySelector('.wk-chronik').hidden) this.chronik();
  }
  ortListe() { return this.daten.orte.map((o) => ({ x: o.x, y: o.y, r: ortRadius(o) })); }
  async grundbild() {
    const W = Math.ceil(WELT.b / 4), H = Math.ceil(WELT.h / 4), jz = this.jz, buf = await raster(WELT.x0, 0, W, H, 4, this.ortListe(), jz); if (jz !== this.jz) return;
    this.base = toCanvas(buf, W, H); this.el.querySelector('.wk-laden').hidden = true;
  }
  kachel(tx, ty) {
    const k = tx + ',' + ty; let e = this.kacheln.get(k); if (e) { e.t = performance.now(); return e.cv; }
    if (!this.queue.includes(k)) this.queue.push(k);
    this.pump(); return null;
  }
  pump() {
    while (this.busy < 2 && this.queue.length) {
      const k = this.queue.pop(), [tx, ty] = k.split(',').map(Number); this.busy++;
      const jz = this.jz;
      raster(tx * 256, ty * 256, 256, 256, 1, this.ortListe(), jz).then((buf) => {
        this.busy--; if (jz === this.jz) this.kacheln.set(k, { cv: toCanvas(buf, 256, 256), t: performance.now() });
        if (this.kacheln.size > 140) { const old = [...this.kacheln.entries()].sort((a, b) => a[1].t - b[1].t).slice(0, 30); for (const [kk] of old) this.kacheln.delete(kk); }
        this.pump();
      });
    }
  }
  // Reichsgebiete wie auf einer echten Karte: Jeder Ort breitet seinen Einfluss über das Gelände aus
  // (Dijkstra auf einem Raster). Gebirge kosten viel, Flüsse sind schwer zu überqueren, Seen und Meer gar nicht –
  // so folgen die Grenzen Kämmen und Flüssen. Freie Orte behaupten ihr Umland ohne Farbe.
  // Ein wenig Rauschen macht die Linien unregelmäßig, ein Weichzeichner nimmt die Rasterstufen.
  reicheBild() {
    const S = 10, OX = WELT.x0, W = Math.ceil(WELT.b / S) + 1, H = Math.ceil(WELT.h / S) + 1, R = this.daten.reiche;
    const keys = Object.keys(R).filter((k) => k !== 'frei'), K = keys.length, idx = new Map(keys.map((k, i) => [k, i]));
    const GEW = { grossstadt: 3, stadt: 2.3, burg: 1.9, dorf: 1, kloster: 0.75, sonder: 0.45 };
    // Gelände-Kosten je Zelle
    const kost = new Float32Array(W * H);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const wx = Math.min(WELT.w - 1, x * S + OX), wy = Math.min(WELT.h - 1, y * S), p = punkt(wx, wy), i = y * W + x;
      if (p.wasser === 1 || p.wasser === 3) { kost[i] = Infinity; continue; }
      const rau = 0.85 + 0.2 * hash2(Math.floor(wx / 50), Math.floor(wy / 50)) + 0.1 * hash2(Math.floor(wx / 20) + 91, Math.floor(wy / 20) + 17);
      let c = rau * (1 + Math.max(0, p.h - 0.45) * 4);   // je höher, desto mühsamer
      if (p.wasser === 2) c += 9;                         // Flüsse trennen
      else if (p.wasser === 4 || p.moor > 0.4) c += 1.2;   // Moore bremsen
      kost[i] = c;
    }
    // Mehrquellen-Dijkstra: Start mit negativer Reichweite; wo die Kosten < 0 bleiben, reicht der Einfluss hin
    const best = new Float32Array(W * H).fill(Infinity), own = new Int16Array(W * H).fill(-1), heap = [];
    const push = (f, i) => { heap.push([f, i]); let k = heap.length - 1; while (k) { const q = (k - 1) >> 1; if (heap[q][0] <= heap[k][0]) break; [heap[q], heap[k]] = [heap[k], heap[q]]; k = q; } };
    const pop = () => { const t = heap[0], l = heap.pop(); if (heap.length) { heap[0] = l; let k = 0; for (;;) { const a = 2 * k + 1, b = a + 1; let m = k; if (a < heap.length && heap[a][0] < heap[m][0]) m = a; if (b < heap.length && heap[b][0] < heap[m][0]) m = b; if (m === k) break; [heap[m], heap[k]] = [heap[k], heap[m]]; k = m; } } return t; };
    for (const o of this.daten.orte) {
      const w = GEW[o.art] || 0.8, r = o.reich && idx.has(o.reich) ? idx.get(o.reich) : -2;   // −2 = frei
      if (r === -2 && o.art === 'sonder') continue;   // freie Questorte sind kein eigenes Land
      const i = Math.round(o.y / S) * W + Math.round((o.x - OX) / S), start = -(26 + w * 24);   // Reichweite in Zellen (flaches Land)
      if (i < 0 || i >= W * H || start >= best[i]) continue; best[i] = start; own[i] = r; push(start, i);
    }
    const NB = [[1, 0, 1], [-1, 0, 1], [0, 1, 1], [0, -1, 1], [1, 1, 1.414], [1, -1, 1.414], [-1, 1, 1.414], [-1, -1, 1.414]];
    while (heap.length) {
      const [f, i] = pop(); if (f > best[i] || f >= 0) continue; const x = i % W, y = (i / W) | 0;
      for (const [dx, dy, l] of NB) {
        const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue; const j = ny * W + nx;
        const c = kost[j]; if (c === Infinity) continue; const nf = f + l * c;
        if (nf < best[j] && nf < 0) { best[j] = nf; own[j] = own[i]; push(nf, j); }
      }
    }
    for (let i = 0; i < W * H; i++) if (own[i] < 0) own[i] = -1;
    const nass = new Uint8Array(W * H); for (let i = 0; i < W * H; i++) if (kost[i] === Infinity) nass[i] = 1;
    const freiSitz = new Set(); for (const o of this.daten.orte) if (!(o.reich && idx.has(o.reich)) && o.art !== 'sonder') freiSitz.add(Math.round(o.y / S) * W + Math.round((o.x - OX) / S));
    // Zusammenhängende Flächen gleicher Art (Land nach Besitzer, Wasser für sich) mit ihren Nachbarn
    const flaeche = (s0, gleich) => { const comp = [s0], seen = new Set([s0]), nbr = new Map(); let rand = false;
      for (let h = 0; h < comp.length; h++) { const i = comp[h], x = i % W, y = (i / W) | 0;
        for (const [dx, dy] of NB.slice(0, 4)) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= W || ny >= H) { rand = true; continue; } const j = ny * W + nx;
          if (gleich(j)) { if (!seen.has(j)) { seen.add(j); comp.push(j); } } else if (!nass[j] || nass[i]) nbr.set(own[j], (nbr.get(own[j]) || 0) + 1); } }
      return { comp, nbr, rand }; };
    const mehrheit = (nbr, ohne) => { let k2 = ohne, n2 = -1; for (const [k, v] of nbr) if (k !== ohne && v > n2) { n2 = v; k2 = k; } return k2; };
    { const fertig = new Uint8Array(W * H);
      for (let s0 = 0; s0 < W * H; s0++) {
        if (fertig[s0] || nass[s0]) continue; const r = own[s0];
        const { comp, nbr, rand } = flaeche(s0, (j) => !nass[j] && own[j] === r); for (const i of comp) fertig[i] = 1;
        // Splitter eines Reichs (unter 25 Zellen) gehen an die Umgebung
        if (r >= 0 && comp.length < 25) { const k2 = mehrheit(nbr, r); for (const i of comp) own[i] = k2; }
        // Neutrale Lücken ohne eigenen freien Ort, ganz von Reichen umschlossen, gehören dem Reich drumherum
        else if (r < 0 && !rand && comp.length < 600 && !comp.some((i) => freiSitz.has(i)) && !nbr.has(-1) && !nbr.has(-2)) { const k2 = mehrheit(nbr, -1); if (k2 >= 0) for (const i of comp) own[i] = k2; }
      } }
    for (let i = 0; i < W * H; i++) if (own[i] < 0 && !nass[i]) own[i] = -1;
    // Wasser: Seen gehören dem Reich, das den größten Teil des Ufers hält (sonst niemandem);
    // das Meer dem jeweils nächsten Küstenreich – so laufen keine Grenzlinien um Seen und an Küsten entlang
    { const fertig = new Uint8Array(W * H), meer = [];
      for (let s0 = 0; s0 < W * H; s0++) {
        if (fertig[s0] || !nass[s0]) continue; const { comp, nbr, rand } = flaeche(s0, (j) => nass[j] === 1); for (const i of comp) fertig[i] = 1;
        if (rand || comp.length > 3000) { meer.push(...comp); continue; }
        let k2 = -1, n2 = -1; for (const [k, v] of nbr) if (v > n2) { n2 = v; k2 = k; } for (const i of comp) own[i] = k2 >= 0 ? k2 : -1;
      }
      const ist = new Uint8Array(W * H); for (const i of meer) { ist[i] = 1; own[i] = -1; }
      const qq = []; for (let i = 0; i < W * H; i++) if (!nass[i] && own[i] >= 0) qq.push(i);
      for (let h = 0; h < qq.length; h++) { const i = qq[h], x = i % W, y = (i / W) | 0; for (const [dx, dy] of NB.slice(0, 4)) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue; const j = ny * W + nx; if (ist[j] && own[j] < 0) { own[j] = own[i]; qq.push(j); } } } }
    // Abstand zur Grenze (für den Randschimmer)
    const dist = new Uint8Array(W * H).fill(255), q = [];
    for (let i = 0; i < W * H; i++) { if (own[i] < 0) continue; const x = i % W, y = (i / W) | 0; if (NB.slice(0, 4).some(([dx, dy]) => { const nx = x + dx, ny = y + dy; return nx < 0 || ny < 0 || nx >= W || ny >= H || own[ny * W + nx] !== own[i]; })) { dist[i] = 0; q.push(i); } }
    for (let h = 0; h < q.length; h++) { const i = q[h], x = i % W, y = (i / W) | 0, d = dist[i]; if (d >= 8) continue; for (const [dx, dy] of NB.slice(0, 4)) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue; const j = ny * W + nx; if (own[j] === own[i] && dist[j] > d + 1) { dist[j] = d + 1; q.push(j); } } }
    const img = new ImageData(W, H), rgb = keys.map((k) => { const c = R[k].farbe || '#999999'; return [parseInt(c.slice(1, 3), 16), parseInt(c.slice(3, 5), 16), parseInt(c.slice(5, 7), 16)]; }), sum = {};
    for (let i = 0; i < W * H; i++) {
      const k = own[i]; if (k < 0 || nass[i]) continue; const d = Math.min(8, dist[i]);
      img.data.set([...rgb[k], Math.round(30 + Math.max(0, 6 - d) * 14)], i * 4);
      const sm = (sum[keys[k]] ||= [0, 0, 0]); sm[0] += (i % W) * S + OX; sm[1] += ((i / W) | 0) * S; sm[2]++;
    }
    this.reicheCv = document.createElement('canvas'); this.reicheCv.width = W; this.reicheCv.height = H; this.reicheCv.getContext('2d').putImageData(img, 0, 0);
    this.reicheS = S;
    // Grenzlinien: Zugehörigkeit je Reich weichzeichnen, dann Höhenlinie bei 0,5 (Marching Squares)
    const blur = (f) => { const g = new Float32Array(W * H); for (let pass = 0; pass < 2; pass++) { const src = pass ? g.slice() : f; for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { let s2 = 0, n = 0; for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue; s2 += src[ny * W + nx]; n++; } g[y * W + x] = s2 / n; } } return g; };
    this.grenzen = [];
    for (let r = 0; r < K; r++) {
      if (!own.some((o) => o === r)) continue;
      const ind = new Float32Array(W * H); for (let i = 0; i < W * H; i++) ind[i] = own[i] === r ? 1 : 0;
      const raw = blur(ind), f = new Float32Array(W * H); for (let i = 0; i < W * H; i++) f[i] = raw[i] - 0.56;
      const path = new Path2D(), lerpP = (a, b) => a / (a - b);
      for (let y = 0; y < H - 1; y++) for (let x = 0; x < W - 1; x++) {
        const a = f[y * W + x], b = f[y * W + x + 1], c2 = f[(y + 1) * W + x + 1], d = f[(y + 1) * W + x];
        const code = (a > 0 ? 8 : 0) | (b > 0 ? 4 : 0) | (c2 > 0 ? 2 : 0) | (d > 0 ? 1 : 0); if (code === 0 || code === 15) continue;
        if (nass[y * W + x] + nass[y * W + x + 1] + nass[(y + 1) * W + x] + nass[(y + 1) * W + x + 1] >= 3) continue;
        const X = x * S, Y = y * S;
        const pt = { t: [X + lerpP(a, b) * S, Y], r: [X + S, Y + lerpP(b, c2) * S], b: [X + lerpP(d, c2) * S, Y + S], l: [X, Y + lerpP(a, d) * S] };
        const seg = (p1, p2) => { path.moveTo(...pt[p1]); path.lineTo(...pt[p2]); };
        switch (code) {
          case 1: case 14: seg('l', 'b'); break; case 2: case 13: seg('b', 'r'); break; case 3: case 12: seg('l', 'r'); break; case 4: case 11: seg('t', 'r'); break;
          case 6: case 9: seg('t', 'b'); break; case 7: case 8: seg('l', 't'); break; case 5: seg('l', 't'); seg('b', 'r'); break; case 10: seg('t', 'r'); seg('l', 'b'); break;
        }
      }
      this.grenzen.push({ farbe: R[keys[r]].farbe || '#999', path });
    }
    this.reichMitte = Object.entries(sum).filter(([, v]) => v[2] > 120).map(([k, v]) => ({ k, x: v[0] / v[2], y: v[1] / v[2], n: v[2] }));
  }
  // Weit weg: Länder eingefärbt (mit Namen); je näher man heranzoomt, desto mehr verblasst die Fläche –
  // übrig bleibt eine feine, ruhige Grenzlinie in der Farbe des Reichs
  zeichneReiche(c, s, X0, Y0, WW, HH) {
    const nah = Math.max(0, Math.min(1, (s - 0.42) / 0.45));   // 0 = weit weg, 1 = nah
    const flaeche = 1 - 0.88 * nah;
    if (flaeche > 0.02) { c.save(); c.globalAlpha = flaeche; c.imageSmoothingEnabled = true; c.drawImage(this.reicheCv, X0 - this.reicheS / 2 * s, Y0 - this.reicheS / 2 * s, this.reicheCv.width * this.reicheS * s, this.reicheCv.height * this.reicheS * s); c.restore(); c.imageSmoothingEnabled = false; }
    c.save(); c.translate(X0, Y0); c.scale(s, s); c.lineCap = 'round'; c.lineJoin = 'round'; c.setLineDash([]);
    for (const g of this.grenzen) { c.strokeStyle = 'rgba(30,20,12,.28)'; c.lineWidth = 3 / s; c.stroke(g.path); }
    c.globalAlpha = 0.85; for (const g of this.grenzen) { c.strokeStyle = g.farbe; c.lineWidth = 1.6 / s; c.stroke(g.path); }
    c.restore();
  }
  async berechneWege() {
    const w = await wegeBerechnen(this.daten); if (!w) return;
    // Weicht die echte Länge eines Wegs vom Stand am Server ab (neuer Pfad, gepflastert …), bekommt der Server sie mit
    const gleich = (p, q) => JSON.stringify((p || []).map((h) => h.ort).sort()) === JSON.stringify((q || []).map((h) => h.ort).sort());
    const neu = w.filter((x) => x.typ !== 'trampel' && x.umweg && (x.umwegServer == null || Math.abs(x.umweg - x.umwegServer) > 0.02 || !gleich(x.halte, x.halteServer))).map((x) => ({ a: x.a, b: x.b, typ: x.typ, umweg: x.umweg, halte: x.halte }));
    if (neu.length && this.db) this.db.rpc('wege_umweg_melden', { p: neu }).then(() => {}, () => {});
    this.wege = w; this.wegIndex = new Map(); for (const x of w) { this.wegIndex.set(x.a + '>' + x.b, x.pts); this.wegIndex.set(x.b + '>' + x.a, x.pts.slice().reverse()); }
  }

  /* ───────── Zeichnen ───────── */
  zeichne(t) {
    const c = this.c, d = this.dpr; c.setTransform(d, 0, 0, d, 0, 0); c.imageSmoothingEnabled = false;
    if (this.ziel) { const k = Math.min(1, (t - this.ziel.t0) / (this.ziel.dauer || 700)), e = k < 0.5 ? 2 * k * k : 1 - Math.pow(-2 * k + 2, 2) / 2; this.cx = lerp(this.ziel.x0, this.ziel.x, e); this.cy = lerp(this.ziel.y0, this.ziel.y, e); this.s = Math.exp(lerp(Math.log(this.ziel.s0), Math.log(this.ziel.s), e)); this.klemmen(); if (k >= 1) this.ziel = null; }
    // Live-Positionen aller Spieler (jeden Frame aus der Uhrzeit)
    const jetzt = Date.now() + (this.zeit || 0);
    this.posCache = new Map((this.daten?.spieler || []).map((p) => [p.name, spielerPos(p, this.daten.orte, jetzt)]));
    if (this.folgen && !this.ziel && this.daten) { const me = this.daten.spieler.find((p) => (this.folgen === 'name' ? p.name === this.folgeName : p.ich)), mp = me && this.posCache.get(me.name); if (mp) { this.cx = mp.x; this.cy = mp.y; this.klemmen(); } }
    // Ist jemand angekommen? Dann frische Daten holen (höchstens alle 8 s)
    if ([...this.posCache.values()].some((q) => q && q.bis && q.bis < jetzt - 1500) && (!this.nachLaden || performance.now() - this.nachLaden > 8000)) { this.nachLaden = performance.now(); this.laden(); }
    const s = this.s, W = this.W, H = this.H;
    // Pergament rundherum
    c.fillStyle = '#d9c79c'; c.fillRect(0, 0, W, H);
    const X0 = this.sx(WELT.x0), Y0 = this.sy(0), WW = WELT.b * s, HH = WELT.h * s;
    c.fillStyle = 'rgba(120,90,50,.18)'; for (let i = 0; i < 6; i++) c.fillRect(X0 - 18 + i * 3, Y0 - 18 + i * 3, WW + 36 - i * 6, HH + 36 - i * 6);
    if (this.base) c.drawImage(this.base, X0, Y0, WW, HH); else { c.fillStyle = '#5f8b3b'; c.fillRect(X0, Y0, WW, HH); }
    // Detail-Kacheln beim Hineinzoomen
    if (s >= 0.55 && this.base) {
      const x0 = Math.max(Math.floor(WELT.x0 / 256), Math.floor((this.cx - W / 2 / s) / 256)), x1 = Math.min(Math.ceil(WELT.w / 256) - 1, Math.floor((this.cx + W / 2 / s) / 256));
      const y0 = Math.max(0, Math.floor((this.cy - H / 2 / s) / 256)), y1 = Math.min(Math.ceil(WELT.h / 256) - 1, Math.floor((this.cy + H / 2 / s) / 256));
      const a = Math.min(1, (s - 0.55) / 0.25); c.globalAlpha = a;
      for (let ty = y0; ty <= y1; ty++) for (let tx = x0; tx <= x1; tx++) { const cv = this.kachel(tx, ty); if (cv) c.drawImage(cv, Math.floor(this.sx(tx * 256)), Math.floor(this.sy(ty * 256)), Math.ceil(256 * s) + 1, Math.ceil(256 * s) + 1); }
      c.globalAlpha = 1;
    }
    c.strokeStyle = '#4a3420'; c.lineWidth = 3; c.strokeRect(X0 - 1.5, Y0 - 1.5, WW + 3, HH + 3); c.strokeStyle = 'rgba(74,52,32,.5)'; c.lineWidth = 1; c.strokeRect(X0 - 7.5, Y0 - 7.5, WW + 15, HH + 15);
    if (!this.daten) return;
    const now = Date.now() + (this.zeit || 0);
    if (this.zeige.reiche && this.reicheCv) this.zeichneReiche(c, s, X0, Y0, WW, HH);
    if (this.zeige.wege && this.wege) this.zeichneWege(c, s);
    this.zeichneBeziehungen(c, s, t);
    this.zeichneOrte(c, s, t, now);
    this.szNr = new Map(); this.szTreffer = [];
    if (!this.leben) { this.leben = new Leben(this); this.x0 = WELT.x0; this.b = WELT.b; this.hh = WELT.h; } this.leben.zeichne(c, s, t, now, sturmAufSee());
    this.zeichneGeschichten(c, s, t);
    if (this.zeige.ereignisse) this.zeichneEreignisse(c, s, t, now);
    this.uwTreffer = this.szTreffer;
    if (this.zeige.spieler || this.zeige.ereignisse) this.zeichneUnterwegs(c, s, t, jetzt);
    if (this.zeige.ereignisse || this.zeige.handel) this.zeichneZuege(c, s, t, jetzt);
    if (this.zeige.spieler) this.zeichneSpieler(c, s, t);
    this.zeichneWetter(c, s, t);
    this.zeichneNamen(c, s);
    this.zeichneRose(c);
    this.ichPfeil = null; this.zeichneIch(c, t, jetzt);
  }
  // Wo bin ich? Statuszeile unten und ein Pfeil am Rand, wenn man außerhalb des Bildes ist
  zeichneIch(c, t, jetzt) {
    const me = this.daten.spieler.find((p) => p.ich), pos = me && this.posCache.get(me.name); if (!pos) return;
    const txt = this.el.querySelector('.wk-wo-txt');
    const neu = pos.daheim ? `<b>Du</b> bist zu Hause in ${ESC(pos.home.name)}.`
      : `<b>Du</b> bist ${pos.live ? 'unterwegs ' : ''}${ESC(pos.gegend)}${me.unterwegs?.titel ? ` – <i>${ESC(me.unterwegs.titel)}</i>` : ''}${pos.live ? ` · noch ${Math.max(1, Math.round((pos.bis - jetzt) / 60000))} Min.` : ''}`;
    if (txt.dataset.h !== neu) { txt.innerHTML = '📍 ' + neu; txt.dataset.h = neu; }
    const x = this.sx(pos.x), y = this.sy(pos.y), m = 34;
    if (x > -10 && x < this.W + 10 && y > -10 && y < this.H + 10) return;
    const cx = this.W / 2, cy = this.H / 2, a = Math.atan2(y - cy, x - cx), fx = Math.cos(a), fy = Math.sin(a);
    const f = Math.min(fx ? (this.W / 2 - m) / Math.abs(fx) : 1e9, fy ? (this.H / 2 - m - 40) / Math.abs(fy) : 1e9), ax = cx + fx * f, ay = cy + fy * f;
    const p = 0.75 + 0.25 * Math.sin(t / 260);
    c.save(); c.translate(ax, ay); c.rotate(a);
    c.fillStyle = 'rgba(28,20,12,.8)'; c.beginPath(); c.arc(0, 0, 15, 0, 7); c.fill();
    c.strokeStyle = `rgba(255,214,90,${p})`; c.lineWidth = 2; c.stroke();
    c.fillStyle = '#ffd65a'; c.beginPath(); c.moveTo(11, 0); c.lineTo(1, -7); c.lineTo(1, 7); c.fill();
    c.restore();
    this.schild(c, 'Du', ax - fx * 26, ay - fy * 26 + 1, 11, '#ffe9a8');
    this.ichPfeil = { x: ax, y: ay };
  }
  zeichneWege(c, s) {
    c.lineCap = 'round'; c.lineJoin = 'round';
    const pfad = (w) => { c.beginPath(); for (const t of w.teile || [w.pts]) t.forEach(([x, y], i) => i ? c.lineTo(this.sx(x), this.sy(y)) : c.moveTo(this.sx(x), this.sy(y))); };
    // zuerst Pfade, dann Landwege, oben die Reichsstraßen
    for (const typ of ['trampel', 'pfad', 'land', 'haupt', 'stein']) for (const w of this.wege) {
      if ((w.typ || 'land') !== typ) continue; if (typ === 'faehre' && w.friert && this.daten?.jz === 'winter') continue; pfad(w);
      if (typ === 'trampel') { c.setLineDash([]); c.strokeStyle = 'rgba(105,80,50,.2)'; c.lineWidth = Math.max(0.6, 1.1 * s); c.stroke(); continue; }
      if (typ === 'faehre') {
        c.strokeStyle = 'rgba(240,248,252,.75)'; c.lineWidth = Math.max(3.4, 5 * s); c.setLineDash([]); c.stroke();
        c.strokeStyle = 'rgba(18,48,88,.95)'; c.lineWidth = Math.max(1.6, 2.4 * s); c.setLineDash([Math.max(5, 9 * s), Math.max(4, 6 * s)]); c.stroke(); c.setLineDash([]);
        { const [bx, by] = w.pts[w.pts.length >> 1]; this.boot(c, this.sx(bx), this.sy(by), Math.max(1.1, s * 1.7)); }
        continue;
      }
      if (typ === 'stein') {
        c.setLineDash([]); c.strokeStyle = 'rgba(35,30,25,.8)'; c.lineWidth = Math.max(3.6, 7.4 * s); c.stroke();
        c.strokeStyle = 'rgba(190,182,164,1)'; c.lineWidth = Math.max(2.2, 4.6 * s); c.stroke();
        if (s > 0.5) { c.strokeStyle = 'rgba(120,112,100,.7)'; c.lineWidth = Math.max(0.6, 1.1 * s); c.setLineDash([2 * s, 3 * s]); c.stroke(); c.setLineDash([]); }
        if (s > 0.6) for (const [bx, by, a] of w.bruecken) { c.save(); c.translate(this.sx(bx), this.sy(by)); c.rotate(a); c.fillStyle = '#7a7468'; c.fillRect(-10 * s, -4.2 * s, 20 * s, 8.4 * s); c.fillStyle = '#c0b8a6'; c.fillRect(-10 * s, -2.8 * s, 20 * s, 5.6 * s); c.restore(); }
        continue;
      }
      if (typ === 'pfad') { c.setLineDash([]); c.strokeStyle = 'rgba(95,70,40,.32)'; c.lineWidth = Math.max(0.7, 1.4 * s); c.stroke(); continue; }
      if (typ === 'haupt') {
        c.setLineDash([]); c.strokeStyle = 'rgba(40,26,12,.8)'; c.lineWidth = Math.max(3.4, 7 * s); c.stroke();
        c.strokeStyle = 'rgba(176,140,92,1)'; c.lineWidth = Math.max(2, 4.2 * s); c.stroke();
        if (s > 0.5) { c.strokeStyle = 'rgba(150,125,90,.55)'; c.lineWidth = Math.max(0.6, 1 * s); c.setLineDash([6 * s, 7 * s]); c.stroke(); c.setLineDash([]); }
      } else {
        c.strokeStyle = 'rgba(60,42,22,.5)'; c.lineWidth = Math.max(2, 3.6 * s); c.setLineDash([]); c.stroke();
        c.strokeStyle = 'rgba(178,144,98,.95)'; c.lineWidth = Math.max(1.1, 2 * s); c.stroke();
      }
      if (s > 0.6) for (const [bx, by, a] of w.bruecken) { const g = typ === 'haupt' ? 1.4 : 1; c.save(); c.translate(this.sx(bx), this.sy(by)); c.rotate(a); c.fillStyle = typ === 'haupt' ? '#8a8478' : '#7a5a36'; c.fillRect(-7 * s * g, -3 * s * g, 14 * s * g, 6 * s * g); c.fillStyle = typ === 'haupt' ? '#b8b0a0' : '#a07a4a'; c.fillRect(-7 * s * g, -2 * s * g, 14 * s * g, 4 * s * g); c.restore(); }
    }
    // Anleger: hier steigt man ins Boot (nur ohne Eis)
    if (s > 0.55 && this.wege.anleger?.length) for (const [ax, ay] of this.wege.anleger) this.boot(c, this.sx(ax), this.sy(ay), Math.max(0.8, s * 1.1));
    c.setLineDash([]);
  }
  boot(c, x, y, k) {
    c.save(); c.translate(x, y); c.scale(k, k);
    c.fillStyle = 'rgba(20,30,40,.35)'; c.beginPath(); c.ellipse(0, 3, 8, 2, 0, 0, 7); c.fill();
    c.fillStyle = '#6a4a2a'; c.beginPath(); c.moveTo(-7, 0); c.lineTo(7, 0); c.lineTo(5, 3); c.lineTo(-5, 3); c.closePath(); c.fill();
    c.fillStyle = '#3a2a1a'; c.fillRect(-0.5, -8, 1, 8); c.fillStyle = '#efe6d0'; c.beginPath(); c.moveTo(0.5, -8); c.lineTo(5, -1.5); c.lineTo(0.5, -1.5); c.closePath(); c.fill();
    c.restore();
  }
  kurve(a, b) { const mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2, dx = b.x - a.x, dy = b.y - a.y; return [mx - dy * 0.12, my + dx * 0.12]; }
  zeichneBeziehungen(c, s, t) {
    const B = this.daten.beziehungen, aktiv = this.daten.ereignisse.filter((e) => e.art === 'fehde');
    const linie = (a, b, col, w, dash, off = 0) => { const [qx, qy] = this.kurve(a, b); c.beginPath(); c.moveTo(this.sx(a.x), this.sy(a.y)); c.quadraticCurveTo(this.sx(qx), this.sy(qy), this.sx(b.x), this.sy(b.y)); c.strokeStyle = col; c.lineWidth = w; c.setLineDash(dash); c.lineDashOffset = off; c.stroke(); };
    for (const r of B) {
      const a = this.byId.get(r.a), b = this.byId.get(r.b); if (!a || !b) continue;
      if (this.zeige.handel && r.art === 'handel') linie(a, b, 'rgba(90,190,90,.85)', 2, [2, 6], -t / 60);
      else if (this.zeige.handel && r.art === 'buendnis') linie(a, b, 'rgba(90,150,230,.9)', 2.5, []);
      else if (this.zeige.handel && r.art === 'vasall') linie(a, b, 'rgba(230,190,80,.6)', 1.2, [6, 4]);
      else if (this.zeige.spannung && r.art === 'rivalitaet') linie(a, b, 'rgba(240,140,50,.8)', 2, [8, 5]);
      else if (this.zeige.spannung && r.art === 'furcht') linie(a, b, 'rgba(120,100,140,.8)', 1.6, [1, 4]);
    }
    this.schwertPos = [];
    if (this.zeige.spannung || this.zeige.ereignisse) for (const e of aktiv) {
      const a = this.byId.get(e.ort), b = this.byId.get(e.ziel); if (!a || !b) continue;
      linie(a, b, `rgba(220,40,30,${0.6 + 0.3 * Math.sin(t / 250)})`, 3.2, [10, 6], -t / 40);
      const [qx, qy] = this.kurve(a, b), mx = this.sx((a.x + b.x) / 2 * 0.5 + qx * 0.5), my = this.sy((a.y + b.y) / 2 * 0.5 + qy * 0.5);
      this.schwerter(c, mx, my, 1 + 0.1 * Math.sin(t / 200)); this.schwertPos.push({ x: mx, y: my, e });
    }
    c.setLineDash([]);
  }
  schwerter(c, x, y, k = 1) {
    c.save(); c.translate(x, y); c.scale(k, k); c.fillStyle = 'rgba(20,10,8,.6)'; c.beginPath(); c.arc(0, 0, 10, 0, 7); c.fill();
    for (const sgn of [1, -1]) { c.save(); c.rotate(sgn * 0.78); c.fillStyle = '#e8e4dc'; c.fillRect(-1, -8, 2, 12); c.fillStyle = '#c8a040'; c.fillRect(-3, 3, 6, 1.5); c.fillStyle = '#5a3a22'; c.fillRect(-0.8, 4.5, 1.6, 3); c.restore(); }
    c.restore();
  }
  zeichneOrte(c, s, t, now) {
    const list = this.daten.orte.slice().sort((a, b) => a.y - b.y);
    for (const o of list) {
      const b = this.bilder.get(o.id); if (!b) continue;
      const x = this.sx(o.x), y = this.sy(o.y), sz = b.S * s; if (x + sz < 0 || y + sz < 0 || x - sz > this.W || y - sz > this.H) continue;
      if (o.spieler?.ich) { c.fillStyle = `rgba(255,214,90,${0.18 + 0.1 * Math.sin(t / 400)})`; c.beginPath(); c.arc(x, y, Math.max(10, b.r * s * 1.35), 0, 7); c.fill(); }
      if (s < 0.42) {
        // aus der Ferne: Symbol statt Häuser
        if (o.art === 'sonder') { if (s < 0.3) continue; c.fillStyle = 'rgba(30,20,10,.6)'; c.beginPath(); c.arc(x, y, 3.2, 0, 7); c.fill(); c.fillStyle = SONDER_AKTION.has((o.spezial || [])[0]) ? '#ffd27a' : '#e8e0cc'; c.beginPath(); c.arc(x, y, 2, 0, 7); c.fill(); continue; }
        const k = o.art === 'grossstadt' ? 7 : o.art === 'stadt' ? 5.5 : o.art === 'burg' ? 5 : 3.5;
        c.fillStyle = 'rgba(30,20,10,.55)'; c.beginPath(); c.arc(x + 1, y + 1, k + 1.5, 0, 7); c.fill();
        c.fillStyle = this.daten.reiche[o.reich]?.farbe || '#ccc'; c.beginPath(); c.arc(x, y, k, 0, 7); c.fill();
        c.fillStyle = '#f4ecd8'; if (o.art === 'grossstadt' || o.art === 'stadt' || o.art === 'burg') c.fillRect(x - k * 0.45, y - k * 0.45, k * 0.9, k * 0.9); else { c.beginPath(); c.arc(x, y, k * 0.42, 0, 7); c.fill(); }
        if (o.mauer > 0) { c.strokeStyle = '#3a2a1c'; c.lineWidth = 1.2; c.beginPath(); c.arc(x, y, k + 2.5, 0, 7); c.stroke(); }
        continue;
      }
      c.drawImage(b.cv, Math.round(x - sz / 2), Math.round(y - sz / 2), Math.round(sz), Math.round(sz));
      // Rauch aus Schornsteinen
      if (s > 0.9 && (o.art !== 'sonder' || ['klause', 'alm', 'hexe', 'faehre', 'muehle'].includes((o.spezial || [])[0]))) { const n = o.art === 'sonder' ? 1 : Math.min(5, 1 + Math.floor((o.haeuser || 0) / 12)), R = rng(hstr(o.id) + 3), rc = this.jz === 'winter' ? '120,118,116' : '200,198,192'; for (let k = 0; k < n; k++) { const ox = (R() - 0.5) * b.r * 0.9, oy = (R() - 0.6) * b.r * 0.6; for (let j = 0; j < 3; j++) { const ph = ((t / 3200 + j / 3 + k * 0.37) % 1); c.fillStyle = `rgba(${rc},${(0.45 * (1 - ph)).toFixed(2)})`; c.beginPath(); c.arc(x + (ox + ph * 4 + Math.sin(ph * 5 + k) * 1.2) * s, y + (oy - 7 - ph * 11) * s, (0.8 + ph * 1.6) * s, 0, 7); c.fill(); } } }
      if ((o.spezial || []).includes('leuchtturm') && s > 0.5) { const a = (Math.sin(t / 1400) + 1) / 2; c.fillStyle = `rgba(255,214,120,${(0.05 + 0.4 * a) * (this.leben?.nacht || 0)})`; c.beginPath(); c.arc(x - b.r * 0.9 * s + 1.5 * s, y - b.r * 0.2 * s - 3 * s, 8 * s, 0, 7); c.fill(); }
    }
  }
  zeichneEreignisse(c, s, t, now) {
    for (const e of this.daten.ereignisse) {
      const o = this.byId.get(e.ort); if (!o) continue;
      const x = this.sx(o.x), y = this.sy(o.y), r = Math.max(8, ortRadius(o) * s);
      if (e.art === 'brand') {
        for (let k = 0; k < 7; k++) { const ph = (t / 900 + k / 7) % 1, fx = x + Math.sin(k * 2.1) * r * 0.4; c.fillStyle = `rgba(90,80,75,${0.55 * (1 - ph)})`; c.beginPath(); c.arc(fx + ph * 10, y - r * 0.2 - ph * 40 * Math.max(0.6, s), (3 + ph * 9) * Math.max(0.6, s), 0, 7); c.fill(); }
        const fe = this.bilder.get(e.ort)?.fenster || [[0, 0]]; for (let k = 0; k < 3; k++) { const q = fe[(k * 5 + 1) % fe.length]; this.leben.feuer(c, x + q[0] * s, y + (q[1] - 2) * s, Math.max(0.7, Math.min(2.2, s * 0.9)), t + k * 400); }
      } else if (e.art === 'seuche') this.szeneAm(c, s, t, o, 'krank');
      else if (e.art === 'fest') this.szeneAm(c, s, t, o, 'fest');
      else if (e.art === 'ueberfall') this.szeneAm(c, s, t, o, 'ueberfallen');
      else if (e.art === 'schlacht') { const pu = 0.5 + 0.5 * Math.sin(t / 260); c.fillStyle = `rgba(200,40,30,${0.12 + 0.12 * pu})`; c.beginPath(); c.arc(x, y, r * 1.35, 0, 7); c.fill(); this.schwerter(c, x + r * 0.6, y - r * 0.7, 1.15); }
      else if (['bau', 'mauer', 'turm', 'aufstieg'].includes(e.art)) this.szeneAm(c, s, t, o, 'bau');
      else if (e.art === 'abkommen' || e.art === 'frieden') this.szeneAm(c, s, t, o, 'fahnen');
      else if (e.art === 'trauer') this.szeneAm(c, s, t, o, 'trauer');
      else if (e.art === 'sturm') this.szeneAm(c, s, t, o, 'umgeweht');
      else if (e.art === 'handelszug' && (this.zeige.handel || this.zeige.ereignisse)) {
        const z = this.byId.get(e.ziel); if (!z) continue;
        const pos = spielerPos({ ort: e.ort, unterwegs: { von_pos: o, nach_pos: z, ab: e.von, bis: e.bis } }, this.daten.orte, now), px0 = pos.x, py0 = pos.y, pl = PLANEN[Math.floor(hstr(e.ort + e.ziel) * 7919 % PLANEN.length)] || PLANEN[0];
        if (s > 0.45) { const qx = this.sx(px0), qy = this.sy(py0), m = Math.max(0.9, Math.min(2.4, s * 0.9)); if (qx < -40 || qy < -40 || qx > this.W + 40 || qy > this.H + 40) continue; if (pos.boot) { segler(c, qx, qy, s, pos.richtung || 1, t, pl); continue; } c.save(); c.translate(Math.round(qx), Math.round(qy)); c.scale(pos.richtung || 1, 1); wagen(c, m, now, false, pl); c.restore(); }
        else { c.fillStyle = '#f0d890'; c.beginPath(); c.arc(this.sx(px0), this.sy(py0), 2, 0, 7); c.fill(); }
      }
    }
  }
  // Karren an Freunde und Gildentrupps auf Nebenaufträgen – laufen wie die Spieler über die Straßen
  zeichneUnterwegs(c, s, t, jetzt) {
    const U = this.unterwegs; if (!U || !this.daten) return;
    const weg = (von, nach, ab, bis, ort) => spielerPos({ ort, unterwegs: { von_pos: von, nach_pos: nach, ab: new Date(ab).toISOString(), bis: new Date(bis).toISOString() } }, this.daten.orte, jetzt);
    const linie = (pts, farbe, strich) => { if (!pts || pts.length < 2) return; c.beginPath(); pts.forEach(([px0, py0], i) => i ? c.lineTo(this.sx(px0), this.sy(py0)) : c.moveTo(this.sx(px0), this.sy(py0))); c.lineWidth = 2; c.strokeStyle = farbe; if (strich) c.setLineDash([3, 5]); c.stroke(); c.setLineDash([]); };
    const k = Math.max(3, Math.min(9, Math.round(s * 3.4)));
    const winter = this.jz === 'winter';
    // Heerlager, Belagerer und Spuren vergangener Kämpfe (nur Bild – kein Weg wird gesperrt)
    for (const l of U.lager || []) {
      const o = this.byId.get(l.ort); if (!o) continue;
      const r0 = ortRadius(o), R = rng(hstr(l.ort + l.art)), g0 = l.gegen && this.byId.get(l.gegen), a0 = g0 ? Math.atan2(g0.y - o.y, g0.x - o.x) : R() * 6.28, m = Math.max(0.8, Math.min(3, s * 1.45)) * (l.art === 'heerlager' ? 1.3 : 1);
      const wx = o.x + Math.cos(a0) * r0 * (l.art === 'heerlager' ? 1.9 : l.art === 'ueberfall' ? 1.25 : 1.6), wy = o.y + Math.sin(a0) * r0 * 1.0;
      const x = this.sx(wx), y = this.sy(wy);
      if (l.art === 'nachwirkung') {
        c.fillStyle = 'rgba(40,32,26,.35)'; for (let i = 0; i < 4; i++) { c.beginPath(); c.ellipse(x + (R() - 0.5) * 22 * m, y + (R() - 0.5) * 10 * m, (5 + R() * 6) * m, (2 + R() * 2) * m, 0, 0, 7); c.fill(); }
        if (s > 0.35) { rauchsaeule(c, x - 4 * m, y, m * 0.8, t, true, 4); rauchsaeule(c, x + 6 * m, y + 2 * m, m * 0.6, t + 700, true, 3); }
        this.uwTreffer.push({ wx, wy, html: `<b>Spuren eines Kampfes</b> <span class="small">· ${ESC(l.text)}</span>` });
        continue;
      }
      // Überfall: kein Belagerungslager, nur eine kleine Bande am Ortsrand
      if (l.art === 'ueberfall') {
        if (s < 0.45) continue;
        const mm = Math.max(0.8, Math.min(2.2, s * 1.1));
        if (l.status === 'kampf') { const pu = 0.5 + 0.5 * Math.sin(t / 220); c.fillStyle = `rgba(200,40,30,${0.1 + 0.1 * pu})`; c.beginPath(); c.ellipse(x, y, 12 * mm, 6 * mm, 0, 0, 7); c.fill(); this.schwerter(c, x + 8 * mm, y - 8 * mm, 0.8); }
        feuer(c, x, y + 3 * mm, mm * 0.5, t);
        for (let i = 0; i < 3; i++) { c.save(); c.translate(Math.round(x + (i - 1) * 4.5 * mm), Math.round(y + (i % 2) * 1.5 * mm)); c.scale(mm * 0.9, mm * 0.9); figur(c, 0, -2, 0, '#2e2a26'); c.restore(); }
        if (s >= 0.9) this.schild(c, l.status === 'kampf' ? `⚔ Überfall auf ${l.ort_name}` : `${l.name}`, x, y - 9 * mm, 10, '#e8d8c8', false);
        this.uwTreffer.push({ wx, wy, html: `<b>Überfall</b> <span class="small">· ${ESC(l.text)}</span>` });
        continue;
      }
      // Erste Hälfte der Vorbereitung: das Heer ist noch auf dem Marsch und zieht über die Straßen zum Lagerplatz
      const mAn = l.marsch_an ? Date.parse(l.marsch_an) : 0, mAb = l.marsch_ab ? Date.parse(l.marsch_ab) : 0;
      const ramme = /Rammbock/.test(l.text || '');
      if (l.art === 'belagerer' && mAn > jetzt && mAn > mAb) {
        const von = l.von_x != null ? { x: l.von_x, y: l.von_y } : { x: wx + Math.cos(a0) * 320, y: wy + Math.sin(a0) * 260 };
        const pos = weg(von, { x: wx, y: wy }, mAb, mAn, l.ort); if (!pos) continue;
        c.lineCap = 'round'; linie(pos.gegangen, 'rgba(120,40,30,.45)'); linie(pos.rest, 'rgba(200,60,40,.75)', true);
        const px = this.sx(pos.x), py = this.sy(pos.y), mm = Math.max(1, Math.min(2.6, s * 1.6)), dir = pos.richtung || 1;
        if (s < 0.3) { c.fillStyle = l.farbe; c.beginPath(); c.moveTo(px, py - 5); c.lineTo(px + 4, py + 2); c.lineTo(px - 4, py + 2); c.fill(); }
        else {
          const nF = Math.max(3, Math.min(7, Math.round((l.staerke || 6) / 3)));
          c.fillStyle = 'rgba(200,60,40,.18)'; c.beginPath(); c.ellipse(px, py, (8 + nF * 3) * mm, 7 * mm, 0, 0, 7); c.fill();
          for (let i = 0; i < nF; i++) { const fx2 = px - dir * (i - nF / 2) * 4 * mm, fy2 = py + (i % 2 ? 2 : -1) * mm, ph = jetzt + i * 85; c.save(); c.translate(Math.round(fx2), Math.round(fy2)); c.scale(mm * 0.9 * dir, mm * 0.9); figur(c, 0, -2, ph, '#2e2a26'); c.restore(); }
          banner(c, px + dir * (nF / 2 + 1) * 4 * mm, py + 2 * mm, mm * 0.8, l.farbe, t);
          // Rammbock auf Rädern hinter dem Heer
          if (ramme) {
            const rx = Math.round(px + dir * (nF / 2 + 2.5) * 4 * mm), ry = Math.round(py + 1 * mm), u = mm;
            c.fillStyle = '#5a3e28'; c.fillRect(rx - 7 * u, ry - 5 * u, 14 * u, 4 * u);
            c.fillStyle = '#8a6a42'; c.beginPath(); c.moveTo(rx - 8 * u, ry - 5 * u); c.lineTo(rx, ry - 10 * u); c.lineTo(rx + 8 * u, ry - 5 * u); c.fill();
            c.fillStyle = '#c9a26a'; c.fillRect(rx - (dir > 0 ? 7 : 11) * u, ry - 4 * u, 18 * u, 2 * u);
            c.fillStyle = '#2e2a26'; for (const dx of [-5, 5]) { c.beginPath(); c.arc(rx + dx * u, ry, 2 * u, 0, 7); c.fill(); }
          }
        }
        const an = new Date(mAn).toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' });
        if (s >= 0.45) this.schild(c, `⚔ ${l.name}${ramme ? ' (mit Rammbock)' : ''} → ${l.ort_name} · an ${an}`, px, py - 12 * mm, s < 0.8 ? 10 : 11, '#ffc8b8', false);
        this.uwTreffer.push({ wx: pos.x, wy: pos.y, html: `<b>Heer auf dem Marsch</b> <span class="small">· ${ESC(l.name)} zieht${ramme ? ' mit Rammbock und Belagerungsgerät – langsam –' : ''} gegen ${ESC(l.ort_name)} · ${ESC(pos.gegend || '')} · kommt etwa ${an} an und belagert dann bis zur Schlacht</span>` });
        continue;
      }
      if (s < 0.3) { c.fillStyle = l.farbe; c.beginPath(); c.moveTo(x, y - 5); c.lineTo(x + 4, y + 2); c.lineTo(x - 4, y + 2); c.fill(); continue; }
      const n = l.art === 'heerlager' ? 9 : Math.max(2, Math.min(6, Math.round((l.staerke || 6) / 4)));
      if (l.status === 'kampf') { const pu = 0.5 + 0.5 * Math.sin(t / 220); c.fillStyle = `rgba(200,40,30,${0.12 + 0.12 * pu})`; c.beginPath(); c.ellipse(x, y, 22 * m, 10 * m, 0, 0, 7); c.fill(); }
      const pos = []; for (let i = 0; i < n; i++) pos.push([x + ((i % 3) - 1) * 9 * m + (Math.floor(i / 3) % 2) * 4.5 * m, y + Math.floor(i / 3) * 6 * m - 3 * m]);
      pos.sort((p1, p2) => p1[1] - p2[1]);
      for (const [zx, zy] of pos) zelt(c, zx, zy, m, l.farbe, winter);
      const fy = y + Math.ceil(n / 3) * 6 * m - 1 * m; feuer(c, x + 4.5 * m, fy, m * 0.7, t); if (s > 0.6) rauchsaeule(c, x + 4.5 * m, fy - 2 * m, m * 0.6, t, false, 4);
      banner(c, x - 13 * m, y + 4 * m, m, l.farbe, t); if (l.art === 'heerlager') banner(c, x + 14 * m, y + 2 * m, m, l.farbe, t + 400);
      if (l.status === 'kampf') this.schwerter(c, x + 12 * m, y - 8 * m, 1.1);
      if (s >= 0.55) this.schild(c, l.art === 'heerlager' ? `⚑ Heerlager · ${l.name || ''}` : l.status === 'kampf' ? `⚔ Kampf um ${l.ort_name}` : `⚔ ${l.name}`, x, y - 12 * m, s < 0.8 ? 10 : 11, l.status === 'kampf' ? '#ffb0a0' : '#f4dcc8', false);
      this.uwTreffer.push({ wx, wy, html: `<b>${l.art === 'heerlager' ? 'Heerlager' : l.status === 'kampf' ? 'Schlacht' : 'Lager der Angreifer'}</b> <span class="small">· ${ESC(l.text)}${l.bis && l.status !== 'krieg' ? ' · bis etwa ' + new Date(l.bis).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' }) : ''}</span>` });
    }
    // Spuren aus Quests und Taten
    for (const mk of U.marken || []) {
      const R = rng(hstr('mk' + mk.id)), wx = mk.x + (R() - 0.5) * 30, wy = mk.y + 18 + R() * 10, x = this.sx(wx), y = this.sy(wy), m = Math.max(0.7, Math.min(2.2, s * 1.05));
      if (s < 0.3) continue;
      if (mk.art === 'rauch') rauchsaeule(c, x, y, m, t, false, 5);
      else if (mk.art === 'lager') { zelt(c, x - 5 * m, y, m, '#7a5a3a', winter); zelt(c, x + 5 * m, y + 2 * m, m, '#7a5a3a', winter); feuer(c, x, y + 5 * m, m * 0.6, t); }
      else if (mk.art === 'fahnen') { banner(c, x - 4 * m, y, m, '#c89a30', t); banner(c, x + 5 * m, y + 1 * m, m, '#a83a2a', t + 300); }
      else if (mk.art === 'wache') { c.save(); c.translate(Math.round(x), Math.round(y)); c.scale(m, m); figur(c, -3, 0, 0, '#5a5a6a'); figur(c, 4, 1, 0, '#5a5a6a'); c.restore(); }
      else if (mk.art === 'spuren') { c.fillStyle = 'rgba(60,44,30,.6)'; for (let i = 0; i < 7; i++) c.fillRect(Math.round(x - 12 * m + i * 4 * m), Math.round(y + Math.sin(i) * 2 * m + (i % 2) * m), Math.max(1, Math.round(m)), Math.max(1, Math.round(m))); }
      else if (mk.art === 'schlachtfeld') {
        // zertrampelter Boden, Grabhügel, zerbrochene Lanzen und Banner, Krähen
        c.fillStyle = 'rgba(70,52,36,.35)'; c.beginPath(); c.ellipse(x, y, 18 * m, 7 * m, 0, 0, 7); c.fill();
        for (let i = 0; i < 4; i++) { const gx = x + (R() - 0.5) * 26 * m, gy = y + (R() - 0.5) * 9 * m; c.fillStyle = winter ? '#d8dee6' : '#5a4632'; c.fillRect(Math.round(gx - 2 * m), Math.round(gy), Math.round(4 * m), Math.max(1, Math.round(m * 1.5))); c.fillStyle = '#6a5a4a'; c.fillRect(Math.round(gx), Math.round(gy - 3 * m), Math.max(1, Math.round(m * 0.6)), Math.round(3 * m)); c.fillRect(Math.round(gx - m), Math.round(gy - 2.2 * m), Math.round(2 * m), Math.max(1, Math.round(m * 0.5))); }
        for (let i = 0; i < 3; i++) { const lx = x + (R() - 0.5) * 30 * m, ly = y + (R() - 0.5) * 8 * m; c.strokeStyle = '#7a5a36'; c.lineWidth = Math.max(1, m * 0.6); c.beginPath(); c.moveTo(lx, ly); c.lineTo(lx + (R() - 0.5) * 8 * m, ly - 6 * m); c.stroke(); }
        banner(c, x + 9 * m, y + 1 * m, m * 0.8, '#5a3a2a', 0);
        if (s > 0.6) for (let i = 0; i < 2; i++) { const a = t / 1800 + i * 3.1; c.fillStyle = '#1a1614'; const kx = x + Math.cos(a) * 10 * m, ky = y - 10 * m + Math.sin(a * 1.3) * 3 * m; c.fillRect(Math.round(kx - m), Math.round(ky), Math.round(2 * m), Math.max(1, Math.round(m * 0.6))); }
      } else if (mk.art === 'ruinen') {
        // verkohlte Hausgerippe, Rauch
        for (let i = 0; i < 3; i++) { const hx = x + (i - 1) * 9 * m, hy = y + (i % 2) * 3 * m; c.fillStyle = '#2a2420'; c.fillRect(Math.round(hx - 3 * m), Math.round(hy - 4 * m), Math.max(1, Math.round(m)), Math.round(4 * m)); c.fillRect(Math.round(hx + 2 * m), Math.round(hy - 3 * m), Math.max(1, Math.round(m)), Math.round(3 * m)); c.fillRect(Math.round(hx - 3 * m), Math.round(hy - 4 * m), Math.round(6 * m), Math.max(1, Math.round(m * 0.7))); c.fillStyle = 'rgba(40,34,30,.4)'; c.fillRect(Math.round(hx - 4 * m), Math.round(hy), Math.round(8 * m), Math.max(1, Math.round(m))); }
        if (s > 0.35) { rauchsaeule(c, x - 4 * m, y - 3 * m, m * 0.7, t, true, 4); rauchsaeule(c, x + 6 * m, y - 2 * m, m * 0.5, t + 900, true, 3); }
      }
      else if (mk.art === 'fest') szene(this.leben, c, 'fest', x, y, m * 0.72, t, { winter });
      if (mk.text) this.uwTreffer.push({ wx, wy, html: `<span class="small">${ESC(mk.text)}</span>` });
    }
    for (const w of [...(U.karren || []).map((w) => ({ ...w, farbe: '#5a7fae' })), ...(U.boten || []).filter((w) => w.art === 'karren')]) {
      const ab = Date.parse(w.ab), bis = Date.parse(w.bis); if (jetzt > bis + 30000) continue;
      const pos = weg(w.von_pos, w.nach_pos, ab, bis, w.von); if (!pos) continue;
      const x = this.sx(pos.x), y = this.sy(pos.y), m = Math.max(1.2, Math.min(3, s * 1.8)), dir = pos.richtung || 1;
      if (pos.boot && s > 0.3) { segler(c, x, y, s, dir, t, w.farbe || '#efe6d0'); this.uwTreffer.push({ wx: pos.x, wy: pos.y, html: `<b>Handelsschiff</b> <span class="small">${ESC(pos.gegend)}</span>` }); continue; }
      if (w.ich) { c.fillStyle = 'rgba(255,220,130,.28)'; c.beginPath(); c.arc(x, y - m, 9 * m, 0, 7); c.fill(); }
      if (s > 0.3) {
        c.save(); c.translate(Math.round(x), Math.round(y)); c.scale(dir, 1);
        wagen(c, m * 0.8, jetzt, w.ich, w.farbe);
        c.restore();
      } else { c.fillStyle = '#f0d890'; c.beginPath(); c.arc(x, y, 2.5, 0, 7); c.fill(); }
      const rest = Math.max(1, Math.round((bis - jetzt) / 60000));
      this.uwTreffer.push({ wx: pos.x, wy: pos.y, html: `<b>Karren</b> <span class="small">${ESC(pos.gegend)} · noch ${rest >= 90 ? Math.round(rest / 60) + ' Std.' : rest + ' Min.'}</span>` });
    }
    for (const m of U.trupps || []) {
      const st = Date.parse(m.start), en = Date.parse(m.ende), rm = Math.max(1, m.reise_min) * 60000; if (jetzt > en + 30000) continue;
      let pos, phase;
      if (jetzt < st + rm) { pos = weg(m.heim_pos, m.ort_pos, st, st + rm, m.heim); phase = 'auf dem Weg nach ' + m.ort_name; }
      else if (jetzt > en - rm) { pos = weg(m.ort_pos, m.heim_pos, en - rm, en, m.ort); phase = 'auf dem Rückweg'; }
      else { pos = { x: m.ort_pos.x + 14, y: m.ort_pos.y + 10, live: false, richtung: 1 }; phase = 'bei der Arbeit in ' + m.ort_name; }
      if (!pos) continue;
      if (pos.live && !m.geheim) linie(pos.rest, 'rgba(200,190,230,.7)', true);
      if (m.geheim) { truppe(c, this.sx(pos.x), this.sy(pos.y), s, 1, pos.live ? t : 0, { dir: pos.richtung || 1, vermummt: true }); }
      const x = this.sx(pos.x), y = this.sy(pos.y), n = m.geheim ? 0 : Math.min(3, m.anzahl || 1), farbe = m.farbe || '#4a3a5a';
      if (!m.geheim) { c.fillStyle = 'rgba(220,210,255,.25)'; c.beginPath(); c.arc(x, y - 2 * k / 2, 7.5 * k / 2 + 2, 0, 7); c.fill(); }
      for (let i = n - 1; i >= 0; i--) {
        c.save(); c.translate(Math.round(x + (i - (n - 1) / 2) * 3.2 * k / 2 * -(pos.richtung || 1)), Math.round(y + i * 0.8 * k / 2)); c.scale((k / 2) * (pos.richtung || 1), k / 2);
        figur(c, 0, -2, pos.live ? t + i * 90 : 0, farbe); c.restore();
      }
      if (m.farbe && !m.geheim) { c.fillStyle = m.farbe; c.beginPath(); c.arc(x, y - 7 * k / 2 - 3, Math.max(2, k * 0.55), 0, 7); c.fill(); c.strokeStyle = 'rgba(20,14,8,.8)'; c.lineWidth = 1; c.stroke(); }
      if (!m.geheim && (s >= 0.45 || m.eigene)) this.schild(c, m.gilde, x, y - 9 * k / 2 - 10, s < 0.8 ? 10 : 11, '#ece4ff', false);
      this.uwTreffer.push({ wx: pos.x, wy: pos.y, html: `<b>${ESC(m.titel)}</b> <span class="small">· ${ESC(m.gilde)}${m.geheim ? ' (nur für euch sichtbar)' : ''}<br>${ESC(m.namen)} – ${ESC(phase)} · zurück gegen ${new Date(en).toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' })} Uhr</span>` });
    }
  }
  // Wer abseits wartet, steht nicht im Wasser: nächster Landpunkt, einmal je Truppe gesucht
  trocken(id, x, y) {
    const m = this.trockenMerk ||= new Map(), k = id + Math.round(x) + ',' + Math.round(y); if (m.has(k)) return m.get(k);
    let r = [x, y]; const land = (a, b) => !punkt(a, b).wasser;
    if (!land(x, y)) suche: for (let d = 15; d <= 240; d += 15) for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6, qx = x + Math.cos(a) * d, qy = y + Math.sin(a) * d; if (land(qx, qy)) { r = [qx, qy]; break suche; } }
    m.set(k, r); return r;
  }
  // Heere auf dem Marsch und Packesel der Handelsabkommen (nach den Karren/Trupps gezeichnet)
  zeichneZuege(c, s, t, jetzt) {
    const U = this.unterwegs; if (!U || !this.daten) return;
    const weg = (von, nach, ab, bis, ort) => spielerPos({ ort, unterwegs: { von_pos: von, nach_pos: nach, ab: new Date(ab).toISOString(), bis: new Date(bis).toISOString() } }, this.daten.orte, jetzt);
    const linie = (pts, farbe) => { if (!pts || pts.length < 2) return; c.beginPath(); pts.forEach(([px0, py0], i) => i ? c.lineTo(this.sx(px0), this.sy(py0)) : c.moveTo(this.sx(px0), this.sy(py0))); c.lineWidth = 2; c.strokeStyle = farbe; c.setLineDash([3, 5]); c.stroke(); c.setLineDash([]); };
    const k = Math.max(3, Math.min(9, Math.round(s * 3.4))), rest = (bis) => { const r = Math.max(1, Math.round((bis - jetzt) / 60000)); return r >= 90 ? Math.round(r / 60) + ' Std.' : r + ' Min.'; };
    for (const h of U.heere || []) {
      const ab = Date.parse(h.ab), bis = Date.parse(h.bis); if (jetzt > bis + 30000) continue;
      const pos = weg(h.von_pos, h.nach_pos, ab, bis, h.von); if (!pos) continue;
      if (pos.live) linie(pos.rest, h.seite === 'A' ? 'rgba(200,60,40,.6)' : 'rgba(230,200,150,.7)');
      const x = this.sx(pos.x), y = this.sy(pos.y), gr = h.gr || (h.anzahl <= 5 ? 1 : h.anzahl <= 15 ? 2 : 3);
      if (pos.boot && s > 0.3) for (let i = 0; i < gr; i++) segler(c, x - i * 11 * s, y + (i % 2 ? 7 : -3) * s * i, s, pos.richtung || 1, t + i * 400, h.farbe || '#d8c8a0');
      else truppe(c, x, y, s, gr, pos.live ? t : 0, { dir: pos.richtung || 1, farbe: h.farbe, rock: h.seite === 'A' ? '#6a3a2e' : '#4a5a3a', schein: h.seite === 'A' ? 'rgba(200,60,40,.22)' : 'rgba(250,230,190,.22)' });
      if (s >= 0.45 || h.ich) this.schild(c, `${TRUPP_NAME[gr]} · ${h.anzahl} → ${h.ziel_name}`, x, y - 11 * k / 2 - 8 - gr * 2, s < 0.8 ? 10 : 11, h.ich ? '#ffe9a8' : h.seite === 'A' ? '#ffc8b8' : '#f4e4c8', false);
      this.uwTreffer.push({ wx: pos.x, wy: pos.y, html: `<b>${ESC(h.name)}</b> <span class="small">· ${TRUPP_NAME[gr]}, ${h.anzahl} ${h.anzahl === 1 ? 'Kopf' : 'Köpfe'}, von ${ESC(h.von_name)} nach ${ESC(h.ziel_name)}${h.seite === 'A' ? ' (Angreifer)' : ''} · ${ESC(pos.gegend || '')} · Ankunft in ${rest(bis)}</span>` });
    }
    // Vermummte: für alle zu sehen, aber ohne Namen, Ziel und Schild. Nur die eigenen Leute lassen sich antippen.
    for (const v of U.vermummte || []) {
      const ab = Date.parse(v.ab), bis = Date.parse(v.bis), f = v.geht ? Math.max(0, Math.min(1, (jetzt - ab) / Math.max(1, bis - ab))) : 0;
      let wx = v.p0.x + (v.p1.x - v.p0.x) * f, wy = v.p0.y + (v.p1.y - v.p0.y) * f;
      if (!v.geht) [wx, wy] = this.trocken(v.id, wx, wy);
      const dir = v.p1.x < v.p0.x ? -1 : 1;
      if (v.geht && s > 0.3 && ((w) => w.wasser === 1 || (w.wasser && (this.jz !== 'winter' || (w.wasser === 2 && !w.bach))))(punkt(wx, wy))) { c.save(); c.translate(Math.round(this.sx(wx)), Math.round(this.sy(wy))); c.scale(k / 2 * dir, k / 2); imBoot(c, t, '#38324a'); c.restore(); }
      else truppe(c, this.sx(wx), this.sy(wy), s, v.gr, v.geht ? t : 0, { dir, vermummt: true });
      if (v.eigen) { const e = v.eigen; this.uwTreffer.push({ wx, wy, html: `<b>Eure Vermummten</b> <span class="small">· ${e.anzahl} ${e.anzahl === 1 ? 'Kopf' : 'Köpfe'} · ${v.geht ? `nach ${ESC(e.ziel)}, da in ${rest(Date.parse(e.bis))}` : `warten abseits von ${ESC(e.ziel)} auf ihre Gelegenheit`} (nur für euch erkennbar)</span>` }); }
    }
    // Brieftauben des Reichsaufgebots: fliegen auf direktem Weg, im Bogen, mit Flügelschlag
    for (const tb of [...(U.tauben || []), ...(U.boten || []).filter((b) => b.art === 'taube').map((b) => ({ ...b, gefieder: b.farbe }))]) {
      const ab = Date.parse(tb.ab), bis = Date.parse(tb.bis); if (jetzt > bis || jetzt < ab) continue;
      const f = Math.max(0, Math.min(1, (jetzt - ab) / Math.max(1, bis - ab))), dx = tb.nach_pos.x - tb.von_pos.x, dy = tb.nach_pos.y - tb.von_pos.y;
      const wx = tb.von_pos.x + dx * f, wy = tb.von_pos.y + dy * f, hoch = Math.sin(f * Math.PI) * Math.min(60, Math.hypot(dx, dy) * 0.15);
      const x = this.sx(wx), y = this.sy(wy) - hoch * s, m = Math.max(1.4, Math.min(2.6, s * 1.6)), g = tb.gefieder || '#f2efe8', dir = dx < 0 ? -1 : 1;
      c.fillStyle = 'rgba(0,0,0,.18)'; c.beginPath(); c.ellipse(this.sx(wx), this.sy(wy), 3 * m, 1.2 * m, 0, 0, 7); c.fill();
      c.save(); c.translate(Math.round(x), Math.round(y)); c.scale(dir * m, m);
      taube(c, g, Math.floor(t / 110 + tb.id * 1.7) % 4);
      c.restore();
      this.uwTreffer.push({ wx, wy: wy - hoch, html: `<b>Brieftaube</b> <span class="small">· Ankunft in ${rest(bis)}</span>` });
    }
    // Reisende: Händler, Pilger, Jäger, Gaukler, Boten, Ritter, NPCs, Banden und Verstärkung im Krieg
    const STIL = { haendler: ['#7a5a3a', '#8a6a4a'], pilger: ['#8a8070', '#6e665a'], jaeger: ['#3f5a2c', '#4a6a34'], gaukler: ['#b8402a', '#d8a020', '#3a6ab0'], bote: ['#5a4a3a'], ritter: ['#9aa0aa', '#b8bcc4'], npc: ['#6a5a8a'], bande: ['#2a2420', '#3a302a'], heer: ['#5a4a3a', '#6a5a4a'] };
    const NAME_AB = { bande: 0.6, heer: 0.5, ritter: 0.8, npc: 0.9 };
    for (const r of U.reisende || []) {
      const ab = Date.parse(r.ab), bis = Date.parse(r.bis); if (jetzt > bis + 30000) continue;
      const pos = weg(r.von_pos, r.nach_pos, ab, bis, r.von); if (!pos) continue;
      const x = this.sx(pos.x), y = this.sy(pos.y), dir = pos.richtung || 1, st = STIL[r.art] || STIL.npc;
      if (s < 0.3) { c.fillStyle = r.art === 'bande' ? '#3a2a24' : r.art === 'heer' ? (r.farbe || '#8a3a2a') : '#d8c8a0'; c.fillRect(Math.round(x - 1), Math.round(y - 1), 2, 2); continue; }
      if (pos.boot) { segler(c, x, y, s, dir, t, r.art === 'bande' ? '#3a3034' : r.farbe || PLANEN[r.id % PLANEN.length]); this.uwTreffer.push({ wx: pos.x, wy: pos.y, html: `<b>${ESC(r.name)}</b> <span class="small">· ${ESC(r.text || '')} · auf dem Wasser · Ankunft in ${rest(bis)}</span>` }); continue; }
      if (r.art === 'heer' && pos.live) linie(pos.rest, 'rgba(200,80,60,.45)');
      if (r.art === 'haendler') { const m = Math.max(0.9, Math.min(2.2, s * 1.2)); c.save(); c.translate(Math.round(x), Math.round(y)); c.scale(dir, 1); wagen(c, m * 0.75, jetzt, false, PLANEN[r.id % PLANEN.length]); c.restore(); }
      const n = r.art === 'haendler' ? 1 : Math.max(1, Math.min(r.art === 'heer' ? 6 : 4, r.anzahl || 1));
      const kk = r.art === 'bote' ? k * 0.9 : k;
      for (let i = n - 1; i >= 0; i--) {
        const reihe = Math.floor(i / 2), seite = i % 2, off = r.art === 'haendler' ? -8 : 0;
        c.save(); c.translate(Math.round(x + (off - reihe * 5 - seite * 1.5) * kk / 2 * dir), Math.round(y + (seite ? 1.8 : -0.6) * kk / 2)); c.scale((kk / 2) * dir, kk / 2);
        figur(c, 0, -2, pos.live ? t + i * 130 + r.id * 37 : 0, r.art === 'npc' || r.art === 'bote' ? (r.farbe || st[0]) : st[i % st.length]);
        if (r.art === 'pilger') px(c, 3, -6, 1, 9, '#8a6a42');
        if (r.art === 'ritter' || r.art === 'heer') px(c, 3, -9, 1, 3, '#d8d8e0');
        c.restore();
      }
      if ((r.art === 'ritter' || r.art === 'heer' || r.art === 'bote') && r.farbe) { c.save(); c.translate(Math.round(x + 3 * k / 2 * dir), Math.round(y + 1)); banner(c, 0, 0, k / 3.5, r.farbe, t); c.restore(); }
      const ab2 = NAME_AB[r.art];
      if (ab2 != null && s >= ab2) this.schild(c, r.art === 'bande' ? '⚔ ' + r.name : r.art === 'heer' ? '⚑ ' + r.name : r.name, x, y - 9 * k / 2 - 6, 10, r.art === 'bande' ? '#e8c8b8' : r.art === 'heer' ? '#ffc8b8' : '#efe4cc', false);
      this.uwTreffer.push({ wx: pos.x, wy: pos.y, html: `<b>${ESC(r.name)}</b> <span class="small">· ${ESC(r.text || '')} · ${ESC(pos.gegend || '')} · Ankunft in ${rest(bis)}</span>` });
    }
    const RES_N = { holz: '🌲 Holz', stein: '🪨 Stein', waren: '🛠️ Waren', nahrung: '🌾 Nahrung' };
    for (const e of U.esel || []) {
      const ab = Date.parse(e.ab), bis = Date.parse(e.bis); if (jetzt > bis + 30000) continue;
      const pos = weg(e.von_pos, e.nach_pos, ab, bis, e.von); if (!pos) continue;
      const x = this.sx(pos.x), y = this.sy(pos.y), m = Math.max(0.8, Math.min(2.4, s * 1.4)), dir = pos.richtung || 1;
      if (pos.boot && s > 0.3) segler(c, x, y, s, dir, t, '#e8dcc0');
      else if (s > 0.3) { c.save(); c.translate(Math.round(x), Math.round(y)); c.scale(dir, 1); esel(c, m * 0.75, pos.live ? t : 0, e.res, e.ich); c.save(); c.translate(Math.round(-7 * m * 0.75), 0); c.scale(m * 0.75, m * 0.75); figur(c, 0, -2, pos.live ? t + 60 : 0, '#6a5a3a'); c.restore(); c.restore(); }
      else { c.fillStyle = '#c8a060'; c.fillRect(Math.round(x - 1), Math.round(y - 1), 2, 2); }
      this.uwTreffer.push({ wx: pos.x, wy: pos.y, html: `<b>Packesel</b> <span class="small">· ${e.menge} ${RES_N[e.res] || e.res} von ${ESC(e.von_name)} nach ${ESC(e.an_name)} · ${ESC(pos.gegend || '')} · noch ${rest(bis)}</span>` });
    }
  }
  zeichneSpieler(c, s, t) {
    // Alle Figuren immer zeigen – unterwegs, in einer Stadt oder zu Hause. Wer am selben Fleck steht, wird nebeneinander gestellt.
    const plaetze = new Map(), liste = [];
    for (const p of this.daten.spieler) {
      const pos = this.posCache.get(p.name); if (!pos) continue;
      const key = Math.round(pos.x / 6) + ',' + Math.round(pos.y / 6), n = plaetze.get(key) || 0; plaetze.set(key, n + 1);
      liste.push({ p, pos, n });
    }
    liste.sort((a, b) => (a.p.ich ? 1 : 0) - (b.p.ich ? 1 : 0) || a.pos.y - b.pos.y);
    const k = Math.max(3, Math.min(9, Math.round(s * 3.4)));
    for (const { p, pos, n } of liste) {
      // Weg: gegangener Teil durchgezogen, Rest gestrichelt bis zum Ziel
      if (pos.von && pos.live) {
        const linie = (pts) => { c.beginPath(); pts.forEach(([px0, py0], i) => i ? c.lineTo(this.sx(px0), this.sy(py0)) : c.moveTo(this.sx(px0), this.sy(py0))); c.stroke(); };
        c.lineCap = 'round'; c.lineJoin = 'round';
        c.lineWidth = 4; c.strokeStyle = 'rgba(30,20,10,.35)'; linie(pos.gegangen);
        c.lineWidth = 2; c.strokeStyle = p.ich ? 'rgba(255,220,120,.95)' : 'rgba(225,228,245,.85)'; linie(pos.gegangen);
        c.setLineDash([4, 5]); linie(pos.rest); c.setLineDash([]);
        const zx = this.sx(pos.ziel[0]), zy = this.sy(pos.ziel[1]);
        c.fillStyle = 'rgba(30,20,10,.6)'; c.beginPath(); c.arc(zx, zy, 4.5, 0, 7); c.fill(); c.fillStyle = c.strokeStyle; c.beginPath(); c.arc(zx, zy, 3, 0, 7); c.fill();
      } else if (pos.pfad && pos.unterwegs && pos.pfad.length > 2) { c.beginPath(); pos.pfad.forEach(([x, y], i) => i ? c.lineTo(this.sx(x), this.sy(y)) : c.moveTo(this.sx(x), this.sy(y))); c.strokeStyle = p.ich ? 'rgba(255,220,120,.9)' : 'rgba(220,220,240,.8)'; c.lineWidth = 2; c.setLineDash([4, 4]); c.stroke(); c.setLineDash([]); }
      const off = n ? [[0, 0], [10, 2], [-10, 2], [5, 9], [-5, 9], [15, 8], [-15, 8]][n % 7] : [0, 0];
      const x = this.sx(pos.x) + off[0] * k / 3, y = this.sy(pos.y) + off[1] * k / 3;
      if (p.ich) { c.strokeStyle = `rgba(255,214,90,${0.5 + 0.4 * Math.sin(t / 300)})`; c.lineWidth = 2; c.beginPath(); c.arc(x, y - 2, 9 * k / 2 + 3, 0, 7); c.stroke(); }
      // Figur (läuft nur, wenn sie wirklich unterwegs ist)
      if (pos.boot) { c.save(); c.translate(Math.round(x), Math.round(y)); c.scale((k / 2) * (pos.richtung || 1), k / 2); imBoot(c, t, p.ich ? '#3f6a3a' : '#4a5a8a'); c.restore(); }
      else { c.save(); c.translate(Math.round(x), Math.round(y)); c.scale((k / 2) * (pos.richtung || 1), k / 2); if (p.beritten && pos.live) reiter(c, 0, -2, t, p.ich ? '#3f6a3a' : '#4a5a8a'); else figur(c, 0, -2, pos.live ? t : 0, p.ich ? '#3f6a3a' : '#4a5a8a'); c.restore(); }
      if (s >= 0.45 || p.ich) this.schild(c, p.name + (p.ich ? ' (du)' : ''), x, y - 12 * k / 2 - 6, s < 0.8 ? 10 : 12, p.ich ? '#ffe9a8' : '#e8ecf8');
    }
  }
  schild(c, text, x, y, gr, col = '#f4ecd8', fett = true) {
    c.font = `${fett ? '800' : '600'} ${gr}px "Alegreya Sans", sans-serif`; c.textAlign = 'center'; c.textBaseline = 'middle'; c.lineJoin = 'round';
    c.lineWidth = 3.5; c.strokeStyle = 'rgba(28,20,12,.85)'; c.strokeText(text, x, y); c.fillStyle = col; c.fillText(text, x, y);
  }
  sperrtext(c, text, x, y, gr, sp, col, rot = 0, kursiv = false, halo = 'rgba(244,236,216,.75)') {
    c.save(); c.translate(x, y); c.rotate(rot); c.font = `${kursiv ? 'italic ' : ''}700 ${gr}px "Alegreya Sans", serif`; c.textBaseline = 'middle'; c.textAlign = 'left';
    const chars = [...text], ws = chars.map((ch) => c.measureText(ch).width), total = ws.reduce((a, b) => a + b, 0) + sp * (chars.length - 1); let cx = -total / 2;
    for (let i = 0; i < chars.length; i++) { c.lineWidth = 3; c.strokeStyle = halo; c.strokeText(chars[i], cx, 0); c.fillStyle = col; c.fillText(chars[i], cx, 0); cx += ws[i] + sp; }
    c.restore();
  }
  zeichneNamen(c, s) {
    // Landschaft
    for (const b of BESCHRIFTUNG) {
      const gr = b.gr * Math.min(1.6, Math.max(0.55, s * 2.2)), sicht = b.art === 'fluss' ? s > 0.5 && s < 2.4 : b.art === 'pass' || b.art === 'see' ? s > 0.35 && s < 3 : s < 1.6;
      if (!sicht) continue;
      const col = b.art === 'meer' || b.art === 'see' || b.art === 'fluss' ? '#1e3e58' : b.art === 'berg' ? '#3a3026' : b.art === 'wald' ? '#1e3a1c' : '#4a3420';
      this.sperrtext(c, b.t, this.sx(b.x), this.sy(b.y), gr, (b.sp || 1) * Math.min(1.4, Math.max(0.4, s * 2)), col, b.rot || 0, b.art !== 'land' && b.art !== 'berg', b.art === 'meer' ? 'rgba(170,205,215,.55)' : 'rgba(244,236,216,.7)');
    }
    if (this.zeige.reiche && this.reichMitte && s < 0.62) for (const m of this.reichMitte) {
      // Größere Reiche tragen größere Namen, darunter ihre Stufe (Bund, Herrschaft, Fürstentum, Königreich)
      const R = this.daten.reiche[m.k], st = R.stufe || 0, f = 0.8 + 0.14 * st, gr = Math.max(14, 44 * s * f);
      this.sperrtext(c, R.kurz.toUpperCase(), this.sx(m.x), this.sy(m.y) - 40 * s, gr, (10 * s + 3) * f, R.farbe, 0, false, 'rgba(30,20,10,.55)');
      this.sperrtext(c, ['Bund', 'Herrschaft', 'Fürstentum', 'Königreich'][st] || '', this.sx(m.x), this.sy(m.y) - 40 * s + gr * 0.85, Math.max(11, gr * 0.42), 2 + 2 * s, 'rgba(250,240,215,.9)', 0, true, 'rgba(30,20,10,.6)');
    }
    // Orte mit Vorrang: große zuerst
    const rang = { grossstadt: 0, stadt: 1, burg: 2, kloster: 3, dorf: 4, sonder: 5 }, placed = [];
    for (const o of this.daten.orte.slice().sort((a, b) => (o2(a) - o2(b)))) {
      const minS = o.spieler ? 0.2 : { grossstadt: 0, stadt: 0.2, burg: 0.26, kloster: 0.4, dorf: (o.spezial || []).includes('weiler') ? 0.45 : 0.34, sonder: 0.6 }[o.art];
      if (s < minS) continue;
      const r = ortRadius(o), y = this.sy(o.y) + (s < 0.42 ? 12 : r * s * 0.95 + 9), x = this.sx(o.x), gr = o.art === 'grossstadt' ? 17 : o.art === 'stadt' || o.art === 'burg' ? 14.5 : o.art === 'sonder' ? 11.5 : 13;
      const w = (o.name.length * gr * 0.52) + 8; if (placed.some((p) => Math.abs(p.x - x) < (p.w + w) / 2 && Math.abs(p.y - y) < gr + 2)) continue;
      placed.push({ x, y, w });
      this.schild(c, o.name + (o.herr ? ' ♛' : ''), x, y, gr, o.herr_ich ? '#ffd27a' : o.spieler?.ich ? '#ffe08a' : o.spieler ? '#d8e8ff' : o.art === 'sonder' ? '#e6dcc0' : '#f4ecd8');
    }
    function o2(o) { return (o.spieler?.ich ? -1 : rang[o.art]); }
  }
  // Stelle auf der Straße zwischen zwei Orten (Anteil 0 bis 1); die Laufrichtung zählt für die rechte Wegseite
  wegStelle(A, B, p) {
    const key = A.id + '>' + B.id, alt = this.strassenZug;
    if (!alt || alt.key !== key || alt.wege !== this.wege) { // kürzester Zug nur über Straßen, einmal gerechnet
      const d = new Map([[A.id, 0]]), von = new Map(), offen = new Set([A.id]), len = (q) => { let l = 0; for (let i = 1; i < q.length; i++) l += Math.hypot(q[i][0] - q[i - 1][0], q[i][1] - q[i - 1][1]); return l; }, nb = new Map();
      for (const w of this.wege || []) { const l = len(w.pts); for (const [x, y] of [[w.a, w.b], [w.b, w.a]]) { if (!nb.has(x)) nb.set(x, []); nb.get(x).push([y, l]); } }
      while (offen.size) { let u = null; for (const x of offen) if (u == null || d.get(x) < d.get(u)) u = x; offen.delete(u); if (u === B.id) break; for (const [v, l] of nb.get(u) || []) if (d.get(u) + l < (d.get(v) ?? 1e9)) { d.set(v, d.get(u) + l); von.set(v, u); offen.add(v); } }
      let r = null; if (von.has(B.id)) { const zug = [B.id]; while (zug[0] !== A.id) zug.unshift(von.get(zug[0])); r = []; for (let i = 1; i < zug.length; i++) r.push(...this.wegIndex.get(zug[i - 1] + '>' + zug[i]).slice(i > 1 ? 1 : 0)); const cum = [0]; for (let i = 1; i < r.length; i++) cum.push(cum[i - 1] + Math.hypot(r[i][0] - r[i - 1][0], r[i][1] - r[i - 1][1])); r.cum = cum; }
      this.strassenZug = { key, wege: this.wege, r };
    }
    const r = this.strassenZug.r; return r ? aufRoute(r, Math.max(0, Math.min(1, p))) : null;
  }
  // Szene am Rand eines Ortes; steht schon eine dort, rückt die nächste weiter
  szeneAm(c, s, t, o, art, html) {
    if (s < 0.5) return; const nr = this.szNr.get(o.id) || 0; this.szNr.set(o.id, nr + 1); if (nr > 2) return;
    const p = platzAm(o, ortRadius(o), nr, this.wege), X = this.sx(p.x), Y = this.sy(p.y); if (X < -60 || Y < -60 || X > this.W + 60 || Y > this.H + 60) return;
    szene(this.leben, c, art, X, Y, Math.max(0.55, Math.min(3, s * 0.92)), t, { winter: this.jz === 'winter' && o.x >= 0, nr: hstr(o.id) % 6 });
    if (html) this.szTreffer.push({ wx: p.x, wy: p.y - 3, r: Math.max(14, 17 * s), html });
  }
  // Wo gerade eine Geschichte spielt, sieht man sie am Dorfrand. Antippen erzählt, was zuletzt war
  zeichneGeschichten(c, s, t) {
    for (const g of this.daten.geschichten || []) {
      if (!g.laeuft || !g.verlauf?.length) continue; const l = g.verlauf[g.verlauf.length - 1], o = this.byId.get(l.ort); if (!o) continue;
      this.szeneAm(c, s, t, o, bildZu(g.titel, l.ereignis), `<b>${ESC(g.titel)}</b><br><span class="small">${ESC(l.text)}</span>`);
    }
  }
  // Wetter ist immer zu sehen: von weitem ziehende Wolken, ganz nah ihre Schatten und fallender Regen oder Schnee.
  // Der Knopf „Vorhersage“ schaltet nur die Zeichen in der Mitte jeder Gegend.
  zeichneWetter(c, s, t) {
    if (!wetterDaten()) return;
    if (!this.wolkenBild) this.wolkenBild = [['#ffffff', 0.5], ['#5a6478', 0.62]].map(([f, a]) => { const cv = document.createElement('canvas'); cv.width = 64; cv.height = 30; const g = cv.getContext('2d'); g.fillStyle = f; for (const [x, y, rx, ry] of [[20, 18, 18, 8], [40, 17, 20, 9], [30, 11, 14, 8], [46, 20, 15, 6]]) for (let yy = -ry; yy <= ry; yy++) { const w = Math.round(rx * Math.sqrt(1 - (yy / ry) ** 2) / 2) * 2; g.fillRect(x - w, Math.round((y + yy) / 2) * 2, w * 2, 2); } cv.a = a; return cv; });
    // Aus der Nähe weiche Schwaden: das kleine Pixelbild würde beim Vergrößern zu groben Stufen
    if (!this.wolkenWeich) this.wolkenWeich = ['255,255,255', '70,80,100'].map((f) => { const cv = document.createElement('canvas'); cv.width = 128; cv.height = 60; const g = cv.getContext('2d'); for (const [x, y, rx, ry] of [[34, 34, 32, 17], [60, 27, 34, 20], [88, 32, 36, 18], [52, 41, 38, 14], [80, 43, 34, 13]]) { g.save(); g.translate(x, y); g.scale(1, ry / rx); const v = g.createRadialGradient(0, 0, 0, 0, 0, rx); v.addColorStop(0, `rgba(${f},.55)`); v.addColorStop(0.55, `rgba(${f},.3)`); v.addColorStop(1, `rgba(${f},0)`); g.fillStyle = v; g.fillRect(-rx, -rx, rx * 2, rx * 2); g.restore(); } return cv; });
    const b = (x) => x * s;
    for (const z of Object.keys(ZONEN_FELD)) {
      const art = wetterJetzt(z), [x0, y0, x1, y1, mx, my] = ZONEN_FELD[z]; if (!art) continue;
      const dunkel = STURM.has(art) || art === 'regen', dicht = { heiter: 0.25, wolkig: 0.8, regen: 1, schnee: 0.9, nebel: 1, gewitter: 1.3, sturm: 1.3, schneesturm: 1.4 }[art] || 0;
      const n = Math.round((x1 - x0) * (y1 - y0) / 190000 * dicht), tempo = STURM.has(art) ? 0.03 : 0.011, pixel = this.wolkenBild[dunkel ? 1 : 0], bild = s > 0.85 ? Object.assign(this.wolkenWeich[dunkel ? 1 : 0], { a: pixel.a * 1.15 }) : pixel, deck = Math.max(0, Math.min(1, (2.4 - s) / 1.2)) * (art === 'nebel' ? 0.7 : 1);
      const nah = Math.max(0, Math.min(1, (s - 1.3) / 1.1));
      if (nah > 0.02) {
        const X0 = Math.max(0, this.sx(x0)), X1 = Math.min(this.W, this.sx(x1)), Y0 = Math.max(0, this.sy(y0)), Y1 = Math.min(this.H, this.sy(y1)), BX = X1 - X0, BY = Y1 - Y0;
        if (BX > 4 && BY > 4) {
          c.save(); c.beginPath(); c.rect(X0, Y0, BX, BY); c.clip();
          for (let i = 0; i < n; i++) { const q = (i * 0.754877 + 0.13) % 1, B = x1 - x0, x = x0 + ((q * B + t * tempo) % B), y = y0 + ((i * 0.569840 + 0.37) % 1) * (y1 - y0), g = (190 + (i % 5) * 40) * s, X = this.sx(x), Y = this.sy(y); if (X < -g || X > this.W + g || Y < -g || Y > this.H + g) continue; c.globalAlpha = (art === 'nebel' ? 0.4 : 0.22) * nah; c.imageSmoothingEnabled = true; c.drawImage(this.wolkenWeich[art === 'nebel' ? 0 : 1], Math.round(X - g / 2), Math.round(Y - g * 0.23), Math.round(g), Math.round(g * 0.47)); }
          if (art === 'nebel') { c.globalAlpha = 0.16 * nah; c.fillStyle = '#e8eef2'; c.fillRect(X0, Y0, BX, BY); }
          const regen = art === 'regen' || art === 'gewitter' || art === 'sturm', schnee = art === 'schnee' || art === 'schneesturm';
          if (regen || schnee) { const wind = STURM.has(art) ? (schnee ? 190 : 120) : schnee ? 18 : 30, fall = schnee ? (STURM.has(art) ? 130 : 46) : 520, m = Math.min(420, Math.round(this.W * this.H / 9000 * (STURM.has(art) ? 2.4 : 1.1))), k = t / 1000; c.globalAlpha = (schnee ? 0.85 : 0.5) * nah; c.fillStyle = schnee ? '#f6f9ff' : '#b4d0ee';
            for (let i = 0; i < m; i++) { const v = 0.7 + (i * 0.377 % 1) * 0.6, x = ((i * 0.7548777 % 1) * this.W + k * wind * v + (schnee ? Math.sin(k * 1.3 + i) * 7 : 0)) % this.W, y = ((i * 0.5698403 % 1) * this.H + k * fall * v) % this.H; c.fillRect(Math.round(x), Math.round(y), schnee ? 2 + i % 2 : 1, schnee ? 2 + i % 2 : 8); } }
          c.restore(); c.globalAlpha = 1;
        }
      }
      if (deck > 0.02) for (let i = 0; i < n; i++) {
        const q = (i * 0.754877 + 0.13) % 1, p = (i * 0.569840 + 0.37) % 1, B = x1 - x0, x = x0 + ((q * B + t * tempo) % B), y = y0 + p * (y1 - y0), g = (170 + (i % 5) * 34) * (art === 'nebel' ? 1.5 : 1), X = this.sx(x), Y = this.sy(y); if (X < -b(g) || X > this.W + b(g) || Y < -b(g) || Y > this.H + b(g)) continue;
        const rand = Math.min(1, (x - x0) / 160, (x1 - x) / 160); c.globalAlpha = Math.max(0, bild.a * deck * rand * (1 - 0.68 * (this.leben?.nacht || 0))); c.imageSmoothingEnabled = s > 0.85; c.drawImage(bild, Math.round(X - b(g) / 2), Math.round(Y - b(g) * 0.23), Math.round(b(g)), Math.round(b(g) * 0.47));
        if (art !== 'wolkig' && art !== 'heiter' && art !== 'nebel' && b(g) > 26) { const weiss = art === 'schnee' || art === 'schneesturm'; c.globalAlpha = 0.75 * deck * rand; c.fillStyle = weiss ? '#f6f9ff' : '#a8c8ea'; for (let k = 0; k < 9; k++) { const f = ((t / (weiss ? 1700 : 520)) + k * 0.37 + i * 0.21) % 1, rx = X - b(g) * 0.36 + k * b(g) * 0.085 + f * b(g) * (STURM.has(art) ? 0.14 : 0.03), ry = Y + b(g) * (0.14 + f * 0.26); c.fillRect(Math.round(rx), Math.round(ry), weiss ? 2 : 1, weiss ? 2 : 4); } }
      }
      c.globalAlpha = 1;
      const X = this.sx(mx), Y = this.sy(my), k = this.W < 700 ? 1.5 : 2;
      if (this.zeige.wetter !== false && s < 1.1 && X > -30 && X < this.W + 30 && Y > -30 && Y < this.H + 30) {
        c.fillStyle = 'rgba(28,20,12,.82)'; c.fillRect(Math.round(X - 10 * k), Math.round(Y - 10 * k), 20 * k, 20 * k); c.strokeStyle = STURM.has(art) ? '#e0603c' : '#8a6a3a'; c.lineWidth = 2; c.strokeRect(Math.round(X - 10 * k), Math.round(Y - 10 * k), 20 * k, 20 * k); zeichneWetterBild(c, art, Math.round(X - 8 * k), Math.round(Y - 8 * k), k);
        const l = wetterAb(z), f = l[1], st = l.slice(1).find(([a]) => STURM.has(a)), uhr = (ms) => new Date(ms).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' });
        this.uwTreffer.push({ wx: mx, wy: my, html: `<b>${ZONEN[z]}: ${WETTER_NAME[art]}</b> <span class="small">· bis ${uhr(l[0][2])} Uhr${f ? `, dann ${WETTER_NAME[f[0]]}` : ''}${z === 'meer' && STURM.has(art) ? ' · kein Schiff läuft aus' : st ? ` · Sturm ab ${uhr(st[1])} Uhr` : ''}</span>` });
      }
    }
    c.imageSmoothingEnabled = false;
  }
  zeichneRose(c) {
    const x = 54, y = this.H - 64;
    if (this.W >= 560) { c.save(); c.translate(x, y); c.globalAlpha = 0.85;
    c.fillStyle = 'rgba(244,236,216,.65)'; c.beginPath(); c.arc(0, 0, 30, 0, 7); c.fill(); c.strokeStyle = '#4a3420'; c.lineWidth = 1; c.stroke();
    for (let k = 0; k < 4; k++) { c.rotate(Math.PI / 2); c.fillStyle = k === 3 ? '#a8301e' : '#4a3420'; c.beginPath(); c.moveTo(0, -26); c.lineTo(5, 0); c.lineTo(-5, 0); c.fill(); }
    c.globalAlpha = 1; c.restore(); this.sperrtext(c, 'N', x, y - 38, 12, 0, '#4a3420'); }
    // Maßstab: 500 Einheiten ≈ eine halbe Stunde zu Fuß (ganze Karte ≈ 4 Std.)
    const L = 500 * this.s, bx = this.W >= 560 ? x + 50 : 10, by = this.H - 20; c.fillStyle = '#4a3420'; c.fillRect(bx, by, L, 3); c.fillStyle = '#f4ecd8'; c.fillRect(bx + L / 2, by, L / 2, 3);
    c.font = '700 12px "Alegreya Sans", sans-serif'; c.textAlign = 'left'; c.fillStyle = '#3a2614'; c.fillText('½ Std. zu Fuß', bx, by - 9);
  }

  /* ───────── Bedienung ───────── */
  treffer(sx, sy) {
    const wx = this.cx + (sx - this.W / 2) / this.s, wy = this.cy + (sy - this.H / 2) / this.s;
    if (this.zeige.spieler) for (const p of this.daten?.spieler || []) { const pos = this.posCache?.get(p.name); if (pos && Math.hypot(pos.x - wx, pos.y - wy) * this.s < 12) return { spieler: p, pos }; }
    if (this.zeige.spieler) for (const u of this.uwTreffer || []) if (Math.hypot(u.wx - wx, u.wy - wy) * this.s < (u.r || 12)) return { uw: u };
    let best = null, bd = 1e9; for (const o of this.daten?.orte || []) { const d = Math.hypot(o.x - wx, o.y - wy), rr = Math.max(ortRadius(o), 12 / this.s); if (d < rr && d < bd) { bd = d; best = o; } }
    return best ? { ort: best } : null;
  }
  hover(sx, sy) {
    const tip = this.el.querySelector('.wk-tip'), sw = (this.schwertPos || []).find((q) => Math.hypot(sx - q.x, sy - q.y) < 14);
    if (sw) { this.cv.style.cursor = 'pointer'; tip.hidden = false; tip.style.left = sx + 14 + 'px'; tip.style.top = sy + 10 + 'px'; tip.innerHTML = `<b>Fehde</b> <span class="small">· ${ESC(this.byId.get(sw.e.ort)?.name || '')} gegen ${ESC(this.byId.get(sw.e.ziel)?.name || '')} – antippen, um mitzukämpfen</span>`; return; }
    const h = this.treffer(sx, sy);
    this.cv.style.cursor = h ? 'pointer' : 'grab';
    if (!h) { tip.hidden = true; return; }
    tip.hidden = false; tip.style.left = sx + 14 + 'px'; tip.style.top = sy + 10 + 'px';
    if (h.uw) { tip.innerHTML = h.uw.html; return; }
    if (h.ort) { const o = h.ort; tip.innerHTML = `<b>${ESC(o.name)}</b> <span class="small">· ${ART_NAME[o.art]}${o.spieler ? ' von ' + ESC(o.spieler.name) : ''}</span>`; }
    else tip.innerHTML = `<b>${ESC(h.spieler.name)}</b> <span class="small">${h.pos.daheim ? '' : h.pos.live ? 'unterwegs ' : ''}${ESC(h.pos.gegend)}</span>`;
  }
  tippen(sx, sy) {
    this.el.querySelector('.wk-tip').hidden = true; // jedes Antippen schließt das vorige Infofenster
    if (this.ichPfeil && Math.hypot(sx - this.ichPfeil.x, sy - this.ichPfeil.y) < 20) { this.ichPfeil = null; this.michZentrieren(); return; }
    const sw = (this.schwertPos || []).find((q) => Math.hypot(sx - q.x, sy - q.y) < 14); if (sw) { this.sel = null; this.karteFehde(sw.e); return; }
    const h = this.treffer(sx, sy);
    if (h?.uw) { const tip = this.el.querySelector('.wk-tip'); tip.hidden = false; tip.style.left = sx + 14 + 'px'; tip.style.top = sy + 10 + 'px'; tip.innerHTML = h.uw.html; return; }
    if (h?.ort) { this.sel = h.ort.id; this.karte(h.ort); }
    else if (h?.spieler) { this.sel = null; this.karteSpieler(h.spieler, h.pos); }
    else { this.sel = null; this.el.querySelector('.wk-karte').hidden = true; }
  }
  karte(o) {
    const box = this.el.querySelector('.wk-karte'), R = this.daten.reiche[o.reich] || {}, now = Date.now() + (this.zeit || 0);
    if (o.art === 'sonder') {
      const typ = (o.spezial || [])[0], aktion = SONDER_AKTION.has(typ);
      box.innerHTML = `<button class="px-btn icon wk-x" title="Schließen">✕</button><span class="wk-art">${ESC(SONDER_NAME[typ] || 'Ort')}</span><h3>${ESC(o.name)}</h3>
        ${aktion ? `<p>${ESC(o.text || '')}</p><p class="small muted">${ESC(o.existenz || '')} Einmal pro Woche kann man hier etwas Besonderes tun – vor Ort im Ortsfenster.</p>` : `${o.text ? `<p>${ESC(o.text)}</p>` : ''}<p class="small muted">Hierhin führt dich eine Geschichte – du kannst aber auch selbst hinreisen, etwa um den Ort für dein Reich zu gewinnen.</p>`}
        <div class="wk-aktionen"></div>`;
      box.hidden = false; box.querySelector('.wk-x').onclick = () => { box.hidden = true; this.sel = null; };
      if (this.aktion) { try { this.aktion(o, box); } catch (e) { console.warn('Karte:', e); } }
      return;
    }
    const bez = nachbarnText(o, this.daten.beziehungen, this.byId);
    const ev = this.daten.ereignisse.filter((e) => e.ort === o.id || e.ziel === o.id).map((e) => `<li>${ESC(e.text)} <span class="muted">· ${zeitText(now - Date.parse(e.von))}</span></li>`).join('');
    const ai = o.spieler?.ausbau ? ausbauInfo(o) : null;
    const gr = leuteText(o);
    box.innerHTML = `<button class="px-btn icon wk-x" title="Schließen">✕</button>
      <span class="wk-art">${ART_NAME[o.art]}${o.spieler ? ' · Spielerdorf' : ''}</span><h3>${ESC(o.name)}</h3>
      <p class="small"><span class="wk-dot" style="background:${R.farbe || '#999'}"></span>${ESC(R.name || '')}${R.herrscher ? ' · ' + ESC(R.herrscher) : ''}</p>
      ${o.herr ? `<p class="small">♛ Unter der Herrschaft von <b>${ESC(o.herr)}</b>${o.herr_ich ? ' (dir)' : ''}</p>` : ''}
      ${ai ? `<p class="small wk-ausbau">Ausbaustufe <b>${ai.stufe} von 16</b> · ${ESC(ai.name)}${ai.naechste ? ` <span class="wk-ausbau-bar"><i style="width:${Math.round(ai.anteil * 100)}%"></i></span>` : ''}</p>` : ''}
      ${o.spieler ? `<p class="small"><b>${ESC(o.spieler.name)}</b>${o.spieler.ich ? ' (du)' : ''} · geführt von ${ESC(o.spieler.fuehrung || '')}</p>` : ''}
      <p>${ESC(o.text || '')}</p><p class="small">${ESC(gr)}${o.wesen ? ' ' + ESC(o.wesen) : ''}</p>${o.existenz ? `<p class="small wk-ex">${ESC(o.existenz)}</p>` : ''}${o.vorhaben ? `<p class="small wk-vorhaben">🔨 <b>Baut gerade ${ESC(o.vorhaben.name)}</b>${o.vorhaben.stockt ? ' – die Baustelle ruht' : ''}<span class="wk-vh-bar"><span style="width:${Math.round((o.vorhaben.fortschritt || 0) * 100)}%"></span></span></p>` : ''}
      ${bez ? `<p class="small wk-bez">${bez}</p>` : ''}${ev ? `<h4>Gerade jetzt</h4><ul class="small">${ev}</ul>` : ''}`;
    box.hidden = false; box.querySelector('.wk-x').onclick = () => { box.hidden = true; this.sel = null; };
    if (this.aktion) { try { this.aktion(o, box); } catch (e) { console.warn('Karte:', e); } }
    box.querySelectorAll('[data-ort]').forEach((li) => { li.onclick = () => { const z = this.byId.get(li.dataset.ort); if (z) { this.sel = z.id; this.flieg(z.x, z.y, Math.max(this.s, 0.9)); this.karte(z); } }; });
  }
  karteFehde(e) {
    const box = this.el.querySelector('.wk-karte'), a = this.byId.get(e.ort), b = this.byId.get(e.ziel); if (!a || !b) return;
    const now = Date.now() + (this.zeit || 0), std = Math.max(1, Math.round((Date.parse(e.bis) - now) / 3600000)), k = e.krieg;
    const datum = (t) => new Date(t).toLocaleString('de-DE', { weekday: 'short', day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit', timeZone: 'Europe/Berlin' });
    const kTxt = k ? `<p class="small"><b>Stand ${k.siege_a} : ${k.siege_b}</b> für ${ESC(k.a)} · ${k.schlachten} ${k.schlachten === 1 ? 'Schlacht' : 'Schlachten'} geschlagen</p>
      <p class="small muted">Wer zuerst 3 Schlachten gewinnt, entscheidet den Krieg. Spätestens ab ${ESC(datum(k.spaetestens))} Uhr wird Frieden geschlossen – sobald keine Schlacht mehr läuft. Wer für eine Seite kämpft, gibt den Ausschlag – und macht sich Freunde und Feinde.</p>`
      : `<p class="small muted">Ausgetragen wird sie in etwa ${std} Std. Wer vorher für eine Seite kämpft, gibt den Ausschlag – und macht sich Freunde und Feinde. Kämpfen kannst du in dem Ort, für den du eintrittst.</p>`;
    box.innerHTML = `<button class="px-btn icon wk-x" title="Schließen">✕</button><span class="wk-art">${k ? 'Krieg' : 'Fehde'}</span><h3>${ESC(k ? k.a : a.name)} gegen ${ESC(k ? k.b : b.name)}</h3>
      <p>${ESC(e.text)}</p>${kTxt}
      <div class="wk-fehde-seiten"><button class="px-btn" data-o="${ESC(a.id)}">⚔ Für ${ESC(a.name)}</button><button class="px-btn" data-o="${ESC(b.id)}">⚔ Für ${ESC(b.name)}</button></div>`;
    box.hidden = false; box.querySelector('.wk-x').onclick = () => { box.hidden = true; };
    box.querySelectorAll('[data-o]').forEach((bt) => { bt.onclick = () => { const o = this.byId.get(bt.dataset.o); this.sel = o.id; this.flieg(o.x, o.y, Math.max(this.s, 1.2)); this.karte(o); }; });
  }
  karteSpieler(p, pos) {
    const box = this.el.querySelector('.wk-karte'), u = p.unterwegs;
    box.innerHTML = `<button class="px-btn icon wk-x">✕</button><span class="wk-art">${pos.daheim ? 'Zu Hause' : 'Unterwegs'}</span><h3>${ESC(p.name)}${p.ich ? ' (du)' : ''}</h3>
      <p>${ESC(pos.gegend.charAt(0).toUpperCase() + pos.gegend.slice(1))}${u?.titel ? ` – ${ESC(u.titel)}` : ''}.</p>
      <p class="small muted">${pos.daheim ? 'Zu Hause' : pos.live ? `${p.beritten ? 'Reitet' : 'Auf dem Weg'} – Ankunft in ${Math.max(1, Math.round((pos.bis - Date.now() - (this.zeit || 0)) / 60000))} Min.` : u?.reist ? 'Auf dem Weg' : 'Am Ziel'}${p.beritten ? ` · 🐎 Pferde aus dem Stall: ${String(p.tempo || 2).replace('.', ',')}-mal so schnell` : ''}${pos.home ? ` · Heimat: ${ESC(pos.home.name)}` : ''}</p>
      <button class="px-btn wk-folgen">Auf der Karte folgen</button>`;
    box.querySelector('.wk-folgen').onclick = () => { this.folgeName = p.name; this.folgen = false; this.flieg(pos.x, pos.y, Math.max(this.s, 1.4)); setTimeout(() => { this.folgen = 'name'; }, 720); };
    box.hidden = false; box.querySelector('.wk-x').onclick = () => { box.hidden = true; };
  }
  chronik() {
    const box = this.el.querySelector('.wk-chronik'), now = Date.now() + (this.zeit || 0);
    const gs = this.daten.geschichten || [], eine = (g) => `<details class="wk-gesch"${g.laeuft ? '' : ' data-alt'}><summary data-hin="${ESC(g.verlauf[g.verlauf.length - 1]?.ort || g.a)}"><b>${ESC(g.titel)}</b><span>${ESC(g.verlauf[g.verlauf.length - 1]?.text || '')}</span><i class="muted small">${zeitText(now - Date.parse(g.verlauf[g.verlauf.length - 1]?.at))}${g.laeuft ? ' · geht weiter' : ''}</i></summary>${g.verlauf.slice(0, -1).reverse().map((v) => `<p class="small">${ESC(v.text)} <span class="muted">· ${zeitText(now - Date.parse(v.at))}</span></p>`).join('')}</details>`, offen = [...box.querySelectorAll('details[open] b')].map((b) => b.textContent);
    box.innerHTML = '<h4>Was man sich erzählt</h4>' + (gs.length ? gs.map(eine).join('') : '<p class="small muted">Gerade ist es ruhig. Auch das gehört dazu.</p>') + '<h4>Und sonst</h4><ul class="small">' + this.daten.chronik.map((e) => `<li data-ort="${ESC(e.ort || '')}"><span class="wk-ev wk-ev-${ESC(e.art)}"></span>${ESC(e.text)} <span class="muted small">· ${zeitText(now - Date.parse(e.von))}</span></li>`).join('') + '</ul>';
    box.querySelectorAll('details').forEach((d) => { if (offen.includes(d.querySelector('b').textContent)) d.open = true; d.addEventListener('toggle', () => { const o = d.open && this.byId.get(d.querySelector('summary').dataset.hin); if (o && !offen.includes(d.querySelector('b').textContent)) this.flieg(o.x, o.y, Math.max(this.s, 1)); }); });
    box.querySelectorAll('[data-ort]').forEach((li) => { li.onclick = () => { const o = this.byId.get(li.dataset.ort); if (o) { this.sel = o.id; this.flieg(o.x, o.y, Math.max(this.s, 1)); this.karte(o); } }; });
  }
}
function zeitText(ms) { const m = Math.round(ms / 60000); if (m < 2) return 'gerade eben'; if (m < 60) return `vor ${m} Min.`; const h = Math.round(m / 60); if (h < 24) return `vor ${h} Std.`; const d = Math.round(h / 24); return `vor ${d} ${d === 1 ? 'Tag' : 'Tagen'}`; }

/* ───────── Reise im Questfenster: Kartenausschnitt statt Waldweg ───────── */
let reiseCache = null;
export async function reiseDaten(db, frisch = false) {
  if (!frisch && reiseCache && Date.now() - reiseCache.t < 45000) return reiseCache.d;
  const { data } = await db.rpc('welt_karte'); if (!data) return null;
  reiseCache = { t: Date.now(), d: data }; if (!NETZ) await Promise.race([wegeBerechnen(data), new Promise((r) => setTimeout(r, 2500))]); return data;
}
export function reiseZeichner(daten) {
  const me = daten?.spieler?.find((p) => p.ich); if (!me) return null;
  const zeit = daten.jetzt ? Date.parse(daten.jetzt) - Date.now() : 0;
  let pos = spielerPos(me, daten.orte); if (!pos || !pos.unterwegs) return null;
  const jz = jzTest() || jahreszeit(new Date(Date.parse(daten.jetzt) || Date.now()));
  const bilder = new Map(daten.orte.map((o) => [o.id, ortBildJz(o, daten.reiche, jz)])), U = 1.6;
  let crop = null, cx = 0, cy = 0;
  return (c, W, H, t) => {
    pos = spielerPos(me, daten.orte, Date.now() + zeit) || pos;
    if (!crop || Math.hypot(pos.x - cx, pos.y - cy) > 30) {
      cx = pos.x; cy = pos.y;
      const x0 = cx - (W / 2) * U, y0 = cy - (H / 2) * U, buf = zeichneAusschnitt(x0, y0, W, H, U, daten.orte.map((o) => ({ x: o.x, y: o.y, r: ortRadius(o) })), jz);
      crop = { cv: toCanvas(buf, W, H), x0, y0 };
    }
    c.imageSmoothingEnabled = false; c.drawImage(crop.cv, 0, 0);
    const X = (x) => (x - crop.x0) / U, Y = (y) => (y - crop.y0) / U;
    for (const o of daten.orte) { const b = bilder.get(o.id), x = X(o.x), y = Y(o.y), sz = b.S / U; if (x + sz < 0 || y + sz < 0 || x - sz > W || y - sz > H) continue; c.drawImage(b.cv, Math.round(x - sz / 2), Math.round(y - sz / 2), Math.round(sz), Math.round(sz)); c.font = '700 8px "Alegreya Sans", sans-serif'; c.textAlign = 'center'; c.lineWidth = 2; c.strokeStyle = 'rgba(20,14,8,.8)'; c.strokeText(o.name, x, y + b.r / U + 6); c.fillStyle = '#f4ecd8'; c.fillText(o.name, x, y + b.r / U + 6); }
    if (pos.rest) { c.beginPath(); pos.rest.forEach(([x, y], i) => i ? c.lineTo(X(x), Y(y)) : c.moveTo(X(x), Y(y))); c.strokeStyle = 'rgba(255,220,120,.6)'; c.lineWidth = 1; c.setLineDash([2, 3]); c.stroke(); c.setLineDash([]); }
    if (pos.pfad) { c.beginPath(); pos.pfad.forEach(([x, y], i) => i ? c.lineTo(X(x), Y(y)) : c.moveTo(X(x), Y(y))); c.strokeStyle = 'rgba(255,220,120,.9)'; c.lineWidth = 1; c.setLineDash([2, 2]); c.stroke(); c.setLineDash([]); }
    const hx = Math.round(X(pos.x)), hy = Math.round(Y(pos.y));
    c.strokeStyle = `rgba(255,214,90,${0.5 + 0.4 * Math.sin(t / 300)})`; c.lineWidth = 1; c.beginPath(); c.arc(hx, hy - 1, 7, 0, 7); c.stroke();
    c.save(); c.translate(hx, hy - 1); c.scale(pos.richtung || 1, 1); if (me.beritten && pos.live !== false) reiter(c, 0, 0, t, '#3f6a3a'); else figur(c, 0, 0, pos.live === false ? 0 : t, '#3f6a3a'); c.restore();
    c.font = '700 8px "Alegreya Sans", sans-serif'; c.textAlign = 'left'; c.fillStyle = 'rgba(20,14,8,.65)'; c.fillRect(2, H - 12, Math.min(W - 4, c.measureText(pos.gegend).width + 8), 10);
    c.fillStyle = '#f4ecd8'; c.fillText(pos.gegend.charAt(0).toUpperCase() + pos.gegend.slice(1), 6, H - 4);
    return true;
  };
}
