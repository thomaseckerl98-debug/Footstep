// Rechnet die Straßenlinien wie die Karte und gibt je Weg die echte Länge (umweg) aus – für die Migration.
// Aufruf: node tools/strassen_vorrechnen.mjs orte.json wege.txt > umweg.json   (wege.txt: "a b typ|…" wie welt_karte)
import fs from 'fs';
import { strassenNetz, wegPaare } from '../game/strassen.js?v=1';
const { orte } = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const wege = fs.readFileSync(process.argv[3], 'utf8').trim().split('|').map((s) => { const [a, b, typ] = s.split(' '); return { a, b, typ }; });
const r = strassenNetz(orte, wegPaare(orte, wege), 4000, 3000);
process.stdout.write(JSON.stringify(r.map((w) => ({ a: w.a, b: w.b, typ: w.typ, umweg: w.umweg, halte: w.halte }))));
