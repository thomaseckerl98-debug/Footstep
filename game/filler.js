// Landschaft über und unter der eigentlichen Dorfwelt: Himmel oben, Boden mit Wegen, Steinen und Büschen unten.
// Beides schließt farblich nahtlos an die Weltbilder an (Farben werden aus der obersten bzw. untersten Zeile gelesen).
export const OBEN_H = 360, UNTEN_H = 300;

function rng(seed) { let a = seed >>> 0; return () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const hstr = (s) => { let h = 2166136261; for (const ch of String(s)) h = Math.imul(h ^ ch.charCodeAt(0), 16777619); return h >>> 0; };
const mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
const css = (c, a = 1) => `rgba(${c[0] | 0},${c[1] | 0},${c[2] | 0},${a})`;

// Farbe eines Weltpixels aus mehreren Ebenen (oberste deckende zuerst)
function pixel(layers, W, x, y) {
  for (const d of layers) { if (!d) continue; const i = (y * W + x) * 4; if (d[i + 3] > 200) return [d[i], d[i + 1], d[i + 2]]; }
  return null;
}

export function zeichneOben(cv, back, W, { time = 'mittag', weather = 'klar', land = '' } = {}) {
  const c = cv.getContext('2d'), R = rng(hstr('oben' + land + time)), H = OBEN_H;
  const img = c.createImageData(W, H), d = img.data, nacht = time === 'nacht', abend = time === 'abend' || time === 'morgen';
  // Grundfarbe je Spalte aus der obersten Weltzeile, geglättet
  const basis = []; for (let x = 0; x < W; x++) basis.push(pixel([back], W, x, 0) || [120, 150, 190]);
  const glatt = basis.map((_, x) => { let s = [0, 0, 0], n = 0; for (let k = -12; k <= 12; k++) { const b = basis[Math.max(0, Math.min(W - 1, x + k))]; s[0] += b[0]; s[1] += b[1]; s[2] += b[2]; n++; } return s.map((v) => v / n); });
  for (let x = 0; x < W; x++) {
    const b = glatt[x], zen = nacht ? [b[0] * 0.45, b[1] * 0.5, b[2] * 0.75] : abend ? [b[0] * 0.7, b[1] * 0.68, b[2] * 0.95] : [b[0] * 0.72, b[1] * 0.82, Math.min(255, b[2] * 1.02)];
    for (let y = 0; y < H; y++) {
      const t = Math.pow(1 - y / (H - 1), 1.3), col = mix(b, zen, t), n = ((x * 7 + y * 13) % 5) - 2, i = (y * W + x) * 4;
      d[i] = col[0] + n; d[i + 1] = col[1] + n; d[i + 2] = col[2] + n; d[i + 3] = 255;
    }
  }
  c.putImageData(img, 0, 0);
  // Sterne in der Nacht
  if (nacht && weather === 'klar') for (let k = 0; k < 160; k++) { const x = R() * W, y = R() * H * 0.85, a = 0.35 + R() * 0.6; c.fillStyle = `rgba(255,250,235,${a})`; c.fillRect(x | 0, y | 0, R() < 0.12 ? 2 : 1, 1); }
  // Wolken: Pixel-Ballen, bei trübem Wetter mehr und dichter
  const trueb = ['wolkig', 'regen', 'schnee', 'nebel', 'sturm', 'gewitter'].includes(weather);
  const wolken = trueb ? 16 : nacht ? 4 : 8;
  for (let k = 0; k < wolken; k++) {
    const cx = R() * W, cy = H * (0.25 + R() * 0.7), w = 40 + R() * 110, h = 8 + R() * 14, b = glatt[Math.max(0, Math.min(W - 1, cx | 0))];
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

export function zeichneUnten(cv, layers, W, H, { season = 'sommer', land = '', roads = [] } = {}) {
  const c = cv.getContext('2d'), R = rng(hstr('unten' + land + season)), UH = UNTEN_H;
  const winter = season === 'winter', herbst = season === 'herbst', fruehling = season === 'fruehling';
  // Bodenfarbe je Spalte aus der untersten Weltzeile (Vordergrund vor Mittelgrund), geglättet
  const roh = []; for (let x = 0; x < W; x++) roh.push(pixel(layers, W, x, H - 2) || pixel(layers, W, x, H - 6) || (winter ? [222, 228, 236] : [90, 120, 60]));
  const boden = roh.map((_, x) => { let s = [0, 0, 0], n = 0; for (let k = -8; k <= 8; k++) { const b = roh[Math.max(0, Math.min(W - 1, x + k))]; s[0] += b[0]; s[1] += b[1]; s[2] += b[2]; n++; } return s.map((v) => v / n); });
  const img = c.createImageData(W, UH), d = img.data;
  for (let x = 0; x < W; x++) for (let y = 0; y < UH; y++) {
    // oben exakt die Weltfarbe, nach unten etwas dunkler (näher am Betrachter, im Schatten)
    const t = Math.min(1, y / UH), col = mix(boden[x], [boden[x][0] * 0.62, boden[x][1] * 0.66, boden[x][2] * 0.7], Math.pow(t, 0.8) * (y < 3 ? 0 : 1));
    const n = (((x * 13 + y * 7) ^ (x * y)) % 7) - 3, i = (y * W + x) * 4;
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
    for (let y = 0; y < UH; y++) { const x = a[0] + dx * (y + (H - a[1])), w = 8 + y * 0.12; c.fillStyle = css(mix(wegFarbe, [wegFarbe[0] * 0.7, wegFarbe[1] * 0.7, wegFarbe[2] * 0.7], y / UH)); c.fillRect(Math.round(x - w / 2), y, Math.round(w), 1); if (y % 9 === 0) { c.fillStyle = css(wegFarbe, 0.5); c.fillRect(Math.round(x - w / 3 + R() * w * 0.6), y, 2, 1); } }
  }
  // Grasbüschel / Schneehügel
  for (let k = 0; k < 260; k++) {
    const x = R() * W, y = 4 + R() * (UH - 8), s = 1 + y / UH * 2;
    if (winter) { c.fillStyle = 'rgba(245,248,252,.85)'; c.beginPath(); c.ellipse(x, y, 3 * s, 1.2 * s, 0, 0, 7); c.fill(); c.fillStyle = 'rgba(170,185,205,.5)'; c.fillRect(x - 2 * s, y + s, 4 * s, 1); }
    else { const g = herbst ? ['#8a6a32', '#a8803a', '#6a5a2a'] : ['#3f6a2c', '#4f7c36', '#2f5424']; for (let j = 0; j < 3; j++) { c.fillStyle = g[j]; c.fillRect(Math.round(x + j - 1), Math.round(y - s * (2 + j % 2)), 1, Math.round(s * (2 + j % 2))); } }
  }
  // Blumen im Frühling und Sommer
  if (!winter && !herbst) for (let k = 0; k < (fruehling ? 90 : 50); k++) { c.fillStyle = ['#e85a7a', '#f0d040', '#f4f0e8', '#9a6ad8'][k % 4]; const s = 1 + (k % 3 === 0 ? 1 : 0); c.fillRect((R() * W) | 0, (6 + R() * (UH - 10)) | 0, s, s); }
  // Steine
  for (let k = 0; k < 26; k++) {
    const x = R() * W, y = 10 + R() * (UH - 20), s = 2 + y / UH * 6 + R() * 3;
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
  for (let k = 0; k < 18; k++) { const y = 20 + R() * (UH - 30), x = R() < 0.5 ? R() * W * 0.22 : W - R() * W * 0.22; busch(x, y, 6 + y / UH * 10); }
  for (let k = 0; k < 10; k++) { const y = 30 + R() * (UH - 40); busch(R() * W, y, 4 + y / UH * 7); }
  for (let k = 0; k < 8; k++) { const y = 60 + R() * (UH - 60), x = R() < 0.5 ? R() * W * 0.15 : W - R() * W * 0.15; tanne(x, y, 30 + y / UH * 50); }
  // ein alter Zaun und ein umgestürzter Stamm
  { const fx = W * (0.3 + R() * 0.4), fy = 40 + R() * 30; for (let k = 0; k < 6; k++) { c.fillStyle = '#5a3e24'; c.fillRect(Math.round(fx + k * 9), Math.round(fy - 9), 2, 10); } c.fillStyle = '#7a5634'; c.fillRect(Math.round(fx), Math.round(fy - 7), 47, 2); c.fillRect(Math.round(fx), Math.round(fy - 3), 47, 2); if (winter) { c.fillStyle = '#eef3f8'; c.fillRect(Math.round(fx), Math.round(fy - 8), 47, 1); } }
  { const lx = W * (0.1 + R() * 0.8), ly = 120 + R() * 100; c.fillStyle = '#5a3e24'; c.fillRect(Math.round(lx), Math.round(ly), 46, 7); c.fillStyle = '#7a5634'; c.fillRect(Math.round(lx), Math.round(ly), 46, 2); c.fillStyle = '#c8a878'; c.beginPath(); c.ellipse(lx + 46, ly + 3.5, 3, 3.5, 0, 0, 7); c.fill(); if (winter) { c.fillStyle = '#eef3f8'; c.fillRect(Math.round(lx), Math.round(ly - 1), 46, 2); } }
}
