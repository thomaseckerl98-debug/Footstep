// Mossheart Hintergründe: für jede Gegend Ferne (Himmel, Berge, Wasser, Riesenbäume …), Waldsaum am Horizont und Vordergrund.
import {
  W, H, K, rng, makeNoise, N1, N2, N3, N4, clamp, mix, mul, add, sc, hex, step, lit, fog,
  drawSky, mountain, conifer, blobTree, mtnTop, PEAK, WX0, WX1, WW, RAND,
} from './core.js?v=3';
import * as CORE from './core.js?v=3';

const S = () => CORE.S, T = () => CORE.T;
const flat = (base, k = 0.75) => mul(base, add(CORE.AMB, sc(CORE.LIGHT, k)));
const HZ = () => CORE.HAZE;

/* ---------- kleine Bausteine ---------- */
export function bush(L, x, y, rx, ry, cols, fogT = 0, snowTop = false) {
  const n = 2 + Math.round(rx / 2.5);
  for (let b = 0; b < n; b++) {
    const bx = x + (n > 1 ? (b / (n - 1) - 0.5) * rx * 1.5 : 0) + (N4.noise(x + b * 7, y) - 0.5) * 3, br = ry * (0.55 + N4.noise(b * 2.3, x * 0.31) * 0.5), by = y - br * 0.75 - N4.noise(b * 3.1, x * 0.2) * ry * 0.35;
    for (let yy = -br; yy <= br * 0.75; yy++) for (let xx = -br * 1.25; xx <= br * 1.25; xx++) {
      const dx = xx / (br * 1.25), dy = yy / br, d = dx * dx + dy * dy; if (d > 1) continue;
      if (d > 0.55 && N3.noise((bx + xx) * 0.7, (by + yy) * 0.7) > 0.78) continue;
      let c = lit(hex(cols[dy < -0.35 ? 2 : dy < 0.25 ? 1 : 0]), dx * 0.85, dy * 0.8 - 0.35, Math.sqrt(1 - d), 3);
      if (snowTop && dy < -0.25 && N3.noise((bx + xx) * 0.5, (by + yy) * 0.9) > 0.35) c = lit(hex('#eef1f4'), dx, -0.8, 0.6, 2);
      L.set(bx + xx, by + yy, fog(c, fogT));
    }
  }
}
export function birch(L, x, by, h, fogT = 0) {
  const lean = (N4.noise(x * 0.1, 3) - 0.5) * 0.25, tw = Math.max(1.5, h * 0.045);
  for (let k = 0; k < h * 0.92; k++) {
    const t = k / h, cx = x + lean * k, w = tw * (1 - t * 0.6);
    for (let i = -w; i <= w; i += 0.5) {
      const u = i / w, mark = N3.noise(x * 0.3 + i * 0.6, k * 0.55) > 0.72;
      L.set(cx + i, by - k, fog(mark ? flat(hex('#2a2622'), 0.7) : lit(hex('#e8e4da'), u, 0, Math.sqrt(1 - u * u * 0.9), 3), fogT));
    }
    if (k > h * 0.45 && k % 7 === 3) { const dir = (k % 14 < 7) ? 1 : -1; for (let j = 0; j < h * 0.12; j++) L.set(cx + dir * j, by - k - j * 0.6, fog(flat(hex('#4a4038'), 0.7), fogT)); }
  }
  const leaf = S().leaf; if (!leaf) return;
  const lc = S().particles === 'leaves' ? ['#b8862a', '#e0b040', '#f2d36a'] : S().particles === 'petals' ? ['#6a9a3a', '#9cc458', '#cfe58a'] : ['#4f7f3c', '#79a84a', '#a8cc6a'];
  const r = rng(Math.round(x * 31 + by));
  for (let i = 0; i < h * 1.6; i++) {
    const a = r() * Math.PI * 2, d = Math.sqrt(r()) * h * 0.32, px = x + lean * h * 0.7 + Math.cos(a) * d * 0.8, py = by - h * 0.7 + Math.sin(a) * d * 0.9;
    const rad = 1 + r() * 1.6;
    for (let yy = -rad; yy <= rad; yy++) for (let xx = -rad; xx <= rad; xx++) if (xx * xx + yy * yy <= rad * rad) {
      const v = clamp(((px + xx - x) * CORE.LDIR[0] + (py + yy - (by - h * 0.7)) * CORE.LDIR[1]) / (h * 0.3) * 0.5 + 0.5);
      L.set(px + xx, py + yy, fog(flat(hex(lc[v > 0.66 ? 2 : v > 0.33 ? 1 : 0]), 0.85), fogT));
    }
  }
}
function boulder(L, cx, cy, rx, ry, base = '#7d8496', fogT = 0, mossK = 0) {
  const nz = makeNoise(Math.round(cx * 7 + cy * 3));
  for (let y = Math.floor(cy - ry); y <= cy + ry * 0.4; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) {
    const dx = (x - cx) / rx, dy = (y - cy) / ry; if (dx * dx + dy * dy > 1 - nz.noise(x * 0.2, y * 0.2) * 0.3) continue;
    const f = nz.ridged(x * 0.09, y * 0.11, 3), n = [dx + (nz.noise(x * 0.1, y * 0.1) - 0.5) * 1.2, dy - 0.45 + (f - 0.5) * 0.8, 0.7], l = Math.hypot(...n);
    let col = lit(hex(base), n[0] / l, n[1] / l, n[2] / l, 3);
    if (dy < -0.2 && nz.noise(x * 0.3, y * 0.3) > 0.55 - mossK) col = S().groundSnow ? lit(hex('#eef1f4'), 0, -1, 0.5, 2) : lit(hex(mossK > 0.2 ? '#4f7a34' : S().grass[1]), n[0] / l, -0.8, 0.6, 2);
    L.set(x, y, fog(col, fogT));
  }
}
export { boulder };
function stone(L, x, by, w, h, fogT) {
  for (let k = 0; k < h; k++) { const t = k / h, half = w * (1 - t * t * 0.35) * (k > h - 2 ? 0.8 : 1); for (let i = -half; i <= half; i++) { const u = i / half; L.set(x + i, by - k, fog(lit(hex(N3.noise((x + i) * 0.5, k * 0.4) > 0.66 ? '#6f7568' : '#8c8f86'), u * 0.9, -0.2 - t * 0.3, Math.sqrt(1 - u * u * 0.8), 3), fogT)); } }
}
function fern(L, x, y, s, fogT = 0, col = null) {
  const winter = S().groundSnow, c1 = col || (winter ? '#5a6e60' : '#4f7f3c'), c2 = col || (winter ? '#7a8a80' : '#7fa652');
  for (let f = 0; f < 5; f++) { const a = -Math.PI / 2 + (f - 2) * 0.48, len = (3 + (f % 3)) * s; for (let t = 0; t < len; t++) L.set(x + Math.cos(a) * t * 1.3, y + Math.sin(a) * t + (t * t) / (len * 3), fog(lit(hex(t > len * 0.55 ? c2 : c1), Math.cos(a), -0.5, 0.6, 2), fogT)); }
}
// sanfte Hügelkette
function hills(L, topFn, opts) {
  const { yEnd = H, cols, fogT = 0, seed = 1, heather = 0 } = opts, nz = makeNoise(seed);
  for (let x = WX0; x < WX1; x++) {
    const top = topFn(x), top2 = topFn(x + 2);
    for (let y = Math.max(0, Math.floor(top)); y < yEnd; y++) {
      const slope = (top2 - top) * 0.4, n = [slope, -0.6 - clamp((y - top) / 60) * 0.3, 0.7], l = Math.hypot(...n);
      const v = nz.fbm(x * 0.02, y * 0.05, 4), patch = nz.noise(x * 0.012, y * 0.03);
      let base = cols[v > 0.62 ? 2 : v > 0.42 ? 1 : 0];
      if (heather && patch > 1 - heather && !S().groundSnow) base = N3.noise(x * 0.4, y * 0.5) > 0.5 ? S().heather : '#6a4a5a';
      let col = lit(hex(base), n[0] / l, n[1] / l, n[2] / l, 3);
      if (y - top < 2) col = sc(col, 1.06);
      L.set(x, y, fog(col, fogT + clamp((y - top) / 200) * 0.05));
    }
  }
}
// Spiegelung einer Linie in Wasser: Pixel oberhalb von yLine werden nach unten gespiegelt (gestört, abgedunkelt)
function waterBand(L, y0, y1, xFrom, xTo, opts = {}) {
  const deep = hex(opts.deep || '#2c5468'), shallow = hex(opts.shallow || '#5a8aa0'), [sx] = T().sun.map((v) => v * K);
  const src = (x, y) => (L.has(x, y) ? L.get(x, y) : HZ());
  const rows = [];
  for (let y = y0; y < y1; y++) {
    const t = (y - y0) / Math.max(1, y1 - y0), row = [];
    for (let x = xFrom; x < xTo; x++) {
      const wob = Math.round(Math.sin(y * 0.9 + x * 0.05) * (0.6 + t * 1.6) + N4.noise(x * 0.15, y * 0.8) * 1.2 - 0.6);
      const my = Math.round(y0 - (y - y0) * 1.05 - 1), refl = src(clamp(x + wob, WX0, WX1 - 1), clamp(my, 0, H - 1));
      let c = mix(mul(refl, [0.78, 0.86, 0.95]), mix(shallow, deep, t), 0.32 + t * 0.35);
      if (Math.abs(N4.noise(x * 0.06, y * 0.9) - 0.5) < 0.03) c = mix(c, add(c, sc(CORE.LIGHT, 0.25)), 0.7); // Wellenlinien
      if (T().body === 'sun' && Math.abs(x - sx) < 18 + t * 40 && N3.noise(x * 0.4, y * 1.3) > 0.62) c = add(c, sc(CORE.LIGHT, 0.35)); // Sonnenglitzern
      if (T().body === 'moon' && Math.abs(x - sx) < 10 + t * 20 && N3.noise(x * 0.4, y * 1.3) > 0.7) c = add(c, [0.25, 0.27, 0.32]);
      row.push([x, c]);
    }
    rows.push([y, row]);
  }
  for (const [y, row] of rows) for (const [x, c] of row) L.set(x, y, c);
}
function reflectRegion(L, x0, x1, ySrc0, yLine, yMax, tint = [0.72, 0.8, 0.9]) {
  const out = [];
  for (let y = yLine + 1; y <= yMax; y++) {
    const sy = yLine - (y - yLine); if (sy < ySrc0) break;
    for (let x = x0; x <= x1; x++) if (L.has(x, sy) && L.has(x, y)) { const wob = Math.round(Math.sin(y * 1.1 + x * 0.1) * 0.8); if (L.has(x + wob, sy)) out.push([x, y, mix(mul(L.get(x + wob, sy), tint), L.get(x, y), 0.35)]); }
  }
  for (const [x, y, c] of out) L.set(x, y, c);
}
function hazeBand(L, yA, yB, yMid, half, gain = 0.8) {
  const HZc = HZ();
  for (let y = yA; y < yB; y++) for (let x = WX0; x < WX1; x++) { const n = N1.fbm(x * 0.008, y * 0.033, 4); const t = clamp(1 - Math.abs(y - yMid) / half) * (n > 0.45 ? 1 : 0.55); if (t > 0.35) L.set(x, y, mix(L.has(x, y) ? L.get(x, y) : HZc, HZc, step(t * gain, 3))); }
}
function conBelt(L, r, belts, xFrom = WX0, xTo = WX1, opts = {}) {
  // Anzahl gilt für die alte Breite: in den Rändern gleich dicht
  const fak = xFrom === WX0 && xTo === WX1 ? WW / W : 1;
  for (const [y0, y1, n0, hh, fogT] of belts) {
    const n = Math.round(n0 * fak), list = []; for (let i = 0; i < n; i++) list.push([xFrom + r() * (xTo - xFrom), y0 + r() * (y1 - y0)]); list.sort((a, b) => a[1] - b[1]);
    for (const [x, y] of list) conifer(L, x, y, hh * (0.7 + r() * 0.6), hh * 0.22 * (0.8 + r() * 0.4), { fogT, ...opts });
  }
}
// Felswand: senkrechte Klüfte, kantige Facetten im gestuften Licht, sanfte Schichtung, vereinzelte Grasbänder
function cliffWall(L, topFn, opts) {
  const { yEnd, faceSign = 1, cols = ['#9a5a3c', '#b4704a', '#8a5038', '#c08a5a'], fogBase = 0.05, fogGain = 0.35, seed = 5, strata = 0.6 } = opts, nz = makeNoise(seed);
  const lx = Math.sign(CORE.LDIR[0] || 1);
  for (let x = WX0; x < WX1; x++) {
    const top = topFn(x); if (top >= yEnd) continue;
    for (let y = Math.max(0, Math.floor(top)); y < yEnd; y++) {
      // Facetten: gestreckt in der Senkrechten (Klüfte), Kanten über Quantisierung
      const u = x * 0.035, v = y * 0.012, f = nz.ridged(u, v, 4), fr = nz.ridged(u + 0.035, v, 4), fd = nz.ridged(u, v + 0.012, 4);
      const gx = (fr - f) * 18, gy = (fd - f) * 10;
      const face = step(clamp(0.55 + faceSign * lx * 0.25 - gx * lx * 0.9 - gy * 0.5), 3);
      const band = Math.floor((y + nz.noise(x * 0.01, y * 0.005) * 22) / 13);
      const base = strata > 0 && nz.noise(band * 1.7, 2) < strata ? cols[Math.abs(band) % cols.length] : cols[0];
      let col = flat(hex(base), 0.38 + face * 0.55);
      if (Math.abs(fr - f) > 0.09) col = sc(col, 0.74); // Klüfte
      const ledge = (y + Math.round(nz.noise(x * 0.01, y * 0.005) * 22)) % 13 === 0 && nz.noise(x * 0.05, band) > 0.58;
      if (ledge) col = S().groundSnow ? flat(hex('#eef1f4'), 0.85) : flat(hex(nz.noise(x * 0.4, y) > 0.5 ? S().grass[1] : S().grass[0]), 0.7);
      if (y - top < 2) col = S().groundSnow ? flat(hex('#eef1f4'), 0.9) : flat(hex(base), 0.95);
      L.set(x, y, fog(col, fogBase + clamp((y - top) / 260) * fogGain));
    }
  }
}
function giantTrunk(L, x, by, w, fogT, mossy = true) {
  const nz = makeNoise(Math.round(x * 13)), lean = (nz.noise(1, 2) - 0.5) * 0.08;
  for (let y = 0; y <= by; y++) {
    const k = by - y, flare = k < w * 0.9 ? 1 + Math.pow(1 - k / (w * 0.9), 2.2) * 1.3 : 1, half = (w / 2) * flare * (1 + nz.noise(y * 0.02, 3) * 0.08), cx = x + lean * (by - y);
    for (let i = -half; i <= half; i++) {
      const u = i / half, bark = nz.noise((cx + i) * 0.35, y * 0.04), ridge = Math.sin((i / (w * 0.08)) + bark * 3) > 0.6;
      let col = lit(hex(ridge ? '#4a3a2e' : '#5e4a3a'), u * 0.95, 0, Math.sqrt(Math.max(0, 1 - u * u)), 3);
      if (mossy && nz.noise((cx + i) * 0.08, y * 0.03) > 0.52 - (u < 0 ? 0.12 : 0)) col = lit(hex(nz.noise((cx + i) * 0.5, y * 0.2) > 0.5 ? '#4f7a34' : '#3d6a2c'), u * 0.9, -0.2, 0.8, 3);
      // Wurzelfüße: Ausläufer am Boden
      if (k < w * 0.5 && Math.abs(u) > 0.55 && nz.noise((cx + i) * 0.2, 9) < 0.3) continue;
      L.set(cx + i, y, fog(col, fogT));
    }
  }
}
function canopy(L, bottomFn, fogT = 0) {
  const leaf = S().leaf ? ['#1f3a22', '#2e5230', '#4b7243'] : ['#3a3a3e', '#4a4a50', '#5a5a62'];
  for (let x = WX0; x < WX1; x++) {
    const b = bottomFn(x);
    for (let y = 0; y < b; y++) {
      const n = N2.fbm(x * 0.03, y * 0.05, 4), hole = N1.fbm(x * 0.012 + 3, y * 0.02, 3) > 0.66 && y < b - 12;
      if (hole) continue;
      const v = clamp(n * 1.2 - (y > b - 8 ? 0.15 : 0));
      L.set(x, y, fog(flat(hex(leaf[v > 0.6 ? 2 : v > 0.42 ? 1 : 0]), 0.8), fogT));
    }
  }
}

/* ======================================================================
   Ferne je Gegend (Ebene back)
   ====================================================================== */
export const BACKDROP = {
  hochtal(back, L, r) {
    drawSky(back);
    mountain(back, (x) => 285 - N3.ridged(x * 0.0067, 1.7, 5) * 105, { seed: 9, fogBase: 0.6, fogGain: 0.3, rock: '#76819a', snow: '#e8ecf2', yEnd: 354, faceX: 450 });
    mountain(back, (x) => mtnTop(x / K) * K - 33, { seed: 3, fogBase: 0.2, fogGain: 0.55, rock: '#6a7690', snow: '#f1eee6', yEnd: 372, faceX: PEAK * K });
    hazeBand(back, 285, 376, 339, 36);
    conBelt(back, r, [[327, 348, 900, 19, 0.58], [339, 363, 800, 30, 0.4], [351, 375, 640, 45, 0.22]]);
  },
  seeufer(back, L, r) {
    drawSky(back);
    mountain(back, (x) => 268 - N3.ridged(x * 0.006 + 4, 1.7, 5) * 70 - Math.pow(Math.max(0, 1 - Math.abs(x - 300) / 260), 1.4) * 60, { seed: 21, fogBase: 0.55, fogGain: 0.25, rock: '#7a86a0', snow: '#eef0f4', yEnd: 330, faceX: 320 });
    // bewaldete Uferberge links und rechts
    hills(back, (x) => 300 + Math.min(Math.abs(x - 470) * 0.0, 0) - Math.max(0, 1 - x / 300) * 70 - Math.max(0, (x - 660) / 300) * 80 + N2.fbm(x * 0.02, 3, 3) * 8, { yEnd: 330, cols: ['#2c4632', '#36553a', '#46684a'], fogT: 0.32, seed: 4 });
    conBelt(back, r, [[300, 322, 875, 14, 0.42]], WX0, 320); conBelt(back, r, [[296, 322, 910, 15, 0.42]], 640, WX1);
    conBelt(back, r, [[314, 322, 600, 9, 0.5]]);
    const { y0, y1 } = L.lake;
    waterBand(back, y0, y1 + 30, WX0, WX1, { deep: '#25485e', shallow: '#4f7f98' });
    // kleine Insel mit Nadelbäumen
    const ix = 640, iy = 334;
    for (let y = iy - 6; y <= iy + 1; y++) for (let x = ix - 26; x <= ix + 26; x++) { const dx = (x - ix) / 26, dy = (y - iy) / 7; if (dx * dx + dy * dy > 1 - N3.noise(x * 0.3, y) * 0.3) continue; back.set(x, y, fog(lit(hex('#6f7a6a'), dx, -0.6, 0.7, 3), 0.25)); }
    for (let i = 0; i < 9; i++) conifer(back, ix - 18 + i * 4.4 + r() * 2, iy - 2 + r() * 2, 12 + r() * 12, 3.5, { fogT: 0.25 });
    reflectRegion(back, ix - 30, ix + 30, iy - 40, iy + 1, iy + 26);
    hazeBand(back, 300, 330, 318, 14, 0.7);
  },
  klamm(back, L, r) {
    drawSky(back);
    mountain(back, (x) => 250 - N3.ridged(x * 0.008 + 9, 1.7, 5) * 60 - Math.pow(Math.max(0, 1 - Math.abs(x - 480) / 160), 1.3) * 70, { seed: 33, fogBase: 0.6, fogGain: 0.25, rock: '#7a86a0', snow: '#eef0f4', yEnd: 350, faceX: 480 });
    hazeBand(back, 300, 360, 336, 26);
    conBelt(back, r, [[336, 352, 260, 16, 0.5], [346, 366, 200, 24, 0.36]], 320, 650);
    const lw = (x) => (x > 400 ? 999 : 58 + Math.pow(Math.max(0, x) / 400, 2.2) * 250 + N2.ridged(x * 0.03, 3, 4) * 34 - Math.max(0, Math.sin(x * 0.07)) * 10);
    const rw = (x) => (x < 570 ? 999 : 64 + Math.pow(Math.max(0, W - x) / 390, 2.2) * 245 + N2.ridged(x * 0.03 + 7, 3, 4) * 34);
    cliffWall(back, lw, { yEnd: 392, faceSign: 1, seed: 7, fogBase: 0.04 });
    cliffWall(back, rw, { yEnd: 392, faceSign: -1, seed: 8, fogBase: 0.04 });
    // Kiefern auf den Felsbändern
    for (let i = 0; i < 26; i++) { const left = i % 2 === 0, x = left ? r() * 330 : 600 + r() * 360, top = left ? lw(x) : rw(x); if (top > 360) continue; const y = top + 20 + r() * 140; if (y > 380) continue; conifer(back, x, y, 10 + r() * 12, 3, { fogT: 0.12 + (y - top) / 900 }); }
    { const rr = rng(61); for (let i = 0; i < 24; i++) { const left = i % 2 === 0, x = left ? WX0 + rr() * RAND : W + rr() * RAND, top = left ? lw(x) : rw(x); if (top > 360) continue; const y = top + 20 + rr() * 140; if (y > 380) continue; conifer(back, x, y, 10 + rr() * 12, 3, { fogT: 0.12 + (y - top) / 900 }); } }
  },
  heide(back, L, r) {
    drawSky(back);
    const g = S().grass;
    // ferne, blaue Hügelketten statt hoher Berge
    hills(back, (x) => 278 + Math.sin(x * 0.006 + 2) * 12 + Math.sin(x * 0.017) * 5 + N3.fbm(x * 0.01, 3, 3) * 8, { yEnd: 330, cols: ['#5a6a7a', '#64748a', '#6e7e94'], fogT: 0.5, seed: 9 });
    hills(back, (x) => 292 + Math.sin(x * 0.008 + 5) * 10 + N2.fbm(x * 0.012, 3, 3) * 8, { yEnd: 335, cols: ['#4e6058', '#5a6c62', '#66786c'], fogT: 0.4, seed: 10 });
    hills(back, (x) => 304 + Math.sin(x * 0.009 + 1) * 10 + Math.sin(x * 0.003) * 8 + N1.fbm(x * 0.01, 3, 3) * 6, { yEnd: 345, cols: [g[0], g[1], g[2]], fogT: 0.3, seed: 2, heather: 0.35 });
    hills(back, (x) => 318 + Math.sin(x * 0.007 + 3) * 12 + Math.sin(x * 0.013) * 5 + N2.fbm(x * 0.01, 3, 3) * 6, { yEnd: 362, cols: [g[0], g[1], g[2]], fogT: 0.16, seed: 3, heather: 0.5 });
    // Steinkreis auf dem Hügel
    const hx = 300, hy = 322 + Math.sin(300 * 0.007 + 3) * 12 + Math.sin(300 * 0.013) * 5;
    for (let i = 0; i < 9; i++) { const a = (i / 9) * Math.PI * 2, x = hx + Math.cos(a) * 26, y = hy + 6 + Math.sin(a) * 5; stone(back, x, y, 2.2, 8 + (i % 3) * 2.5, 0.14); }
    for (let i = 0; i < 18; i++) { const x = 560 + r() * 360, y = 330 + r() * 16; birch(back, x, y, 12 + r() * 8, 0.32); }
    hills(back, (x) => 334 + Math.sin(x * 0.011) * 8 + N3.fbm(x * 0.012, 3, 3) * 8, { yEnd: 380, cols: [g[0], g[1], g[2]], fogT: 0.12, seed: 5, heather: 0.5 });
    hazeBand(back, 314, 344, 330, 14, 0.45);
  },
  urwald(back, L, r) {
    drawSky(back);
    const GH = mul(hex('#9cb894'), add(CORE.AMB, sc(CORE.LIGHT, 0.8)));
    for (let y = 0; y < H; y++) for (let x = WX0; x < WX1; x++) back.set(x, y, mix(back.get(x, y), GH, step(clamp((y - 40) / 230), 6) * 0.85));
    // ferne Baumriesen im Dunst
    for (let i = 0; i < 12; i++) giantTrunk(back, 30 + i * 82 + r() * 40, 330 + r() * 10, 14 + r() * 10, 0.58);
    const ru = rng(63); for (const i of [-3, -2, -1, 12, 13, 14]) giantTrunk(back, 30 + i * 82 + ru() * 40, 330 + ru() * 10, 14 + ru() * 10, 0.58);
    hazeBand(back, 250, 360, 320, 50, 0.7);
    conBelt(back, r, [[318, 340, 300, 20, 0.14]], 0, W, { dark: '#1e3a26', mid: '#2c5234', litC: '#4a7444', snow: false });
    for (let i = 0; i < 7; i++) giantTrunk(back, 60 + i * 140 + r() * 60, 352 + r() * 8, 26 + r() * 14, 0.3);
    for (const i of [-2, -1, 7, 8]) giantTrunk(back, 60 + i * 140 + ru() * 60, 352 + ru() * 8, 26 + ru() * 14, 0.3);
    canopy(back, (x) => 70 + N2.fbm(x * 0.008, 3, 3) * 70 + Math.sin(x * 0.02) * 10, 0.15);
    for (let i = 0; i < 4; i++) giantTrunk(back, [40, 300, 640, 900][i] + r() * 30, 372, 44 + r() * 18, 0.1);
    for (const x of [-170, 1110]) giantTrunk(back, x + ru() * 30, 372, 44 + ru() * 18, 0.1);
    for (let i = 0; i < 40; i++) bush(back, r() * W, 352 + r() * 22, 6 + r() * 10, 5 + r() * 6, ['#24432a', '#33583a', '#4b7244'], 0.2);
    for (let i = 0; i < 20; i++) bush(back, i % 2 ? WX0 + ru() * RAND : W + ru() * RAND, 352 + ru() * 22, 6 + r() * 10, 5 + r() * 6, ['#24432a', '#33583a', '#4b7244'], 0.2);
    // Dunst grün färben
    const HZc = CORE.HAZE;
    for (let i = 0; i < WW * H; i++) { if (!back.a[i]) continue; const c = [back.c[i * 3], back.c[i * 3 + 1], back.c[i * 3 + 2]], d = Math.hypot(c[0] - HZc[0], c[1] - HZc[1], c[2] - HZc[2]), w = clamp(1 - d * 2.2); if (w > 0) { const m = mix(c, mix(c, GH, 0.7), w); back.c[i * 3] = m[0]; back.c[i * 3 + 1] = m[1]; back.c[i * 3 + 2] = m[2]; } }
  },
  fjord(back, L, r) {
    drawSky(back);
    // Meer bis zum Horizont
    const seaY = 300;
    for (let y = seaY; y < H; y++) for (let x = WX0; x < WX1; x++) back.set(x, y, HZ());
    // ferne Inseln am Horizont
    for (const [ix, iw, ih] of [[180, 60, 7], [520, 40, 5], [760, 90, 9]]) for (let x = ix - iw; x <= ix + iw; x++) { const t = 1 - Math.abs(x - ix) / iw, h = Math.pow(t, 0.6) * ih * (0.8 + N2.noise(x * 0.1, 3) * 0.4); for (let y = seaY - h; y <= seaY; y++) back.set(x, y, fog(hex('#55627a'), 0.7)); }
    waterBand(back, seaY, H, WX0, WX1, { deep: '#1e4660', shallow: '#3f7290' });
    // steile Fjordwände links und rechts, die ins Wasser fallen
    const lw = (x) => (x > 360 ? 999 : 60 + Math.pow(Math.max(0, x) / 360, 1.8) * 260 + N2.ridged(x * 0.025, 3, 4) * 30);
    const rw = (x) => (x < 640 ? 999 : 50 + Math.pow(Math.max(0, W - x) / 320, 1.9) * 280 + N2.ridged(x * 0.025 + 5, 3, 4) * 30);
    mountain(back, (x) => (x > 480 ? 999 : 160 + Math.pow(Math.max(0, x - 120) / 360, 1.6) * 170 - N3.ridged(x * 0.01, 1.7, 4) * 30), { seed: 51, fogBase: 0.5, fogGain: 0.2, rock: '#6a7690', snow: '#eef0f4', yEnd: seaY + 2, faceX: 200 });
    cliffWall(back, lw, { yEnd: 380, faceSign: 1, seed: 11, cols: ['#6a7480', '#7a848e', '#5e6874', '#848c96'], fogBase: 0.1, fogGain: 0.25, strata: 0.25 });
    cliffWall(back, rw, { yEnd: 380, faceSign: -1, seed: 12, cols: ['#6a7480', '#7a848e', '#5e6874', '#848c96'], fogBase: 0.08, fogGain: 0.25, strata: 0.25 });
    for (let i = 0; i < 40; i++) { const left = i % 2 === 0, x = left ? r() * 320 : 650 + r() * 300, top = left ? lw(x) : rw(x); if (top > 330) continue; const y = top + 16 + r() * 160; if (y > 360) continue; conifer(back, x, y, 8 + r() * 10, 2.6, { fogT: 0.18 + (y - top) / 1000 }); }
    { const rr = rng(67); for (let i = 0; i < 36; i++) { const left = i % 2 === 0, x = left ? WX0 + rr() * RAND : W + rr() * RAND, top = left ? lw(x) : rw(x); if (top > 330) continue; const y = top + 16 + rr() * 160; if (y > 360) continue; conifer(back, x, y, 8 + rr() * 10, 2.6, { fogT: 0.18 + (y - top) / 1000 }); } }
  },
};

/* ======================================================================
   Waldsaum / Horizontkante je Gegend (Ebene mid, liegt über dem Grund)
   ====================================================================== */
export const FRINGE = {
  hochtal(mid, L, r) { forestFringe(mid, L, r, 'nadel'); },
  seeufer(mid, L, r) {
    const sea = S(), winter = sea.groundSnow;
    for (let x = WX0; x < WX1; x++) { const hy = L.horizon(x); for (let k = 0; k < 3; k++) mid.set(x, hy + k, flat(hex(winter ? '#d8dde6' : k === 0 ? '#b8a87a' : '#9a8a60'), 0.8)); }
    const items = [];
    for (let x = WX0 - 6; x < WX1 + 6; x += 3 + r() * 7) { const hy = L.horizon(x), k = r(); if (k < 0.3) items.push(['reed', x, hy + 3 + r() * 4]); else if (k < 0.5) items.push(['bush', x, hy + 4 + r() * 4]); else if (k < 0.58) items.push(['tree', x, hy + 6 + r() * 4]); }
    items.sort((a, b) => a[2] - b[2]);
    for (const [kind, x, y] of items) {
      if (kind === 'reed') for (let b = 0; b < 4; b++) { const hh = 4 + r() * 6; for (let k = 0; k < hh; k++) mid.set(x + b - 2 + (k / hh) * (b - 1.5) * 0.6, y - k, flat(hex(winter ? '#a89878' : k > hh - 2 ? '#c9a95a' : '#6a8a42'), k > hh * 0.6 ? 0.9 : 0.6)); }
      else if (kind === 'bush') bush(mid, x, y, 3 + r() * 4, 2.5 + r() * 3, winter ? ['#24382c', '#34503e', '#4a6650'] : ['#2f5a34', '#4f7f3c', '#7fa652'], 0.06, !!winter);
      else birchOr(mid, L, x, y, 14 + r() * 14);
    }
    grassHalme(mid, L, r);
  },
  klamm(mid, L, r) {
    const items = [];
    for (let x = WX0 - 6; x < WX1 + 6; x += 4 + r() * 8) { const hy = L.horizon(x), k = r(); if (k < 0.35) items.push(['rock', x, hy + 3 + r() * 5]); else if (k < 0.6) items.push(['bush', x, hy + 3 + r() * 4]); else if (k < 0.72) items.push(['tree', x, hy + 4 + r() * 5]); }
    items.sort((a, b) => a[2] - b[2]);
    for (const [kind, x, y] of items) {
      if (kind === 'rock') boulder(mid, x, y, 4 + r() * 7, 3 + r() * 4, '#8a6a58', 0.08);
      else if (kind === 'bush') bush(mid, x, y, 3 + r() * 3, 2 + r() * 3, S().groundSnow ? ['#24382c', '#34503e', '#4a6650'] : ['#3a5030', '#56703e', '#7a9050'], 0.06, !!S().groundSnow);
      else conifer(mid, x, y, 14 + r() * 18, 4 + r() * 2, { fogT: 0.05, dark: '#1f3a26', mid: '#2e5232', litC: '#4b7243' });
    }
    grassHalme(mid, L, r);
  },
  heide(mid, L, r) {
    const items = [];
    for (let x = WX0 - 6; x < WX1 + 6; x += 3 + r() * 6) { const hy = L.horizon(x), k = r(); if (k < 0.45) items.push(['heather', x, hy + 3 + r() * 5]); else if (k < 0.6) items.push(['birch', x, hy + 5 + r() * 5]); else if (k < 0.75) items.push(['gorse', x, hy + 3 + r() * 4]); }
    items.sort((a, b) => a[2] - b[2]);
    const winter = S().groundSnow, spring = S().particles === 'petals';
    for (const [kind, x, y] of items) {
      if (kind === 'heather') bush(mid, x, y, 3 + r() * 4, 2 + r() * 2.5, winter ? ['#5a4a5a', '#6a5a6a', '#8a7a8a'] : ['#5a3a4a', '#7a4a6a', S().heather], 0.05, !!winter);
      else if (kind === 'gorse') bush(mid, x, y, 3 + r() * 3, 2.5 + r() * 2, winter ? ['#2c3a2c', '#3a4a3a', '#4a5a4a'] : spring ? ['#4a5a2a', '#c8b030', '#f0d84a'] : ['#2f4a2a', '#4a6a34', '#6a8a44'], 0.05, !!winter);
      else birch(mid, x, y, 16 + r() * 16, 0.04);
    }
    grassHalme(mid, L, r);
  },
  urwald(mid, L, r) {
    const items = [];
    for (let x = WX0 - 6; x < WX1 + 6; x += 3 + r() * 6) { const hy = L.horizon(x), k = r(); if (k < 0.35) items.push(['fern', x, hy + 3 + r() * 6]); else if (k < 0.6) items.push(['bush', x, hy + 3 + r() * 5]); else if (k < 0.7) items.push(['rock', x, hy + 4 + r() * 5]); else if (k < 0.8) items.push(['tree', x, hy + 5 + r() * 5]); }
    items.sort((a, b) => a[2] - b[2]);
    for (const [kind, x, y] of items) {
      if (kind === 'fern') fern(mid, x, y, 1.3, 0.04);
      else if (kind === 'bush') bush(mid, x, y, 4 + r() * 5, 3 + r() * 4, ['#1f3a24', '#2e5230', '#4b7243'], 0.06, !!S().groundSnow);
      else if (kind === 'rock') boulder(mid, x, y, 5 + r() * 6, 3 + r() * 4, '#6f7a70', 0.06, 0.35);
      else conifer(mid, x, y, 18 + r() * 22, 5 + r() * 2, { fogT: 0.06, dark: '#1a3222', mid: '#26452e', litC: '#3e6440' });
    }
    grassHalme(mid, L, r);
  },
  fjord(mid, L, r) {
    const items = [];
    for (let x = WX0 - 6; x < WX1 + 6; x += 4 + r() * 8) { const hy = L.horizon(x), k = r(); if (k < 0.4) items.push(['rock', x, hy + 2 + r() * 4]); else if (k < 0.55) items.push(['tree', x, hy + 4 + r() * 5]); else if (k < 0.8) items.push(['bush', x, hy + 3 + r() * 3]); }
    items.sort((a, b) => a[2] - b[2]);
    for (const [kind, x, y] of items) {
      if (kind === 'rock') boulder(mid, x, y, 4 + r() * 8, 3 + r() * 4, '#7a8290', 0.06);
      else if (kind === 'bush') bush(mid, x, y, 3 + r() * 3, 2 + r() * 2, S().groundSnow ? ['#24382c', '#34503e', '#4a6650'] : ['#35503a', '#4f6e44', '#6f8e54'], 0.05, !!S().groundSnow);
      else conifer(mid, x, y, 12 + r() * 16, 5 + r() * 3, { fogT: 0.05, dark: '#1f3a26', mid: '#2e5232', litC: '#4b7243' });
    }
    grassHalme(mid, L, r);
  },
};
function birchOr(mid, L, x, y, h) { if (S().leaf) blobTree(mid, x, y, h * 0.9, 0.04); else birch(mid, x, y, h, 0.04); }
function grassHalme(mid, L, r) {
  const g = S().grass.map(hex);
  for (let x = WX0; x < WX1; x++) if (r() < 0.55) { const my = Math.floor(L.horizon(x)), hgt = 1 + Math.floor(r() * 3); for (let k = 1; k <= hgt; k++) mid.set(x, my - k + 1, flat(g[k === hgt ? 2 : 1], 0.8)); }
}
function forestFringe(L, land, r) {
  const sea = S(), winter = sea.groundSnow, spring = sea.particles === 'petals';
  const cols = winter ? ['#24382c', '#34503e', '#4a6650'] : spring ? ['#335a30', '#4f7c3c', '#7ea64e'] : sea.leaf.slice();
  const dark = winter ? ['#22362a', '#2f4a36', '#3e5a44'] : ['#26432a', '#33583a', '#4b7244'];
  const items = [];
  for (let x = WX0 - 6; x < WX1 + 6; x += 2 + r() * 5) {
    const my = land.horizon(x), k = r();
    if (k < 0.3) items.push(['tree', x, my + 3 + r() * 7, 14 + r() * 24]);
    else if (k < 0.75) items.push(['bush', x, my + 2 + r() * 5, 3 + r() * 5, 2.5 + r() * 4, r() < 0.35 ? cols : dark]);
    else if (k < 0.9) items.push(['fern', x, my + 3 + r() * 6]);
  }
  items.sort((a, b) => a[2] - b[2]);
  for (const it of items) {
    const [kind, x, y] = it, fogT = clamp(0.12 - (y - 357) * 0.004);
    if (kind === 'tree') conifer(L, x, y, it[3], it[3] * 0.24, { fogT, dark: '#1f3a26', mid: '#2e5232', litC: '#4b7243' });
    else if (kind === 'bush') bush(L, x, y, it[3], it[4], it[5], fogT, !!winter);
    else fern(L, x, y, 1, fogT);
  }
  grassHalme(L, land, r);
}

/* ======================================================================
   Vordergrund am Bildrand (Ebene front)
   ====================================================================== */
export const FRONT = {
  hochtal(front) { conifer(front, 944, 560, 430, 70, { dark: '#18301f', mid: '#25412b', litC: '#3a5c3a' }); CORE.rock(front, 880, 548, 70, 26); CORE.rock(front, 30, 548, 60, 24); },
  seeufer(front, L, r) { CORE.rock(front, 900, 552, 64, 22); for (let i = 0; i < 40; i++) { const x = 820 + r() * 140, hh = 20 + r() * 40; for (let k = 0; k < hh; k++) front.set(x + (k / hh) * (r() * 2 - 1) * 4, 548 - k, flat(hex(S().groundSnow ? '#a89878' : k > hh - 4 ? '#c9a95a' : '#5a7a3a'), k > hh * 0.6 ? 0.9 : 0.55)); } CORE.rock(front, 30, 548, 56, 22); },
  klamm(front, L, r) { boulder(front, 905, 556, 80, 40, '#8a6a58'); boulder(front, 24, 552, 60, 28, '#7c5a48'); conifer(front, 950, 560, 260, 46, { dark: '#18301f', mid: '#25412b', litC: '#3a5c3a' }); },
  heide(front, L, r) { birch(front, 930, 560, 300); CORE.rock(front, 870, 550, 60, 22); CORE.rock(front, 30, 548, 56, 22); },
  urwald(front, L, r) { giantTrunk(front, 948, 560, 90, 0); boulder(front, 860, 556, 60, 26, '#6f7a70', 0, 0.45); boulder(front, 26, 552, 56, 26, '#6f7a70', 0, 0.45); for (let i = 0; i < 6; i++) fern(front, 820 + r() * 80, 548 - r() * 6, 3); },
  fjord(front, L, r) { boulder(front, 900, 556, 76, 32, '#7a8290'); conifer(front, 950, 560, 220, 56, { dark: '#18301f', mid: '#25412b', litC: '#3a5c3a' }); boulder(front, 26, 552, 60, 26, '#7a8290'); },
};

/* ======================================================================
   Reserve-Gegenden (Dez. 2026): Moor, Dünenküste, Flussaue, Weinhang, Kalkbruch, Birkenhain, Alm, Stadt am Fluss, Hafenstadt
   ====================================================================== */
const nacht = () => T().body === 'moon';
function kasten(L, x0, y0, x1, y1, base, fogT, nx = -0.2) { for (let y = Math.floor(y0); y < y1; y++) for (let x = Math.floor(x0); x < x1; x++) L.set(x, y, fog(lit(hex(base), nx, -0.2, 0.8, 3), fogT)); }
function dach(L, x0, x1, yBase, h, base, fogT) {
  const mx = (x0 + x1) / 2, half = (x1 - x0) / 2;
  for (let y = 0; y < h; y++) { const w = half * (1 - y / h); for (let x = Math.round(mx - w); x <= mx + w; x++) L.set(x, Math.round(yBase - y), fog(lit(hex(base), x < mx ? -0.6 : 0.6, -0.4, 0.7, 3), fogT)); }
}
function dachFarben() { return S().groundSnow ? ['#e6eaf0', '#d8dde6', '#cfd5de'] : ['#8e4a36', '#7a3f30', '#5c6270', '#9a5a3c']; }
// Ferne Stadt: zwei Häuserreihen, Fenster (nachts warm), Türme, ein Dom, Mauer mit Zinnen
function stadtFerne(L, r, x0, x1, base, fogT, o = {}) {
  const walls = ['#b9ab92', '#a8987e', '#c4b8a0'], roofs = dachFarben();
  if (o.dom) { const dx = o.dom; kasten(L, dx - 22, base - 34, dx + 22, base, '#c4b8a0', fogT); dach(L, dx - 24, dx + 24, base - 34, 15, '#5c6270', fogT); kasten(L, dx - 6, base - 66, dx + 6, base - 34, '#bcae94', fogT); dach(L, dx - 8, dx + 8, base - 66, 18, '#4e5460', fogT); }
  for (const [dy, hk, ff] of [[-12, 1.2, 0.05], [0, 1, 0]]) {
    let x = x0 + r() * 6;
    while (x < x1) {
      const w = 8 + r() * 12, h = (8 + r() * 10) * hk, by = base + dy;
      kasten(L, x, by - h, x + w, by, walls[Math.floor(r() * 3)], fogT + ff);
      for (let wy = by - h + 3; wy < by - 2; wy += 5) for (let wx = x + 2; wx < x + w - 2; wx += 4) if (r() < 0.55) L.set(Math.round(wx), Math.round(wy), nacht() && r() < 0.6 ? hex('#ffd27a') : fog(hex('#3a3430'), fogT + ff));
      dach(L, x - 1, x + w + 1, by - h, 4 + w * 0.35, roofs[Math.floor(r() * roofs.length)], fogT + ff);
      x += w + 1 + r() * 3;
    }
  }
  for (const tx of o.tuerme || []) { const th = 36 + r() * 12; kasten(L, tx - 5, base - th, tx + 5, base, '#a89880', fogT, -0.3); dach(L, tx - 7, tx + 7, base - th, 13, S().groundSnow ? '#e6eaf0' : '#5c6270', fogT); if (nacht()) L.set(tx, base - th + 8, hex('#ffd27a')); }
  if (o.mauer !== false) for (let x = Math.floor(x0); x < x1; x++) for (let y = base - 9; y < base + 2; y++) { if (y < base - 7 && Math.floor(x / 3) % 2) continue; L.set(x, y, fog(lit(hex('#9c907c'), 0, -0.5, 0.8, 3), fogT)); }
}
function schiff(L, x, y, s, fogT, segel = true) {
  for (let k = 0; k < 4 * s; k++) { const half = (10 - k * 0.8) * s; for (let i = -half; i <= half; i++) L.set(Math.round(x + i), Math.round(y - k), fog(lit(hex('#5a3e2a'), (i / half) * 0.5, -0.3, 0.8, 3), fogT)); }
  const mh = 26 * s; for (let k = 0; k < mh; k++) L.set(Math.round(x), Math.round(y - 4 * s - k), fog(hex('#3a2a1e'), fogT));
  for (let i = -7 * s; i <= 7 * s; i++) L.set(Math.round(x + i), Math.round(y - 4 * s - mh * 0.85), fog(hex('#3a2a1e'), fogT));
  if (segel) for (let k = 0; k < mh * 0.55; k++) { const w = 6.5 * s * (1 - k / (mh * 0.8)); for (let i = -w; i <= w; i++) L.set(Math.round(x + i + 1), Math.round(y - 4 * s - mh * 0.85 + 1 + k), fog(lit(hex('#e8dcc0'), 0.3, -0.2, 0.9, 3), fogT)); }
}
function leuchtturm(L, x, by, h, fogT) {
  for (let k = 0; k < h; k++) { const half = 5 - (k / h) * 2; for (let i = -half; i <= half; i++) L.set(Math.round(x + i), by - k, fog(lit(hex(Math.floor(k / 7) % 2 ? '#b03a2e' : '#e8e2d4'), i / half, -0.2, 0.8, 3), fogT)); }
  for (let i = -3; i <= 3; i++) for (let k = 0; k < 5; k++) L.set(x + i, by - h - k, nacht() && Math.abs(i) < 3 ? hex('#ffe08a') : fog(hex('#4a4a50'), fogT));
  dach(L, x - 5, x + 5, by - h - 5, 6, '#3a3a40', fogT);
}
function mole(L, x0, x1, y, fogT) { for (let x = Math.floor(x0); x < x1; x++) for (let k = 0; k < 4; k++) L.set(x, y - k, fog(lit(hex(N3.noise(x * 0.3, k) > 0.6 ? '#8a8478' : '#a09a8c'), 0, k === 3 ? -1 : 0.3, 0.8, 3), fogT)); }
function totbaum(L, x, by, h, fogT) {
  const c = hex('#4a4038');
  for (let k = 0; k < h; k++) L.set(Math.round(x + Math.sin(k * 0.15) * 1.2), by - k, fog(c, fogT));
  for (const [d, f, l] of [[-1, 0.55, 0.35], [1, 0.7, 0.3], [-1, 0.82, 0.22], [1, 0.4, 0.25]]) { const sy = by - h * f; for (let t = 0; t < h * l; t++) L.set(Math.round(x + d * t), Math.round(sy - t * 0.6), fog(c, fogT)); }
}
function huette(L, x, by, w, fogT) { kasten(L, x - w / 2, by - w * 0.55, x + w / 2, by, '#7a5a3c', fogT); dach(L, x - w / 2 - 2, x + w / 2 + 2, by - w * 0.55, w * 0.45, S().groundSnow ? '#e6eaf0' : '#5a4a3a', fogT); }
function rebzeilen(L, topFn, x0, x1, yEnd, fogT) {
  const c = S().groundSnow ? '#6a5a4a' : S().particles === 'laub' ? '#8a6a2a' : '#2f5a2a';
  for (let x = Math.floor(x0); x < x1; x++) { const top = topFn(x); if (top > yEnd) continue; for (let y = Math.ceil(top) + 3; y < yEnd; y++) { if ((y + Math.floor(x * 0.18)) % 5) continue; if (N3.noise(x * 0.5, y) < 0.22) continue; L.set(x, y, fog(flat(hex(c), 0.7), fogT)); } }
}
function schilf(L, x, y, r, n = 4) { const winter = S().groundSnow; for (let b = 0; b < n; b++) { const hh = 4 + r() * 6; for (let k = 0; k < hh; k++) L.set(x + b - 2 + (k / hh) * (b - 1.5) * 0.6, y - k, flat(hex(winter ? '#a89878' : k > hh - 2 ? '#c9a95a' : '#6a8a42'), k > hh * 0.6 ? 0.9 : 0.6)); } }
function saumMit(mid, L, r, dichte, fn) { const items = []; for (let x = WX0 - 6; x < WX1 + 6; x += dichte[0] + r() * dichte[1]) items.push([x, L.horizon(x) + 3 + r() * 5, r()]); items.sort((a, b) => a[1] - b[1]); for (const [x, y, k] of items) fn(x, y, k); grassHalme(mid, L, r); }
const winterBusch = ['#24382c', '#34503e', '#4a6650'];

Object.assign(BACKDROP, {
  moor(back, L, r) {
    drawSky(back);
    hills(back, (x) => 318 + Math.sin(x * 0.005) * 6 + N2.fbm(x * 0.01, 3, 3) * 6, { yEnd: 350, cols: ['#3e4e48', '#465850', '#506258'], fogT: 0.5, seed: 31 });
    hills(back, (x) => 340 + Math.sin(x * 0.009 + 2) * 3 + N1.fbm(x * 0.012, 3, 3) * 4, { yEnd: 380, cols: S().grass, fogT: 0.25, seed: 32 });
    for (const [a, b, y] of [[WX0 + 40, 160, 352], [260, 420, 358], [560, 700, 350], [800, WX1 - 40, 356]]) waterBand(back, y, y + 8, a, b, { deep: '#2c3e44', shallow: '#4a6066' });
    for (let i = 0; i < 26; i++) { const x = WX0 + r() * WW, y = 348 + r() * 22; if (r() < 0.35) totbaum(back, x, y, 14 + r() * 14, 0.3); else birch(back, x, y, 12 + r() * 10, 0.3); }
    for (let i = 0; i < 90; i++) schilf(back, WX0 + r() * WW, 352 + r() * 22, r, 3);
    hazeBand(back, 320, 372, 350, 24, 0.95);
  },
  kueste(back, L, r) {
    drawSky(back);
    const seaY = 318;
    for (let y = seaY; y < H; y++) for (let x = WX0; x < WX1; x++) back.set(x, y, HZ());
    for (const [ix, iw, ih] of [[150, 70, 6], [720, 50, 5]]) for (let x = ix - iw; x <= ix + iw; x++) { const h = Math.pow(1 - Math.abs(x - ix) / iw, 0.6) * ih; for (let y = seaY - h; y <= seaY; y++) back.set(x, y, fog(hex('#5a667a'), 0.7)); }
    waterBand(back, seaY, H, WX0, WX1, { deep: '#204a62', shallow: '#46809a' });
    for (const [x, y, s] of [[300, 330, 0.45], [560, 326, 0.35], [880, 334, 0.5]]) schiff(back, x, y, s, 0.35);
    const sand = S().groundSnow ? ['#d8dde6', '#e2e6ee', '#eef1f4'] : ['#c8b48a', '#d6c49a', '#e2d4ac'];
    hills(back, (x) => 330 + Math.sin(x * 0.02) * 6 + N2.fbm(x * 0.02, 3, 3) * 6 + 46 * Math.pow(clamp(1 - Math.abs(x - 490) / 170), 0.7), { yEnd: 372, cols: sand, fogT: 0.12, seed: 33 });
    for (let i = 0; i < 160; i++) { const x = WX0 + r() * WW; if (x > 390 && x < 590) continue; schilf(back, x, 338 + r() * 30, r, 2); }
  },
  aue(back, L, r) {
    drawSky(back);
    hills(back, (x) => 290 + Math.sin(x * 0.005 + 1) * 10 + N3.fbm(x * 0.01, 3, 3) * 8, { yEnd: 340, cols: ['#5a6a7a', '#64748a', '#6e7e94'], fogT: 0.5, seed: 41 });
    const g = S().grass;
    hills(back, (x) => 316 + Math.sin(x * 0.008 + 3) * 8 + N2.fbm(x * 0.012, 3, 3) * 6, { yEnd: 360, cols: [g[0], g[1], g[2]], fogT: 0.25, seed: 42 });
    // Felder als Streifen auf dem Hang
    for (let x = WX0; x < WX1; x++) { const top = 316 + Math.sin(x * 0.008 + 3) * 8 + N2.fbm(x * 0.012, 3, 3) * 6; for (let y = Math.ceil(top) + 4; y < 352; y++) { const f = Math.floor((x + y * 2) / 46) % 3; if (f === 0 && !S().groundSnow) back.set(x, y, fog(flat(hex(S().particles === 'laub' ? '#b89a4a' : '#9aa24a'), 0.7), 0.22)); } }
    waterBand(back, 352, 364, WX0, WX1, { deep: '#2c5468', shallow: '#5a8aa0' });
    for (let i = 0; i < 30; i++) { const x = WX0 + r() * WW, y = 350 + r() * 4; blobTree(back, x, y, 14 + r() * 12, 0.2); }
    for (let i = 0; i < 14; i++) { const x = WX0 + r() * WW; conifer(back, x, 352, 26 + r() * 10, 3, { fogT: 0.25, dark: '#2c4a2a', mid: '#3e6236', litC: '#5a8244' }); }
    hazeBand(back, 330, 362, 348, 14, 0.5);
  },
  weinhang(back, L, r) {
    drawSky(back);
    hills(back, (x) => 288 + Math.sin(x * 0.006) * 10 + N3.fbm(x * 0.01, 3, 3) * 8, { yEnd: 340, cols: ['#6a6a7a', '#74748a', '#7e7e94'], fogT: 0.5, seed: 51 });
    waterBand(back, 340, 352, WX0, 480, { deep: '#2c5468', shallow: '#5a8aa0' });
    const g = S().grass, top = (x) => 334 - Math.max(0, x - 300) * 0.16 + N2.fbm(x * 0.012, 3, 3) * 6;
    const top2 = (x) => top(x) + 70 * Math.pow(clamp((380 - x) / 160), 1.4);
    hills(back, top2, { yEnd: 380, cols: [g[0], g[1], g[2]], fogT: 0.18, seed: 52 });
    rebzeilen(back, top2, 300, WX1, 378, 0.14);
    for (let i = 0; i < 8; i++) { const x = 420 + r() * 700; huette(back, x, top(x) + 10 + r() * 10, 8 + r() * 4, 0.16); }
    for (let i = 0; i < 18; i++) blobTree(back, WX0 + r() * 520, 346 + r() * 8, 12 + r() * 10, 0.25);
  },
  kalk(back, L, r) {
    drawSky(back);
    mountain(back, (x) => 262 - N3.ridged(x * 0.007 + 3, 1.7, 5) * 60, { seed: 61, fogBase: 0.6, fogGain: 0.25, rock: '#8a8e98', snow: '#eef0f4', yEnd: 350, faceX: 480 });
    hazeBand(back, 300, 360, 336, 26);
    const cols = ['#b8b09c', '#a8a08c', '#c6bea8', '#989078'];
    const lw = (x) => 90 + Math.pow(Math.max(0, x + 60) / 460, 2.2) * 250 + N2.ridged(x * 0.03, 3, 4) * 26;
    const rw = (x) => 96 + Math.pow(Math.max(0, W + 60 - x) / 450, 2.2) * 245 + N2.ridged(x * 0.03 + 7, 3, 4) * 26;
    cliffWall(back, lw, { yEnd: 390, faceSign: 1, seed: 62, cols, fogBase: 0.12, fogGain: 0.3, strata: 0.7 });
    cliffWall(back, rw, { yEnd: 390, faceSign: -1, seed: 63, cols, fogBase: 0.1, fogGain: 0.3, strata: 0.7 });
    // Abbaustufen des Steinbruchs an der rechten Wand
    for (let k = 0; k < 4; k++) { const y = 300 + k * 18; for (let x = 640; x < WX1; x++) { if (rw(x) > y - 2) continue; back.set(x, y, flat(hex('#8a8476'), 0.6)); back.set(x, y + 1, flat(hex('#f0ece2'), 0.9)); } }
    for (let i = 0; i < 26; i++) { const left = i % 2 === 0, x = left ? WX0 + r() * 600 : 600 + r() * 600, t = left ? lw(x) : rw(x); if (t > 360) continue; const y = t + 20 + r() * 120; if (y > 380) continue; conifer(back, x, y, 10 + r() * 12, 3, { fogT: 0.12 }); }
  },
  birken(back, L, r) {
    drawSky(back);
    const g = S().grass;
    hills(back, (x) => 282 + Math.sin(x * 0.006 + 2) * 12 + N3.fbm(x * 0.01, 3, 3) * 8, { yEnd: 330, cols: ['#5a6a7a', '#64748a', '#6e7e94'], fogT: 0.5, seed: 71 });
    hills(back, (x) => 306 + Math.sin(x * 0.009 + 1) * 10 + N1.fbm(x * 0.01, 3, 3) * 6, { yEnd: 350, cols: [g[0], g[1], g[2]], fogT: 0.28, seed: 72 });
    for (let i = 0; i < 70; i++) { const x = WX0 + r() * WW, y = 322 + r() * 26; birch(back, x, y, 12 + r() * 14, 0.34 - (y - 322) / 120); }
    hills(back, (x) => 334 + Math.sin(x * 0.011) * 8 + N3.fbm(x * 0.012, 3, 3) * 8, { yEnd: 380, cols: [g[0], g[1], g[2]], fogT: 0.1, seed: 73 });
    for (let i = 0; i < 30; i++) birch(back, WX0 + r() * WW, 344 + r() * 22, 16 + r() * 14, 0.08);
  },
  alm(back, L, r) {
    drawSky(back);
    mountain(back, (x) => 250 - N3.ridged(x * 0.0055 + 7, 1.7, 5) * 110, { seed: 81, fogBase: 0.62, fogGain: 0.25, rock: '#7a84a0', snow: '#eef0f4', yEnd: 330, faceX: 380 });
    mountain(back, (x) => 290 - N3.ridged(x * 0.008 + 2, 1.7, 5) * 50, { seed: 82, fogBase: 0.42, fogGain: 0.3, rock: '#6e7890', snow: '#f1eee6', yEnd: 340, faceX: 700 });
    const g = S().grass;
    hills(back, (x) => 320 + Math.sin(x * 0.006) * 10 + N2.fbm(x * 0.01, 3, 3) * 8, { yEnd: 372, cols: [g[0], g[1], g[2]], fogT: 0.18, seed: 83 });
    for (let i = 0; i < 9; i++) { const x = WX0 + r() * WW, y = 330 + r() * 26; huette(back, x, y, 8 + r() * 5, 0.2); }
    conBelt(back, r, [[324, 344, 120, 14, 0.3], [340, 362, 80, 20, 0.18]]);
  },
  flussstadt(back, L, r) {
    drawSky(back);
    hills(back, (x) => 270 + Math.sin(x * 0.005) * 10 + N3.fbm(x * 0.01, 3, 3) * 8, { yEnd: 320, cols: ['#5a6a7a', '#64748a', '#6e7e94'], fogT: 0.5, seed: 91 });
    const g = S().grass;
    hills(back, (x) => 292 + Math.sin(x * 0.008) * 6 + N2.fbm(x * 0.01, 3, 3) * 5, { yEnd: 322, cols: [g[0], g[1], g[2]], fogT: 0.3, seed: 92 });
    stadtFerne(back, r, WX0 + 60, WX1 - 60, 318, 0.26, { tuerme: [40, 250, 480, 720, 980], dom: 600 });
    const { y0, y1 } = L.lake;
    waterBand(back, y0, y1 + 30, WX0, WX1, { deep: '#2c5064', shallow: '#56869c' });
    // Steinbrücke mit Bögen links
    const by = 334;
    for (let x = WX0; x < 300; x++) { for (let k = 0; k < 5; k++) back.set(x, by - k, fog(lit(hex('#a49a88'), 0, k === 4 ? -1 : 0.2, 0.8, 3), 0.18)); const ph = ((x - WX0) % 48) / 48; const tief = Math.sin(ph * Math.PI) * 9; for (let k = 1; k < 12 - tief; k++) back.set(x, by + k, fog(lit(hex('#968c7a'), 0, 0.3, 0.8, 3), 0.2)); }
    for (let i = 0; i < 3; i++) schiff(back, 420 + i * 190 + r() * 40, 348 + r() * 12, 0.4, 0.2, r() < 0.5);
  },
  hafen(back, L, r) {
    drawSky(back);
    const seaY = 316;
    for (let y = seaY; y < H; y++) for (let x = WX0; x < WX1; x++) back.set(x, y, HZ());
    waterBand(back, seaY, H, WX0, WX1, { deep: '#1e4660', shallow: '#3f7290' });
    // Landzunge links mit Stadt
    hills(back, (x) => 300 + Math.max(0, x - 60) * 0.1 + N2.fbm(x * 0.02, 3, 3) * 6 + 50 * Math.pow(clamp((x - 180) / 140), 1.3), { yEnd: 340, cols: S().grass, fogT: 0.3, seed: 95 });
    stadtFerne(back, r, WX0 + 20, 230, 310, 0.3, { mauer: false, tuerme: [40, 160] });
    mole(back, 260, 560, 344, 0.18); mole(back, 640, 900, 340, 0.18);
    leuchtturm(back, 896, 336, 40, 0.16);
    for (const [x, y, s] of [[330, 352, 0.6], [440, 356, 0.7], [700, 350, 0.55], [800, 356, 0.65], [1020, 338, 0.4]]) schiff(back, x, y, s, 0.18, r() < 0.6);
  },
});

Object.assign(FRINGE, {
  moor(mid, L, r) { saumMit(mid, L, r, [3, 5], (x, y, k) => { if (k < 0.45) schilf(mid, x, y, r); else if (k < 0.65) bush(mid, x, y, 3 + r() * 4, 2 + r() * 3, S().groundSnow ? winterBusch : ['#2c4a30', '#3e6236', '#5a7a44'], 0.06, !!S().groundSnow); else if (k < 0.72) totbaum(mid, x, y + 2, 12 + r() * 12, 0.05); else if (k < 0.8) birch(mid, x, y + 3, 14 + r() * 12, 0.04); }); },
  kueste(mid, L, r) { saumMit(mid, L, r, [3, 5], (x, y, k) => { if (k < 0.55) schilf(mid, x, y, r, 3); else if (k < 0.75) bush(mid, x, y, 3 + r() * 3, 2 + r() * 2, S().groundSnow ? winterBusch : ['#4a5a3a', '#6a7a4a', '#8a9a5a'], 0.05, !!S().groundSnow); else if (k < 0.8) boulder(mid, x, y, 3 + r() * 5, 2 + r() * 3, '#9a9484', 0.05); }); },
  aue(mid, L, r) { saumMit(mid, L, r, [3, 6], (x, y, k) => { if (k < 0.3) birchOr(mid, L, x, y + 3, 16 + r() * 18); else if (k < 0.6) bush(mid, x, y, 3 + r() * 5, 2.5 + r() * 3, S().groundSnow ? winterBusch : ['#2f5a34', '#4f7f3c', '#7fa652'], 0.06, !!S().groundSnow); else if (k < 0.75) schilf(mid, x, y, r); }); },
  weinhang(mid, L, r) { saumMit(mid, L, r, [3, 6], (x, y, k) => { if (k < 0.4) { for (let i = 0; i < 4; i++) L === null || mid.set(x, y - i, flat(hex('#5a4030'), 0.6)); bush(mid, x, y - 4, 2.5, 2, S().groundSnow ? winterBusch : ['#2f5a2a', '#4a7a34', '#6a9a44'], 0.04, !!S().groundSnow); } else if (k < 0.6) bush(mid, x, y, 3 + r() * 4, 2 + r() * 3, S().groundSnow ? winterBusch : ['#3a5a30', '#567a3c', '#7a9a50'], 0.05, !!S().groundSnow); else if (k < 0.7) birchOr(mid, L, x, y + 3, 14 + r() * 12); }); },
  kalk(mid, L, r) { saumMit(mid, L, r, [4, 8], (x, y, k) => { if (k < 0.35) boulder(mid, x, y, 4 + r() * 7, 3 + r() * 4, '#c8c2b2', 0.06); else if (k < 0.6) bush(mid, x, y, 3 + r() * 3, 2 + r() * 3, S().groundSnow ? winterBusch : ['#3a5030', '#56703e', '#7a9050'], 0.06, !!S().groundSnow); else if (k < 0.72) conifer(mid, x, y + 2, 14 + r() * 18, 4 + r() * 2, { fogT: 0.05, dark: '#1f3a26', mid: '#2e5232', litC: '#4b7243' }); }); },
  birken(mid, L, r) { saumMit(mid, L, r, [3, 5], (x, y, k) => { if (k < 0.35) birch(mid, x, y + 3, 16 + r() * 18, 0.04); else if (k < 0.6) bush(mid, x, y, 3 + r() * 4, 2 + r() * 3, S().groundSnow ? winterBusch : ['#2f5a34', '#4f7f3c', '#7fa652'], 0.05, !!S().groundSnow); else if (k < 0.7) fern(mid, x, y, 1, 0.04); else if (k < 0.78) bush(mid, x, y, 2.5, 3.5, S().groundSnow ? winterBusch : ['#24432a', '#33583a', '#4b7244'], 0.05, !!S().groundSnow); }); },
  alm(mid, L, r) { saumMit(mid, L, r, [4, 8], (x, y, k) => { if (k < 0.2) conifer(mid, x, y + 2, 16 + r() * 20, 4 + r() * 2, { fogT: 0.05, dark: '#1f3a26', mid: '#2e5232', litC: '#4b7243' }); else if (k < 0.4) boulder(mid, x, y, 3 + r() * 5, 2 + r() * 3, '#7d8496', 0.05); else if (k < 0.6 && !S().groundSnow) for (let i = 0; i < 3; i++) mid.set(x + i * 2, y - 1, flat(hex(['#f0e070', '#e8e8f0', '#c070a0'][i]), 0.9)); }); },
  flussstadt(mid, L, r) {
    // Kaimauer am Ufer mit Pollern
    for (let x = WX0; x < WX1; x++) { const hy = Math.floor(L.horizon(x)); for (let k = 0; k < 4; k++) mid.set(x, hy + k, flat(hex(k === 0 ? (S().groundSnow ? '#e6eaf0' : '#b8ae9c') : N3.noise(x * 0.3, k) > 0.6 ? '#8a8274' : '#9c9484'), 0.75)); }
    for (let x = WX0 + 20; x < WX1; x += 40 + r() * 30) for (let k = 0; k < 4; k++) for (let i = 0; i < 3; i++) mid.set(Math.round(x) + i, Math.floor(L.horizon(x)) - k, flat(hex('#4a4038'), 0.7));
    grassHalme(mid, L, r);
  },
  hafen(mid, L, r) {
    for (let x = WX0; x < WX1; x++) { const hy = Math.floor(L.horizon(x)); for (let k = 0; k < 4; k++) mid.set(x, hy + k, flat(hex(k === 0 ? (S().groundSnow ? '#e6eaf0' : '#b8ae9c') : N3.noise(x * 0.3, k) > 0.6 ? '#7c7468' : '#948c7c'), 0.75)); }
    for (let x = WX0 + 30; x < WX1; x += 50 + r() * 40) { const hy = Math.floor(L.horizon(x)); for (let k = 0; k < 6; k++) for (let i = -2; i <= 2; i++) mid.set(Math.round(x) + i, hy - k, flat(hex(Math.abs(i) === 2 || k % 3 === 0 ? '#4a3626' : '#7a5a3a'), 0.7)); }
    grassHalme(mid, L, r);
  },
});

Object.assign(FRONT, {
  moor(front, L, r) { totbaum(front, 930, 560, 220, 0); for (let i = 0; i < 50; i++) schilf(front, 820 + r() * 150, 552 - r() * 4, r, 5); for (let i = 0; i < 30; i++) schilf(front, 4 + r() * 80, 552 - r() * 4, r, 5); },
  kueste(front, L, r) { boulder(front, 900, 556, 70, 26, '#9a9484'); for (let i = 0; i < 50; i++) schilf(front, 800 + r() * 160, 552 - r() * 4, r, 4); CORE.rock(front, 30, 548, 56, 22); },
  aue(front, L, r) { blobTree(front, 940, 560, 260, 0); for (let i = 0; i < 30; i++) schilf(front, 10 + r() * 90, 552 - r() * 4, r, 5); },
  weinhang(front, L, r) { for (let i = 0; i < 4; i++) { const x = 840 + i * 34; for (let k = 0; k < 70; k++) front.set(x, 556 - k, flat(hex('#5a4030'), 0.6)); bush(front, x, 490, 16, 12, S().groundSnow ? winterBusch : ['#2f5a2a', '#4a7a34', '#6a9a44'], 0, !!S().groundSnow); } CORE.rock(front, 30, 548, 56, 22); },
  kalk(front, L, r) { boulder(front, 905, 556, 80, 40, '#c8c2b2'); boulder(front, 24, 552, 60, 28, '#b8b2a2'); conifer(front, 950, 560, 240, 46, { dark: '#18301f', mid: '#25412b', litC: '#3a5c3a' }); },
  birken(front, L, r) { birch(front, 930, 560, 320); birch(front, 880, 562, 230); CORE.rock(front, 30, 548, 56, 22); },
  alm(front, L, r) { conifer(front, 944, 560, 360, 64, { dark: '#18301f', mid: '#25412b', litC: '#3a5c3a' }); CORE.rock(front, 870, 550, 64, 24); CORE.rock(front, 30, 548, 60, 24); },
  flussstadt(front, L, r) { for (const [x, w, h] of [[880, 26, 22], [910, 22, 30], [940, 30, 18]]) kasten(front, x - w / 2, 556 - h, x + w / 2, 556, '#7a5a3a', 0, -0.4); CORE.rock(front, 30, 548, 56, 22); },
  hafen(front, L, r) { for (const [x, w, h] of [[870, 24, 28], [900, 28, 20], [932, 22, 34]]) { kasten(front, x - w / 2, 556 - h, x + w / 2, 556, '#6a4a30', 0, -0.4); for (let y = 556 - h + 4; y < 556; y += 8) for (let i = -w / 2; i < w / 2; i++) front.set(Math.round(x + i), y, flat(hex('#3a2a1e'), 0.7)); } boulder(front, 26, 552, 60, 26, '#868c94'); },
});

/* ---------- Stadt am See: steile grüne Hänge, türkiser See, Terrassenfestung auf einer Landzunge, Rauch aus den Essen ---------- */
function rauch(L, x, y, len, fogT, seed) {
  const nz = makeNoise(seed), col = mix(hex('#f4e8c0'), CORE.LIGHT, 0.3);
  for (let t = 0; t < len; t++) {
    const cx = x + t * 0.7 + Math.sin(t * 0.06) * 4, cy = y - t, rad = 3 + t * 0.22;
    for (let dy = -rad; dy <= rad; dy++) for (let dx = -rad; dx <= rad; dx++) {
      if (dx * dx + dy * dy > rad * rad) continue;
      const px = Math.round(cx + dx), py = Math.round(cy + dy), n = nz.fbm(px * 0.08, py * 0.08, 3);
      const a = clamp((1 - t / len) * 0.42 * (n + 0.15)); if (a <= 0.04) continue;
      L.set(px, py, fog(mix(L.has(px, py) ? L.get(px, py) : HZ(), col, a), fogT));
    }
  }
}
function terrassenStadt(L, r, cx, by, fogT) {
  const dachC = S().groundSnow ? ['#e6eaf0', '#d8dde6'] : ['#b8402e', '#d08a2a', '#2e8a8a', '#8e4a36', '#c0602a'];
  const tiers = [[300, 16], [228, 16], [160, 16], [92, 14]];
  // Landzunge im See, auf der die Festung steht
  for (let yy = by - 4; yy < by + 10; yy++) { const hw = 190 * Math.sqrt(Math.max(0, 1 - ((yy - by - 2) / 12) ** 2)); for (let x = Math.round(cx - hw); x < cx + hw; x++) L.set(x, yy, fog(lit(hex(yy < by + 2 ? (S().groundSnow ? '#e2e6ee' : '#6a8a3a') : '#6a5a40'), 0, yy < by + 2 ? -1 : 0.4, 0.8, 3), fogT)); }
  let y = by;
  tiers.forEach(([w, h], k) => {
    const x0 = cx - w / 2 + k * 14, x1 = cx + w / 2 + k * 6;
    // Erdwall mit Moos, oben Palisade
    for (let yy = y - h; yy < y; yy++) for (let x = Math.floor(x0); x < x1; x++) { const n = N3.noise(x * 0.2, yy * 0.3); L.set(x, yy, fog(lit(hex(n > 0.6 ? '#5a6a3a' : '#4a4a36'), x < cx ? -0.4 : 0.3, -0.2, 0.8, 3), fogT)); }
    for (let x = Math.floor(x0); x < x1; x++) for (let k2 = 0; k2 < 4; k2++) if (k2 < 3 || x % 3) L.set(x, y - h - k2, fog(lit(hex('#6a4a2e'), 0, -0.3, 0.8, 3), fogT));
    // Häuser auf der Terrasse
    let x = x0 + 4;
    while (x < x1 - 10) { const hw = 7 + r() * 9, hh = 6 + r() * 6; kasten(L, x, y - h - 3 - hh, x + hw, y - h - 3, '#b8a888', fogT); dach(L, x - 1, x + hw + 1, y - h - 3 - hh, 3 + hw * 0.4, dachC[Math.floor(r() * dachC.length)], fogT); if (nacht() && r() < 0.6) L.set(Math.round(x + hw / 2), Math.round(y - h - 6), hex('#ffd27a')); x += hw + 2 + r() * 4; }
    y -= h + 3;
  });
  // Essen mit Rauch
  for (const [dx, dy, l] of [[-70, 30, 80], [0, 48, 110], [70, 22, 70]]) { kasten(L, cx + dx - 2, by - dy - 12, cx + dx + 3, by - dy, '#5a4a40', fogT); if (!nacht()) L.set(cx + dx, by - dy - 12, hex('#ffb04a')); rauch(L, cx + dx, by - dy - 13, l, fogT * 0.5, 700 + dx); }
}
// ── Sonneninsel ──
export function palme(L, x, by, h, fogT = 0) {
  const r = rng(Math.round(x * 17 + by * 3)), neig = (r() - 0.5) * 0.5, cxAt = (k) => x + neig * h * 0.5 * (k / h) ** 2 * 1.4, tw = Math.max(1, h * 0.035), oben = Math.round(h * 0.78);
  for (let k = 0; k <= oben; k++) { const w = tw * (1.3 - 0.5 * k / oben) * (k < 3 ? 1.5 : 1), c = cxAt(k); for (let i = -w; i <= w; i += 0.5) L.set(c + i, by - k, fog(lit(hex(k % 4 < 1 ? '#6a4c34' : '#93704c'), i / (w || 1) * 0.9, 0, 0.6, 3), fogT)); }
  const tx = cxAt(oben), ty = by - oben, n = 9, len = h * 0.36;
  for (let f = 0; f < n; f++) {
    const a = -Math.PI * (0.02 + 0.96 * f / (n - 1)), l = len * (0.85 + r() * 0.3);
    for (let t = 0; t <= l; t++) { const u = t / l, fx = tx + Math.cos(a) * t * 1.15, fy = ty + Math.sin(a) * t * 0.75 + u * u * l * 0.62;
      const breit = Math.max(1, Math.sin(Math.PI * Math.min(1, u * 1.05)) * h * 0.045); for (let j = 0; j <= breit; j++) L.set(fx, fy + j, fog(lit(hex(j < 1 ? '#a8c060' : u > 0.7 ? '#7a9a44' : '#4f8040'), Math.cos(a) * 0.7, j < 1 ? -0.9 : 0.1, 0.5, 3), fogT)); }
  }
  for (const d of [-1.5, 1, 2.5]) for (let yy = 0; yy < 2; yy++) for (let xx = 0; xx < 2; xx++) L.set(tx + d + xx, ty + 1 + yy, fog(flat(hex('#b06a34'), 0.8), fogT));
}
function agave(L, x, y, s, fogT = 0) { for (let f = 0; f < 7; f++) { const a = -Math.PI * (0.08 + 0.84 * f / 6); for (let t = 0; t < s; t++) for (let j = 0; j < (t < s * 0.6 ? 2 : 1); j++) L.set(x + Math.cos(a) * t * 1.1 + j, y + Math.sin(a) * t * 0.85, fog(lit(hex(j ? '#5a8468' : '#8ab08c'), Math.cos(a), -0.6, 0.6, 3), fogT)); } }
function kaktus(L, x, y, s) { for (const [dx, dy, r] of [[0, 0, 1], [-0.9, -1.2, 0.8], [0.8, -1.4, 0.85], [0.1, -2.3, 0.7]]) { const R = s * r; for (let yy = -R; yy <= R; yy++) for (let xx = -R * 0.75; xx <= R * 0.75; xx++) if ((xx / (R * 0.75)) ** 2 + (yy / R) ** 2 < 1) L.set(x + dx * s + xx, y - s + dy * s + yy, lit(hex('#6a9450'), xx / R, yy / R, 0.6, 3)); L.set(x + dx * s, y - s + dy * s - R, flat(hex('#e0503a'), 0.95)); L.set(x + dx * s + 1, y - s + dy * s - R, flat(hex('#f0c040'), 0.95)); } }
export { agave, kaktus };
BACKDROP.insel = function insel(back, L, r) {
  drawSky(back);
  const seaY = 306;
  for (let y = seaY - 2; y < H; y++) for (let x = WX0; x < WX1; x++) back.set(x, y, HZ());
  // der Vulkan auf der Nachbarinsel: gleichmäßige Flanken, oben Schnee, am Fuß grün
  mountain(back, (x) => { const d = Math.abs(x - 700); return d > 330 ? 999 : 306 - Math.pow(1 - d / 330, 1.55) * 232 + Math.max(0, 14 - d) * 0.6; }, { seed: 61, fogBase: 0.3, fogGain: 0.3, rock: '#8a6a62', snow: '#f4f6fa', yEnd: seaY, faceX: 700 });
  for (let x = 380; x < 1020; x++) { const d = Math.abs(x - 700), h0 = 20 * Math.pow(Math.max(0, 1 - d / 320), 0.5) + N2.fbm(x * 0.04, 2, 3) * 8; for (let k = 0; k < h0; k++) if (d < 322) back.set(x, seaY - k, fog(flat(hex(N3.noise(x * 0.3, k * 0.5) > 0.5 ? '#5a8a4a' : '#7a9a50'), 0.8), 0.35)); }
  for (const [ix, iw, ih] of [[120, 90, 15], [260, 46, 7]]) for (let x = ix - iw; x <= ix + iw; x++) { const h = Math.pow(1 - Math.abs(x - ix) / iw, 0.7) * ih + N2.noise(x * 0.2, 4) * 2; for (let y = seaY - h; y <= seaY; y++) back.set(x, y, fog(flat(hex('#7a6a5c'), 0.7), 0.5)); }
  waterBand(back, seaY, H, WX0, WX1, { deep: '#1c9ab4', shallow: '#2f7ea8' });
  for (let y = 334; y < H; y++) for (let x = WX0; x < WX1; x++) if (back.has(x, y)) back.set(x, y, mix(back.get(x, y), flat(hex('#5fd0c4'), 0.85), clamp((y - 334) / 26) * 0.6));
  for (const [x, y, s] of [[220, 320, 0.42], [470, 314, 0.3], [620, 326, 0.55]]) schiff(back, x, y, s, 0.25);
  // heller Strand mit Brandung
  for (let x = WX0; x < WX1; x++) { const ys = 346 + Math.sin(x * 0.016) * 5 + N2.noise(x * 0.05, 2) * 3; for (let y = Math.round(ys); y < 384; y++) back.set(x, y, flat(hex(N4.noise(x * 0.5, y) > 0.6 ? '#f2e0b0' : '#e8d09a'), 0.9)); for (let k = 0; k < 2; k++) if (N3.noise(x * 0.12, 5) > 0.3) back.set(x, Math.round(ys) - k, flat(hex('#f4faf6'), 1)); }
  for (const [x, h] of [[-120, 40], [40, 46], [66, 36], [330, 34], [560, 38], [586, 30], [820, 42], [1010, 46]]) palme(back, x, 362, h, 0.08);
};
FRINGE.insel = function (mid, L, r) {
  saumMit(mid, L, r, [5, 9], (x, y, k) => { if (k < 0.34) bush(mid, x, y, 3 + r() * 4, 2 + r() * 3, k < 0.1 ? ['#a8305a', '#d8507a', '#f0909a'] : ['#5a7a3a', '#84a04e', '#b0bc6a'], 0.04); else if (k < 0.52) agave(mid, x, y, 5 + r() * 4, 0.04); else if (k < 0.62) kaktus(mid, x, y, 2 + r() * 1.4); else if (k < 0.72) boulder(mid, x, y, 3 + r() * 5, 2 + r() * 3, '#5a4e4c', 0.04); else if (k < 0.78) palme(mid, x, y + 1, 26 + r() * 14, 0.04); });
};
FRONT.insel = function (front, L, r) { boulder(front, 890, 556, 66, 26, '#4e4442'); boulder(front, 34, 552, 52, 22, '#4e4442'); palme(front, 942, 566, 190, 0); agave(front, 846, 548, 22); agave(front, 74, 546, 18); bush(front, 880, 536, 20, 12, ['#a8305a', '#d8507a', '#f0909a']); };
BACKDROP.seestadt = function seestadt(back, L, r) {
  drawSky(back);
  mountain(back, (x) => 250 - N3.ridged(x * 0.006 + 5, 1.7, 5) * 60 - Math.pow(Math.max(0, 1 - Math.abs(x - 500) / 220), 1.3) * 30, { seed: 101, fogBase: 0.62, fogGain: 0.25, rock: '#6a7aa0', snow: '#eef0f4', yEnd: 320, faceX: 500 });
  const gruen = S().groundSnow ? ['#8a9ab5', '#c9d4e6', '#f2f2ee'] : ['#2a5e34', '#3c8442', '#62ac52'];
  // steile grüne Hänge links und rechts, rechts mit Felsbändern
  hills(back, (x) => 120 + Math.pow(Math.max(0, x + 240) / 600, 1.7) * 200 + N2.fbm(x * 0.02, 3, 3) * 14, { yEnd: 330, cols: gruen, fogT: 0.12, seed: 102 });
  hills(back, (x) => 90 + Math.pow(Math.max(0, W + 240 - x) / 640, 1.6) * 230 + N2.fbm(x * 0.02 + 4, 3, 3) * 14, { yEnd: 340, cols: gruen, fogT: 0.08, seed: 103 });
  cliffWall(back, (x) => 170 + Math.pow(Math.max(0, W + 240 - x) / 500, 1.6) * 170 + N2.ridged(x * 0.03, 3, 4) * 20, { yEnd: 300, faceSign: -1, seed: 104, cols: ['#8a8a6a', '#9a9a78', '#7a7a5e', '#a8a888'], fogBase: 0.06, strata: 0.5 });
  const { y0 } = L.lake;
  waterBand(back, y0, H, WX0, WX1, { deep: '#1a5a70', shallow: '#38a2b4' });
  for (let i = 0; i < 30; i++) { const x = WX0 + r() * 600, t = 120 + Math.pow(Math.max(0, x + 240) / 600, 1.7) * 200; if (t > 320) continue; conifer(back, x, t + 20 + r() * 80, 10 + r() * 10, 3, { fogT: 0.1 }); }
  hazeBand(back, 290, 316, 306, 12, 0.4);
};
FRINGE.seestadt = function (mid, L, r) {
  for (let x = WX0; x < WX1; x++) { const hy = Math.floor(L.horizon(x)); for (let k = 0; k < 3; k++) mid.set(x, hy + k, flat(hex(S().groundSnow ? '#d8dde6' : k === 0 ? '#d8c89a' : '#b8a878'), 0.8)); }
  saumMit(mid, L, r, [3, 6], (x, y, k) => { if (k < 0.3) schilf(mid, x, y, r); else if (k < 0.5) bush(mid, x, y, 3 + r() * 4, 2 + r() * 3, S().groundSnow ? winterBusch : ['#2f6a34', '#4f8f3c', '#7fb652'], 0.05, !!S().groundSnow); else if (k < 0.56) totbaum(mid, x, y + 2, 14 + r() * 12, 0.04); else if (k < 0.64) boulder(mid, x, y, 3 + r() * 5, 2 + r() * 3, '#8a8a7a', 0.05, 0.3); });
};
FRONT.seestadt = function (front, L, r) { boulder(front, 880, 556, 60, 26, '#7a7a6a', 0, 0.4); boulder(front, 34, 552, 56, 24, '#7a7a6a', 0, 0.4); totbaum(front, 940, 560, 200, 0); for (let i = 0; i < 40; i++) schilf(front, 760 + r() * 120, 553 - r() * 3, r, 5); };
