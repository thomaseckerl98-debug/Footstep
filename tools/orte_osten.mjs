// Setzt die Orte der Migration 198 (Osten + Lücken im alten Land) auf passendes Gelände und rechnet Straßen, Flusswege, Sperren und Gegenden vor.
// Aufruf: node tools/orte_osten.mjs bestand.json > tools/orte_osten.json   (bestand: {orte:[{id,x,y,art}], plaetze:[[x,y]], wege:"a b typ|…"})
import fs from 'fs';
import * as G from '../game/welt_gelaende.js';
import * as D from '../game/welt_daten.js';
import { strassenNetz, wegPaare } from '../game/strassen.js';
import { flusswege } from '../game/fluesse.js';
const B = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
// id, Name, Art, Reich, x, y, Gelände, Landschaft, Stil, Spezial, Häuser, Mauer, Türme, Einwohner, Wohlstand, Wesen, Text, Daseinsgrund
const L = [
  // ── Falbenbund: Reiter im offenen Grasland ──
  ['falbenstatt', 'Falbenstatt', 'stadt', 'falbenbund', 4790, 905, 'weite', 'heide', 'stroh', ['pferde', 'markt', 'weide'], 46, 0, 2, 880, 58, 'stolz', 'Eine Stadt ohne Mauer, mitten im Gras. Die Gassen sind so breit, dass zwei Herden aneinander vorbeikommen, und vor jeder Tür steht ein Trog.', 'Hier werden die Falben verkauft, die schnellsten Pferde weit und breit.'],
  ['striegelhof', 'Striegelhof', 'dorf', 'falbenbund', 4360, 860, 'weite', 'heide', 'stroh', ['pferde', 'weide'], 10, 0, 0, 74, 52, 'fleissig', 'Lange Ställe, kurze Häuser. Wer hier zu Besuch kommt, dessen Pferd wird zuerst versorgt.', 'Zieht die Arbeitspferde für den halben Osten.'],
  ['sattelgrund', 'Sattelgrund', 'dorf', 'falbenbund', 5110, 930, 'weite', 'birken', 'holz', ['leder'], 9, 0, 0, 68, 55, 'bedaechtig', 'In jeder Werkstatt riecht es nach Leder und Bienenwachs. Ein guter Sattel braucht hier einen Winter.', 'Sättel und Zaumzeug für den ganzen Falbenbund.'],
  ['fohlenau', 'Fohlenau', 'dorf', 'falbenbund', 4680, 1180, 'weite', 'aue', 'stroh', ['pferde', 'weide'], 8, 0, 0, 58, 50, 'bedaechtig', 'Feuchte Wiesen an der Großen Tränke. Im Frühjahr stehen hier mehr Fohlen als Menschen.', 'Hier kommen die Herden zum Fohlen her.'],
  ['langzaum', 'Langzaum', 'dorf', 'falbenbund', 5200, 1110, 'weite', 'aue', 'holz', ['fischerei'], 8, 0, 0, 55, 48, 'traege', 'Ein Dorf am Falbenstrom. Die Kinder lernen erst reiten und dann laufen, sagen die Alten.', 'Die letzte Furt vor dem Meer.'],
  ['windruh', 'Windruh', 'dorf', 'falbenbund', 4270, 1210, 'weite', 'heide', 'stroh', ['schafe'], 7, 0, 1, 46, 46, 'zerstritten', 'Ein paar Höfe im Windschatten eines Hügels. Nirgends sonst in der Weite hängt Wäsche ruhig auf der Leine.', 'Wolle und Filz für die Zelte der Hirten.'],
  ['grasmeer', 'Grasmeer', 'dorf', 'falbenbund', 4980, 1340, 'weite', 'heide', 'stroh', ['schafe', 'weide'], 7, 0, 0, 44, 47, 'fleissig', 'Von weitem sieht man nur Rauch über dem hohen Gras. Erst wer absitzt, findet die Häuser.', 'Winterheu für alle Herden.'],
  ['glockenweide', 'Glockenweide', 'dorf', 'falbenbund', 4560, 760, 'land', 'birken', 'holz', ['kuehe', 'kaese'], 7, 0, 0, 47, 49, 'bedaechtig', 'Jede Leitkuh trägt hier eine eigene Glocke. Die Hirten hören, wer fehlt.', 'Käse und Häute.'],
  ['heuhagen', 'Heuhagen', 'dorf', 'falbenbund', 5230, 1340, 'land', 'heide', 'stroh', ['weide', 'schafe'], 7, 0, 0, 42, 48, 'fleissig', 'Heuhaufen, so hoch wie Häuser, und Häuser, die aussehen wie Heuhaufen. Fremde klopfen öfter an der falschen Stelle.', 'Das letzte Dorf vor der Steilküste.'],
  ['zielstein', 'Zielstein der Langen Bahn', 'sonder', 'falbenbund', 4900, 760, 'weite', null, 'stroh', ['grenzstein'], 0, 0, 0, 0, 45, null, 'Ein schmaler Stein mitten in der Ebene, oben blank von vielen Händen. Wer im Wettritt als Erster die Hand darauf legt, hat gewonnen.', 'Hier endet der Große Ritt.'],
  // ── Deichbund: Land, das dem Meer abgerungen ist ──
  ['wehrhaven', 'Wehrhaven', 'grossstadt', 'deichbund', 4760, 2540, 'land', 'hafen', 'ziegelrot', ['hafen', 'markt', 'werft'], 48, 2, 5, 1480, 62, 'fleissig', 'Backsteinhäuser mit Treppengiebeln, dazwischen Kanäle statt Gassen. Über dem Hafentor steht, wie hoch das Wasser in schlimmen Jahren stand.', 'Der Hafen des Ostens und Sitz der Deichgräfin.'],
  ['schleusenau', 'Schleusenau', 'stadt', 'deichbund', 4500, 2250, 'land', 'flussstadt', 'ziegelrot', ['bruecke', 'muehle'], 24, 1, 2, 390, 57, 'bedaechtig', 'Eine Stadt um eine Schleuse herum. Dreimal am Tag läutet der Schleusenmeister, und dann bleibt alles stehen, auch der Bäcker.', 'Wer hier die Tore öffnet, setzt das halbe Land unter Wasser.'],
  ['kiebitzkoog', 'Kiebitzkoog', 'dorf', 'deichbund', 4250, 2330, 'land', 'aue', 'stroh', ['kuehe', 'kaese'], 10, 0, 0, 82, 55, 'fleissig', 'Schnurgerade Gräben, schwarze Erde, und im Frühjahr rufen die Kiebitze über den Wiesen.', 'Butter und Käse für Wehrhaven.'],
  ['morgendeich', 'Morgendeich', 'dorf', 'deichbund', 5130, 2210, 'land', 'kueste', 'stroh', ['schafe', 'fischerei'], 9, 0, 1, 70, 52, 'stolz', 'Das östlichste Dorf am Festland. Auf dem Deich stehen Schafe, hinter dem Deich stehen Häuser, und beide schauen aufs Meer.', 'Hält den Deich am Morgensee.'],
  ['reetwarf', 'Reetwarf', 'dorf', 'deichbund', 4960, 2110, 'land', 'aue', 'schilf', ['schilf', 'fischerei'], 8, 0, 0, 56, 50, 'bedaechtig', 'Die Häuser stehen auf einem aufgeschütteten Hügel, dicht beieinander wie Hühner auf der Stange.', 'Reet für alle Dächer zwischen hier und Brandenstein.'],
  ['salzwiesen', 'Salzwiesen', 'dorf', 'deichbund', 4340, 2650, 'land', 'kueste', 'ziegelrot', ['salz', 'salzgarten'], 8, 0, 0, 60, 51, 'traege', 'Flache Becken vor dem Deich, in denen das Meer zu Salz trocknet. Im Winter kratzt man es vom Eis.', 'Salz, das dem Salzbund ein Dorn im Auge ist.'],
  ['gansewarf', 'Gänsewarf', 'dorf', 'deichbund', 4760, 2100, 'land', 'aue', 'stroh', ['gaense', 'weide'], 7, 0, 0, 48, 49, 'zerstritten', 'Mehr Gänse als Leute, und die Gänse haben das lautere Wort im Rat.', 'Federn, Fett und Wachgänse.'],
  ['torfhude', 'Torfhude', 'dorf', 'deichbund', 4160, 2070, 'land', 'moor', 'schilf', ['torf'], 7, 0, 0, 45, 47, 'fleissig', 'Ein Dorf am Ostbach, umgeben von schwarzen Torfstapeln. Wer den Wind abbekommt, riecht es bis Traubenhang.', 'Torf für die Ziegelöfen.'],
  ['moewenwarft', 'Möwenwarft', 'dorf', 'deichbund', 5440, 2660, 'insel', 'kueste', 'stroh', ['fischerei'], 6, 0, 0, 34, 48, 'stolz', 'Eine Insel, ein Hügel, sechs Häuser. Bei Sturmflut schaut nur noch der Hügel aus dem Wasser.', 'Meldet jedes Segel, lange bevor man es in Wehrhaven sieht.'],
  ['schoepfmuehle', 'Schöpfmühle am Langen Graben', 'sonder', 'deichbund', 4900, 2390, 'land', null, 'stroh', ['muehle'], 1, 0, 0, 4, 45, null, 'Eine Windmühle, die kein Korn mahlt. Sie hebt das Wasser aus den Gräben über den Deich, Tag und Nacht, solange Wind geht.', 'Steht sie still, steigen die Gräben.'],
  // ── Freie Orte und Orte der alten Reiche ──
  ['holzwende', 'Holzwende', 'dorf', 'frei', 4640, 1640, 'land', 'urwald', 'holz', ['holz', 'harz'], 8, 0, 0, 50, 48, 'bedaechtig', 'In der Senke des Windrückens, genau zwischen Reitern und Deichleuten. Hier verkauft man beiden Holz und schwört keinem etwas.', 'Der einzige Karrenweg über den Windrücken.'],
  ['frostweiler', 'Frostweiler', 'dorf', 'frei', 4650, 530, 'land', 'alm', 'schiefer', ['weiler', 'pelz'], 5, 0, 0, 30, 45, 'traege', 'Fünf Häuser unter dem Graukamm, am Ursprung des Falbenstroms. Der Schnee geht hier als Letzter und kommt als Erster.', 'Felle und eine warme Stube für Verirrte.'],
  ['strandgut', 'Wrack am Morgensee', 'sonder', 'frei', 5240, 1700, 'kueste', null, 'holz', ['wrack'], 0, 0, 0, 0, 45, null, 'Ein dreimastiges Schiff, das der Sturm weit auf den Strand gesetzt hat. Die Masten fehlen, der Rumpf steht aufrecht wie eine Scheune.', 'Niemand weiß, aus welchem Hafen es kam.'],
  ['windlinde', 'Die schiefe Linde', 'sonder', 'frei', 4360, 1840, 'land', null, 'holz', ['baum'], 0, 0, 0, 0, 45, null, 'Eine Linde, die der Wind über hundert Jahre nach Osten gedrückt hat. Ihre Krone berührt fast den Boden.', 'Ein Dach für alle, die der Regen überrascht.'],
  // ── Altes Land: schwache Reiche werden dichter ──
  ['haselgrund', 'Haselgrund', 'dorf', 'rabenfels', 1230, 1060, 'land', 'birken', 'holz', ['holz', 'jagd'], 9, 1, 0, 66, 50, 'fleissig', 'Ein Dorf zwischen Haselhecken. Im Herbst knackt es auf jedem Weg unter den Schuhen.', 'Nüsse, Wild und Brennholz für die Burg.'],
  ['kienrode', 'Kienrode', 'dorf', 'rabenfels', 620, 610, 'land', 'alm', 'holz', ['harz', 'kohle'], 7, 1, 0, 48, 47, 'zerstritten', 'Pechsieder und Köhler im äußersten Nordwesten. Die Gesichter sind schwarz, die Stuben blank.', 'Pech für die Dächer und Fackeln von Rabenfels.'],
  ['sandwerder', 'Sandwerder', 'dorf', 'salzbund', 660, 2290, 'land', 'kueste', 'ziegelrot', ['fischerei', 'salzgarten'], 9, 0, 0, 62, 52, 'bedaechtig', 'Niedrige Häuser hinter Dünen. Der Sand kommt jeden Winter bis an die Türen, und jeden Frühling schaufelt man ihn zurück.', 'Räucherfisch für Salzwacht.'],
  ['teerhafen', 'Teerhafen', 'dorf', 'salzbund', 480, 1390, 'land', 'kueste', 'ziegelrot', ['werft', 'holz'], 8, 1, 0, 58, 53, 'fleissig', 'Hier werden die Boote des Salzbunds kalfatert. Man riecht das Dorf, bevor man es sieht.', 'Was in Salzwacht leckt, kommt nach Teerhafen.'],
  ['kelterbach', 'Kelterbach', 'dorf', 'ostmark', 3960, 1640, 'land', 'weinhang', 'ziegel', ['wein'], 9, 0, 0, 67, 54, 'stolz', 'Reben bis an die Haustüren. Der Wein ist herb, und wer das laut sagt, bekommt keinen zweiten.', 'Der Hofwein der Markgräfin.'],
  ['ostwacht', 'Ostwacht', 'burg', 'ostmark', 4030, 1060, 'land', 'kalk', 'schiefer', ['burg', 'zoll'], 9, 2, 3, 150, 55, 'fleissig', 'Eine junge Feste mit Blick über die ganze Falbenweite. Der Mörtel ist noch hell.', 'Soll die Reiter zählen, bevor sie vor Brandenstein stehen.'],
  ['grenzhag', 'Grenzhag', 'dorf', 'ostmark', 3980, 1890, 'land', 'weinhang', 'ziegel', ['schafe', 'wein'], 8, 1, 0, 57, 50, 'bedaechtig', 'Eine Dornenhecke, hoch wie ein Haus, läuft einmal ums Dorf. Es gibt nur ein Tor, und das knarrt mit Absicht.', 'Hält die Straße nach Osten offen.'],
  ['rohrdommel', 'Rohrdommel', 'dorf', 'nebelmoor', 3010, 2290, 'land', 'moor', 'schilf', ['moor', 'kraeuter'], 8, 1, 0, 58, 49, 'bedaechtig', 'Hütten im Schilf am Nordrand des Moors. Abends ruft der Vogel, nach dem sie heißen, und alle werden leise.', 'Der nördlichste Posten der Moorstämme.'],
  ['erlenkamp', 'Erlenkamp', 'dorf', 'nebelmoor', 3080, 2660, 'land', 'moor', 'schilf', ['moor', 'torf'], 7, 1, 0, 50, 48, 'zerstritten', 'Ein Dorf auf einer trockenen Kuppe, um die sich drei Bäche streiten.', 'Aale, Torf und Erlenholz.'],
  ['apfelried', 'Apfelried', 'dorf', 'moosherz', 1560, 2130, 'land', 'aue', 'stroh', ['korn', 'obst'], 9, 0, 0, 70, 54, 'fleissig', 'Streuobstwiesen bis zum Bach. Im Frühling ist das ganze Dorf weiß, im Herbst ist es betrunken.', 'Most und Dörrobst für die Hauptstadt.'],
  ['weidenfurt', 'Weidenfurt', 'dorf', 'frei', 3160, 1880, 'land', 'urwald', 'holz', ['holz', 'jagd'], 7, 0, 0, 46, 46, 'traege', 'Ein Dorf am Rand des Moderwalds, das sich keinem Herrn verpflichtet fühlt und dafür niemandem einen Boten schickt.', 'Korbweiden und Bauholz.'],
];
G.felder();
const ok = (p, g) => {
  if (p.wasser) return false;
  if (g === 'insel') return true;
  if (g === 'weite') return p.weite > 0.5 && p.h < 0.34 && p.rsd > 30;
  if (g === 'kueste') return p.coast > 25 && p.coast < 110 && p.h < 0.3;
  return p.h < 0.45 && p.coast > 60 && p.rsd > 22;
};
const placed = [...B.orte.map((o) => [o.x, o.y]), ...B.plaetze], out = [];
for (const o of L) {
  let best = null;
  for (let r = 0; r <= 300 && !best; r += 12) for (let a = 0; a < 6.28 && !best; a += r ? 12 / r : 7) {
    const x = Math.round(o[4] + Math.cos(a) * r), y = Math.round(o[5] + Math.sin(a) * r);
    if (x < 80 || y < 90 || x > D.WELT.w - 80 || y > D.WELT.h - 80 || placed.some(([px, py]) => Math.hypot(px - x, py - y) < 150)) continue;
    if (ok(G.punkt(x, y), o[6]) && (o[6] === 'insel' || [[40, 0], [-40, 0], [0, 40], [0, -40]].every(([dx, dy]) => G.punkt(x + dx, y + dy).wasser !== 1 && G.punkt(x + dx, y + dy).wasser !== 3))) best = [x, y, r];
  }
  if (!best) { console.error('KEIN PLATZ', o[0]); continue; }
  placed.push([best[0], best[1]]); if (best[2] > 60) console.error('verschoben', o[0], best.join());
  out.push({ id: o[0], name: o[1], art: o[2], reich: o[3], x: best[0], y: best[1], landschaft: o[7], stil: o[8], spezial: o[9], haeuser: o[10], mauer: o[11], tuerme: o[12], einwohner: o[13], wohlstand: o[14], wesen: o[15], text: o[16], existenz: o[17] });
}
// Mögliche Plätze für Spielerdörfer im Osten (noch nicht in der Datenbank: dafür bräuchten beide Reiche eine Auftakt-Geschichte)
const PL = [['Rossgarten', 'heide', 'falbenbund', 4480, 1000], ['Hafergrund', 'hochtal', 'falbenbund', 4990, 1120], ['Falkenwiese', 'heide', 'falbenbund', 5240, 800],
  ['Wattenblick', 'fjord', 'deichbund', 5060, 2560], ['Grabenau', 'seeufer', 'deichbund', 4600, 2030], ['Ufergrün', 'seeufer', 'deichbund', 4420, 2460]], plaetze = [];
for (const [name, l, reich, x0, y0] of PL) {
  let best = null;
  for (let r = 0; r <= 300 && !best; r += 12) for (let a = 0; a < 6.28 && !best; a += r ? 12 / r : 7) { const x = Math.round(x0 + Math.cos(a) * r), y = Math.round(y0 + Math.sin(a) * r); if (!placed.some(([px, py]) => Math.hypot(px - x, py - y) < 150) && ok(G.punkt(x, y), 'land')) best = [x, y]; }
  if (!best) { console.error('KEIN PLATZ', name); continue; }
  placed.push(best); plaetze.push({ name, landschaft: l, reich, x: best[0], y: best[1] });
}
// ── Wege: nur was mindestens einen neuen Ort berührt ──
const alle = [...B.orte, ...out], neu = new Set(out.map((o) => o.id)), d = (a, b) => Math.hypot(a.x - b.x, a.y - b.y), K = (a, b) => (a < b ? [a, b] : [b, a]);
const wege = new Map(), setz = (a, b, typ) => { const [p, q] = K(a.id, b.id); if (!wege.has(p + ' ' + q)) wege.set(p + ' ' + q, { a: p, b: q, typ, laenge: d(a, b) }); }, O = Object.fromEntries(alle.map((o) => [o.id, o]));
for (const [a, b] of [['brandenstein', 'ostwacht'], ['ostwacht', 'falbenstatt'], ['schleusenau', 'wehrhaven'], ['grenzhag', 'schleusenau']]) setz(O[a], O[b], 'haupt');
setz(O.moewenwarft, O.wehrhaven, 'faehre');
const sied = alle.filter((o) => o.art !== 'sonder' && o.id !== 'moewenwarft'), nachbar = (a, b, l) => !l.some((c) => c !== a && c !== b && Math.max(d(a, c), d(b, c)) < d(a, b));
for (let i = 0; i < sied.length; i++) for (let j = i + 1; j < sied.length; j++) { const a = sied[i], b = sied[j]; if ((neu.has(a.id) || neu.has(b.id)) && d(a, b) <= 900 && nachbar(a, b, sied)) setz(a, b, (a.art.includes('stadt') || b.art.includes('stadt')) && d(a, b) <= 420 ? 'stein' : 'land'); }
for (const o of out) if (o.art === 'sonder') setz(o, sied.reduce((m, s) => (d(s, o) < d(m, o) ? s : m)), 'pfad');
const land = alle.filter((o) => o.id !== 'moewenwarft');
for (let i = 0; i < land.length; i++) for (let j = i + 1; j < land.length; j++) { const a = land[i], b = land[j]; if ((neu.has(a.id) || neu.has(b.id)) && d(a, b) <= 900 && nachbar(a, b, land)) setz(a, b, 'kandidat'); }
const bestand = B.wege.split('|').map((s) => { const [a, b, typ] = s.split(' '); return { a, b, typ }; }), fest = [...wege.values()].filter((w) => w.typ !== 'kandidat');
const r = strassenNetz(alle, wegPaare(alle, [...bestand, ...fest]), D.WELT.w, D.WELT.h), erg = new Map(r.map((w) => [K(w.a, w.b).join(' '), w]));
for (const w of wege.values()) { const e = erg.get(w.a + ' ' + w.b); if (e) { w.umweg = e.umweg; w.halte = e.a === w.a ? e.halte : null; } else if (w.typ !== 'kandidat') console.error('ohne Linie', w.a, w.b); }
// ── Flusswege und Wasser im Weg ──
const r1 = (v) => Math.round(v * 10) / 10, fl = flusswege(alle).filter((w) => neu.has(w.a) || neu.has(w.b)).map((w) => ({ a: w.a, b: w.b, kab: r1(w.kab), kba: r1(w.kba), laenge: r1(w.L) })), sperren = [];
for (let i = 0; i < alle.length; i++) for (let j = i + 1; j < alle.length; j++) {
  const A = alle[i], C = alle[j], l = d(A, C); if (!(neu.has(A.id) || neu.has(C.id)) || l > 1800) continue;
  const n = Math.ceil(l / 8); let meer = 0, see = 0;
  for (let k = 1; k < n; k++) { const p = G.punkt(A.x + (C.x - A.x) * k / n, A.y + (C.y - A.y) * k / n); if (p.wasser === 1) meer++; else if (p.wasser === 3) see++; }
  const [a, b] = K(A.id, C.id); if (meer > 2) sperren.push({ a, b, gewaesser: 'meer' }); else if (see > 2) sperren.push({ a, b, gewaesser: 'see' });
}
// ── Gegenden (Wald, Berg, Feld, Wasser) für Quests und Wege im Osten ──
const geg = { berg: [], wald: [], moor: [], offen: [], wasser: [] };
for (let y = 400; y < 2860; y += 70) for (let x = 3920; x < 5480; x += 70) {
  const p = G.punkt(x, y); if (p.wasser || placed.some(([a, b]) => Math.hypot(a - x, b - y) < 90)) continue; const s = y < 430;
  const nah = (l, m) => { let b = null, bd = m; for (const g of l) for (const q of g.pts) { const e = Math.hypot(q[0] - x, q[1] - y); if (e < bd) { bd = e; b = g.name; } } return b; };
  if (p.h > 0.34 && p.h < 0.66) geg.berg.push([x, y, s, nah(D.GEBIRGE, 600)]); else if (p.wald > 0.5 && p.h < 0.46) geg.wald.push([x, y, s, nah(D.WAELDER, 420)]);
  else if (p.rsd > 2 && p.rsd < 30 && p.coast > 120) geg.wasser.push([x, y, s, null]); else if (p.wald < 0.2 && p.h < 0.3 && p.coast > 160) geg.offen.push([x, y, s, p.weite > 0.5 ? 'Falbenweite' : p.koog > 0.5 ? 'Deichlande' : null]);
}
for (const k in geg) { const n = Math.max(1, Math.ceil(geg[k].length / 60)); geg[k] = geg[k].filter((_, i) => i % n === 0); }
console.error(out.length, 'Orte,', plaetze.length, 'Plätze,', [...wege.values()].reduce((m, w) => ((m[w.typ] = (m[w.typ] || 0) + 1), m), {}), fl.length, 'Flusswege,', sperren.length, 'Sperren,', Object.entries(geg).map(([k, v]) => k + ' ' + v.length).join(' '));
process.stdout.write(JSON.stringify({ orte: out, plaetze, wege: [...wege.values()], flusswege: fl, sperren, gegend: geg }));
