// Probe zu Migration 211: gemeldeter Weg (streckePunkte aus game/weltkarte.js) gegen den gezeichneten. node tools/proben/strecke.mjs [x0 y0 x1 y1 [stelle]]
import fs from 'fs';
import { seeReise, windBei } from '../../game/seewege.js';
import { punkt } from '../../game/welt_gelaende.js';
const q = fs.readFileSync(new URL('../../game/weltkarte.js', import.meta.url), 'utf8'), i = q.indexOf('export function streckePunkte'), j = q.indexOf('\n}\n', i), f = new Function('punkt', q.slice(i, j + 2).replace('export ', '') + '; return streckePunkte;')(punkt);
const [x0, y0, x1, y1, ab] = process.argv.slice(2).map(Number), s = seeReise(x0 || 2445, y0 || 905, x1 || -767, y1 || 1510, { winter: true, wind: windBei(ab || Date.now()) }), r = s.pts; r.boot = s.boot; r.cum = [0]; for (let k = 1; k < r.length; k++) r.cum.push(r.cum[k - 1] + Math.hypot(r[k][0] - r[k - 1][0], r[k][1] - r[k - 1][1]));
const p = f(r), L = r.cum[r.length - 1], an = (pts, t) => { let k = 0; while (k < pts.length - 2 && pts[k + 1][2] < t) k++; const a = pts[k], b = pts[k + 1], u = (t - a[2]) / ((b[2] - a[2]) || 1); return [a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u, a[3]]; }, voll = r.map((v, k) => [v[0], v[1], r.cum[k] / L, 0]);
let max = 0; for (let t = 0; t <= 1; t += 0.002) { const a = an(p, t), b = an(voll, t); max = Math.max(max, Math.hypot(a[0] - b[0], a[1] - b[1])); }
console.error('Punkte', r.length, '→', p.length, 'größte Abweichung', max.toFixed(1), 'Bytes', JSON.stringify(p).length, 'Stellen', [.1, .3, .5, .7, .9].map((t) => t + ':' + an(p, t).map(Math.round)).join(' | ')); process.stdout.write(JSON.stringify(p));
