// Seereisen im Winter mit offenen Strömen und ganzjährige Flusswege (Migration 210).
// Aufruf: node tools/seewege_winter.mjs > tools/seewege_winter.json   (Orte: tools/orte_bestand.json und tools/orte_inseln.json)
import fs from 'fs';
import { seeReise, landmasse } from '../game/seewege.js';
import { flusswege } from '../game/fluesse.js';
const R = new URL('.', import.meta.url).pathname, B = JSON.parse(fs.readFileSync(R + 'orte_bestand.json', 'utf8')), I = JSON.parse(fs.readFileSync(R + 'orte_inseln.json', 'utf8'));
const alle = [...B.orte, ...I.orte.map((o) => ({ id: o.id, x: o.x, y: o.y, art: o.art }))], kueste = new Set(I.kueste), d = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
const land = new Map(alle.map((o) => [o.id, o.x < 0 || o.id === 'moewenwarft' ? landmasse(o.x, o.y) : 'fest'])), see = [];
for (let i = 0; i < alle.length; i++) for (let j = i + 1; j < alle.length; j++) {
  const A = alle[i], C = alle[j], la = land.get(A.id), lc = land.get(C.id); if (la === lc && !(la === 'fest' && kueste.has(A.id) && kueste.has(C.id) && d(A, C) > 250)) continue;
  const h = seeReise(A.x, A.y, C.x, C.y, { winter: true, nurKosten: true }), z = seeReise(C.x, C.y, A.x, A.y, { winter: true, nurKosten: true }); if (!h || !z) { console.error('keine Fahrt', A.id, C.id); continue; }
  see.push(A.id < C.id ? [A.id, C.id, Math.round(h.k), Math.round(z.k)] : [C.id, A.id, Math.round(z.k), Math.round(h.k)]);
}
const offen = flusswege(alle).filter((w) => w.offen).map((w) => [w.a, w.b]);
console.error(see.length, 'Seereisen im Winter,', offen.length, 'ganzjährige Flusswege'); process.stdout.write(JSON.stringify({ see, offen }));
