// Rechnet einmal vor, was der Server nicht selbst wissen kann (Gelände liegt nur im Spiel):
//  • Bootswege auf den Flüssen zwischen Orten mit Anleger (welt_flusswege)
//  • Querfeldein-Strecken bis 1800, die über Meer oder einen See führen (welt_querfeld)
// Aufruf: node tools/flusswege.mjs orte.json > ausgabe.json   (orte: [{id,x,y,art}])
import fs from 'fs';
import { punkt } from '../game/welt_gelaende.js?v=3';
import { flusswege, anleger } from '../game/fluesse.js';
const { orte } = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const r1 = (v) => Math.round(v * 10) / 10;
const fl = flusswege(orte).map((w) => ({ a: w.a, b: w.b, kab: r1(w.kab), kba: r1(w.kba), laenge: r1(w.L) }));
const sperren = [];
for (let i = 0; i < orte.length; i++) for (let j = i + 1; j < orte.length; j++) {
  const A = orte[i], B = orte[j], d = Math.hypot(A.x - B.x, A.y - B.y); if (d > 1800) continue;
  const n = Math.ceil(d / 8); let meer = 0, see = 0;
  for (let k = 1; k < n; k++) { const p = punkt(A.x + (B.x - A.x) * k / n, A.y + (B.y - A.y) * k / n); if (p.wasser === 1) meer++; else if (p.wasser === 3) see++; }
  // ein, zwei Punkte am Ufer zählen nicht (Ortsränder an der Küste)
  if (meer > 2) sperren.push({ a: A.id < B.id ? A.id : B.id, b: A.id < B.id ? B.id : A.id, gewaesser: 'meer' });
  else if (see > 2) sperren.push({ a: A.id < B.id ? A.id : B.id, b: A.id < B.id ? B.id : A.id, gewaesser: 'see' });
}
const an = anleger(orte).map((a) => ({ ort: a.ort, fluss: a.fluss, d: Math.round(a.d) }));
process.stdout.write(JSON.stringify({ anleger: an, flusswege: fl, sperren }));
