// Straßen der Weltkarte: Verlauf über das Gelände (A* auf 20er-Raster), für Karte (Worker) und Server-Vorrechnung (Node) gleich.
import { kosten, punkt, hash2 } from './welt_gelaende.js?v=11';
import { WELT } from './welt_daten.js?v=8';

const OX = Math.floor(WELT.x0 / 20) * 20; // linker Kartenrand auf dem Raster
const S = 20; // Rastergröße für Straßen
let cost = null, wcost = null, GW = 0, GH = 0;
function kostenRaster(w, h) {
  if (cost) return; GW = Math.ceil((w - OX) / S); GH = Math.ceil(h / S); cost = new Float32Array(GW * GH);
  for (let y = 0; y < GH; y++) for (let x = 0; x < GW; x++) cost[y * GW + x] = kosten(x * S + S / 2 + OX, y * S + S / 2);
}
// Für Fähren: Wasser ist billig, Land teuer (nur um an den Anleger zu kommen)
function wasserRaster() {
  if (wcost) return; wcost = new Float32Array(GW * GH);
  for (let y = 0; y < GH; y++) for (let x = 0; x < GW; x++) { const p = punkt(x * S + S / 2 + OX, y * S + S / 2); wcost[y * GW + x] = p.wasser === 1 || p.wasser === 3 ? 1 : p.wasser === 2 ? 1.3 : 25; }
}
// A*: Geländekosten hoch e (Pfade folgen dem Gelände stärker), vorhandene Straßen sind billig (reuse),
// das Feld direkt daneben halb so billig – so münden neue Wege in die Straße statt daneben herzulaufen
function astar(ax, ay, bx, by, bonus, cost = globalThis.__kosten, e = 1, reuse = 0.5) {
  const s = Math.floor(ay / S) * GW + Math.floor((ax - OX) / S), g = Math.floor(by / S) * GW + Math.floor((bx - OX) / S);
  const best = new Float64Array(GW * GH).fill(Infinity), from = new Int32Array(GW * GH).fill(-1), heap = [];
  const gx = g % GW, gy = (g / GW) | 0, hfn = (i) => Math.hypot((i % GW) - gx, ((i / GW) | 0) - gy) * reuse * 0.9;
  const push = (f, i, gg = 0) => { heap.push([f, i, gg]); let k = heap.length - 1; while (k > 0) { const p = (k - 1) >> 1; if (heap[p][0] <= heap[k][0]) break; [heap[p], heap[k]] = [heap[k], heap[p]]; k = p; } };
  const pop = () => { const top = heap[0], last = heap.pop(); if (heap.length) { heap[0] = last; let k = 0; for (;;) { const l = 2 * k + 1, r = l + 1; let m = k; if (l < heap.length && heap[l][0] < heap[m][0]) m = l; if (r < heap.length && heap[r][0] < heap[m][0]) m = r; if (m === k) break; [heap[m], heap[k]] = [heap[k], heap[m]]; k = m; } } return top; };
  best[s] = 0; push(hfn(s), s); let n = 0;
  while (heap.length && n++ < 400000) {
    const [, i, gg] = pop(); if (i === g) break; if (gg > best[i]) continue;
    const x = i % GW, y = (i / GW) | 0;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
      if (!dx && !dy) continue; const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= GW || ny >= GH) continue;
      const j = ny * GW + nx, c = cost[j]; if (!isFinite(c) && j !== g) continue;
      const cc = isFinite(c) ? (e === 1 ? c : Math.pow(c, e)) : 3, f = bonus[j] === 2 ? reuse : bonus[j] === 1 ? (1 + reuse) / 2 : 1;
      const nb = best[i] + (dx && dy ? 1.414 : 1) * cc * f;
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
function ziehen(p, c, look = 5) {
  const pre = [0]; for (let k = 1; k < p.length; k++) { const a = p[k - 1], b = p[k]; pre.push(pre[k - 1] + zk(b, c) * ((a % GW !== b % GW && ((a / GW) | 0) !== ((b / GW) | 0)) ? 1.414 : 1)); }
  const out = [p[0]]; let k = 0;
  while (k < p.length - 1) {
    let best = k + 1;
    for (let m = Math.min(p.length - 1, k + look); m > k + 1; m--) if (linie(p[k], p[m], c) <= (pre[m] - pre[k]) * 1.0 + 0.2) { best = m; break; }
    out.push(p[best]); k = best;
  }
  return out;
}
function vn(x, y, s) { const xi = Math.floor(x), yi = Math.floor(y), fx = x - xi, fy = y - yi, u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
  const h = (a, b) => hash2(a * 7 + s * 131, b * 13 + s * 71); return (h(xi, yi) * (1 - u) + h(xi + 1, yi) * u) * (1 - v) + (h(xi, yi + 1) * (1 - u) + h(xi + 1, yi + 1) * u) * v; }
// Schleifen kappen: Kommt ein Weg später wieder in die Nähe einer Stelle, an der er schon war (höchstens 2 Felder),
// geht man dort direkt weiter – niemand läuft eine Runde, um ein paar Schritte weiter wieder anzukommen
function entschleifen(p) {
  const out = []; let i = 0;
  while (i < p.length) {
    out.push(p[i]); const xi = p[i] % GW, yi = (p[i] / GW) | 0; let sprung = -1;
    for (let j = p.length - 1; j > i + 5; j--) { const xj = p[j] % GW, yj = (p[j] / GW) | 0; if (Math.max(Math.abs(xj - xi), Math.abs(yj - yi)) <= 2) { sprung = j; break; } }
    if (sprung < 0) { i++; continue; }
    // gerade Zellen bis zur Stelle, an der es weitergeht
    const xj = p[sprung] % GW, yj = (p[sprung] / GW) | 0, n = Math.max(Math.abs(xj - xi), Math.abs(yj - yi));
    for (let t = 1; t < n; t++) out.push(Math.round(yi + (yj - yi) * t / n) * GW + Math.round(xi + (xj - xi) * t / n));
    i = sprung;
  }
  return out;
}
// Orte, durch die ein Weg führt (Haltestellen): dort kann man zu- und aussteigen. t = Anteil der Weglänge (0…1)
const NAEHE = { grossstadt: 80, stadt: 65, burg: 55, kloster: 45, dorf: 45, sonder: 30 };
export function halte(pts, orte, a, b) {
  const cum = [0]; for (let k = 1; k < pts.length; k++) cum.push(cum[k - 1] + Math.hypot(pts[k][0] - pts[k - 1][0], pts[k][1] - pts[k - 1][1]));
  const L = cum[cum.length - 1] || 1, out = [];
  for (const o of orte) {
    if (o.id === a || o.id === b) continue; const r = NAEHE[o.art] ?? 40;
    let best = null;
    for (let k = 0; k < pts.length - 1; k++) {
      const [ax, ay] = pts[k], [bx, by] = pts[k + 1], dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy || 1, u = Math.max(0, Math.min(1, ((o.x - ax) * dx + (o.y - ay) * dy) / l2));
      const d = Math.hypot(ax + dx * u - o.x, ay + dy * u - o.y); if (!best || d < best.d) best = { d, t: (cum[k] + Math.sqrt(l2) * u) / L };
    }
    if (best && best.d <= r && best.t > 0.02 && best.t < 0.98) out.push({ ort: o.id, t: Math.round(best.t * 1000) / 1000 });
  }
  return out.sort((x, y) => x.t - y.t);
}
// Charakter je Wegart: Pflaster und Reichsstraßen gestreckt und ruhig, Landwege leicht bewegt,
// Pfade und Trampelspuren schmiegen sich ans Gelände (Hänge, Wald, Moor stärker gemieden) und schlängeln sich mehr
const ART = {
  stein: { e: 0.9, look: 10, glatt: 3, amp: 2.5, reuse: 0.6 },
  haupt: { e: 1.0, look: 9, glatt: 3, amp: 3.5, reuse: 0.6 },
  land: { e: 1.05, look: 6, glatt: 2, amp: 6, reuse: 0.5 },
  pfad: { e: 1.15, look: 4, glatt: 2, amp: 10, reuse: 0.45 },
  trampel: { e: 1.25, look: 3, glatt: 1, amp: 13, reuse: 0.45 },
  faehre: { e: 1, look: 5, glatt: 2, amp: 0, reuse: 1 },
};
const zelle = (x, y) => Math.max(0, Math.min(GH - 1, Math.floor(y / S))) * GW + Math.max(0, Math.min(GW - 1, Math.floor((x - OX) / S)));
const pl = (pts) => { let L = 0; for (let i = 1; i < pts.length; i++) L += Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]); return L; };
// Ergebnis je Weg: pts (ganzer Weg, so wie man ihn geht – auf gemeinsamen Stücken genau auf der älteren Straße),
// teile (nur das, was dieser Weg neu zeichnet: Zubringer und eigene Abschnitte, bis an die Einmündung), umweg (Weglänge / Luftlinie)
export function strassenNetz(orte, paare, w, h) {
  kostenRaster(w, h); globalThis.__kosten = cost;
  const bonus = new Uint8Array(GW * GH), besitzer = new Int32Array(GW * GH).fill(-1), res = [];
  for (const [a, b, typ0] of paare) {
    const A = orte[a], B = orte[b]; if (!A || !B) continue;
    const typ = typ0 || 'land', P = ART[typ] || ART.land, wasser = typ === 'faehre';
    if (wasser) wasserRaster();
    // Eine vorhandene Straße nimmt man nur, wenn sie nicht deutlich länger ist als der eigene Weg (höchstens +25 % und ein kurzes Stück)
    const zlen = (q) => { let L = 0; for (let k = 1; k < q.length; k++) L += Math.hypot((q[k] % GW) - (q[k - 1] % GW), ((q[k] / GW) | 0) - ((q[k - 1] / GW) | 0)); return L; };
    let p;
    if (wasser) p = astar(A.x, A.y, B.x, B.y, new Uint8Array(GW * GH), wcost);
    else { const eigen = astar(A.x, A.y, B.x, B.y, new Uint8Array(GW * GH), cost, P.e, 1), mit = astar(A.x, A.y, B.x, B.y, bonus, cost, P.e, P.reuse); p = mit && eigen && zlen(mit) <= zlen(eigen) * 1.25 + 4 ? mit : eigen || mit; }
    if (!p) continue;
    if (!wasser) p = entschleifen(p);
    // Jeder Weg, den der Server kennt, bekommt eine Linie – auch über Gebirge; wie lang er wirklich ist, geht als umweg an den Server
    const cc = wasser ? wcost : cost;
    // Linie durch Rasterzellen: gerade ziehen, glätten, leicht unregelmäßig (ortsfestes Rauschen, an den Enden ausgeblendet)
    const glatt = (cells, p0, p1) => {
      const q = ziehen(cells, cc, P.look).map((i) => [(i % GW) * S + S / 2 + OX, ((i / GW) | 0) * S + S / 2]);
      if (p0) q[0] = p0; if (p1) q[q.length - 1] = p1; if (q.length === 1 && p1) q.push(p1);
      let sm = q; for (let it = 0; it < P.glatt; it++) { const o = [sm[0]]; for (let k = 0; k < sm.length - 1; k++) { const [x0, y0] = sm[k], [x1, y1] = sm[k + 1]; o.push([x0 * 0.75 + x1 * 0.25, y0 * 0.75 + y1 * 0.25], [x0 * 0.25 + x1 * 0.75, y0 * 0.25 + y1 * 0.75]); } o.push(sm[sm.length - 1]); sm = o; }
      if (P.amp) { const L = sm.length; let acc = 0; const lang = [0]; for (let k = 1; k < L; k++) { acc += Math.hypot(sm[k][0] - sm[k - 1][0], sm[k][1] - sm[k - 1][1]); lang.push(acc); }
        sm = sm.map(([x, y], k) => { if (k === 0 || k === L - 1) return [x, y]; const t = Math.min(1, lang[k] / 40, (acc - lang[k]) / 40), Am = P.amp * t; return [x + (vn(x / 55, y / 55, 3) - 0.5) * 2 * Am + (vn(x / 17, y / 17, 7) - 0.5) * Am * 0.5, y + (vn(x / 55, y / 55, 5) - 0.5) * 2 * Am + (vn(x / 17, y / 17, 11) - 0.5) * Am * 0.5]; }); }
      return sm;
    };
    // Auf vorhandener Straße? (Wasserwege nie)
    const auf = p.map((i) => !wasser && bonus[i] === 2 && besitzer[i] >= 0);
    auf[0] = false; auf[p.length - 1] = false;
    // Abschnitte: eigene (zeichnen) und gemeinsame (auf der älteren Linie gehen)
    const abschnitte = []; for (let k = 0; k < p.length;) { let m = k; while (m + 1 < p.length && auf[m + 1] === auf[k]) m++; abschnitte.push({ von: k, bis: m, auf: auf[k] }); k = m + 1; }
    // Punkt auf einer älteren Straße, der einer Zelle am nächsten liegt
    const naechster = (cellIdx) => { const r = res[besitzer[cellIdx]], cx = (cellIdx % GW) * S + S / 2 + OX, cy = ((cellIdx / GW) | 0) * S + S / 2; let bk = 0, bd = Infinity; r.pts.forEach(([x, y], k) => { const d = (x - cx) ** 2 + (y - cy) ** 2; if (d < bd) { bd = d; bk = k; } }); return { r, k: bk }; };
    const pts = [], teile = [], add = (q) => { for (const pt of q) { const l = pts[pts.length - 1]; if (!l || Math.hypot(l[0] - pt[0], l[1] - pt[1]) > 0.5) pts.push(pt); } };
    for (let s2 = 0; s2 < abschnitte.length; s2++) {
      const t = abschnitte[s2];
      if (t.auf) {
        // gemeinsames Stück: Zelle für Zelle der Linie der älteren Straße folgen (Besitzer kann wechseln)
        let k = t.von;
        while (k <= t.bis) {
          let m = k; while (m + 1 <= t.bis && besitzer[p[m + 1]] === besitzer[p[k]]) m++;
          const x = naechster(p[k]), y = naechster(p[m]);
          add(x.k <= y.k ? x.r.pts.slice(x.k, y.k + 1) : x.r.pts.slice(y.k, x.k + 1).reverse());
          k = m + 1;
        }
      } else {
        // eigenes Stück: von Ort oder Einmündung bis Ort oder Einmündung, genau an die ältere Linie angeschlossen
        const vor = s2 > 0 ? abschnitte[s2 - 1] : null, nach = s2 < abschnitte.length - 1 ? abschnitte[s2 + 1] : null;
        const c0 = vor ? p[vor.bis] : null, c1 = nach ? p[nach.von] : null;
        const p0 = vor ? (() => { const x = naechster(c0); return x.r.pts[x.k]; })() : [A.x, A.y];
        const p1 = nach ? (() => { const x = naechster(c1); return x.r.pts[x.k]; })() : [B.x, B.y];
        const zellen = [...(c0 != null ? [c0] : []), ...p.slice(t.von, t.bis + 1), ...(c1 != null ? [c1] : [])];
        const q = glatt(zellen, p0, p1); add(q); teile.push(q);
      }
    }
    // Zellen dieses Wegs gehören ihm, wo noch keine Straße liegt; das Feld daneben zieht spätere Wege an
    const idx = res.length;
    if (!wasser) for (let k = 0; k < pts.length; k++) {
      const [x, y] = pts[k], i = zelle(x, y);
      if (bonus[i] !== 2) { bonus[i] = 2; besitzer[i] = idx; }
      const cx = i % GW, cy = (i / GW) | 0;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { const nx = cx + dx, ny = cy + dy; if (nx >= 0 && ny >= 0 && nx < GW && ny < GH && !bonus[ny * GW + nx]) bonus[ny * GW + nx] = 1; }
      // Zwischenzellen bei langen Stücken
      if (k > 0) { const [px, py] = pts[k - 1], n = Math.ceil(Math.hypot(x - px, y - py) / (S / 2)); for (let u = 1; u < n; u++) { const j = zelle(px + (x - px) * u / n, py + (y - py) * u / n); if (bonus[j] !== 2) { bonus[j] = 2; besitzer[j] = idx; } } }
    }
    const bruecken = [];
    for (const q of teile) for (let k = 1; k < q.length; k++) { const mx = (q[k][0] + q[k - 1][0]) / 2, my = (q[k][1] + q[k - 1][1]) / 2; if (!wasser && punkt(mx, my).wasser === 2) bruecken.push([mx, my, Math.atan2(q[k][1] - q[k - 1][1], q[k][0] - q[k - 1][0])]); }
    const luft = Math.hypot(A.x - B.x, A.y - B.y) || 1;
    res.push({ a: A.id, b: B.id, pts, bruecken, typ, teile, umweg: Math.round(pl(pts) / luft * 1000) / 1000, halte: wasser ? [] : halte(pts, orte, A.id, B.id) });
  }
  return res;
}
// Reihenfolge, in der die Wege gezogen werden: erst Pflaster und Reichsstraßen, dann Landwege, Pfade, Trampelspuren
// (je Stufe die kurzen zuerst) – spätere Wege münden in die früheren ein. Eingang: Orte und die Wege vom Server.
export function wegPaare(orte, wege) {
  const D = (i, j) => Math.hypot(orte[i].x - orte[j].x, orte[i].y - orte[j].y), idx = new Map(orte.map((o, i) => [o.id, i]));
  const rang = { stein: 0, haupt: 1, land: 2, pfad: 3, trampel: 4, faehre: 5 }, kanten = new Map();
  for (const w of wege || []) { const i = idx.get(w.a), j = idx.get(w.b); if (i == null || j == null) continue; kanten.set(Math.min(i, j) + ',' + Math.max(i, j), w.typ === 'kandidat' ? 'trampel' : w.typ); }
  return [...kanten.entries()].map(([k, typ]) => { const [i, j] = k.split(',').map(Number); return [i, j, typ]; })
    .sort((x, y) => rang[x[2]] - rang[y[2]] || D(x[0], x[1]) - D(y[0], y[1]) || (orte[x[0]].id + orte[x[1]].id < orte[y[0]].id + orte[y[1]].id ? -1 : 1));
}
