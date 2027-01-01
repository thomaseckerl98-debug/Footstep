// Bootsfahrten auf den Flüssen: Anleger, Flussnetz und Wege zwischen zwei Orten am Wasser.
// Reine Funktionen (Browser und Node) – der Server bekommt die Ergebnisse aus tools/flusswege.mjs,
// die Karte rechnet dieselben Linien, damit Figur und Reisezeit zusammenpassen.
import { FLUSSLINIEN, STROM, punkt } from './welt_gelaende.js?v=11';

export const BOOT = { ab: 0.38, auf: 0.85, einsteigen: 120, zufuss: 1.5 };
// Wie weit ein Ort vom Ufer weg sein darf, um einen Anleger zu haben
const REICHWEITE = { grossstadt: 170, stadt: 140, burg: 110, kloster: 100, dorf: 100, sonder: 70 };

// Breite Ströme bleiben das ganze Jahr offen; Bäche liegen im Winter unter Eis
const OFFEN = new Set(FLUSSLINIEN.filter((f) => f.b >= STROM).map((f) => f.id));
// Flusslinien mit Länge je Punkt (Laufrichtung: Quelle → Mündung) und Einmündungen der Nebenflüsse
let NETZ = null;
function netz() {
  if (NETZ) return NETZ;
  const fl = FLUSSLINIEN.map((f) => { const s = [0]; for (let i = 1; i < f.line.length; i++) s.push(s[i - 1] + Math.hypot(f.line[i][0] - f.line[i - 1][0], f.line[i][1] - f.line[i - 1][1])); return { id: f.id, name: f.name, line: f.line, s, L: s[s.length - 1], muendung: null }; });
  // Nebenfluss endet genau auf einem Punkt eines anderen Flusses
  for (const f of fl) {
    const [ex, ey] = f.line[f.line.length - 1];
    for (const g of fl) { if (g === f) continue; const i = g.line.findIndex(([x, y]) => x === ex && y === ey); if (i >= 0) { f.muendung = { in: g.id, s: g.s[i] }; break; } }
  }
  NETZ = { fl, byId: new Map(fl.map((f) => [f.id, f])) };
  return NETZ;
}
// Nächster Uferpunkt eines Flusses
function amFluss(f, x, y) {
  let best = null;
  for (let i = 0; i < f.line.length - 1; i++) {
    const [ax, ay] = f.line[i], [bx, by] = f.line[i + 1], dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy || 1, u = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / l2));
    const q = [ax + dx * u, ay + dy * u], d = Math.hypot(q[0] - x, q[1] - y);
    if (!best || d < best.d) best = { fluss: f.id, i, u, q, d, s: f.s[i] + Math.sqrt(l2) * u };
  }
  return best;
}
// Anleger: je Ort der nächste Uferpunkt jedes Flusses in Reichweite
export function anleger(orte) {
  const { fl } = netz(), out = [];
  for (const o of orte) {
    const r = REICHWEITE[o.art] ?? 90;
    for (const f of fl) { const a = amFluss(f, o.x, o.y); if (a && a.d <= r) out.push({ ort: o.id, x: o.x, y: o.y, ...a }); }
  }
  return out;
}
// Punkte eines Flusses zwischen zwei Längen (in Fahrtrichtung)
function stueck(f, s0, s1) {
  const pt = (s) => { let i = 0; while (i < f.s.length - 2 && f.s[i + 1] < s) i++; const t = (s - f.s[i]) / ((f.s[i + 1] - f.s[i]) || 1); return [f.line[i][0] + (f.line[i + 1][0] - f.line[i][0]) * t, f.line[i][1] + (f.line[i + 1][1] - f.line[i][1]) * t]; };
  const out = [pt(s0)];
  if (s1 >= s0) { for (let i = 0; i < f.line.length; i++) if (f.s[i] > s0 && f.s[i] < s1) out.push(f.line[i]); }
  else { for (let i = f.line.length - 1; i >= 0; i--) if (f.s[i] < s0 && f.s[i] > s1) out.push(f.line[i]); }
  out.push(pt(s1)); return out;
}
// Fahrt auf dem Wasser zwischen zwei Uferpunkten: über Einmündungen hinweg.
// Ergebnis: Punkte, Länge flussab und flussauf, oder null, wenn die Flüsse nicht verbunden sind
function fahrt(a, b) {
  const { byId } = netz();
  // Kette vom Fluss bis zum Hauptfluss: [{fluss, s (Einstieg in diesen Fluss)}]
  const kette = (p) => { const k = [{ fluss: p.fluss, s: p.s }]; let f = byId.get(p.fluss); while (f.muendung && k.length < 6) { k.push({ fluss: f.muendung.in, s: f.muendung.s, von: f.id }); f = byId.get(f.muendung.in); } return k; };
  const ka = kette(a), kb = kette(b);
  // gemeinsamer Fluss mit dem kürzesten Weg
  let ia = -1, ib = -1;
  for (let i = 0; i < ka.length && ia < 0; i++) { const j = kb.findIndex((e) => e.fluss === ka[i].fluss); if (j >= 0) { ia = i; ib = j; } }
  if (ia < 0) return null;
  const pts = [], add = (q) => { for (const p of q) { const l = pts[pts.length - 1]; if (!l || Math.hypot(l[0] - p[0], l[1] - p[1]) > 0.5) pts.push(p); } };
  let ab = 0, auf = 0;
  // A flussab bis zum gemeinsamen Fluss (Nebenflüsse fließen immer in Richtung Mündung)
  for (let i = 0; i < ia; i++) { const f = byId.get(ka[i].fluss), s0 = ka[i].s; add(stueck(f, s0, f.L)); ab += f.L - s0; }
  // auf dem gemeinsamen Fluss
  { const f = byId.get(ka[ia].fluss), s0 = ka[ia].s, s1 = kb[ib].s; add(stueck(f, s0, s1)); if (s1 >= s0) ab += s1 - s0; else auf += s0 - s1; }
  // flussauf in B's Nebenflüsse hinein
  for (let j = ib - 1; j >= 0; j--) { const f = byId.get(kb[j].fluss), s1 = kb[j].s; add(stueck(f, f.L, s1)); auf += f.L - s1; }
  return { pts, ab, auf, L: ab + auf, offen: [...ka.slice(0, ia + 1), ...kb.slice(0, ib + 1)].every((e) => OFFEN.has(e.fluss)) };
}
// Alle Bootsverbindungen zwischen Orten mit Anleger (je Paar die günstigste)
export function flusswege(orte) {
  const an = anleger(orte), best = new Map();
  for (const a of an) for (const b of an) {
    if (a.ort >= b.ort) continue;
    const f = fahrt(a, b); if (!f || f.L < 80) continue;
    const kab = a.d * BOOT.zufuss + b.d * BOOT.zufuss + BOOT.einsteigen + f.ab * BOOT.ab + f.auf * BOOT.auf;
    const kba = a.d * BOOT.zufuss + b.d * BOOT.zufuss + BOOT.einsteigen + f.auf * BOOT.ab + f.ab * BOOT.auf;
    const k = a.ort + '|' + b.ort, alt = best.get(k);
    if (!alt || kab + kba < alt.kab + alt.kba) best.set(k, { a: a.ort, b: b.ort, kab, kba, L: f.L, offen: f.offen, an_a: a, an_b: b });
  }
  return [...best.values()];
}
// Linie für die Karte: zu Fuß zum Anleger, im Boot auf dem Fluss, zu Fuß zum Ort.
// boot[i] gilt für das Stück von pts[i] nach pts[i+1]
export function flussLinie(w) {
  const f = fahrt(w.an_a, w.an_b); if (!f) return null;
  const pts = [[w.an_a.x, w.an_a.y], ...f.pts, [w.an_b.x, w.an_b.y]], boot = pts.slice(1).map((_, i) => i > 0 && i < pts.length - 2);
  return { pts, boot };
}
// Für die Karte: Verbindung zwischen zwei Orten neu aufbauen (die Anleger liegen fest)
export function flussVerbindung(orte, a, b) {
  const an = anleger(orte.filter((o) => o.id === a || o.id === b));
  let best = null;
  for (const x of an) for (const y of an) {
    if (x.ort !== a || y.ort !== b) continue;
    const f = fahrt(x, y); if (!f) continue;
    if (!best || f.L + x.d + y.d < best.k) best = { k: f.L + x.d + y.d, an_a: x, an_b: y };
  }
  return best && flussLinie(best);
}

// Wer schon im Boot sitzt: von einer Stelle auf dem Fluss zu allen Orten mit Anleger am selben Flussnetz (ohne neues Einsteigen)
export function bootVonHier(x, y, orte, winter = false) {
  const { fl } = netz(); let h = null;
  for (const f of fl) if (!winter || OFFEN.has(f.id)) { const a = amFluss(f, x, y); if (a && a.d <= 16 && (!h || a.d < h.d)) h = a; }
  if (!h) return [];
  const out = [];
  for (const b of anleger(orte)) { const f = fahrt(h, b); if (!f || (winter && !f.offen)) continue; const pts = [[x, y], ...f.pts, [b.x, b.y]]; out.push({ zu: b.ort, c: f.ab * BOOT.ab + f.auf * BOOT.auf + b.d * BOOT.zufuss, pts, boot: pts.slice(1).map((_, i) => i < pts.length - 2) }); }
  return out;
}

// Nächste Flussstelle, von der aus ein Boot bis ans Meer kommt: Uferpunkt und Lauf bis zur letzten Mündung
let ZUR_SEE = null;
export function flussZurSee(x, y, winter = false) {
  const { fl, byId } = netz();
  if (!ZUR_SEE) { ZUR_SEE = new Map(); for (const f of fl) { let g = f, n = 0; while (g.muendung && n++ < 6) g = byId.get(g.muendung.in); const e = g.line[g.line.length - 1]; ZUR_SEE.set(f.id, punkt(e[0], e[1]).coast < 75); } }
  let best = null; for (const f of fl) if (ZUR_SEE.get(f.id) && (!winter || OFFEN.has(f.id))) { const a = amFluss(f, x, y); if (a && (!best || a.d < best.d)) best = a; }
  if (!best) return null;
  const pts = []; let f = byId.get(best.fluss), s0 = best.s, L = 0;
  for (let n = 0; n < 7; n++) { const ende = f.muendung ? f.L : f.L; pts.push(...stueck(f, s0, ende)); L += ende - s0; if (!f.muendung) break; s0 = f.muendung.s; f = byId.get(f.muendung.in); }
  return { d: best.d, L, name: byId.get(best.fluss).name, pts };
}
