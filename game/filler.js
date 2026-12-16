// Landschaft über und unter der eigentlichen Dorfwelt: Himmel oben, Boden mit Wegen, Steinen und Büschen unten.
// Beides schließt farblich nahtlos an die Weltbilder an (Farben werden aus der obersten bzw. untersten Zeile gelesen).
import { TIMES, K } from './core.js?v=2';
export const OBEN_H = 360, UNTEN_H = 380;
// So viele Zeilen reicht der Himmel unter den Rand der Welt; dort blendet das Weltbild weich ein (CSS-Maske)
export const OBEN_UEBER = 28;

function rng(seed) { let a = seed >>> 0; return () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const hstr = (s) => { let h = 2166136261; for (const ch of String(s)) h = Math.imul(h ^ ch.charCodeAt(0), 16777619); return h >>> 0; };
const mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
const css = (c, a = 1) => `rgba(${c[0] | 0},${c[1] | 0},${c[2] | 0},${a})`;

// Farbe eines Weltpixels aus mehreren Ebenen (oberste deckende zuerst)
function pixel(layers, W, x, y) {
  for (const d of layers) { if (!d) continue; const i = (y * W + x) * 4; if (d[i + 3] > 200) return [d[i], d[i + 1], d[i + 2]]; }
  return null;
}

// Der Sonnenhof im Weltbild besteht wegen der Pixel-Palette aus harten Ringen. Hier werden nur die
// kontrastarmen Stufen rund um die Sonne weich gezeichnet; Wolken- und Bergkanten bleiben scharf.
export function sonneWeich(data, W, H, time, ox = 0) { return hofWeich(himmelWeich(data, W, H), W, H, time, ox); }
// Der Himmelsverlauf hat harte Stufen (Bänder). Waagerecht einfarbige Stellen werden senkrecht weich ineinander geblendet;
// Wolken, Berge und Bäume (waagerecht nicht einfarbig) bleiben unverändert.
function himmelWeich(data, W, H) {
  const yEnd = Math.min(H, 360), r = 18, out = new Uint8ClampedArray(data);
  const flach = new Uint8Array(W * yEnd);
  for (let y = 0; y < yEnd; y++) for (let x = 4; x < W - 4; x++) {
    const i = (y * W + x) * 4; let ok = 1;
    for (let k = -4; k <= 4 && ok; k++) { const j = i + k * 4; if (Math.abs(data[j] - data[i]) + Math.abs(data[j + 1] - data[i + 1]) + Math.abs(data[j + 2] - data[i + 2]) > 6) ok = 0; }
    flach[y * W + x] = ok;
  }
  for (let x = 0; x < W; x++) for (let y = 0; y < yEnd; y++) {
    if (!flach[y * W + x]) continue;
    const i = (y * W + x) * 4; let s0 = 0, s1 = 0, s2 = 0, n = 0;
    for (let k = -r; k <= r; k++) { const yy = y + k; if (yy < 0 || yy >= yEnd || !flach[yy * W + x]) continue; const j = (yy * W + x) * 4;
      if (Math.abs(data[j] - data[i]) + Math.abs(data[j + 1] - data[i + 1]) + Math.abs(data[j + 2] - data[i + 2]) > 60) continue; const w = r + 1 - Math.abs(k); s0 += data[j] * w; s1 += data[j + 1] * w; s2 += data[j + 2] * w; n += w; }
    if (n) { out[i] = s0 / n; out[i + 1] = s1 / n; out[i + 2] = s2 / n; }
  }
  return out;
}
function hofWeich(data, W, H, time, ox = 0) {
  const TT = TIMES[time] || TIMES.mittag; if (TT.body !== 'sun') return data;
  const sx = TT.sun[0] * K + ox, sy = TT.sun[1] * K, RR = 210, r = 7;
  const x0 = Math.max(0, Math.floor(sx - RR)), x1 = Math.min(W - 1, Math.ceil(sx + RR)), y0 = 0, y1 = Math.min(H - 1, Math.ceil(sy + RR));
  const bw = x1 - x0 + 1, bh = y1 - y0 + 1, A = new Float32Array(bw * bh * 3), B = new Float32Array(bw * bh * 3);
  for (let y = 0; y < bh; y++) for (let x = 0; x < bw; x++) { const i = ((y + y0) * W + x + x0) * 4, j = (y * bw + x) * 3; A[j] = data[i]; A[j + 1] = data[i + 1]; A[j + 2] = data[i + 2]; }
  const box = (src, dst, horiz) => { for (let a = 0; a < (horiz ? bh : bw); a++) for (let b = 0; b < (horiz ? bw : bh); b++) { let s0 = 0, s1 = 0, s2 = 0, n = 0;
    for (let k = -r; k <= r; k++) { const bb = b + k; if (bb < 0 || bb >= (horiz ? bw : bh)) continue; const j = (horiz ? a * bw + bb : bb * bw + a) * 3; s0 += src[j]; s1 += src[j + 1]; s2 += src[j + 2]; n++; }
    const j = (horiz ? a * bw + b : b * bw + a) * 3; dst[j] = s0 / n; dst[j + 1] = s1 / n; dst[j + 2] = s2 / n; } };
  box(A, B, true); const C = new Float32Array(B.length); box(B, C, false); box(C, B, true); box(B, C, false);
  const out = new Uint8ClampedArray(data);
  for (let y = 0; y < bh; y++) for (let x = 0; x < bw; x++) {
    const X = x + x0, Y = y + y0, dist = Math.hypot(X - sx, (Y - sy) * 1.2); if (dist >= RR) continue;
    const j = (y * bw + x) * 3, i = (Y * W + X) * 4;
    const diff = Math.max(Math.abs(C[j] - A[j]), Math.abs(C[j + 1] - A[j + 1]), Math.abs(C[j + 2] - A[j + 2]));
    const w = Math.max(0, Math.min(1, (42 - diff) / 22)) * Math.min(1, (RR - dist) / 50);
    if (w <= 0) continue;
    out[i] = A[j] + (C[j] - A[j]) * w; out[i + 1] = A[j + 1] + (C[j + 1] - A[j + 1]) * w; out[i + 2] = A[j + 2] + (C[j + 2] - A[j + 2]) * w;
  }
  return out;
}

export function zeichneOben(cv, back, W, { time = 'mittag', weather = 'klar', land = '', ox = 0 } = {}) {
  const c = cv.getContext('2d'), R = rng(hstr('oben' + land + time)), H = OBEN_H, OV = OBEN_UEBER, HT = H + OV;
  const img = c.createImageData(W, HT), d = img.data, nacht = time === 'nacht', abend = time === 'abend' || time === 'morgen';
  // Sonnenhof wie im Weltbild (drawSky), damit er oben weiterläuft statt am Rand abzubrechen
  const TT = TIMES[time] || TIMES.mittag, sx = TT.sun[0] * K + ox, sy = TT.sun[1] * K, L = TT.light;
  const hof = (x, y) => { if (TT.body !== 'sun') return 0; const dd = Math.hypot(x - sx, (y - sy) * 1.2); return Math.max(0, 1 - dd / (110 * K)) ** 2 * 0.28 * 255; };
  // Weltzeilen geglättet; einzelne Ausreißer (Sterne, Lichtpunkte) zählen nicht mit
  const zeile = (y) => { const roh = []; for (let x = 0; x < W; x++) roh.push(pixel([back], W, x, y) || [120, 150, 190]);
    const r = 8;
    // Median als robuste Mitte (Sterne verschieben ihn nicht), dann Mittelwert ohne Ausreißer
    const med = []; for (let x = 0; x < W; x++) { const m = [[], [], []]; for (let k = -r; k <= r; k++) { const q = roh[Math.min(W - 1, Math.max(0, x + k))]; m[0].push(q[0]); m[1].push(q[1]); m[2].push(q[2]); }
      med.push(m.map((a) => a.sort((u, v) => u - v)[r])); }
    // danach weich mitteln (keine harten Kanten an Lichtstrahlen)
    return med.map((_, x) => { let s0 = 0, s1 = 0, s2 = 0, n = 0; for (let k = -22; k <= 22; k++) { const q = med[Math.min(W - 1, Math.max(0, x + k))]; s0 += q[0]; s1 += q[1]; s2 += q[2]; n++; } return [s0 / n, s1 / n, s2 / n]; }); };
  const z0 = zeile(0);
  // weit geglättet: ohne Lichtstrahlen und Wolkenreste (die würden sonst senkrecht nach oben „weiterlaufen“)
  const z0w = z0.map((_, x) => { let s0 = 0, s1 = 0, s2 = 0, n = 0; for (let k = -80; k <= 80; k += 2) { const q = z0[Math.min(W - 1, Math.max(0, x + k))]; s0 += q[0]; s1 += q[1]; s2 += q[2]; n++; } return [s0 / n, s1 / n, s2 / n]; });
  // Grundfarbe ohne Sonnenhof: im Bereich des Hofs zwischen den Farben links und rechts davon verbinden
  const basis = z0w.map((b) => b.slice()), hofX = Math.sqrt(Math.max(0, (110 * K) ** 2 - (sy * 1.2) ** 2)) + 40;
  if (TT.body === 'sun' && hofX > 40) {
    const xa = Math.max(0, Math.floor(sx - hofX)), xb = Math.min(W - 1, Math.ceil(sx + hofX));
    const ca = z0w[xa], cb = z0w[xb];
    for (let x = xa; x <= xb; x++) { const t = xb > xa ? (x - xa) / (xb - xa) : 0; basis[x] = xa === 0 ? cb.slice() : xb === W - 1 ? ca.slice() : mix(ca, cb, t); }
  }
  const NAH = 60;
  for (let x = 0; x < W; x++) {
    const b = basis[x], zen = nacht ? [b[0] * 0.45, b[1] * 0.5, b[2] * 0.75] : abend ? [b[0] * 0.7, b[1] * 0.68, b[2] * 0.95] : [b[0] * 0.72, b[1] * 0.82, Math.min(255, b[2] * 1.02)];
    // Helligkeit des Hofs am Rand, nach oben so schwächer werdend wie im Weltbild
    const h0 = hof(x, 0), ex = [z0w[x][0] - b[0], z0w[x][1] - b[1], z0w[x][2] - b[2]];
    for (let y = 0; y < H; y++) {
      const t = Math.pow(1 - y / (H - 1), 1.3), f = h0 > 0.5 ? Math.min(1, hof(x, y - H) / h0) : 0;
      const fern = mix(b, zen, t), wN = Math.max(0, 1 - (H - 1 - y) / NAH), n = ((x * 7 + y * 13) % 5) - 2, i = (y * W + x) * 4;
      for (let c3 = 0; c3 < 3; c3++) { const far = fern[c3] + ex[c3] * f, near = z0[x][c3] - ex[c3] * (1 - f); d[i + c3] = far + (near - far) * wN + n; }
      d[i + 3] = 255;
    }
  }
  // Übergangszone: geglättete Weltzeilen, darüber blendet das Weltbild ein
  for (let y = 0; y < OV; y++) { const z = y === 0 ? z0 : zeile(y); for (let x = 0; x < W; x++) { const i = ((H + y) * W + x) * 4; d[i] = z[x][0]; d[i + 1] = z[x][1]; d[i + 2] = z[x][2]; d[i + 3] = 255; } }
  c.putImageData(img, 0, 0);
  // Sterne in der Nacht
  if (nacht && weather === 'klar') for (let k = 0; k < 160; k++) { const x = R() * W, y = R() * H * 0.85, a = 0.35 + R() * 0.6; c.fillStyle = `rgba(255,250,235,${a})`; c.fillRect(x | 0, y | 0, R() < 0.12 ? 2 : 1, 1); }
  // Wolken: Pixel-Ballen, bei trübem Wetter mehr und dichter
  const trueb = ['wolkig', 'regen', 'schnee', 'nebel', 'sturm', 'gewitter'].includes(weather);
  const wolken = trueb ? 16 : nacht ? 4 : 8;
  for (let k = 0; k < wolken; k++) {
    const cx = R() * W, cy = H * (0.25 + R() * 0.7), w = 40 + R() * 110, h = 8 + R() * 14, b = basis[Math.max(0, Math.min(W - 1, cx | 0))];
    const hell = nacht ? mix(b, [90, 100, 130], 0.5) : trueb ? mix(b, [200, 205, 212], 0.55) : mix(b, [255, 255, 255], 0.6), dunkel = mix(hell, b, 0.45);
    for (let j = 0; j < 7; j++) {
      const bx = cx + (R() - 0.5) * w, by = cy + (R() - 0.5) * h * 0.6, rr = h * (0.6 + R() * 0.7);
      c.fillStyle = css(dunkel, trueb ? 0.9 : 0.75); c.beginPath(); c.ellipse(bx, by + rr * 0.25, rr * 1.8, rr * 0.75, 0, 0, 7); c.fill();
      c.fillStyle = css(hell, trueb ? 0.95 : 0.85); c.beginPath(); c.ellipse(bx - rr * 0.2, by, rr * 1.5, rr * 0.6, 0, 0, 7); c.fill();
    }
  }
  // Vögel am Tag
  if (!nacht && !['regen', 'sturm', 'gewitter'].includes(weather)) for (let k = 0; k < 7; k++) {
    const x = R() * W, y = H * (0.4 + R() * 0.5); c.fillStyle = 'rgba(40,40,50,.6)';
    c.fillRect(x | 0, y | 0, 1, 1); c.fillRect((x - 1) | 0, (y - 1) | 0, 1, 1); c.fillRect((x + 1) | 0, (y - 1) | 0, 1, 1); c.fillRect((x - 2) | 0, (y - 1) | 0, 1, 1); c.fillRect((x + 2) | 0, (y - 1) | 0, 1, 1);
  }
}

export function zeichneUnten(cv, layers, W, H, { season = 'sommer', land = '', roads = [], ox = 0, frei = [] } = {}) {
  // Bauplätze der Vorstadt bleiben frei von Büschen, Tannen und Steinen
  const frei0 = (x, y, pad = 6) => !frei.some((p) => Math.hypot((p.x + ox - x) / (p.rad * 1.25 + pad), (p.y - H - y) / (p.rad * 0.6 + pad)) < 1);
  const c = cv.getContext('2d'), R = rng(hstr('unten' + land + season)), UH = UNTEN_H;
  const winter = season === 'winter', herbst = season === 'herbst', fruehling = season === 'fruehling';
  // Bodenfarbe je Spalte aus der untersten Weltzeile (Vordergrund vor Mittelgrund), geglättet
  const roh = []; for (let x = 0; x < W; x++) roh.push(pixel(layers, W, x, H - 2) || pixel(layers, W, x, H - 6) || (winter ? [222, 228, 236] : [90, 120, 60]));
  // weit geglättet, damit keine senkrechten Streifen entstehen
  const boden = roh.map((_, x) => { let s = [0, 0, 0], n = 0; for (let k = -70; k <= 70; k += 2) { const b = roh[Math.max(0, Math.min(W - 1, x + k))], g = 1 - Math.abs(k) / 75; s[0] += b[0] * g; s[1] += b[1] * g; s[2] += b[2] * g; n += g; } return s.map((v) => v / n); });
  // weiche Flecken (Schneewehen, Grasbüschel-Felder) statt Spaltenfarben
  const saat = hstr(land + season) % 997, zuf = (i, j) => { const h = Math.sin(i * 127.1 + j * 311.7 + saat * 1.37) * 43758.5453; return h - Math.floor(h); };
  const rausch = (x, y, sx, sy) => { const gx = x / sx, gy = y / sy, ix = Math.floor(gx), iy = Math.floor(gy), fx = gx - ix, fy = gy - iy, u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
    const a = zuf(ix, iy), b = zuf(ix + 1, iy), c2 = zuf(ix, iy + 1), d2 = zuf(ix + 1, iy + 1); return (a + (b - a) * u) * (1 - v) + (c2 + (d2 - c2) * u) * v; };
  const UEB = 34; // so viele Zeilen läuft das Weltbild gespiegelt weiter und blendet aus
  const img = c.createImageData(W, UH), d = img.data;
  for (let x = 0; x < W; x++) for (let y = 0; y < UH; y++) {
    const t = Math.min(1, y / UH), fl = (rausch(x, y, 70, 16) - 0.5) * (winter ? 22 : 18) + (rausch(x + 999, y, 23, 7) - 0.5) * 8;
    let col = mix(boden[x], [boden[x][0] * 0.62, boden[x][1] * 0.66, boden[x][2] * 0.7], Math.pow(t, 0.8));
    col = [col[0] + fl, col[1] + fl, col[2] + fl * (winter ? 1 : 0.8)];
    if (y < UEB) { const w = pixel(layers, W, x, H - 1 - y) || pixel(layers, W, x, H - 2); if (w) col = mix(w, col, Math.pow(y / UEB, 0.7)); }
    const n = (((x * 13 + y * 7) ^ (x * y)) % 5) - 2, i = (y * W + x) * 4;
    d[i] = col[0] + n; d[i + 1] = col[1] + n; d[i + 2] = col[2] + n; d[i + 3] = 255;
  }
  c.putImageData(img, 0, 0);
  // Wege, die unten aus dem Dorf führen, laufen weiter (perspektivisch breiter)
  const wegFarbe = winter ? [196, 204, 214] : herbst ? [140, 112, 78] : [150, 124, 86];
  for (const r of roads) {
    const pts = r.pts || []; if (pts.length < 2) continue;
    const [a, b] = pts[0][1] > pts[pts.length - 1][1] ? [pts[0], pts[1]] : [pts[pts.length - 1], pts[pts.length - 2]];
    if (a[1] < H - 25) continue;
    const dx = (a[0] - b[0]) / Math.max(1, Math.abs(a[1] - b[1])) * 0.6;
    for (let y = 0; y < UH; y++) { const x = a[0] + ox + dx * (y + (H - a[1])), w = 8 + y * 0.12; c.fillStyle = css(mix(wegFarbe, [wegFarbe[0] * 0.7, wegFarbe[1] * 0.7, wegFarbe[2] * 0.7], y / UH)); c.fillRect(Math.round(x - w / 2), y, Math.round(w), 1); if (y % 9 === 0) { c.fillStyle = css(wegFarbe, 0.5); c.fillRect(Math.round(x - w / 3 + R() * w * 0.6), y, 2, 1); } }
  }
  // Grasbüschel / Schneehügel
  const breit = W / 960;
  for (let k = 0; k < 260 * breit; k++) {
    const x = R() * W, y = 4 + R() * (UH - 8), s = 1 + y / UH * 2;
    if (winter) { c.fillStyle = 'rgba(245,248,252,.85)'; c.beginPath(); c.ellipse(x, y, 3 * s, 1.2 * s, 0, 0, 7); c.fill(); c.fillStyle = 'rgba(170,185,205,.5)'; c.fillRect(x - 2 * s, y + s, 4 * s, 1); }
    else { const g = herbst ? ['#8a6a32', '#a8803a', '#6a5a2a'] : ['#3f6a2c', '#4f7c36', '#2f5424']; for (let j = 0; j < 3; j++) { c.fillStyle = g[j]; c.fillRect(Math.round(x + j - 1), Math.round(y - s * (2 + j % 2)), 1, Math.round(s * (2 + j % 2))); } }
  }
  // Blumen im Frühling und Sommer
  if (!winter && !herbst) for (let k = 0; k < (fruehling ? 90 : 50); k++) { c.fillStyle = ['#e85a7a', '#f0d040', '#f4f0e8', '#9a6ad8'][k % 4]; const s = 1 + (k % 3 === 0 ? 1 : 0); c.fillRect((R() * W) | 0, (6 + R() * (UH - 10)) | 0, s, s); }
  // Steine
  for (let k = 0; k < 26 * breit; k++) {
    const x = R() * W, y = 10 + R() * (UH - 20), s = 2 + y / UH * 6 + R() * 3;
    if (!frei0(x, y)) continue;
    c.fillStyle = 'rgba(20,24,16,.3)'; c.beginPath(); c.ellipse(x + 1, y + s * 0.5, s * 1.2, s * 0.45, 0, 0, 7); c.fill();
    c.fillStyle = '#7f8288'; c.beginPath(); c.ellipse(x, y, s * 1.1, s * 0.7, 0, 0, 7); c.fill();
    c.fillStyle = '#a2a5aa'; c.beginPath(); c.ellipse(x - s * 0.3, y - s * 0.25, s * 0.6, s * 0.3, 0, 0, 7); c.fill();
    if (winter) { c.fillStyle = '#f2f5f9'; c.beginPath(); c.ellipse(x, y - s * 0.45, s * 0.9, s * 0.25, 0, 0, 7); c.fill(); }
  }
  // Büsche und kleine Tannen am Rand und verstreut
  const busch = (x, y, s) => {
    const g = herbst ? ['#5a4a22', '#7a5a2a', '#9a6a2a'] : ['#1f3a22', '#2c4c2c', '#3f6a36'];
    c.fillStyle = 'rgba(20,24,16,.35)'; c.beginPath(); c.ellipse(x + 2, y + s * 0.2, s * 1.3, s * 0.35, 0, 0, 7); c.fill();
    for (let j = 0; j < 3; j++) { c.fillStyle = g[j]; c.beginPath(); c.arc(x + (j - 1) * s * 0.55, y - s * (0.35 + j * 0.12), s * (0.65 - j * 0.1), 0, 7); c.fill(); }
    if (winter) { c.fillStyle = '#eef3f8'; c.beginPath(); c.ellipse(x, y - s * 0.85, s * 0.8, s * 0.22, 0, 0, 7); c.fill(); }
  };
  const tanne = (x, y, h) => {
    const w = h * 0.38; c.fillStyle = '#3a2a1a'; c.fillRect(Math.round(x - 1), Math.round(y - h * 0.12), 3, Math.round(h * 0.12));
    for (let j = 0; j < h * 0.9; j++) { const ww = (j / (h * 0.9)) * w; c.fillStyle = j % 4 === 0 ? '#1a3220' : '#24422a'; c.fillRect(Math.round(x - ww), Math.round(y - h + j), Math.round(ww * 2) || 1, 1); if (winter && j % 7 === 2) { c.fillStyle = '#e8eef4'; c.fillRect(Math.round(x - ww), Math.round(y - h + j), Math.round(ww * 1.2) || 1, 1); } }
  };
  for (let k = 0; k < 18 * breit; k++) { const y = 20 + R() * (UH - 30), x = R() < 0.5 ? R() * W * 0.22 : W - R() * W * 0.22; if (frei0(x, y, 10)) busch(x, y, 6 + y / UH * 10); }
  for (let k = 0; k < 10 * breit; k++) { const y = 30 + R() * (UH - 40), x = R() * W; if (frei0(x, y, 8)) busch(x, y, 4 + y / UH * 7); }
  for (let k = 0; k < 8 * breit; k++) { const y = 60 + R() * (UH - 60), x = R() < 0.5 ? R() * W * 0.15 : W - R() * W * 0.15; if (frei0(x, y, 14)) tanne(x, y, 30 + y / UH * 50); }
  // ein alter Zaun und ein umgestürzter Stamm
  { const fx = W * (0.3 + R() * 0.4), fy = 40 + R() * 30; if (frei0(fx + 23, fy, 30)) { for (let k = 0; k < 6; k++) { c.fillStyle = '#5a3e24'; c.fillRect(Math.round(fx + k * 9), Math.round(fy - 9), 2, 10); } c.fillStyle = '#7a5634'; c.fillRect(Math.round(fx), Math.round(fy - 7), 47, 2); c.fillRect(Math.round(fx), Math.round(fy - 3), 47, 2); if (winter) { c.fillStyle = '#eef3f8'; c.fillRect(Math.round(fx), Math.round(fy - 8), 47, 1); } } }
  { const lx = W * (0.1 + R() * 0.8), ly = 120 + R() * 100; if (frei0(lx + 23, ly, 30)) { c.fillStyle = '#5a3e24'; c.fillRect(Math.round(lx), Math.round(ly), 46, 7); c.fillStyle = '#7a5634'; c.fillRect(Math.round(lx), Math.round(ly), 46, 2); c.fillStyle = '#c8a878'; c.beginPath(); c.ellipse(lx + 46, ly + 3.5, 3, 3.5, 0, 0, 7); c.fill(); if (winter) { c.fillStyle = '#eef3f8'; c.fillRect(Math.round(lx), Math.round(ly - 1), 46, 2); } } }
}
