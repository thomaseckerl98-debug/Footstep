// Seereisen: zu Fuß zur nächsten Stelle, an der ein Boot ans Meer kommt (Küste oder Fluss), dann den Fluss hinunter und über See.
// Auf dem Meer gibt es keine Straßen: Der Kurs umfährt Land und schwingt je nach Wind. Reine Funktionen (Browser, Worker, Node);
// der Server bekommt die Kosten aus tools/orte_inseln.mjs, die Karte rechnet dieselben Linien.
import { WELT, SONNENINSELN, INSELN } from './welt_daten.js?v=8';
import { punkt } from './welt_gelaende.js?v=11';
import { BOOT, flussZurSee } from './fluesse.js?v=10';

export const SEE = { kosten: 0.5, einsteigen: 120, zufuss: 1.5 };
const S = 20, OX = Math.floor(WELT.x0 / S) * S;

// Wind: alle sechs Stunden ein anderer, für alle gleich (dieselbe Formel steht am Server: welt_wind). richtung = wohin er weht, in Grad
export function windBei(ms) {
  const k = Math.floor(ms / 21600000), a = (k * 7919 + 104729) % 1000, b = (k * 6101 + 7013) % 1000;
  return { richtung: (20 + (a * 220) / 1000 + (b < 180 ? 150 : 0)) % 360, staerke: 1 + Math.floor((b * 7) / 1000) };
}
const inPoly = (x, y, pts) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; };
// Auf welcher Landmasse liegt ein Punkt? 'fest', eine Insel oder 'see' (schon auf dem Wasser)
export function landmasse(x, y) {
  for (const q of SONNENINSELN) { const mx = q.pts.reduce((s, p) => s + p[0], 0) / q.pts.length, my = q.pts.reduce((s, p) => s + p[1], 0) / q.pts.length; if (inPoly(mx + (x - mx) / 1.18, my + (y - my) / 1.18, q.pts)) return punkt(x, y).wasser === 1 ? 'see' : q.id; }
  for (let i = 0; i < INSELN.length; i++) { const q = INSELN[i]; if (Math.hypot(x - q.x, y - q.y) < q.r + 45) return punkt(x, y).wasser === 1 ? 'see' : 'insel' + i; }
  return x < 200 && punkt(x, y).wasser === 1 || punkt(x, y).coast < -30 ? 'see' : 'fest';
}
let GITTER = null;
function gitter() {
  if (GITTER) return GITTER;
  const w = Math.ceil((WELT.w - OX) / S), h = Math.ceil(WELT.h / S), k = new Float32Array(w * h).fill(Infinity);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const p = punkt(x * S + S / 2 + OX, y * S + S / 2); if (p.wasser === 1 && p.coast < -8) k[y * w + x] = p.coast > -38 ? 2.6 : p.coast > -70 ? 1.3 : 1; }
  // Nur das offene Meer zählt: abgeschnittene Buchten am Kartenrand führen nirgendwohin
  const offen = new Uint8Array(w * h), st = [Math.floor(2900 / S) * w + Math.floor((-100 - OX) / S)]; offen[st[0]] = 1;
  while (st.length) { const i = st.pop(), x = i % w, y = (i / w) | 0; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + dx, Y = y + dy, j = Y * w + X; if (X >= 0 && Y >= 0 && X < w && Y < h && !offen[j] && k[j] !== Infinity) { offen[j] = 1; st.push(j); } } }
  for (let i = 0; i < w * h; i++) if (!offen[i]) k[i] = Infinity;
  return (GITTER = { w, h, k });
}
// Nächste schiffbare Stelle am Meer
function ufer(x, y, max = 2600) {
  const { w, h, k } = gitter(), cx = Math.floor((x - OX) / S), cy = Math.floor(y / S); let best = null;
  for (let r = 0; r * S <= max; r++) {
    if (best && (r - 1) * S > best.d) break;
    for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i += Math.abs(j) === r ? 1 : 2 * r || 1) {
      const X = cx + i, Y = cy + j; if (X < 0 || Y < 0 || X >= w || Y >= h || k[Y * w + X] === Infinity) continue;
      const q = [X * S + S / 2 + OX, Y * S + S / 2], d = Math.hypot(q[0] - x, q[1] - y); if (!best || d < best.d) best = { q, d };
    }
  }
  return best;
}
// Wo geht man an Bord? Nächste Küste oder nächster Fluss mit Verbindung zum Meer (im Winter nur die breiten Ströme, die Bäche liegen unter Eis)
export function einstieg(x, y, winter = false) {
  const wo = landmasse(x, y); if (wo === 'see') return { art: 'see', q: [x, y], land: 0, fluss: 0, pts: [[x, y]] };
  const k = ufer(x, y); if (!k) return null;
  if (wo === 'fest') {
    const f = flussZurSee(x, y, winter);
    if (f && f.d < k.d) { const m = f.pts[f.pts.length - 1], u = ufer(m[0], m[1], 400); if (u) return { art: 'fluss', name: f.name, land: f.d, fluss: f.L, q: u.q, pts: [...f.pts, u.q] }; }
  }
  return { art: 'kueste', land: k.d, fluss: 0, q: k.q, pts: [k.q] };
}
function astar(a, b) {
  const { w, h, k } = gitter(), zi = (p) => Math.max(0, Math.min(h - 1, Math.floor(p[1] / S))) * w + Math.max(0, Math.min(w - 1, Math.floor((p[0] - OX) / S)));
  const s = zi(a), g = zi(b), best = new Float64Array(w * h).fill(Infinity), von = new Int32Array(w * h).fill(-1), heap = [], gx = g % w, gy = (g / w) | 0;
  const push = (f, i) => { heap.push([f, i]); let c = heap.length - 1; while (c) { const q = (c - 1) >> 1; if (heap[q][0] <= heap[c][0]) break; [heap[q], heap[c]] = [heap[c], heap[q]]; c = q; } };
  const pop = () => { const t = heap[0], l = heap.pop(); if (heap.length) { heap[0] = l; let c = 0; for (;;) { const i = 2 * c + 1, j = i + 1; let m = c; if (i < heap.length && heap[i][0] < heap[m][0]) m = i; if (j < heap.length && heap[j][0] < heap[m][0]) m = j; if (m === c) break; [heap[m], heap[c]] = [heap[c], heap[m]]; c = m; } } return t; };
  const H = (i) => Math.hypot((i % w) - gx, ((i / w) | 0) - gy); best[s] = 0; push(H(s), s);
  while (heap.length) {
    const [f, i] = pop(); if (i === g) break; if (f > best[i] + H(i) + 1e-6) continue; const x = i % w, y = (i / w) | 0;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { if (!dx && !dy) continue; const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue; const j = ny * w + nx, c = k[j]; if (c === Infinity && j !== g) continue; const n = best[i] + (dx && dy ? 1.414 : 1) * (c === Infinity ? 1 : c); if (n < best[j]) { best[j] = n; von[j] = i; push(n + H(j), j); } }
  }
  if (best[g] === Infinity) return null;
  const p = []; for (let i = g; i >= 0; i = von[i]) p.push([(i % w) * S + S / 2 + OX, ((i / w) | 0) * S + S / 2]); p.reverse(); p[0] = a; p[p.length - 1] = b; return p;
}
const frei = (a, b, rand = -18) => { const d = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.ceil(d / 14); for (let i = 1; i < n; i++) { const p = punkt(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n); if (p.wasser !== 1 || p.coast > rand) return false; } return true; };
// Kurs über See: Land umfahren, dann in Bögen. Gegenwind: kreuzen; Seitenwind: weiter Bogen; Rückenwind: fast gerade
export function kurs(a, b, wind = { richtung: 60, staerke: 3 }) {
  let p = astar(a, b); if (!p) return null;
  const ecken = [p[0]]; let i = 0; while (i < p.length - 1) { let j = p.length - 1; while (j > i + 1 && !frei(p[i], p[j])) j = j - i > 24 ? Math.max(i + 1, j - 8) : j - 1; ecken.push(p[j]); i = j; }
  const wr = (wind.richtung * Math.PI) / 180, W = [Math.sin(wr), -Math.cos(wr)], out = [ecken[0]];
  for (let e = 0; e < ecken.length - 1; e++) {
    const A = ecken[e], B = ecken[e + 1], dx = B[0] - A[0], dy = B[1] - A[1], L = Math.hypot(dx, dy) || 1, nx = -dy / L, ny = dx / L, gegen = -(dx * W[0] + dy * W[1]) / L, seite = Math.sign(nx * W[0] + ny * W[1]) || 1;
    const n = Math.max(2, Math.round(L / 18)), halb = gegen > 0.35 ? Math.max(2, Math.round(L / 330)) : gegen < -0.6 ? 2 : 1, amp0 = L * (gegen > 0.35 ? 0.3 / halb : gegen < -0.6 ? 0.035 : 0.11) * (0.7 + wind.staerke * 0.08);
    let best = null;
    for (const f of [1, -1, 0.55, -0.55, 0.25, -0.25, 0]) { const q = []; for (let t = 1; t <= n; t++) { const u = t / n, o = Math.sin(u * Math.PI * halb) * amp0 * f * seite; q.push([A[0] + dx * u + nx * o, A[1] + dy * u + ny * o]); } q[q.length - 1] = B; if (!f || q.every((r, m) => { if (r[1] < 40 || r[1] > WELT.h - 40 || r[0] < WELT.x0 + 30 || r[0] > WELT.w - 30) return false; const c = punkt(r[0], r[1]); return m < 2 || m > n - 4 || (c.wasser === 1 && c.coast < -14); })) { best = q; break; } }
    out.push(...best);
  }
  for (let r = 0; r < 3; r++) for (let m = 1; m < out.length - 1; m++) out[m] = [(out[m - 1][0] + out[m][0] * 2 + out[m + 1][0]) / 4, (out[m - 1][1] + out[m][1] * 2 + out[m + 1][1]) / 4]; // Ecken runden
  return out;
}
const len = (p) => { let L = 0; for (let i = 1; i < p.length; i++) L += Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1]); return L; };
// Ganze Reise zwischen zwei Punkten; boot[i] gilt für das Stück i→i+1. Die Kosten hängen nicht vom Wind ab (gleich wie am Server)
export function seeReise(x0, y0, x1, y1, { winter = false, wind, nurKosten = false } = {}) {
  const A = einstieg(x0, y0, winter), B = einstieg(x1, y1, winter); if (!A || !B) return null;
  const grob = astar(A.q, B.q); if (!grob) return null;
  const c = (e, ab) => e.land * SEE.zufuss + e.fluss * (ab ? BOOT.ab : BOOT.auf), k = c(A, true) + c(B, false) + SEE.einsteigen + len(grob) * SEE.kosten;
  if (nurKosten) return { k, kueste: A.fluss === 0 && B.fluss === 0, landA: A.land, landB: B.land };
  const see = kurs(A.q, B.q, wind) || grob, pts = [], boot = [], dazu = (q, b) => { for (const p of q) { const l = pts[pts.length - 1]; if (l && Math.hypot(l[0] - p[0], l[1] - p[1]) < 0.5) continue; if (l) boot.push(b); pts.push(p); } };
  dazu([[x0, y0]], false); dazu([A.pts[0]], false); dazu(A.pts, true); dazu(see, true); dazu(B.pts.slice().reverse(), true); dazu([[x1, y1]], false);
  return { pts, boot, k, A, B };
}
