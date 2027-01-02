// Prüft die Weltkarte ohne Browser auf Zeichen- und Lagefehler: node tools/weltpruefung.mjs   (Ausgang 1, wenn etwas gefunden wurde)
import fs from 'fs';
import { FLUSSLINIEN, punkt } from '../game/welt_gelaende.js';
import { LAND_IDS, setLand, STREAMS, depthScale, W, H } from '../game/world.js';
import { baecheUnten } from '../game/unten_wege.js';
import { seeReise } from '../game/seewege.js';
const R = new URL('.', import.meta.url).pathname, L = (f) => JSON.parse(fs.readFileSync(R + f, 'utf8')), orte = [...L('orte_bestand.json').orte, ...L('orte_inseln.json').orte], mist = [];
for (const f of FLUSSLINIEN) {
  const [x, y] = f.line[f.line.length - 1], p = punkt(x, y), neben = FLUSSLINIEN.some((g) => g !== f && g.line.some((q) => q[0] === x && q[1] === y));
  if (!neben && p.wasser !== 1 && p.wasser !== 3) mist.push(`Fluss ${f.name} endet an Land (${Math.round(x)}, ${Math.round(y)})`);
  let luecke = 0; f.line.forEach(([a, b], i) => { if (i > 2 && !punkt(a, b).wasser) luecke++; }); if (luecke > 1) mist.push(`Fluss ${f.name}: ${luecke} trockene Stellen im Lauf`);
  const knick = []; for (let i = 2; i < f.line.length - 2; i++) { const a = f.line[i - 2], b = f.line[i], c = f.line[i + 2], u = Math.atan2(b[1] - a[1], b[0] - a[0]), v = Math.atan2(c[1] - b[1], c[0] - b[0]), d = Math.abs(Math.atan2(Math.sin(v - u), Math.cos(v - u))); if (d > 1.5) knick.push(b.map(Math.round).join()); } if (knick.length) mist.push(`Fluss ${f.name}: scharfer Knick bei ${knick[0]}`);
}
for (const o of orte) { const p = punkt(o.x, o.y); if (p.wasser && p.wasser !== 4) mist.push(`${o.id} liegt im Wasser (${['', 'Meer', 'Fluss', 'See', 'Tümpel'][p.wasser]})`); }
for (const o of orte) for (const q of orte) if (o.id < q.id && Math.hypot(o.x - q.x, o.y - q.y) < 45) mist.push(`${o.id} und ${q.id} stehen zu eng`);
for (const winter of [false, true]) for (const o of orte.filter((o) => o.x > 0 && o.art !== 'sonder')) { const r = seeReise(o.x, o.y, -1010, 1610, { winter }); if (!r) { mist.push(`${o.id}: keine Seereise (${winter ? 'Winter' : 'sonst'})`); continue; }
  let trocken = 0; for (let i = 0; i < r.pts.length - 1; i++) if (r.boot[i]) { const a = r.pts[i], b = r.pts[i + 1], n = Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]) / 6); for (let k = 1; k < n; k++) if (!punkt(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n).wasser) trocken++; } if (trocken > 4) mist.push(`${o.id}: Boot fährt ${trocken * 6} Schritte über Land (${winter ? 'Winter' : 'sonst'}, ${r.A.name || 'Küste'})`); }
// Dörfer: Jeder Bach läuft unter dem alten Bildrand weiter, fließt neben den Häusern der Vorstadt vorbei und macht keine Sprünge
{
  const z = fs.readFileSync(R + '../game/scene.js', 'utf8').split('\n'), a = z.findIndex((l) => l.startsWith('const VH')), b = z.findIndex((l) => l.startsWith('const VORSTADT'));
  const plaetze = new Function('H', 'W', 'UNTEN_H', 'depthScale', z.slice(a, b + 1).join('\n') + ';return VORSTADT')(H, W, 380, depthScale);
  for (const id of LAND_IDS) {
    setLand(id); const unten = baecheUnten(STREAMS, H, 380, plaetze);
    for (const s of STREAMS) for (const p of [s.pts[0], s.pts[s.pts.length - 1]]) if (p[1] >= H - 6 && !unten.some((u) => Math.abs(u.pts[0][0] - p[0]) < 4)) mist.push(`Dorf ${id}: Bach endet am alten Bildrand`);
    for (const u of unten) {
      if (u.pts.some((p, i) => i && Math.abs(p[0] - u.pts[i - 1][0]) > 6)) mist.push(`Dorf ${id}: Bach springt zur Seite`);
      for (const p of plaetze) { const q = u.pts.find((v) => v[1] >= p.y); if (q && q[0] > p.x - 18 && q[0] < p.x + 58) mist.push(`Dorf ${id}: Bach läuft unter Platz ${p.id}`); }
    }
  }
}
console.log(mist.length ? mist.join('\n') : 'Weltkarte und Dorfbäche: keine Fehler gefunden'); process.exit(mist.length ? 1 : 0);
