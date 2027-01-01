// Gelände der Weltkarte: reine Funktionen (laufen im Worker, im Browser und in Node).
// Aus den Formen in welt_daten.js entstehen Felder (Küstenabstand, Gebirge, Flüsse, Wälder …),
// daraus Höhe, Wasser und Farbe für jeden Punkt – immer gleich, für alle Spieler.
import { WELT, KUESTE, INSELN, GEBIRGE, FLUESSE, SEEN, WAELDER, MOORE, HEIDEN, WEITEN, KOOGE, SONNENINSELN } from './welt_daten.js?v=8';

/* ---------- Rauschen ---------- */
const P = new Uint8Array(512);
{ let s = 1337; const p = [...Array(256).keys()]; for (let i = 255; i > 0; i--) { s = (s * 16807) % 2147483647; const j = s % (i + 1); [p[i], p[j]] = [p[j], p[i]]; } for (let i = 0; i < 512; i++) P[i] = p[i & 255]; }
const fade = (t) => t * t * (3 - 2 * t);
function vnoise(x, y) {
  const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, X = xi & 255, Y = yi & 255;
  const a = P[P[X] + Y], b = P[P[X + 1] + Y], c = P[P[X] + Y + 1], d = P[P[X + 1] + Y + 1];
  const u = fade(xf), v = fade(yf);
  return ((a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v) / 127.5 - 1;
}
export function fbm(x, y, o = 4) { let s = 0, a = 0.5, f = 1, n = 0; for (let i = 0; i < o; i++) { s += vnoise(x * f + i * 17.3, y * f - i * 9.1) * a; n += a; a *= 0.5; f *= 2.03; } return s / n; }
function ridged(x, y, o = 4) { let s = 0, a = 0.5, f = 1, n = 0; for (let i = 0; i < o; i++) { const r = 1 - Math.abs(vnoise(x * f + 31 + i * 7, y * f - 13 - i * 5)); s += r * r * a; n += a; a *= 0.5; f *= 2.1; } return s / n; }
export function hash2(x, y) { let h = (x * 374761393 + y * 668265263) | 0; h = (h ^ (h >>> 13)) * 1274126177; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; }
const sstep = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

/* ---------- Geometrie ---------- */
function segDist(px, py, ax, ay, bx, by) {
  const dx = bx - ax, dy = by - ay, l = dx * dx + dy * dy; let t = l ? ((px - ax) * dx + (py - ay) * dy) / l : 0; t = Math.max(0, Math.min(1, t));
  const qx = ax + dx * t - px, qy = ay + dy * t - py; return [Math.sqrt(qx * qx + qy * qy), t];
}
function inPoly(x, y, pts) { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; }
function polyEdge(x, y, pts) { let m = 1e9; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) m = Math.min(m, segDist(x, y, pts[j][0], pts[j][1], pts[i][0], pts[i][1])[0]); return m; }
// Linie mit Zwischenpunkten (Catmull-Rom), damit Flüsse und Grate weich verlaufen
export function smoothLine(pts, n = 8) {
  const out = [];
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[Math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Math.min(pts.length - 1, i + 2)];
    for (let k = 0; k < n; k++) {
      const t = k / n, t2 = t * t, t3 = t2 * t;
      out.push([0.5 * (2 * p1[0] + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3),
        0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)]);
    }
  }
  out.push(pts[pts.length - 1]); return out;
}
// Flussläufe mit leichten Mäandern
export const FLUSSLINIEN = FLUESSE.map((f) => {
  const s = smoothLine(f.pts, 10);
  return { ...f, line: s.map(([x, y], i) => { const e = Math.min(1, i / 6, (s.length - 1 - i) / 6), m = e * (fbm(x / 160 + f.b, y / 160) * 46 + fbm(x / 45, y / 45 + f.b) * 9); return [x + m, y - m * 0.55]; }) };
});

for (let k = 1; k < FLUSSLINIEN.length; k++) {
  const L = FLUSSLINIEN[k].line, [ex, ey] = L[L.length - 1]; let best = null, bd = 160;
  for (let j = 0; j < FLUSSLINIEN.length; j++) { if (j === k) continue; for (const q of FLUSSLINIEN[j].line) { const d = Math.hypot(q[0] - ex, q[1] - ey); if (d < bd) { bd = d; best = q; } } }
  if (best) { if (bd < 16) L[L.length - 1] = [best[0], best[1]]; else L.push([(ex + best[0]) / 2, (ey + best[1]) / 2], [best[0], best[1]]); } // ganz nah: kein kleiner Haken
}
// Küstenabstand mit denselben Buchten wie in punkt(), ohne die vorberechneten Felder (Festland)
function kuesteBei(x, y) {
  let d = polyEdge(x, y, KUESTE) * (inPoly(x, y, KUESTE) ? 1 : -1); for (const is of INSELN) d = Math.max(d, is.r - Math.hypot(x - is.x, y - is.y));
  return d + fbm(x / 520, y / 520, 4) * 55 + fbm(x / 70, y / 70, 3) * 16;
}
// Mündungen: Jeder Fluss, der an der Küste endet, läuft in einem sanften Bogen bis ins offene Wasser und wird dabei breiter
for (const f of FLUSSLINIEN) {
  const L = f.line, n0 = L.length - 1, [ex, ey] = L[n0], k0 = kuesteBei(ex, ey); f.trichter = null;
  if (k0 > 120 || k0 < -60 || FLUSSLINIEN.some((g) => g !== f && g.line.some(([x, y]) => x === ex && y === ey))) continue;
  const [vx, vy] = L[Math.max(0, n0 - 5)], lauf = Math.atan2(ey - vy, ex - vx); let best = null;
  for (let w = -1.3; w <= 1.31; w += 0.1) for (let d = 10; d <= 260; d += 6) {
    const x = ex + Math.cos(lauf + w) * d, y = ey + Math.sin(lauf + w) * d; if (kuesteBei(x, y) > -34) continue;
    const c = d * (1 + Math.abs(w) * 0.5); if (!best || c < best.c) best = { c, d, x, y }; break;
  }
  f.trichter = Math.max(1, n0 - 7); if (!best) continue;
  const mx = ex + Math.cos(lauf) * best.d * 0.45, my = ey + Math.sin(lauf) * best.d * 0.45, n = Math.max(3, Math.round(best.d / 12)); L[n0] = [ex, ey];
  for (let i = 1; i <= n; i++) { const t = i / n, a = (1 - t) * (1 - t), b = 2 * t * (1 - t), c = t * t; L.push([a * ex + b * mx + c * best.x, a * ey + b * my + c * best.y]); }
}
/* ---------- Felder (einmal vorberechnet) ---------- */
const OX = WELT.x0, G = 8, GW = Math.ceil(WELT.b / G) + 1, GH = Math.ceil(WELT.h / G) + 1;
const RG = 4, RW = Math.ceil(WELT.b / RG) + 1, RH = Math.ceil(WELT.h / RG) + 1;
let F = null;
// Ab dieser Breite bleibt ein Fluss auch im Winter offen und befahrbar
export const STROM = 20;
export function felder() {
  if (F) return F;
  const coast = new Float32Array(GW * GH), ridge = new Float32Array(GW * GH), forest = new Float32Array(GW * GH), laub = new Float32Array(GW * GH), moor = new Float32Array(GW * GH), heide = new Float32Array(GW * GH), weite = new Float32Array(GW * GH), koog = new Float32Array(GW * GH), boden = new Uint8Array(GW * GH);
  for (let gy = 0; gy < GH; gy++) for (let gx = 0; gx < GW; gx++) {
    const x = gx * G + OX, y = gy * G, i = gy * GW + gx;
    let d = polyEdge(x, y, KUESTE) * (inPoly(x, y, KUESTE) ? 1 : -1);
    for (const is of INSELN) d = Math.max(d, is.r - Math.hypot(x - is.x, y - is.y));
    if (x < 0) for (const q of SONNENINSELN) { const e = polyEdge(x, y, q.pts) * (inPoly(x, y, q.pts) ? 1 : -1); if (e > d) d = e; if (e > -60) boden[i] = q.art === 'lava' ? 1 : q.art === 'duene' ? 2 : q.art === 'gruen' ? 3 : 0; }
    coast[i] = d;
    for (const w of WAELDER) if (inPoly(x, y, w.pts)) { const e = sstep(0, 90, polyEdge(x, y, w.pts)) * w.d; if (e > forest[i]) { forest[i] = e; laub[i] = w.laub; } }
    for (const m of MOORE) if (inPoly(x, y, m.pts)) moor[i] = Math.max(moor[i], sstep(0, 120, polyEdge(x, y, m.pts)));
    for (const q of WEITEN) if (inPoly(x, y, q.pts)) weite[i] = Math.max(weite[i], sstep(0, 160, polyEdge(x, y, q.pts)));
    for (const q of KOOGE) if (inPoly(x, y, q.pts)) koog[i] = Math.max(koog[i], sstep(0, 110, polyEdge(x, y, q.pts)));
    for (const h of HEIDEN) if (inPoly(x, y, h.pts)) heide[i] = Math.max(heide[i], sstep(0, 100, polyEdge(x, y, h.pts)));
  }
  for (const g of GEBIRGE) {
    const line = smoothLine(g.pts, 6), R = g.breite * 1.4;
    for (let k = 0; k < line.length - 1; k++) {
      const [ax, ay] = line[k], [bx, by] = line[k + 1];
      const x0 = Math.max(0, Math.floor((Math.min(ax, bx) - R - OX) / G)), x1 = Math.min(GW - 1, Math.ceil((Math.max(ax, bx) + R - OX) / G));
      const y0 = Math.max(0, Math.floor((Math.min(ay, by) - R) / G)), y1 = Math.min(GH - 1, Math.ceil((Math.max(ay, by) + R) / G));
      for (let gy = y0; gy <= y1; gy++) for (let gx = x0; gx <= x1; gx++) {
        const x = gx * G + OX, y = gy * G, [d] = segDist(x, y, ax, ay, bx, by); if (d > R) continue;
        let v = Math.pow(Math.max(0, 1 - d / g.breite), 1.6) * g.hoehe;
        for (const s of g.senken) { const ds = Math.hypot(x - s.x, y - s.y); if (ds < s.r * 2) v *= 1 - (1 - s.f) * (1 - sstep(s.r * 0.6, s.r * 2, ds)); }
        const i = gy * GW + gx; if (v > ridge[i]) ridge[i] = v;
      }
    }
  }
  const river = new Float32Array(RW * RH).fill(999), bach = new Uint8Array(RW * RH), strom = new Uint8Array(RW * RH); // bach: schmal genug, um im Winter zuzufrieren
  for (const f of FLUSSLINIEN) {
    const L = f.line, n = L.length - 1, br = (k) => Math.max(3.2, f.b * (0.3 + 0.7 * (k / n)) / 2) * (f.trichter ? 1 + 1.1 * Math.pow(Math.max(0, (k - f.trichter) / (n - f.trichter)), 1.6) : 1);
    for (let k = 0; k < n; k++) {
      const [ax, ay] = L[k], [bx, by] = L[k + 1], w0 = br(k), w1 = br(k + 1), R = 175;
      const x0 = Math.max(0, Math.floor((Math.min(ax, bx) - R - OX) / RG)), x1 = Math.min(RW - 1, Math.ceil((Math.max(ax, bx) + R - OX) / RG));
      const y0 = Math.max(0, Math.floor((Math.min(ay, by) - R) / RG)), y1 = Math.min(RH - 1, Math.ceil((Math.max(ay, by) + R) / RG));
      for (let gy = y0; gy <= y1; gy++) for (let gx = x0; gx <= x1; gx++) {
        const [d, t] = segDist(gx * RG + OX, gy * RG, ax, ay, bx, by), v = d - (w0 + (w1 - w0) * t), i = gy * RW + gx;
        if (f.b >= STROM && v < 3) strom[i] = 1; // wo ein Bach in den Strom mündet, bleibt das Wasser offen
        if (v < river[i]) { river[i] = v; bach[i] = f.b < STROM ? 1 : 0; }
      }
    }
  }
  for (let i = 0; i < bach.length; i++) if (strom[i]) bach[i] = 0;
  // Talform: weichgezeichneter Abstand zum Fluss, sonst entstehen zwischen zwei Armen harte Schattenkanten
  const weich = (a0, R, runden) => { let a = a0; for (let r = 0; r < runden; r++) for (const [n, m, sn, sm] of [[GH, GW, GW, 1], [GW, GH, 1, GW]]) { const out = new Float32Array(GW * GH), q = a; for (let l = 0; l < n; l++) { const at = (b) => q[l * sn + Math.max(0, Math.min(m - 1, b)) * sm]; let s = 0; for (let b = -R; b <= R; b++) s += at(b); for (let b = 0; b < m; b++) { out[l * sn + b * sm] = s / (2 * R + 1); s += at(b + R + 1) - at(b - R); } } a = out; } return a; };
  const tal0 = new Float32Array(GW * GH); for (let gy = 0; gy < GH; gy++) for (let gx = 0; gx < GW; gx++) tal0[gy * GW + gx] = Math.min(150, river[Math.min(RH - 1, gy * 2) * RW + Math.min(RW - 1, gx * 2)]);
  const tal = weich(tal0, 3, 3), kweich = weich(coast, 5, 3);
  F = { tal, kweich, coast, ridge, forest, laub, moor, heide, weite, koog, boden, river, bach };
  return F;
}
function samp(a, w, h, g, x, y) {
  const fx = Math.max(0, Math.min(w - 1.001, (x - OX) / g)), fy = Math.max(0, Math.min(h - 1.001, y / g)), ix = fx | 0, iy = fy | 0, tx = fx - ix, ty = fy - iy, i = iy * w + ix;
  return (a[i] * (1 - tx) + a[i + 1] * tx) * (1 - ty) + (a[i + w] * (1 - tx) + a[i + w + 1] * tx) * ty;
}
function seeSD(x, y) {
  let m = -1e9;
  for (const s of SEEN) {
    const dx = x - s.x, dy = y - s.y, c = Math.cos(s.rot), sn = Math.sin(s.rot), u = (dx * c + dy * sn) / s.rx, v = (-dx * sn + dy * c) / s.ry;
    const q = Math.sqrt(u * u + v * v); if (q > 2) continue;
    m = Math.max(m, (1 - q) * Math.min(s.rx, s.ry) + fbm(x / 60, y / 60, 2) * 14);
  }
  return m;
}

/* ---------- Punkt: Höhe, Wasser, Bewuchs ---------- */
export function punkt(x, y) {
  const f = felder();
  const n1 = fbm(x / 520, y / 520, 4);
  // Verwirbelung, damit Wälder, Heide und Moor natürliche Ränder bekommen
  const wx = x + fbm(x / 310 + 7, y / 310, 3) * 130, wy = y + fbm(x / 310, y / 310 - 9, 3) * 130;
  // Sonneninseln: eigenes Klima ab dem alten Kartenrand, mit weichem Übergang im Meer. Inselküsten sind kleinteiliger.
  const wi = x < 60 ? sstep(60, -140, x) : 0, warm = x < 300 ? sstep(300, -420, x) : 0, insel = x < 0;
  const coast = samp(f.coast, GW, GH, G, x, y) + n1 * (55 - 40 * wi) + fbm(x / 70, y / 70, 3) * (16 + 14 * wi) + (wi > 0 ? fbm(x / 150 + 9, y / 150, 2) * 44 * wi : 0);
  const ridge = samp(f.ridge, GW, GH, G, x, y);
  const khoch = coast + samp(f.kweich, GW, GH, G, x, y) - samp(f.coast, GW, GH, G, x, y); // weiche Form fürs Relief, die Küstenlinie selbst bleibt
  const land = sstep(0, 200, khoch);
  const hills = fbm(x / 680 + 3, y / 680 - 7, 4) * 0.5 + 0.5;
  const roll = fbm(x / 240 + 40, y / 240 - 20, 3) * 0.5 + 0.5;
  const rn = ridge > 0.0005 ? ridged(x / 230, y / 230, 5) : 0;
  let h = sstep(-20, 340, khoch) * 0.13 + hills * 0.12 * land + roll * 0.07 * land * (1 - Math.min(1, ridge * 2)) + ridge * (0.48 + 0.7 * rn) + fbm(x / 90, y / 90, 2) * 0.012;
  const rsd = samp(f.river, RW, RH, RG, x, y) + fbm(x / 34, y / 34, 2) * 2.5;
  h -= 0.08 * sstep(140, -10, samp(f.tal, GW, GH, G, x, y)) * (1 - Math.min(1, ridge * 1.5));
  const lsd = seeSD(x, y);
  const moor = samp(f.moor, GW, GH, G, wx, wy), heide = samp(f.heide, GW, GH, G, wx, wy);
  let wasser = 0; // 0 Land · 1 Meer · 2 Fluss · 3 See · 4 Tümpel
  if (coast <= 0) wasser = 1; else if (lsd > 0) wasser = 3; else if (rsd < 0) wasser = 2; else if (moor > 0.25 && fbm(x / 26 + 5, y / 26, 2) > 0.3 - moor * 0.12) wasser = 4;
  let wald = samp(f.forest, GW, GH, G, wx, wy) * (0.55 + 0.75 * (fbm(x / 120, y / 120, 3) * 0.5 + 0.5));
  wald = Math.max(wald, Math.max(0, fbm(x / 300 - 11, y / 300 + 4, 4) - 0.18) * 1.4 * (1 - heide) * sstep(40, 200, coast));
  if (h > 0.46) wald *= Math.max(0, 1 - (h - 0.46) * 7);
  if (moor > 0.2) wald *= 0.4;
  const weite = x > 3900 ? samp(f.weite, GW, GH, G, wx, wy) : 0, koog = x > 3900 ? samp(f.koog, GW, GH, G, wx, wy) : 0;
  if (weite > 0) wald *= 1 - weite * 0.85;
  if (koog > 0) { wald *= 1 - koog * 0.75; if (!wasser) h = Math.min(h, h * (1 - koog * 0.55) + 0.05 * koog); }
  const frost = sstep(470, 90, y + fbm(x / 200, 3, 2) * 70);
  if (frost > 0) wald *= 1 - frost * 0.9;
  let boden = 0;
  if (insel) { const bx = Math.max(0, Math.min(GW - 1, Math.round((x - OX) / G))), by = Math.max(0, Math.min(GH - 1, Math.round(y / G))); boden = f.boden[by * GW + bx]; if (boden === 1) wald *= 0.25; else if (boden === 2) wald *= 0.12; else if (boden === 0) wald = Math.max(wald * (0.3 + 0.7 * sstep(0.2, 0.32, h)), h < 0.3 ? Math.max(0, fbm(x / 80 + 21, y / 80, 3) - 0.02) * 0.9 : 0); if (coast < 45) wald *= 0.4; }
  return { h, coast, warm, insel, boden, wasser, tiefe: wasser === 1 ? -coast : wasser === 3 ? lsd : 0, ridge, wald: Math.max(0, Math.min(1, wald)), laub: insel ? 1 : samp(f.laub, GW, GH, G, wx, wy) * (1 - frost), moor, heide, weite, koog, rsd, frost, bach: wasser === 2 && f.bach[Math.max(0, Math.min(RH - 1, Math.round(y / RG))) * RW + Math.max(0, Math.min(RW - 1, Math.round((x - OX) / RG)))] === 1 };
}

/* ---------- Farben ---------- */
const C = (h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
const PAL = {
  tief: C('#1f4357'), meer: C('#2c5c71'), flach: C('#3f7f8a'), schaum: C('#a9cdc6'), see: C('#3a7486'), fluss: C('#4a8c9a'),
  sand: C('#cdbd8c'), fels_k: C('#6f6a5d'), gras: C('#6e9a45'), gras2: C('#5f8b3b'), wiese: C('#8db35a'), huegel: C('#7f9148'), oliv: C('#8b8b52'),
  fels: C('#7b7366'), fels2: C('#958c7d'), schnee: C('#e9edf0'), schnee2: C('#c9d3dc'), moor: C('#4f5b37'), tuempel: C('#3e5449'), heide: C('#8a6c6c'), ginster: C('#c9b04a'),
  baum: C('#2f5a2c'), baum2: C('#3f6c33'), baumhell: C('#5d8d3f'), tanne: C('#24452c'), tanne2: C('#2f5636'), stamm: C('#4a3424'),
  tundra: C('#a3ab90'), weite: C('#b3a75c'), weiteF: C('#8fae58'), weiteH: C('#cdbd78'), koog: C('#6fa152'), koog2: C('#93a858'), graben: C('#4f8790'), deich: C('#a9b56a'),
  feld: [C('#c9b45a'), C('#a9b852'), C('#b89a52'), C('#93a84c'), C('#d1c06a')],
};
const mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
// Jahreszeit wie im Spiel (Monat in Berlin): Dez–Feb Winter, Mär–Mai Frühling, Jun–Aug Sommer, Sep–Nov Herbst
export function jahreszeit(datum = new Date()) {
  const m = Number(new Intl.DateTimeFormat('de-DE', { timeZone: 'Europe/Berlin', month: 'numeric' }).format(datum));
  return m === 12 || m <= 2 ? 'winter' : m <= 5 ? 'fruehling' : m <= 8 ? 'sommer' : 'herbst';
}
const SZ = {
  schnee: C('#eef2f6'), schneeS: C('#cfdbe6'), eis: C('#c6dce6'), eisD: C('#9fbccb'), kahl: C('#6b5d52'), kahl2: C('#857464'),
  herbst: [C('#c46e28'), C('#a8432c'), C('#d2a63c'), C('#8a5a30'), C('#b8862e')], gelb: C('#a39a4e'), braun: C('#8f7a48'),
  frisch: C('#7fbf4e'), bluete: [C('#f2c6d6'), C('#f6f0ea'), C('#e9a8c4')], acker: C('#7a5c3c'), keim: C('#8fbf55'),
};
const SCHNEEGRENZE = { fruehling: 0.68, sommer: 0.74, herbst: 0.72, winter: 0.6 };
// Grundfarbe an die Jahreszeit anpassen (Layout bleibt gleich, nur die Farben ändern sich)
function saisonGrund(c, p, x, y, jz) {
  if (jz === 'sommer') return c;
  if (jz === 'winter') {
    if (p.wasser === 1) return p.tiefe < 7 && p.rsd > 2 && fbm(x / 8, y / 8, 1) > -0.2 ? mix(c, SZ.eis, (p.tiefe < 3.5 ? 0.45 : 0.15) * (1 - p.warm)) : mix(c, [58, 78, 92], 0.25 * (1 - p.warm) * (p.rsd < 14 ? 1 - sstep(14, -4, p.rsd) * sstep(46, 4, p.tiefe) : 1));
    if (p.wasser === 3 || p.wasser === 4 || p.bach) { const n = fbm(x / 18, y / 18, 2), riss = Math.abs(fbm(x / 7 + 3, y / 7, 2)) < 0.03; let e = mix(SZ.eisD, SZ.eis, n * 0.5 + 0.5); if (p.bach ? p.rsd > -1.5 : p.tiefe < 5) e = mix(e, SZ.schnee, 0.6); return riss ? mix(e, [120, 150, 165], 0.5) : e; }
    if (p.wasser === 2) return p.rsd > -2 ? mix(SZ.eis, SZ.schnee, 0.3) : mix(c, SZ.eis, 0.08);
    const fels = p.h > 0.47 ? sstep(0.47, 0.62, p.h) : 0, steil = fels * (fbm(x / 14, y / 40, 2) > 0.25 ? 0.45 : 0.1);
    const fleck = fbm(x / 60 + 9, y / 60, 3) > 0.42 && p.h < 0.4 ? 0.25 : 0;
    let w = mix(SZ.schneeS, SZ.schnee, fbm(x / 30, y / 30, 2) * 0.5 + 0.6);
    w = mix(w, c, steil); if (fleck) w = mix(w, [150, 146, 128], 0.18);
    if (p.moor > 0.2) w = mix(w, [150, 160, 150], p.moor * 0.35);
    if (p.weite > 0.1 && fbm(x / 70 + y / 260, y / 24, 2) > 0.2) w = mix(w, PAL.weite, p.weite * 0.3);
    if (p.koog > 0.1) { const t = koogTeil(p, x, y); if (t === 1) w = SZ.eisD; else if (t === 2) w = mix(w, [176, 180, 160], 0.6); }
    return w;
  }
  if (p.wasser) return jz === 'fruehling' && p.wasser === 2 ? mix(c, [96, 160, 170], 0.2) : c;
  const flach = p.h < 0.42 ? 1 - sstep(0.34, 0.42, p.h) : 0;
  if (jz === 'herbst') {
    let r = mix(c, SZ.gelb, 0.42 * flach);
    if (fbm(x / 90 + 2, y / 90, 2) > 0.2) r = mix(r, SZ.braun, 0.25 * flach);
    return r;
  }
  // Frühling: frisches Grün, Blüten auf den Wiesen
  let r = mix(c, SZ.frisch, 0.22 * flach);
  if (flach && p.wald < 0.2 && p.moor < 0.1 && p.heide < 0.2 && p.coast > 30) { const hs = hash2(Math.floor(x / 2) + 5, Math.floor(y / 2) - 3); if (hs < 0.004) r = mix(r, SZ.bluete[(hs * 1000 | 0) % 3], 0.75); else if (hs < 0.006) r = mix(r, [232, 206, 70], 0.7); }
  return r;
}
// Farbe des Waldes aus der Ferne
function waldFarbe(c, p, t, cn, x, y, jz) {
  const laub = p.laub > 0.5;
  if (jz === 'winter') {
    let w = laub ? mix(SZ.kahl, SZ.kahl2, cn * 0.5 + 0.5) : (cn > 0.15 ? PAL.tanne2 : PAL.tanne);
    w = mix(w, SZ.schnee, laub ? (cn > 0.1 ? 0.45 : 0.68) : (cn > 0.05 ? 0.38 : 0.18));
    return mix(c, w, t);
  }
  let w = laub ? (cn > 0.15 ? PAL.baum2 : PAL.baum) : (cn > 0.15 ? PAL.tanne2 : PAL.tanne);
  if (laub && jz === 'herbst') { const hn = Math.max(0, Math.min(1, fbm(x / 70, y / 70, 2) * 0.6 + 0.5)), hn2 = Math.max(0, Math.min(1, fbm(x / 23 + 4, y / 23, 2) * 0.5 + 0.5)); w = mix(mix(SZ.herbst[0], SZ.herbst[2], hn), SZ.herbst[3], hn2 * 0.35); w = mix(w, PAL.baum, 0.32); if (cn > 0.15) w = mix(w, [60, 40, 24], 0.18); }
  if (laub && jz === 'fruehling') w = mix(w, SZ.frisch, 0.35);
  let r = mix(c, w, t);
  if (cn > 0.42) r = mix(r, jz === 'herbst' && laub ? [222, 176, 70] : jz === 'fruehling' && laub ? SZ.bluete[1] : PAL.baumhell, (jz === 'fruehling' && laub ? 0.25 : 0.35) * t);
  if (cn < -0.45) r = mix(r, [24, 38, 22], 0.4 * t);
  return r;
}
// Terrassen mit Reben in schwarzer Asche, Zitrus, Mandeln, Kaktusfeigen
const inselFeld = (r, b) => (b === 1 ? [[44, 40, 42], [70, 110, 52], [52, 46, 46], [110, 60, 90], [60, 54, 52]] : [[120, 160, 66], [226, 178, 80], [92, 138, 60], [206, 132, 96], [168, 176, 90]])[(r * 37 | 0) % 5];
function feldFarbe(r, jz) {
  if (jz === 'winter') return mix(SZ.schnee, SZ.schneeS, r);
  if (jz === 'herbst') return [C('#8a6640'), C('#a5824e'), C('#c9a95a'), C('#7a5c3c'), C('#b39255')][(r * 37 | 0) % 5];
  if (jz === 'fruehling') return [SZ.keim, SZ.acker, C('#9cc85e'), C('#86ad4c'), SZ.acker][(r * 37 | 0) % 5];
  return PAL.feld[(r * 37 | 0) % 5];
}
function grund(p, x, y, jz = 'sommer') { if (p.insel || (p.warm > 0 && p.wasser === 1)) { const c = inselGrund(p, x, y); return p.wasser === 1 ? saisonGrund(c, p, x, y, jz) : c; } return saisonGrund(grund0(p, x, y, jz), p, x, y, jz); }
// Sonneninseln: helles Wasser, Lava, Dünen, rote Hänge, Lorbeergrün; am Feuerhaupt liegt ganz oben Schnee
function inselGrund(p, x, y) {
  const w = p.warm, n = fbm(x / 45, y / 45, 2), n2 = fbm(x / 13, y / 13, 2), h = p.h;
  if (p.wasser === 1) {
    const c0 = grund0(p, x, y, 'sommer'), t = Math.min(1, p.tiefe / 150), riff = fbm(x / 22, y / 22, 2);
    let c = t < 0.35 ? mix([104, 212, 200], [44, 158, 178], t / 0.35) : mix([44, 158, 178], [26, 92, 128], (t - 0.35) / 0.65);
    if (p.tiefe < 55 && riff > 0.25) c = mix(c, [52, 128, 140], 0.45); if (p.tiefe < 6 && n2 > -0.25) c = mix(c, [236, 248, 240], 0.7);
    return mix(c0, c, w);
  }
  if (p.wasser === 3) return p.tiefe < 6 ? [150, 214, 200] : [64, 168, 168];
  const lava = p.boden === 1, duene = p.boden === 2;
  let c;
  if (p.coast < 24 && h < 0.24) c = lava ? mix([58, 54, 56], [82, 76, 74], n * 0.5 + 0.5) : mix([236, 214, 158], [224, 196, 136], n * 0.5 + 0.5);
  else if (h > 0.8 + n * 0.05) c = mix([214, 222, 230], [244, 247, 250], Math.min(1, (h - 0.8) * 6));
  else if (h > 0.46 + n * 0.04) { c = mix([128, 84, 62], [92, 76, 72], sstep(0.46, 0.72, h) + n * 0.25); if (fbm(x / 14, y / 40, 2) > 0.3) c = mix(c, [64, 52, 52], 0.45); if (hash2(Math.floor(x / 3), Math.floor(y / 3)) > 0.985) c = [178, 110, 70]; }
  else if (lava) { c = mix([66, 60, 60], [92, 78, 72], n * 0.5 + 0.5); const g = fbm(x / 60 + 4, y / 60, 3); if (g > 0.12) c = mix(c, [112, 132, 70], Math.min(0.75, (g - 0.12) * 3)); else if (g < -0.35) c = mix(c, [140, 70, 50], 0.5); if (h > 0.3) c = mix(c, [150, 84, 58], sstep(0.3, 0.46, h) * 0.7); }
  else if (duene) { c = mix([228, 202, 146], [242, 222, 172], n * 0.5 + 0.5); const b = Math.sin((x * 0.8 + y * 0.5) / 7 + fbm(x / 60, y / 60, 2) * 6); if (b > 0.72) c = mix(c, [204, 172, 116], 0.5); const g = fbm(x / 80 - 7, y / 80, 3); if (g > 0.18) c = mix(c, [150, 160, 84], Math.min(0.6, (g - 0.18) * 2.5)); }
  else if (p.boden === 3) c = mix([74, 140, 62], [108, 166, 74], n * 0.5 + 0.5);
  else { c = mix([168, 166, 88], [112, 156, 70], sstep(0.14, 0.27, h) + n * 0.35); if (fbm(x / 90 + 8, y / 90, 2) > 0.2) c = mix(c, [196, 148, 92], 0.35); if (h > 0.33) c = mix(c, [158, 96, 66], sstep(0.33, 0.47, h)); }
  c = [c[0] * (1 + n2 * 0.06), c[1] * (1 + n2 * 0.06), c[2] * (1 + n2 * 0.05)];
  // Blüten und Opuntien
  const hs = hash2(Math.floor(x / 2), Math.floor(y / 2)); if (h < 0.4 && p.coast > 30 && p.wald < 0.3) { if (hs < 0.003) c = [214, 70, 110]; else if (hs < 0.006) c = [240, 190, 70]; else if (hs < 0.0085) c = [88, 128, 74]; }
  return c;
}
// Köge: fettes Grün zwischen geraden Gräben, am Ufer der Deich
function koogTeil(p, x, y) {
  if (p.koog < 0.35 || p.h > 0.3) return 0;
  if (p.coast > 30 && p.coast < 40) return 2;
  if (p.coast <= 40 || p.rsd < 12) return 0;
  const u = x * 0.96 + y * 0.28, v = y * 0.96 - x * 0.28, r = Math.floor(u / 150), m = (a, n) => ((a % n) + n) % n;
  return m(u, 150) < 3 || m(v + (r & 1) * 30, 62) < 2 ? 1 : 0;
}
function koogFarbe(c, p, x, y) {
  const t = koogTeil(p, x, y); if (t === 1) return PAL.graben; if (t === 2) return PAL.deich;
  const r = hash2(Math.floor((x * 0.96 + y * 0.28) / 150), Math.floor((y * 0.96 - x * 0.28 + (Math.floor((x * 0.96 + y * 0.28) / 150) & 1) * 30) / 62));
  return mix(c, r < 0.3 ? PAL.koog2 : PAL.koog, p.koog * 0.5);
}
function grund0(p, x, y, jz) {
  if (p.wasser === 1) { const t = Math.min(1, p.tiefe / 260); let c = t < 0.15 ? mix(PAL.flach, PAL.meer, t / 0.15) : mix(PAL.meer, PAL.tief, (t - 0.15) / 0.85); if (p.rsd < 14) c = mix(c, PAL.fluss, sstep(14, -4, p.rsd) * sstep(46, 4, p.tiefe)); if (p.tiefe < 7 && p.rsd > 2 && fbm(x / 8, y / 8, 1) > -0.2) c = mix(c, PAL.schaum, p.tiefe < 3.5 ? 0.62 : 0.3); return c; }
  if (p.wasser === 3) return p.tiefe < 6 ? mix(PAL.see, PAL.schaum, 0.35) : mix(PAL.see, PAL.tief, Math.min(0.5, p.tiefe / 200));
  if (p.wasser === 2) return p.rsd > -2 ? mix(PAL.fluss, PAL.schaum, 0.3) : PAL.fluss;
  if (p.wasser === 4) return PAL.tuempel;
  const h = p.h, n = fbm(x / 45, y / 45, 2);
  let c;
  if (p.coast < 22 && h < 0.2) c = x < 900 && y < 2300 ? PAL.fels_k : PAL.sand;
  else if (h > SCHNEEGRENZE[jz] + n * 0.06) c = mix(PAL.schnee2, PAL.schnee, sstep(SCHNEEGRENZE[jz], 0.95, h));
  else if (h > 0.47 + n * 0.04) { c = mix(PAL.fels, PAL.fels2, sstep(0.47, 0.74, h) + n * 0.3); if (fbm(x / 14, y / 40, 2) > 0.35) c = mix(c, PAL.fels_k, 0.4); }
  else if (h > 0.34) c = mix(PAL.huegel, PAL.fels, sstep(0.34, 0.47, h));
  else c = mix(mix(PAL.gras2, PAL.gras, n * 0.5 + 0.5), PAL.wiese, Math.max(0, fbm(x / 220, y / 220, 2)) * 0.8);
  if (h > 0.26 && h <= 0.48) c = mix(c, PAL.oliv, sstep(0.26, 0.4, h) * 0.4);
  const n2 = fbm(x / 13, y / 13, 2), hs = hash2(Math.floor(x / 2), Math.floor(y / 2));
  c = [c[0] * (1 + n2 * 0.07), c[1] * (1 + n2 * 0.08), c[2] * (1 + n2 * 0.05)];
  if (jz !== 'winter' && h < 0.32 && p.wald < 0.2 && p.moor < 0.1 && p.heide < 0.1 && p.coast > 30) { if (jz === 'herbst' && hs < 0.0065) c = hs < 0.003 ? [196, 110, 40] : [170, 70, 40]; else if (hs < 0.003) c = [236, 232, 214]; else if (hs < 0.005) c = [226, 196, 72]; else if (hs < 0.0065) c = [168, 120, 176]; }
  if (h > 0.3 && h < 0.55 && hs > 0.992) c = [150, 144, 132];
  if (p.frost > 0) { c = mix(c, PAL.tundra, Math.min(1, p.frost * 1.2)); if (p.frost > 0.6) c = mix(c, PAL.schnee, sstep(0.6, 1, p.frost) * 0.9); }
  if (p.heide > 0.1) { c = mix(c, PAL.heide, p.heide * 0.75); if (hash2(x | 0, y | 0) < 0.06 * p.heide) c = PAL.ginster; }
  if (p.moor > 0.1) c = mix(c, PAL.moor, p.moor * 0.85);
  if (p.weite > 0.05) {
    // Hohes Gras in Bahnen, wie der Wind es legt
    const b = fbm(x / 70 + y / 260, y / 24, 2);
    c = mix(c, jz === 'fruehling' ? PAL.weiteF : PAL.weite, p.weite * 0.72); if (b > 0.12) c = mix(c, PAL.weiteH, p.weite * 0.4); else if (b < -0.3) c = mix(c, PAL.gras2, p.weite * 0.3);
  }
  if (p.koog > 0.1) c = koogFarbe(c, p, x, y);
  return c;
}

/* ---------- Ausschnitt zeichnen ---------- */
// x0,y0: Welt-Ecke · w,h: Pixel · u: Welteinheiten pro Pixel · orte: [{x,y,r}] für Lichtungen und Felder
export function zeichneAusschnitt(x0, y0, w, h, u, orte = [], jz = 'sommer') {
  const buf = new Uint8ClampedArray(w * h * 4), H = new Float32Array((w + 2) * (h + 2)), Pt = new Array(w * h);
  const near = orte.filter((o) => o.x + o.r * 2 > x0 && o.x - o.r * 2 < x0 + w * u && o.y + o.r * 2 > y0 && o.y - o.r * 2 < y0 + h * u);
  for (let j = -1; j <= h; j++) for (let i = -1; i <= w; i++) {
    const x = x0 + (i + 0.5) * u, y = y0 + (j + 0.5) * u;
    if (i >= 0 && j >= 0 && i < w && j < h) { const p = punkt(x, y); Pt[j * w + i] = p; H[(j + 1) * (w + 2) + i + 1] = p.wasser ? Math.min(p.h, 0.1) : p.h; }
    else { const p = punkt(x, y); H[(j + 1) * (w + 2) + i + 1] = p.wasser ? Math.min(p.h, 0.1) : p.h; }
  }
  const k = 95 / u;
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const p = Pt[j * w + i], x = x0 + (i + 0.5) * u, y = y0 + (j + 0.5) * u;
    let c = grund(p, x, y, jz);
    // Felder rund um Siedlungen
    if (!p.wasser && p.h < 0.42 && p.moor < 0.12) for (const o of near) {
      const d = Math.hypot(x - o.x, y - o.y);
      if (d < o.r * 1.75 && d > o.r * 0.55) {
        const a = (o.x * 0.013) % 1.5, cx = (x - o.x) * Math.cos(a) - (y - o.y) * Math.sin(a), cy = (x - o.x) * Math.sin(a) + (y - o.y) * Math.cos(a);
        const fx = Math.floor(cx / 16), fy = Math.floor(cy / 11), r = hash2(fx + o.x | 0, fy + o.y | 0);
        if (r < 0.78 * (1 - sstep(o.r * 1.2, o.r * 1.75, d))) { c = mix(c, p.insel ? inselFeld(r, p.boden) : feldFarbe(r, jz), 0.85); if (p.insel) { if (((cy % 11) + 11) % 11 < u) c = mix(c, [226, 214, 190], 0.5); break; } if (((cx % 16) + 16) % 16 < u || ((cy % 11) + 11) % 11 < u * 0.7) c = mix(c, jz === 'winter' ? [150, 165, 180] : [90, 80, 50], jz === 'winter' ? 0.25 : 0.35); }
        break;
      }
    }
    // Licht von Nordwest
    const hi = (j + 1) * (w + 2) + i + 1, dh = (H[hi - (w + 2) - 1] - H[hi + (w + 2) + 1]);
    const sl = p.wasser ? 0 : Math.max(-0.34, Math.min(0.3, dh * k));
    let s = 1 + sl;
    if (sl < 0) c = mix(c, [44, 62, 88], -sl * 0.45); else c = mix(c, [246, 232, 170], sl * 0.25);
    if (!p.wasser && p.wald > 0.22 && u > 1.8) {
      const t = Math.min(1, (p.wald - 0.22) * 1.7), cn = fbm(x / 9, y / 9, 2);
      c = waldFarbe(c, p, t, cn, x, y, p.insel ? 'sommer' : jz);
    }
    const o4 = (j * w + i) * 4; buf[o4] = c[0] * s; buf[o4 + 1] = c[1] * s; buf[o4 + 2] = c[2] * s; buf[o4 + 3] = 255;
  }
  // einzelne Bäume, wenn nah genug
  if (u <= 1.8) {
    const cell = 5, cx0 = Math.floor(x0 / cell) - 1, cy0 = Math.floor(y0 / cell) - 1, cx1 = Math.ceil((x0 + w * u) / cell) + 1, cy1 = Math.ceil((y0 + h * u) / cell) + 1;
    for (let cy = cy0; cy <= cy1; cy++) for (let cx = cx0; cx <= cx1; cx++) {
      const r = hash2(cx, cy), tx = (cx + hash2(cx, cy + 99)) * cell, ty = (cy + hash2(cx + 77, cy)) * cell;
      const pi = Math.floor((tx - x0) / u), pj = Math.floor((ty - y0) / u); if (pi < -4 || pj < -6 || pi >= w + 4 || pj >= h + 4) continue;
      const p = Pt[Math.max(0, Math.min(h - 1, pj)) * w + Math.max(0, Math.min(w - 1, pi))]; if (!p || p.wasser) continue;
      let dens = p.wald; for (const o of near) if (Math.hypot(tx - o.x, ty - o.y) < o.r * 1.9) dens *= 0.1;
      if (r > dens * 0.9) {
        if (r < 0.06 + p.wald * 0.3 && p.h < 0.42 && !p.frost) { const b = Math.max(1, Math.round(1.6 / u)), bc = p.insel ? (r < 0.02 ? [206, 84, 120] : [104, 132, 62]) : busch(r, jz); for (let jj = -b; jj <= 0; jj++) for (let ii = -b; ii <= b; ii++) if (ii * ii + (jj + b / 2) * (jj + b / 2) * 2 <= b * b + 1) put(buf, w, h, pi + ii, pj + jj, jj === -b && jz === 'winter' && !p.insel ? SZ.schnee : bc, 0.9); }
        continue;
      }
      const tanne = p.laub < hash2(cx + 5, cy - 3), sz = Math.max(1, Math.round((tanne ? 3.2 : 2.6) / u));
      if (p.insel && p.h < 0.3 && p.boden !== 3) palme(buf, w, h, pi, pj, Math.max(2, Math.round(4 / u)), r); else stampTree(buf, w, h, pi, pj, sz, tanne, r, p.insel ? 'sommer' : jz);
    }
  }
  return buf;
}
function put(buf, w, h, x, y, c, a = 1) { if (x < 0 || y < 0 || x >= w || y >= h) return; const o = (y * w + x) * 4; buf[o] = buf[o] * (1 - a) + c[0] * a; buf[o + 1] = buf[o + 1] * (1 - a) + c[1] * a; buf[o + 2] = buf[o + 2] * (1 - a) + c[2] * a; }
function busch(r, jz) {
  if (jz === 'winter') return SZ.kahl2;
  if (jz === 'herbst') return SZ.herbst[(r * 97 | 0) % 5];
  if (jz === 'fruehling') return r < 0.02 ? SZ.bluete[0] : r < 0.035 ? SZ.frisch : PAL.baum2;
  return r < 0.03 ? PAL.baumhell : PAL.baum2;
}
function palme(buf, w, h, x, y, s, r) {
  for (let i = -s; i <= s; i++) put(buf, w, h, x + i + 1, y + 1, [30, 40, 30], 0.3);
  const k = r < 0.5 ? 1 : -1; for (let j = 0; j <= s * 1.6; j++) put(buf, w, h, x + Math.round(k * (j / s) ** 2 * 0.5), y - j, j % 2 ? [132, 98, 62] : [108, 78, 48]);
  const tx = x + Math.round(k * 1.28), ty = y - Math.round(s * 1.6);
  for (const [dx, dy] of [[-1, 0], [1, 0], [-1, -0.6], [1, -0.6], [-0.3, -1], [0.3, -1]]) for (let t = 1; t <= s; t++) put(buf, w, h, tx + Math.round(dx * t), ty + Math.round(dy * t + (t / s) ** 2 * s * 0.55), t < s * 0.5 ? [72, 132, 58] : [104, 160, 70]);
}
function stampTree(buf, w, h, x, y, s, tanne, r, jz = 'sommer') {
  const winter = jz === 'winter';
  // Schatten nach Südost
  for (let j = 0; j <= s; j++) for (let i = -s; i <= s; i++) if (i * i + j * j * 2 <= s * s) put(buf, w, h, x + i + 1, y + j + 1, winter ? [90, 110, 140] : [20, 30, 18], winter ? 0.3 : 0.35);
  if (tanne) {
    for (let j = -s * 2; j <= 0; j++) {
      const ww = Math.round((j + s * 2) / 2);
      for (let i = -ww; i <= ww; i++) {
        let c = i < 0 ? PAL.tanne2 : PAL.tanne;
        // Schnee liegt auf den oberen Kanten der Äste
        if (winter && (i === -ww || (j + s * 2) % 3 === 0) && i <= 0) c = i < 0 ? SZ.schnee : SZ.schneeS;
        put(buf, w, h, x + i, y + j, c);
      }
    }
    return;
  }
  if (winter) {
    // kahler Laubbaum: Stamm und ein paar Äste, Schnee obenauf
    for (let j = -s * 2; j <= 1; j++) put(buf, w, h, x, y + j, PAL.stamm);
    for (let k = 1; k <= s; k++) { put(buf, w, h, x - k, y - s - k, SZ.kahl); put(buf, w, h, x + k, y - s - k + 1, SZ.kahl); if (k === s) { put(buf, w, h, x - k, y - s - k - 1, SZ.schnee); put(buf, w, h, x + k, y - s - k, SZ.schnee); } }
    put(buf, w, h, x, y - s * 2 - 1, SZ.schnee);
    return;
  }
  let c = r < 0.3 ? PAL.baum2 : PAL.baum, hell = PAL.baumhell;
  if (jz === 'herbst') { c = SZ.herbst[(r * 53 | 0) % 5]; hell = mix(c, [240, 210, 120], 0.35); }
  if (jz === 'fruehling') { if (r < 0.14) { c = SZ.bluete[(r * 71 | 0) % 3]; hell = SZ.bluete[1]; } else { c = mix(c, SZ.frisch, 0.3); hell = SZ.frisch; } }
  for (let j = -s * 2; j <= 0; j++) for (let i = -s; i <= s; i++) { const dy = j + s; if (i * i + dy * dy <= s * s + 1) put(buf, w, h, x + i, y + j, (i < 0 && dy < 0) ? hell : c); }
  put(buf, w, h, x, y + 1, PAL.stamm);
}

/* ---------- Hilfen für Wege und Ziele ---------- */
export function kosten(x, y) {
  const p = punkt(x, y);
  if (p.wasser === 1 || p.wasser === 3) return Infinity;
  return 1 + (p.wasser === 2 ? 14 : 0) + (p.wasser === 4 ? 4 : 0) + Math.max(0, p.h - 0.28) * 26 + p.wald * 1.6 + p.moor * 3;
}
