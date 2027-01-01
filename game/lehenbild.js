// Ortsbild eines Lehens (Reiter „Lehen“ im Dorf): Pixel-Ansicht in Schrägsicht, gebaut aus den Daten des Orts.
// Häuser (Zahl, Dachstil), Palisade/Mauer, Wachtürme, Kapelle, Mühle, Markt, Spezialität, laufender Bau,
// Leute, Unruhe und Jahreszeit. Gleicher Ort → gleiches Bild (Zufall aus der Orts-ID). Licht von links oben.
export const LB_W = 256, LB_H = 128;

function rng(seed) { let s = seed >>> 0 || 1; return () => { s ^= s << 13; s ^= s >>> 17; s ^= s << 5; return ((s >>> 0) % 100000) / 100000; }; }
function hstr(t) { let h = 2166136261; for (const ch of String(t)) { h ^= ch.charCodeAt(0); h = Math.imul(h, 16777619); } return h >>> 0; }
const hex = (h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
const css = (c, a = 1) => `rgba(${c.map((v) => Math.max(0, Math.min(255, Math.round(v)))).join(',')},${a})`;
const sc = (c, f) => c.map((v) => v * f);
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);

const JZ = {
  insel: { himmel: ['#4a9ad4', '#d4eef0'], berg: '#8c86a0', huegel: ['#8a9a58', '#b0ac68'], boden: ['#d0bc80', '#9a8a58'], nadel: '#4f8040', laub: ['#5a8a3a', '#88a850'], bluete: '#d8507a', schnee: false },
  fruehling: { himmel: ['#7fb4dc', '#d6ebf2'], berg: '#8aa0b8', huegel: ['#86a85e', '#a2c070'], boden: ['#93b55f', '#5f7f3c'], nadel: '#2f5634', laub: ['#7fb050', '#a8cf6a'], bluete: '#f0c0d0', schnee: false },
  sommer: { himmel: ['#6aa8da', '#cfe6f3'], berg: '#7d95ad', huegel: ['#6f9a48', '#8db458'], boden: ['#88ad52', '#55753a'], nadel: '#284e2c', laub: ['#4f8a3a', '#6fa64a'], bluete: '#f0e070', schnee: false },
  herbst: { himmel: ['#9cb0c0', '#eadcc0'], berg: '#8e94a0', huegel: ['#a08a4a', '#bc9c54'], boden: ['#a49052', '#6e6034'], nadel: '#34503a', laub: ['#c8702a', '#e0a040'], bluete: null, schnee: false },
  winter: { himmel: ['#a6b8cc', '#e2e9f0'], berg: '#aeb8c6', huegel: ['#d4dce6', '#e8edf3'], boden: ['#eef2f7', '#b8c4d4'], nadel: '#3a5448', laub: null, bluete: null, schnee: true },
};
const STIL = {
  stroh: { dach: '#c8a458', wand: '#dccaa2', balken: '#6a4a2c', fach: true },
  schilf: { dach: '#a89466', wand: '#d6c6a0', balken: '#5e4a32', fach: true },
  holz: { dach: '#6a4a34', wand: '#8a6440', balken: '#4a3220', fach: false },
  ziegel: { dach: '#a05a3a', wand: '#ddccb0', balken: '#6a4a30', fach: true },
  ziegelrot: { dach: '#b0482e', wand: '#e2d2b4', balken: '#6a3a26', fach: false },
  insel: { dach: '#c9704a', wand: '#f4eddc', balken: '#d8ccb0', fach: false },
  schiefer: { dach: '#4c5664', wand: '#a29e94', balken: '#4a4a48', fach: false },
};

export function lehenBild(l, jz = 'sommer') {
  const insel = l.stil === 'insel' || l.landschaft === 'insel'; if (insel) jz = 'insel'; // Sonneninseln: immer Sommer
  const cv = document.createElement('canvas'); cv.width = LB_W; cv.height = LB_H; cv.className = 'lehen-bild';
  const c = cv.getContext('2d'), R = rng(hstr(l.id || l.name)), J = JZ[jz] || JZ.sommer, S = STIL[l.stil] || STIL.stroh;
  const sp = new Set(l.spezial || []), W = LB_W, H = LB_H, winter = J.schnee;
  const px = (x, y, w, h, col) => { c.fillStyle = typeof col === 'string' ? col : css(col); c.fillRect(Math.round(x), Math.round(y), Math.max(1, Math.round(w)), Math.max(1, Math.round(h))); };
  // gefülltes Vieleck, scharf in Pixeln
  const poly = (pts, col) => {
    c.fillStyle = typeof col === 'string' ? col : css(col);
    const ys = pts.map((p) => p[1]), y0 = Math.floor(Math.min(...ys)), y1 = Math.ceil(Math.max(...ys));
    for (let y = y0; y < y1; y++) {
      const yy = y + 0.5, xs = [];
      for (let i = 0; i < pts.length; i++) { const [ax, ay] = pts[i], [bx, by] = pts[(i + 1) % pts.length]; if ((ay <= yy && by > yy) || (by <= yy && ay > yy)) xs.push(ax + (yy - ay) / (by - ay) * (bx - ax)); }
      xs.sort((a, b) => a - b); for (let k = 0; k + 1 < xs.length; k += 2) { const a = Math.round(xs[k]), b = Math.round(xs[k + 1]); if (b > a) c.fillRect(a, y, b - a, 1); }
    }
  };

  // ── Himmel und Ferne
  const h0 = hex(J.himmel[0]), h1 = hex(J.himmel[1]);
  for (let y = 0; y < 64; y += 2) px(0, y, W, 2, mix(h0, h1, y / 64));
  for (let i = 0; i < 3; i++) { const x = R() * W, y = 6 + R() * 16, w = 18 + R() * 26; px(x, y, w, 2, 'rgba(255,255,255,.6)'); px(x + 4, y - 2, w * 0.55, 2, 'rgba(255,255,255,.45)'); }
  const kamm = (y0, amp, f, ph, col, zack = 0) => { c.fillStyle = typeof col === 'string' ? col : css(col); for (let x = 0; x < W; x++) { const y = y0 - amp * (0.55 * Math.sin(x * f + ph) + 0.3 * Math.sin(x * f * 2.7 + ph * 1.3) + zack * Math.abs(Math.sin(x * f * 6 + ph))); c.fillRect(x, Math.round(y), 1, H - Math.round(y)); } };
  const berg = hex(J.berg);
  if (insel) { // Vulkan mit Schneehaube und Meer
    const vx = 60 + R() * 130; for (let x = 0; x < W; x++) { const d = Math.abs(x - vx), h = d < 74 ? Math.pow(1 - d / 74, 1.5) * 40 : 0; if (h > 0) { px(x, 54 - h, 1, h, mix(berg, h1, 0.25)); if (h > 27) px(x, 54 - h, 1, (h - 27) * 0.7 + x % 3, '#f4f6fa'); } }
    px(0, 52, W, 8, '#2a86b0'); px(0, 58, W, 6, '#4cc0c0'); for (let i = 0; i < 18; i++) px(R() * W, 53 + R() * 9, 6, 1, 'rgba(255,255,255,.45)');
  } else {
  kamm(50, 18, 0.022, R() * 6, mix(berg, h1, 0.35), 0.25);
  kamm(58, 10, 0.03, R() * 6, mix(hex(J.huegel[0]), h1, 0.25));
  }
  // Spezialität im Hintergrund
  if (sp.has('steinbruch') || sp.has('kalk')) {
    const x0 = 14 + R() * 20; poly([[x0, 70], [x0 + 10, 44], [x0 + 46, 42], [x0 + 58, 70]], '#b8b4a8'); poly([[x0 + 12, 70], [x0 + 18, 50], [x0 + 40, 49], [x0 + 46, 70]], '#d6d2c6');
    for (let k = 0; k < 6; k++) px(x0 + 16 + k * 5, 52 + (k % 3) * 5, 1, 6, '#8e8a80'); px(x0 + 20, 64, 18, 2, '#9a958a');
  }
  kamm(insel ? 67 : 66, insel ? 3 : 6, 0.045, R() * 6, J.huegel[1]);
  if (sp.has('wein')) for (let r = 0; r < 5; r++) for (let x = 150; x < 246; x += 5) px(x + r * 2, 52 + r * 3 + (x - 150) * 0.04, 3, 2, jz === 'herbst' ? '#7a3450' : winter ? '#9a8c7a' : '#3c6a2c');
  if (sp.has('korn')) for (let r = 0; r < 4; r++) px(8, 62 + r * 2, 70, 1, winter ? '#dfe5ee' : jz === 'sommer' ? '#d8b850' : '#9a8a4a');

  // ── Boden: nach vorn dunkler, Sprenkel
  const b0 = hex(J.boden[0]), b1 = hex(J.boden[1]);
  for (let y = 66; y < H; y++) px(0, y, W, 1, mix(b0, b1, Math.pow((y - 66) / (H - 66), 1.4) * 0.55));
  for (let i = 0; i < 260; i++) { const y = 68 + R() * (H - 68); px(R() * W, y, 1 + R() * 3, 1, mix(b0, b1, 0.5 + R() * 0.4)); }
  // Wasser vorn bei Fischern und Salzsiedern
  const wasser = sp.has('fischer') || sp.has('fischerei') || sp.has('salz') || sp.has('salzgarten');
  if (wasser) { poly([[0, 116], [W, 112], [W, H], [0, H]], winter ? '#b8c8d8' : '#4e7ea4'); for (let i = 0; i < 30; i++) px(R() * W, 116 + R() * 10, 4, 1, winter ? '#dfe8f0' : '#8ab4d0'); }
  // Weg: von vorn ins Dorf
  for (let y = 84; y < H; y++) { const t = (y - 84) / (H - 84), x = 128 + Math.sin(y * 0.09) * 6 * t + t * 18, w = 4 + t * 12; px(x - w / 2, y, w, 1, winter ? '#d2dae4' : '#ad9468'); }
  // Wolkenschatten weich
  if (!winter) for (let i = 0; i < 2; i++) { const x = R() * W, y = 72 + R() * 30; for (let k = 0; k < 6; k++) px(x + k * 3, y + (k % 2), 30 - k * 2, 3, 'rgba(20,30,20,.05)'); }

  // ── Bäume
  const nadel = insel ? (x, y, s) => { const h = 15 * s; for (let k = 0; k < h; k++) px(x + 2 * s * (k / h) ** 2, y - k, 1.5, 1, k % 3 ? '#8a6848' : '#6a4c34'); for (let f = 0; f < 7; f++) { const a = -Math.PI * (0.03 + 0.94 * f / 6); for (let q = 0; q < 6.5 * s; q++) px(x + 2 * s + Math.cos(a) * q, y - h + Math.sin(a) * q * 0.7 + q * q * 0.07 / s, 1, 1.6, q < 4 * s ? '#4f8040' : '#8ab04e'); } } : (x, y, s) => { const col = hex(J.nadel); for (let k = 0; k < 4; k++) { const w = (3 + k * 2.2) * s, yy = y - (14 - k * 3.4) * s; poly([[x, yy - 4 * s], [x + w, yy + 3 * s], [x - w, yy + 3 * s]], sc(col, 0.85 + k * 0.06)); if (winter) poly([[x, yy - 4 * s], [x + w * 0.5, yy], [x - w * 0.6, yy]], '#f2f5f9'); } px(x - 0.5, y - 2 * s, 1.5, 2 * s, '#4a3424'); };
  const laub = (x, y, s) => {
    px(x - 0.5, y - 8 * s, 2, 8 * s, '#5a4028');
    if (!J.laub) { for (let k = 0; k < 4; k++) { const a = -1.2 + k * 0.8; px(x + Math.cos(a) * 3 * s, y - 9 * s + Math.sin(a) * 3 * s, 1, 3 * s, '#5a4632'); } if (winter) px(x - 3 * s, y - 11 * s, 6 * s, 1, '#f2f5f9'); return; }
    const a = hex(J.laub[0]), b = hex(J.laub[1]);
    for (let k = 0; k < 14; k++) { const dx = (R() - 0.5) * 9 * s, dy = (R() - 0.5) * 7 * s; const r = (2 + R() * 2) * s; px(x + dx - r, y - 12 * s + dy - r, r * 2, r * 2, sc(dx < 0 ? b : a, 0.9 + dy * 0.02)); }
    if (J.bluete && jz === 'fruehling') for (let k = 0; k < 5; k++) px(x + (R() - 0.5) * 9 * s, y - 12 * s + (R() - 0.5) * 6 * s, 1, 1, J.bluete);
  };
  for (let i = 0; i < 9; i++) { const x = 4 + R() * 30, y = 72 + R() * 18; (R() < 0.6 ? nadel : laub)(x, y, 0.7 + (y - 70) / 40); }
  for (let i = 0; i < 9; i++) { const x = W - 4 - R() * 30, y = 72 + R() * 18; (R() < 0.5 ? nadel : laub)(x, y, 0.7 + (y - 70) / 40); }

  // ── Plätze im Dorf: Ellipse um die Mitte, hinten kleiner
  const n = Math.max(2, Math.min(22, l.haeuser || 3)), plaetze = [];
  const versuch = (x, y, w) => !plaetze.some((p) => Math.abs(p.y - y) < 7 && Math.abs(p.x - x) < (p.w + w) / 2 + 1);
  const markt = sp.has('markt'), kapelle = sp.has('kapelle') || l.art === 'kloster', muehle = sp.has('muehle');
  const reserv = [{ x: 128, y: 92, w: 30 }]; // Dorfplatz
  if (l.vorhaben) reserv.push({ x: 176, y: 96, w: 26 });
  if (kapelle) reserv.push({ x: 104, y: 76, w: 22 });
  for (const r of reserv) plaetze.push({ ...r, frei: true });
  for (let i = 0, tries = 0; i < n && tries < 600; tries++) {
    const a = R() * Math.PI * 2, rr = Math.sqrt(R()), x = 128 + Math.cos(a) * 82 * rr, y = 84 + Math.sin(a) * 15 * rr, s = 0.72 + (y - 69) / 30 * 0.42, w = (20 + R() * 8) * s;
    if (versuch(x, y, w)) { plaetze.push({ x, y, w, s, t: 'haus' }); i++; }
  }
  if (kapelle) plaetze.find((p) => p.frei && p.x === 104).t = 'kapelle';
  if (l.vorhaben) plaetze.find((p) => p.frei && p.x === 176).t = 'bau';
  plaetze.sort((a, b) => a.y - b.y);

  const dachC = hex(S.dach), wandC = hex(S.wand), arm = (l.wohlstand ?? 50) < 35, reich = (l.wohlstand ?? 50) >= 70;
  // Haus in Schrägsicht: Giebel links im Licht, Längsseite rechts im Schatten
  const haus = (x0, y, w, s, roh = 0) => {
    const g = Math.round(w * 0.42), wh = Math.round((9 + R() * 2) * s), rh = Math.round((8 + R() * 3) * s), x = Math.round(x0 - w / 2), top = y - wh;
    poly([[x + 2, y], [x + w + 4, y], [x + w + 1, y + 2], [x + 1, y + 2]], 'rgba(0,0,0,.2)');
    px(x, top, g, wh, wandC); px(x + g, top, w - g, wh, sc(wandC, 0.72));
    if (S.fach) { px(x, top, g, 1, S.balken); px(x, top, 1, wh, S.balken); px(x + g - 1, top, 1, wh, S.balken); px(x, top + Math.round(wh / 2), g, 1, S.balken); px(x + g, top, 1, wh, sc(hex(S.balken), 0.8)); }
    else for (let yy = top + 2; yy < y; yy += 2) { px(x, yy, g, 1, sc(wandC, 0.88)); px(x + g, yy, w - g, 1, sc(wandC, 0.64)); }
    px(x + Math.round(g / 2) - 1, y - Math.round(5 * s), 3, Math.round(5 * s), '#3a2818');
    for (let k = 0; k < 2; k++) px(x + g + 3 + k * Math.round((w - g) / 2.2), top + 3, 2, 2, winter ? '#f0c070' : '#2a3442');
    // Dach
    const ax = x + g / 2, ay = top - rh;
    poly([[ax, ay], [ax + (w - g) + 1, ay], [x + w + 2, top + 1], [x + g + 1, top + 1]], dachC);
    for (let k = 2; k < rh; k += 2) px(ax + (g / 2) * (k / rh) + 1, ay + k, w - g, 1, sc(dachC, 0.86));
    poly([[ax, ay], [x + g + 1, top + 1], [x - 1, top + 1]], wandC);
    if (S.fach) px(ax - 0.5, ay + 2, 1, rh - 2, S.balken);
    for (let k = 0; k <= rh; k++) { px(ax - (g / 2 + 1) * (k / rh) - 1, ay + k, 2, 1, sc(dachC, 0.62)); }
    px(ax, ay - 1, w - g + 1, 1, sc(dachC, 1.18));
    if (arm && R() < 0.5) px(ax + (w - g) * 0.4, ay + rh * 0.4, 3, 2, sc(dachC, 0.5));
    if (winter) { poly([[ax, ay - 1], [ax + (w - g) + 1, ay - 1], [ax + (w - g) + 3, ay + 3], [ax + 2, ay + 3]], '#f3f6fa'); for (let k = 0; k <= rh; k++) px(ax - (g / 2 + 1) * (k / rh) - 1, ay + k - 1, 2, 1, '#e8eef5'); }
    const kam = ax + Math.round((w - g) * 0.65); px(kam, ay - 2, 2, 4, '#5a4a42');
    if (winter || jz === 'herbst') for (let k = 0; k < 3; k++) px(kam - k + R() * 2, ay - 5 - k * 3, 2 + k, 2, `rgba(225,228,234,${0.55 - k * 0.14})`);
    if (reich && !winter && R() < 0.5) for (let k = 0; k < 3; k++) px(x + 1 + k * 2, y - 1, 1, 1, ['#e8c040', '#d85050', '#f4f4f4'][k]);
  };
  const kapelleZ = (x0, y) => {
    haus(x0 - 2, y, 22, 1); const tx = Math.round(x0 - 11), ty = y - 11;
    px(tx, ty - 16, 7, 16, '#d6d0c2'); px(tx + 5, ty - 16, 2, 16, '#b4ae9e'); px(tx + 2, ty - 13, 3, 4, '#2e2e34');
    poly([[tx + 3.5, ty - 24], [tx + 8, ty - 16], [tx - 1, ty - 16]], '#5a4c46'); if (winter) px(tx, ty - 17, 7, 1, '#f3f6fa');
  };
  const bauZ = (x0, y) => {
    const f = Math.max(0.08, Math.min(1, Number(l.vorhaben.fortschritt) || 0)), w = 24, x = Math.round(x0 - w / 2), wh = Math.round(3 + 8 * f);
    poly([[x + 2, y], [x + w + 4, y], [x + w + 1, y + 2], [x + 1, y + 2]], 'rgba(0,0,0,.18)');
    px(x, y - wh, w, wh, sc(wandC, 0.9)); px(x + 10, y - wh, w - 10, wh, sc(wandC, 0.7));
    for (const xx of [x - 1, x + 11, x + w]) px(xx, y - 18, 1, 18, '#6a4a2a');
    for (let yy = y - 4; yy > y - 18; yy -= 5) px(x - 1, yy, w + 2, 1, '#8a6a3a');
    px(x - 9, y - 3, 7, 3, '#8a5a32'); px(x - 8, y - 5, 5, 2, '#9a6a3a'); if (winter) px(x - 9, y - 4, 7, 1, '#f3f6fa');
    if (!l.vorhaben.stockt) { px(x + 13, y - 24, 2, 2, '#e0b090'); px(x + 13, y - 22, 2, 4, '#7a4a3a'); px(x + 4, y - 3, 2, 1, '#e0b090'); px(x + 4, y - 2, 2, 2, '#3a5a7a'); }
  };
  // Mühle hinten auf dem Hügel
  if (muehle) { const x = 210 - R() * 20, y = 64; px(x - 4, y - 14, 8, 14, '#cdbb98'); px(x + 1, y - 14, 3, 14, '#ab9a78'); poly([[x - 5, y - 14], [x, y - 20], [x + 5, y - 14]], '#7a5a3a'); c.strokeStyle = '#5a4430'; const a0 = (hstr(l.id) % 90) / 57; for (let k = 0; k < 4; k++) { const an = a0 + k * Math.PI / 2; for (let t = 0; t < 12; t++) px(x + Math.cos(an) * t, y - 16 + Math.sin(an) * t, 1, 1, '#5a4430'); } }
  // Fahne am Dorfplatz
  const fahne = () => { const x = 140, y = 92, col = hex(l.farbe || '#9a8f80'); px(x, y - 26, 1, 26, '#4a3a2a'); for (let k = 0; k < 7; k++) px(x + 1, y - 25 + k, 11 - Math.abs(k - 3) * 1.4 + Math.sin(k) * 1, 1, sc(col, k % 2 ? 0.85 : 1)); };
  let fahneGemalt = false;
  for (const p of plaetze) {
    if (!fahneGemalt && p.y > 92) { fahne(); fahneGemalt = true; }
    if (p.t === 'haus') haus(p.x, Math.round(p.y), Math.round(p.w), p.s);
    else if (p.t === 'kapelle') kapelleZ(p.x, Math.round(p.y));
    else if (p.t === 'bau') bauZ(p.x, Math.round(p.y));
  }
  if (!fahneGemalt) fahne();
  // Markt auf dem Dorfplatz
  if (markt) for (let i = 0; i < 3; i++) { const x = 112 + i * 10, y = 100; px(x, y - 6, 1, 6, '#5a3a22'); px(x + 7, y - 6, 1, 6, '#5a3a22'); for (let k = 0; k < 8; k += 2) px(x + k, y - 8, 2, 3, ['#c84a3a', '#e8d8b0', '#3a6a9a'][i]); px(x, y - 3, 8, 2, '#8a6a42'); }
  // Schafe
  if (sp.has('schafe') || sp.has('wolle')) for (let i = 0; i < 6; i++) { const x = 40 + R() * 40, y = 98 + R() * 8; px(x, y, 4, 3, winter ? '#d8d0c4' : '#f0ece0'); px(x + 4, y, 1, 2, '#3a3430'); }
  // Leute
  const kleid = ['#7a4a3a', '#3a5a7a', '#6a7a3a', '#8a6a3a', '#5a3a5a', '#a86a3a'];
  const mensch = (x, y, k, fackel) => { px(x, y, 2, 2, '#e0b090'); px(x, y + 2, 2, 3, kleid[k % kleid.length]); px(x, y + 5, 1, 1, '#3a2a20'); px(x + 1, y + 5, 1, 1, '#3a2a20'); if (fackel) { px(x + 2, y - 3, 1, 5, '#5a3a22'); px(x + 2, y - 5, 1, 2, '#f0a040'); px(x + 2, y - 6, 1, 1, '#ffe08a'); } };
  const leute = Math.max(2, Math.min(12, Math.round((l.einwohner || 30) / 8)));
  for (let i = 0; i < leute; i++) mensch(60 + R() * 136, 96 + R() * 12, i, false);
  if ((l.unruhe || 0) >= 60) {
    for (let i = 0; i < 6; i++) mensch(118 + i * 4, 100 + (i % 2), i + 2, i % 2 === 0);
    if (l.unruhe >= 85) for (let k = 0; k < 6; k++) px(124 + R() * 6 - k, 88 - k * 4, 3 + k, 3, `rgba(70,64,60,${0.45 - k * 0.06})`);
  }
  // Palisade oder Mauer vorn, mit Tor am Weg
  if ((l.mauer || 0) >= 1) {
    const stein = l.mauer >= 2;
    for (let x = 30; x < 228; x += 3) {
      const t = (x - 128) / 98, yb = 114 - (1 - t * t) * 4; if (x > 136 && x < 154) continue;
      const hh = stein ? 9 : 11 + ((x * 7) % 3);
      if (stein) { px(x, yb - hh, 3, hh, x % 6 ? '#a29e94' : '#8c887e'); px(x, yb - hh, 3, 1, '#bdb9ae'); }
      else { px(x, yb - hh, 2, hh, '#6a4a2a'); px(x + 2, yb - hh + 1, 1, hh - 1, '#4a3220'); px(x, yb - hh - 1, 1, 1, '#4a3220'); }
      if (winter) px(x, yb - hh - 1, 3, 1, '#f3f6fa');
    }
    px(136, 98, 2, 16, '#4a3220'); px(152, 98, 2, 16, '#4a3220'); px(135, 97, 20, 2, '#5a3a22');
  }
  // Wachtürme an den Enden
  for (let t = 0; t < Math.min(2, l.tuerme || 0); t++) {
    const x = t ? 220 : 30, y = 114; for (const xx of [x - 5, x + 4]) px(xx, y - 30, 2, 30, '#5a3a22'); for (let yy = y - 26; yy < y; yy += 8) px(x - 5, yy, 11, 1, '#7a5432');
    px(x - 7, y - 36, 15, 6, '#6a4a2a'); poly([[x, y - 44], [x + 9, y - 36], [x - 9, y - 36]], dachC); if (winter) poly([[x, y - 45], [x + 4, y - 41], [x - 4, y - 41]], '#f3f6fa');
  }
  // Vordergrund: Gras bzw. Schneewehen, ein paar Büsche
  for (let x = 0; x < W; x += 2) { const h = 2 + ((x * 13) % 5); px(x, H - h, 2, h, winter ? '#dfe6ef' : sc(b1, 0.8)); }
  if (J.laub || winter) for (let i = 0; i < 4; i++) { const x = R() < 0.5 ? R() * 50 : W - R() * 50; laub(x, H + 4, 0.9); }
  // Leichter Dunst über der Ferne und dunkle Ränder
  const g = c.createLinearGradient(0, 0, 0, H); g.addColorStop(0.35, 'rgba(255,255,255,0)'); g.addColorStop(0.5, css(h1, 0.12)); g.addColorStop(0.6, 'rgba(255,255,255,0)'); c.fillStyle = g; c.fillRect(0, 0, W, H);
  const v = c.createRadialGradient(W / 2, H * 0.55, H * 0.45, W / 2, H * 0.55, W * 0.7); v.addColorStop(0, 'rgba(0,0,0,0)'); v.addColorStop(1, 'rgba(20,14,8,.35)'); c.fillStyle = v; c.fillRect(0, 0, W, H);
  return cv;
}
