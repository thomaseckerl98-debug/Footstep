// Geländeausschnitte ohne Browser: node tools/gelaendebild.mjs <jz> <datei.ppm> "x,y" "x,y" … [--u 0.5] [--b 300]  (je Punkt ein Feld nebeneinander, 4 je Zeile)
import fs from 'fs';
import { zeichneAusschnitt } from '../game/welt_gelaende.js';
const a = process.argv.slice(2), nimm = (n, d) => { const i = a.indexOf(n); return i < 0 ? d : +a.splice(i, 2)[1]; }, u = nimm('--u', 0.8), b = nimm('--b', 300), [jz, datei, ...P] = a, sp = Math.min(4, P.length), ze = Math.ceil(P.length / sp), W = sp * (b + 4), H = ze * (b + 4), out = Buffer.alloc(W * H * 3);
P.forEach((p, n) => { const [x, y] = p.split(',').map(Number), r = zeichneAusschnitt(x - b * u / 2, y - b * u / 2, b, b, u, [], jz), q = r.data || r, ox = (n % sp) * (b + 4), oy = Math.floor(n / sp) * (b + 4); for (let j = 0; j < b; j++) for (let i = 0; i < b; i++) for (let c = 0; c < 3; c++) out[((oy + j) * W + ox + i) * 3 + c] = q[(j * b + i) * 4 + c]; });
fs.writeFileSync(datei, Buffer.concat([Buffer.from(`P6 ${W} ${H} 255\n`), out]));
