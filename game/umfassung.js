// Stadtbefestigung wie im Mittelalter: die Steinmauer schützt innen den Stadtkern (Bauplätze 1–23), die Palisade außen auch die Vorstadt.
// Vor der Palisade liegen Höfe und Felder. Ohne Steinmauer umgibt die Palisade alles.
// Alle Punkte sind Bodenpunkte im Bild; die Stücke werden nach ihrem Fußpunkt zwischen die Gebäude sortiert.
import { PLOTS, ROADS, PLAZA, LAND, depthScale, W, H, WX0, WX1, horizonY } from './world.js?v=25';
import * as CORE from './core.js?v=3';
import { wegeUnten, QUERGASSEN } from './unten_wege.js?v=4';

function huelle(pts) {
  pts = pts.slice().sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const cross = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
  const lo = [], up = [];
  for (const p of pts) { while (lo.length >= 2 && cross(lo[lo.length - 2], lo[lo.length - 1], p) <= 0) lo.pop(); lo.push(p); }
  for (let i = pts.length - 1; i >= 0; i--) { const p = pts[i]; while (up.length >= 2 && cross(up[up.length - 2], up[up.length - 1], p) <= 0) up.pop(); up.push(p); }
  up.pop(); lo.pop(); return lo.concat(up);
}
function chaikin(p, n = 3) { for (let it = 0; it < n; it++) { const o = []; for (let i = 0; i < p.length; i++) { const a = p[i], b = p[(i + 1) % p.length]; o.push([a[0] * 0.75 + b[0] * 0.25, a[1] * 0.75 + b[1] * 0.25], [a[0] * 0.25 + b[0] * 0.75, a[1] * 0.25 + b[1] * 0.75]); } p = o; } return p; }
function segDist(px, py, a, b) { const dx = b[0] - a[0], dy = b[1] - a[1], l = dx * dx + dy * dy; let t = l ? ((px - a[0]) * dx + (py - a[1]) * dy) / l : 0; t = Math.max(0, Math.min(1, t)); return Math.hypot(a[0] + dx * t - px, a[1] + dy * t - py); }

const KERN_BIS = 23, istKern = (p) => p.id <= KERN_BIS, istReihe = (p) => (p.id >= 24 && p.id <= 47) || (p.id >= 64 && p.id <= 68);
// Ganz außen vor der Palisade: nur die Hof- und Feldplätze am Bildrand (48, 50, 52 … 62, 69, 71)
export const istAussen = (id) => (id >= 48 && id <= 62 && id % 2 === 0) || id === 69 || id === 71;
const istVorstadt = (p) => p.id > KERN_BIS && p.id < 90 && !istAussen(p.id);
const caches = {};
// welche: 'innen' = Stadtkern, 'aussen' = Kern und freigeschaltete Vorstadt
export function ringPunkte(welche) {
  const pl = PLOTS.filter((p) => istKern(p) || (welche === 'aussen' && istVorstadt(p))).map((p) => p.o ? { ...p, x: p.o.x, y: p.o.y } : p); // verlegte Plätze (gemaltes Dorf) verschieben die Mauer nicht
  const key = LAND.id + '|' + pl.length + '|' + pl.reduce((s, p) => s + p.x * 3 + p.y, 0);
  if (caches[welche]?.key === key) return caches[welche].pts;
  const aus = welche === 'aussen', roh = [];
  for (const p of pl) { const r = p.rad * (aus ? 1.2 : 1.12) + (aus ? (istKern(p) ? 24 : 12) : 8); for (let k = 0; k < 14; k++) { const a = (k / 14) * Math.PI * 2; roh.push([p.x + Math.cos(a) * (p.y > H ? (Math.cos(a) < 0 ? p.rad * 0.9 + 5 : p.rad * 1.2 + (p.x > W ? 32 : 12)) : r), p.y + (Math.sin(a) > 0 ? Math.sin(a) * (istKern(p) ? r * 0.5 : p.y > H ? Math.min(46, H + 372 - p.y) : r * 0.6) : Math.sin(a) * r * 0.66)]); } }
  roh.push([PLAZA.x, PLAZA.y]);
  const ring = chaikin(huelle(roh), 3);
  let pts = []; for (let i = 0; i < ring.length; i++) { const a = ring[i], b = ring[(i + 1) % ring.length], L = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.max(1, Math.round(L)); for (let k = 0; k < n; k++) pts.push([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n]); }
  // neben den Vorstadtreihen läuft die Palisade senkrecht in der Lücke zwischen Häusern und äußeren Feldern
  if (aus && pl.some((p) => p.y > H)) pts = pts.map(([x, y]) => { let t = Math.max(0, Math.min(1, (y - 470) / 95)); t = t * t * (3 - 2 * t); return [Math.max(-215 + 129 * t, Math.min(W + 215 - 103 * t, x)), y]; });
  // hinten nie in den Himmel oder tief in den Wald; an Geländestufen läuft die Mauer oben auf der Kante
  const dy = pts.map(([x, y]) => {
    let z = Math.max(y, horizonY(x) + (aus ? 7 : 13));
    for (const f of LAND.FORESTS) if (x >= f.x0 && x <= f.x1 && z >= f.top(x) && z < f.bottom(x) + 3 && f.bottom(x) + 3 - z < 45) z = f.bottom(x) + 3;
    for (const f of LAND.face(x)) if (z > f.top - 2 && z < f.bot + 3) z = z < f.top + f.h * 0.75 || f.h > 24 ? f.top - 2 : f.bot + 3;
    return z - y;
  });
  const N = pts.length, R = 7;
  pts = pts.map(([x, y], i) => { let s = 0; for (let k = -R; k <= R; k++) s += dy[(i + k + N) % N]; return [x, y + s / (2 * R + 1)]; });
  // gleichmäßig alle 3 Pixel (nach der Verschiebung neu abgetastet)
  const q = []; let rest = 0; for (let i = 0; i < N; i++) { const a = pts[i], b = pts[(i + 1) % N], L = Math.hypot(b[0] - a[0], b[1] - a[1]); let t = rest; while (t < L) { q.push([a[0] + (b[0] - a[0]) * t / L, a[1] + (b[1] - a[1]) * t / L]); t += 3; } rest = t - L; }
  pts = q;
  const n = pts.length, cy = pts.reduce((s, p) => s + p[1], 0) / n;
  pts.forEach((p, i) => { p.hinten = p[1] < cy; p.wasser = LAND.onStream(p[0], p[1], 0); const a = pts[(i - 2 + n) % n], b = pts[(i + 2) % n]; p.quer = Math.abs(b[0] - a[0]) > Math.abs(b[1] - a[1]) * 0.8; });
  // Tore: ein Torhaus je Stelle, an der ein Weg den Ring kreuzt
  const wege = [...ROADS.map((r) => r.pts), ...wegeUnten(ROADS, H, 380).map((w) => w.pts), ...(aus ? QUERGASSEN.filter((g) => pl.some((p) => istReihe(p) && Math.abs(p.y + 14 - H - g) < 9)).map((g) => [[WX0, H + g], [WX1, H + g]]) : [])], nah = pts.map((p) => { let d = 99; for (const w of wege) for (let i = 1; i < w.length; i++) d = Math.min(d, segDist(p[0], p[1], w[i - 1], w[i])); return d; });
  const tore = []; for (let i = 0; i < n; i++) { if (nah[i] > 4) continue; let j = i; for (let k = -6; k <= 6; k++) if (nah[(i + k + n) % n] < nah[j]) j = (i + k + n) % n; if (j !== i) continue; if (tore.some((t) => Math.min(Math.abs(t - i), n - Math.abs(t - i)) < 14)) continue; tore.push(i); }
  for (const t of tore) { const s = depthScale(pts[t][1]), br = Math.round((pts[t].quer ? 5.5 : 4) * s); for (let k = -br; k <= br; k++) pts[(t + k + n) % n].tor = true; pts[(t - br + n) % n].torEnde = (t + br) % n; pts[(t + br) % n].torEnde = (t - br + n) % n; }
  // Türme in gleichen Abständen, nicht neben Toren oder im Wasser
  const ab = aus ? 46 : 34; for (let i = 0; i < n; i += ab) { let frei = true; for (let k = -7; k <= 7; k++) { const p = pts[(i + k + n) % n]; if (p.tor || p.wasser) frei = false; } if (frei) pts[i].turm = true; }
  caches[welche] = { key, pts }; return pts;
}
// Der Ring, der verteidigt wird: Steinmauer, sonst Palisade
export const umfassungPunkte = (mauer) => ringPunkte(mauer === 'steinmauer' ? 'innen' : 'aussen');
export const mauerHoehe = (stein, y, i) => Math.round((stein ? 17 : 13 + (i % 2)) * depthScale(y));

// Farben im Licht der Tageszeit
let farbKey = '', F = null;
function farben() {
  const key = CORE.LIGHT.join() + CORE.AMB.join() + !!CORE.S.groundSnow; if (key === farbKey) return F; farbKey = key;
  const f = (h, k = 0.6) => { const v = CORE.mul(CORE.hex(h), CORE.add(CORE.AMB, CORE.sc(CORE.LIGHT, k))); return `rgb(${v.map((q) => Math.round(Math.min(1, q) * 255)).join()})`; };
  F = { schnee: CORE.S.groundSnow ? f('#f0f3f6', 0.8) : null, stein: [f('#8d877b'), f('#a19b8d'), f('#7a756a')], fuge: f('#57524a'), kante: f('#b9b3a4', 0.75), dunkel: f('#46423c'), schatten: 'rgba(18,20,14,.32)',
    holz: [f('#7a5836'), f('#684a2c'), f('#876540')], spitze: f('#b08a58', 0.75), balken: f('#4c3520'), tor: f('#3a2818'), bohle: f('#6b4a2c'), dach: [f('#8a4e32'), f('#a5623e'), f('#6e3c28')], stroh: [f('#a88850'), f('#c4a466'), f('#86683c')], fenster: CORE.T.body === 'moon' ? '#ffcf74' : f('#241c16'), moos: f('#5e7a3a') };
  return F;
}
const B = (c, col, x, y, w, h) => { c.fillStyle = col; c.fillRect(Math.round(x), Math.round(y), Math.max(1, Math.round(w)), Math.max(1, Math.round(h))); };
const steinflaeche = (c, x, y, w, h, saat = 0) => {
  const f = farben(); x = Math.round(x); y = Math.round(y); w = Math.round(w); h = Math.round(h);
  for (let r = 0; r * 3 < h; r++) for (let xx = x - ((r % 2) * 3); xx < x + w; xx += 6) { const a = Math.max(x, xx), b = Math.min(x + w, xx + 6); if (b <= a) continue; const z = Math.abs((xx * 31 + (r + saat) * 57) % 7); B(c, f.stein[z < 3 ? 0 : z < 5 ? 1 : 2], a, y + r * 3, b - a, Math.min(3, h - r * 3)); if (xx > x) B(c, f.fuge, xx, y + r * 3, 1, Math.min(2, h - r * 3)); }
};
function steinTurm(c, x, y, s, dach) {
  const f = farben(), w = Math.round(13 * s), h = Math.round(26 * s), X = Math.round(x - w / 2), Y = Math.round(y - h) + 2;
  B(c, f.schatten, X + 1, y + 1, w + 3, 3); steinflaeche(c, X, Y, w, h, 3);
  B(c, 'rgba(255,245,215,.13)', X, Y, w * 0.3, h); B(c, 'rgba(12,14,24,.22)', X + w * 0.7, Y, w * 0.3, h);
  B(c, f.dunkel, X + w / 2 - 1, Y + h * 0.42, 2, 4 * s); B(c, f.kante, X - 1, Y - 1, w + 2, 2);
  if (dach) { const dh = Math.round(12 * s); for (let k = 0; k < dh; k++) { const hw = (w / 2 + 2) * (k + 1) / dh; B(c, f.schnee && k < dh * 0.7 ? f.schnee : f.dach[k % 3 === 2 ? 2 : 0], x - hw, Y - dh + k, hw * 2, 1); B(c, f.schnee && k < dh * 0.7 ? f.schnee : f.dach[1], x - hw, Y - dh + k, hw * 0.8, 1); } }
  else { for (let k = 0; k <= w; k += 4) B(c, f.stein[1], X - 1 + k, Y - 3 * s, 2, 3 * s); if (f.schnee) B(c, f.schnee, X - 1, Y - 1, w + 2, 1); }
}
function holzTurm(c, x, y, s) {
  const f = farben(), w = Math.round(12 * s), h = Math.round(22 * s), X = Math.round(x - w / 2), Y = Math.round(y - h);
  B(c, f.schatten, X, y, w + 3, 2); for (let k = 0; k < w; k += 2) { B(c, f.holz[(k / 2) % 3], X + k, Y + 4 * s, 2, h - 4 * s + 1); }
  B(c, f.balken, X, Y + h * 0.6, w, 1); B(c, f.balken, X - 1, Y + 4 * s, w + 2, 2); B(c, f.balken, X, Y - 3 * s, 1, 8 * s); B(c, f.balken, X + w - 1, Y - 3 * s, 1, 8 * s);
  const dh = Math.round(8 * s); for (let k = 0; k < dh; k++) { const hw = (w / 2 + 3) * (k + 1) / dh; B(c, f.schnee || f.stroh[k % 3 === 2 ? 2 : 0], x - hw, Y - 3 * s - dh + k, hw * 2, 1); B(c, f.schnee || f.stroh[1], x - hw, Y - 3 * s - dh + k, hw * 0.7, 1); }
}
// Torhaus: zwei Türme, dazwischen Durchfahrt mit Wehrgang und Dach. Seitliche Tore (Mauer läuft in die Tiefe) bekommen einen schrägen Wehrgang.
function torhaus(c, a, b, stein) {
  const f = farben(); if (a[1] > b[1]) [a, b] = [b, a];
  const quer = Math.abs(a[0] - b[0]) > Math.abs(a[1] - b[1]) * 0.8, s = depthScale((a[1] + b[1]) / 2), turm = stein ? (p) => steinTurm(c, p[0], p[1], depthScale(p[1]) * 1.08, true) : (p) => holzTurm(c, p[0], p[1], depthScale(p[1]));
  turm(a);
  const h = Math.round((stein ? 22 : 17) * s), d = Math.round((stein ? 8 : 5) * s), l = a[0] < b[0] ? a : b, r = l === a ? b : a, n = Math.max(1, Math.round(Math.max(Math.abs(b[0] - a[0]), Math.abs(b[1] - a[1]))));
  if (quer) {
    const y = Math.max(a[1], b[1]), w = r[0] - l[0];
    const oben = Math.round((h - d) * 0.42); B(c, f.tor, l[0], y - h + d, w, oben); B(c, 'rgba(24,16,8,.38)', l[0], y - h + d + oben, w, h - d - oben + 1);
    // geöffnete Torflügel links und rechts
    const fl = Math.max(2, Math.round(w * 0.13)), in0 = 6.5 * s; for (const X of [l[0] + in0, r[0] - in0 - fl]) { B(c, f.bohle, X, y - h + d + 1, fl, h - d); B(c, f.balken, X, y - (h - d) * 0.5, fl, 1); }
  }
  for (let k = 0; k <= n; k++) {
    const x = l[0] + (r[0] - l[0]) * k / n, y = quer ? Math.max(a[1], b[1]) : l[1] + (r[1] - l[1]) * k / n, w = quer ? 1 : Math.max(3, 5 * s);
    B(c, stein ? f.stein[(k >> 2) % 3] : f.holz[(k >> 1) % 3], x - (quer ? 0 : w / 2), y - h, w, d);
    if (stein ? k % 4 < 2 : k % 3 === 0) B(c, stein ? f.kante : f.spitze, x - (quer ? 0 : w / 2), y - h - 2, w, 2); else B(c, f.schnee || f.balken, x - (quer ? 0 : w / 2), y - h, w, 1);
  }
  turm(b);
}

// art: 'palisade' | 'steinmauer'; anteil: 0..1 (Baustelle); yVon/yBis: nur Stücke mit Fußpunkt in diesem Bereich
export function zeichneUmfassung(c, art, anteil = 1, yVon = -Infinity, yBis = Infinity, welche = null) {
  const stein = art === 'steinmauer', pts = ringPunkte(welche || (stein ? 'innen' : 'aussen')), N = pts.length, n = Math.floor(N * Math.max(0, Math.min(1, anteil))), f = farben();
  const list = []; for (let i = 0; i < n; i++) { const p = pts[i]; if (p[1] >= yVon && p[1] < yBis && p[0] > WX0 && p[0] < WX1) list.push(i); }
  list.sort((a, b) => pts[a][1] - pts[b][1]);
  for (const i of list) {
    const p = pts[i], [x, y] = p, s = depthScale(y);
    if (p.tor) { if (p.torEnde != null) { const e = pts[p.torEnde]; if (p[1] > e[1] || (p[1] === e[1] && i > p.torEnde)) torhaus(c, e, p, stein); } continue; }
    const w = p.quer ? Math.max(3, Math.round(3.3 * s)) : Math.round((stein ? 6 : 5) * s), X = Math.round(x - (p.quer ? 0 : w / 2)), Y = Math.round(y), h = mauerHoehe(stein, y, i);
    if (p.wasser) { // Wassertor: Bogen über dem Bach, darunter Gitter
      B(c, stein ? f.stein[i % 3] : f.holz[i % 3], X, Y - h, w, h * 0.45); B(c, f.dunkel, X, Y - h * 0.55, 1, h * 0.55); if (stein && i % 2) B(c, f.kante, X, Y - h - 2, w, 2); continue;
    }
    B(c, f.schatten, X, Y, w + 2, 2);
    if (stein) {
      for (let r = 0; r * 3 < h; r++) { const z = Math.abs(((i + r) >> 1) * 31 + r * 57) % 7, yy = Y - h + r * 3; B(c, f.stein[z < 3 ? 0 : z < 5 ? 1 : 2], X, yy, w, Math.min(3, Y - yy)); if ((i + r) % 2 === 0) B(c, f.fuge, X, yy, 1, 2); }
      if (i % 11 === 4) B(c, f.moos, X, Y - 2, w, 2);
      if (!p.quer) B(c, 'rgba(12,14,24,.16)', X + w * 0.6, Y - h, w * 0.4, h);
      B(c, f.schnee || f.kante, X, Y - h, w, 1); if (i % 3 !== 0) { B(c, f.stein[1], X, Y - h - 2 * s, w, 2 * s); B(c, f.schnee || f.kante, X, Y - h - 2 * s, w, 1); }
      if (p.turm) steinTurm(c, x, y, s, i % 3 === 0);
    } else {
      for (let k = 0; k < w; k += 2) { const hh = h - ((i + (k >> 1)) % 3); B(c, f.holz[(i + (k >> 1)) % 3], X + k, Y - hh, 2, hh); B(c, f.schnee || f.spitze, X + k, Y - hh - 1, 1, 2); }
      if (p.quer || i % 3 === 0) { B(c, f.balken, X, Y - h * 0.68, w, 1); B(c, f.balken, X, Y - h * 0.3, w, 1); }
      if (p.turm) holzTurm(c, x, y, s);
    }
  }
}

// Mauer als eigene Ebene in Stücken: damit Bewohner, die dahinter stehen, von ihr verdeckt werden
export function mauerStuecke(mauer) {
  if (!mauer) return [];
  const cv = document.createElement('canvas'); cv.width = WX1 - WX0; cv.height = H + 380; const c = cv.getContext('2d'); c.translate(-WX0, 0);
  const ringe = mauer === 'steinmauer' ? ['palisade', 'steinmauer'] : ['palisade'], out = [];
  for (const art of ringe) {
    zeichneUmfassung(c, art); const stein = art === 'steinmauer', pts = ringPunkte(stein ? 'innen' : 'aussen');
    for (let i = 0; i < pts.length; i += 6) {
      const g = pts.slice(i, i + 6), xs = g.map((q) => q[0]), ys = g.map((q) => q[1]), hoch = (stein ? 42 : 36) * depthScale(ys[0]) * (g.some((q) => q.tor || q.turm) ? 1 : 0.55);
      const x = Math.floor(Math.min(...xs)) - 6, y = Math.floor(Math.min(...ys) - hoch), x2 = Math.ceil(Math.max(...xs)) + 8, y2 = Math.ceil(Math.max(...ys)) + 1;
      out.push({ canvas: cv, x, y, w: x2 - x, h: y2 - y, sx: x - WX0, sy: y, fuss: Math.max(...ys) });
    }
  }
  return out;
}

// Debug-Ansicht: nur mit ?zaunDebug=1 in der Adresse aktiv. Rot = Mauer innen, Blau = Palisade außen, Gelb = Tor
export function zaunDebug(c) {
  try { if (typeof location === 'undefined' || !new URLSearchParams(location.search).has('zaunDebug')) return; } catch { return; }
  for (const [w, col] of [['innen', '#ff3030'], ['aussen', '#3a8cff']]) for (const q of ringPunkte(w)) { c.fillStyle = q.tor ? '#ffd23a' : col; c.fillRect(Math.round(q[0]) - 1, Math.round(q[1]) - 1, 2, 2); }
}
