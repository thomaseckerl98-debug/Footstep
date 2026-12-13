// Rechnet Geländebilder und Straßen der Weltkarte im Hintergrund, damit das Spiel flüssig bleibt.
import { zeichneAusschnitt, felder, kosten, punkt, hash2 } from './welt_gelaende.js?v=3';

const S = 20; // Rastergröße für Straßen
let cost = null, wcost = null, GW = 0, GH = 0;
function kostenRaster(w, h) {
  if (cost) return; GW = Math.ceil(w / S); GH = Math.ceil(h / S); cost = new Float32Array(GW * GH);
  for (let y = 0; y < GH; y++) for (let x = 0; x < GW; x++) cost[y * GW + x] = kosten(x * S + S / 2, y * S + S / 2);
}
// Für Fähren: Wasser ist billig, Land teuer (nur um an den Anleger zu kommen)
function wasserRaster() {
  if (wcost) return; wcost = new Float32Array(GW * GH);
  for (let y = 0; y < GH; y++) for (let x = 0; x < GW; x++) { const p = punkt(x * S + S / 2, y * S + S / 2); wcost[y * GW + x] = p.wasser === 1 || p.wasser === 3 ? 1 : p.wasser === 2 ? 1.3 : 25; }
}
function astar(ax, ay, bx, by, bonus, cost = globalThis.__kosten) {
  const s = Math.floor(ay / S) * GW + Math.floor(ax / S), g = Math.floor(by / S) * GW + Math.floor(bx / S);
  const best = new Float32Array(GW * GH).fill(Infinity), from = new Int32Array(GW * GH).fill(-1), heap = [];
  const gx = g % GW, gy = (g / GW) | 0, hfn = (i) => Math.hypot((i % GW) - gx, ((i / GW) | 0) - gy) * 0.5;
  const push = (f, i, gg = 0) => { heap.push([f, i, gg]); let k = heap.length - 1; while (k > 0) { const p = (k - 1) >> 1; if (heap[p][0] <= heap[k][0]) break; [heap[p], heap[k]] = [heap[k], heap[p]]; k = p; } };
  const pop = () => { const top = heap[0], last = heap.pop(); if (heap.length) { heap[0] = last; let k = 0; for (;;) { const l = 2 * k + 1, r = l + 1; let m = k; if (l < heap.length && heap[l][0] < heap[m][0]) m = l; if (r < heap.length && heap[r][0] < heap[m][0]) m = r; if (m === k) break; [heap[m], heap[k]] = [heap[k], heap[m]]; k = m; } } return top; };
  best[s] = 0; push(hfn(s), s); let n = 0;
  while (heap.length && n++ < 300000) {
    const [, i, gg] = pop(); if (i === g) break; if (gg > best[i]) continue;
    const x = i % GW, y = (i / GW) | 0;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
      if (!dx && !dy) continue; const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= GW || ny >= GH) continue;
      const j = ny * GW + nx, c = cost[j]; if (!isFinite(c) && j !== g) continue;
      const nb = best[i] + (dx && dy ? 1.414 : 1) * (isFinite(c) ? c : 3) * (bonus[j] ? 0.5 : 1);
      if (nb < best[j]) { best[j] = nb; from[j] = i; push(nb + hfn(j), j, nb); }
    }
  }
  if (from[g] < 0) return null;
  const out = []; for (let i = g; i >= 0; i = from[i]) { out.push(i); if (i === s) break; }
  return out.reverse();
}
// Gerade ziehen: Zickzack aus dem Raster entfernen, wo die gerade Linie nicht teurer ist als der gefundene Weg
function zk(i, c) { const v = c[i]; return isFinite(v) ? v : 1e6; }
function linie(i, j, c) {
  const x0 = i % GW, y0 = (i / GW) | 0, x1 = j % GW, y1 = (j / GW) | 0, n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)), L = Math.hypot(x1 - x0, y1 - y0);
  let s = 0; for (let t = 1; t <= n; t++) s += zk(Math.round(y0 + (y1 - y0) * t / n) * GW + Math.round(x0 + (x1 - x0) * t / n), c);
  return n ? s * L / n : 0;
}
function ziehen(p, c) {
  const pre = [0]; for (let k = 1; k < p.length; k++) { const a = p[k - 1], b = p[k]; pre.push(pre[k - 1] + zk(b, c) * ((a % GW !== b % GW && ((a / GW) | 0) !== ((b / GW) | 0)) ? 1.414 : 1)); }
  const out = [p[0]]; let k = 0;
  while (k < p.length - 1) {
    let best = k + 1;
    for (let m = Math.min(p.length - 1, k + 5); m > k + 1; m--) if (linie(p[k], p[m], c) <= (pre[m] - pre[k]) * 1.0 + 0.2) { best = m; break; }
    out.push(p[best]); k = best;
  }
  return out;
}
function vn(x, y, s) { const xi = Math.floor(x), yi = Math.floor(y), fx = x - xi, fy = y - yi, u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
  const h = (a, b) => hash2(a * 7 + s * 131, b * 13 + s * 71); return (h(xi, yi) * (1 - u) + h(xi + 1, yi) * u) * (1 - v) + (h(xi, yi + 1) * (1 - u) + h(xi + 1, yi + 1) * u) * v; }
function wege(orte, paare, w, h) {
  kostenRaster(w, h); globalThis.__kosten = cost;
  const bonus = new Uint8Array(GW * GH), res = [];
  for (const [a, b, typ] of paare) {
    const A = orte[a], B = orte[b]; if (!A || !B) continue;
    if (typ === 'faehre') wasserRaster();
    const p = typ === 'faehre' ? astar(A.x, A.y, B.x, B.y, new Uint8Array(GW * GH), wcost) : astar(A.x, A.y, B.x, B.y, bonus); if (!p) continue;
    // Umwege meiden: Ist der Weg mehr als dreimal so lang wie die Luftlinie, gibt es keine Straße
    if (typ !== 'haupt' && typ !== 'stein' && typ !== 'faehre' && p.length * S > Math.hypot(A.x - B.x, A.y - B.y) * 3 + 200) continue;
    // Anbindung an vorhandene Straßen: Läuft ein Weg größtenteils auf einer schon gezeichneten Straße,
    // werden nur die Zubringer bis zur Einmündung gezeichnet (die Strecke selbst bleibt für Routen vollständig)
    let teile = null;
    if (!['faehre', 'haupt', 'stein'].includes(typ)) {
      const isB = p.map((i) => bonus[i] === 1), n = isB.length;
      let i1 = -1, i2 = -1; for (let k = 2; k < n - 2; k++) if (isB[k]) { if (i1 < 0) i1 = k; i2 = k; }
      if (i1 > 0) { let on = 0; for (let k = i1; k <= i2; k++) if (isB[k]) on++; if (on / (i2 - i1 + 1) >= 0.6) teile = [[0, i1, true, false], [i2, n - 1, false, true]].filter(([x, y]) => y - x >= 1); }
    }
    if (typ !== 'faehre') for (const i of p) bonus[i] = 1;
    const cc = typ === 'faehre' ? wcost : cost;
    const glatt = (cells, start, ende) => {
      const q = ziehen(cells, cc).map((i) => [(i % GW) * S + S / 2, ((i / GW) | 0) * S + S / 2]);
      if (start) q[0] = [A.x, A.y]; if (ende) q[q.length - 1] = [B.x, B.y];
      let sm = q; for (let it = 0; it < 2; it++) { const o = [sm[0]]; for (let k = 0; k < sm.length - 1; k++) { const [x0, y0] = sm[k], [x1, y1] = sm[k + 1]; o.push([x0 * 0.75 + x1 * 0.25, y0 * 0.75 + y1 * 0.25], [x0 * 0.25 + x1 * 0.75, y0 * 0.25 + y1 * 0.75]); } o.push(sm[sm.length - 1]); sm = o; }
      // Leicht unregelmäßig wie ein echter Weg: Versatz aus einem ortsfesten Rauschfeld (gleicher Ort → gleicher Versatz),
      // nur an Ortsenden ausgeblendet, damit Zubringer genau auf die Straße treffen
      if (typ !== 'faehre') { const L = sm.length; let acc = 0; const lang = [0]; for (let k = 1; k < L; k++) { acc += Math.hypot(sm[k][0] - sm[k - 1][0], sm[k][1] - sm[k - 1][1]); lang.push(acc); }
        sm = sm.map(([x, y], k) => { const t = Math.min(1, start ? lang[k] / 40 : 1, ende ? (acc - lang[k]) / 40 : 1), Am = 9 * t; return [x + (vn(x / 55, y / 55, 3) - 0.5) * 2 * Am + (vn(x / 17, y / 17, 7) - 0.5) * Am * 0.5, y + (vn(x / 55, y / 55, 5) - 0.5) * 2 * Am + (vn(x / 17, y / 17, 11) - 0.5) * Am * 0.5]; }); }
      return sm;
    };
    const pts = glatt(p, true, true);
    const zeichnen = teile ? teile.map(([x, y, st, en]) => glatt(p.slice(x, y + 1), st, en)) : null;
    const bruecken = [];
    for (let k = 1; k < pts.length; k++) { const mx = (pts[k][0] + pts[k - 1][0]) / 2, my = (pts[k][1] + pts[k - 1][1]) / 2; if (typ !== 'faehre' && punkt(mx, my).wasser === 2) bruecken.push([mx, my, Math.atan2(pts[k][1] - pts[k - 1][1], pts[k][0] - pts[k - 1][0])]); }
    res.push({ a: A.id, b: B.id, pts, bruecken: zeichnen ? [] : bruecken, typ: typ || 'land', teile: zeichnen });
  }
  return res;
}
self.onmessage = (e) => {
  const m = e.data;
  try {
    if (m.typ === 'raster') { felder(); const buf = zeichneAusschnitt(m.x0, m.y0, m.w, m.h, m.u, m.orte, m.jz || 'sommer'); postMessage({ id: m.id, buf }, [buf.buffer]); }
    else if (m.typ === 'wege') postMessage({ id: m.id, wege: wege(m.orte, m.paare, m.w, m.h) });
  } catch (err) { postMessage({ id: m.id, fehler: String(err && err.message || err) }); }
};
