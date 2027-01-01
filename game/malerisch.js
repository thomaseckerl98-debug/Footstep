// PROTOTYP „Gemaltes Dorf“: gewachsene Trampelpfade, lebendige Wiese, Schatten, große Bäume, Nutzflächen am Dorfrand.
import { PLOTS, PLAZA, LAND, STREAMS, WX0, WX1, H, horizonY, depthScale } from './world.js?v=25';
import { baecheUnten } from './unten_wege.js?v=3';
import { makeNoise, rng } from './core.js?v=3';
const clamp = (v, a = 0, b = 1) => (v < a ? a : v > b ? b : v), lerp = (a, b, t) => a + (b - a) * t, weich = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const NA = makeNoise(211), NB = makeNoise(97), NC = makeNoise(5), hx = (h) => { const n = parseInt(h.slice(1), 16); return [n >> 16, (n >> 8) & 255, n & 255]; };
const hash = (a, b = 0) => { let x = (Math.imul(a | 0, 374761393) + Math.imul(b | 0, 668265263)) >>> 0; x = Math.imul(x ^ (x >>> 13), 1274126177) >>> 0; return ((x ^ (x >>> 16)) >>> 0) / 4294967296; };
const WIESE = ['#1d4038', '#28553d', '#356b41', '#4a8345', '#669a4a', '#86b154', '#a9c662', '#cfd97a'].map(hx);
const LAUB = ['#12302d', '#1b4436', '#27593b', '#3a7340', '#578f46', '#7fab50', '#accb62', '#d6e088'].map(hx);
const ERDE = ['#4e3d2f', '#6a523b', '#86694a', '#a08260', '#b99c77', '#cfb58f'].map(hx);
const ramp = (R, t) => { const v = clamp(t) * (R.length - 1), i = Math.min(R.length - 2, Math.floor(v)), f = v - i, a = R[i], b = R[i + 1]; return [lerp(a[0], b[0], f), lerp(a[1], b[1], f), lerp(a[2], b[2], f)]; };
const stufig = (R, t, n = 2) => ramp(R, Math.round(clamp(t) * (R.length - 1) * n) / ((R.length - 1) * n));

// Baum mit Laubwolken: viele Blattballen, oben warm beleuchtet, unten tief blaugrün; Wurzeln, Astgabeln, Moos
const baumCache = new Map();
export function baumBild(art, gr, saat) {
  const key = art + Math.round(gr) + '|' + saat; if (baumCache.has(key)) return baumCache.get(key);
  const r = rng(saat * 7919 + 13), B = art === 'riese' ? 1.45 : art === 'busch' ? 1.9 : art === 'obst' ? 1.15 : 1.05, w = Math.ceil(gr * B) + 10, h = Math.ceil(gr * 1.12) + 8, cv = document.createElement('canvas'); cv.width = w; cv.height = h;
  const c = cv.getContext('2d'), im = c.createImageData(w, h), d = im.data, cx = w / 2, fuss = h - 4, tiefe = new Float32Array(w * h).fill(-9);
  const set = (x, y, k) => { x |= 0; y |= 0; if (x < 0 || y < 0 || x >= w || y >= h) return; const i = (y * w + x) * 4; d[i] = k[0]; d[i + 1] = k[1]; d[i + 2] = k[2]; d[i + 3] = 255; };
  const RINDE = ['#2a2019', '#42311f', '#5e472e', '#7c6142', '#9a7f58'].map(hx);
  const stamm = (x0, y0, x1, y1, b0, b1, krumm = 0) => { const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5); for (let i = 0; i <= n; i++) { const t = i / n, x = lerp(x0, x1, t) + Math.sin(t * 3.1) * krumm, y = lerp(y0, y1, t), b = lerp(b0, b1, t); for (let k = -b; k <= b; k++) { const l = 0.55 - k / (b + 0.5) * 0.35 + (NB.noise((x + k) * 0.6, y * 0.18) - 0.5) * 0.5, moos = art === 'riese' && NB.noise((x + k) * 0.25, y * 0.2 + 7) > 0.58; set(x + k, y, moos ? ramp(LAUB, 0.25 + l * 0.5) : ramp(RINDE, l)); } } };
  const kronenY = fuss - gr * (art === 'busch' ? 0.3 : art === 'obst' ? 0.56 : 0.62), R = gr * (art === 'riese' ? 0.6 : art === 'busch' ? 0.62 : art === 'obst' ? 0.38 : 0.4), Ry = gr * (art === 'busch' ? 0.3 : art === 'riese' ? 0.34 : 0.36);
  if (art !== 'busch') { const sb = Math.max(1, gr * (art === 'riese' ? 0.05 : 0.032)), schief = (r() - 0.5) * gr * 0.12; stamm(cx, fuss, cx + schief, kronenY, sb * 1.5, sb * 0.8, schief * 0.4); for (let k = 0; k < (art === 'riese' ? 6 : 3); k++) { const a = (k / 5 - 0.5) * 2 + (r() - 0.5) * 0.4; stamm(cx, fuss - 2, cx + a * sb * 4.2, fuss + 1 - Math.abs(a) * 1.5, sb * 0.7, 0.4); stamm(cx + schief, kronenY + gr * 0.12, cx + a * R * 0.9, kronenY - gr * 0.06 * (1 - Math.abs(a)), sb * 0.55, 0.5); } }
  // Blattballen: hinten/unten zuerst, vorn/oben zuletzt
  const ballen = [], n = art === 'riese' ? 46 : art === 'busch' ? 12 : 24; for (let i = 0; i < n; i++) { const a = r() * 6.283, q = Math.sqrt(r()) * 0.86, x = cx + Math.cos(a) * q * R, y = kronenY + Math.sin(a) * q * Ry * (Math.sin(a) > 0 ? 0.62 : 1), g = gr * (art === 'riese' ? 0.1 : art === 'busch' ? 0.17 : 0.125) * (0.7 + r() * 0.65); ballen.push([x, y, g]); }
  ballen.sort((a, b) => (b[1] + b[2] * 0.4) - (a[1] + a[2] * 0.4)); // oben liegende Ballen zuletzt: sie fangen das Licht
  for (const [bx, by, g] of ballen) { const hoch = (kronenY + Ry * 0.6 - by) / (Ry * 1.7); for (let y = -g; y <= g; y++) for (let x = -g * 1.25; x <= g * 1.25; x++) { const X = bx + x, Y = by + y, rn = (NA.noise(X * 0.42, Y * 0.5 + saat) - 0.5) * 0.62 + (hash(X, Y) - 0.5) * 0.16, q = Math.hypot(x / (g * 1.25), y / g) + rn; if (q > 1) continue; const nx = x / (g * 1.25), ny = y / g, blatt = NB.noise(X * 0.75, Y * 0.95), l = 0.4 - ny * 0.34 - nx * 0.16 + hoch * 0.2 + (blatt - 0.5) * 0.42 - Math.max(0, q - 0.72) * 0.35; const k = stufig(LAUB, l, 1); set(X, Y, k); } }
  if (art === 'obst') for (let i = 0; i < 15; i++) { const a = r() * 6.28, q = Math.sqrt(r()) * 0.75, x = cx + Math.cos(a) * q * R, y = kronenY + Math.sin(a) * q * Ry; set(x, y, [206, 58, 44]); set(x + 1, y, [164, 38, 34]); set(x, y - 1, [240, 128, 84]); }
  c.putImageData(im, 0, 0); const o = { cv, w, h, cx, fuss }; baumCache.set(key, o); return o;
}

// ------------------------------------------------------------------ Bild des Dorfes
export function malDorf(c, scene, { sprites, aecker, nutz, wild = 0.5, mauern }) {
  const VH = 380, HH = H + VH, W0 = WX1 - WX0, st = scene.siedlung || 0, unten = baecheUnten(STREAMS, H, VH, PLOTS.filter((p) => p.y > H)), yMax = HH;
  const I = (x, y) => (y | 0) * W0 + ((x - WX0) | 0), N = W0 * HH, pf = new Float32Array(N).fill(-40), nass = new Float32Array(N).fill(40), schatten = new Float32Array(N), boden = new Uint8Array(N);
  // 1 = bemalbarer Boden, 2 = Bach unten, 0 = Himmel/Fels/Bach oben (bleibt)
  for (let x = WX0; x < WX1; x++) { const hz = Math.floor(horizonY(x)) + 1, F = LAND.STEPS.filter((q) => x >= q.x0 && x <= q.x1 && q.h(x) >= 0.8).map((q) => ({ top: q.edge(x), bot: q.edge(x) + q.h(x) })); for (let y = Math.max(0, hz); y < HH; y++) { let ok = 1; if (y < H) { for (const f of F) if (y >= f.top - 1 && y <= f.bot + 1) ok = 0; if (ok && LAND.inForest(x, y)) ok = 3; } boden[I(x, y)] = ok; } }
  const stempelNass = (x, y, w, art) => { const R = w / 2 + 16; for (let yy = -R * 0.6; yy <= R * 0.6; yy++) for (let xx = -R; xx <= R; xx++) { const X = Math.round(x + xx), Y = Math.round(y + yy); if (X < WX0 || X >= WX1 || Y < 0 || Y >= HH) continue; const i = I(X, Y), d = Math.hypot(xx, yy * 1.5) - w / 2; if (d < nass[i]) nass[i] = d; } };
  for (const s of STREAMS) { const n = s.pts.length - 1; for (let i = 0; i < n; i++) { const [ax, ay] = s.pts[i], [bx, by] = s.pts[i + 1], m = Math.ceil(Math.hypot(bx - ax, by - ay) / 3); for (let k = 0; k <= m; k++) stempelNass(lerp(ax, bx, k / m), lerp(ay, by, k / m), s.w((i + k / m) / n) * 1.5 + 2); } }
  for (const b of unten) for (let i = 0; i < b.pts.length - 1; i++) { const [ax, ay] = b.pts[i], [bx, by] = b.pts[i + 1], m = Math.ceil(Math.hypot(bx - ax, by - ay) / 3); for (let k = 0; k <= m; k++) stempelNass(lerp(ax, bx, k / m), lerp(ay, by, k / m), b.w * 1.5 + 2 + (ay - H) * 0.012); }

  // ---- Wege: jeder geht den bequemsten Weg, wo viele gehen, wird er breiter (wie echte Trampelpfade)
  const C = 5, cols = Math.floor(W0 / C), rows = Math.floor(HH / C), cost = new Float32Array(cols * rows), viel = new Float32Array(cols * rows), nav = scene.village.nav, ring = mauern;
  for (let cy = 0; cy < rows; cy++) for (let cx = 0; cx < cols; cx++) { const x = WX0 + (cx + 0.5) * C, y = (cy + 0.5) * C, b = boden[I(x, y)]; let k = 1 + NC.fbm(x * 0.02, y * 0.035, 3) * 1.6; if (!b || y < horizonY(x) + 8) k = 400; if (b === 3) k = 30; if (nass[I(x, y)] < 2) k += 26; if (y < H && !b) { const q = nav.at(x, y); if (q < 1) k = 1; } cost[cy * cols + cx] = k; }
  const block = (x, y, rx, ry, v) => { for (let cy = Math.max(0, ((y - ry) / C) | 0); cy <= Math.min(rows - 1, ((y + ry) / C) | 0); cy++) for (let cx = Math.max(0, ((x - rx - WX0) / C) | 0); cx <= Math.min(cols - 1, ((x + rx - WX0) / C) | 0); cx++) { const X = WX0 + (cx + 0.5) * C, Y = (cy + 0.5) * C; if (((X - x) / rx) ** 2 + ((Y - y) / ry) ** 2 <= 1.1) cost[cy * cols + cx] = Math.max(cost[cy * cols + cx], v); } };
  const tueren = [];
  for (const s of sprites) { const b = s.y + s.h; for (let y = b - Math.min(s.h * 0.55, 46); y < b; y += C) for (let x = s.x + 2; x < s.x + s.w - 2; x += C) { const i = (Math.floor(y - s.y) * s.w + Math.floor(x - s.x)) * 4 + 3; if (s.data[i]) block(x, y, 4, 4, 400); } const p = PLOTS.find((q) => q.id === s.plotId); tueren.push({ x: (p ? p.x : s.x + s.w / 2) - s.w * 0.12, y: b + 4, s, g: s.w }); }
  for (const f of [...aecker, ...nutz.flat()]) if (f.drin || f.r) for (let y = f.y - (f.ry || 0); y < (f.ry ? f.y + f.ry : f.y + f.h); y += C) for (let x = f.ry ? f.x - f.r : f.x; x < (f.ry ? f.x + f.r : f.x + f.w); x += C) if (f.ry ? ((x - f.x) / f.r) ** 2 + ((y - f.y) / f.ry) ** 2 < 1 : f.drin(x, y)) block(x, y, 5, 4, 60);
  for (const q of ring) if (!q.tor) block(q[0], q[1], 4, 4, 400); else block(q[0], q[1], 1, 1, 0);
  const suche = (x0, y0, x1, y1) => { const s = Math.floor((y0) / C) * cols + Math.floor((x0 - WX0) / C), z = Math.floor(y1 / C) * cols + Math.floor((x1 - WX0) / C), g = new Float32Array(cols * rows).fill(1e9), von = new Int32Array(cols * rows).fill(-1), heap = [[0, s]], ex = z % cols, ey = (z / cols) | 0; g[s] = 0;
    const push = (e) => { heap.push(e); let i = heap.length - 1; while (i) { const p = (i - 1) >> 1; if (heap[p][0] <= heap[i][0]) break; [heap[p], heap[i]] = [heap[i], heap[p]]; i = p; } }, pop = () => { const t = heap[0], l = heap.pop(); if (heap.length) { heap[0] = l; let i = 0; for (;;) { let a = 2 * i + 1; if (a >= heap.length) break; if (a + 1 < heap.length && heap[a + 1][0] < heap[a][0]) a++; if (heap[i][0] <= heap[a][0]) break; [heap[i], heap[a]] = [heap[a], heap[i]]; i = a; } } return t; };
    while (heap.length) { const [, i] = pop(); if (i === z) break; const x = i % cols, y = (i / cols) | 0; for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { if (!dx && !dy) continue; const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= cols || Y >= rows) continue; const j = Y * cols + X, L = Math.hypot(dx, dy * 1.45), n = g[i] + L * cost[j] / (1 + Math.min(3.2, viel[j] * 1.1)); if (n < g[j] - 1e-4) { g[j] = n; von[j] = i; push([n + Math.hypot(X - ex, (Y - ey) * 1.45) * 0.24, j]); } } }
    const p = []; for (let i = z; i >= 0 && p.length < 4000; i = von[i]) { p.push(i); if (i === s) break; } return p; };
  const tor = ring.filter((q) => q.torEnde != null); for (const q of tor) for (let k = 0; k < 1; k++) block(q[0], q[1], 1, 1, 0);
  const ausgaenge = [[480, HH - 4, 3.2]]; const hz = (x) => horizonY(x) + 12; if (st >= 1) ausgaenge.push([WX0 + 6, 470, 1.3], [WX1 - 8, 452, 1.3]);
  const wege = []; const gehe = (a, b, v) => { const p = suche(a[0], a[1], b[0], b[1]); for (const i of p) viel[i] += v; wege.push(p); };
  for (const a of ausgaenge) gehe([a[0], a[1]], [PLAZA.x, PLAZA.y + 12], a[2]);
  tueren.sort((a, b) => Math.hypot(a.x - PLAZA.x, a.y - PLAZA.y) - Math.hypot(b.x - PLAZA.x, b.y - PLAZA.y)); for (const t of tueren) gehe([t.x, t.y], [PLAZA.x, PLAZA.y + 12], t.s.type === 'langhaus' || t.s.type === 'markt' || t.s.type === 'gasthaus' ? 1.2 : 0.55);
  for (const n of nutz) if (n.tuer) { const q = n.von || tueren[0]; gehe([n.tuer[0], n.tuer[1]], [q.x, q.y], 0.35); }
  for (const a of aecker.slice(0, 5)) { const t = tueren.find((q) => q.s.type === 'scheune' || q.s.type === 'bauernhof') || tueren[0]; gehe([clamp(a.mitte[0], WX0 + 8, WX1 - 8), a.y + a.h + 1], [t.x, t.y], 0.25); }
  const bruecken = [], punkt = (i) => [WX0 + (i % cols + 0.5) * C, (((i / cols) | 0) + 0.5) * C];
  const erdFleck = (x, y, w) => { const R = w + 9; for (let yy = -R * 0.62; yy <= R * 0.62; yy++) for (let xx = -R; xx <= R; xx++) { const X = Math.round(x + xx), Y = Math.round(y + yy); if (X < WX0 || X >= WX1 || Y < 0 || Y >= HH) continue; const i = I(X, Y), v = w - Math.hypot(xx, yy * 1.62); if (v > pf[i]) pf[i] = v; } };
  for (const p of wege) { let q = p.map((i) => [...punkt(i), viel[i]]); for (let r = 0; r < 4; r++) q = q.map((v, i) => i && i < q.length - 1 ? [0, 1, 2].map((k) => (q[i - 1][k] + v[k] * 2 + q[i + 1][k]) / 4) : v);
    for (let i = 0; i < q.length - 1; i++) { const [ax, ay, av] = q[i], [bx, by] = q[i + 1]; for (let k = 0; k < 3; k++) { const x = lerp(ax, bx, k / 3), y = lerp(ay, by, k / 3), s = depthScale(Math.min(H, y)), w = (1.5 + Math.min(5.6, Math.sqrt(av) * 2.3)) * s; erdFleck(x + Math.sin(y * 0.07 + x * 0.05) * 1.2, y, w); if (k === 0 && nass[I(clamp(x, WX0, WX1 - 1), y)] < 0) { const b = bruecken.find((z) => Math.hypot(z.x - x, z.y - y) < 20); if (b) { b.pts.push([x, y]); b.w = Math.max(b.w, w); } else bruecken.push({ x, y, w, pts: [[x, y]], dx: bx - ax, dy: by - ay }); } } } }
  for (const t of tueren) { const s = depthScale(Math.min(H, t.y)); erdFleck(t.x, t.y, 5 * s + t.g * 0.05); erdFleck(t.x + t.g * 0.16, t.y + 1, 3.5 * s + t.g * 0.05); if (['schmiede', 'markt', 'saegewerk', 'holzplatz', 'stall', 'pferdestall', 'gasthaus', 'zimmerei'].includes(t.s.type)) erdFleck(t.x + t.g * 0.02, t.y + 3, 10 * s + t.g * 0.08); }
  erdFleck(PLAZA.x, PLAZA.y + 2, 26); erdFleck(PLAZA.x - 16, PLAZA.y + 6, 16); erdFleck(PLAZA.x + 20, PLAZA.y + 3, 15);

  // ---- Bäume und Büsche: in Gruppen, am Bach, hinter Häusern, am Rand; nie auf Wegen oder vor Türen
  const r = rng(4711), baeume = [], belegt = (x, y, g, b) => { if (x < WX0 + 4 || x > WX1 - 4 || y < horizonY(x) + 8 || y > HH - 2) return true; const i = I(x, y); if (boden[i] !== 1 || pf[i] > -6 || nass[i] < 3) return true; if (b > 7 && ring.some((q) => (q.tor || q.torEnde != null) && Math.abs(q[0] - x) < b + 14 && y > q[1] - 4 && y - g < q[1] + 6)) return true; if (cost[Math.floor(y / C) * cols + Math.floor((x - WX0) / C)] > 20) return true;
    for (const s of [...sprites, ...aecker]) { const ub = Math.min(x + b, s.x + s.w) - Math.max(x - b, s.x), vb = Math.min(y, s.y + s.h) - Math.max(y - g, s.y); if (ub > 0 && vb > 0 && y > s.y + s.h - 4 && ub * vb > s.w * s.h * (s.acker ? 0.06 : 0.1)) return true; if (s.acker && s.drin(x, y)) return true; } for (const n of nutz.flat()) if (n.r && ((x - n.x) / (n.r + 6)) ** 2 + ((y - n.y) / (n.ry + 5)) ** 2 < 1) return true; return false; };
  const setz = (art, x, y, g) => { const s = depthScale(Math.min(H, y)), G = g * s, o = baumBild(art, G, 1 + Math.floor(r() * 9)); if (belegt(x, y, G, o.w * 0.4)) return false; if (baeume.some((q) => Math.hypot(q.x - x, (q.y - y) * 1.6) < (q.g + G) * (art === 'busch' || q.art === 'busch' ? 0.14 : 0.24))) return false; baeume.push({ x, y, o, g: G, art }); return true; };
  for (let nr = 0; nr < (wild > 0.7 ? 4 : 1); nr++) { const GR = wild > 0.7 ? 150 - nr * 12 : 112; let best = null; for (let i = 0; i < 500; i++) { const x = -200 + r() * 1360, y = 400 + r() * (st ? 300 : 130), G = GR * depthScale(Math.min(H, y)); if (belegt(x, y, G, G * 0.62)) continue; const d = Math.hypot(x - PLAZA.x, (y - PLAZA.y) * 1.5); const v = Math.abs(d - 190 - nr * 130); if (!best || v < best.v) best = { x, y, v }; } if (best) setz('riese', best.x, best.y, GR); }
  for (const s of STREAMS.map((q) => q.pts).concat(unten.map((b) => b.pts))) for (let i = 0; i < 16; i++) { const p = s[Math.floor(r() * s.length)]; setz(r() < 0.45 ? 'baum' : 'busch', p[0] + (r() < 0.5 ? -1 : 1) * (12 + r() * 14), p[1] + r() * 6, r() < 0.5 ? 44 : 17); }
  for (let k = 0; k < 14 + wild * 78; k++) { const x0 = WX0 + r() * W0, y0 = 350 + r() * (HH - 350), dicht = NC.fbm(x0 * 0.008, y0 * 0.014, 2); if (dicht < 0.54 - wild * 0.14) continue; const m = 2 + Math.floor(r() * 4); for (let j = 0; j < m; j++) setz(j === 0 || r() < 0.4 ? 'baum' : 'busch', x0 + (r() - 0.5) * 64, y0 + (r() - 0.5) * 28, j === 0 ? 50 + r() * 26 : 14 + r() * 32); }
  for (const s of sprites) for (let j = 0; j < 1 + wild * 5; j++) { const li = r() < 0.5; setz(r() < 0.35 ? 'baum' : 'busch', li ? s.x - 2 - r() * 10 : s.x + s.w + 2 + r() * 10, s.y + s.h - 4 - r() * 16, r() < 0.3 ? 46 : 13 + r() * 9); }
  for (const f of LAND.FORESTS) for (let k = 0; k < 150 * f.dense; k++) { const x = f.x0 + r() * (f.x1 - f.x0), y = Math.max(f.top(x), horizonY(x) + 4) + r() * 90; if (y < f.bottom(x) && x > WX0 && x < WX1 && pf[I(x, y)] < -5 && !sprites.some((q) => x > q.x - 8 && x < q.x + q.w + 8 && y > q.y + q.h - 2 && y - 34 < q.y + q.h) && !ring.some((q) => Math.abs(q[0] - x) < 7 && y > q[1] - 3 && y - 32 < q[1])) baeume.push({ x, y, o: baumBild('baum', (40 + r() * 26) * depthScale(y), 1 + k % 8), g: 40, art: 'baum' }); }
  for (let x = WX0 + 10; x < WX1; x += 16 + r() * 26) setz(r() < 0.5 ? 'baum' : 'busch', x, horizonY(x) + 9 + r() * 7, 26 + r() * 34);
  for (const [x, y, s] of LAND.TREES) { const g = Math.max(46, s * 1.25); if (boden[I(clamp(x, WX0, WX1 - 1), y)] && !sprites.some((q) => x > q.x - 4 && x < q.x + q.w + 4 && y > q.y + q.h - 6 && y - g * 0.6 < q.y + q.h)) baeume.push({ x, y, o: baumBild(y > 430 ? 'riese' : 'baum', g, 2 + Math.round(x) % 7), g, art: 'baum' }); }
  for (const n of nutz) for (const o of n) if (o.baum) baeume.push({ x: o.x, y: o.y, o: baumBild('obst', o.g * depthScale(Math.min(H, o.y)), o.saat), g: o.g, art: 'obst' });

  // ---- Schatten: Sonne von links oben; Häuser als geneigte Umrisse, Bäume als gefleckte Kronenschatten
  const schlag = (x, y, v) => { x = Math.round(x); y = Math.round(y); if (x < WX0 || x >= WX1 || y < 0 || y >= HH) return; const i = I(x, y); if (v > schatten[i]) schatten[i] = v; };
  for (const s of sprites) { if (s.type === 'markt') continue; const b = s.y + s.h - 3; for (let y = 0; y < s.h; y++) for (let x = 0; x < s.w; x++) if (s.data[(y * s.w + x) * 4 + 3] > 100) { const z = s.h - y; schlag(s.x + x + z * 0.5, b - z * 0.16 + 2, 0.9); schlag(s.x + x + z * 0.5, b - z * 0.16 + 3, 0.9); } for (let x = 2; x < s.w - 2; x++) for (let k = 0; k < 3; k++) schlag(s.x + x, b + k, 0.8); }
  for (const q of baeume) { const R = q.o.w * 0.5, sx = q.x + q.g * (q.art === 'busch' ? 0.12 : 0.34), sy = q.y + 1; for (let y = -R * 0.42; y <= R * 0.42; y++) for (let x = -R; x <= R; x++) { const d = Math.hypot(x / R, y / (R * 0.42)) + (NA.noise((sx + x) * 0.16, (sy + y) * 0.3) - 0.5) * 0.7; if (d < 0.95) schlag(sx + x, sy + y, NB.noise((sx + x) * 0.5, (sy + y) * 0.9) > 0.72 ? 0.35 : 0.85); } }
  { const q = schatten.slice(); for (let y = 1; y < HH - 1; y++) for (let x = 1; x < W0 - 1; x++) { const i = y * W0 + x; schatten[i] = (q[i] * 2 + q[i - 1] + q[i + 1] + q[i - W0] + q[i + W0]) / 6; } }

  // ---- Boden malen
  const im = c.getImageData(0, 0, W0, HH), d = im.data, sset = (x, y, k, a = 1) => { x |= 0; y |= 0; if (x < WX0 || x >= WX1 || y < 0 || y >= HH) return; const i = I(x, y), b = boden[i]; if (!b) return; const j = i * 4; if (a >= 1 || !d[j + 3]) { d[j] = k[0]; d[j + 1] = k[1]; d[j + 2] = k[2]; } else { d[j] = lerp(d[j], k[0], a); d[j + 1] = lerp(d[j + 1], k[1], a); d[j + 2] = lerp(d[j + 2], k[2], a); } d[j + 3] = 255; };
  const licht = (x, y) => { const g = NC.fbm(x * 0.0052 + 3, y * 0.011, 3), m = NA.fbm(x * 0.021, y * 0.045, 2); return 0.56 + (g - 0.5) * 0.95 + (m - 0.5) * 0.3; };
  const tint = (k, s) => s > 0.02 ? [k[0] * (1 - 0.5 * s), k[1] * (1 - 0.4 * s), k[2] * (1 - 0.2 * s)] : k;
  for (let y = 300; y < HH; y++) for (let x = WX0; x < WX1; x++) {
    const i = I(x, y), b = boden[i]; if (!b) continue; const s = depthScale(Math.min(H, y)), sh = schatten[i], n = nass[i];
    if (n < 0) { const t = 0.5 + (NA.noise(x * 0.14 + y * 0.05, y * 0.42) - 0.5) * 1.1, k = n > -1.3 ? [44, 84, 92] : t > 0.78 ? [206, 232, 232] : t > 0.5 ? [96, 160, 176] : [62, 124, 148]; sset(x, y, tint(k, sh * 0.8)); continue; }
    const rauh = (NB.fbm(x * 0.11, y * 0.2, 2) - 0.5) * 7 + (hash(x, y) - 0.5) * 1.6, e = pf[i] / s + rauh * (0.5 + 0.5 * wild) * 0.9;
    let k; const L = licht(x, y);
    if (e > 0) { const mitte = clamp(e / 5), kiesel = hash(x >> 1, y) > 0.965, spur = Math.abs(NB.noise(x * 0.05, y * 0.35) - 0.5) < 0.05; k = stufig(ERDE, 0.2 + mitte * 0.34 + (L - 0.5) * 0.4 + (NA.noise(x * 0.22, y * 0.6) - 0.5) * 0.3 - (spur ? 0.12 : 0), 2); if (kiesel) k = [168, 158, 140]; if (e < 1.1) k = k.map((v, q) => lerp(v, WIESE[1][q], 0.55)); }
    else { const feucht = weich(16, 2, n), t = L - feucht * 0.12 + (NA.noise(x * 0.3, y * 0.7) - 0.5) * 0.12; k = stufig(WIESE, t * 0.86, 2); if (e > -2.6) k = k.map((v, q) => lerp(v, ERDE[2][q], 0.42 * (1 + e / 2.6))); }
    sset(x, y, tint(k, sh));
  }
  // ---- Gras in Büscheln, von hinten nach vorn: hohes Gras abseits der Wege, kurz getreten daneben
  const blumen = [[[246, 240, 226], 0.66], [[240, 206, 84], 0.7], [[214, 128, 170], 0.73], [[150, 132, 214], 0.75]];
  for (let y = 330; y < HH; y += 1) { const s = depthScale(Math.min(H, y)), n = Math.round(W0 / (7.5 * s)); for (let q = 0; q < n; q++) {
    const x = WX0 + Math.floor((q + hash(q, y * 3)) * W0 / n), i = I(clamp(x, WX0, WX1 - 1), y); if (!boden[i] || nass[i] < 1) continue; const e = pf[i] / s + (NB.fbm(x * 0.11, y * 0.2, 2) - 0.5) * 7; if (e > -0.8) { if (e > 2 || hash(x, y) > 0.12) continue; }
    const wild1 = NC.fbm(x * 0.013 + 9, y * 0.026, 2), hoch = clamp(-e / 16) * (0.15 + wild * 0.95) * weich(0.34, 0.7, wild1), L = licht(x, y), sh = schatten[i], hh = Math.max(1, Math.round((1.3 + hoch * 9 + hash(x, y + 5) * 1.6) * s)), neig = (NA.noise(x * 0.012, y * 0.02) - 0.35) * 0.5;
    for (let k = 0; k < hh; k++) if (nass[I(clamp(x + neig * k * 0.6, WX0, WX1 - 1), Math.max(0, y - k))] > (k > 2 ? 0.8 : -0.6)) sset(x + neig * k * 0.6, y - k, tint(stufig(WIESE, L * 0.8 + (k / Math.max(3, hh)) * 0.3 - 0.06 + (hash(x, y) - 0.5) * 0.16, 1), sh));
    for (const [farbe, ab] of blumen) { const f = NA.fbm(x * 0.017 + farbe[0], y * 0.034 + farbe[2], 2); if (f > ab - wild * 0.03 && hash(x + 3, y) > 0.4 + (NB.fbm(x * 0.07, y * 0.12, 2)) * 0.75) { sset(x, y - hh, tint(farbe, sh)); if (s > 0.95) sset(x + 1, y - hh, tint(farbe.map((v) => v * 0.86), sh)); break; } } } }
  // Steine mit Moos, Trittsteine
  for (let k = 0; k < 130; k++) { const x = WX0 + r() * W0, y = 360 + r() * (HH - 366), i = I(x, y); if (boden[i] !== 1 || nass[i] < -1 || pf[i] > -2) continue; const g = (1.6 + r() * r() * 7) * depthScale(Math.min(H, y)); for (let yy = -g * 0.75; yy <= g * 0.45; yy++) for (let xx = -g; xx <= g; xx++) { const q = Math.hypot(xx / g, yy / (yy < 0 ? g * 0.75 : g * 0.45)) + (NB.noise((x + xx) * 0.4, (y + yy) * 0.5) - 0.5) * 0.4; if (q > 0.95) continue; const l = 0.5 - yy / g * 0.5 - xx / g * 0.25, moos = yy < -g * 0.12 && NA.noise((x + xx) * 0.3, (y + yy) * 0.4) > 0.5 - wild * 0.25; sset(x + xx, y + yy, moos ? ramp(WIESE, 0.25 + l * 0.5) : ramp([[58, 64, 72], [98, 104, 110], [150, 152, 148], [190, 188, 176]], l)); } }
  c.putImageData(im, 0, 0);
  // Stege, wo ein Pfad den Bach quert
  for (const b of bruecken) { const xs = b.pts.map((p) => p[0]), ys = b.pts.map((p) => p[1]), flach = Math.abs(b.dx) >= Math.abs(b.dy) * 0.8, mx = (Math.min(...xs) + Math.max(...xs)) / 2, my = (Math.min(...ys) + Math.max(...ys)) / 2, L = (flach ? Math.max(...xs) - Math.min(...xs) : Math.max(...ys) - Math.min(...ys)) + 12, B = Math.max(7, b.w * 1.5); c.fillStyle = 'rgba(18,34,40,.45)'; flach ? c.fillRect(mx - L / 2, my + B * 0.3, L, 3) : c.fillRect(mx - B / 2 + 2, my - L / 2, B, L); for (let k = 0; k < L; k += 3) { const h1 = hash(k, mx); c.fillStyle = h1 > 0.6 ? '#9a7a52' : h1 > 0.3 ? '#866642' : '#755637'; flach ? c.fillRect(Math.round(mx - L / 2 + k), Math.round(my - B * 0.42 + h1 * 1.5), 2, Math.round(B * 0.8)) : c.fillRect(Math.round(mx - B / 2 + h1 * 1.5), Math.round(my - L / 2 + k), Math.round(B), 2); } }
  return { baeume, schatten, pf, tueren, I };
}

// Moos auf alten Dächern, Gräser und Efeu am Mauerfuß: verwurzelt das Haus im Boden
export function einwachsen(s, wild) {
  const d = s.data.slice(), { w, h } = s, auf = (x, y) => x >= 0 && y >= 0 && x < w && y < h && d[(y * w + x) * 4 + 3] > 100;
  for (let y = 0; y < h * 0.62; y++) for (let x = 0; x < w; x++) if (auf(x, y)) { const i = (y * w + x) * 4, n = NC.fbm((s.x + x) * 0.05, (s.y + y) * 0.09, 3) + (NB.noise(x * 0.5, y * 0.6) - 0.5) * 0.2, ab = 0.78 - wild * 0.25; if (n > ab) { const l = (d[i] * 0.3 + d[i + 1] * 0.59 + d[i + 2] * 0.11) / 255, k = ramp(LAUB, 0.28 + l * 0.72), a = clamp((n - ab) * 9, 0, 0.78); for (let q = 0; q < 3; q++) d[i + q] = lerp(d[i + q], k[q], a); } }
  for (let x = 1; x < w - 1; x++) { let u = h - 1; while (u > h * 0.5 && !auf(x, u)) u--; if (u <= h * 0.5) continue; const n = NC.noise((s.x + x) * 0.09, s.y), hh = Math.round((n > 0.42 ? 2 + (n - 0.42) * 12 * (0.4 + wild) : 1) + hash(x, s.x) * 2); if (x > w * 0.3 && x < w * 0.46) continue; for (let k = 0; k < hh; k++) { const i = ((u - k) * w + x) * 4; const c = stufig(LAUB, 0.2 + Math.min(k, 5) / 12 + hash(x, k) * 0.22, 1); for (let q = 0; q < 3; q++) d[i + q] = c[q]; d[i + 3] = 255; } }
  return d;
}

// Nutzflächen am Dorfrand: Die Hütte bleibt im Dorf, Bäume, Körbe und Wasser liegen draußen
export function nutzflaechen(plaetze, typen) {
  const out = []; typen.forEach((t, k) => { const f = plaetze[k]; if (!f) return; const r = rng(Math.round(f.x * 7 + f.y * 3)), a = [], s = depthScale(Math.min(H, f.y)); a.art = t; a.tuer = [clamp(f.x, WX0 + 8, WX1 - 8), f.y + f.h * 0.5 + 2]; a.von = null;
    if (t === 'obst') for (let i = 0; i < 90 && a.length < 7; i++) { const x = f.x + (r() - 0.5) * f.w * 1.05, y = f.y + (r() - 0.5) * f.h * 1.05; if (!f.frei(x, y) || a.some((q) => Math.hypot(q.x - x, (q.y - y) * 1.7) < 25 * s)) continue; a.push({ x, y, g: 34 + r() * 12, saat: 1 + Math.floor(r() * 9), baum: true }); }
    if (t === 'teich') a.push({ f, x: f.x, y: f.y, r: Math.min(f.w * 0.46, 58 * s), ry: Math.min(f.h * 0.46, 21 * s), teich: true });
    if (t === 'bienen') for (let i = 0; i < 60 && a.length < 5; i++) { const x = f.x + (r() - 0.5) * f.w * 0.8, y = f.y + (r() - 0.5) * f.h * 0.9; if (!f.frei(x, y) || a.some((q) => Math.hypot(q.x - x, (q.y - y) * 1.6) < 15 * s)) continue; a.push({ x, y, korb: true, s }); }
    out.push(a); }); return out;
}
export function malTeich(c, t) {
  const x0 = Math.floor(t.x - t.r - 14), y0 = Math.floor(t.y - t.ry - 12), w = Math.ceil(t.r * 2 + 28), h = Math.ceil(t.ry * 2 + 24), im = c.getImageData(x0 - WX0, y0, w, h), d = im.data;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const X = x0 + x, Y = y0 + y, q = Math.hypot((X - t.x) / t.r, (Y - t.y) / t.ry) + (NC.fbm(X * 0.045, Y * 0.09, 2) - 0.5) * 0.75, i = (y * w + x) * 4; if (q > 1.08 || !t.f.frei(X, Y)) continue; let k;
    if (q > 0.98) k = ERDE[1]; else { const o = (Y - t.y) / t.ry, sp = NA.noise(X * 0.09, Y * 0.7), l = 0.42 + o * 0.22 + (sp - 0.5) * 0.4; k = stufig([[20, 52, 58], [32, 84, 92], [62, 128, 136], [120, 180, 178], [200, 226, 214]], l - weich(0.98, 0.8, q) * 0.02, 2); if (q > 0.9 && o < 0) k = k.map((v) => v * 0.62); const blatt = NB.fbm(X * 0.14, Y * 0.3, 2); if (blatt > 0.66 && q < 0.85) k = ramp(LAUB, 0.5 + (blatt - 0.66) * 2); if (blatt > 0.735 && q < 0.85) k = [240, 206, 214]; }
    d[i] = k[0]; d[i + 1] = k[1]; d[i + 2] = k[2]; d[i + 3] = 255; }
  c.putImageData(im, x0 - WX0, y0);
  // Steg und Schilf
  const P = (col, x, y, ww, hh) => { c.fillStyle = col; c.fillRect(Math.round(x), Math.round(y), ww, hh); }; for (let k = 0; k < t.r * 0.62; k += 3) { const x = t.x + t.r * 0.95 - k, y = t.y + t.ry * 0.25 + k * 0.05; P('rgba(10,30,34,.5)', x, y + 6, 3, 2); P(hash(k, 3) > 0.5 ? '#9a7a52' : '#7c5c3a', x, y, 2, 6); if (k % 12 === 0) P('#4a3524', x, y + 4, 1, 6); }
  for (let k = 0; k < 46; k++) { const a = 2.2 + hash(k, 9) * 2.9 + (k % 5 === 0 ? 2.4 : 0), x = t.x + Math.cos(a) * t.r * (0.94 + hash(k, 2) * 0.12), y = t.y + Math.sin(a) * t.ry * (0.96 + hash(k, 4) * 0.14), hh = 6 + hash(k, 5) * 9; for (let j = 0; j < hh; j++) P(`rgb(${stufig(LAUB, 0.3 + j / hh * 0.45, 1).map(Math.round)})`, x + Math.sin(k) * j * 0.12, y - j, 1, 1); if (k % 3 === 0) P('#6a4428', x + Math.sin(k) * hh * 0.12 - 0.5, y - hh - 2, 2, 4); }
}
export function malKorb(c, q) {
  const P = (col, x, y, w, h) => { c.fillStyle = col; c.fillRect(Math.round(x), Math.round(y), w, h); }, { x, y } = q, g = q.s; P('rgba(20,40,40,.35)', x - 5 * g, y, 14 * g, 2); P('#4e3826', x - 6 * g, y - 4, 2, 5); P('#4e3826', x + 4 * g, y - 4, 2, 5); P('#8a6844', x - 7 * g, y - 5, 14 * g, 2);
  const h = Math.round(11 * g); for (let k = 0; k < h; k++) { const t = k / h, b = Math.round(5.4 * g * Math.sqrt(1 - (1 - t) ** 2 * 0.96)); for (let i = -b; i <= b; i++) P(k % 3 === 2 ? '#8a6428' : i < -b * 0.3 ? '#f0d488' : i > b * 0.45 ? '#a87c38' : '#d2a850', x + i, y - 5 - h + k, 1, 1); } P('#2a1c12', x - 1, y - 8, 3, 2);
  for (let k = 0; k < 7; k++) P(k % 2 ? '#3a2a14' : '#f0c040', x + Math.sin(k * 4.1 + x) * 15, y - 10 - h + Math.cos(k * 2.7) * 9, 1, 1);
}
// Spuren der Bewohner rund ums Haus
export function malDinge(tueren, saat = 3) {
  const aus = []; let c = null;
  const P = (col, x, y, w, h) => { c.fillStyle = col; c.fillRect(Math.round(x), Math.round(y), w, h); }; tueren.forEach((t, i) => aus.push({ y: t.s.y + t.s.h + 2, mal: (ctx) => { c = ctx; const a = hash(i, saat), s = t.s, x = s.x + s.w, y = s.y + s.h - 3; if (['markt', 'wachturm', 'muehle'].includes(s.type)) return;
    if (a < 0.36) { const X = s.x + s.w * 0.06, Y = y + 2; P('rgba(20,40,40,.35)', X, Y, 15, 2); for (let r = 0; r < 3; r++) for (let k = 0; k < 5 - r; k++) { P('#4c3422', X + k * 3 + r * 1.5, Y - 3 - r * 3, 3, 3); P(hash(k, r + i) > 0.5 ? '#d8b078' : '#c09560', X + k * 3 + r * 1.5, Y - 3 - r * 3, 2, 2); } }
    else if (a < 0.58) { const X = x - s.w * 0.2, Y = y + 4; for (const dx of [0, 7]) { P('rgba(20,40,40,.35)', X + dx, Y, 8, 2); P('#5c4128', X + dx, Y - 7, 6, 7); P('#8a6540', X + dx, Y - 7, 2, 7); P('#3a3a3e', X + dx, Y - 5, 6, 1); P('#3a3a3e', X + dx, Y - 2, 6, 1); } }
    else if (a < 0.8 && ['wohnhaus', 'steinhaus', 'gasthaus', 'heilerhaus', 'bauernhof', 'langhaus'].includes(s.type)) { const X = x - 2, Y = y + 2; P('#5c4128', X, Y - 15, 2, 16); P('#5c4128', X + 30, Y - 12, 2, 16); for (let k = 0; k < 30; k++) P('#b8a888', X + k, Y - 14 + Math.sin(k / 30 * 3.14) * 3 + k * 0.1, 1, 1); [['#e6dcc4', 4, 6, 8], ['#a8503e', 13, 5, 6], ['#6a8aa0', 20, 6, 7]].forEach(([f, dx, w, h]) => { P(f, X + dx, Y - 11, w, h); P('rgba(30,40,60,.25)', X + dx + w - 2, Y - 11, 2, h); }); }
  } })); return aus;
}

// Wald hinter dem Dorf: gestaffelte Reihen, nach hinten heller und blauer, dazwischen Dunst
export function malWald(c, wild = 0.5) {
  const r = rng(808), W0 = WX1 - WX0; const reihen = [[-34, 0.86, 30], [-22, 0.66, 36], [-10, 0.42, 42], [3, 0.14, 46]];
  const g = c.createLinearGradient(0, 292, 0, 360); g.addColorStop(0, 'rgba(196,222,214,0)'); g.addColorStop(0.35, 'rgba(190,218,206,.9)'); g.addColorStop(1, 'rgba(150,190,170,1)');
  c.save(); c.beginPath(); c.moveTo(WX0, 280); c.lineTo(WX1, 280); for (let x = WX1; x >= WX0; x -= 4) c.lineTo(x, horizonY(x) + 3); c.closePath(); c.clip(); c.fillStyle = g; c.fillRect(WX0, 292, W0, 90);
  const dunst = [176, 208, 200]; for (const [dy, fern, hoch] of reihen) { for (let x = WX0 - 10; x < WX1 + 10; x += (4 + r() * 7) * (1.25 - fern * 0.5)) { const y = horizonY(clamp(x, WX0, WX1 - 1)) + dy + 2 + NC.noise(x * 0.012, dy) * 9, h = hoch * (0.62 + r() * 0.6) * (1 - fern * 0.25), laub = NC.noise(x * 0.02 + dy, 3) > 0.52; for (let k = 0; k < h; k++) { const t = k / h, b = laub ? Math.sin(Math.min(1, t * 1.15 + 0.08) * 3.05) * h * 0.34 : t * h * 0.24 * (0.7 + 0.5 * ((k % 5) / 5)); const Y = y - h + k; for (let i = -b; i <= b; i++) { const X = Math.round(x + i), n = NB.noise(X * 0.5, Y * 0.55), l = 0.34 - (i / (b + 1)) * 0.2 - t * 0.16 + (n - 0.5) * 0.5, v = stufig(LAUB, l, 1); if (Math.abs(i) > b - 1 && hash(X, Y) > 0.5) continue; c.fillStyle = `rgb(${v.map((q, z) => Math.round(lerp(q, dunst[z], fern)))})`; c.fillRect(X, Math.round(Y), 1, 1); } } }
    const n = c.createLinearGradient(0, 330 + dy, 0, 366 + dy); n.addColorStop(0, 'rgba(206,228,218,0)'); n.addColorStop(1, `rgba(206,228,218,${0.16 + fern * 0.3})`); c.fillStyle = n; c.fillRect(WX0, 320 + dy, W0, 60); }
  c.restore();
}
// Licht zum Schluss: warme Sonne von links oben, kühler Dunst hinten, schräge Strahlen
export function malLicht(c, wild = 0.5) {
  const W0 = WX1 - WX0; c.save(); c.globalCompositeOperation = 'source-atop';
  let g = c.createRadialGradient(140, 300, 40, 140, 300, 900); g.addColorStop(0, 'rgba(255,236,170,.13)'); g.addColorStop(0.5, 'rgba(255,232,170,.07)'); g.addColorStop(1, 'rgba(30,60,90,.13)'); c.fillStyle = g; c.fillRect(WX0, 280, W0, 660);
  g = c.createLinearGradient(0, 335, 0, 400); g.addColorStop(0, 'rgba(214,232,222,.1)'); g.addColorStop(1, 'rgba(214,232,222,0)'); c.fillStyle = g; c.fillRect(WX0, 300, W0, 100);
  c.restore();
}
