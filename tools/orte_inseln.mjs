// Orte der Sonneninseln (Migration 199): setzt sie auf passendes Gelände und rechnet Wege, Seereisen, Sperren und Gegenden vor.
// Aufruf: node tools/orte_inseln.mjs bestand.json > tools/orte_inseln.json   (bestand: {orte:[{id,x,y,art}], plaetze:[[x,y]], wege:"a b typ|…"})
import fs from 'fs';
import * as G from '../game/welt_gelaende.js';
import * as D from '../game/welt_daten.js';
import { strassenNetz, wegPaare } from '../game/strassen.js';
import { seeReise, landmasse } from '../game/seewege.js';
const B = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
// id, Name, Art, Reich, x, y, Gelände, Spezial, Häuser, Mauer, Türme, Einwohner, Wohlstand, Wesen, Text, Daseinsgrund
const L = [
  // ── Kapitänsrat ──
  ['sonnhafen', 'Sonnhafen', 'grossstadt', 'kapitaensrat', -1010, 1610, 'land', ['hafen', 'markt', 'werft', 'suesswein'], 42, 1, 4, 1180, 63, 'stolz', 'Weiße Häuser steigen in Stufen vom Hafen den Hang hinauf, jede Tür in einer anderen Farbe. Mittags ist die Stadt leer, abends tanzt sie.', 'Der größte Hafen im Westen. Hier tagt der Kapitänsrat, immer im Schatten.'],
  ['nebelterrassen', 'Nebelterrassen', 'dorf', 'kapitaensrat', -1000, 1275, 'land', ['suedfruechte', 'korn'], 11, 0, 0, 84, 55, 'fleissig', 'Jeden Morgen hängt der Passat eine Wolke an den Hang, und die Leute fangen das Wasser mit Tüchern auf. Dann scheint wieder die Sonne.', 'Obst und Gemüse, das ganze Jahr.'],
  ['mandelgrund', 'Mandelgrund', 'dorf', 'kapitaensrat', -890, 1865, 'land', ['suedfruechte', 'weide'], 10, 0, 0, 76, 54, 'bedaechtig', 'Wenn die Mandeln blühen, ist das ganze Tal rosa und weiß. Dann arbeitet hier eine Woche lang keiner, und keiner entschuldigt sich.', 'Mandeln, Ziegenkäse und Öl.'],
  ['zitronenbucht', 'Zitronenbucht', 'dorf', 'kapitaensrat', -625, 1950, 'land', ['suedfruechte', 'fischerei'], 10, 0, 1, 72, 56, 'traege', 'Man riecht das Dorf, bevor man es sieht. Die Bäume tragen Blüten und Früchte zugleich, als könnten sie sich nicht entscheiden.', 'Zitronen für jedes Schiff, das lange unterwegs ist.'],
  ['aschreben', 'Aschreben', 'dorf', 'kapitaensrat', -470, 1120, 'land', ['suesswein', 'wein'], 9, 0, 0, 64, 57, 'fleissig', 'Jede Rebe steht allein in einer Mulde aus schwarzer Asche, mit einer kleinen Mauer gegen den Wind. Von oben sieht es aus, als hätte der Boden Sommersprossen.', 'Der süße Wein, den die Höfe am Festland „Sonne im Fass“ nennen.'],
  ['purpurstrand', 'Purpurstrand', 'dorf', 'kapitaensrat', -235, 1500, 'land', ['purpur', 'fischerei'], 9, 0, 0, 62, 55, 'stolz', 'Vor den Häusern stehen Bottiche, und wer hier arbeitet, hat rote Hände, sein Leben lang. Sie sind stolz darauf.', 'Roter Farbstoff aus Flechten und Schildläusen, so teuer wie Silber.'],
  ['lorbeerhain', 'Lorbeerhain', 'dorf', 'kapitaensrat', -1215, 2155, 'land', ['holz', 'kraeuter'], 8, 0, 0, 52, 52, 'bedaechtig', 'Ein Dorf unter Bäumen, die schon alt waren, als noch kein Schiff kam. Von einem Hang zum anderen verständigen sie sich mit Pfiffen.', 'Das einzige gute Bauholz der Inseln.'],
  // ── Freibeuter ──
  ['klippennest', 'Klippennest', 'burg', 'freibeuter', -1040, 2540, 'land', ['burg', 'hafen'], 12, 2, 3, 260, 54, 'zerstritten', 'Eine Festung, zusammengesetzt aus drei gestrandeten Schiffen und sehr viel Felsen. Über dem Tor hängt ein Steuerrad, das sich bei Sturm dreht.', 'Unterschlupf von Käpten Jorna Dreifinger.'],
  ['hakenbucht', 'Hakenbucht', 'dorf', 'freibeuter', -900, 2450, 'land', ['werft', 'fischerei'], 10, 1, 0, 88, 49, 'fleissig', 'Die Bucht hat die Form eines Angelhakens, und wer hineinsegelt, ohne eingeladen zu sein, merkt schnell, warum.', 'Hier werden schnelle Schiffe gebaut und langsame ausgeschlachtet.'],
  ['rumpfheim', 'Rumpfheim', 'dorf', 'freibeuter', -500, 2540, 'land', ['holz', 'fischerei'], 9, 0, 1, 66, 47, 'zerstritten', 'Alle Häuser sind umgedrehte Schiffsrümpfe. Wenn es regnet, klopft es hohl, und die Kinder schlafen davon besser.', 'Ausguck nach Osten, zur Küste von Salzwacht.'],
  ['schlupfloch', 'Schlupfloch', 'dorf', 'freibeuter', -1375, 1535, 'land', ['markt', 'fischerei'], 9, 1, 0, 70, 51, 'traege', 'Auf der Rückseite des Feuerhaupts, wo der Kapitänsrat nicht gern nachsieht. Hier fragt niemand, woher die Ware kommt.', 'Der Markt, auf dem man seine gestohlenen Sachen zurückkaufen kann.'],
  ['teerfass', 'Teerfass', 'dorf', 'freibeuter', -300, 985, 'land', ['kohle', 'fischerei'], 8, 0, 1, 54, 46, 'fleissig', 'Schwarzer Strand, schwarze Hütten, schwarze Kessel. Nur die Wäsche ist bunt, denn die stammt aus vielen Häfen.', 'Teer und Takelage für alle, die schnell weg müssen.'],
  // ── Freie Inseln ──
  ['salzauge', 'Salzauge', 'dorf', 'frei', -1290, 950, 'kuestnah', ['salzgarten', 'salz'], 7, 0, 0, 44, 50, 'bedaechtig', 'Ein Dorf am Rand eines Kraters, in dem das Meer steht und glitzert. Die Salzbauern gehen barfuß und reden leise, weil das Echo alles weitersagt.', 'Salz, so fein wie Mehl.'],
  ['duenenruh', 'Dünenruh', 'dorf', 'frei', -335, 1745, 'land', ['fischerei', 'weide'], 7, 0, 0, 42, 51, 'traege', 'Vier Straßen aus Sand, und jeden Morgen liegen sie woanders. Die Leute hier haben es aufgegeben, sich darüber zu ärgern.', 'Fisch, Ruhe und der beste Schlaf der Welt.'],
  // ── Besondere Orte ──
  ['heisse_quellen', 'Heiße Quellen', 'sonder', 'kapitaensrat', -790, 2125, 'land', ['quelle'], 1, 0, 0, 3, 45, null, 'Drei Becken im Lavagestein, jedes ein wenig wärmer als das davor. Jemand hat Zitronenscheiben ins mittlere gelegt.', 'Hier wäscht man sich die Reise ab und manchmal auch den Kummer.'],
  ['goldstrand', 'Goldstrand', 'sonder', 'frei', -215, 1610, 'kueste', ['strand'], 0, 0, 0, 0, 45, null, 'Ein Strand, so lang, dass man das Ende nur ahnt. Das Wasser ist warm und hell, und die Palmen stehen genau dort, wo man Schatten braucht.', 'Zum Nichtstun. Mehr braucht es nicht.'],
  ['bunter_markt', 'Bunter Markt', 'sonder', 'kapitaensrat', -1165, 1660, 'land', ['inselmarkt', 'markt'], 2, 0, 0, 9, 45, null, 'Purpurtuch flattert zwischen den Pfosten, Zitronen rollen über den Tisch, und die Händlerin kostet ihren Süßwein lieber einmal zu oft.', 'Auf den Inseln fehlt Holz. Wer welches bringt, macht hier gute Geschäfte.'],
  ['lavaroehre', 'Die Lavaröhre', 'sonder', 'kapitaensrat', -560, 1195, 'land', ['lavahoehle'], 0, 0, 0, 0, 45, null, 'Ein Tunnel, den die Lava gegraben hat, rund wie ein Fass und tausend Schritte lang. Am Ende liegt ein stiller Teich, so klar, dass man ihn für ein Loch hält.', 'Man geht leise hinein und noch leiser wieder heraus.'],
  ['kraterrand', 'Kraterrand am Feuerhaupt', 'sonder', 'kapitaensrat', -1040, 1480, 'berg', ['krater'], 0, 0, 0, 0, 45, null, 'Oben liegt Schnee, unten blühen die Mandeln, und dazwischen dampft der Berg aus kleinen Ritzen. Über den Wolken ist es still.', 'Von hier sieht man alle Inseln auf einmal.'],
  ['schwarzer_strand', 'Schwarzer Strand', 'sonder', 'frei', -420, 2570, 'kueste', ['schwarzstrand'], 0, 0, 0, 0, 45, null, 'Der Sand ist schwarz und funkelt, als hätte jemand die Nacht gemahlen. Wenn die Welle zurückläuft, klingen die Steine wie ein Beutel Münzen.', 'Was hier antreibt, gehört dem, der es findet.'],
  ['alter_lorbeer', 'Der älteste Lorbeer', 'sonder', 'kapitaensrat', -1315, 2085, 'land', ['baum'], 0, 0, 0, 0, 45, null, 'Ein Baum mit elf Stämmen aus einer Wurzel. In seinem Schatten ist es kühl, selbst wenn draußen die Steine heiß sind.', 'Hier werden auf Lorbeerau alle Hochzeiten gefeiert.'],
  ['gallionsfigur', 'Die hölzerne Dame', 'sonder', 'freibeuter', -1130, 2440, 'land', ['wrack'], 0, 0, 0, 0, 45, null, 'Ein Bug ragt aus den Felsen, und daran eine Galionsfigur, der jemand jedes Jahr die Lippen nachmalt.', 'Die Freibeuter grüßen sie, bevor sie auslaufen.'],
];
G.felder();
const ok = (p, g) => !p.wasser && (g === 'kueste' ? p.coast > 14 && p.coast < 60 : g === 'berg' ? p.h > 0.36 && p.h < 0.62 : g === 'kuestnah' ? p.coast > 26 && p.h < 0.34 : p.h < 0.4 && p.coast > 34);
const placed = B.orte.map((o) => [o.x, o.y]), out = [];
for (const o of L) {
  let best = null;
  for (let r = 0; r <= 260 && !best; r += 9) for (let a = 0; a < 6.28 && !best; a += r ? 9 / r : 7) {
    const x = Math.round(o[4] + Math.cos(a) * r), y = Math.round(o[5] + Math.sin(a) * r);
    if (placed.some(([px, py]) => Math.hypot(px - x, py - y) < 88)) continue; if (ok(G.punkt(x, y), o[6])) best = [x, y, r];
  }
  if (!best) { console.error('KEIN PLATZ', o[0]); continue; }
  placed.push([best[0], best[1]]); if (best[2] > 45) console.error('verschoben', o[0], best.join());
  out.push({ id: o[0], name: o[1], art: o[2], reich: o[3], x: best[0], y: best[1], landschaft: o[2] === 'sonder' ? null : 'insel', stil: 'insel', spezial: o[7], haeuser: o[8], mauer: o[9], tuerme: o[10], einwohner: o[11], wohlstand: o[12], wesen: o[13], text: o[14], existenz: o[15] });
}
const alle = [...B.orte, ...out], neu = new Set(out.map((o) => o.id)), d = (a, b) => Math.hypot(a.x - b.x, a.y - b.y), K = (a, b) => (a < b ? [a, b] : [b, a]);
const land = new Map(alle.map((o) => [o.id, o.x < 0 || o.id === 'moewenwarft' ? landmasse(o.x, o.y) : 'fest']));
// Wege nur innerhalb einer Insel
const wege = new Map(), setz = (a, b, typ) => { const [p, q] = K(a.id, b.id); if (!wege.has(p + ' ' + q)) wege.set(p + ' ' + q, { a: p, b: q, typ, laenge: d(a, b) }); };
for (const i of new Set(out.map((o) => land.get(o.id)))) {
  const l = out.filter((o) => land.get(o.id) === i), sied = l.filter((o) => o.art !== 'sonder'), nb = (a, b, m) => !m.some((c) => c !== a && c !== b && Math.max(d(a, c), d(b, c)) < d(a, b));
  for (let x = 0; x < sied.length; x++) for (let y = x + 1; y < sied.length; y++) if (nb(sied[x], sied[y], sied)) setz(sied[x], sied[y], 'land');
  for (const o of l) if (o.art === 'sonder' && sied.length) setz(o, sied.reduce((m, s) => (d(s, o) < d(m, o) ? s : m)), 'pfad');
}
const bestand = B.wege.split('|').map((s) => { const [a, b, typ] = s.split(' '); return { a, b, typ }; }).filter((w) => w.typ !== 'faehre');
const r = strassenNetz(alle, wegPaare(alle, [...bestand, ...wege.values()]), D.WELT.w, D.WELT.h), erg = new Map(r.map((w) => [K(w.a, w.b).join(' '), w]));
for (const w of wege.values()) { const e = erg.get(w.a + ' ' + w.b); if (e) { w.umweg = e.umweg; w.halte = e.a === w.a ? e.halte : null; } else console.error('ohne Linie', w.a, w.b); }
// Seereisen: Festland ↔ Inseln, zwischen den Inseln und zwischen Küstenorten. kueste = geht auch im Winter (kein Fluss nötig)
const see = [], kuestenort = new Map(alle.map((o) => { const e = land.get(o.id) !== 'fest'; if (e) return [o.id, true]; const q = seeReise(o.x, o.y, -620, 1960, { winter: true, nurKosten: true }); return [o.id, !!q && q.landA < 200 && o.art !== 'sonder' || ['faehrhaus', 'leuchtturm'].includes(o.id)]; }));
for (let i = 0; i < alle.length; i++) for (let j = i + 1; j < alle.length; j++) {
  const A = alle[i], C = alle[j], la = land.get(A.id), lc = land.get(C.id), beide = kuestenort.get(A.id) && kuestenort.get(C.id);
  if (la === lc && !(la === 'fest' && beide && d(A, C) > 250)) continue;
  for (const winter of [false, true]) { if (winter && !beide) continue; const h = seeReise(A.x, A.y, C.x, C.y, { winter, nurKosten: true }), z = seeReise(C.x, C.y, A.x, A.y, { winter, nurKosten: true }); if (!h || !z) { console.error('keine Fahrt', A.id, C.id); continue; }
    see.push([...(A.id < C.id ? [A.id, C.id, Math.round(h.k), Math.round(z.k)] : [C.id, A.id, Math.round(z.k), Math.round(h.k)]), winter ? 1 : 0]); }
}
const sperren = [];
for (const A of out) for (const C of alle) { if (A === C || land.get(A.id) === land.get(C.id) || d(A, C) > 1800 || (neu.has(C.id) && A.id > C.id)) continue; const [a, b] = K(A.id, C.id); sperren.push({ a, b, gewaesser: 'meer' }); }
const geg = { berg: [], wald: [], offen: [], wasser: [] };
for (let y = 880; y < 2700; y += 60) for (let x = -1450; x < -150; x += 60) { const p = G.punkt(x, y); if (p.wasser || placed.some(([a, b]) => Math.hypot(a - x, b - y) < 60)) continue; const q = D.SONNENINSELN.find((i) => i.id === landmasse(x, y)); if (!q) continue;
  if (p.h > 0.36 && p.h < 0.66) geg.berg.push([x, y, false, q.name]); else if (p.wald > 0.45) geg.wald.push([x, y, false, q.name]); else if (p.coast < 40) geg.wasser.push([x, y, false, q.name]); else if (p.h < 0.3) geg.offen.push([x, y, false, q.name]); }
console.error(out.length, 'Orte', [...wege.values()].map((w) => w.a + '-' + w.b + ':' + w.typ + ':' + w.umweg).join(' '), see.length, 'Seereisen', sperren.length, 'Sperren', Object.entries(geg).map(([k, v]) => k + ' ' + v.length).join(' '));
console.error('Küstenorte', [...kuestenort].filter(([, v]) => v).map(([k]) => k).join(' '));
process.stdout.write(JSON.stringify({ orte: out, wege: [...wege.values()], see, sperren, gegend: geg, kueste: [...kuestenort].filter(([, v]) => v).map(([k]) => k) }));
