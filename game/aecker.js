// Äcker: Das Feld hat keinen eigenen Bauplatz. Jede Stufe legt ein weiteres Ackerstück an den äußersten Rand des Dorfes.
// Die Stücke schmiegen sich in die freien Flächen zwischen Gebäuden, Wegen, Bächen und Geländestufen; wächst das Dorf, wandern sie mit hinaus.
import * as CORE from './core.js?v=3';
import { PLOTS, PLAZA, LAND, depthScale, WX0, WX1, horizonY } from './world.js?v=25';
import { ringPunkte } from './umfassung.js?v=31';

export const FLUR = 92; // Platznummer des Feldes (wie 90/91 bei den Mauern: kein Bauplatz)
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const hash = (n) => { let x = (n * 2654435761) >>> 0; x ^= x >>> 13; x = Math.imul(x, 1274126177) >>> 0; return (x >>> 0) / 4294967296; };
const YF = 1.7; // Bodenabstände in der Tiefe zählen mehr

function huelle(pts) {
  pts = pts.slice().sort((a, b) => a[0] - b[0] || a[1] - b[1]); const cross = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]), lo = [], up = [];
  for (const p of pts) { while (lo.length >= 2 && cross(lo[lo.length - 2], lo[lo.length - 1], p) <= 0) lo.pop(); lo.push(p); }
  for (const p of pts.slice().reverse()) { while (up.length >= 2 && cross(up[up.length - 2], up[up.length - 1], p) <= 0) up.pop(); up.push(p); }
  up.pop(); lo.pop(); return lo.concat(up);
}
// Abstand zur Dorfhülle: negativ = innen
function zurHuelle(h, x, y) {
  let m = 1e9, innen = false;
  for (let i = 0, j = h.length - 1; i < h.length; j = i++) {
    const [ax, ay] = h[j], [bx, by] = h[i], dx = bx - ax, dy = by - ay, l = dx * dx + dy * dy || 1, t = clamp(((x - ax) * dx + (y - ay) * dy) / l, 0, 1);
    m = Math.min(m, Math.hypot(ax + dx * t - x, ay + dy * t - y)); if ((ay > y) !== (by > y) && x < ((ax - bx) * (y - by)) / (ay - by) + bx) innen = !innen;
  }
  return innen ? -m : m;
}

// Wo liegen die Äcker? nav = Laufraster ohne Felder, haeuser = Gebäude-Bilder, gesperrt = zugewachsene Plätze
// wuensche[k]: eigene Form und Lage für andere Nutzflächen (Obstwiese, Weide, Teich …); findet sich kein Platz, steht dort null
export function ackerPlaetze(nav, haeuser, n, gesperrt = [], wuensche = []) {
  const C = nav.c, cols = nav.cols, rows = nav.rows, zu = new Uint8Array(cols * rows), sperr = (x, y, rx, ry) => { const [a, b] = nav.cell(x - rx, y - ry), [c, d] = nav.cell(x + rx, y + ry); for (let cy = Math.max(0, b); cy <= Math.min(rows - 1, d); cy++) for (let cx = Math.max(0, a); cx <= Math.min(cols - 1, c); cx++) { const [X, Y] = nav.center(cx, cy); if (((X - x) / rx) ** 2 + ((Y - y) / ry) ** 2 <= 1) zu[cy * cols + cx] = 1; } };
  for (let i = 0; i < zu.length; i++) if (nav.cost[i] === Infinity || nav.cost[i] < 0.7) zu[i] = 1;
  { const q = zu.slice(); for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) if (q[y * cols + x]) for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + a, Y = y + b; if (X >= 0 && Y >= 0 && X < cols && Y < rows) zu[Y * cols + X] = 1; } }
  for (const p of gesperrt) sperr(p.x, p.y - 4, p.rad * 1.15, p.rad * 0.6);
  for (const [tx, ty, ts] of LAND.TREES || []) sperr(tx, ty, ts * 0.3, ts * 0.14);
  sperr(PLAZA.x, PLAZA.y, 52, 24);
  if (nav.mauer) for (const w of nav.mauer === 'steinmauer' ? ['innen', 'aussen'] : ['aussen']) for (const q of ringPunkte(w)) sperr(q[0], q[1], 6, 5); // auch in den Toröffnungen
  // Was Häuser verdecken, und die Flächen direkt vor ihren Türen
  const verdeckt = new Uint8Array(cols * rows), pts = [];
  for (const s of haeuser) {
    const b = s.y + s.h; for (let y = s.y + 4; y < b; y += C) for (let x = s.x; x < s.x + s.w; x += C) { const [cx, cy] = nav.cell(x, y); if (cx >= 0 && cy >= 0 && cx < cols && cy < rows) { const i = (Math.min(s.h - 1, Math.floor(y - s.y)) * s.w + Math.min(s.w - 1, Math.floor(x - s.x))) * 4 + 3; if (s.data[i]) verdeckt[cy * cols + cx] = 1; } }
    sperr(s.x + s.w / 2, b, s.w * 0.56, 9);
    for (const [ox, oy] of [[0, -12], [s.w, -12], [0, 4], [s.w, 4]]) pts.push([s.x + ox, (b + oy) * YF]);
  }
  pts.push([PLAZA.x - 30, (PLAZA.y - 12) * YF], [PLAZA.x + 30, (PLAZA.y - 12) * YF], [PLAZA.x, (PLAZA.y + 16) * YF]);
  // Was hinter einer Mauer liegt, sieht man nicht; und draußen heißt: vor der innersten Mauer
  let innenRing = null; if (wuensche.length && nav.mauer) { for (const w of nav.mauer === 'steinmauer' ? ['innen', 'aussen'] : ['aussen']) { const R = ringPunkte(w); innenRing ??= R; for (const q of R) for (let d = 0; d < 26; d += C) { const [cx, cy] = nav.cell(q[0], q[1] - d); if (cx >= 0 && cy >= 0 && cx < cols && cy < rows) verdeckt[cy * cols + cx] = 1; } } }
  const drinnen = (x, y) => { let c = false; for (let i = 0, j = innenRing.length - 1; i < innenRing.length; j = i++) { const a = innenRing[i], b = innenRing[j]; if ((a[1] > y) !== (b[1] > y) && x < ((b[0] - a[0]) * (y - a[1])) / (b[1] - a[1]) + a[0]) c = !c; } return c; };
  const H = huelle(pts), frei = PLOTS.filter((p) => p.id < 90 && !haeuser.some((s) => s.plotId === p.id)), out = [];
  const inForm = (f, x, y) => { const v = (y - f.y) / f.h; if (v < -0.5 || v > 0.5) return false; const u = (x - f.x - f.sch * (y - f.y)) / f.w; return Math.abs(u) <= 0.5; };
  // Zusammenhängendes freies Stück innerhalb einer Form, vom Mittelpunkt aus: nie über Mauer, Weg oder Bach hinweg
  const marke = new Int32Array(cols * rows); let lauf = 0;
  const stueck = (f, cx, cy, tu) => { const st = [cy * cols + cx]; lauf++; marke[st[0]] = lauf; while (st.length) { const i = st.pop(), x = i % cols, y = (i / cols) | 0; tu(i); for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + a, Y = y + b, j = Y * cols + X; if (X < 0 || Y < 0 || X >= cols || Y >= rows || marke[j] === lauf || zu[j]) continue; const [wx, wy] = nav.center(X, Y); if (!inForm(f, wx, wy)) continue; marke[j] = lauf; st.push(j); } } };
  for (let k = 0; k < n; k++) {
    const wu = wuensche[k]; let best = null;
    for (let y = nav.y0 + 14; y < nav.y0 + rows * C - 8; y += 5) for (let x = WX0 + 74; x < WX1 - 84; x += 8) {
      const [cx, cy] = nav.cell(x, y); if (cx < 0 || cy < 0 || cx >= cols || cy >= rows || zu[cy * cols + cx]) continue;
      const sd = zurHuelle(H, x, y * YF); if (sd > 230 || sd < (wu ? (innenRing ? -400 : wu.min ?? -40) : -70)) continue;
      const s = depthScale(Math.min(540, y)), t = hash(Math.round(x / 8) * 131 + Math.round(y / 5) * 17 + k * 977), sch = clamp((x - 480) / 900, -0.6, 0.6) * -1;
      const grund = (wu && innenRing ? (drinnen(x, y) ? 90 : 0) + Math.max(0, sd) * 0.3 + Math.max(0, -sd) * 0.1 : Math.abs(sd - 16) * (sd < 0 ? 1.1 : 0.55)) + t * 5 + (wu?.wert ? wu.wert(x, y, sd) : 0); if (best && grund - 52 > best.c) continue;
      for (const [W, Hh] of wu?.formen || [[150, 46], [118, 54], [176, 38], [104, 36]]) {
        const f = { x, y, w: W * s, h: Hh * s, sch }; let g = 0, v = 0;
        stueck(f, cx, cy, (i) => { g++; if (verdeckt[i]) v++; });
        const voll = Math.min(1, g * C * C / (f.w * f.h)); if (voll < (wu?.voll || 0.58)) continue;
        let c = grund + (1 - voll) * 34 + (v / Math.max(1, g)) * 130 - Math.min(700, g / (s * s)) * 0.075 + Math.max(0, 500 - y) * 0.09;
        for (const p of frei) if (Math.abs(p.x - x) < f.w / 2 + p.rad * 0.6 && Math.abs(p.y - y) < f.h / 2 + p.rad * 0.3) c += p.id <= 23 ? 16 : 7; // freie Bauplätze lieber frei lassen
        if (!wu && out.length) c += Math.min(...out.map((o) => Math.hypot(o.x - x, (o.y - y) * YF))) * 0.1; // Felder liegen gern beisammen
        if (!best || c < best.c) best = { c, f, cx, cy };
      }
    }
    if (!best) { if (wu) { out.push(null); continue; } break; }
    const f = best.f, maske = new Map(), [c0, r0] = nav.cell(f.x - f.w / 2 - 14, f.y - f.h / 2 - 3), [c1, r1] = nav.cell(f.x + f.w / 2 + 14, f.y + f.h / 2 + 3);
    f.frei = (X, Y) => { const gx = (X - nav.x0) / C - 0.5, gy = (Y - nav.y0) / C - 0.5, ix = Math.floor(gx), iy = Math.floor(gy), fx = gx - ix, fy = gy - iy, q = (a, b) => maske.get((iy + b) * cols + ix + a) ? 1 : 0; return (q(0, 0) * (1 - fx) + q(1, 0) * fx) * (1 - fy) + (q(0, 1) * (1 - fx) + q(1, 1) * fx) * fy > 0.5; };
    stueck({ ...f, w: f.w + 20, h: f.h + 8 }, best.cx, best.cy, (i) => maske.set(i, 1));
    out.push(f);
    for (let cy = r0 - 1; cy <= r1 + 1; cy++) for (let cx = c0 - 1; cx <= c1 + 1; cx++) { if (cx < 0 || cy < 0 || cx >= cols || cy >= rows) continue; const [X, Y] = nav.center(cx, cy), g = { ...f, w: f.w + 9, h: f.h + 5 }; if (inForm(g, X, Y)) zu[cy * cols + cx] = 1; } // schmaler Rain zwischen den Stücken
  }
  return out;
}

// Fruchtfolge: [Name, Frühling, Sommer, Herbst] je [unten, oben, Höhe, Dichte]
const FRUCHT = [
  [['#6f9a48', '#8fbc5a', 2, 0.65], ['#c08f3c', '#ecc968', 5, 1], ['#a8905a', '#c8ad6a', 1, 0.7]],   // Weizen
  [['#5d8a3e', '#7cab4e', 1, 0.5], ['#3f7a34', '#7fb255', 3, 0.8], ['#4c7c38', '#86ad52', 3, 0.75]],  // Kohl und Rüben
  [['#7a9c4e', '#9cc062', 2, 0.6], ['#a89a58', '#d6cc8c', 4, 1], ['#9c8a5c', '#bcaa74', 1, 0.6]],     // Hafer
  [['#5f9448', '#86b85e', 2, 0.6], ['#4a7f46', '#7c9ad8', 4, 0.9], ['#8c8452', '#b0a468', 2, 0.5]],   // Flachs, blüht blau
  [['#5c8c40', '#8cb658', 2, 0.8], ['#568c3c', '#c88a9c', 2, 0.85], ['#5e8a40', '#8aa850', 2, 0.8]],  // Brache mit Klee
  [['#6a9446', '#94be5c', 2, 0.6], ['#477c36', '#86b04a', 5, 0.8], ['#7a8240', '#a89a4c', 4, 0.6]],   // Bohnen an Stangen
];
// Ein Ackerstück malen. anteil < 1: wird gerade angelegt (von einer Seite her umgepflügt, noch nichts gesät)
export function ackerBild(f, k, { anteil = 1, zaun = false } = {}) {
  const S = CORE.S, rand = 8, x0 = Math.round(f.x - f.w / 2 - 14), y0 = Math.round(f.y - f.h / 2 - rand), w = Math.round(f.w + 28), h = Math.round(f.h + rand + 4);
  const data = new Uint8ClampedArray(w * h * 4), LI = new Map(), lit = (hx, q) => { const key = hx + q; let v = LI.get(key); if (!v) { const c = CORE.mul(CORE.hex(hx), CORE.add(CORE.AMB, CORE.sc(CORE.LIGHT, q))); LI.set(key, (v = c.map((z) => clamp(z, 0, 1) * 255))); } return v; };
  const set = (x, y, c, a = 255) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= w || y >= h) return; const i = (y * w + x) * 4; data[i] = c[0]; data[i + 1] = c[1]; data[i + 2] = c[2]; data[i + 3] = a; };
  const jz = S.groundSnow ? 'winter' : S.particles === 'petals' ? 'fruehling' : S.particles === 'leaves' ? 'herbst' : 'sommer', N = (a, b) => CORE.N4.noise(a, b), sand = LAND.id === 'insel';
  const drin = new Uint8Array(w * h), punkte = [], bau = anteil < 1;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const X = x0 + x, Y = y0 + y, v = (Y - f.y) / f.h, krumm = (N(X * 0.05 + k * 9, Y * (f.natur ? 0.075 : 0.05)) - 0.5) * (f.natur ? 26 : 7), u = (X - f.x - f.sch * (Y - f.y) + krumm) / f.w, ob = (N(X * 0.045 + 40, k * 5) - 0.5) * (f.natur ? 0.4 : 0.16);
    if (v < -0.5 + ob || v > 0.47 + ob || Math.abs(u) > 0.5 || (Math.abs(u) > 0.47 && Math.abs(v) > 0.4) || (f.natur && ((u / 0.53) ** 6 + (v / 0.53) ** 6 > 1))) continue;
    if (f.natur && Math.min(X - WX0, WX1 - X) < 34 + N(Y * 0.07, k * 3 + 1) * 42) continue;
    if (!f.frei(X, Y) || (bau && u + 0.5 > anteil)) continue;
    drin[y * w + x] = 1;
  }
  const d = (x, y) => x >= 0 && y >= 0 && x < w && y < h && drin[y * w + x];
  const quer = k % 3 === 1, [fu, fo, hoch, dicht] = FRUCHT[k % FRUCHT.length][jz === 'fruehling' ? 0 : jz === 'sommer' ? 1 : 2];
  // Furchen: quer zum Hang oder in die Tiefe laufend, je Stück anders
  const reihe = (X, Y) => quer ? Math.round(Y) + Math.round(Math.sin(X * 0.03 + k) * 1.2) : Math.round((X - f.x - f.sch * 1.6 * (Y - f.y)) / (0.86 + (Y - f.y) / f.h * 0.28)) + 3000;
  const bluete = jz === 'sommer' && (k % 6 === 3 || k % 6 === 4); // Flachs und Klee blühen nur getupft
  const abstand = quer ? 3 : 4;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (d(x, y)) {
    const X = x0 + x, Y = y0 + y, n = N(X * 0.7, Y * 1.1), r = ((reihe(X, Y) % abstand) + abstand) % abstand, furche = r === 0, kante = !d(x - 1, y) || !d(x + 1, y) || !d(x, y - 1) || !d(x, y + 1);
    if (jz === 'winter') set(x, y, kante ? lit('#b8c2cc', 0.85) : furche ? lit(n > 0.45 ? '#7c6a5a' : '#a8a4a4', 0.75) : lit(n > 0.75 ? '#d4dae2' : '#e8edf3', 0.92));
    else set(x, y, kante ? lit(sand ? '#8a6a44' : '#5c4a2a', 0.62) : lit(furche ? (sand ? '#6a4630' : '#4a3220') : n > 0.6 ? (sand ? '#a87a50' : '#7a5634') : (sand ? '#946a44' : '#6a4a2e'), furche ? 0.55 : 0.78));
    if (!kante) punkte.push([X, Y]);
  }
  // Pflanzen auf den Rücken zwischen den Furchen; hinten zuerst, damit vordere davorstehen
  if (jz !== 'winter' && !bau) for (let y = 1; y < h; y++) for (let x = 0; x < w; x++) {
    if (!d(x, y) || !d(x, y + 1) || !d(x - 1, y) || !d(x + 1, y)) continue; const X = x0 + x, Y = y0 + y, r = ((reihe(X, Y) % abstand) + abstand) % abstand, n = N(X * 1.7 + k * 3, Y * 2.3);
    if (r === 0 || (quer ? r !== 1 : y % 2) || n > 0.25 + dicht * 0.75) continue;
    const H = Math.max(1, Math.round(hoch * (0.75 + (Y - f.y) / f.h * 0.5) * (0.8 + n * 0.5)));
    for (let q = 0; q < H; q++) set(x, y - q, lit(q >= H - 1 ? (bluete && n > 0.42 ? '#7aa552' : fo) : fu, q >= H - 1 ? 1 : 0.68 + q * 0.07));
    if (k % 6 === 1 && hoch > 2 && x % 4 === 0) { set(x - 1, y - 1, lit(fo, 0.9)); set(x + 1, y - 1, lit(fu, 0.8)); }
  }
  // Herbst: Garben auf den Kornfeldern; Frühjahr: eine Karre Mist; Bau: Pflug am Rand
  const mitte = (q, r) => { const c = punkte.filter(([X, Y]) => Math.abs((X - f.x) / f.w - q) < 0.1 && Math.abs((Y - f.y) / f.h - r) < 0.18); return c.length ? c[c.length >> 1] : null; };
  if (!bau && jz === 'herbst' && (k % 6 === 0 || k % 6 === 2)) for (const q of [-0.3, -0.05, 0.22]) { const m = mitte(q, (q * 7 % 1) * 0.2); if (!m) continue; const gx = m[0] - x0, gy = m[1] - y0; for (let yy = 0; yy < 7; yy++) { const b = yy < 2 ? 2 : yy === 3 ? 1 : 2 + (yy > 4 ? 1 : 0); for (let xx = -b; xx <= b; xx++) set(gx + xx, gy - 6 + yy, lit(yy < 2 ? '#f0d684' : yy === 3 ? '#8a6a30' : '#cda858', xx > 0 ? 0.72 : 1)); } }
  // Flechtzaun vorn (ganz herum, wenn die Bewohner einen Zaun gebaut haben), sonst nur ein paar Pfähle und Feldsteine
  const Hz = lit('#6b4a2e', 0.9), Hd = lit('#4c3422', 0.75), Hh = lit('#8a6440', 1);
  for (let x = 0; x < w; x++) {
    let yu = -1, yo = -1; for (let y = h - 1; y >= 0; y--) if (d(x, y)) { if (yu < 0) yu = y; yo = y; } if (yu < 0) continue;
    if (!bau && (zaun || (k % 2 === 0 && x > w * 0.12 && x < w * 0.56))) { if (x % 7 === 0) for (let q = 0; q < 5; q++) set(x, yu + 1 - q, q === 4 ? Hh : Hd); else { set(x, yu - 2, x % 7 < 4 ? Hh : Hz); set(x, yu, x % 7 < 4 ? Hz : Hh); } }
    if (!bau && zaun && x % 7 === 0) for (let q = 0; q < 4; q++) set(x, yo + 1 - q, Hd); else if (!bau && zaun) set(x, yo - 1, Hz);
    if (k % 2 && hash(x * 7 + k * 91) > 0.93) { const st = lit(jz === 'winter' ? '#dfe5ec' : '#8a8e90', 0.95), sd = lit('#5c6064', 0.7); set(x, yu + 1, sd); set(x + 1, yu + 1, sd); set(x, yu, st); set(x + 1, yu, st); }
  }
  // Vogelscheuche auf jedem dritten Stück
  if (!bau && k % 3 === 2) { const m = mitte(0.18, 0); if (m) { const X = m[0] - x0, Y = m[1] - y0; for (let q = 0; q < 12; q++) set(X, Y - q, Hd); for (let q = -4; q <= 4; q++) set(X + q, Y - 8, Hd); for (let yy = 0; yy < 5; yy++) for (let xx = -2; xx <= 2; xx++) set(X + xx, Y - 8 + yy, lit('#7c4c40', xx > 0 ? 0.65 : 0.9)); for (let yy = 0; yy < 3; yy++) for (let xx = -1; xx <= 1; xx++) set(X + xx, Y - 12 + yy, lit('#d4bc84', 0.95)); for (let xx = -3; xx <= 3; xx++) set(X + xx, Y - 13, lit('#4a3424', 0.9)); for (let xx = -1; xx <= 1; xx++) set(X + xx, Y - 14, lit('#5a4030', 0.9)); } }
  // engster Ausschnitt, damit Antippen und Arbeiten genau auf dem Acker liegen
  const r = Math.random, sprite = { type: 'feld', plotId: FLUR, nr: k, x: x0, y: y0, w, h, data, acker: true, neu: bau, info: { chimneys: [], windows: [], forge: null }, mitte: [f.x, f.y], drin: (X, Y) => !!d(Math.round(X - x0), Math.round(Y - y0)) };
  sprite.punkt = () => punkte.length ? punkte[Math.floor(r() * punkte.length)] : [f.x, f.y];
  return sprite;
}

// Umriss einer Nutzfläche als Maske (krumme Ränder, nie über Wege, Mauern oder Bäche); rund: Teich
export function flaechenMaske(f, rund = false) {
  const N = CORE.N4.noise, x0 = Math.round(f.x - f.w / 2 - 12), y0 = Math.round(f.y - f.h / 2 - 3), w = Math.round(f.w + 24), h = Math.round(f.h + 6), m = new Uint8Array(w * h), pk = [];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const X = x0 + x, Y = y0 + y, v = (Y - f.y) / f.h, u = (X - f.x - f.sch * (Y - f.y)) / f.w; const r = (N(X * 0.05, Y * 0.08) - 0.5) * 0.16; if ((rund ? Math.hypot(u, v) > 0.5 : Math.max(Math.abs(u), Math.abs(v)) > 0.49 + r - (Math.abs(u) > 0.4 && Math.abs(v) > 0.34 ? 0.07 : 0)) || !f.frei(X, Y)) continue; m[y * w + x] = 1; pk.push(y * w + x); }
  // nur der genutzte Ausschnitt
  let a = w, b = h, c = 0, d = 0; for (const i of pk) { const x = i % w, y = (i / w) | 0; a = Math.min(a, x); c = Math.max(c, x); b = Math.min(b, y); d = Math.max(d, y); } if (!pk.length) return null;
  const W = c - a + 1, Hh = d - b + 1, mm = new Uint8Array(W * Hh); for (const i of pk) mm[(((i / w) | 0) - b) * W + (i % w) - a] = 1;
  const o = { x: x0 + a, y: y0 + b, w: W, h: Hh, maske: mm }; o.drin = (X, Y) => { const x = Math.round(X - o.x), y = Math.round(Y - o.y); return x >= 0 && y >= 0 && x < W && y < Hh && !!mm[y * W + x]; };
  const innen = pk.filter((i) => { const x = i % w - a, y = ((i / w) | 0) - b; return x > 7 && x < W - 8 && y > 4 && y < Hh - 3; }); o.punkt = () => { const i = innen.length ? innen[Math.floor(Math.random() * innen.length)] : pk[pk.length >> 1]; return [x0 + i % w, y0 + ((i / w) | 0)]; }; return o;
}
