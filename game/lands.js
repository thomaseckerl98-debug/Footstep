// Mossheart Landschaften: jedes Dorf liegt in einer eigenen Gegend mit Höhenstufen (Terrassen), Wegen und Bächen.
// Nur Geometrie (keine Pixel): wird vom Zeichner (Worker) und vom Dorfleben (Seite) gleich berechnet.
// Bauplätze: immer 23 Stück mit festen Größen je Nummer (1–8 groß, 9–19 mittel, 20–23 klein), passend zum Server.
import { N1, N2, N3, clamp, WX0, WX1 } from './core.js?v=3';

export const LAND_IDS = ['hochtal', 'seeufer', 'klamm', 'heide', 'urwald', 'fjord', 'moor', 'kueste', 'aue', 'weinhang', 'kalk', 'birken', 'alm', 'flussstadt', 'hafen', 'seestadt', 'insel'];
export const LAND_NAMES = { hochtal: 'Hochtal', seeufer: 'Seeufer', klamm: 'Felsklamm', heide: 'Heidehügel', urwald: 'Moosurwald', fjord: 'Fjordküste', moor: 'Moor', kueste: 'Dünenküste', aue: 'Flussaue', weinhang: 'Weinhang', kalk: 'Kalkbruch', birken: 'Birkenhain', alm: 'Alm', flussstadt: 'Stadt am Fluss', hafen: 'Hafenstadt', seestadt: 'Stadt am See', insel: 'Sonneninsel' };
export const LAND_DESC = {
  hochtal: 'Unter einem verschneiten Gipfel, das Dorf steigt nach rechts zu einem Felsrücken an.',
  seeufer: 'Am Ufer eines stillen Bergsees mit kleiner Insel, Terrassen fallen zum Wasser ab.',
  klamm: 'Zwischen roten Felswänden, Häuser auf steinernen Stufen über dem Wildbach.',
  heide: 'Sanfte Hügel voller Heidekraut, Trockenmauern und ein alter Steinkreis in der Ferne.',
  urwald: 'Tief im Moosurwald zwischen riesigen alten Bäumen und bemoosten Felsen.',
  fjord: 'Hoch über einem Fjord, steile Klippen fallen zum Meer ab.',
  moor: 'Zwischen Schilf, dunklen Wasserlöchern und Erlen, über allem liegt oft Nebel.',
  kueste: 'Hinter Dünen mit Strandhafer, dahinter das offene Meer und Fischerboote.',
  aue: 'An einem breiten, ruhigen Fluss mit Weiden, Pappeln und Feldern.',
  weinhang: 'Am sonnigen Hang mit Rebzeilen auf Mauerterrassen, unten glitzert der Fluss.',
  kalk: 'Zwischen hellen Kalkfelsen und den Stufen eines alten Steinbruchs.',
  birken: 'In einem lichten Birkenhain mit Wiesen und Wacholder.',
  alm: 'Auf einer weiten Bergwiese mit Almhütten, die Gipfel stehen weit hinten.',
  flussstadt: 'Am Ufer eines großen Flusses, drüben Stadtmauer, Türme und eine Steinbrücke.',
  hafen: 'Über einem Hafen mit Molen, Schiffen und einem Leuchtturm am Ende der Mole.',
  insel: 'Weiße Häuser zwischen Palmen über einer hellen Bucht, weit draußen der Vulkan mit seiner Schneehaube. Hier wird es nie Winter.',
  seestadt: 'Auf Terrassen über einem tiefen See zwischen steilen grünen Hängen, aus den Essen steigt Rauch.',
};
export const PLOT_SIZES = (id) => (id <= 8 ? 'L' : id <= 19 ? 'M' : 'S');
const PLOT_RAD = { L: 34, M: 28, S: 24 };

const tap = (x, a, b, t = 28) => clamp(Math.min(x - a, b - x) / t); // weiches Auslaufen an den Enden einer Stufe
// Catmull-Rom: weiche Kurve durch Stützpunkte, dicht abgetastet
export function spline(pts, per = 10) {
  const out = [];
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[Math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Math.min(pts.length - 1, i + 2)];
    for (let s = 0; s < per; s++) {
      const t = s / per, t2 = t * t, t3 = t2 * t;
      out.push([0, 1].map((k) => 0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2 + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3)));
    }
  }
  out.push(pts[pts.length - 1].slice());
  return out;
}

/* ======================================================================
   Die sechs Gegenden. Koordinaten in Weltpixeln (960×540), Blick schräg von vorn.
   steps: Geländestufen. Oberhalb der Kante (edge) liegt die höhere Ebene, darunter die Stirnseite (h Pixel hoch).
   kind: mauer (Trockenmauer), fels (Felsabbruch), gras (steile Böschung).
   ====================================================================== */
const sm = (t) => { t = clamp(t); return t * t * (3 - 2 * t); };
const DEFS = {
  hochtal: {
    // Talboden links mit Bach, das Dorf steigt nach rechts über eine Mauerterrasse zu einem Felsrücken an
    horizon: (x) => 357 + Math.sin(x * 0.007) * 4 + N1.fbm(x * 0.013, 4, 3) * 9 - sm((x - 520) / 380) * 62,
    plaza: [452, 432],
    steps: [
      { x0: 170, x1: 600, kind: 'mauer', edge: (x) => 458 + Math.sin(x * 0.02) * 2, h: (x) => 22 * tap(x, 170, 1600, 26) * (1 - sm((x - 560) / 40)) },
      { x0: 545, x1: 965, kind: 'fels', edge: (x) => 456 - sm((x - 545) / 420) * 92 + N2.fbm(x * 0.03, 3, 2) * 4, h: (x) => 22 * sm((x - 545) / 50) + sm((x - 600) / 300) * 26 + N3.noise(x * 0.05, 2) * 4 },
      { x0: 640, x1: 965, kind: 'mauer', edge: (x) => 394 - sm((x - 640) / 320) * 62, h: (x) => 18 * tap(x, 640, 1600, 30) },
      { x0: 0, x1: 260, kind: 'gras', edge: (x) => 404 - (260 - x) * 0.05, h: (x) => 14 * tap(x, -400, 260, 50) },
    ],
    streams: [{ pts: [[300, 360], [312, 380], [292, 404], [306, 430], [286, 452], [262, 476], [272, 506], [248, 548]], w0: 3, w1: 9 }],
    roads: [
      { id: 'haupt', pts: [[444, 548], [446, 500], [450, 466], [452, 432]], built: true, w: 1 },
      { id: 'ost', pts: [[452, 432], [540, 428], [610, 418], [680, 400], [760, 372], [840, 346], [940, 322]], w: 0.9 },
      { id: 'west', pts: [[452, 432], [380, 430], [300, 428], [200, 424], [60, 414]], w: 0.9 },
      { id: 'nord', pts: [[452, 432], [458, 408], [462, 384], [466, 366]], w: 0.7 },
      { id: 'suedost', pts: [[446, 500], [560, 498], [680, 520], [760, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[446, 500], [370, 506], [310, 548]], w: 0.8 },
    ],
    forests: [{ x0: 800, x1: 965, top: (x) => 0, bottom: (x) => 394 - sm((x - 640) / 320) * 62 - 20, dense: 1 }],
    trees: [[118, 474, 70], [870, 470, 56], [212, 396, 48], [610, 370, 44], [58, 522, 84]],
    lanterns: [[456, 532], [436, 506], [460, 478], [436, 446], [500, 430], [470, 404]],
  },
  seeufer: {
    // offenes Ufer in der Mitte, links und rechts steigen Hänge mit Terrassen an
    horizon: (x) => 368 + Math.sin(x * 0.006 + 1) * 3 + N2.fbm(x * 0.015, 4, 3) * 5 - sm((260 - x) / 260) * 46 - sm((x - 700) / 260) * 52,
    plaza: [488, 466],
    steps: [
      { x0: 0, x1: 380, kind: 'gras', edge: (x) => 470 - sm((380 - x) / 380) * 60, h: (x) => 24 * tap(x, -600, 380, 70) },
      { x0: 0, x1: 300, kind: 'mauer', edge: (x) => 404 - sm((300 - x) / 300) * 44, h: (x) => 16 * tap(x, -600, 300, 50) },
      { x0: 600, x1: 965, kind: 'gras', edge: (x) => 474 - sm((x - 600) / 365) * 66, h: (x) => 26 * tap(x, 600, 1600, 70) },
      { x0: 680, x1: 965, kind: 'mauer', edge: (x) => 410 - sm((x - 680) / 285) * 46, h: (x) => 16 * tap(x, 680, 1600, 50) },
    ],
    streams: [{ pts: [[560, 548], [574, 516], [552, 488], [570, 460], [548, 432], [562, 404], [546, 382], [552, 370]], w0: 9, w1: 4, toLake: true }],
    roads: [
      { id: 'haupt', pts: [[480, 548], [484, 506], [488, 466]], built: true, w: 1 },
      { id: 'ost', pts: [[488, 466], [600, 460], [680, 446], [760, 420], [850, 392], [940, 372]], w: 0.9 },
      { id: 'west', pts: [[488, 466], [400, 462], [320, 452], [240, 424], [150, 400], [60, 384]], w: 0.9 },
      { id: 'nord', pts: [[488, 466], [480, 436], [472, 410], [464, 390]], w: 0.7 },
      { id: 'suedost', pts: [[600, 460], [660, 500], [720, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[400, 462], [350, 504], [300, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[96, 486, 62], [890, 500, 60], [380, 404, 40], [640, 400, 42], [40, 530, 80]],
    lanterns: [[492, 532], [470, 508], [496, 484], [468, 470], [536, 466], [480, 434]],
    lake: { y0: 318, y1: 370 },
  },
  klamm: {
    // Wildbach in der Mitte, links und rechts hohe Felsstufen mit Häusern darauf
    horizon: (x) => 362 + N3.fbm(x * 0.02, 4, 3) * 6 - sm((360 - x) / 360) * 52 - sm((x - 600) / 360) * 52,
    plaza: [486, 474],
    steps: [
      { x0: 0, x1: 420, kind: 'fels', edge: (x) => 452 - sm((420 - x) / 420) * 58 + N2.fbm(x * 0.04, 3, 2) * 4, h: (x) => 36 * tap(x, -600, 420, 60) },
      { x0: 580, x1: 965, kind: 'fels', edge: (x) => 452 - sm((x - 580) / 385) * 60 + N2.fbm(x * 0.04 + 5, 3, 2) * 4, h: (x) => 36 * tap(x, 580, 1600, 60) },
      { x0: 0, x1: 330, kind: 'mauer', edge: (x) => 378 - sm((330 - x) / 330) * 40, h: (x) => 16 * tap(x, -600, 330, 40) },
      { x0: 650, x1: 965, kind: 'mauer', edge: (x) => 380 - sm((x - 650) / 315) * 42, h: (x) => 16 * tap(x, 650, 1600, 40) },
    ],
    streams: [{ pts: [[484, 372], [498, 396], [476, 420], [458, 442], [430, 464], [404, 488], [418, 516], [396, 548]], w0: 5, w1: 12 }],
    roads: [
      { id: 'haupt', pts: [[520, 548], [516, 510], [486, 474]], built: true, w: 1 },
      { id: 'ost', pts: [[486, 474], [560, 466], [640, 444], [720, 414], [820, 390], [940, 376]], w: 0.9 },
      { id: 'west', pts: [[486, 474], [420, 462], [340, 436], [260, 410], [160, 392], [60, 380]], w: 0.9 },
      { id: 'nord', pts: [[486, 474], [520, 446], [534, 418], [544, 392]], w: 0.7 },
      { id: 'suedost', pts: [[560, 466], [640, 506], [700, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[420, 462], [360, 506], [300, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[110, 500, 54], [860, 500, 56], [210, 372, 34], [760, 370, 36], [52, 532, 70]],
    lanterns: [[516, 532], [512, 506], [496, 488], [474, 480], [540, 470], [524, 440]],
  },
  heide: {
    // sanft gewellte Hügel: Böschungen und eine Trockenmauer, die sich um den Hügel zieht
    horizon: (x) => 350 + Math.sin(x * 0.011) * 7 + Math.sin(x * 0.004 + 2) * 5 + N1.fbm(x * 0.012, 4, 3) * 6 - sm((x - 560) / 400) * 30,
    plaza: [470, 468],
    steps: [
      { x0: 160, x1: 820, kind: 'gras', edge: (x) => 452 - Math.sin(clamp((x - 160) / 660) * Math.PI) * 26, h: (x) => 22 * tap(x, 160, 820, 90) },
      { x0: 300, x1: 700, kind: 'mauer', edge: (x) => 402 - Math.sin(clamp((x - 300) / 400) * Math.PI) * 18, h: (x) => 14 * tap(x, 300, 700, 50) },
      { x0: 700, x1: 965, kind: 'gras', edge: (x) => 490 - sm((x - 700) / 265) * 46, h: (x) => 22 * tap(x, 700, 1600, 70) },
    ],
    streams: [{ pts: [[132, 352], [150, 376], [130, 402], [158, 430], [140, 460], [176, 492], [158, 520], [186, 548]], w0: 3, w1: 8 }],
    roads: [
      { id: 'haupt', pts: [[464, 548], [466, 506], [470, 468]], built: true, w: 1 },
      { id: 'ost', pts: [[470, 468], [570, 462], [670, 446], [770, 420], [860, 400], [940, 384]], w: 0.9 },
      { id: 'west', pts: [[470, 468], [380, 462], [290, 456], [190, 450], [60, 440]], w: 0.9 },
      { id: 'nord', pts: [[470, 468], [474, 436], [478, 404], [482, 374]], w: 0.7 },
      { id: 'suedost', pts: [[570, 462], [640, 504], [700, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 456], [262, 500], [240, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[90, 486, 56], [900, 500, 54], [250, 400, 40], [700, 386, 42], [40, 530, 70]],
    lanterns: [[468, 532], [450, 508], [474, 486], [448, 472], [516, 468], [478, 438]],
    birch: true,
  },
  urwald: {
    // bemooste Felsstufen zwischen Baumriesen, oben ein zweites Plateau
    horizon: (x) => 368 + Math.sin(x * 0.009) * 5 + N2.fbm(x * 0.016, 4, 3) * 8 - sm((x - 560) / 400) * 40,
    plaza: [472, 474],
    steps: [
      { x0: 220, x1: 760, kind: 'fels', edge: (x) => 444 + Math.sin(x * 0.015) * 4, h: (x) => 24 * tap(x, 220, 760, 40) },
      { x0: 620, x1: 965, kind: 'fels', edge: (x) => 490 - sm((x - 620) / 345) * 72, h: (x) => 30 * tap(x, 620, 1600, 70) },
      { x0: 330, x1: 640, kind: 'fels', edge: (x) => 394 + Math.sin(x * 0.02) * 3, h: (x) => 16 * tap(x, 330, 640, 36) },
      { x0: 0, x1: 225, kind: 'gras', edge: (x) => 446 - (225 - x) * 0.12, h: (x) => 16 * tap(x, -400, 225, 50) },
    ],
    streams: [{ pts: [[600, 372], [612, 392], [594, 414], [610, 440], [588, 466], [566, 490], [580, 516], [560, 548]], w0: 3, w1: 9 }],
    roads: [
      { id: 'haupt', pts: [[466, 548], [468, 510], [472, 474]], built: true, w: 1 },
      { id: 'ost', pts: [[472, 474], [560, 470], [660, 456], [760, 428], [860, 404], [940, 388]], w: 0.9 },
      { id: 'west', pts: [[472, 474], [390, 470], [290, 460], [180, 444], [60, 430]], w: 0.9 },
      { id: 'nord', pts: [[472, 474], [462, 440], [454, 410], [450, 384]], w: 0.7 },
      { id: 'suedost', pts: [[660, 456], [700, 502], [740, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 460], [262, 504], [236, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[110, 490, 74], [880, 500, 70], [240, 404, 50], [720, 392, 50], [44, 530, 86]],
    lanterns: [[470, 532], [452, 508], [476, 488], [450, 478], [516, 474], [466, 446]],
    giant: true,
  },
  fjord: {
    // Terrassen über der Klippe, links ein hoher Felsabsatz, rechts Mauerstufen zum Klippenrand
    horizon: (x) => 360 + Math.sin(x * 0.008) * 4 + N3.fbm(x * 0.014, 4, 3) * 6 - sm((300 - x) / 300) * 40,
    plaza: [470, 470],
    steps: [
      { x0: 0, x1: 380, kind: 'fels', edge: (x) => 456 - sm((380 - x) / 380) * 56 + N2.fbm(x * 0.04, 3, 2) * 3, h: (x) => 34 * tap(x, -600, 380, 70) },
      { x0: 300, x1: 840, kind: 'fels', edge: (x) => 418 + Math.sin(x * 0.012) * 3, h: (x) => 22 * tap(x, 300, 840, 40) },
      { x0: 620, x1: 965, kind: 'mauer', edge: (x) => 486 - sm((x - 620) / 345) * 30, h: (x) => 16 * tap(x, 620, 1600, 40) },
    ],
    streams: [{ pts: [[230, 330], [246, 352], [224, 376], [242, 400], [220, 426], [196, 452], [212, 486], [188, 520], [200, 548]], w0: 3, w1: 8 }],
    roads: [
      { id: 'haupt', pts: [[462, 548], [466, 508], [470, 470]], built: true, w: 1 },
      { id: 'ost', pts: [[470, 470], [570, 464], [670, 456], [780, 446], [940, 430]], w: 0.9 },
      { id: 'west', pts: [[470, 470], [380, 462], [300, 440], [220, 410], [130, 388], [40, 376]], w: 0.9 },
      { id: 'nord', pts: [[470, 470], [482, 442], [492, 416], [500, 392]], w: 0.7 },
      { id: 'suedost', pts: [[670, 456], [710, 502], [750, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[380, 462], [350, 504], [320, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[110, 500, 58], [890, 506, 60], [620, 398, 40], [760, 400, 40], [46, 532, 76]],
    lanterns: [[468, 532], [450, 508], [476, 488], [446, 476], [512, 470], [490, 440]],
    sea: true,
  },
  // ───── Reserve-Gegenden (Dez. 2026) ─────
  moor: {
    // flach und feucht: niedrige Böschungen, zwei Bäche, die sich durch das Moor ziehen
    horizon: (x) => 374 + Math.sin(x * 0.005) * 3 + N1.fbm(x * 0.012, 4, 3) * 4 - sm((x - 640) / 320) * 16,
    plaza: [476, 472],
    steps: [
      { x0: 180, x1: 780, kind: 'gras', edge: (x) => 448 + Math.sin(x * 0.013) * 4, h: (x) => 12 * tap(x, 180, 780, 80) },
      { x0: 620, x1: 965, kind: 'mauer', edge: (x) => 494 - sm((x - 620) / 345) * 36, h: (x) => 14 * tap(x, 620, 1600, 60) },
    ],
    streams: [
      { pts: [[150, 378], [170, 402], [140, 430], [168, 462], [146, 494], [170, 520], [150, 548]], w0: 4, w1: 9 },
      { pts: [[780, 380], [762, 408], [786, 438], [764, 466], [790, 500], [772, 548]], w0: 3, w1: 7 },
    ],
    roads: [
      { id: 'haupt', pts: [[470, 548], [472, 508], [476, 472]], built: true, w: 1 },
      { id: 'ost', pts: [[476, 472], [570, 466], [670, 452], [770, 430], [860, 410], [940, 396]], w: 0.9 },
      { id: 'west', pts: [[476, 472], [386, 466], [296, 458], [196, 450], [60, 442]], w: 0.9 },
      { id: 'nord', pts: [[476, 472], [480, 440], [484, 410], [486, 384]], w: 0.7 },
      { id: 'suedost', pts: [[570, 466], [640, 506], [700, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[296, 458], [268, 502], [244, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[92, 490, 50], [892, 500, 48], [260, 410, 36], [700, 398, 38], [42, 532, 64]],
    lanterns: [[474, 532], [456, 508], [480, 488], [454, 476], [522, 472], [484, 442]],
    birch: true,
  },
  kueste: {
    // Dünen links und rechts, in der Mitte die Senke mit dem Dorf; ein Priel läuft zum Meer
    horizon: (x) => 352 + Math.sin(x * 0.009) * 4 + N2.fbm(x * 0.012, 4, 3) * 5,
    plaza: [470, 470],
    steps: [
      { x0: 0, x1: 400, kind: 'gras', edge: (x) => 462 - sm((400 - x) / 400) * 40, h: (x) => 20 * tap(x, -600, 400, 70) },
      { x0: 560, x1: 965, kind: 'gras', edge: (x) => 468 - sm((x - 560) / 405) * 44, h: (x) => 20 * tap(x, 560, 1600, 70) },
      { x0: 300, x1: 700, kind: 'mauer', edge: (x) => 404 - Math.sin(clamp((x - 300) / 400) * Math.PI) * 10, h: (x) => 12 * tap(x, 300, 700, 50) },
    ],
    streams: [{ pts: [[820, 360], [806, 388], [828, 414], [808, 444], [830, 476], [812, 510], [826, 548]], w0: 3, w1: 8 }],
    roads: [
      { id: 'haupt', pts: [[464, 548], [466, 508], [470, 470]], built: true, w: 1 },
      { id: 'ost', pts: [[470, 470], [570, 464], [670, 450], [770, 428], [860, 408], [940, 392]], w: 0.9 },
      { id: 'west', pts: [[470, 470], [380, 464], [290, 452], [190, 436], [60, 420]], w: 0.9 },
      { id: 'nord', pts: [[470, 470], [474, 438], [478, 406], [482, 376]], w: 0.7 },
      { id: 'suedost', pts: [[570, 464], [640, 506], [700, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 452], [262, 500], [240, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[100, 494, 44], [900, 504, 46], [260, 404, 30], [680, 392, 32], [40, 532, 58]],
    lanterns: [[468, 532], [450, 508], [474, 486], [448, 474], [516, 470], [478, 440]],
    sea: true,
  },
  aue: {
    // breiter Fluss links, das Dorf auf dem flachen Ufer, rechts steigt es sanft an
    horizon: (x) => 366 + Math.sin(x * 0.006) * 4 + N1.fbm(x * 0.012, 4, 3) * 5 - sm((x - 600) / 360) * 24,
    plaza: [500, 470],
    steps: [
      { x0: 430, x1: 965, kind: 'gras', edge: (x) => 474 - sm((x - 430) / 535) * 52, h: (x) => 18 * tap(x, 430, 1600, 60) },
      { x0: 650, x1: 965, kind: 'mauer', edge: (x) => 414 - sm((x - 650) / 315) * 40, h: (x) => 14 * tap(x, 650, 1600, 40) },
    ],
    streams: [{ pts: [[300, 370], [318, 396], [296, 426], [262, 458], [236, 492], [250, 520], [226, 548]], w0: 7, w1: 20 }],
    roads: [
      { id: 'haupt', pts: [[494, 548], [496, 508], [500, 470]], built: true, w: 1 },
      { id: 'ost', pts: [[500, 470], [590, 462], [680, 444], [770, 418], [860, 396], [940, 382]], w: 0.9 },
      { id: 'west', pts: [[500, 470], [410, 466], [320, 460], [210, 452], [60, 444]], w: 0.9 },
      { id: 'nord', pts: [[500, 470], [494, 440], [488, 412], [484, 388]], w: 0.7 },
      { id: 'suedost', pts: [[590, 462], [650, 506], [700, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[410, 466], [380, 506], [356, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[150, 496, 64], [880, 500, 56], [400, 410, 40], [700, 392, 42], [60, 530, 74]],
    lanterns: [[498, 532], [480, 508], [504, 488], [476, 474], [546, 470], [494, 440]],
  },
  weinhang: {
    // nach rechts steigt der Hang mit Mauerterrassen an, links fließt ein Bach ins Tal
    horizon: (x) => 362 + N1.fbm(x * 0.013, 4, 3) * 6 - sm((x - 480) / 420) * 84,
    plaza: [452, 472],
    steps: [
      { x0: 520, x1: 965, kind: 'mauer', edge: (x) => 480 - sm((x - 520) / 445) * 54, h: (x) => 16 * tap(x, 520, 1600, 40) },
      { x0: 620, x1: 965, kind: 'mauer', edge: (x) => 426 - sm((x - 620) / 345) * 56, h: (x) => 16 * tap(x, 620, 1600, 40) },
      { x0: 0, x1: 260, kind: 'gras', edge: (x) => 422 - (260 - x) * 0.05, h: (x) => 12 * tap(x, -400, 260, 50) },
    ],
    streams: [{ pts: [[160, 372], [176, 398], [152, 426], [176, 456], [150, 488], [172, 520], [150, 548]], w0: 3, w1: 8 }],
    roads: [
      { id: 'haupt', pts: [[446, 548], [448, 508], [452, 472]], built: true, w: 1 },
      { id: 'ost', pts: [[452, 472], [540, 466], [630, 446], [720, 414], [820, 382], [940, 352]], w: 0.9 },
      { id: 'west', pts: [[452, 472], [370, 468], [290, 460], [190, 452], [60, 446]], w: 0.9 },
      { id: 'nord', pts: [[452, 472], [456, 440], [460, 410], [464, 382]], w: 0.7 },
      { id: 'suedost', pts: [[540, 466], [610, 506], [660, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 460], [266, 502], [244, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[96, 490, 56], [900, 476, 40], [250, 406, 40], [560, 400, 34], [44, 530, 72]],
    lanterns: [[450, 532], [432, 508], [456, 488], [430, 476], [498, 472], [460, 442]],
  },
  kalk: {
    // helle Kalkstufen links und rechts, in der Mitte der Weg und ein Bach
    horizon: (x) => 360 + N3.fbm(x * 0.02, 4, 3) * 6 - sm((360 - x) / 360) * 44 - sm((x - 600) / 360) * 44,
    plaza: [482, 474],
    steps: [
      { x0: 0, x1: 410, kind: 'fels', edge: (x) => 456 - sm((410 - x) / 410) * 50 + N2.fbm(x * 0.04, 3, 2) * 3, h: (x) => 30 * tap(x, -600, 410, 60) },
      { x0: 590, x1: 965, kind: 'fels', edge: (x) => 456 - sm((x - 590) / 375) * 52 + N2.fbm(x * 0.04 + 5, 3, 2) * 3, h: (x) => 30 * tap(x, 590, 1600, 60) },
      { x0: 650, x1: 965, kind: 'mauer', edge: (x) => 388 - sm((x - 650) / 315) * 36, h: (x) => 14 * tap(x, 650, 1600, 40) },
    ],
    streams: [{ pts: [[500, 372], [512, 396], [492, 420], [470, 444], [444, 466], [420, 490], [432, 518], [412, 548]], w0: 4, w1: 10 }],
    roads: [
      { id: 'haupt', pts: [[520, 548], [516, 510], [482, 474]], built: true, w: 1 },
      { id: 'ost', pts: [[482, 474], [560, 466], [640, 446], [720, 418], [820, 394], [940, 380]], w: 0.9 },
      { id: 'west', pts: [[482, 474], [416, 462], [340, 440], [260, 416], [160, 398], [60, 386]], w: 0.9 },
      { id: 'nord', pts: [[482, 474], [516, 446], [530, 418], [540, 392]], w: 0.7 },
      { id: 'suedost', pts: [[560, 466], [640, 506], [700, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[416, 462], [360, 506], [300, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[110, 500, 50], [860, 500, 52], [220, 380, 32], [760, 372, 34], [50, 532, 66]],
    lanterns: [[516, 532], [512, 506], [494, 488], [470, 480], [536, 470], [520, 440]],
  },
  birken: {
    // sanfte Wiesenwellen, ein Bach rechts, Birken ringsum
    horizon: (x) => 356 + Math.sin(x * 0.01) * 6 + N2.fbm(x * 0.012, 4, 3) * 6 - sm((x - 580) / 380) * 22,
    plaza: [466, 470],
    steps: [
      { x0: 140, x1: 800, kind: 'gras', edge: (x) => 454 - Math.sin(clamp((x - 140) / 660) * Math.PI) * 22, h: (x) => 20 * tap(x, 140, 800, 90) },
      { x0: 680, x1: 965, kind: 'gras', edge: (x) => 492 - sm((x - 680) / 285) * 44, h: (x) => 20 * tap(x, 680, 1600, 70) },
    ],
    streams: [{ pts: [[740, 360], [726, 386], [748, 412], [726, 440], [750, 470], [730, 504], [748, 548]], w0: 3, w1: 8 }],
    roads: [
      { id: 'haupt', pts: [[460, 548], [462, 506], [466, 470]], built: true, w: 1 },
      { id: 'ost', pts: [[466, 470], [566, 464], [666, 448], [766, 424], [860, 404], [940, 390]], w: 0.9 },
      { id: 'west', pts: [[466, 470], [376, 464], [286, 458], [186, 452], [60, 444]], w: 0.9 },
      { id: 'nord', pts: [[466, 470], [470, 438], [474, 408], [478, 378]], w: 0.7 },
      { id: 'suedost', pts: [[566, 464], [630, 504], [680, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[286, 458], [258, 502], [236, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[90, 488, 58], [902, 500, 52], [250, 402, 40], [640, 390, 40], [40, 530, 72]],
    lanterns: [[464, 532], [446, 508], [470, 486], [444, 474], [512, 470], [474, 440]],
    birch: true,
  },
  alm: {
    // weite Bergwiese, eine Geländekante quer, rechts ein zweiter Wiesenbuckel
    horizon: (x) => 348 + Math.sin(x * 0.007) * 5 + N1.fbm(x * 0.012, 4, 3) * 5 - sm((x - 600) / 360) * 20,
    plaza: [468, 474],
    steps: [
      { x0: 120, x1: 820, kind: 'gras', edge: (x) => 452 + Math.sin(x * 0.009) * 6, h: (x) => 14 * tap(x, 120, 820, 90) },
      { x0: 560, x1: 965, kind: 'gras', edge: (x) => 410 - sm((x - 560) / 405) * 40, h: (x) => 16 * tap(x, 560, 1600, 60) },
    ],
    streams: [{ pts: [[700, 360], [688, 386], [710, 412], [690, 440], [714, 470], [694, 500], [712, 548]], w0: 3, w1: 7 }],
    roads: [
      { id: 'haupt', pts: [[462, 548], [464, 508], [468, 474]], built: true, w: 1 },
      { id: 'ost', pts: [[468, 474], [566, 466], [660, 448], [760, 422], [860, 402], [940, 388]], w: 0.9 },
      { id: 'west', pts: [[468, 474], [380, 468], [290, 460], [190, 452], [60, 444]], w: 0.9 },
      { id: 'nord', pts: [[468, 474], [472, 440], [476, 408], [480, 376]], w: 0.7 },
      { id: 'suedost', pts: [[566, 466], [630, 506], [680, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 460], [262, 502], [240, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[96, 490, 60], [900, 500, 58], [240, 400, 42], [620, 392, 40], [42, 532, 78]],
    lanterns: [[466, 532], [448, 508], [472, 488], [446, 478], [514, 474], [476, 444]],
  },
  flussstadt: {
    // vorn das eigene Viertel auf Mauerstufen, dahinter der große Fluss, drüben die Stadt
    horizon: (x) => 370 + Math.sin(x * 0.004) * 2,
    plaza: [470, 478],
    steps: [
      { x0: 200, x1: 780, kind: 'mauer', edge: (x) => 442 + Math.sin(x * 0.01) * 2, h: (x) => 16 * tap(x, 200, 780, 40) },
      { x0: 0, x1: 300, kind: 'mauer', edge: (x) => 472 - (300 - x) * 0.06, h: (x) => 14 * tap(x, -600, 300, 50) },
      { x0: 640, x1: 965, kind: 'mauer', edge: (x) => 478 - sm((x - 640) / 325) * 30, h: (x) => 14 * tap(x, 640, 1600, 40) },
    ],
    streams: [{ pts: [[640, 548], [652, 516], [632, 488], [650, 460], [630, 432], [644, 406], [636, 374]], w0: 7, w1: 4, toLake: true }],
    roads: [
      { id: 'haupt', pts: [[464, 548], [466, 510], [470, 478]], built: true, w: 1 },
      { id: 'ost', pts: [[470, 478], [570, 472], [670, 462], [770, 448], [860, 436], [940, 428]], w: 0.9 },
      { id: 'west', pts: [[470, 478], [380, 474], [290, 466], [190, 456], [60, 446]], w: 0.9 },
      { id: 'nord', pts: [[470, 478], [474, 448], [478, 418], [482, 386]], w: 0.7 },
      { id: 'suedost', pts: [[570, 472], [610, 510], [640, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 466], [262, 506], [240, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[96, 494, 50], [900, 504, 50], [300, 414, 34], [720, 412, 34], [42, 534, 62]],
    lanterns: [[468, 532], [450, 510], [474, 492], [448, 482], [518, 478], [478, 448], [380, 472], [570, 472]],
    lake: { y0: 320, y1: 370 },
  },
  hafen: {
    // Kaimauer quer über das Bild, darüber das Hafenviertel, unten rechts ein Wiesenhang
    horizon: (x) => 362 + Math.sin(x * 0.006) * 2,
    plaza: [470, 476],
    steps: [
      { x0: 0, x1: 965, kind: 'mauer', edge: (x) => 412 + Math.sin(x * 0.008) * 3, h: (x) => 16 * tap(x, -600, 1600, 60) },
      { x0: 0, x1: 340, kind: 'mauer', edge: (x) => 472 - sm((340 - x) / 340) * 28, h: (x) => 14 * tap(x, -600, 340, 50) },
      { x0: 620, x1: 965, kind: 'gras', edge: (x) => 486 - sm((x - 620) / 345) * 38, h: (x) => 18 * tap(x, 620, 1600, 70) },
    ],
    streams: [{ pts: [[180, 548], [192, 516], [172, 488], [190, 460], [170, 434], [184, 404], [176, 366]], w0: 6, w1: 3, toLake: true }],
    roads: [
      { id: 'haupt', pts: [[464, 548], [466, 510], [470, 476]], built: true, w: 1 },
      { id: 'ost', pts: [[470, 476], [570, 470], [670, 460], [770, 444], [860, 432], [940, 424]], w: 0.9 },
      { id: 'west', pts: [[470, 476], [380, 472], [290, 464], [190, 454], [60, 444]], w: 0.9 },
      { id: 'nord', pts: [[470, 476], [474, 446], [478, 414], [482, 378]], w: 0.7 },
      { id: 'suedost', pts: [[570, 470], [610, 510], [640, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 464], [262, 506], [240, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[100, 500, 46], [900, 506, 50], [330, 410, 30], [700, 406, 32], [44, 534, 60]],
    lanterns: [[468, 532], [450, 510], [474, 492], [448, 480], [518, 476], [478, 446], [380, 470], [570, 470]],
    sea: true,
  },
  insel: {
    // Terrassen aus Lavagestein über einer Bucht; rechts ein Hang mit Agaven
    horizon: (x) => 356 + Math.sin(x * 0.008) * 3 + N2.fbm(x * 0.012, 7, 3) * 4,
    plaza: [470, 474],
    steps: [
      { x0: 120, x1: 840, kind: 'mauer', edge: (x) => 408 + Math.sin(x * 0.009) * 4, h: (x) => 14 * tap(x, 120, 840, 50) },
      { x0: 0, x1: 360, kind: 'fels', edge: (x) => 466 - sm((360 - x) / 360) * 30, h: (x) => 17 * tap(x, -600, 360, 60) },
      { x0: 600, x1: 965, kind: 'mauer', edge: (x) => 478 - sm((x - 600) / 365) * 40, h: (x) => 17 * tap(x, 600, 1600, 60) },
    ],
    streams: [{ pts: [[842, 358], [828, 388], [846, 416], [830, 446], [850, 478], [834, 512], [846, 548]], w0: 2.5, w1: 6 }],
    roads: [
      { id: 'haupt', pts: [[464, 548], [466, 510], [470, 474]], built: true, w: 1 },
      { id: 'ost', pts: [[470, 474], [570, 468], [670, 456], [770, 438], [860, 424], [940, 414]], w: 0.9 },
      { id: 'west', pts: [[470, 474], [380, 470], [290, 460], [190, 448], [60, 436]], w: 0.9 },
      { id: 'nord', pts: [[470, 474], [474, 444], [478, 412], [482, 378]], w: 0.7 },
      { id: 'suedost', pts: [[570, 468], [620, 508], [660, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 460], [262, 504], [240, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[92, 500, 62], [124, 506, 48], [902, 508, 64], [262, 404, 40], [690, 400, 44], [716, 403, 34], [40, 536, 74], [936, 540, 70]],
    lanterns: [[468, 532], [450, 510], [474, 490], [448, 478], [518, 474], [478, 444], [380, 470], [570, 468]],
    sea: true, palme: true,
  },
  seestadt: {
    // vier Ebenen übereinander: Uferterrasse, Marktebene, Oberstadt auf dem Fels, dazu ein Hang links
    horizon: (x) => 352 + Math.sin(x * 0.006) * 2,
    plaza: [470, 480],
    steps: [
      { x0: 110, x1: 870, kind: 'mauer', edge: (x) => 502 + Math.sin(x * 0.012) * 2, h: (x) => 14 * tap(x, 110, 870, 40) },
      { x0: 170, x1: 810, kind: 'mauer', edge: (x) => 456 + Math.sin(x * 0.01 + 1) * 2, h: (x) => 16 * tap(x, 170, 810, 40) },
      { x0: 250, x1: 730, kind: 'fels', edge: (x) => 414 + Math.sin(x * 0.014) * 3 + N2.fbm(x * 0.04, 3, 2) * 2, h: (x) => 18 * tap(x, 250, 730, 40) },
      { x0: 0, x1: 230, kind: 'gras', edge: (x) => 470 - (230 - x) * 0.08, h: (x) => 14 * tap(x, -600, 230, 50) },
    ],
    streams: [{ pts: [[880, 548], [892, 516], [872, 488], [888, 460], [870, 430], [882, 400], [876, 354]], w0: 6, w1: 3, toLake: true }],
    roads: [
      { id: 'haupt', pts: [[464, 548], [466, 512], [470, 480]], built: true, w: 1 },
      { id: 'ost', pts: [[470, 480], [570, 474], [670, 462], [770, 446], [860, 432], [940, 424]], w: 0.9 },
      { id: 'west', pts: [[470, 480], [380, 476], [290, 468], [190, 458], [60, 448]], w: 0.9 },
      { id: 'nord', pts: [[470, 480], [474, 448], [478, 412], [482, 370]], w: 0.7 },
      { id: 'suedost', pts: [[570, 474], [610, 512], [640, 548]], w: 0.8 },
      { id: 'suedwest', pts: [[290, 468], [262, 508], [240, 548]], w: 0.8 },
    ],
    forests: [],
    trees: [[90, 494, 50], [912, 506, 50], [300, 404, 30], [700, 400, 30], [40, 534, 62]],
    lanterns: [[468, 532], [450, 512], [474, 494], [448, 484], [518, 480], [478, 450], [380, 476], [570, 474]],
    lake: { y0: 314, y1: 352 },
  },
};

/* ======================================================================
   Abgeleitete Geometrie (Bauplätze, Brücken, Höhen)
   ====================================================================== */
function roadPointAt(pts, t) {
  const seg = []; let total = 0;
  for (let i = 0; i < pts.length - 1; i++) { const l = Math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]); seg.push(l); total += l; }
  let d = t * total;
  for (let i = 0; i < seg.length; i++) {
    if (d <= seg[i] || i === seg.length - 1) { const u = d / seg[i], a = pts[i], b = pts[i + 1]; return { x: a[0] + (b[0] - a[0]) * u, y: a[1] + (b[1] - a[1]) * u, dx: (b[0] - a[0]) / seg[i], dy: (b[1] - a[1]) / seg[i] }; }
    d -= seg[i];
  }
  return null;
}
export const roadPoint = roadPointAt;
export function distSeg(px, py, ax, ay, bx, by) { const dx = bx - ax, dy = by - ay, l = dx * dx + dy * dy, t = l ? clamp(((px - ax) * dx + (py - ay) * dy) / l) : 0; return Math.hypot(px - ax - dx * t, py - ay - dy * t); }
export function distPoly(x, y, pts) { let d = 1e9; for (let i = 0; i < pts.length - 1; i++) d = Math.min(d, distSeg(x, y, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1])); return d; }

// Bauplätze im Umland links und rechts des Dorfes (73–80): je Seite zwei mittlere (schon im Dorf) und zwei kleine (ab Marktflecken).
// Nummern und Größen sind fest (passend zum Server), die Lage ergibt sich aus dem Gelände der Gegend.
const SEITE_PLAETZE = { links: [[73, 'M', 0], [74, 'M', 0], [75, 'S', 1], [76, 'S', 1]], rechts: [[77, 'M', 0], [78, 'M', 0], [79, 'S', 1], [80, 'S', 1]] };
function makeSidePlots(L) {
  const out = [];
  const ok = (x, y, rad) => {
    if (y > 530 || y < L.horizon(x) + 18) return false;
    for (const xx of [x - rad * 0.9, x - rad * 0.4, x, x + rad * 0.5, x + rad * 1.2]) for (const f of L.face(xx)) { if (y > f.top - 6 && y - rad * 0.32 < f.bot + 4) return false; if (y <= f.top - 6 && y > f.top - 10) return false; }
    if (L.inForest(x, y) || L.inForest(x, y - 20)) return false;
    for (const st of L.STREAMS) if (distPoly(x, y, st.pts) < rad * 0.8 + 6) return false;
    for (const [tx, ty, ts] of L.TREES) if (Math.hypot(x - tx, (y - ty) * 1.5) < rad + ts * 0.25) return false;
    for (const r of L.ROADS) if (distPoly(x, y, r.pts) < rad * 0.45 + 4) return false;
    return [...L.PLOTS, ...out].every((p) => Math.hypot((p.x - x) * 0.8, (p.y - y) * 1.6) > p.rad + rad + 4);
  };
  for (const seite of ['links', 'rechts']) {
    const road = L.ROADS.find((r) => r.id === (seite === 'links' ? 'west' : 'ost')), cands = [];
    for (let y = 380; y < 530; y += 6) for (let x = seite === 'links' ? WX0 + 55 : 970; x < (seite === 'links' ? -15 : WX1 - 55); x += 6) cands.push({ x, y, d: (road ? distPoly(x, y, road.pts) : 0) + Math.abs(x - 480) * 0.15 });
    cands.sort((a, b) => a.d - b.d);
    let k = 0;
    for (const c of cands) {
      const def = SEITE_PLAETZE[seite][k]; if (!def) break;
      const [id, size, ab] = def, s = L.depthScale(c.y + L.lift(c.x, c.y) * 0.5), rad = PLOT_RAD[size] * s;
      if (!ok(c.x, c.y, rad)) continue;
      out.push({ id, x: c.x, y: c.y, s, size, rad, road: seite === 'links' ? 'west' : 'ost', shadow: 0, ab, umland: true }); k++;
    }
  }
  return out;
}

export function buildLand(id) {
  const D = DEFS[id] || DEFS.hochtal;
  const L = { id: DEFS[id] ? id : 'hochtal', ...D };
  L.PLAZA = { x: D.plaza[0], y: D.plaza[1] };
  L.ROADS = D.roads.map((r) => ({ ...r, built: !!r.built }));
  // Stufen und Wälder, die am Rand des alten 960er-Bildes enden, laufen in die Ränder links und rechts weiter
  L.STEPS = D.steps.map((st) => ({ ...st, x0: st.x0 <= 5 ? WX0 : st.x0, x1: st.x1 >= 955 ? WX1 : st.x1 }));
  // Stirnseite einer Stufe an Stelle x: [oben, unten] oder null
  L.face = (x) => { const out = []; for (const s of D.steps) { if (x < s.x0 || x > s.x1) continue; const h = s.h(x); if (h < 0.8) continue; const e = s.edge(x); out.push({ s, top: e, bot: e + h, h }); } return out; };
  L.inFace = (x, y, pad = 0) => { for (const f of L.face(x)) if (y >= f.top - pad && y <= f.bot + pad) return f; return null; };
  // Höhe über dem Talgrund (Summe aller Stufen, über deren Kante man steht) – für Größe/Perspektive
  L.lift = (x, y) => { let k = 0; for (const f of L.face(x)) if (y < f.top) k += f.h; return k; };
  // Bäche (dicht abgetastet) mit Breite
  L.STREAMS = D.streams.map((s) => { const pts = spline(s.pts, 8); return { pts, ctrl: s.pts, w: (t) => s.w0 + (s.w1 - s.w0) * t, toLake: !!s.toLake }; });
  // Brücken: wo ein Weg einen Bach kreuzt
  L.BRIDGES = [];
  for (const st of L.STREAMS) for (const r of L.ROADS) {
    for (let i = 0; i < st.pts.length - 1; i++) {
      const [ax, ay] = st.pts[i], [bx, by] = st.pts[i + 1];
      for (let k = 0; k < r.pts.length - 1; k++) {
        const [cx, cy] = r.pts[k], [dx, dy] = r.pts[k + 1];
        const den = (bx - ax) * (dy - cy) - (by - ay) * (dx - cx); if (Math.abs(den) < 1e-6) continue;
        const u = ((cx - ax) * (dy - cy) - (cy - ay) * (dx - cx)) / den, v = ((cx - ax) * (by - ay) - (cy - ay) * (bx - ax)) / den;
        if (u >= 0 && u <= 1 && v >= 0 && v <= 1) {
          const x = ax + (bx - ax) * u, y = ay + (by - ay) * u, t = (i + u) / (st.pts.length - 1);
          if (!L.BRIDGES.some((b) => Math.hypot(b.x - x, b.y - y) < 12)) L.BRIDGES.push({ x: Math.round(x), y: Math.round(y), w: Math.round(st.w(t) + 6), road: r.id, ang: Math.atan2(dy - cy, dx - cx) });
        }
      }
    }
  }
  L.TREES = D.trees;
  L.LANTERNS = D.lanterns;
  L.FORESTS = (D.forests || []).map((f) => ({ ...f, ox0: f.x0, ox1: f.x1, x0: f.x0 <= 5 ? WX0 : f.x0, x1: f.x1 >= 955 ? WX1 : f.x1 }));
  L.inForest = (x, y) => L.FORESTS.some((f) => x >= f.x0 && x <= f.x1 && y >= f.top(x) && y <= f.bottom(x));
  L.onStream = (x, y, pad = 2) => { for (const st of L.STREAMS) { const n = st.pts.length - 1; for (let i = 0; i < n; i++) { const [ax, ay] = st.pts[i], [bx, by] = st.pts[i + 1]; if (Math.abs(ay - y) > 14 && Math.abs(by - y) > 14) continue; if (distSeg(x, y, ax, ay, bx, by) < st.w(i / n) / 2 + pad) return true; } } return false; };
  L.depthScale = (y) => 0.72 + clamp((y - 370) / 170) * 0.55;
  L.PLOTS = makePlots(L);
  // Wege nach Westen und Osten führen weiter ins Umland (erst nach den Bauplätzen, damit deren Lage gleich bleibt)
  for (const r of L.ROADS) {
    const a = r.pts[r.pts.length - 1], b = r.pts[r.pts.length - 2];
    if (!b || (a[0] > 120 && a[0] < 840)) continue;
    const dir = a[0] <= 120 ? -1 : 1, sl = (a[1] - b[1]) / Math.max(1, Math.abs(a[0] - b[0])), ext = r.pts.slice();
    let [x, y] = a;
    while (dir < 0 ? x > WX0 + 8 : x < WX1 - 8) { x += dir * 36; y = clamp(y + sl * 36 * 0.45 + Math.sin(x * 0.02) * 1.5, L.horizon(x) + 16, 528); ext.push([Math.round(x), Math.round(y)]); }
    r.pts = ext;
  }
  L.SEITE = makeSidePlots(L);
  return L;
}

function makePlots(L) {
  const cands = [];
  const ok0 = (x, y, rad) => {
    if (x < 40 || x > 920 || y > 530 || y < L.horizon(x) + 18) return false;
    if (Math.hypot(x - L.PLAZA.x, (y - L.PLAZA.y) * 1.3) < 40) return false;
    // nicht auf einer Stirnseite, Grundfläche nicht über eine Kante hinweg
    for (const xx of [x - rad * 0.9, x - rad * 0.4, x, x + rad * 0.5, x + rad * 1.2]) {
      for (const f of L.face(xx)) { if (y > f.top - 6 && y - rad * 0.32 < f.bot + 4) return false; if (y <= f.top - 6 && y > f.top - 10) return false; }
    }
    if (L.inForest(x, y) || L.inForest(x, y - 20)) return false;
    for (const st of L.STREAMS) if (distPoly(x, y, st.pts) < rad * 0.8 + 6 || distPoly(x + rad * 0.5, y - 8, st.pts) < rad * 0.6) return false;
    for (const [tx, ty, ts] of L.TREES) if (Math.hypot(x - tx, (y - ty) * 1.5) < rad + ts * 0.25) return false;
    for (const r of L.ROADS) if (distPoly(x, y, r.pts) < rad * 0.45 + 4) return false;
    return true;
  };
  for (const road of L.ROADS) {
    const n = Math.round(30 * road.w);
    for (let i = 1; i <= n; i++) for (const side of [-1, 1]) {
      const p = roadPointAt(road.pts, i / (n + 1)); if (!p) continue;
      const s = L.depthScale(p.y + L.lift(p.x, p.y) * 0.5);
      for (const off of [30, 40]) {
        const o = (side < 0 ? off - 4 : off + 4) * s;
        cands.push({ x: Math.round(p.x - p.dy * o * side), y: Math.round(p.y + p.dx * o * side * 0.55 + (side > 0 ? 10 : -4) * s), road: road.id });
      }
    }
  }
  // freie Plätze zwischen den Wegen
  for (let y = 380; y < 530; y += 9) for (let x = 60; x < 910; x += 11) cands.push({ x, y, road: null });
  const dist = (c) => Math.hypot(c.x - L.PLAZA.x, (c.y - L.PLAZA.y) * 1.6) + (c.road ? 0 : 60);
  cands.sort((a, b) => dist(a) - dist(b));
  const plots = [];
  for (const c of cands) {
    if (plots.length >= 23) break;
    const id = plots.length + 1, size = PLOT_SIZES(id), s = L.depthScale(c.y + L.lift(c.x, c.y) * 0.5), rad = PLOT_RAD[size] * s;
    if (!ok0(c.x, c.y, rad)) continue;
    if (!plots.every((p) => Math.hypot((p.x - c.x) * 0.8, (p.y - c.y) * 1.6) > (p.rad + rad))) continue;
    plots.push({ id, x: c.x, y: c.y, s, size, rad, road: c.road || 'feld', shadow: 0 });
  }
  // Danach (Nummern bleiben gleich): Steht die Rückwand zu dicht an einer Geländestufe dahinter, rückt der Platz ein paar Pixel
  // nach vorn – so weit es geht, ohne einem anderen Platz zu nahe zu kommen. Sonst ragt das Haus optisch in die Mauer.
  for (const p of plots) {
    let ziel = p.y;
    for (const xx of [p.x - p.rad * 0.8, p.x, p.x + p.rad * 0.8]) for (const f of L.face(xx)) if (p.y > f.bot && p.y - p.rad * 0.6 < f.bot + 6) ziel = Math.max(ziel, Math.ceil(f.bot + 6 + p.rad * 0.6));
    ziel = Math.min(ziel, p.y + 16, 532);
    for (let y = ziel; y > p.y; y--) {
      if (plots.every((q) => q === p || Math.hypot((q.x - p.x) * 0.8, (q.y - y) * 1.6) > (q.rad + p.rad) * 0.9) && !L.STREAMS.some((st) => distPoly(p.x, y, st.pts) < p.rad * 0.6)) {
        p.y = y; p.s = L.depthScale(y + L.lift(p.x, y) * 0.5); break;
      }
    }
  }
  // Zum Schluss: Das Langhaus (Platz 1) und danach die Häuser direkt dahinter rücken so, dass das große Dach möglichst wenig verdeckt.
  // Die Nummern bleiben gleich, jeder Platz wandert höchstens ein paar Schritte.
  const kasten = (p, gross) => gross ? [p.x - 34 * p.s, p.x + 96 * p.s, p.y - 88 * p.s, p.y] : [p.x - 27 * p.s, p.x + 57 * p.s, p.y - 64 * p.s, p.y];
  const anteil = (r, b) => Math.max(0, Math.min(r[1], b[1]) - Math.max(r[0], b[0])) * Math.max(0, Math.min(r[3], b[3]) - Math.max(r[2], b[2])) / ((b[1] - b[0]) * (b[3] - b[2]));
  const P1 = plots[0], brett = [L.PLAZA.x + 24, L.PLAZA.x + 52, L.PLAZA.y - 30, L.PLAZA.y + 4];
  const kosten = () => { const r = kasten(P1, true); let k = 0; for (const q of plots) if (q !== P1 && q.id <= 9 && q.y < P1.y) k += Math.max(0, anteil(r, kasten(q)) - 0.12) * (q.id === 3 ? 6 : q.id === 2 ? 2 : 1); return k + (P1.y > L.PLAZA.y ? anteil(r, brett) * 1.5 : 0); };
  const frei = (p, x, y, rad) => plots.every((q) => q === p || Math.hypot((q.x - x) * 0.8, (q.y - y) * 1.6) > (q.rad + rad) * 0.94) && ok0(x, y, rad * 0.94);
  if (P1) for (const p of [plots[2], P1, plots[2], plots[1], plots[5], P1]) {
    if (!p) continue;
    const alt = { x: p.x, y: p.y, s: p.s, rad: p.rad }, mx = p === P1 ? 48 : 56, my = p === P1 ? 28 : 28; let best = kosten(), wahl = alt;
    if (best < 0.05) break;
    for (let dy = -my; dy <= my; dy += 4) for (let dx = -mx; dx <= mx; dx += 4) {
      const x = alt.x + dx, y = alt.y + dy, s = L.depthScale(y + L.lift(x, y) * 0.5), rad = alt.rad / alt.s * s; if (!frei(p, x, y, rad)) continue;
      Object.assign(p, { x, y, s, rad }); const k = kosten() + Math.hypot(dx, dy * 1.5) * 0.002; if (k < best - 0.02) { best = k; wahl = { x, y, s, rad }; }
    }
    Object.assign(p, wahl);
  }
  return plots;
}

// welche Gegend gehört zu welchem Dorf (Server legt es fest; ohne Angabe nach Dorfnummer)
export function landFor(village) {
  if (village && LAND_IDS.includes(village.landschaft)) return village.landschaft;
  const n = Number(village?.id) || 1;
  return LAND_IDS[(n - 1) % LAND_IDS.length];
}
