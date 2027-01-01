// Kleine Bilder am Ort des Geschehens: Was in einem Dorf gerade los ist, sieht man dort am Boden. Keine Zeichen, die in der Luft hängen.
// Maßeinheit m = Größe eines Pixels; (0,0) ist der Boden in der Mitte der Szene, y nach unten.
import { punkt } from './welt_gelaende.js?v=12';
const HOLZ = '#7a5434', DUNKEL = '#4a3220', HELL = '#a88050', TUCH = ['#a8483a', '#4a6a8a', '#6a7a3a', '#b88a3a', '#7a4a6a', '#5a5a62'];
// Titel der Geschichte (kommt so vom Server) -> Bild
const BILD = { 'Die Heilerin': 'kessel', 'Ein Dach für alle': 'zuflucht', 'Korn auf Vertrauen': 'korn', 'Eingeschneit': 'schnee', 'Das fehlende Schiff': 'strandfeuer', 'Die guten Nägel': 'paar', 'Das Loch im Weg': 'loch', 'Der Stein, der wandert': 'grenzstein', 'Die beste Suppe': 'kessel', 'Das erste Hufeisen': 'amboss', 'Augen am Waldrand': 'schafe', 'Frau Butter': 'kuh', 'Nicht kippen': 'faesser', 'Sieben Gänge': 'tafel', 'Ein Fass ohne Brief': 'fass', 'Der wichtige Besuch': 'tafel' };
export function bildZu(titel, ereignis) { const t = String(titel || ''); if (ereignis === 'fest' && !/Kuh|Butter|Suppe/.test(t)) return 'fest'; return BILD[t] || (t.startsWith('Balken') ? 'bau' : t.startsWith('Der Bär') ? 'gaukler' : 'korn'); }

const PLATZ = new Map();
// Freie Stelle am Rand eines Ortes: trocken, nicht im dichten Wald, nicht auf der Straße. Die Stelle bleibt immer dieselbe.
export function platzAm(o, r, nr, wege) {
  const key = o.id + '|' + Math.round(r) + '|' + nr + '|' + (wege?.length || 0); if (PLATZ.has(key)) return PLATZ.get(key);
  const nah = []; for (const w of wege || []) if (w.a === o.id || w.b === o.id) for (let i = 0; i < w.pts.length - 1; i++) { const [ax, ay] = w.pts[i], [bx, by] = w.pts[i + 1]; if (Math.hypot(ax - o.x, ay - o.y) < r * 3 + 60) for (let k = 0; k < 6; k++) nah.push([ax + (bx - ax) * k / 6, ay + (by - ay) * k / 6]); }
  let best = null, wert = 1e9; const start = [0.62, 2.55, 0.15, 3.0, -0.5, 3.65][nr % 6];
  for (let k = 0; k < 14; k++) { const a = start + (k % 2 ? -1 : 1) * Math.ceil(k / 2) * 0.42, x = o.x + Math.cos(a) * (r * 1.15 + 24), y = o.y + Math.sin(a) * (r * 0.95 + 14); let v = k * 0.3;
    for (const [dx, dy] of [[0, 0], [-12, 0], [12, 0], [0, -7], [0, 5]]) { const p = punkt(x + dx, y + dy); if (p.wasser) v += 30; v += p.wald * 1.5; }
    for (const [wx, wy] of nah) if (Math.hypot(wx - x, (wy - y) * 1.5) < 15) { v += 6; break; }
    if (v < wert) { wert = v; best = { x, y }; } }
  if (PLATZ.size > 400) PLATZ.clear(); PLATZ.set(key, best); return best;
}

export function szene(L, c, art, X, Y, m, t, { winter = false, nr = 0 } = {}) {
  const P = (x, y, w, h, f) => { c.fillStyle = L.ton(f); c.fillRect(Math.round(X + x * m), Math.round(Y + y * m), Math.max(1, Math.round(w * m)), Math.max(1, Math.round(h * m))); };
  const schatten = (x, y, b) => { c.fillStyle = 'rgba(16,20,30,.26)'; c.beginPath(); c.ellipse(X + x * m, Y + y * m, b * m, b * 0.3 * m, 0, 0, 7); c.fill(); };
  const M = (x, y, f = 0, was = null, lebhaft = 1) => { const q = t / 520 + x * 1.7 + nr, hops = lebhaft > 1 ? Math.max(0, Math.sin(t / 190 + x)) * 0.9 : 0; L.mensch(c, X + x * m + (lebhaft ? Math.round(Math.sin(q * 0.5)) * 0.4 * m : 0), Y + (y - 3.6 - hops) * m, m * 0.78, lebhaft ? t + x * 300 : 0, TUCH[(f + nr) % 6], was); };
  const feuer = (x, y, g = 0.7) => { P(x - 2, y - 0.6, 4.5, 1, DUNKEL); L.feuer(c, X + x * m, Y + (y - 0.4) * m, m * g, t); };
  const sack = (x, y) => { P(x, y - 3, 3, 3, '#b89a68'); P(x, y - 3, 1, 3, '#d4b884'); P(x + 1, y - 4, 1, 1, '#8a6e44'); };
  const fass = (x, y) => { P(x, y - 4, 4, 4, HOLZ); P(x, y - 4, 1, 4, HELL); P(x, y - 3.2, 4, 0.6, '#3a3636'); P(x, y - 1.4, 4, 0.6, '#3a3636'); };
  const karren = (x, y, leer) => { schatten(x + 5, y, 7); P(x, y - 4, 10, 2.4, HOLZ); P(x, y - 4, 10, 0.8, HELL); P(x + 10, y - 3.4, 4, 0.8, DUNKEL); P(x + 2.6, y - 2.6, 3, 3, DUNKEL); P(x + 3.6, y - 1.6, 1, 1, HELL); if (!leer) { sack(x + 1, y - 4); sack(x + 4, y - 4); sack(x + 7, y - 4); } };
  const kuh = (x, y, d = 1) => { schatten(x + 4, y, 5); P(x, y - 5, 8, 3.4, '#efe9dc'); P(x + 2.4, y - 4.6, 2.2, 1.6, '#4a3a30'); P(x + 2.4, y - 3.2, 3, 0.8, '#4a3a30'); P(d > 0 ? x + 7.6 : x - 2, y - 5.8, 2.6, 2.4, '#efe9dc'); P(d > 0 ? x + 9.6 : x - 2, y - 4.4, 0.9, 0.9, '#c89a8c'); P(x + 0.6, y - 1.8, 1, 1.8, '#c8c0ae'); P(x + 6, y - 1.8, 1, 1.8, '#c8c0ae'); };
  const geruest = (x, y) => { schatten(x + 6, y, 9); P(x, y - 7, 12, 7, winter ? '#8a8078' : '#8c7a5c'); for (let i = 0; i < 4; i++) P(x + i * 3.8, y - 11, 0.8, 11, HELL); P(x - 1, y - 7.4, 14, 0.9, HOLZ); P(x - 1, y - 11, 14, 0.9, HOLZ); for (let i = 0; i < 3; i++) P(x + 15, y - 1.4 - i * 1.5, 7 - i, 1.3, i % 2 ? HELL : HOLZ); };
  c.fillStyle = winter ? 'rgba(150,140,132,.3)' : 'rgba(120,96,62,.3)'; c.beginPath(); c.ellipse(X, Y, 17 * m, 5.2 * m, 0, 0, 7); c.fill(); // festgetretener Boden
  switch (art) {
    case 'korn': karren(-13, 0, true); sack(3, 1); P(7, 0.2, 3, 0.9, '#b89a68'); M(-1, 1, 0); M(12, 1, 2); M(9, -1.5, 3); break;
    case 'bau': geruest(-12, 0); M(-9, -7, 1, 'schaufel'); M(-2, 2, 3); M(12, 2, 0, 'schaufel'); break;
    case 'kessel': feuer(0, 0, 0.8); P(-3, -5.4, 6.4, 3.4, '#33302f'); P(-3.6, -5.8, 7.6, 0.8, '#55504e'); for (let i = 0; i < 3; i++) { const p = (t / 2600 + i / 3) % 1; c.fillStyle = `rgba(232,232,226,${0.5 * (1 - p)})`; c.beginPath(); c.arc(X + Math.sin(p * 5 + i) * 2 * m, Y - (6 + p * 9) * m, (1 + p * 2) * m, 0, 7); c.fill(); } M(-9, 1, 2); M(7, 1, 4); M(11, 0, 0); break;
    case 'zuflucht': karren(-15, -1); feuer(4, 1, 0.7); M(-1, 0, 1); M(1.6, 2, 3); M(9, 1, 5); M(12, 2, 0); break;
    case 'schnee': for (const [x, y, b] of [[-9, 0, 7], [8, 1, 6], [0, -2, 5]]) for (let i = 0; i < 4; i++) P(x - b + i * 1.4, y - i, (b - i * 1.4) * 2, 1.1, i > 1 ? '#f4f8fc' : '#d6e0ec'); M(-2, 2, 0, 'schaufel'); M(3, 1, 3, 'schaufel'); M(12, 2, 4, 'schaufel'); break;
    case 'strandfeuer': feuer(0, 0, 1); M(-7, 1, 1); M(6, 1, 3); M(10, 0, 5); break;
    case 'paar': P(-4, -9, 0.9, 9, HOLZ); P(4, -9, 0.9, 9, HOLZ); P(-4, -9.6, 9, 1.2, '#5f7a3c'); for (let i = 0; i < 5; i++) P(-3.6 + i * 1.9, -10 + (i % 2), 1, 1, i % 2 ? '#f2d6dc' : '#e8c25a'); M(-1.6, 0.6, 0); M(1.6, 0.6, 1); break;
    case 'loch': c.fillStyle = '#2c221a'; c.beginPath(); c.ellipse(X, Y, 5.4 * m, 2.1 * m, 0, 0, 7); c.fill(); P(-1.4, -3.4, 0.9, 3, '#8a7a6c'); P(0.8, -3.4, 0.9, 3, '#8a7a6c'); P(-1, -1.6, 2.4, 1.6, '#9c8c7c'); M(-10, 1, 0, 'schaufel'); M(8, 1, 3, 'schaufel'); break;
    case 'grenzstein': schatten(0, 0, 4); P(-2, -7, 4, 7, '#8c8a86'); P(-2, -7, 1.3, 7, '#b0aea8'); P(-1.4, -7.8, 2.8, 0.9, '#b0aea8'); M(-9, 1, 0); M(-12, 0, 3); M(7, 1, 1); M(10, 0, 4); break;
    case 'amboss': P(-2.6, -2, 4, 2, DUNKEL); P(-4, -4, 7, 2, '#4c5058'); feuer(8, 0, 0.6); M(-8, 1, 0, 'schaufel'); M(3.6, 1, 2); break;
    case 'schafe': for (let i = 0; i < 9; i++) P(-14 + i * 3.4, -6, 0.9, 3.4, HOLZ); P(-14, -5, 28, 0.8, HELL); for (const [x, y] of [[-9, -1], [-3, 0.6], [3, -1], [8, 0.8]]) { P(x, y - 2.8, 4, 2.4, '#ece8dc'); P(x + 3.6, y - 2.6, 1.4, 1.4, '#4a423c'); P(x + 0.6, y - 0.6, 0.7, 0.8, '#4a423c'); P(x + 2.6, y - 0.6, 0.7, 0.8, '#4a423c'); } M(-13, 2, 1, L.nacht > 0.3 ? 'fackel' : null); M(13, 2, 3, L.nacht > 0.3 ? 'fackel' : null); break;
    case 'kuh': kuh(-5, 0); M(-11, 1, 0); M(8, 1, 3); M(11, 0, 4, null, 2); break;
    case 'gaukler': { schatten(-7, 0, 9); for (let i = 0; i < 10; i++) P(-7 - i * 0.8, -10 + i, 1.6 + i * 1.6, 1.1, Math.floor(i / 2) % 2 ? '#c8503c' : '#e8d8b0'); P(-8, -4, 2, 4, '#3a2a20'); P(4, -5.4, 4, 5.4, '#5c4230'); P(4.4, -7.4, 3.2, 2.4, '#6e5038'); M(11, 1, 3, null, 2); for (let i = 0; i < 3; i++) { const a = t / 420 + i * 2.1; P(11.6 + Math.cos(a) * 2, -7 - Math.abs(Math.sin(a)) * 3, 0.9, 0.9, ['#e8c25a', '#c8503c', '#7aa0c8'][i]); } break; }
    case 'faesser': fass(-9, 0); fass(-4, 0.6); fass(-6.6, -3.8); P(3, -3, 5, 3, HOLZ); for (let i = 0; i < 4; i++) P(3.3 + i * 1.2, -3.8, 1, 1, '#f0c83c'); M(-13, 1, 1); M(11, 1, 2); break;
    case 'fass': fass(-2, 0); M(-8, 1, 0); M(5, 1, 1); break;
    case 'tafel': P(-10, -3, 20, 1, HELL); P(-10, -2, 20, 0.8, '#d8ccb0'); for (const x of [-9, 0, 8]) P(x, -1.4, 1, 1.6, DUNKEL); for (let i = 0; i < 5; i++) M(-9 + i * 4.3, -2.4, i); P(-15, -12, 0.8, 12, DUNKEL); P(-14.2, -12, 4, 3, '#a8483a'); P(13, -12, 0.8, 12, DUNKEL); P(13.8, -12, 4, 3, '#4a6a8a'); break;
    case 'fest': { P(-0.4, -14, 0.9, 14, HELL); P(-2.6, -14, 5.4, 1, '#5f7a3c'); for (let i = 0; i < 6; i++) { const a = t / 2600 + i * 1.047, x = Math.cos(a) * 8, y = Math.sin(a) * 2.6; c.strokeStyle = ['#d8604c', '#e8c25a', '#6a90b8'][i % 3]; c.lineWidth = Math.max(1, m * 0.4); c.beginPath(); c.moveTo(X, Y - 13 * m); c.lineTo(X + (x + 0.8) * m, Y + (y - 3) * m); c.stroke(); } for (let i = 0; i < 6; i++) { const a = t / 2600 + i * 1.047; M(Math.cos(a) * 8, Math.sin(a) * 2.6 + 0.6, i, null, 2); } feuer(13.5, 1, 0.8); break; }
    case 'fahnen': P(-5, -11, 0.8, 11, DUNKEL); P(-4.2, -11, 4.4, 3, '#a8483a'); P(5, -11, 0.8, 11, DUNKEL); P(0.8, -11, 4.2, 3, '#4a6a8a'); M(-2.4, 1, 0); M(1.6, 1, 1); break;
    case 'umgeweht': P(-11, -2, 16, 1.8, '#5a4028'); P(4, -5, 2, 5, '#5a4028'); for (let i = 0; i < 5; i++) P(-12 + i * 1.5, -3.6 + (i % 2) * 2, 2.6, 2, winter ? '#c8d4de' : '#3f6a34'); M(9, 1, 2, 'schaufel'); M(-3, 2, 0, 'schaufel'); break;
    case 'ueberfallen': karren(-10, 0, true); P(-6, -6, 0.6, 3, '#3a3230'); P(-3, -5.6, 0.6, 2.6, '#3a3230'); for (let i = 0; i < 4; i++) { const p = (t / 2400 + i / 4) % 1; c.fillStyle = `rgba(62,56,52,${0.5 * (1 - p)})`; c.beginPath(); c.arc(X + (9 + p * 5) * m, Y - (1 + p * 18) * m, (1.2 + p * 3) * m, 0, 7); c.fill(); } P(6, -1.6, 6, 1.6, '#2c2622'); M(1, 2, 5); break;
    case 'krank': feuer(-6, 0, 0.5); for (let i = 0; i < 3; i++) { const p = (t / 3000 + i / 3) % 1; c.fillStyle = `rgba(196,200,170,${0.45 * (1 - p)})`; c.beginPath(); c.arc(X + (-6 + p * 4) * m, Y - (2 + p * 13) * m, (1 + p * 2.6) * m, 0, 7); c.fill(); } P(6, -10, 0.8, 10, DUNKEL); P(6.8, -10, 4, 3, '#d8b840'); M(0, 1, 5); break;
    case 'trauer': P(-7, -10, 0.8, 10, DUNKEL); P(-6.2, -10, 4, 3, '#26201e'); for (let i = 0; i < 4; i++) M(-2 + i * 3.6, 1, 5, L.nacht > 0.3 && i % 2 ? 'fackel' : null, 0); break;
  }
}
