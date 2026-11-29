const R = '/home/claude/footstep-repo/game/';
const G = await import(R + 'welt_gelaende.js'); G.felder();
const fs = await import('fs');
const alt = JSON.parse(fs.readFileSync('/home/claude/gen/orte_alt.json', 'utf8'));
// [id, name, art, typ(spezial[0]), x, y, gelaende, reich, text, existenz, haeuser, einwohner, stil]
const L = [
  ['lauterquell', 'Lauterquell', 'dorf', 'weiler', 2860, 170, 'land', 'frei', 'Ein paar Steinhäuser jenseits des Weißen Passes, um eine Quelle, die nie zufriert. Hier holt man Salz und Neuigkeiten aus dem Norden.', 'Wer über den Pass kommt, rastet hier.', 4, 28, 'schiefer'],
  ['birkenrode', 'Birkenrode', 'dorf', 'weiler', 900, 640, 'land', 'rabenfels', 'Eine Rodung zwischen Birken, kaum mehr als vier Höfe. Man lebt von Harz, Pilzen und Brennholz.', 'Holz und Harz für Rabenfels.', 4, 26, 'holz'],
  ['reusenwinkel', 'Reusenwinkel', 'dorf', 'weiler', 1250, 2800, 'kueste', 'salzbund', 'Fischerkaten am Strand, Reusen zum Trocknen auf Pfählen. Wer ein Boot braucht, fragt hier.', 'Fisch für Moosherz, Boote für alle.', 5, 32, 'ziegelrot'],
  ['wacholderhof', 'Wacholderhof', 'dorf', 'weiler', 2800, 2420, 'heide', 'moosherz', 'Schäfer mitten in der Ginsterheide. Ihre Wolle ist die beste im Moosland, ihre Hunde die klügsten.', 'Wolle und Lämmer.', 4, 24, 'stroh'],
  ['hirtenrast', 'Hirtenrast', 'dorf', 'weiler', 1100, 2200, 'land', 'moosherz', 'Ein Weiler in den Brachhügeln, wo die Hirten im Sommer ihre Herden zusammenführen.', 'Käse und Ziegen.', 4, 25, 'stroh'],
  ['binsenhain', 'Binsenhain', 'dorf', 'weiler', 3420, 2420, 'moor', 'nebelmoor', 'Hütten auf Stelzen am Rand des Nebelmoors. Die Leute flechten Körbe aus Binsen und reden nicht viel.', 'Körbe, Torf und Moorkräuter.', 4, 22, 'schilf'],
  ['einsiedelei', 'Einsiedlerklause', 'sonder', 'klause', 2850, 1000, 'wald', 'frei', 'Tief im Moderwald lebt ein alter Einsiedler in einer Klause aus Stein und Moos. Man sagt, er habe einst Ritter ausgebildet.', 'Wer bescheiden fragt, lernt hier mehr als in einem Jahr.', 1, 1, 'holz'],
  ['kreuzweg', 'Kreuzweg-Markt', 'sonder', 'markt', 2150, 1850, 'land', 'frei', 'Wo sich die Wege von Furtenau, Hollerbrück und Goldacker kreuzen, stehen jede Woche andere Händler mit ihren Karren.', 'Hier tauscht man, was man übrig hat.', 2, 8, 'stroh'],
  ['koehlerei', 'Köhlerei im Ostforst', 'sonder', 'koehlerei', 3800, 700, 'wald', 'ostmark', 'Rauchende Meiler unter alten Eichen. Die Köhler suchen immer zupackende Hände.', 'Holzkohle für die Schmieden von Brandenstein.', 2, 6, 'holz'],
  ['steinbruch', 'Steinbruch am Graukamm', 'sonder', 'steinbruch', 1500, 470, 'berg', 'rabenfels', 'Ein offener Bruch am Fuß des Graukamms. Wer mit anpackt, darf Steine mitnehmen.', 'Bausteine für Eisgrund und Rabenfels.', 1, 6, 'schiefer'],
  ['hexenkate', 'Hexenkate', 'sonder', 'hexe', 3350, 2600, 'moor', 'frei', 'Eine schiefe Kate im Nebelmoor, über der Tür hängen Knochen und getrocknete Kräuter. Die Moorhexe braut, was man ihr bezahlt.', 'Ihre Tränke wirken – fast immer.', 1, 1, 'schilf'],
  ['wachtturm', 'Alter Wachtturm', 'sonder', 'turm', 3250, 2100, 'land', 'frei', 'Ein halb verfallener Turm aus der Zeit der alten Burgherren. Von oben sieht man bis zum Ostkamm.', 'Wer hier Ausschau hält, sieht Heere kommen.', 0, 0, 'schiefer'],
  ['faehrhaus', 'Fährhaus', 'sonder', 'faehre', 1520, 2830, 'kueste', 'moosherz', 'An der Mündung des Silberlaufs wartet der Fährmann mit seinem breiten Boot.', 'Überfahrten zu allen Orten an der Küste.', 1, 3, 'ziegel'],
  ['leuchtturm', 'Leuchtturm am Kap', 'sonder', 'leuchtturm', 330, 2050, 'kueste', 'salzbund', 'Ein weiß-roter Turm auf einer Klippe. Die Leuchtturmwärterin kennt jedes Boot und nimmt Reisende mit.', 'Überfahrten entlang der Küste.', 1, 2, 'ziegelrot'],
  ['huegelgrab', 'Hügelgrab', 'sonder', 'grab', 1700, 1300, 'land', 'frei', 'Ein grasbewachsener Hügel mit einem Eingang aus Steinplatten. Die Alten sagen, hier liegt ein König aus der Zeit vor dem Moos.', 'Man geht nicht gern allein hinein.', 0, 0, 'stroh'],
  ['steinkreis', 'Steinkreis', 'sonder', 'steinkreis', 2620, 1150, 'land', 'frei', 'Zwölf graue Steine auf einer Kuppe, einer davon umgestürzt. Bei Nebel summen sie.', 'Ein alter Ort. Niemand weiß, wer die Steine gesetzt hat.', 0, 0, 'stroh'],
  ['erlenbruch', 'Erlenbruch', 'sonder', 'bruch', 2140, 1360, 'fluss', 'frei', 'Ein nasser Erlenwald am Rotbach, wo die Moderlinge hausen.', 'Hier stinkt es nach Fäulnis.', 0, 0, 'holz'],
  ['beerenhang', 'Beerenhang', 'sonder', 'beeren', 2720, 1250, 'wald', 'frei', 'Ein sonniger Hang voller Brombeeren am Rand des Moderwalds. Im Spätsommer kommen Mensch und Bär hierher.', 'Die süßesten Beeren weit und breit.', 0, 0, 'holz'],
  ['pilzlichtung', 'Pilzlichtung', 'sonder', 'pilze', 1000, 1300, 'wald', 'frei', 'Eine runde Lichtung im Grünhag, auf der die Pilze in Kreisen wachsen.', 'Man sagt, hier tanzen nachts die Irrlichter.', 0, 0, 'holz'],
  ['hochalm', 'Hochalm', 'sonder', 'alm', 2400, 520, 'berg', 'frei', 'Eine Alm unter dem Graukamm mit einer Sennhütte. Im Sommer weiden hier Kühe, im Winter Wölfe.', 'Gute Weide – wenn das Rudel nicht da ist.', 1, 0, 'holz'],
  ['felsueberhang', 'Felsüberhang', 'sonder', 'fels', 3380, 1000, 'berg', 'frei', 'Ein mächtiger Felsüberhang am Ostkamm. An der Wand darunter sind uralte Bilder: Jäger, Hirsche, ein großes Auge.', 'Wer hat das gemalt?', 0, 0, 'schiefer'],
  ['wrack', 'Wrack an der Biegung', 'sonder', 'wrack', 1880, 1860, 'fluss', 'frei', 'Ein gestrandeter Lastkahn in einer Biegung des Silberlaufs, halb im Schlamm versunken.', 'Was hatte er geladen?', 0, 0, 'holz'],
  ['ruine_hang', 'Ruine am Hang', 'sonder', 'ruine', 1420, 2240, 'land', 'frei', 'Die Mauerreste eines alten Gehöfts am Hang der Brachhügel.', 'Hier hat einmal jemand gewohnt. Was ist passiert?', 0, 0, 'stroh'],
  ['hohler_baum', 'Der hohle Baum', 'sonder', 'baum', 760, 1880, 'wald', 'frei', 'Eine uralte Eiche im Grünhag, so hohl, dass man darin stehen kann.', 'Kinder erzählen, darin wohne ein Kobold.', 0, 0, 'holz'],
  ['hohlweg', 'Hohlweg', 'sonder', 'hohlweg', 1640, 1900, 'land', 'frei', 'Ein tief eingeschnittener Weg zwischen Butterau und Moosherz. Gut für Räuber, schlecht für Reisende.', 'Hier wurden schon viele Karren überfallen.', 0, 0, 'stroh'],
  ['muehle', 'Alte Mühle am Mühlbach', 'sonder', 'muehle', 2280, 1720, 'fluss', 'moosherz', 'Die Wassermühle am Mühlbach mit ihrem Damm. Der Müller kennt jeden Klatsch im Hügelland.', 'Mehl für Hollerbrück und Seewinkel.', 1, 4, 'stroh'],
  ['steg', 'Steg am Klarbach', 'sonder', 'steg', 2240, 990, 'fluss', 'frei', 'Ein schmaler Holzsteg über den Klarbach. Manchmal steht jemand dort und verlangt Zoll.', 'Der kürzeste Weg nach Norden.', 0, 0, 'holz'],
  ['grenzstein', 'Alter Grenzstein', 'sonder', 'grenzstein', 1640, 1520, 'land', 'frei', 'Ein bemooster Stein mit zwei Wappen – Moosherz und Rabenfels. Um ihn wird seit Generationen gestritten.', 'Wer ihn versetzt, verschiebt eine Grenze.', 0, 0, 'stroh'],
  ['erzklamm', 'Erzklamm', 'sonder', 'klamm', 2330, 1090, 'land', 'frei', 'Eine enge Schlucht mit Erzadern im Fels. Wer hindurch will, muss am Zollposten vorbei.', 'Der einzige Weg zu den alten Stollen.', 0, 0, 'schiefer'],
  ['alte_mine', 'Verlassene Mine', 'sonder', 'mine', 1060, 760, 'berg', 'frei', 'Ein vernagelter Stolleneingang in den Rabenhöhen. Seit dem Einsturz geht keiner mehr hinein.', 'Drinnen soll noch Silber liegen.', 0, 0, 'schiefer'],
  ['weisser_pass', 'Weißer Pass', 'sonder', 'pass', 2850, 330, 'berg', 'frei', 'Der höchste Übergang über den Graukamm, fast immer verschneit. Auf halber Höhe steht eine Schutzhütte.', 'Wer im Winter hinübergeht, braucht Mut und Glück.', 1, 0, 'schiefer'],
  ['adelheidsburg', 'Adelheids Burg', 'sonder', 'burgruine', 3150, 540, 'land', 'frei', 'Eine Burgruine mit drei Türmen im Norden. Hier herrschte einst die Herrin Adelheid über das ganze Tal.', 'In der Gruft soll noch ihre Urkunde liegen.', 0, 0, 'schiefer'],
  ['ostkammpass', 'Pass am Ostkamm', 'sonder', 'pass', 3400, 1250, 'berg', 'frei', 'Ein steiniger Pass über den Ostkamm, bewacht von alten Wachtfeuern.', 'Wer ihn hält, hält den Osten.', 0, 0, 'schiefer'],
  ['kapelle', 'Versunkene Kapelle', 'sonder', 'kapelle', 2700, 1460, 'land', 'frei', 'Am Ufer des Spiegelsees ragt ein Kapellendach aus dem Wasser. Bei ruhigem Wetter hört man die Glocke.', 'Das alte Dorf liegt unter dem See.', 0, 0, 'ziegel'],
];
const ok = (p, g) => {
  if (p.wasser) return false;
  if (g === 'land') return p.h < 0.5 && p.coast > 120;
  if (g === 'berg') return p.h > 0.34 && p.h < 0.62;
  if (g === 'wald') return p.wald > 0.45 && p.h < 0.46;
  if (g === 'kueste') return p.coast > 25 && p.coast < 110 && p.h < 0.3;
  if (g === 'fluss') return p.rsd > 4 && p.rsd < 35 && p.h < 0.42;
  if (g === 'moor') return p.moor > 0.25;
  if (g === 'heide') return p.heide > 0.3;
  return true;
};
const placed = alt.map((o) => [o.x, o.y]);
const out = [];
for (const o of L) {
  let best = null;
  for (let r = 0; r <= 320 && !best; r += 15) for (let a = 0; a < 6.28 && !best; a += r ? 15 / r : 7) {
    const x = Math.round(o[4] + Math.cos(a) * r), y = Math.round(o[5] + Math.sin(a) * r);
    if (x < 80 || y < 90 || x > 3920 || y > 2920) continue;
    if (placed.some(([px, py]) => Math.hypot(px - x, py - y) < 130)) continue;
    if (ok(G.punkt(x, y), o[6])) best = [x, y, r];
  }
  if (!best) { console.error('KEIN PLATZ', o[0]); continue; }
  placed.push([best[0], best[1]]);
  out.push({ id: o[0], name: o[1], art: o[2], typ: o[3], x: best[0], y: best[1], verschoben: best[2], reich: o[7], text: o[8], existenz: o[9], haeuser: o[10], einwohner: o[11], stil: o[12] });
}
for (const o of out) console.error(o.id, o.x, o.y, o.verschoben);
fs.writeFileSync('/home/claude/gen/orte_neu.json', JSON.stringify(out, null, 1));
