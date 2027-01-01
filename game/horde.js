// Horde-Kämpfe (Scharmützel und Schlachten) im Stil der „Survivors“-Spiele.
// playBattle(opts) → Promise<{ sieg, aufgegeben, kills, stufe, zeit, boss }>
// opts: { titel, text, dauer (Sekunden, 0 = endlos), schwer (1–3), gegner ('wald'|'banditen'|'gruft'|'berg'|'tiere'), ort, heroPlan, helfer: [{name, beruf, look}], meta }
import { koennenMelden, kampfMilde } from './koennen.js?v=2';
import { ITEMS, ITEM, PRAEG, MERKMALE, LEGENDEN, SELTEN, RELIKTE, partnerVon } from './kampf_items.js?v=4';
import { sheetData, SW, SH } from './chars.js?v=24';
import { iconURL } from './kampf_icons.js?v=4';
import { SFX } from './sfx.js?v=1';

const TAU = Math.PI * 2;
const rnd = (a, b) => a + Math.random() * (b - a);
const pick = (a) => a[Math.floor(Math.random() * a.length)];
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const el = (tag, cls, txt) => { const e = document.createElement(tag); if (cls) e.className = cls; if (txt != null) e.textContent = txt; return e; };
const sheetCanvas = (plan) => { const sh = sheetData(plan), cv = document.createElement('canvas'); cv.width = sh.w; cv.height = sh.h; cv.getContext('2d').putImageData(new ImageData(sh.data, sh.w, sh.h), 0, 0); return cv; };
const fmtZeit = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

/* ───────────────────────── Gegner ───────────────────────── */
const ARCH = {
  laeufer: { hp: 14, spd: 30, dmg: 6, r: 6, xp: 1 },
  schnell: { hp: 9, spd: 54, dmg: 5, r: 5, xp: 1 },
  tank: { hp: 70, spd: 21, dmg: 15, r: 9, xp: 4, charge: true },
  schuetze: { hp: 18, spd: 26, dmg: 7, r: 6, xp: 2, shoot: true },
  schwarm: { hp: 5, spd: 48, dmg: 4, r: 4, xp: 1, wobble: true },
};
const H = (o) => ({ skin: '#d49a72', hair: '#2a2018', hairStyle: 'kurz', belt: '#3a2618', boots: '#2a2018', legs: '#3a3028', ...o });
// Spezialgegner: alle 3 Minuten einer, thematisch passend (je Thema zwei, abwechselnd)
const SPEZIAL = {
  wald: [{ name: 'Der Moosvater', fa: 'heiler', col: '#7ab04a', text: 'heilt die Wesen um sich' }, { name: 'Die Dornenhexe', fa: 'beschwoerer', col: '#a0c050', text: 'ruft Schwärme herbei' }],
  banditen: [{ name: 'Der Brandschatzer', fa: 'bomben', col: '#e0702a', text: 'wirft Brandtöpfe' }, { name: 'Der Söldnerhauptmann', fa: 'beschwoerer', col: '#c8a060', text: 'ruft seine Leute' }],
  gruft: [{ name: 'Der Grabrufer', fa: 'beschwoerer', col: '#b8a8ff', text: 'erweckt die Toten' }, { name: 'Der Knochenkoloss', fa: 'spalter', col: '#e0dccc', text: 'zerfällt in Teile, wenn er stürzt' }],
  berg: [{ name: 'Der Frostriese', fa: 'springer', col: '#a8d8ff', text: 'springt auf dich zu' }, { name: 'Der Lawinenbrecher', fa: 'bomben', col: '#d0e8ff', text: 'lässt Felsen und Eis regnen' }],
  wildnis: [{ name: 'Der Alte Keiler', fa: 'springer', col: '#b08a5a', text: 'stürmt mit gewaltigen Sätzen' }, { name: 'Die Wildmutter', fa: 'heiler', col: '#8ac06a', text: 'heilt ihr Rudel' }],
  tiere: [{ name: 'Die Rattenmutter', fa: 'spalter', col: '#c09070', text: 'zerfällt in einen Rattenschwarm' }, { name: 'Die Riesenkröte', fa: 'springer', col: '#7aa050', text: 'springt mit wuchtigen Sätzen' }],
};

const GEGNER = {
  wald: { name: 'Wald', laeufer: ['Moderling', 'blob', '#5a6a3a', '#c8e070'], schnell: ['Wolf', 'vier', '#7a7068', '#e8d070'], tank: ['Keiler', 'vier', '#5a4030', '#f0e0c0'], schuetze: ['Dornspucker', 'blob', '#4a7a3a', '#f08080'], schwarm: ['Krähe', 'vogel', '#2a2a32', '#e0c040'], boss: ['Der Moderkeiler', 'vier', '#4a3a28', '#a0f070'] },
  banditen: { name: 'Söldner', laeufer: ['Söldner', H({ top: '#5a4a48', cape: '#3a2a2a', hat: 'helm', prop: 'schwert' })], schnell: ['Plünderer', H({ top: '#6a3a30', hairStyle: 'wild', prop: 'messer' })], tank: ['Schildträger', H({ top: '#4a4a52', hat: 'helm', vest: '#7a7a82', prop: 'axt' })], schuetze: ['Armbrustschütze', H({ top: '#4a5038', hat: 'kapuze', cape: '#3a4030', prop: 'bogen' })], schwarm: ['Kampfhund', 'vier', '#5a4030', '#e0e0e0'], boss: ['Vogt Kuno', H({ top: '#8a2020', cape: '#a02828', hat: 'helm', prop: 'schwert', beard: 'kurz' })] },
  gruft: { name: 'Gruft', laeufer: ['Knochenmann', H({ skin: '#e0dccc', hair: '#e0dccc', top: '#cfc8b8', legs: '#bfb8a8', boots: '#a8a090', belt: '#8a8070', prop: 'schwert' })], schnell: ['Schatten', 'geist', '#3a3048', '#ff4060'], tank: ['Grabwächter', H({ skin: '#a8a8a0', top: '#6a6a70', hat: 'helm', vest: '#8a8a90', prop: 'axt' })], schuetze: ['Irrlicht', 'geist', '#6a8ad0', '#ffffff'], schwarm: ['Fledermaus', 'vogel', '#3a2a3a', '#ff6060'], boss: ['Die Gruftwächterin', H({ skin: '#c8c8d8', hair: '#e8e8f0', hairStyle: 'lang', top: '#4a3a6a', cape: '#2a2048', prop: 'stab' })] },
  berg: { name: 'Berg', laeufer: ['Eiswicht', 'blob', '#8ab0c8', '#ffffff'], schnell: ['Bergwolf', 'vier', '#c8c8d0', '#80c0ff'], tank: ['Schneebär', 'vier', '#e0e0e8', '#303040'], schuetze: ['Steinwerfer', H({ skin: '#b89878', top: '#6a5a4a', hairStyle: 'wild', beard: 'lang' })], schwarm: ['Eiskrähe', 'vogel', '#6a7a90', '#c0f0ff'], boss: ['Der weiße Bär', 'vier', '#f0f0f8', '#ff4040'] },
  wildnis: { name: 'Wildnis', laeufer: ['Frischling', 'vier', '#6a5040', '#f0e0c0'], schnell: ['Wolf', 'vier', '#7a7068', '#e8d070'], tank: ['Bär', 'vier', '#5a3a28', '#f0d0a0'], schuetze: ['Dornspucker', 'blob', '#4a7a3a', '#f08080'], schwarm: ['Wespe', 'vogel', '#d8b030', '#202020'], boss: ['Der Höhlenbär', 'vier', '#4a3020', '#ffa040'] },
  tiere: { name: 'Tiere', laeufer: ['Riesenratte', 'vier', '#6a5a50', '#ff6060'], schnell: ['Wiesel', 'vier', '#a07040', '#202020'], tank: ['Dachs', 'vier', '#505050', '#f0f0f0'], schuetze: ['Speikröte', 'blob', '#6a7a3a', '#f0c040'], schwarm: ['Ratte', 'vier', '#5a4a40', '#ff8080'], boss: ['Der Rattenkönig', 'vier', '#4a3a30', '#ffd040'] },
};

function monsterSprite(form, c1, c2, size) {
  // 2 Frames nebeneinander, gezeichnet für Blick nach rechts
  const s = size, cv = document.createElement('canvas'); cv.width = s * 2; cv.height = s; const g = cv.getContext('2d');
  const dark = (h, k) => { const n = parseInt(h.slice(1), 16); const r = (n >> 16) & 255, gg = (n >> 8) & 255, b = n & 255; return `rgb(${r * k | 0},${gg * k | 0},${b * k | 0})`; };
  for (let f = 0; f < 2; f++) {
    const ox = f * s, P = (x, y, w, h, c) => { g.fillStyle = c; g.fillRect(ox + Math.round(x), Math.round(y), Math.max(1, Math.round(w)), Math.max(1, Math.round(h))); };
    const u = s / 16;
    if (form === 'blob') {
      const sq = f ? 1 : 0;
      P(3 * u, (6 + sq) * u, 10 * u, (9 - sq) * u, dark(c1, 0.55)); P(4 * u, (5 + sq) * u, 8 * u, (9 - sq) * u, c1); P(5 * u, (6 + sq) * u, 3 * u, 2 * u, dark(c1, 1.25));
      P(6 * u, (8 + sq) * u, 1.5 * u, 1.5 * u, c2); P(9 * u, (8 + sq) * u, 1.5 * u, 1.5 * u, c2); P(5 * u, 14 * u, 2 * u, 2 * u, dark(c1, 0.5)); P(9 * u, 14 * u, 2 * u, 2 * u, dark(c1, 0.5));
    } else if (form === 'vier') {
      const lg = f ? 1 : -1;
      P(2 * u, 6 * u, 11 * u, 6 * u, dark(c1, 0.6)); P(3 * u, 5 * u, 10 * u, 6 * u, c1); P(4 * u, 5 * u, 7 * u, 2 * u, dark(c1, 1.2));
      P(11 * u, 4 * u, 4 * u, 4 * u, c1); P(14 * u, 6 * u, 2 * u, 2 * u, dark(c1, 0.7)); P(13 * u, 5 * u, 1 * u, 1 * u, c2); P(11 * u, 3 * u, 1.5 * u, 1.5 * u, dark(c1, 0.8));
      P((4 + lg) * u, 11 * u, 2 * u, 4 * u, dark(c1, 0.5)); P((10 - lg) * u, 11 * u, 2 * u, 4 * u, dark(c1, 0.5)); P((6 - lg) * u, 11 * u, 2 * u, 4 * u, dark(c1, 0.7)); P((12 + lg) * u, 11 * u, 2 * u, 4 * u, dark(c1, 0.7));
      P(1 * u, 5 * u, 2 * u, 2 * u, dark(c1, 0.8));
    } else if (form === 'vogel') {
      const wy = f ? 3 : 8;
      P(5 * u, 7 * u, 6 * u, 4 * u, c1); P(10 * u, 6 * u, 3 * u, 3 * u, c1); P(13 * u, 7 * u, 2 * u, 1 * u, c2); P(11 * u, 7 * u, 1 * u, 1 * u, c2);
      P(2 * u, wy * u, 6 * u, 2 * u, dark(c1, 0.7)); P(8 * u, (wy - 1) * u, 3 * u, 2 * u, dark(c1, 0.8)); P(3 * u, 9 * u, 2 * u, 2 * u, dark(c1, 0.6));
    } else { // geist
      const wv = f ? 1 : 0;
      P(4 * u, 3 * u, 8 * u, 9 * u, c1); P(3 * u, 5 * u, 10 * u, 6 * u, c1); P(5 * u, 4 * u, 3 * u, 2 * u, dark(c1, 1.4));
      for (let i = 0; i < 4; i++) P((4 + i * 2) * u, (12 + ((i + wv) % 2)) * u, 2 * u, 2 * u, c1);
      P(6 * u, 6 * u, 1.5 * u, 2 * u, c2); P(9 * u, 6 * u, 1.5 * u, 2 * u, c2);
    }
  }
  return cv;
}

/* ───────────────────────── Boden ───────────────────────── */
const BODEN = {
  wald: { g: ['#3e5a2e', '#466636', '#365028', '#52703c'], deko: ['baum', 'busch', 'stein', 'pilz'], dichte: 0.22 },
  fluss: { g: ['#4a6a3a', '#527240', '#42603a', '#5a7a46'], deko: ['schilf', 'stein', 'busch'], dichte: 0.15 },
  berg: { g: ['#d8dde4', '#cdd3dc', '#e4e8ee', '#bfc6d0'], deko: ['fels', 'tanne', 'stein'], dichte: 0.14 },
  ruine: { g: ['#6a6a5a', '#5e5e50', '#76766a', '#585848'], deko: ['mauer', 'stein', 'busch'], dichte: 0.16 },
  hoehle: { g: ['#3a3432', '#423a36', '#34302e', '#4a403a'], deko: ['fels', 'knochen', 'stein'], dichte: 0.12 },
  dorf: { g: ['#5a6a3a', '#627240', '#52623a', '#6a7a46'], deko: ['busch', 'stein', 'zaun'], dichte: 0.1 },
  feuer: { g: ['#3e5a2e', '#466636', '#365028', '#52703c'], deko: ['baum', 'busch', 'stein'], dichte: 0.2 },
};
function groundTile(ort) {
  const B = BODEN[ort] || BODEN.wald, cv = document.createElement('canvas'); cv.width = cv.height = 128; const g = cv.getContext('2d');
  g.fillStyle = B.g[0]; g.fillRect(0, 0, 128, 128);
  for (let i = 0; i < 900; i++) { g.fillStyle = B.g[1 + (i % 3)]; const x = Math.random() * 128 | 0, y = Math.random() * 128 | 0; g.fillRect(x, y, Math.random() < 0.3 ? 2 : 1, 1); }
  for (let i = 0; i < 26; i++) { g.fillStyle = B.g[3]; const x = Math.random() * 124 | 0, y = Math.random() * 124 | 0; g.fillRect(x, y, 1, 3); g.fillRect(x + 2, y + 1, 1, 2); }
  return cv;
}
function dekoSprite(k) {
  const cv = document.createElement('canvas'); cv.width = 24; cv.height = 28; const g = cv.getContext('2d'); const P = (x, y, w, h, c) => { g.fillStyle = c; g.fillRect(x, y, w, h); };
  if (k === 'baum') { P(10, 18, 4, 9, '#4a3420'); P(4, 4, 16, 14, '#2e4a24'); P(6, 2, 12, 4, '#3a5a2c'); P(6, 6, 6, 4, '#4a6a34'); P(3, 10, 18, 6, '#2a4220'); }
  else if (k === 'tanne') { P(11, 20, 2, 7, '#4a3420'); for (let i = 0; i < 5; i++) P(12 - i * 2 - 1, 4 + i * 3, i * 4 + 2, 4, i % 2 ? '#2e4a3a' : '#3a5a44'); P(9, 8, 6, 1, '#e8eef4'); P(7, 14, 10, 1, '#e8eef4'); }
  else if (k === 'busch') { P(5, 16, 14, 9, '#2e4a24'); P(7, 14, 10, 4, '#3a5a2c'); P(8, 17, 3, 2, '#4a6a34'); }
  else if (k === 'stein') { P(8, 20, 9, 6, '#6a6a6a'); P(9, 19, 6, 2, '#8a8a8a'); P(8, 25, 9, 1, '#3a3a3a'); }
  else if (k === 'fels') { P(4, 12, 16, 14, '#6a6870'); P(6, 10, 10, 4, '#88868e'); P(4, 25, 16, 2, '#3a383e'); P(13, 14, 2, 8, '#55535a'); }
  else if (k === 'pilz') { P(11, 22, 2, 4, '#e8dcc0'); P(8, 19, 8, 3, '#b83a2a'); P(10, 19, 1, 1, '#ffffff'); }
  else if (k === 'schilf') { for (let i = 0; i < 4; i++) { P(8 + i * 3, 10 + (i % 2) * 3, 1, 16 - (i % 2) * 3, '#6a8a3a'); P(8 + i * 3, 9 + (i % 2) * 3, 1, 3, '#7a5a30'); } }
  else if (k === 'mauer') { P(2, 14, 20, 12, '#7a7668'); for (let y = 0; y < 3; y++) for (let x = 0; x < 3; x++) P(3 + x * 7 + (y % 2) * 3, 15 + y * 4, 5, 3, '#8a8676'); P(2, 25, 20, 1, '#3a3830'); }
  else if (k === 'knochen') { P(6, 22, 12, 2, '#e0dccc'); P(5, 21, 2, 4, '#e0dccc'); P(17, 21, 2, 4, '#e0dccc'); P(14, 18, 4, 3, '#d8d4c4'); }
  else if (k === 'zaun') { P(2, 16, 20, 2, '#7a5a3a'); P(2, 21, 20, 2, '#7a5a3a'); for (let i = 0; i < 4; i++) P(3 + i * 6, 13, 2, 13, '#6a4a2a'); }
  return cv;
}

/* ───────────────────────── Berufe der Helfer ───────────────────────── */
const HELFER_ART = (beruf = '') => {
  if (/Jäger|Falkner|Pfeil/.test(beruf)) return ['pfeile', 'lässt Pfeile regnen'];
  if (/Schmied|Rüst|Steinmetz|Bergmann|Wache|Söldner|Hauptmann|Metzger/.test(beruf)) return ['schlag', 'schlägt mit voller Wucht zu'];
  if (/Heiler|Kräuter|Alchem|Priester|Mönch|Seher/.test(beruf)) return ['heilen', 'heilt deine Wunden'];
  if (/Holzfäller|Zimmer|Köhler|Wagner/.test(beruf)) return ['aexte', 'wirbelt mit der Axt'];
  if (/Barde|Wirt|Schank|Brauer/.test(beruf)) return ['lied', 'stimmt ein Kampflied an'];
  return ['ruf', 'brüllt einen Schlachtruf'];
};

/* ───────────────────────── Dauerhafte Boni ───────────────────────── */
export function metaBoni(meta = {}) {
  const b = { dmg: 0, cd: 0, speed: 0, crit: 0, magnet: 0, luck: 0, rerolls: 0, xp: 0, hp: 0, regen: 0, armor: 0, projSpd: 0, area: 0, start: {}, quellen: [] };
  const a = meta.attrs || {}, n = (k) => Number(a[k]) || 0;
  b.dmg += n('staerke') * 0.03; b.cd += n('geschick') * 0.02; b.speed += n('geschick') * 0.01; b.crit += n('sinne') * 0.01; b.magnet += n('sinne') * 0.05;
  b.luck += n('charme') * 0.05; b.rerolls += Math.floor(n('charme') / 2); b.xp += n('wissen') * 0.04; b.hp += n('wille') * 6; b.regen += n('wille') * 0.05;
  const AUS = { schwert: ['kurzschwert', 2], dolch: ['wurfmesser', 1], bogen: ['bogen', 2], laterne: ['geisterlaterne', 1], kraeutertasche: ['kraeuterbeutel', 1] };
  for (const it of meta.ausruestung || []) {
    if (AUS[it]) { const [id, lv] = AUS[it]; b.start[id] = Math.max(b.start[id] || 0, lv); b.quellen.push(`${ITEM[id].name} von Anfang an (Stufe ${lv})`); }
    if (it === 'kettenhemd') { b.armor += 3; b.quellen.push('Kettenhemd: +3 Rüstung'); }
    if (it === 'lederwams') { b.armor += 1; b.hp += 10; b.quellen.push('Lederwams: +1 Rüstung, mehr Leben'); }
    if (it === 'dunkler_umhang') { b.speed += 0.06; b.quellen.push('Dunkler Umhang: schneller'); }
    if (it === 'feine_kleidung') { b.luck += 0.2; b.quellen.push('Feine Kleidung: mehr Glück'); }
    if (it === 'seil') { b.magnet += 0.2; }
    if (it === 'dietrich') { b.rerolls += 1; }
    if (it === 'alte_chronik') { b.xp += 0.1; b.quellen.push('Alte Chronik: +10 % Erfahrung'); }
  }
  const ub = Number(meta.uebung) || 0;
  if (ub > 0) { b.dmg += 0.04 * ub; b.hp += 5 * ub; b.cd += 0.015 * ub; b.quellen.push(`Waffenübung (Stufe ${ub}): +${4 * ub} % Schaden, mehr Leben`); }
  const GEAR = { gewoehnlich: 0.005, gut: 0.01, selten: 0.02, meister: 0.035, legendaer: 0.06 };
  const gd = Math.min(0.3, (meta.gear || []).reduce((s2, g) => s2 + (GEAR[g] || 0), 0));
  if (gd > 0) { b.dmg += gd; b.quellen.push(`Deine Ausrüstung: +${Math.round(gd * 100)} % Schaden`); }
  for (const [bau, lv0] of Object.entries(meta.bauten || {})) {
    const lv = Number(lv0) || 1;
    if (bau === 'schmiede') { b.dmg += 0.04 * lv; b.quellen.push(`Schmiede: +${4 * lv} % Schaden`); }
    if (bau === 'wachturm') { b.projSpd += 0.05 * lv; b.crit += 0.01 * lv; b.quellen.push('Wachturm: schärfere Augen'); }
    if (bau === 'langhaus') { b.hp += 5 * lv; }
    if (bau === 'heilerhaus' || bau === 'alchemistenturm') { b.regen += 0.15 * lv; b.quellen.push('Heilkundige im Dorf: Leben regeneriert'); }
    if (bau === 'jagdhuette') { b.projSpd += 0.04 * lv; b.speed += 0.01 * lv; }
    if (bau === 'kaserne') { b.armor += lv; b.quellen.push('Waffenkammer: +Rüstung'); }
    if (bau === 'schrein') { b.luck += 0.1 * lv; b.quellen.push('Schrein: mehr Glück'); }
    if (bau === 'schreibstube') { b.xp += 0.05 * lv; b.quellen.push('Schreibstube: mehr Erfahrung'); }
    if (bau === 'gasthaus') { b.hp += 4 * lv; }
  }
  // Trank der Moorhexe (einmal, für diesen Kampf)
  const tr = meta.trank;
  if (tr) {
    b.dmg += Number(tr.dmg) || 0; b.hp += (Number(tr.hp) || 0) - (Number(tr.hp_minus) || 0); b.speed += Number(tr.speed) || 0; b.cd += Number(tr.cd) || 0;
    b.quellen.push(`${tr.name || 'Trank'} der Moorhexe${tr.neben ? ' (mit Nebenwirkung)' : ''}`);
  }
  return b;
}

/* ───────────────── Pixelziffern (gut lesbar, 3×5) ───────────────── */
const ZIFF = { 0: '111101101101111', 1: '010110010010111', 2: '111001111100111', 3: '111001111001111', 4: '101101111001001', 5: '111100111001111', 6: '111100111101111', 7: '111001010010010', 8: '111101111101111', 9: '111101111001111', '+': '000010111010000' };
function pixelZahl(g, txt, x, y, s, col) {
  const w = txt.length * 4 * s - s, x0 = Math.round(x - w / 2), y0 = Math.round(y);
  for (const pass of [0, 1]) { g.fillStyle = pass ? col : 'rgba(10,6,4,.9)'; let cx = x0; for (const ch of txt) { const m = ZIFF[ch]; if (m) for (let i = 0; i < 15; i++) if (m[i] === '1') { const px = cx + (i % 3) * s, py = y0 + Math.floor(i / 3) * s; if (pass) g.fillRect(px, py, s, s); else g.fillRect(px - 1, py - 1, s + 2, s + 2); } cx += 4 * s; } }
}
// Eingefärbte Kopien der Gegner-Sprites (einmal erzeugt): ctx.filter pro Gegner und Bild ist auf vielen Geräten sehr langsam
const TINT = new WeakMap();
function getoent(cv, art) {
  let m = TINT.get(cv); if (!m) { m = {}; TINT.set(cv, m); }
  if (m[art]) return m[art];
  const c = document.createElement('canvas'); c.width = cv.width; c.height = cv.height; const x = c.getContext('2d');
  x.drawImage(cv, 0, 0); x.globalCompositeOperation = 'source-atop';
  if (art === 'weiss') { x.fillStyle = '#ffffff'; x.fillRect(0, 0, c.width, c.height); }
  else if (art === 'eis') { x.fillStyle = 'rgba(150,215,255,.62)'; x.fillRect(0, 0, c.width, c.height); }
  else { x.fillStyle = 'rgba(120,220,70,.45)'; x.fillRect(0, 0, c.width, c.height); }
  return (m[art] = c);
}
const BILD = {};
function bild(id) { if (BILD[id] !== undefined) return BILD[id]; const u = iconURL(id); if (!u) return (BILD[id] = null); const im = new Image(); im.src = u; return (BILD[id] = im); }

/* ═════════════════════════ Hauptfunktion ═════════════════════════ */
export async function playBattle(opts = {}) {
  const res = await schlachtSpielen(opts);
  if (opts.dauer !== 0 && !res.aufgegeben) koennenMelden('kampf', !!res.sieg);
  return res;
}
// Söldner tragen die Farben ihres Reichs
const TRACHT = { falbenbund: { top: '#c8a050', cape: '#8a6a34', hat: 'stirnband', hatColor: '#e0c070' }, deichbund: { top: '#4a6fb0', cape: '#33507e', hat: 'hut', hatColor: '#d8c890' }, kapitaensrat: { top: '#f0e6cc', cape: '#9a5ab0', hat: 'kopftuch', hatColor: '#9a5ab0' }, freibeuter: { top: '#3a3034', cape: '#7a2430', hat: 'kopftuch', hatColor: '#a8303a' }, moosherz: { top: '#3e6a3a', cape: '#d9a531', hat: 'helm' }, rabenfels: { top: '#3a4a60', cape: '#1e2632', hat: 'kapuze', hatColor: '#26303e' }, salzbund: { top: '#3a9a96', cape: '#245f5e', hat: 'helm' }, ostmark: { top: '#a8403a', cape: '#6a2420', hat: 'helm' }, nebelmoor: { top: '#6a7a3a', cape: '#48542a', hat: 'kapuze', hatColor: '#4a5630' } };
const inFarben = (G, reich) => !TRACHT[reich] ? G : Object.fromEntries(Object.entries(G).map(([k, d]) => [k, Array.isArray(d) && d[1] && typeof d[1] === 'object' && k !== 'boss' ? [d[0], { ...d[1], ...TRACHT[reich] }, ...d.slice(2)] : d]));
function schlachtSpielen(opts = {}) {
  return new Promise((resolve) => {
    const dauer = opts.dauer ?? 180, endlos = !dauer, schwer = opts.schwer || 2, milde = kampfMilde();
    const GS = inFarben(GEGNER[opts.gegner] || GEGNER.wald, opts.eigen), ort = opts.ort || 'wald';
    const meta = metaBoni(opts.meta);

    // ── DOM ──
    const root = el('div', 'hb-root'), cv = el('canvas', 'hb-canvas'), hud = el('div', 'hb-hud');
    const hTop = el('div', 'hb-top'), hZeit = el('span', 'hb-zeit'), hKills = el('span', 'hb-kills'), hLv = el('span', 'hb-lv'), btnPause = el('button', 'hb-pause', 'Ⅱ');
    const xpBar = el('div', 'hb-xp'), xpFill = el('div', 'hb-xpfill'); xpBar.append(xpFill);
    const banner = el('div', 'hb-banner'), ticker = el('div', 'hb-ticker'), bar = el('div', 'hb-bar');
    const hpBar = el('div', 'hb-hp'), hpFill = el('div', 'hb-hpfill'), hpText = el('span', 'hb-hptext'); hpBar.append(hpFill, hpText);
    const mBar = el('div', 'hb-marsch'), mFill = el('div', 'hb-marschfill'); mBar.append(mFill, el('span', 'hb-marschziel', '⚑')); mBar.hidden = opts.modus !== 'marsch';
    const hSerie = el('div', 'hb-serie'), btnTon = el('button', 'hb-pause hb-ton', SFX.an ? '♪' : '✕♪'); btnTon.title = 'Ton an/aus';
    btnTon.onclick = () => { btnTon.textContent = SFX.umschalten() ? '♪' : '✕♪'; };
    // Auto-Level: nimmt beim Aufstieg selbst die seltenste Karte (zum Weiterfarmen ohne Klicken)
    let autoLvl = false; try { autoLvl = localStorage.getItem('mh_autolevel') === '1'; } catch { /* */ }
    const autoBox = el('label', 'hb-auto'), autoCb = document.createElement('input'); autoCb.type = 'checkbox'; autoCb.checked = autoLvl;
    autoBox.title = 'Beim Aufstieg automatisch die seltenste Karte nehmen'; autoBox.append(autoCb, el('span', null, 'Auto-Level'));
    for (const ev of ['pointerdown', 'touchstart', 'mousedown']) autoBox.addEventListener(ev, (e) => e.stopPropagation());
    autoCb.onchange = () => { autoLvl = autoCb.checked; try { localStorage.setItem('mh_autolevel', autoLvl ? '1' : '0'); } catch { /* */ } if (autoLvl) autoWahl(); };
    hTop.append(hLv, hZeit, hKills, autoBox, btnTon, btnPause); hud.append(hSerie); hud.append(xpBar, hTop, hpBar, mBar, banner, ticker, bar);
    const joy = el('div', 'hb-joy'), joyKnob = el('div', 'hb-joyknob'); joy.append(joyKnob); joy.hidden = true;
    const modal = el('div', 'hb-modal'); modal.hidden = true;
    root.append(cv, hud, joy, modal); document.body.append(root);
    const g = cv.getContext('2d');
    // Radien nie negativ/NaN: ein einziger Fehler in draw() würde sonst das Bild einfrieren
    const rr = (v) => (v > 0 ? v : 0);
    const ell = (x, y, a, b, rot, s0, s1) => g.ellipse(x, y, rr(a), rr(b), rot, s0, s1);
    const arcS = (x, y, r, s0, s1, ccw) => g.arc(x, y, rr(r), s0, s1, ccw);
    let VW = 300, VH = 300, S = 2, vignette = null;
    function resize() {
      const w = root.clientWidth || innerWidth, h = root.clientHeight || innerHeight;
      S = Math.max(0.9, Math.min(w, h) / (marsch ? 300 : 350)); VW = Math.ceil(w / S); VH = Math.ceil(h / S); vignette = null;
      cv.width = VW; cv.height = VH; cv.style.width = w + 'px'; cv.style.height = h + 'px'; g.imageSmoothingEnabled = false;
    }
    addEventListener('resize', resize);

    // ── Grafiken ──
    const ground = g.createPattern(groundTile(ort), 'repeat');
    const B = BODEN[ort] || BODEN.wald, deko = Object.fromEntries(B.deko.map((k) => [k, dekoSprite(k)]));
    const heroCv = sheetCanvas(opts.heroPlan || { skin: '#d9a27a', hair: '#6b4528', hairStyle: 'zopf', top: '#6b4a2e', legs: '#4a3e2c', boots: '#3a2a1e', cape: '#3e5a34', belt: '#3a2618', prop: 'bogen' });
    const SPR = {};
    function sprFor(art, boss) {
      const k = art + (boss ? '_b' : ''); if (SPR[k]) return SPR[k];
      const d = GS[art], big = boss ? 30 : art === 'tank' ? 20 : art === 'schwarm' ? 10 : 14;
      if (typeof d[1] === 'object') SPR[k] = { kind: 'mensch', cv: sheetCanvas(d[1]), scale: boss ? 1.6 : art === 'tank' ? 1.25 : 1 };
      else SPR[k] = { kind: 'mon', cv: monsterSprite(d[1], d[2], d[3], big), size: big };
      return SPR[k];
    }

    // ── Zustand ──
    const P = { x: 0, y: 0, fx: 1, fy: 0, hp: 100, maxhp: 100, inv: 0, shield: 0, walk: 0, dir: 2, moving: false, revive: 0 };
    let sogT = 0; const MAGNET_SOG_AB = 8, MAX_ITEMS = 15, TRUHE_MAX = MAX_ITEMS + 3;
    let truheWahl = false; // true, solange die Auswahl aus einer Truhe stammt (volle Ausrüstung, alles ausgebaut)
    let t = 0, kills = 0, lvl = 1, xp = 0, xpNeed = 10, paused = false, over = false, rerolls = 2 + meta.rerolls, bossKilled = false, bossOut = false;
    let nextId = 1, spawnAcc = 0, waveAt = 60, eliteAt = 120, bossAt = dauer ? dauer * 0.8 : 300, quakeT = 6, ghostKills = 0;
    const enemies = [], shots = [], zones = [], summons = [], gems = [], fx = [], texts = [], pickups = [];
    const owned = new Map(); // id → { id, lv, t, st }
    const legends = new Map(); // id → { id, t, st }
    const relics = new Set(); let bellT = 8, ratKills = 0, drumT = 0;
    const queue = []; const spaeter = (d, fn) => queue.push({ at: t + d, fn });
    const hazards = []; let hazardT = 9; const dmgLog = {}; let dmgQuelle = null;
    const RM = (id) => relics.has(id);
    // Spezialitems: Laufzustand
    const SZ = { rage: 0, rageT: 0, seelen: 0, seelenBonus: 0, still: 0, weg: 0, sternT: 6, keilerT: 15, kritT: 0, dyn: 1 };
    let spezialAt = 180, spezialNr = 0;
    const schwerpunkt = opts.schwerpunkt !== undefined ? opts.schwerpunkt : (() => { try { return localStorage.getItem('mh_schwerpunkt') || ''; } catch { return ''; } })();
    const sw = { tag: MERKMALE[schwerpunkt] ? schwerpunkt : '' };
    const gl = (id) => { const o = owned.get(id); return o ? o.lv * SELTEN[o.q || 0].mult : 0; };
    const marsch = opts.modus === 'marsch'; resize(); const KORR = 115, strecke = opts.strecke || Math.max(3000, (dauer || 600) * 26); let fortschritt = 0;
    // Effektive Kampfzeit: im Marsch zählt auch der Fortschritt (wer durchrennt, trifft auf stärkere Gegner)
    const effT = () => marsch ? Math.max(t, (fortschritt / strecke) * (dauer || 600)) : t;
    // Lange Kämpfe (über 15 Min.) steigern die Gegner langsamer, damit das Ende fair bleibt
    const tempo = dauer > 900 ? 900 / dauer : 1, zeitS = () => effT() * tempo;
    const GEFAHR_NAH = 150; // Angriffskreise nur, solange ein Gegner in der Nähe ist
    const gegnerNah = () => enemies.some((e) => !e.dead && (e.x - P.x) ** 2 + (e.y - P.y) ** 2 < GEFAHR_NAH ** 2);
    function gefahr(x, y, r, delay, dmg) { if (!gegnerNah()) return; dmg = Math.min(dmg, 8 + P.maxhp * 0.26); if (marsch) y = clamp(y, -KORR + 10, KORR - 10); hazards.push({ x, y, r, delay, dmg, t: 0 }); }
    const qm = (id) => SELTEN[owned.get(id)?.q || 0].mult;
    let ST = null; // berechnete Spielerwerte
    const grid = new Map(), CELL = 32;

    /* ───────── Werte berechnen ───────── */
    function setCounts() { const c = {}; for (const [id] of owned) for (const tg of ITEM[id].tags) c[tg] = (c[tg] || 0) + (tg === 'natur' && RM('herzdeswaldes') ? 2 : 1); if (sw.tag && c[sw.tag]) c[sw.tag]++; return c; }
    function setBoni(c) {
      const o = {};
      for (const [tg, n] of Object.entries(c)) { const M = MERKMALE[tg]; if (!M) continue; for (const [th, [k, v]] of Object.entries(M.sets)) if (n >= +th) o[k] = (o[k] || 0) + v; }
      return o;
    }
    function bundFaktor(id) { // Gabe ↔ Gabe: Werte verstärken sich gegenseitig
      const me = owned.get(id); if (!me || me.lv < 2) return 1; let f = 1;
      for (const p of partnerVon(id)) { const o = owned.get(p); if (o && ITEM[p].typ === 'gabe' && o.lv >= 2) f += (me.lv >= 8 && o.lv >= 8) ? 0.6 : 0.25; }
      return f;
    }
    function recompute() {
      const sc = setCounts(), sb = setBoni(sc), m = { hpMul: 0, armor: 0, projSpd: 0, crit: 0, speed: 0, luck: 0, regen: 0, xp: 0, dmg: 0, burn: 0, frost: 0, coldDmg: 0, chain: 0, cd: 0, poison: 0, beast: 0, area: 0, amount: 0, magnet: 0, dur: 0, thorns: 0, critMul: 0, lvlHeal: 0, revive: 0 };
      for (const [id, o] of owned) { const it = ITEM[id]; if (it.typ !== 'gabe') continue; const f = bundFaktor(id) * qm(id); for (const [k, v] of Object.entries(it.mod(o.lv))) m[k] = (m[k] || 0) + (k === 'revive' ? v : v * f); }
      if (RM('herzdeswaldes')) { m.hpMul += 0.4; m.regen += 1; }
      if (RM('adelheidssiegel')) { m.amount += 1; m.dmg += 0.2; }
      if (RM('zeitsand')) m.cd += 0.25;
      if (RM('sturmauge')) m.projSpd += 0.3;
      const old = ST;
      ST = {
        maxhp: Math.round((120 + meta.hp) * Math.max(0.35, 1 + m.hpMul + (sb.heilung ? 0 : 0) + ((sc.natur || 0) >= 8 ? 0.2 : 0))),
        armor: m.armor + meta.armor + (sb.ruestung || 0), lowArmor: m.lowArmor || 0, poisonCurse: m.poisonCurse || 0, pickupHeal: 1 + (m.pickupHeal || 0), bleedMul: 1 + (m.bleed || 0) + (sb.blutmul || 0), blutheil: !!sb.blutheil, ausweichen: sb.ausweichen || 0, regen: 0.15 + m.regen + meta.regen + (sb.regen || 0),
        speed: 74 * (1 + m.speed + meta.speed), magnet: 68 * (1 + m.magnet + meta.magnet),
        dmg: 1 + m.dmg + meta.dmg + (sb.schaden || 0), cd: m.cd + meta.cd + (sb.tempo || 0), area: 1 + m.area + meta.area + (sb.flaeche || 0),
        projSpd: 1 + m.projSpd + meta.projSpd + (sb.reichweite || 0), dur: 1 + m.dur + (sb.dauer || 0), amount: m.amount + (sb.anzahl || 0),
        luck: m.luck + meta.luck, crit: 0.05 + m.crit + meta.crit + (sb.krit || 0), critMul: 2 + m.critMul + ((sc.stahl || 0) >= 8 ? 0.5 : 0) + (sb.kritmul || 0),
        xp: 1 + m.xp + meta.xp + (sb.xp || 0), burn: 1 + m.burn + (sb.brand || 0), poison: 1 + m.poison + (sb.giftdmg || 0), frost: m.frost + (sb.frost || 0),
        coldDmg: m.coldDmg + (sb.eisschaden || 0), chain: m.chain + (sb.kette || 0), beast: 1 + m.beast + (sb.ruf || 0), pierce: sb.durch || 0,
        thorns: m.thorns, lvlHeal: m.lvlHeal, heilVoll: !!sb.heilung, brandexplo: !!sb.brandexplo, zerspringen: !!sb.zerspringen, giftsprung: !!sb.giftsprung,
        geisterbonus: !!sb.geisterbonus, beben: !!sb.beben, revive: m.revive, sets: sc,
      };
      if (old) P.hp = Math.min(ST.maxhp, P.hp + Math.max(0, ST.maxhp - old.maxhp)); else P.hp = ST.maxhp;
      P.maxhp = ST.maxhp; if (ST.revive && !P.reviveUsed) P.revive = Math.max(P.revive, 1);
      for (const [id, o] of owned) if (ITEM[id].typ === 'waffe') o.st = waffenWerte(id, o.lv);
      for (const l of LEGENDEN) {
        const ok = l.braucht.every((b) => (owned.get(b)?.lv || 0) >= 6);
        if (ok && !legends.has(l.id)) { legends.set(l.id, { id: l.id, t: 0.5, st: null, state: {} }); meldung(`Legende erwacht: ${l.name}!`, l.farbe, true); }
        if (legends.has(l.id)) legends.get(l.id).st = legendenWerte(l);
      }
    }
    function praegungen(id) { // aktive Prägungen auf Waffe id: [{typ, k, von, fused}]
      const me = owned.get(id); if (!me || me.lv < 2) return [];
      const out = [];
      for (const p of partnerVon(id)) { const o = owned.get(p); if (!o || o.lv < 2) continue; const fused = me.fused === p; out.push({ typ: ITEM[p].praeg, k: o.lv * qm(p) * (fused ? 2.5 : 1), von: p, fused }); }
      return out;
    }
    function modsAus(list) {
      const m = {};
      for (const { typ, k } of list) {
        if (typ === 'krit') m.krit = (m.krit || 0) + 0.05 + k * 0.02;
        else if (typ === 'rueckstoss') m.knock = (m.knock || 0) + 20 + k * 6;
        else if (typ === 'durchbohren') m.pierce = (m.pierce || 0) + 1 + Math.floor(k / 3);
        else if (typ === 'heimsuchen') m.homing = Math.max(m.homing || 0, 2 + k * 0.4);
        else if (typ === 'wucht') m.wucht = (m.wucht || 0) + 0.1 + k * 0.04;
        else if (typ === 'abprall') m.bounce = (m.bounce || 0) + 1 + Math.floor(k / 4);
        else if (typ === 'vervielfachen') m.mehr = (m.mehr || 0) + 1 + Math.floor(k / 5);
        else if (typ === 'lebensraub') m.leech = (m.leech || 0) + 0.005 + k * 0.0025;
        else if (typ === 'brennen') m.burn = (m.burn || 0) + 3 + k * 2;
        else if (typ === 'explodieren') m.explode = Math.min(0.9, (m.explode || 0) + 0.15 + k * 0.03);
        else if (typ === 'frost') { m.frost = Math.min(0.85, (m.frost || 0) + 0.25 + k * 0.03); m.freeze = (m.freeze || 0) + k * 0.02; }
        else if (typ === 'splitter') m.split = (m.split || 0) + 2 + Math.floor(k / 4);
        else if (typ === 'kette') m.chain = (m.chain || 0) + 1 + Math.floor(k / 3);
        else if (typ === 'betaeuben') m.stun = Math.min(0.8, (m.stun || 0) + 0.08 + k * 0.02);
        else if (typ === 'gift') m.poison = (m.poison || 0) + 2 + k * 1.5;
        else if (typ === 'dornen') m.thorns = (m.thorns || 0) + 3 + Math.floor(k / 2);
        else if (typ === 'groesse') m.groesse = (m.groesse || 0) + 0.1 + k * 0.04;
        else if (typ === 'geister') m.spirit = Math.min(0.9, (m.spirit || 0) + 0.08 + k * 0.02);
        else if (typ === 'blutung') m.bleed = (m.bleed || 0) + 4 + k * 2;
        else if (typ === 'tempo') m.tempo = (m.tempo || 0) + 0.08 + k * 0.03;
        else if (typ === 'fluch') m.curse = Math.max(m.curse || 0, 0.08 + k * 0.02);
        else if (typ === 'schild') m.shield = (m.shield || 0) + 0.04 + k * 0.01;
      }
      return m;
    }
    const EIGEN = { fackel: { burn: 6 }, eiszapfen: { frost: 0.3 }, frostkranz: { frost: 0.25 }, sturmglocke: { knock: 26 }, moorkrug: { poison: 4 }, wurzelschlag: { stun: 0.6 }, kriegshorn: { knock: 60, curse: 0.15 }, kriegshammer: { stun: 0.2 }, kraeuterbeutel: { curse: 0.08 }, wolfsgeist: { bleed: 4 }, blasrohr: { poison: 4 }, gletscherspeer: { frost: 0.5, freeze: 0.12 }, kugelblitz: { chain: 1 }, sense: { leech: 0.015 }, schildwall: { knock: 40 }, steinhagel: { stun: 0.15 }, peitsche: { bleed: 3 }, pilzring: { poison: 3 }, feuerwirbel: { burn: 5 }, blutdolch: { bleed: 3 }, harpune: { zug: 1 }, lawine: { frost: 0.4, knock: 10 }, vulkanherz: { burn: 5 }, spinnennetz: { poison: 3 }, gewitterwolke: { chain: 1 }, baerenfalle: { bleed: 8, stun: 1 }, totenglocke: { curse: 0.2, mark: 1 }, irrlicht: { homing: 7 } };
    function waffenWerte(id, lv) {
      const it = ITEM[id], b = it.st(lv), pr = praegungen(id), m = modsAus(pr), fused = pr.some((p) => p.fused);
      for (const [k, v] of Object.entries(EIGEN[id] || {})) m[k] = (m[k] || 0) + v;
      const tier = it.tags.includes('tier') ? ST.beast : 1;
      const proj = !['kurzschwert', 'kraeuterbeutel', 'sturmglocke', 'kriegshorn', 'kriegshammer', 'sonnenspiegel', 'morgenstern', 'fackel', 'sense', 'peitsche', 'kriegstrommel', 'schildwall', 'blutdolch', 'schattenklinge', 'vulkanherz', 'gewitterwolke', 'prisma', 'totenglocke', 'baerenfalle'].includes(id), q = qm(id);
      return {
        dmg: b.dmg * ST.dmg * (1 + (m.wucht || 0)) * (fused ? 1.6 : 1) * tier * q,
        cd: Math.max(0.08, (b.cd || 0.5) / (1 + ST.cd + (m.tempo || 0)) * (fused ? 0.85 : 1)),
        n: (b.n || 1) + (proj ? ST.amount : 0) + (m.mehr || 0) + (fused && proj ? 1 : 0),
        area: (b.area || 10) * ST.area * (1 + (m.groesse || 0)) * (fused ? 1.25 : 1) * (1 + (q - 1) * 0.3),
        spd: (b.spd || 200) * (typeof b.spd === 'number' && b.spd < 10 ? 1 : ST.projSpd),
        dur: (b.dur || 1) * ST.dur, pierce: (b.pierce || 0) + (m.pierce || 0) + ST.pierce, bounce: (b.bounce || 0) + (m.bounce || 0),
        m: { ...m, chain: m.chain ? m.chain + ST.chain : 0, bleed: m.bleed ? m.bleed * ST.bleedMul : 0 }, fused, pr,
      };
    }
    function legendenWerte(l) {
      const sum = l.braucht.reduce((s, b) => s + (owned.get(b)?.lv || 0), 0), k = 1 + (sum - 18) * 0.12;
      const m = modsAus(l.braucht.map((b) => ({ typ: ITEM[b].praeg, k: owned.get(b)?.lv || 1 })));
      return { k, dmg: 30 * k * ST.dmg, m: { ...m, chain: m.chain ? m.chain + ST.chain : 0 }, area: ST.area };
    }

    /* ───────── Hilfen ───────── */
    function rebuildGrid() { grid.clear(); for (const e of enemies) { const k = ((e.x / CELL) | 0) + ',' + ((e.y / CELL) | 0); let c = grid.get(k); if (!c) grid.set(k, (c = [])); c.push(e); } }
    function near(x, y, r) {
      const out = [], x0 = Math.floor((x - r) / CELL), x1 = Math.floor((x + r) / CELL), y0 = Math.floor((y - r) / CELL), y1 = Math.floor((y + r) / CELL);
      for (let gx = x0; gx <= x1; gx++) for (let gy = y0; gy <= y1; gy++) { const c = grid.get(gx + ',' + gy); if (!c) continue; for (const e of c) { if (e.dead) continue; const dx = e.x - x, dy = e.y - y, rr = r + e.r; if (dx * dx + dy * dy <= rr * rr) out.push(e); } }
      return out;
    }
    function nearest(x, y, maxR = 400, skip) {
      let best = null, bd = maxR * maxR;
      for (const e of enemies) { if (e.dead || (skip && skip.has(e))) continue; const dx = e.x - x, dy = e.y - y, d = dx * dx + dy * dy; if (d < bd) { bd = d; best = e; } }
      return best;
    }
    function randomEnemy(r = 200) { const c = enemies.filter((e) => !e.dead && Math.abs(e.x - P.x) < r && Math.abs(e.y - P.y) < r); return c.length ? pick(c) : null; }
    function onScreen(x, y, pad = 20) { return Math.abs(x - P.x) < VW / 2 + pad && Math.abs(y - P.y) < VH / 2 + pad; }
    function meldung(txt, col = '#f0c870', gross = false) { const d = el('div', 'hb-msg' + (gross ? ' gross' : ''), txt); d.style.color = col; ticker.prepend(d); setTimeout(() => d.remove(), gross ? 4200 : 2600); while (ticker.children.length > 5) ticker.lastChild.remove(); }
    let serie = 0, serieT = 0, serieMax = 0, hitstop = 0;
    function zeigeSerie() { if (serie < 10) { hSerie.classList.remove('an'); return; } hSerie.classList.add('an'); hSerie.textContent = `${serie}× Serie`; hSerie.style.fontSize = `${Math.min(2.2, 1 + serie / 250)}rem`; hSerie.classList.remove('puls'); void hSerie.offsetWidth; hSerie.classList.add('puls'); }
    function serieZaehlen() { serie++; serieT = 2; serieMax = Math.max(serieMax, serie); if ([50, 100, 250, 500, 1000].includes(serie)) { meldung(serie >= 250 ? `Gemetzel! ${serie} am Stück` : `${serie} am Stück!`, '#ffd060', serie >= 100); SFX.serie(serie); } if (serie % 5 === 0 || serie < 12) zeigeSerie(); }
    function zahl(x, y, v, col, big) { if (texts.length > 70) texts.shift(); texts.push({ x: x + rnd(-3, 3), y, v: Math.round(v), col, big, t: 0 }); return texts[texts.length - 1]; }
    // Schaden an einem Gegner: Treffer kurz hintereinander laufen in eine Zahl zusammen, statt zu verschwinden
    function schadenZahl(e, d, crit) {
      const z = e.zahl;
      if (z && z.t < 0.35 && texts.includes(z)) { z.v = Math.round(z.v + d); z.t = Math.min(z.t, 0.12); z.x = e.x; z.y = e.y - e.r - 2; if (crit) { z.big = true; z.col = '#ffe060'; } return; }
      e.zahl = zahl(e.x, e.y - e.r - 2, d, crit ? '#ffe060' : '#ffffff', crit);
    }
    let prallBudget = 0;
    function prall(e, sx, sy, crit) { // kleiner Aufprall-Funke an der Trefferstelle
      if (prallBudget <= 0 || !onScreen(e.x, e.y)) return; prallBudget--;
      const a = Math.atan2(e.y - sy, e.x - sx), px = e.x - Math.cos(a) * e.r * 0.6, py = e.y - e.r * 0.4 - Math.sin(a) * e.r * 0.4;
      fx.push({ k: 'prall', x: px, y: py, a, t: 0, life: crit ? 0.22 : 0.16, r: crit ? 9 : 6, col: crit ? '#ffe060' : '#ffffff' });
    }
    function heal(v) { if (v <= 0) return; P.hp = Math.min(P.maxhp, P.hp + v); }

    /* ───────── Treffer ───────── */
    function hit(e, dmg, m = {}, sx = P.x, sy = P.y, sec = false) {
      if (e.dead) return;
      let d = dmg * SZ.dyn, crit = false;
      if (SZ.kritT > 0 || Math.random() < ST.crit + (m.krit || 0)) { d *= ST.critMul; crit = true; }
      const fb = gl('frostbrand'); if (fb && e.burnT > 0 && (e.slowT > 0 || e.freezeT > 0)) d *= 1.1 + fb * 0.04;
      if (m.blutdolch && e.bleedN > 0) { d *= 2; heal(0.5); }
      if (e.curse > 0) d *= 1 + e.curse;
      if (e.slowT > 0 || e.freezeT > 0) d *= 1 + ST.coldDmg;
      if (e.poisonN > 0 && ST.poisonCurse) d *= 1 + ST.poisonCurse;
      if (e.boss) d *= 0.85;
      e.hp -= d; e.flash = 0.12; e.sq = 0.14; e.hitT = 1.6; if (!sec || crit) prall(e, sx, sy, crit);
      if (crit) SFX.krit(); else SFX.treffer();
      // jeder Treffer schubst ein wenig (große Brocken kaum, Bosse gar nicht)
      if (!m.knock && !e.boss && !sec) { const dx0 = e.x - sx, dy0 = e.y - sy, l0 = Math.hypot(dx0, dy0) || 1, f0 = e.arch === 'tank' || e.spez ? 6 : 22; e.kx += (dx0 / l0) * f0; e.ky += (dy0 / l0) * f0; }
      schadenZahl(e, d, crit);
      if (m.leech) heal(d * m.leech);
      if (m.knock && !e.boss) { const dx = e.x - sx, dy = e.y - sy, l = Math.hypot(dx, dy) || 1, f = m.knock / (e.arch === 'tank' ? 2.5 : 1); e.kx += (dx / l) * f * 4; e.ky += (dy / l) * f * 4; }
      if (m.frost) { e.slow = Math.max(e.slow, Math.min(0.9, m.frost + ST.frost)); e.slowT = 2.2; if (m.freeze && Math.random() < m.freeze && !e.boss) e.freezeT = 1.2; }
      if (m.stun && Math.random() < m.stun) e.stunT = Math.max(e.stunT, e.boss ? 0.25 : 0.9);
      if (m.burn) { e.burnDps = Math.max(e.burnDps, m.burn * ST.burn); e.burnT = 3; }
      if (m.poison) { e.poisonN = Math.min(10, e.poisonN + 1); e.poisonDps = Math.max(e.poisonDps, m.poison * ST.poison); e.poisonT = 4.5; }
      if (m.bleed) { e.bleedN = Math.min(5, e.bleedN + 1); e.bleedDps = Math.max(e.bleedDps, m.bleed); e.bleedT = 3; }
      if (m.curse) { e.curse = Math.max(e.curse, m.curse); e.curseT = 4; }
      if (m.mark) e.markT = 6;
      if (m.zug && !e.boss) { const dx = P.x - e.x, dy = P.y - e.y, l = Math.hypot(dx, dy) || 1, f = (e.arch === 'tank' || e.spez ? 0.4 : 1) * Math.min(1, l / 60); e.kx += (dx / l) * 160 * f; e.ky += (dy / l) * 160 * f; }
      if (fb && e.burnT > 0) { e.slow = Math.max(e.slow, 0.25); e.slowT = Math.max(e.slowT, 1); }
      const gb = gl('giftblut'); if (gb) { if (m.bleed) { e.poisonN = Math.min(10, e.poisonN + 1); e.poisonDps = Math.max(e.poisonDps, 1 + gb * 1.2); e.poisonT = 4.5; } if (m.poison) { e.bleedN = Math.min(5, e.bleedN + 1); e.bleedDps = Math.max(e.bleedDps, 1 + gb); e.bleedT = 3; } }
      if (crit) { const vz = gl('vampirzahn'); if (vz) heal(0.4 + vz * 0.15); const fr2 = gl('funkenregen'); if (fr2 && !sec && Math.random() < 0.6) for (let i = 0; i < 1 + Math.floor(fr2 / 4); i++) shots.push(mkShot({ x: e.x, y: e.y, vx: rnd(-90, 90), vy: rnd(-120, -40), r: 2, dmg: (6 + fr2 * 2) * ST.dmg, life: 1.2, shape: 'funke', col: '#ffc060', homing: 7, m: { burn: 3 + fr2 }, sec: true })); }
      if (m.shield && Math.random() < m.shield) P.shield = Math.min(3, P.shield + 1);
      if (!sec) {
        if (m.explode && Math.random() < m.explode) blast(e.x, e.y, 26 * ST.area, d * 0.6, { col: '#ffb050', sec: true, m: { burn: m.burn } });
        if (m.chain) kette(e, d * 0.7, m.chain, m);
        if (crit && RM('mondsilber')) kette(e, d * 0.5, 3, {});
      }
      if (e.hp <= 0) tod(e, m);
    }
    function kette(start, dmg, n, m) {
      let cur = start; const seen = new Set([start]);
      for (let i = 0; i < n; i++) {
        let best = null, bd = 90 * 90;
        for (const e of near(cur.x, cur.y, 90)) { if (seen.has(e)) continue; const d = (e.x - cur.x) ** 2 + (e.y - cur.y) ** 2; if (d < bd) { bd = d; best = e; } }
        if (!best) break; seen.add(best); fx.push({ k: 'blitz', x: cur.x, y: cur.y, x2: best.x, y2: best.y, t: 0, life: 0.18 });
        hit(best, dmg, { ...m, chain: 0, explode: 0 }, cur.x, cur.y, true); cur = best;
      }
    }
    function blast(x, y, r, dmg, o = {}) {
      for (const e of near(x, y, r)) hit(e, dmg, o.m || {}, x, y, !!o.sec);
      if (!o.quiet) fx.push({ k: o.kind || 'ring', x, y, r, t: 0, life: o.life || 0.3, col: o.col || '#ffffff' });
    }
    function tod(e, m = {}) {
      if (e.dead) return; e.dead = true; kills++; eigenTod(e);
      gems.push({ x: e.x, y: e.y, v: e.xp });
      if (e.elite || e.boss || e.spez) pickups.push({ x: e.x, y: e.y, k: 'truhe', n: e.boss ? 6 : e.spez ? 4 : 3, boss: e.boss });
      else if (e.arch === 'tank' && Math.random() < 0.012) pickups.push({ x: e.x, y: e.y, k: 'truhe', n: 2 });
      else if (Math.random() < 0.005) pickups.push({ x: e.x, y: e.y, k: 'herz' });
      else if (Math.random() < 0.002) pickups.push({ x: e.x, y: e.y, k: 'magnet' });
      if (e.boss) { bossKilled = true; meldung(`${e.name} ist besiegt!`, '#ffe070', true); }
      if (e.spez) { meldung(`${e.name} ist gefallen!`, '#ffd090', true); pickups.push({ x: e.x + 8, y: e.y, k: 'herz' }); if (e.spez.fa === 'spalter') { const kind = GS.schwarm ? 'schwarm' : 'laeufer'; for (let i = 0; i < 7; i++) { const c = spawn(i < 2 ? 'tank' : kind, {}); c.x = e.x + rnd(-14, 14); c.y = e.y + rnd(-14, 14); } } }
      const sj = gl('schatzjaeger'); if (sj && !e.boss && !e.elite && Math.random() < 0.002 * sj) pickups.push({ x: e.x, y: e.y, k: Math.random() < 0.3 ? 'truhe' : 'herz', n: 1 });
      if (gl('blutrausch')) { SZ.rage = Math.min(10 + 2 * owned.get('blutrausch').lv, SZ.rage + 1); SZ.rageT = 3; }
      const ss = gl('seelensammler'); if (ss && ++SZ.seelen >= Math.max(12, 40 - ss * 2)) { SZ.seelen = 0; SZ.seelenBonus = Math.min(0.6, SZ.seelenBonus + 0.03); if (SZ.seelenBonus * 100 % 15 < 3) meldung(`Seelen gesammelt: +${Math.round(SZ.seelenBonus * 100)} % Schaden`, '#c8b0ff'); }
      const kr = gl('kettenreaktion'); if (kr && Math.random() < 0.05 + kr * 0.02) { blast(e.x, e.y, 30 * ST.area, (12 + kr * 4) * ST.dmg, { col: '#ffd040', sec: true, m: { burn: 4 } }); kette(e, (10 + kr * 3) * ST.dmg, 2, {}); }
      if (e.markT > 0) geist(e.x, e.y, (12 + (owned.get('totenglocke')?.lv || 1) * 3) * ST.dmg);
      if (ST.blutheil && e.bleedN > 0) heal(1);
      fx.push({ k: 'puff', x: e.x, y: e.y, t: 0, life: 0.35, col: e.col || '#aaaaaa', r: e.r });
      { const gross = e.boss || e.elite || e.spez, n = gross ? 26 : fx.length > 380 ? 0 : 5;
        for (let i = 0; i < n; i++) { const a = rnd(0, TAU), v = rnd(30, gross ? 150 : 85); fx.push({ k: 'splitter', x: e.x, y: e.y - e.r * 0.5, vx: Math.cos(a) * v, vy: Math.sin(a) * v * 0.6 - rnd(30, 70), t: 0, life: rnd(0.35, gross ? 0.9 : 0.55), col: i % 3 ? (e.col || '#aaaaaa') : '#ffffff', s: gross && i % 2 ? 3 : 2 }); }
        SFX.tod(gross); serieZaehlen();
        if (gross) { shake = Math.max(shake, e.boss ? 9 : 5); hitstop = e.boss ? 0.22 : 0.08; fx.push({ k: 'welle', x: e.x, y: e.y, r: e.boss ? 120 : 60, t: 0, life: 0.45, col: '#fff6d0' }); if (e.boss) flash('rgba(255,250,230,.45)'); } }
      if (m.thorns) for (let i = 0; i < m.thorns; i++) { const a = (i / m.thorns) * TAU; shots.push(mkShot({ x: e.x, y: e.y, vx: Math.cos(a) * 220, vy: Math.sin(a) * 220, r: 2, dmg: 8 + m.thorns * 2, life: 0.5, shape: 'dorn', col: '#8ac050', m: {}, sec: true })); }
      if (m.spirit && Math.random() < m.spirit) geist(e.x, e.y, 14 * ST.dmg);
      if (ST.geisterbonus && ++ghostKills % 20 === 0) geist(e.x, e.y, 20 * ST.dmg);
      if (RM('rattenkrone') && ++ratKills % 15 === 0) for (let i = 0; i < 4; i++) summons.push({ kind: 'ratte', x: e.x + rnd(-6, 6), y: e.y + rnd(-6, 6), st: { dmg: 14 * ST.dmg * (1 + lvl * 0.03), spd: 120, m: {} }, cd: 0, a: 0, life: 12 });
      if (ST.brandexplo && e.burnT > 0) blast(e.x, e.y, 28 * ST.area, 12 + e.burnDps * 2, { col: '#ff7030', sec: true });
      if (ST.zerspringen && e.freezeT > 0) blast(e.x, e.y, 30 * ST.area, 20 * ST.dmg, { col: '#c0f0ff', sec: true, m: { frost: 0.4 } });
      if (ST.giftsprung && e.poisonN > 0) for (const o of near(e.x, e.y, 50).slice(0, 3)) { o.poisonN = Math.min(10, o.poisonN + Math.ceil(e.poisonN / 2)); o.poisonDps = Math.max(o.poisonDps, e.poisonDps); o.poisonT = 4.5; }
    }
    function geist(x, y, dmg) { shots.push(mkShot({ x, y, vx: rnd(-40, 40), vy: -60, r: 3, dmg, life: 3, shape: 'geist', col: '#c8b0ff', homing: 6, m: {}, sec: true })); }

    /* ───────── Geschosse, Zonen, Beschwörungen ───────── */
    function mkShot(o) { return { id: nextId++, hit: new Map(), rehit: 99, pierce: 0, bounce: 0, rot: 0, t: 0, ...o }; }
    function schuss(st, x, y, ang, spd, o = {}) {
      const s = mkShot({ x, y, vx: Math.cos(ang) * spd, vy: Math.sin(ang) * spd, r: 3, dmg: st.dmg, life: 1.6, pierce: st.pierce, bounce: st.bounce, m: st.m, homing: st.m.homing || 0, split: st.m.split || 0, ...o });
      shots.push(s); return s;
    }
    function bogenHit(st, ang, r, spread, dmg, col) { // Hieb im Bogen
      for (const e of near(P.x, P.y, r)) { let a = Math.atan2(e.y - P.y, e.x - P.x) - ang; a = Math.atan2(Math.sin(a), Math.cos(a)); if (Math.abs(a) <= spread) hit(e, dmg, st.m, P.x, P.y); }
      fx.push({ k: 'hieb', x: P.x, y: P.y, r, a: ang, s: spread, t: 0, life: 0.18, col });
    }
    function linie(st, x, y, ang, len, w, dmg, col, kind = 'stoss') {
      const ex = x + Math.cos(ang) * len, ey = y + Math.sin(ang) * len, dx = ex - x, dy = ey - y, L2 = dx * dx + dy * dy;
      for (const e of near((x + ex) / 2, (y + ey) / 2, len / 2 + w)) { const tt = clamp(((e.x - x) * dx + (e.y - y) * dy) / L2, 0, 1), px = x + dx * tt, py = y + dy * tt; if ((e.x - px) ** 2 + (e.y - py) ** 2 <= (w + e.r) ** 2) hit(e, dmg, st.m, x, y); }
      fx.push({ k: kind, x, y, x2: ex, y2: ey, w, t: 0, life: kind === 'strahl' ? 0.08 : 0.16, col });
    }
    const facing = () => Math.atan2(P.fy, P.fx);

    /* ───────── Waffen ───────── */
    const FIRE = {
      kurzschwert(st) { const a = facing(); bogenHit(st, a, st.area, 1.1, st.dmg, '#e8ecf4'); if (st.n >= 2) spaeter(0.09, () => bogenHit(st, a + Math.PI, st.area, 1.1, st.dmg, '#e8ecf4')); for (let i = 2; i < st.n; i++) bogenHit(st, a + (i % 2 ? 1.57 : -1.57), st.area, 0.9, st.dmg, '#e8ecf4'); },
      wurfaxt(st) { for (let i = 0; i < st.n; i++) schuss(st, P.x, P.y, 0, 0, { vx: P.fx * 40 + rnd(-70, 70), vy: -190 - rnd(0, 50), grav: 330, r: st.area, life: 2.4, pierce: 99, shape: 'axt', col: '#c8c0b0', rehit: 99 }); },
      speer(st) { const a = facing(); for (let i = 0; i < st.n; i++) linie(st, P.x, P.y, a + (i - (st.n - 1) / 2) * 0.22, st.area, 6, st.dmg, '#d8c090', 'stoss'); },
      bogen(st) { const skip = new Set(); for (let i = 0; i < st.n; i++) { const e = nearest(P.x, P.y, 260, skip); if (e) skip.add(e); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : facing() + rnd(-0.3, 0.3); schuss(st, P.x, P.y, a, st.spd, { shape: 'pfeil', col: '#e8e0c8', life: 1.4 }); } },
      armbrust(st) { const a = facing(); for (let i = 0; i < st.n; i++) schuss(st, P.x, P.y, a + (i - (st.n - 1) / 2) * 0.12, st.spd, { shape: 'bolzen', col: '#a89060', r: 3, life: 1.5 }); },
      schleuder(st) { const skip = new Set(); for (let i = 0; i < st.n; i++) { const e = nearest(P.x, P.y, 240, skip); if (e) skip.add(e); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : rnd(0, TAU); schuss(st, P.x, P.y, a, st.spd, { shape: 'stein', col: '#b0b0b0', bounce: st.bounce, life: 1.6 }); } },
      wurfmesser(st) { const a = facing(); for (let i = 0; i < st.n; i++) schuss(st, P.x + rnd(-2, 2), P.y + rnd(-2, 2), a + (i - (st.n - 1) / 2) * 0.13, st.spd * rnd(0.92, 1.08), { shape: 'messer', col: '#f0f4f8', life: 0.9 }); },
      kraeuterbeutel(st) { let any = false; for (const e of near(P.x, P.y, st.area)) { hit(e, st.dmg, st.m, P.x, P.y, true); any = true; } if (any) heal(0.05 * owned.get('kraeuterbeutel').lv); },
      fackel(st) { const a = facing(), n = 7 + Math.round(owned.get('fackel').lv * 1.2); for (let i = 0; i < n; i++) schuss(st, P.x, P.y, a + rnd(-0.45, 0.45), rnd(110, 170) * (st.area / 60), { shape: 'flamme', col: '#ff9a3a', r: 4, life: 0.42 * st.dur, pierce: 99, rehit: 99, fade: true }); },
      glutstein(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(180); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : rnd(0, TAU); schuss(st, P.x, P.y, a, st.spd, { shape: 'glut', col: '#ff6a2a', r: 4, life: 1.3, boom: st.area }); } },
      eiszapfen(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(170); const x = e ? e.x : P.x + rnd(-120, 120), y = e ? e.y : P.y + rnd(-90, 90); fx.push({ k: 'zapfen', x, y, t: 0, life: 0.35 }); spaeter(0.35, () => blast(x, y, st.area, st.dmg, { m: st.m, col: '#c8f0ff', kind: 'eis' })); } },
      frostkranz(st, w) { for (let i = 0; i < st.n; i++) shots.push(mkShot({ x: P.x, y: P.y, orbit: { a: (i / st.n) * TAU, r: st.area, w: st.spd }, r: 5, dmg: st.dmg, life: st.dur, pierce: 99, rehit: 0.5, shape: 'kristall', col: '#c8f0ff', m: st.m, split: st.m.split || 0 })); w.t = st.cd + st.dur * 0.3; },
      donnerkeil(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(180); if (!e) break; fx.push({ k: 'einschlag', x: e.x, y: e.y, t: 0, life: 0.22 }); blast(e.x, e.y, st.area, st.dmg, { m: st.m, col: '#fff27a', quiet: true }); } },
      sturmglocke(st) { blast(P.x, P.y, st.area, st.dmg, { m: st.m, col: '#f0e090', kind: 'welle', life: 0.45 }); },
      moorkrug(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(160); const tx = e ? e.x : P.x + rnd(-100, 100), ty = e ? e.y : P.y + rnd(-80, 80); const s = schuss(st, P.x, P.y, Math.atan2(ty - P.y, tx - P.x), Math.min(260, Math.hypot(tx - P.x, ty - P.y) / 0.45), { shape: 'krug', col: '#8ab04a', life: 0.45, pierce: 99, rehit: 99, dmg: 0, pool: { r: st.area, dmg: st.dmg, life: st.dur, m: st.m } }); s.noHit = true; } },
      dornenranke(st) { const L = st.area; for (let i = 0; i < st.n; i++) linie(st, P.x, P.y, (i / st.n) * TAU + t * 0.3, L, 7, st.dmg, '#7ab04a', 'dornen'); },
      wurzelschlag(st) { const c = enemies.filter((e) => !e.dead && Math.abs(e.x - P.x) < 150 && Math.abs(e.y - P.y) < 120); for (let i = 0; i < st.n && c.length; i++) { const e = c.splice(Math.floor(Math.random() * c.length), 1)[0]; blast(e.x, e.y, st.area, st.dmg, { m: st.m, col: '#a07a40', kind: 'wurzel', life: 0.5 }); } },
      geisterlaterne(st) { for (let i = 0; i < st.n; i++) schuss(st, P.x, P.y, rnd(0, TAU), st.spd, { shape: 'geist', col: '#c8b0ff', homing: Math.max(5, st.m.homing || 0), life: 2.4, r: 3 }); },
      rabenschwarm(st) { syncSummons('rabe', st.n, st); },
      wolfsgeist(st) { syncSummons('wolf', st.n, st); },
      bienenkorb(st) { const alive = summons.filter((s) => s.kind === 'biene').length; if (alive < st.n * 6) summons.push({ kind: 'biene', x: P.x, y: P.y, life: st.dur, st, cd: 0, a: rnd(0, TAU) }); },
      kriegshorn(st) { bogenHit(st, facing(), st.area, 0.8, st.dmg, '#f0d8a0'); fx.push({ k: 'welle', x: P.x, y: P.y, r: st.area * 0.6, t: 0, life: 0.35, col: '#f0d8a0' }); },
      bumerang(st) { const skip = new Set(); for (let i = 0; i < st.n; i++) { const e = nearest(P.x, P.y, 220, skip); if (e) skip.add(e); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : facing() + i * 0.5; schuss(st, P.x, P.y, a, st.spd, { shape: 'bumerang', col: '#d0a070', r: 5, life: 2.2, pierce: 99, boomer: 0.55, rehit: 99 }); } },
      morgenstern(st, w) { const have = shots.filter((s) => s.morgen).length; if (have !== st.n) { for (const s of shots) if (s.morgen) s.life = 0; for (let i = 0; i < st.n; i++) shots.push(mkShot({ x: P.x, y: P.y, morgen: true, orbit: { a: (i / st.n) * TAU, r: st.area, w: st.spd }, r: 6, dmg: st.dmg, life: 1e9, pierce: 99, rehit: 0.45, shape: 'kugel', col: '#9aa0a8', m: st.m })); } else for (const s of shots) if (s.morgen) { s.dmg = st.dmg; s.orbit.r = st.area; s.orbit.w = st.spd; s.m = st.m; } w.t = 0.5; },
      kriegshammer(st) { blast(P.x, P.y, st.area, st.dmg, { m: st.m, col: '#c8a878', kind: 'beben', life: 0.4 }); shake = Math.max(shake, 3); },
      runenstein(st) { for (let i = 0; i < st.n; i++) zones.push({ x: P.x + rnd(-12, 12), y: P.y + rnd(-12, 12), r: 10, kind: 'rune', life: st.dur, t: 0, trig: st.area, dmg: st.dmg, m: st.m }); },
      sonnenspiegel(st, w) { w.state.a = (w.state.a || 0) + st.spd * st.cd; for (let i = 0; i < st.n; i++) linie(st, P.x, P.y, w.state.a + (i / st.n) * TAU, st.area, 5, st.dmg * st.cd * 2.5, '#fff4b0', 'strahl'); },
      mondsichel(st) { for (let i = 0; i < st.n; i++) shots.push(mkShot({ x: P.x, y: P.y, spiral: { a: (i / st.n) * TAU + t, r: 4, w: 3.2, v: st.spd * 0.35 }, r: 5, dmg: st.dmg, life: 2.4, pierce: 99, rehit: 99, shape: 'sichel', col: '#e0d8ff', m: st.m, split: st.m.split || 0 })); },
      feuerwirbel(st) { for (let i = 0; i < st.n; i++) zones.push({ x: P.x + rnd(-30, 30), y: P.y + rnd(-30, 30), vx: rnd(-1, 1) * st.spd, vy: rnd(-1, 1) * st.spd, r: st.area, kind: 'wirbel', life: st.dur, t: 0, tick: 0, dmg: st.dmg, m: st.m, spd: st.spd }); },
      blasrohr(st) { const skip = new Set(); for (let i = 0; i < st.n; i++) { const e = nearest(P.x, P.y, 260, skip); if (e) skip.add(e); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : facing() + rnd(-0.3, 0.3); schuss(st, P.x, P.y, a, st.spd, { shape: 'dart', col: '#a8d060', life: 1 }); } },
      kugelblitz(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(150); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : rnd(0, TAU); const s2 = schuss(st, P.x, P.y, a, st.spd, { shape: 'kugelblitz', col: '#fff27a', r: 5, life: st.dur, pierce: 99, rehit: 99 }); s2.noHit = true; s2.zap = { r: st.area, t: 0 }; } },
      gletscherspeer(st) { const a = facing(); for (let i = 0; i < st.n; i++) schuss(st, P.x, P.y, a + (i - (st.n - 1) / 2) * 0.14, st.spd, { shape: 'eisspeer', col: '#c8f0ff', r: 4, life: 1.4, pierce: 99, rehit: 99 }); },
      peitsche(st, w) { w.state.s = !w.state.s; const sides = st.n >= 2 ? [0, Math.PI] : [w.state.s ? 0 : Math.PI]; for (const a of sides) linie(st, P.x, P.y - 3, a, st.area, 9, st.dmg, '#c8905a', 'peitsche'); },
      sense(st) { bogenHit(st, facing(), st.area, Math.PI, st.dmg, '#d0d8e8'); },
      steinhagel(st) { const e = randomEnemy(170); const cx = e ? e.x : P.x + rnd(-80, 80), cy = e ? e.y : P.y + rnd(-60, 60); for (let i = 0; i < st.n; i++) { const x = cx + rnd(-40, 40), y = cy + rnd(-30, 30), d2 = rnd(0.1, 0.6); fx.push({ k: 'fels', x, y, t: -d2, life: 0.35 }); spaeter(d2 + 0.35, () => blast(x, y, st.area, st.dmg, { m: st.m, col: '#b8a890', kind: 'staub', life: 0.3 })); } },
      schildwall(st, w) { const have = shots.filter((x) => x.schild).length; if (have !== st.n) { for (const x of shots) if (x.schild) x.life = 0; for (let i = 0; i < st.n; i++) shots.push(mkShot({ x: P.x, y: P.y, schild: true, orbit: { a: (i / st.n) * TAU, r: st.area, w: st.spd }, r: 7, dmg: st.dmg, life: 1e9, pierce: 99, rehit: 0.5, shape: 'schild', col: '#a88a5a', m: st.m })); } else for (const x of shots) if (x.schild) { x.dmg = st.dmg; x.orbit.r = st.area; x.orbit.w = st.spd; x.m = st.m; } w.t = 0.5; },
      falke(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(200); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : rnd(0, TAU); schuss(st, P.x - Math.cos(a) * 60, P.y - Math.sin(a) * 60, a, st.spd, { shape: 'falke', col: '#c0904a', r: 6, life: 1.6, pierce: 99, rehit: 99 }); } },
      pilzring(st) { for (let i = 0; i < st.n; i++) { const a = rnd(0, TAU), r = rnd(30, 90); zones.push({ x: P.x + Math.cos(a) * r, y: P.y + Math.sin(a) * r * 0.75, r: 6, kind: 'pilz', life: 1.2, t: 0, trig: st.area, dmg: st.dmg, m: st.m }); } },
      kriegstrommel(st) { blast(P.x, P.y, st.area, st.dmg, { m: st.m, col: '#e8a070', kind: 'welle', life: 0.35 }); drumT = 1.2; },
      sternenstaub(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(200); const x = e ? e.x + rnd(-10, 10) : P.x + rnd(-150, 150), y = e ? e.y + rnd(-10, 10) : P.y + rnd(-100, 100); fx.push({ k: 'stern', x, y, t: 0, life: 0.6 }); spaeter(0.6, () => { blast(x, y, st.area, st.dmg, { m: st.m, col: '#fff8c0', kind: 'krater', life: 0.5 }); shake = Math.max(shake, 1.5); }); } },
    };
    function spezialTick(dt) {
      // Dynamischer Schadensbonus (Blutrausch, Steinhaut, Zornrune, Ruhepuls, Seelen)
      if (SZ.rageT > 0) SZ.rageT -= dt; else SZ.rage = Math.max(0, SZ.rage - dt * 4);
      if (SZ.kritT > 0) SZ.kritT -= dt;
      SZ.still = P.moving ? 0 : SZ.still + dt;
      const hpq = P.hp / P.maxhp, zr = gl('zornrune'), rp = gl('ruhepuls'), sh = gl('steinhaut');
      SZ.dyn = (1 + SZ.rage * 0.015) * (1 + SZ.seelenBonus) * (sh && SZ.still >= 0.6 ? 1.04 + sh * 0.02 : 1) * (zr && hpq < 0.5 ? 1 + (0.1 + zr * 0.04) * (hpq < 0.25 ? 2 : 1) : 1) * (rp && hpq >= 0.9 ? 1.06 + rp * 0.03 : 1);
      SZ.tempo = zr && hpq < 0.5 ? (hpq < 0.25 ? 1.3 : 1.15) : 1;
      if (rp && hpq < 0.35) heal(ST.regen * 2 * dt);
      // Sturmläufer: Blitze beim Laufen
      const sl = gl('sturmlaeufer'); if (sl && P.moving) { SZ.weg += ST.speed * dt; if (SZ.weg >= 70) { SZ.weg = 0; const e = nearest(P.x, P.y, 160); if (e) { fx.push({ k: 'blitz', x: P.x, y: P.y - 6, x2: e.x, y2: e.y, t: 0, life: 0.15 }); hit(e, (10 + sl * 4) * ST.dmg, { chain: 1 + ST.chain }, P.x, P.y); } } }
      // Sternenschild: lädt Schilde auf
      const sn = gl('sternenschild'); if (sn) { SZ.sternT -= dt; if (SZ.sternT <= 0) { SZ.sternT = Math.max(4, 12 - sn * 0.6); const max = 1 + Math.floor((owned.get('sternenschild')?.lv || 1) / 4); if (P.shield < max) { P.shield++; fx.push({ k: 'ring', x: P.x, y: P.y - 6, r: 12, t: 0, life: 0.3, col: '#fff0a0' }); } } }
      // Wildwuchs: ein Keiler stürmt durch
      const ww = gl('wildwuchs'); if (ww) { SZ.keilerT -= dt; if (SZ.keilerT <= 0) { SZ.keilerT = Math.max(7, 20 - ww); const e = nearest(P.x, P.y, 220); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : facing(); shots.push(mkShot({ x: P.x - Math.cos(a) * 40, y: P.y - Math.sin(a) * 40, vx: Math.cos(a) * 260, vy: Math.sin(a) * 260, r: 7, dmg: (30 + ww * 8) * ST.dmg * ST.beast, life: 1.4, pierce: 99, rehit: 99, shape: 'keiler', col: '#7a5a3a', m: { knock: 50, stun: 0.4 } })); } }
      // Nebelschleier: verlangsamt Gegner dicht bei dir
      const nb = gl('nebelschleier'); if (nb) for (const e of near(P.x, P.y, 45 + nb * 3)) { e.slow = Math.max(e.slow, Math.min(0.6, 0.2 + nb * 0.02)); e.slowT = Math.max(e.slowT, 0.3); }
    }
    Object.assign(FIRE, {
      irrlicht(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(170); const a = e ? Math.atan2(e.y - P.y, e.x - P.x) : rnd(0, TAU); const s2 = schuss(st, P.x, P.y - 6, a + rnd(-0.4, 0.4), st.spd, { shape: 'irrlicht', col: '#c8f0b0', r: 4, life: 2.2, pierce: 99, rehit: 99, boomer: 0.75 }); s2.target = e; } },
      blutdolch(st) { const skip = new Set(); for (let i = 0; i < st.n; i++) { const e = nearest(P.x, P.y, st.area + 8, skip); if (!e) break; skip.add(e); const a = Math.atan2(e.y - P.y, e.x - P.x); linie({ m: { ...st.m, blutdolch: 1 } }, P.x, P.y, a, Math.min(st.area, Math.hypot(e.x - P.x, e.y - P.y) + e.r), 4, st.dmg, '#ff6060', 'stoss'); } },
      schattenklinge(st) { const c = enemies.filter((e) => !e.dead && Math.abs(e.x - P.x) < st.area && Math.abs(e.y - P.y) < st.area * 0.8); for (let i = 0; i < st.n && c.length; i++) { const e = c.splice(Math.floor(Math.random() * c.length), 1)[0]; fx.push({ k: 'hieb', x: e.x - 8, y: e.y, r: 16, a: rnd(0, TAU), s: 1.2, t: 0, life: 0.2, col: '#b0a0e0' }); hit(e, st.dmg, { ...st.m, krit: (st.m.krit || 0) + 0.25 }, e.x, e.y); } },
      harpune(st) { const e = nearest(P.x, P.y, 280); const a0 = e ? Math.atan2(e.y - P.y, e.x - P.x) : facing(); for (let i = 0; i < st.n; i++) schuss(st, P.x, P.y, a0 + (i - (st.n - 1) / 2) * 0.18, st.spd, { shape: 'haken', col: '#a8c0d0', r: 4, life: 1.2 }); },
      lawine(st) { const a = facing(); for (let i = 0; i < st.n; i++) schuss(st, P.x, P.y, a + (i - (st.n - 1) / 2) * 0.35, st.spd, { shape: 'schneeball', col: '#f0f8ff', r: st.area, life: 3, pierce: 99, rehit: 0.6, grow: st.area * 0.9, rmax: st.area * 4 }); },
      vulkanherz(st) { shake = Math.max(shake, 2); for (let i = 0; i < st.n; i++) { const e = randomEnemy(150); const x = e ? e.x + rnd(-15, 15) : P.x + rnd(-110, 110), y = e ? e.y + rnd(-12, 12) : P.y + rnd(-80, 80); fx.push({ k: 'stern', x, y, t: 0, life: 0.45 }); spaeter(0.45, () => { blast(x, y, st.area, st.dmg * 2, { m: st.m, col: '#ff7a3a', kind: 'krater', life: 0.4 }); zones.push({ x, y, r: st.area, kind: 'gift', col: '#ff5a1a', life: st.dur, t: 0, tick: 0, dmg: st.dmg, m: st.m }); }); } },
      spinnennetz(st) { for (let i = 0; i < st.n; i++) { const e = randomEnemy(160); const tx = e ? e.x : P.x + rnd(-100, 100), ty = e ? e.y : P.y + rnd(-80, 80); fx.push({ k: 'netzflug', x: P.x, y: P.y, x2: tx, y2: ty, t: 0, life: 0.3 }); spaeter(0.3, () => zones.push({ x: tx, y: ty, r: st.area, kind: 'netz', life: st.dur, t: 0, tick: 0, dmg: st.dmg, m: st.m })); } },
      wirbelklinge(st) { for (let i = 0; i < st.n; i++) shots.push(mkShot({ x: P.x, y: P.y, spiral: { a: (i / st.n) * TAU + t * 2, r: 6, w: 4.5, v: st.spd * 0.45 }, r: 5, dmg: st.dmg, life: 1.8, pierce: 99, rehit: 99, shape: 'axt', col: '#e0e8f0', m: st.m, split: st.m.split || 0 })); },
      gewitterwolke(st, w) { const c = near(P.x, P.y - 20, st.area); for (let i = 0; i < st.n && c.length; i++) { const e = c.splice(Math.floor(Math.random() * c.length), 1)[0]; fx.push({ k: 'blitz', x: P.x + rnd(-10, 10), y: P.y - 34, x2: e.x, y2: e.y, t: 0, life: 0.18 }); hit(e, st.dmg, st.m, e.x, e.y); } w.state.blitz = 0.15; },
      baerenfalle(st) { const have = zones.filter((z) => z.kind === 'falle').length; for (let i = 0; i < st.n && have + i < 6 + st.n * 2; i++) zones.push({ x: P.x - P.fx * 16 + rnd(-10, 10), y: P.y - P.fy * 16 + rnd(-8, 8), r: 7, kind: 'falle', life: st.dur, t: 0, trig: st.area, dmg: st.dmg, m: st.m }); },
      prisma(st) { let cur = { x: P.x, y: P.y - 6 }; const seen = new Set(); for (let i = 0; i <= st.n; i++) { const e = nearest(cur.x, cur.y, i === 0 ? st.area : 110, seen); if (!e) break; seen.add(e); linie(st, cur.x, cur.y, Math.atan2(e.y - cur.y, e.x - cur.x), Math.hypot(e.x - cur.x, e.y - cur.y), 3, st.dmg * (i === 0 ? 1 : 0.75), i % 2 ? '#c8e8ff' : '#ffe8f8', 'strahl'); cur = e; } },
      totenglocke(st) { blast(P.x, P.y, st.area, st.dmg, { m: st.m, col: '#b0a0d8', kind: 'welle', life: 0.5 }); },
    });
    function syncSummons(kind, n, st) {
      const mine = summons.filter((s) => s.kind === kind);
      for (let i = mine.length; i < n; i++) summons.push({ kind, x: P.x + rnd(-20, 20), y: P.y + rnd(-20, 20), st, cd: 0, a: (i / n) * TAU, life: 1e9 });
      for (const s of mine) s.st = st;
    }

    /* ───────── Legenden ───────── */
    const LFIRE = {
      blutmond(L, w) { const ws = near(P.x, P.y, 130 * L.area); blast(P.x, P.y, 130 * L.area, L.dmg * 1.2, { m: { ...L.m, bleed: 10 * L.k }, col: '#ff4050', kind: 'welle', life: 0.5 }); heal(Math.min(15, ws.length * 0.6)); w.t = 2.5; },
      schattenheer(L, w) { for (let i = 0; i < 2; i++) { const e = randomEnemy(180); if (!e) break; fx.push({ k: 'hieb', x: e.x - 10, y: e.y, r: 20, a: rnd(0, TAU), s: 1.3, t: 0, life: 0.22, col: '#a090d0' }); SZ.kritT = Math.max(SZ.kritT, 0.01); hit(e, L.dmg * 1.1, L.m, e.x, e.y); } w.t = 0.35; },
      urgewalt(L, w) { const e = randomEnemy(200), x = e ? e.x : P.x + rnd(-140, 140), y = e ? e.y : P.y + rnd(-100, 100), feuer = Math.random() < 0.5; fx.push({ k: 'stern', x, y, t: 0, life: 0.6 }); spaeter(0.6, () => { blast(x, y, 50 * L.area, L.dmg * 2.2, { m: feuer ? { ...L.m, burn: 20 * L.k } : { ...L.m, frost: 0.8, freeze: 0.6 }, col: feuer ? '#ff8040' : '#c8f0ff', kind: 'krater', life: 0.5 }); if (feuer) zones.push({ x, y, r: 40 * L.area, kind: 'gift', col: '#ff5a1a', life: 3, t: 0, tick: 0, dmg: L.dmg * 0.3, m: { burn: 10 } }); shake = Math.max(shake, 3); }); w.t = 0.7; },
      feuersturm(L, w) { const n = 8, have = shots.filter((s) => s.leg === 'feuersturm'); if (have.length < n) for (let i = have.length; i < n; i++) shots.push(mkShot({ x: P.x, y: P.y, leg: 'feuersturm', orbit: { a: (i / n) * TAU, r: 78 * L.area, w: 3.4 }, r: 6, dmg: L.dmg, life: 1e9, pierce: 99, rehit: 0.3, shape: 'glut', col: '#ff7a2a', m: { ...L.m, burn: (L.m.burn || 0) + 12 * L.k } })); for (const s of have) { s.dmg = L.dmg; s.orbit.r = 78 * L.area; } w.t = 1; },
      ewigerwinter(L, w) { blast(P.x, P.y, 230 * L.area, L.dmg * 1.5, { m: { ...L.m, frost: 0.8, freeze: 1 }, col: '#d8f8ff', kind: 'welle', life: 0.7 }); w.t = 6; },
      gewitterzorn(L, w) { for (let i = 0; i < 3; i++) { const e = randomEnemy(200); if (!e) break; fx.push({ k: 'einschlag', x: e.x, y: e.y, t: 0, life: 0.2 }); blast(e.x, e.y, 22, L.dmg, { m: { ...L.m, chain: (L.m.chain || 0) + 2 }, quiet: true }); } w.t = 0.18; },
      wildejagd(L, w) { const st = { dmg: L.dmg * 0.9, spd: 300, m: L.m, area: 20 }; const mine = summons.filter((s) => s.kind === 'jagdwolf'); for (let i = mine.length; i < 4; i++) summons.push({ kind: 'jagdwolf', x: P.x, y: P.y, st, cd: 0, a: 0, life: 1e9 }); for (const s of mine) s.st = st; w.t = 1; },
      weltenwurzel(L, w) { for (let i = 0; i < 5; i++) { const e = randomEnemy(180); if (!e) break; blast(e.x, e.y, 30 * L.area, L.dmg, { m: { ...L.m, stun: 0.8 }, col: '#6acf4a', kind: 'wurzel', life: 0.5 }); } heal(1.6 * L.k); w.t = 0.8; },
      klingentanz(L, w) { const have = shots.filter((s) => s.leg === 'klingen'); if (have.length < 6) for (let i = have.length; i < 6; i++) shots.push(mkShot({ x: P.x, y: P.y, leg: 'klingen', orbit: { a: (i / 6) * TAU, r: 42 * L.area, w: 6 }, r: 5, dmg: L.dmg * 0.6, life: 1e9, pierce: 99, rehit: 0.25, shape: 'messer', col: '#ffffff', m: L.m })); for (const s of have) s.dmg = L.dmg * 0.6; for (let i = 0; i < 8; i++) schuss({ dmg: L.dmg * 0.5, pierce: 2, bounce: 0, m: L.m }, P.x, P.y, (i / 8) * TAU + t, 420, { shape: 'messer', col: '#ffffff', life: 0.6 }); w.t = 0.45; },
      seuchenwind(L, w) { blast(P.x, P.y, 120 * L.area, L.dmg * 0.25, { m: { ...L.m, poison: (L.m.poison || 0) + 10 * L.k }, quiet: true }); w.t = 0.4; },
      totentanz(L, w) { geist(P.x + rnd(-20, 20), P.y + rnd(-20, 20), L.dmg * 0.7); w.t = 0.22; },
      ahnenhammer(L, w) { blast(P.x, P.y, 260 * L.area, L.dmg * 3, { m: { ...L.m, stun: 1 }, col: '#f0d8a0', kind: 'beben', life: 0.6 }); shake = 8; w.t = 4; },
      sonnenrad(L, w) { w.state.a = (w.state.a || 0) + 0.1 * 2.2; for (let i = 0; i < 4; i++) linie({ m: L.m }, P.x, P.y, w.state.a + (i / 4) * TAU, 170 * L.area, 6, L.dmg * 0.35, '#fff4c0', 'strahl'); w.t = 0.1; },
      pfeilregen(L, w) { for (let i = 0; i < 3; i++) { const x = P.x + P.fx * 60 + rnd(-90, 90), y = P.y + P.fy * 60 + rnd(-70, 70); fx.push({ k: 'pfeilfall', x, y, t: 0, life: 0.15 }); spaeter(0.15, () => blast(x, y, 12, L.dmg * 0.6, { m: L.m, quiet: true })); } w.t = 0.1; },
      sturmwirbel(L, w) { const have = shots.filter((s) => s.leg === 'wirbel'); if (have.length < 6) for (let i = have.length; i < 6; i++) shots.push(mkShot({ x: P.x, y: P.y, leg: 'wirbel', orbit: { a: (i / 6) * TAU, r: 95 * L.area, w: 2.6 }, r: 8, dmg: L.dmg, life: 1e9, pierce: 99, rehit: 0.35, shape: i % 2 ? 'axt' : 'bumerang', col: '#e0c8a0', m: L.m })); for (const s of have) { s.dmg = L.dmg; s.orbit.r = 95 * L.area; } w.t = 1; },
    };

    /* ───────── Helfer aus dem Dorf / Begleiter ───────── */
    const helferListe = (opts.helfer || []).filter((h) => h && h.name).slice(0, 4).map((h) => ({ ...h, cv: h.look ? sheetCanvas({ ...h.look }) : null, art: HELFER_ART(h.beruf) }));
    let helferT = 18, helferIdx = 0, aktiv = null;
    function helferKommt() {
      const h = helferListe[helferIdx++ % helferListe.length];
      aktiv = { ...h, x: P.x - 30, y: P.y - 10, t: 0, life: 12, cd: 0 };
      meldung(`${h.name} ${h.art[1]}!`, '#9fd8ff', true);
      if (h.art[0] === 'heilen') heal(P.maxhp * 0.35);
    }
    function helferTick(dt) {
      const a = aktiv; a.t += dt; a.cd -= dt;
      const tx = P.x - P.fx * 26 + Math.cos(t * 2) * 6, ty = P.y - P.fy * 26 - 6; a.x += (tx - a.x) * Math.min(1, dt * 4); a.y += (ty - a.y) * Math.min(1, dt * 4);
      const D = 22 * ST.dmg * (1 + lvl * 0.04);
      if (a.cd <= 0) {
        const k = a.art[0];
        if (k === 'pfeile') { for (let i = 0; i < 10; i++) schuss({ dmg: D, pierce: 1, bounce: 0, m: {} }, a.x, a.y, (i / 10) * TAU + t, 320, { shape: 'pfeil', col: '#e8e0c8', life: 1 }); a.cd = 0.8; }
        else if (k === 'schlag') { blast(a.x, a.y, 70, D * 2.2, { m: { stun: 0.5, knock: 40 }, col: '#d8b888', kind: 'beben', life: 0.4 }); shake = Math.max(shake, 2); a.cd = 1.1; }
        else if (k === 'heilen') { heal(P.maxhp * 0.04); blast(a.x, a.y, 60, D * 0.6, { m: { curse: 0.2 }, col: '#9ff0a0', kind: 'welle', life: 0.4 }); a.cd = 1; }
        else if (k === 'aexte') { for (let i = 0; i < 3; i++) shots.push(mkShot({ x: a.x, y: a.y, orbit: { a: (i / 3) * TAU, r: 40, w: 5, um: a }, r: 6, dmg: D, life: 1.2, pierce: 99, rehit: 0.3, shape: 'axt', col: '#c8c0b0', m: {} })); a.cd = 1.2; }
        else if (k === 'lied') { a.cd = 99; buffT = a.life; meldung('Alle Waffen 40 % schneller!', '#9fd8ff'); }
        else { blast(a.x, a.y, 120, D, { m: { knock: 80, curse: 0.25 }, col: '#ffd8a0', kind: 'welle', life: 0.5 }); a.cd = 2; }
      }
      if (a.t >= a.life) aktiv = null;
    }
    let buffT = 0, shake = 0;

    /* ───────── Jeder Gegner kämpft auf seine Art (opts.eigen = Reich). Nichts wird erklärt, man merkt es ───────── */
    const EIG = opts.eigen && ['falbenbund', 'deichbund', 'kapitaensrat', 'freibeuter', 'moosherz', 'rabenfels', 'salzbund', 'ostmark', 'nebelmoor'].includes(opts.eigen) ? opts.eigen : '';
    const EG = { t: 18, flucht: 0, jagd: 0, ang: 0, fluten: [], boote: [], ufer: -112, raben: [], spurT: 0 };
    const sagen = (id, text, farbe) => { if (!EG[id]) { EG[id] = true; meldung(text, farbe); } };
    const einfach = (e) => !e.boss && !e.elite && !e.spez;
    if (EIG === 'deichbund') for (let i = 0; i < 9; i++) EG.fluten.push({ x: i < 3 ? [-95, 105, 20][i] : rnd(-420, 420), y: i < 3 ? [70, -60, 150][i] : rnd(-420, 420), r: rnd(40, 85), ph: rnd(0, TAU) });
    if (EIG === 'kapitaensrat') for (let i = 0; i < 4; i++) EG.boote.push(-170 + i * 115);
    let zivilS = null; const zivil = () => pick(zivilS || (zivilS = [['#c8a878', '#6a5a3a', 'hut'], ['#7a9a6a', '#4a3e30', 'kopftuch'], ['#b08a5a', '#5a4a3a', null]].map(([top, legs, hat]) => ({ kind: 'mensch', scale: 1, cv: sheetCanvas({ skin: '#d9a27a', hair: '#6b4528', hairStyle: 'kurz', top, legs, boots: '#3a2a1e', belt: '#3a2618', apron: '#d8ccb0', hat, hatColor: '#8a7a5a' }) }))));
    const imWasser = (x, y) => EIG === 'kapitaensrat' ? x < EG.ufer + Math.sin(y * 0.03) * 8 : EIG === 'deichbund' && EG.fluten.some((f) => { const q = flutR(f); return ((x - f.x) / q) ** 2 + ((y - f.y) / (q * 0.62)) ** 2 < 1; });
    const flutR = (f) => f.r * Math.min(1, t / 25) * (0.75 + 0.35 * Math.sin(t / 7 + f.ph));
    function eigenTick(dt) {
      if (!EIG) return; EG.t -= dt; if (EG.flucht > 0) { EG.flucht -= dt; if (EG.flucht <= 0) eigenKehrt(); } if (EG.jagd > 0) EG.jagd -= dt;
      if (EIG === 'deichbund') for (const f of EG.fluten) if (Math.abs(f.x - P.x) > 460 || Math.abs(f.y - P.y) > 460) { f.x = P.x + rnd(-400, 400); f.y = P.y + rnd(-400, 400); f.ph = -t / 7 - 1.57; }
      if (EIG === 'kapitaensrat') EG.boote = EG.boote.map((y) => y < P.y - 260 ? y + 460 : y > P.y + 260 ? y - 460 : y);
      if (EIG === 'rabenfels') { for (const v of EG.raben) { v.x += v.vx * dt; v.y += v.vy * dt; v.l -= dt; } EG.raben = EG.raben.filter((v) => v.l > 0); }
      if (EG.t > 0 || enemies.length > 480) return;
      const a = rnd(0, TAU), n = Math.round(5 + effT() / 60 * 1.3); spawnAcc -= n * 0.8; // kommt statt anderer, nicht dazu
      if (EIG === 'falbenbund') { EG.t = 44; EG.flucht = 4.2; EG.ang = a; sagen('a', 'Sie laufen davon …', '#e8d8a0'); }
      else if (EIG === 'moosherz') { EG.t = 34; const c = Math.cos(a), q = Math.sin(a), D = Math.max(VW, VH) * 0.55; for (let i = 0; i < n; i++) { const e = spawn(i % 3 === 1 ? 'tank' : 'laeufer', { ang: a }), v = (i - (n - 1) / 2) * 15; e.x = P.x + c * D - q * v; e.y = P.y + q * D + c * v; e.reihe = [-c, -q]; e.reiheT = 7; } sagen('a', 'Schild an Schild kommen sie näher.', '#e8c878'); }
      else if (EIG === 'ostmark') { EG.t = 30; const c = Math.cos(a), q = Math.sin(a), D = Math.max(VW, VH) * 0.62; for (let i = 0; i < n; i++) { const e = spawn('schnell', { ang: a }), k = Math.ceil(i / 2), v = (i % 2 ? 1 : -1) * k * 12; e.x = P.x + c * (D + k * 14) - q * v; e.y = P.y + q * (D + k * 14) + c * v; e.reihe = [-c, -q]; e.reiheT = 2.6; e.keil = true; } shake = Math.max(shake, 2); sagen('a', 'Der Boden zittert.', '#f0a080'); }
      else if (EIG === 'rabenfels') { EG.t = 21; for (let i = 0; i < 7; i++) EG.raben.push({ x: P.x + rnd(-60, 60), y: P.y + rnd(-50, 50), vx: rnd(-130, 130), vy: rnd(-170, -90), l: 1.7 }); sagen('a', 'Die Raben fliegen auf.', '#c8c8d8'); spaeter(0.9, () => { const c = Math.cos(a), q = Math.sin(a); for (let i = -3; i <= 3; i++) gefahr(P.x + c * i * 42 + rnd(-10, 10), P.y + q * i * 32 + rnd(-10, 10), 22, 1.15, 12 * (1 + effT() / 260)); }); }
      else if (EIG === 'freibeuter') { EG.t = 26; for (let i = 0; i < Math.round(n * 0.7); i++) { const e = spawn(Math.random() < 0.5 ? 'laeufer' : 'schnell', {}); e.maske = true; e.echt = e.spr; e.spr = zivil(); } }
      else EG.t = 15;
    }
    function eigenKehrt() { EG.jagd = 3; const n = Math.round(4 + effT() / 60 * 1.1), a = EG.ang; for (let i = 0; i < n; i++) spawn('schnell', { ang: a + rnd(-0.35, 0.35) }); shake = Math.max(shake, 3); sagen('b', '… und kommen von der anderen Seite zurück!', '#ffc070'); }
    // liefert den Faktor fürs Tempo und ändert bei Bedarf die Richtung
    function eigenGang(e, dx, dy, d, v, dt) {
      if (!EIG) return; let k = 1;
      if (e.reiheT > 0) { e.reiheT -= dt; const T = e.keil ? 2.3 : 0.9; v[0] = e.reihe[0] * e.spd * T; v[1] = e.reihe[1] * e.spd * T; return; }
      if (e.maske) { if (d < 62) { e.maske = false; e.spr = e.echt; e.flash = 0.25; e.sq = 0.3; e.dashing = 0.35; e.dvx = dx / d * e.spd * 3; e.dvy = dy / d * e.spd * 3; fx.push({ k: 'ring', x: e.x, y: e.y, r: 16, t: 0, life: 0.3, col: '#f0c850' }); sagen('m', 'Moment. Der hat ja einen Säbel!', '#f0c850'); } else k = 0.55; }
      if (EG.flucht > 0 && einfach(e)) k = -1.35; else if (EG.jagd > 0 && einfach(e)) k = 1.15;
      if (imWasser(e.x, e.y)) k *= EIG === 'kapitaensrat' ? 0.9 : 0.66;
      v[0] *= k; v[1] *= k;
    }
    function eigenTod(e) { if (EIG === 'salzbund' && (e.elite || e.spez || e.boss)) { EG.flucht = 0; for (const o of enemies) if (!o.dead && einfach(o) && Math.random() < 0.45) o.geht = 1; sagen('a', 'Der Hauptmann ist gefallen. Die Söldner rechnen neu.', '#a0e0d8'); } }
    function eigenBoden(cx, cy) {
      if (EIG === 'deichbund') for (const f of EG.fluten) { const q = flutR(f); if (q < 4) continue; for (let y = -q * 0.62; y < q * 0.62; y += 2) { const w = q * Math.sqrt(Math.max(0, 1 - (y / (q * 0.62)) ** 2)) + Math.sin(y * 0.4 + f.ph) * 3; g.fillStyle = 'rgba(64,112,140,.62)'; g.fillRect(Math.round(f.x - w), Math.round(f.y + y), Math.round(w * 2), 2); } g.fillStyle = 'rgba(210,232,240,.5)'; for (let i = 0; i < 7; i++) { const a = f.ph + i * 2.4; g.fillRect(Math.round(f.x + Math.cos(a) * q * 0.6 + Math.sin(t + i) * 4), Math.round(f.y + Math.sin(a) * q * 0.34), 7, 1); } }
      if (EIG === 'kapitaensrat' && cx < EG.ufer + 20) { for (let y = Math.floor(cy / 4) * 4; y < cy + VH; y += 4) { const u = EG.ufer + Math.sin(y * 0.03) * 8 + Math.sin(t * 1.3 + y * 0.05) * 3; g.fillStyle = '#d8c48e'; g.fillRect(Math.round(u), y, 26, 4); g.fillStyle = '#2f7f9c'; g.fillRect(cx, y, Math.round(u - cx), 4); g.fillStyle = 'rgba(240,250,250,.75)'; g.fillRect(Math.round(u) - 3, y, 3, 4); } for (const b of EG.boote) { const x = EG.ufer - 24, y = b + Math.sin(t * 1.5 + b) * 1.5; g.fillStyle = '#6a4628'; g.fillRect(x - 18, y, 38, 7); g.fillStyle = '#8a6238'; g.fillRect(x - 20, y - 2, 42, 3); g.fillStyle = '#3a2a1a'; g.fillRect(x - 2, y - 34, 2, 33); g.fillStyle = '#f0e6cc'; for (let i = 0; i < 22; i++) g.fillRect(x, y - 32 + i, 4 + Math.round(Math.sin(i / 22 * 3.1) * 13), 1); g.fillStyle = '#9a5ab0'; g.fillRect(x, y - 24, 14, 4); } }
    }
    // Himmel über dem Kampf: Morgengrauen, Nacht, Nebel, Regen und Schnee
    const regen = ['regen', 'gewitter', 'sturm'].includes(opts.wetter), schneit = ['schnee', 'schneesturm'].includes(opts.wetter), spaet = opts.stunde != null && (opts.stunde >= 18 || opts.stunde < 7);
    function himmel() {
      if (EIG === 'kapitaensrat' && t < 110) { const a = 1 - t / 110, q = g.createLinearGradient(0, 0, VW, 0); q.addColorStop(0, `rgba(255,150,110,${0.3 * a})`); q.addColorStop(1, `rgba(40,40,90,${0.34 * a})`); g.fillStyle = q; g.fillRect(0, 0, VW, VH); } else if (spaet) { g.fillStyle = 'rgba(16,22,60,.24)'; g.fillRect(0, 0, VW, VH); }
      if (EIG === 'nebelmoor' || opts.wetter === 'nebel') { const R = EIG === 'nebelmoor' ? 128 + Math.sin(t / 5) * 22 : 185, q = g.createRadialGradient(VW / 2, VH / 2, R * 0.55, VW / 2, VH / 2, R * 1.35); q.addColorStop(0, 'rgba(190,204,208,0)'); q.addColorStop(1, `rgba(178,194,198,${EIG === 'nebelmoor' ? 0.86 : 0.5})`); g.fillStyle = q; g.fillRect(0, 0, VW, VH); }
      if (regen) { g.fillStyle = 'rgba(190,212,236,.34)'; const z = opts.wetter === 'sturm' ? 60 : 20; for (let i = 0; i < 90; i++) { const p = (t * 1.7 + i * 0.618) % 1; g.fillRect(((i * 97 + p * z) % VW) | 0, (p * (VH + 20) - 10) | 0, 1, 5); } }
      if (schneit) { g.fillStyle = 'rgba(246,249,255,.8)'; const st = opts.wetter === 'schneesturm', v = st ? 0.6 : 0.13; for (let i = 0; i < (st ? 170 : 70); i++) { const p = (t * v + i * 0.618) % 1; g.fillRect(((i * 97 + p * (st ? 240 : 30) + Math.sin(t + i) * 5) % VW) | 0, (p * (VH + 20) - 10) | 0, st ? 2 : 1, 1 + i % 2); } }
    }

    /* ───────── Gegner erzeugen ───────── */
    function scale() { const f = zeitS() / 60, fr = effT() / 60, diff = ([0.75, 0.75, 1, 1.35][schwer] || 1) * milde; const erwartet = 1 + fr * 4.5, vor = Math.max(0, (lvl - erwartet) / 10), nach = Math.max(0, (erwartet * 0.7 - lvl) / 10); return (1 + 0.22 * f + 0.09 * f * f) * diff * (1 + Math.min(1.5, vor) * 0.6) * (1 - Math.min(0.35, nach * 0.25)); }
    function spawnPos(ang, extra, opt) {
      if (EIG === 'kapitaensrat' && !opt.boss && !marsch && (opt.ang != null || Math.random() < 0.55) && P.x - EG.ufer < 620) { const b = pick(EG.boote); return { x: EG.ufer + rnd(-14, 10), y: b + rnd(-26, 26) }; }
      if (!marsch || opt.boss) return { x: P.x + Math.cos(ang) * (VW / 2 + extra), y: P.y + Math.sin(ang) * (VH / 2 + extra) };
      const r = opt.ang != null ? 0.5 : Math.random();
      if (r < 0.68) return { x: P.x + VW / 2 + extra + rnd(0, 60), y: rnd(-KORR + 6, KORR - 6) };
      if (r < 0.9) return { x: P.x + rnd(-VW / 2, VW / 2), y: Math.random() < 0.5 ? -KORR - 10 : KORR + 10 };
      return { x: P.x - VW / 2 - extra, y: rnd(-KORR + 6, KORR - 6) };
    }
    function spawn(art, opt = {}) {
      const A = ARCH[art], d = GS[art], ang = opt.ang ?? rnd(0, TAU), extra = rnd(14, 40);
      const k = scale(), elite = !!opt.elite, boss = !!opt.boss;
      const hp = A.hp * k * (elite ? 14 : 1) * (boss ? 120 + t * 0.25 : 1);
      const e = { id: nextId++, arch: art, name: boss ? d[0] : (elite ? 'Anführer: ' : '') + d[0], ...spawnPos(ang, extra, opt), r: A.r * (elite ? 1.6 : 1) * (boss ? 2.6 : 1), hp, maxhp: hp, spd: A.spd * (1 + Math.min(0.5, zeitS() / 600)) * (boss ? 0.9 : 1), dmg: A.dmg * (1 + zeitS() / 400) * (boss ? 2 : elite ? 1.5 : 1) * ([1, 0.8, 1, 1.25][schwer] || 1), xp: A.xp * (elite ? 25 : 1) * (boss ? 80 : 1), elite, boss, kx: 0, ky: 0, slow: 0, slowT: 0, freezeT: 0, stunT: 0, burnDps: 0, burnT: 0, poisonN: 0, poisonDps: 0, poisonT: 0, bleedN: 0, bleedDps: 0, bleedT: 0, curse: 0, curseT: 0, flash: 0, anim: rnd(0, 2), shootT: rnd(1.5, 3), chargeT: rnd(3, 6), col: typeof d[1] === 'string' ? d[2] : (d[1].top || '#888'), spr: sprFor(art, boss), wob: rnd(0, TAU) };
      enemies.push(e); return e;
    }
    function spawnSpezial() {
      const liste = SPEZIAL[opts.gegner] || SPEZIAL.wald, d = liste[spezialNr++ % liste.length];
      const e = spawn('tank', { elite: true }); e.elite = false; e.spez = d; e.name = d.name; e.col = d.col;
      e.hp = e.maxhp = e.maxhp * 2.4; e.r *= 1.25; e.dmg *= 1.2; e.xp *= 1.6; e.spezT = 2; e.gross = 1.9;
      if (marsch) { e.x = P.x + VW / 2 + 30; e.y = rnd(-KORR + 20, KORR - 20); }
      meldung(`${d.name} erscheint – ${d.text}!`, d.col, true); return e;
    }
    function spezFaehigkeit(e, dt, d) {
      e.spezT -= dt; if (e.spezT > 0) return;
      const fa = e.spez.fa;
      if (fa === 'heiler') { e.spezT = 1.2; let n = 0; for (const o of near(e.x, e.y, 110)) if (o !== e && !o.boss) { o.hp = Math.min(o.maxhp, o.hp + o.maxhp * 0.08); n++; } e.hp = Math.min(e.maxhp, e.hp + e.maxhp * 0.006); if (n && onScreen(e.x, e.y)) fx.push({ k: 'ring', x: e.x, y: e.y, r: 110, t: 0, life: 0.4, col: '#9ff0a0' }); }
      else if (fa === 'beschwoerer') { e.spezT = 4.5; if (enemies.length < 420) { const art = GS.laeufer ? (Math.random() < 0.5 ? 'laeufer' : 'schwarm') : 'laeufer'; for (let i = 0; i < 5; i++) { const c = spawn(art, {}); const a = rnd(0, TAU); c.x = e.x + Math.cos(a) * 18; c.y = e.y + Math.sin(a) * 14; } fx.push({ k: 'ring', x: e.x, y: e.y, r: 24, t: 0, life: 0.35, col: e.col }); } }
      else if (fa === 'bomben') { e.spezT = 3.2; if (d < 260) for (let i = 0; i < 4; i++) gefahr(P.x + P.fx * 25 + rnd(-45, 45), P.y + P.fy * 25 + rnd(-35, 35), 24, 1.2, e.dmg * 1.1); }
      else if (fa === 'springer') { e.spezT = 5; if (d < 150) { const hx = P.x, hy = P.y; gefahr(hx, hy, 34, 1.0, e.dmg * 1.6); e.stunT = 1.0; spaeter(1.0, () => { if (!e.dead) { e.x = hx; e.y = hy; shake = Math.max(shake, 3); fx.push({ k: 'ring', x: hx, y: hy, r: 34, t: 0, life: 0.3, col: e.col }); } }); } }
      else e.spezT = 99;
    }
    function mix() {
      const f = effT() / 60, r = Math.random();
      if (f < 0.6) return r < 0.7 ? 'laeufer' : 'schwarm';
      if (f < 1.5) return r < 0.5 ? 'laeufer' : r < 0.75 ? 'schnell' : 'schwarm';
      const sch = f < 4 ? 0.07 : 0.18, tk = 0.11;
      return r < 1 - sch - tk - 0.46 ? 'laeufer' : r < 1 - sch - tk - 0.24 ? 'schnell' : r < 1 - sch - tk ? 'schwarm' : r < 1 - sch ? 'tank' : 'schuetze';
    }
    function spawnTick(dt) {
      if (enemies.length > 600) return;
      const T = effT(), f = T / 60, rate = Math.min(48, (1.1 + f * 1.05 + f * f * 0.13) * ([0, 0.8, 1, 1.2][schwer] || 1) * milde);
      spawnAcc += rate * dt * (enemies.length > 200 ? 0.55 : 1) * (f < 3 ? 0.85 : 1);
      while (spawnAcc >= 1) { spawnAcc--; const a = mix(); if (a === 'schwarm') { spawnAcc -= 1; const ang = rnd(0, TAU); for (let i = 0; i < 3; i++) spawn('schwarm', { ang: ang + rnd(-0.2, 0.2) }); } else spawn(a); }
      if (T >= waveAt) { const gross = Math.round(waveAt / 60) % 5 === 0; waveAt += 60; meldung(gross ? 'Eine gewaltige Welle rollt heran!' : 'Eine Welle rollt heran!', '#ff9a7a', gross); const n = Math.round((20 + Math.floor(f * 12)) * (gross ? 2.5 : 1)); const a0 = marsch ? 0 : rnd(0, TAU), breite = gross ? TAU : 2.4; for (let i = 0; i < n; i++) spawn(f > 2 ? pick(['laeufer', 'schnell', 'tank']) : 'laeufer', { ang: a0 + (i / n - 0.5) * breite }); }
      if (T >= spezialAt) { spezialAt += 180; if (!(bossOut && enemies.some((x) => x.boss && !x.dead))) spawnSpezial(); }
      if (T >= eliteAt) { eliteAt += 120; const e = spawn(pick(['laeufer', 'tank']), { elite: true }); meldung(`${e.name} taucht auf!`, '#ffb070'); }
      if (!bossOut && (marsch ? fortschritt >= strecke * 0.85 : T >= bossAt)) { bossOut = true; const e = spawn('tank', { boss: true }); if (marsch) { e.x = strecke + 40; e.y = 0; } e.spr = sprFor('boss', true); e.name = opts.boss || GS.boss[0]; e.col = typeof GS.boss[1] === 'string' ? GS.boss[2] : '#a02828'; meldung(`${e.name} erscheint!`, '#ff6060', true); SFX.boss(); shake = Math.max(shake, 6); flash('rgba(160,20,20,.25)'); if (endlos) { bossOut = false; bossAt += 300; } }
    }

    /* ───────── Level-Ups ───────── */
    function gewicht(it) {
      const o = owned.get(it.id); let w = 1;
      if (o) w = 3 + (it.typ === 'waffe' ? 0.6 : 0);
      else {
        const partner = partnerVon(it.id).some((p) => owned.has(p)); if (partner) w = 2.6;
        else if (it.tags.some((tg) => (ST.sets[tg] || 0) > 0)) w = 1.4;
        if (owned.size < 3 && it.typ === 'waffe') w *= 1.8;
      }
      for (const l of LEGENDEN) if (l.braucht.includes(it.id) && l.braucht.filter((b) => owned.has(b)).length >= 2) w *= 1.8;
      if (sw.tag && it.tags.includes(sw.tag)) w *= o ? 1.3 : 3;
      return w * (1 + ST.luck * 0.15);
    }
    function seltenheit() { // würfelt die Seltenheit einer Karte; Glück verschiebt nach oben
      const boost = 1 + ST.luck * 0.8; let r = Math.random();
      for (let i = SELTEN.length - 1; i >= 1; i--) { const c = SELTEN[i].chance * boost; if (r < c) return i; r -= c; }
      return 0;
    }
    function angebote(truhe = false) {
      // 3 Karten (mit Glück 4): immer mind. 1 neues Item und 1 Upgrade; ab MAX_ITEMS nur noch Upgrades (Truhe: bis TRUHE_MAX)
      const n = 3 + (Math.random() < Math.min(0.75, ST.luck * 0.6) ? 1 : 0), out = [];
      const upg = ITEMS.filter((it) => owned.has(it.id) && owned.get(it.id).lv < 10);
      const neu = owned.size < (truhe ? TRUHE_MAX : MAX_ITEMS) ? ITEMS.filter((it) => !owned.has(it.id)) : [];
      const zieh = (pool) => { const ws = pool.map(gewicht), sum = ws.reduce((a, b) => a + b, 0); let r = Math.random() * sum, i = 0; while (r > ws[i] && i < ws.length - 1) { r -= ws[i]; i++; } out.push({ it: pool.splice(i, 1)[0], q: seltenheit() }); };
      // Früh eine neue Waffe als Neuzugang, solange man weniger als 3 hat (sonst endet ein Lauf ohne Schadensquelle)
      const waffenZahl = [...owned.keys()].filter((id) => ITEM[id].typ === 'waffe').length;
      if (neu.length) {
        const waffen = waffenZahl < 3 && lvl <= 12 ? neu.filter((it) => it.typ === 'waffe') : [];
        if (waffen.length) { const w = pick(waffen); neu.splice(neu.indexOf(w), 1); out.push({ it: w, q: seltenheit() }); }
        else zieh(neu);
      }
      if (upg.length) zieh(upg);
      // Rest zufällig: neu oder Upgrade
      while (out.length < n && (neu.length || upg.length)) zieh(!upg.length || (neu.length && Math.random() < 0.5) ? neu : upg);
      // Relikt: sehr selten statt der letzten (Zufalls-)Karte
      const frei = RELIKTE.filter((r) => !relics.has(r.id));
      // Waffen-Evolution: ist eine Fusion bereit, erscheint sie als feste Karte (ersetzt die letzte Zufallskarte)
      const fb = fusionBereit();
      if (!truhe && fb.length && out.length > 0) out[out.length - 1] = { fusion: fb[0] };
      if (frei.length && out.length > 2 && Math.random() < 0.008 + ST.luck * 0.006) out[out.length - 1] = { relikt: pick(frei) };
      return out;
    }
    function kombiInfo(it) {
      const hin = [];
      for (const p of partnerVon(it.id)) if (owned.has(p)) hin.push(ITEM[p].name);
      const leg = LEGENDEN.filter((l) => l.braucht.includes(it.id)).map((l) => ({ l, hat: l.braucht.filter((b) => owned.has(b) || b === it.id).length }));
      return { hin, leg: leg.filter((x) => x.hat >= 2) };
    }
    function nimm(id, still = false, q = 0) {
      const o = owned.get(id), bereitVorher = fusionBereit().map((f) => f.id);
      if (o) { o.lv = Math.min(10, o.lv + 1); o.q = Math.max(o.q || 0, q); } else owned.set(id, { id, lv: 1, t: 0.2, st: null, state: {}, q, fused: null });
      const vorher = new Set(aktiveKombis().map((k) => k.key));
      recompute();
      if (!still) { const n2 = owned.get(id); aufstiegAnzeige(ITEM[id], n2.lv, q, !o); }
      for (const k of aktiveKombis()) if (!vorher.has(k.key) && !still && !k.fused) meldung(`Kombi: ${k.name}`, '#a8f0a0');
      for (const f of fusionBereit()) if (!bereitVorher.includes(f.id) && !still) meldung(`${ITEM[f.id].name} ist bereit zur Fusion – öffne eine Truhe!`, '#d8a0ff', true);
      if (ST.lvlHeal) heal(P.maxhp * ST.lvlHeal);
      if (ST.heilVoll) P.hp = P.maxhp;
      renderBar();
    }
    function aktiveKombis() {
      const out = [];
      for (const [id, o] of owned) {
        const it = ITEM[id]; if (o.lv < 2) continue;
        if (it.typ === 'waffe') for (const p of praegungen(id)) out.push({ key: id + '>' + p.von + (p.fused ? '!' : ''), name: p.fused ? fusionsName(id) : kombiName(p.typ, it), waffe: id, von: p.von, typ: p.typ, k: p.k, fused: p.fused });
        else for (const p of partnerVon(id)) { const q = owned.get(p); if (q && ITEM[p].typ === 'gabe' && q.lv >= 2 && id < p) { const fused = o.lv >= 8 && q.lv >= 8; out.push({ key: id + '+' + p + (fused ? '!' : ''), name: `Bund: ${it.name} und ${ITEM[p].name}`, bund: true, a: id, b: p, fused }); } }
      }
      return out;
    }
    function kombiName(typ, it) { const a = PRAEG[typ].adj, st0 = a.slice(0, -1), g2 = it.gen || 'm'; return `${g2 === 'm' ? st0 + 'er' : g2 === 'n' ? st0 + 'es' : a} ${it.name}`; }
    function fusionsName(id) { const o = owned.get(id); return o?.fused ? `${PRAEG[ITEM[o.fused].praeg].fusion}-${ITEM[id].name}` : ITEM[id].name; }
    function fusionBereit() { // Waffe ab Stufe 6 mit aktiver Kombi, noch nicht fusioniert
      const out = [];
      for (const [id, o] of owned) { if (ITEM[id].typ !== 'waffe' || o.fused || o.lv < 6) continue; let best = null; for (const p of partnerVon(id)) { const q = owned.get(p); if (q && q.lv >= 2 && (!best || q.lv > owned.get(best).lv)) best = p; } if (best) out.push({ id, partner: best, lv: o.lv }); }
      return out.sort((a, b) => b.lv - a.lv);
    }
    let levelQueue = 0, curOffers = null;
    function levelUp() {
      lvl++; levelQueue++; xp -= xpNeed; xpNeed = Math.round(8 + lvl * 3 + Math.max(0, lvl - 15) * 4 + Math.max(0, lvl - 40) * 6); stufenEffekt();
      if (!modal.hidden) return; zeigeAuswahl();
    }
    function itemIcon(it, big, extra = {}) {
      const o = owned.get(it.id), q = extra.q ?? o?.q ?? 0, fused = extra.fused ?? o?.fused;
      const d = el('div', 'hb-icon' + (big ? ' big' : '') + (it.typ === 'gabe' ? ' gabe' : '') + (fused ? ' fused' : '') + (extra.relikt ? ' relikt' : '') + (q ? ' q' + q : '')); d.style.borderColor = extra.relikt ? '#ffc840' : q ? SELTEN[q].farbe : (it.farbe || '#8a6a40');
      const u = iconURL(it.id); if (u) { const im = new Image(); im.src = u; im.alt = ''; d.append(im); } else d.textContent = it.name.slice(0, 2);
      if (fused && iconURL(fused)) { const b2 = new Image(); b2.src = iconURL(fused); b2.className = 'hb-fbadge'; d.append(b2); }
      return d;
    }
    function renderBar() {
      bar.innerHTML = '';
      const list = [...owned.values()].sort((a, b) => (ITEM[a.id].typ === ITEM[b.id].typ ? b.lv - a.lv : ITEM[a.id].typ === 'waffe' ? -1 : 1));
      const bereit = new Set(fusionBereit().map((f) => f.id)), ks = aktiveKombis();
      for (const o of list) { const it = ITEM[o.id], c = el('div', 'hb-bslot'); c.append(itemIcon(it), el('span', 'hb-blv' + (o.lv >= 10 ? ' max' : ''), o.lv >= 10 ? 'M' : String(o.lv))); if (o.fused) c.classList.add('fused'); else if (bereit.has(o.id)) c.classList.add('bereit'); else if (ks.some((k) => k.waffe === o.id || k.a === o.id || k.b === o.id)) c.classList.add('kombi'); bar.append(c); }
      for (const id of relics) { const r = RELIKTE.find((x) => x.id === id), c = el('div', 'hb-bslot relikt'); c.append(itemIcon({ id, farbe: r.farbe, name: r.name }, false, { relikt: true })); bar.append(c); }
      for (const id of legends.keys()) { const l = LEGENDEN.find((x) => x.id === id), c = el('div', 'hb-bslot leg'); c.append(itemIcon({ id, farbe: l.farbe, name: l.name }), el('span', 'hb-blv max', '★')); bar.append(c); }
    }
    function zeigeAuswahl(neu = true) {
      paused = true; modal.hidden = false; modal.innerHTML = '';
      const box = el('div', 'hb-box');
      if (truheWahl) box.append(el('h3', 'hb-h', 'Truhe geöffnet!'), el('p', 'hb-sub', `Alle Items sind ausgebaut. Wähle ein neues Item. Items: ${owned.size}/${TRUHE_MAX}`));
      else box.append(el('h3', 'hb-h', `Stufe ${lvl}!`), el('p', 'hb-sub', (levelQueue > 1 ? `Noch ${levelQueue} Aufstiege – wähle eine Verbesserung.` : 'Wähle eine Verbesserung.') + ` Items: ${owned.size}/${MAX_ITEMS}`));
      const list = el('div', 'hb-cards'), opts2 = neu || !curOffers ? (curOffers = angebote()) : curOffers;
      if (!opts2.length) { list.append(karteSonder('Kräftigender Trank', 'Alle Items sind ausgebaut. Du wirst vollständig geheilt.', () => { P.hp = P.maxhp; })); }
      for (const of2 of opts2) {
        if (of2.fusion) { const f = of2.fusion, c = el('button', 'hb-card fusion'); const kopf = el('div', 'hb-ckopf'); kopf.append(el('b', null, `${ITEM[f.id].name} + ${ITEM[f.partner].name}`), el('span', 'hb-clv gold', 'Fusion'));
          c.append(kopf, el('div', 'hb-ctext', `Die Waffe verschmilzt mit ${ITEM[f.partner].name} zu einer stärkeren Form. Ihr Effekt wird dadurch verstärkt.`));
          c.addEventListener('click', () => { if (modal.hidden || c.dataset.done) return; c.dataset.done = 1; const o = owned.get(f.id); if (o) o.fused = f.partner; recompute(); renderBar(); meldung(`${ITEM[f.id].name} ist fusioniert!`, '#d8a0ff', true); weiter(); });
          list.append(c); continue; }
        if (of2.relikt) { const r = of2.relikt, c = el('button', 'hb-card relikt'); const kopf = el('div', 'hb-ckopf'); kopf.append(itemIcon({ id: r.id, farbe: r.farbe, name: r.name }, true, { relikt: true }), el('b', null, r.name), el('span', 'hb-clv gold', 'Relikt')); c.append(kopf, el('div', 'hb-ctext', r.text), el('div', 'hb-leg', '✦ Einzigartig – taucht nur selten auf')); c.addEventListener('click', () => { if (modal.hidden || c.dataset.done) return; c.dataset.done = 1; levelQueue = Math.max(0, levelQueue - 1); nimmRelikt(r); }); list.append(c); continue; }
        const it = of2.it, q = of2.q, o = owned.get(it.id), lvN = (o?.lv || 0) + 1, c = el('button', 'hb-card' + (q ? ' q' + q : '')), info = kombiInfo(it);
        if (q) c.style.borderColor = SELTEN[q].farbe;
        const kopf = el('div', 'hb-ckopf'); kopf.append(itemIcon(it, false, { q: Math.max(q, o?.q || 0) }), el('b', null, o?.fused ? fusionsName(it.id) : it.name), el('span', 'hb-clv', o ? `Stufe ${o.lv} → ${lvN}` : 'Neu'));
        c.append(kopf);
        if (q) { const sl = el('div', 'hb-selten', `${SELTEN[q].name} · +${Math.round((SELTEN[q].mult - 1) * 100)} % Wirkung`); sl.style.color = SELTEN[q].farbe; c.append(sl); }
        c.append(el('div', 'hb-ctext', o ? naechste(it, o.lv) : it.text));
        if (it.typ === 'waffe' && !o?.fused && lvN === 6 && partnerVon(it.id).some((p) => (owned.get(p)?.lv || 0) >= 2)) c.append(el('div', 'hb-fus', '✦ Danach bereit zur Fusion – nächste Truhe öffnen'));
        else if (it.typ === 'waffe' && !o?.fused && lvN < 6 && info.hin.length) c.append(el('div', 'hb-fus dim', `✦ Fusion ab Stufe 6 möglich`));
        const tags = el('div', 'hb-tags'); for (const tg of it.tags) { const s = el('span', 'hb-tag', MERKMALE[tg].name + (ST.sets[tg] ? ` ${ST.sets[tg] + (o ? 0 : 1)}` : '')); s.style.borderColor = MERKMALE[tg].farbe; s.style.color = MERKMALE[tg].farbe; tags.append(s); } c.append(tags);
        if (info.hin.length) c.append(el('div', 'hb-combo', `⟷ Kombi mit ${info.hin.join(', ')}`));
        for (const { l, hat } of info.leg) c.append(el('div', 'hb-leg', hat >= 3 ? `★ ${l.name}: alle Teile – je Stufe 6 weckt die Legende` : `★ ${l.name}: ${hat}/3 Teile`));
        c.addEventListener('click', () => { if (modal.hidden || c.dataset.done) return; c.dataset.done = 1; nimm(it.id, false, q); weiter(); });
        list.append(c);
      }
      box.append(list);
      const unten = el('div', 'hb-row');
      if (rerolls > 0 && opts2.length && !truheWahl) { const b = el('button', 'hb-btn', `Neu würfeln (${rerolls})`); b.onclick = () => { rerolls--; zeigeAuswahl(); }; unten.append(b); }
      const bb = el('button', 'hb-btn ghost', 'Aufbau ansehen'); bb.onclick = () => zeigeAufbau(true); unten.append(bb);
      box.append(unten); modal.append(box);
      if (autoLvl) { box.append(el('p', 'hb-sub hb-autohin', 'Auto-Level wählt die seltenste Karte …')); autoWahl(); }
    }
    function autoWahl() { // seltenste Karte; Relikte zählen als das Seltenste
      if (!autoLvl || modal.hidden) return;
      const karten = [...modal.querySelectorAll('.hb-cards .hb-card')]; if (!karten.length) return;
      const waffen = [...owned.keys()].filter((id) => ITEM[id].typ === 'waffe').length;
      const wert = (c) => { const i = karten.indexOf(c), of2 = curOffers?.[i]; if (c.classList.contains('relikt')) return 1000; if (of2?.fusion) return 900; if (!of2 || !of2.it) return 0;
        const it = of2.it, o = owned.get(it.id); return (of2.q || 0) * 100 + (waffen < 3 && it.typ === 'waffe' && !o ? 50 : 0) + (o ? 10 + o.lv : 0); };
      const best = karten.reduce((a, b) => (wert(b) > wert(a) ? b : a));
      best.classList.add('auto'); setTimeout(() => { if (!modal.hidden && autoLvl) best.click(); }, 450);
    }
    function karteSonder(name, text, fn) { const c = el('button', 'hb-card'); c.append(el('b', null, name), el('div', 'hb-ctext', text)); c.onclick = () => { fn(); weiter(); }; return c; }
    function naechste(it, lv) {
      if (it.typ === 'gabe') return it.text;
      const a = it.st(lv), b = it.st(lv + 1), d = [];
      if (b.dmg > a.dmg) d.push(`Schaden +${Math.round(((b.dmg - a.dmg) / a.dmg) * 100)} %`);
      if ((b.n || 1) > (a.n || 1)) d.push(`+${b.n - (a.n || 1)} ${it.id === 'rabenschwarm' ? 'Rabe' : it.id === 'wolfsgeist' ? 'Wolf' : 'Geschoss'}`);
      if (b.cd < a.cd) d.push('schneller');
      if ((b.area || 0) > (a.area || 0)) d.push('größer');
      if ((b.pierce || 0) > (a.pierce || 0) && (b.pierce || 0) < 90) d.push('durchbohrt mehr');
      if ((b.bounce || 0) > (a.bounce || 0)) d.push('springt öfter');
      if (lv + 1 === 8) d.push('ab jetzt verschmelzbar');
      return d.join(', ') || 'stärker';
    }
    function weiter() { truheWahl = false; levelQueue = Math.max(0, levelQueue - 1); if (levelQueue > 0) zeigeAuswahl(); else { modal.hidden = true; modal.innerHTML = ''; paused = false; last = performance.now(); } }
    function zeigeAufbau(ausAuswahl = false) {
      paused = true; modal.hidden = false; modal.innerHTML = '';
      const box = el('div', 'hb-box wide'); box.append(el('h3', 'hb-h', ausAuswahl ? 'Dein Aufbau' : 'Pause'));
      const w = el('div', 'hb-build');
      const items = [...owned.values()].sort((a, b) => (ITEM[a.id].typ > ITEM[b.id].typ ? -1 : 1));
      if (!items.length) w.append(el('p', 'hb-sub', 'Noch nichts gesammelt.'));
      for (const o of items) { const it = ITEM[o.id], r = el('div', 'hb-bitem'); r.append(itemIcon(it), el('span', null, `${it.name} · ${o.lv}`)); w.append(r); }
      box.append(w);
      const ks = aktiveKombis();
      if (ks.length) { box.append(el('h4', 'hb-h4', 'Aktive Kombis')); const ul = el('ul', 'hb-list'); for (const k of ks) ul.append(el('li', k.fused ? 'fused' : null, k.bund ? `${k.name}${k.fused ? ' (verschmolzen)' : ''}: Werte beider Gaben verstärkt` : `${k.name}${k.fused ? ' (verschmolzen)' : ''} – durch ${ITEM[k.von].name}: ${PRAEG[k.typ].text(k.k)}`)); box.append(ul); }
      const sets = Object.entries(ST.sets).filter(([, n]) => n >= 2).sort((a, b) => b[1] - a[1]);
      if (sets.length) { box.append(el('h4', 'hb-h4', 'Merkmale')); const ul = el('ul', 'hb-list'); for (const [tg, n] of sets) { const M = MERKMALE[tg], aktivS = Object.entries(M.sets).filter(([th]) => n >= +th).map(([, v]) => v[2]), naechst = Object.keys(M.sets).find((th) => n < +th); ul.append(el('li', null, `${M.name} ${n}: ${aktivS.join(', ') || '–'}${naechst ? ` (ab ${naechst}: ${M.sets[naechst][2]})` : ''}`)); } box.append(ul); }
      const legs = LEGENDEN.map((l) => ({ l, n: l.braucht.filter((b) => owned.has(b)).length })).filter((x) => x.n >= 1 && !legends.has(x.l.id)).sort((a, b) => b.n - a.n).slice(0, 4);
      if (legends.size || legs.length) { box.append(el('h4', 'hb-h4', 'Legenden')); const ul = el('ul', 'hb-list'); for (const id of legends.keys()) { const l = LEGENDEN.find((x) => x.id === id), li = el('li', 'fused hb-legli'); li.append(itemIcon({ id, farbe: l.farbe, name: l.name }), el('span', null, `${l.name}: ${l.text}`)); ul.append(li); } for (const { l } of legs) ul.append(el('li', null, `${l.name}: ${l.braucht.map((b) => `${ITEM[b].name} ${owned.get(b)?.lv || 0}/6`).join(' · ')}`)); box.append(ul); }
      if (meta.quellen.length && !ausAuswahl) { box.append(el('h4', 'hb-h4', 'Dauerhafte Stärken')); box.append(el('p', 'hb-sub', meta.quellen.slice(0, 6).join(' · '))); }
      const row = el('div', 'hb-row');
      const b1 = el('button', 'hb-btn', ausAuswahl ? 'Zurück zur Auswahl' : 'Weiterkämpfen'); b1.onclick = () => { if (ausAuswahl) zeigeAuswahl(false); else { modal.hidden = true; paused = false; last = performance.now(); } };
      row.append(b1);
      if (!ausAuswahl) { const b2 = el('button', 'hb-btn ghost', 'Aufgeben'); b2.onclick = () => ende(false, true); row.append(b2); }
      box.append(row); modal.append(box);
    }

    /* ───────── Steuerung ───────── */
    const keys = new Set(); let joyV = null;
    const kd = (e) => { const k = e.key.toLowerCase(); if (['w', 'a', 's', 'd', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'].includes(k)) { keys.add(k); e.preventDefault(); } if (k === 'escape' || k === 'p') { if (modal.hidden) zeigeAufbau(); } };
    const ku = (e) => keys.delete(e.key.toLowerCase());
    addEventListener('keydown', kd); addEventListener('keyup', ku);
    let joyId = null, jx = 0, jy = 0;
    cv.addEventListener('pointerdown', (e) => { if (joyId !== null) return; joyId = e.pointerId; jx = e.clientX; jy = e.clientY; joy.hidden = false; joy.style.left = jx + 'px'; joy.style.top = jy + 'px'; joyKnob.style.transform = 'translate(-50%,-50%)'; cv.setPointerCapture(e.pointerId); });
    cv.addEventListener('pointermove', (e) => { if (e.pointerId !== joyId) return; let dx = e.clientX - jx, dy = e.clientY - jy; const l = Math.hypot(dx, dy), mx = 44; if (l > mx) { dx = (dx / l) * mx; dy = (dy / l) * mx; } joyKnob.style.transform = `translate(calc(-50% + ${dx}px), calc(-50% + ${dy}px))`; joyV = l > 6 ? [dx / mx, dy / mx] : null; });
    const up = (e) => { if (e.pointerId !== joyId) return; joyId = null; joyV = null; joy.hidden = true; };
    cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', up);
    btnPause.onclick = () => { if (modal.hidden) zeigeAufbau(); };
    const vis = () => { if (document.hidden && modal.hidden && !over) zeigeAufbau(); };
    document.addEventListener('visibilitychange', vis);

    /* ───────── Update ───────── */
    function update(dt) {
      prallBudget = 14;
      t += dt;
      // Bewegung
      let mx = 0, my = 0;
      if (keys.has('a') || keys.has('arrowleft')) mx--; if (keys.has('d') || keys.has('arrowright')) mx++; if (keys.has('w') || keys.has('arrowup')) my--; if (keys.has('s') || keys.has('arrowdown')) my++;
      if (joyV) { mx = joyV[0]; my = joyV[1]; }
      if (opts.autopilot) [mx, my] = opts.autopilot({ P, enemies, gems, t, hazards, enemyShots });
      const ml = Math.hypot(mx, my);
      P.moving = ml > 0.05;
      if (P.moving) { const k = Math.min(1, ml) * (SZ.tempo || 1) * (EIG && imWasser(P.x, P.y) ? 0.86 : 1); P.x += (mx / ml) * ST.speed * k * dt; P.y += (my / ml) * ST.speed * k * dt; P.fx = mx / ml; P.fy = my / ml; P.walk += dt * 8; P.dir = Math.abs(mx) > Math.abs(my) ? (mx > 0 ? 2 : 3) : my > 0 ? 0 : 1; }
      if (EIG === 'kapitaensrat' && !marsch) P.x = Math.max(P.x, EG.ufer - 12);
      if (marsch) { P.x = Math.max(P.x, -40); P.y = clamp(P.y, -KORR + 8, KORR - 8); fortschritt = Math.max(fortschritt, P.x); }
      if (serieT > 0) { serieT -= dt; if (serieT <= 0) { serie = 0; zeigeSerie(); } }
      if (P.hp / P.maxhp < 0.3 && P.hp > 0) SFX.herzschlag();
      P.inv -= dt; heal(ST.regen * dt); if (buffT > 0) buffT -= dt; if (drumT > 0) drumT -= dt; if (shake > 0) shake = Math.max(0, shake - dt * 12);
      for (let i = queue.length - 1; i >= 0; i--) if (queue[i].at <= t) { const q2 = queue.splice(i, 1)[0]; q2.fn(); }
      spawnTick(dt); eigenTick(dt);
      rebuildGrid();
      // Waffen
      const buff = (buffT > 0 ? 1.4 : 1) * (drumT > 0 ? 1.25 : 1);
      const ec = gl('echo');
      for (const [id, w] of owned) { if (ITEM[id].typ !== 'waffe') continue; w.t -= dt * buff; if (w.t <= 0) { w.t = w.st.cd; FIRE[id](w.st, w); if (ec && Math.random() < 0.04 + ec * 0.03) spaeter(0.15, () => owned.has(id) && FIRE[id](w.st, w)); } }
      spezialTick(dt);
      for (const [id, w] of legends) { w.t -= dt * buff; if (w.t <= 0) { w.t = 1; LFIRE[id](w.st, w); } }
      if (ST.beben) { quakeT -= dt; if (quakeT <= 0) { quakeT = 6; blast(P.x, P.y, 140 * ST.area, 40 * ST.dmg * (1 + lvl * 0.03), { m: { stun: 0.5 }, col: '#c8a878', kind: 'beben', life: 0.5 }); shake = 4; } }
      // Relikte
      if (RM('ruprechtsglocke')) { bellT -= dt; if (bellT <= 0) { bellT = 8; blast(P.x, P.y, 240 * ST.area, 35 * ST.dmg * (1 + lvl * 0.05), { m: { stun: 1, knock: 50 }, col: '#ffd070', kind: 'welle', life: 0.8 }); shake = Math.max(shake, 4); } }
      if (P.phoenix) for (const e of near(P.x, P.y, 60)) { e.burnDps = Math.max(e.burnDps, 25 * ST.dmg * ST.burn); e.burnT = 2; }
      // Angekündigte Flächenangriffe (verschwinden, sobald kein Gegner mehr nah ist)
      if (hazards.length && !gegnerNah()) hazards.length = 0;
      for (const h of hazards) { h.t += dt; if (h.t >= h.delay && !h.done) { h.done = true; fx.push({ k: 'einschlagrot', x: h.x, y: h.y, r: h.r, t: 0, life: 0.3 }); if (Math.hypot(P.x - h.x, (P.y - h.y) * 1.3) < h.r && P.inv <= 0) { dmgQuelle = 'kreis'; treffer(h.dmg); } } }
      for (let i = hazards.length - 1; i >= 0; i--) if (hazards[i].done) hazards.splice(i, 1);
      if (effT() > 240) { hazardT -= dt; if (hazardT <= 0) { hazardT = Math.max(1.4, 9 - effT() / 90) * rnd(0.7, 1.3); const n = 1 + Math.floor(effT() / 240); for (let i = 0; i < n; i++) gefahr(P.x + P.fx * 30 + rnd(-50, 50), P.y + P.fy * 30 + rnd(-40, 40), 26, 1.15, 14 * (1 + effT() / 200)); } }
      // Helfer
      if (helferListe.length) { if (aktiv) helferTick(dt); else if ((helferT -= dt) <= 0) { helferT = 38; helferKommt(); } }
      // Geschosse
      for (const s of shots) {
        s.t += dt; s.life -= dt;
        if (s.orbit) { const c = s.orbit.um || P; s.orbit.a += s.orbit.w * dt; s.x = c.x + Math.cos(s.orbit.a) * s.orbit.r; s.y = c.y + Math.sin(s.orbit.a) * s.orbit.r; s.rot = s.orbit.a; }
        else if (s.spiral) { s.spiral.a += s.spiral.w * dt; s.spiral.r += s.spiral.v * dt; s.x = P.x + Math.cos(s.spiral.a) * s.spiral.r; s.y = P.y + Math.sin(s.spiral.a) * s.spiral.r; s.rot += dt * 10; }
        else {
          if (s.homing) { const e = s.target && !s.target.dead ? s.target : (s.target = nearest(s.x, s.y, 220)); if (e) { const a = Math.atan2(e.y - s.y, e.x - s.x), sp = Math.hypot(s.vx, s.vy) || 200, cur = Math.atan2(s.vy, s.vx); let da = Math.atan2(Math.sin(a - cur), Math.cos(a - cur)); const na = cur + clamp(da, -s.homing * dt, s.homing * dt); s.vx = Math.cos(na) * sp; s.vy = Math.sin(na) * sp; } }
          if (s.grav) s.vy += s.grav * dt;
          if (s.boomer != null && s.t >= s.boomer && !s.back) { s.back = true; s.hit.clear(); }
          if (s.back) { const a = Math.atan2(P.y - s.y, P.x - s.x), sp = Math.max(180, Math.hypot(s.vx, s.vy)); s.vx += (Math.cos(a) * sp - s.vx) * Math.min(1, dt * 6); s.vy += (Math.sin(a) * sp - s.vy) * Math.min(1, dt * 6); if (Math.hypot(P.x - s.x, P.y - s.y) < 8) s.life = 0; }
          s.px = s.x; s.py = s.y; s.x += s.vx * dt; s.y += s.vy * dt; s.rot += dt * (s.shape === 'axt' || s.shape === 'bumerang' ? 14 : 0);
        }
        if (s.grow && s.r < s.rmax) s.r = Math.min(s.rmax, s.r + s.grow * dt);
        if (s.zap) { s.zap.t -= dt; if (s.zap.t <= 0) { s.zap.t = 0.35; let n2 = 0; for (const e of near(s.x, s.y, s.zap.r)) { if (n2++ >= 3) break; fx.push({ k: 'blitz', x: s.x, y: s.y, x2: e.x, y2: e.y, t: 0, life: 0.15 }); hit(e, s.dmg, s.m, s.x, s.y); } } }
        if (s.noHit || s.life <= 0) continue;
        let kand = near(s.x, s.y, s.r);
        if (s.px != null) { const L = Math.hypot(s.x - s.px, s.y - s.py), stp = Math.max(3, s.r + 2); if (L > stp) { const seen = new Set(kand); for (let k2 = 1, n3 = Math.ceil(L / stp); k2 < n3; k2++) for (const e of near(s.px + (s.x - s.px) * k2 / n3, s.py + (s.y - s.py) * k2 / n3, s.r)) if (!seen.has(e)) { seen.add(e); kand.push(e); } } s.px = null; }
        for (const e of kand) {
          const last2 = s.hit.get(e.id); if (last2 != null && (s.rehit >= 99 || s.t - last2 < s.rehit)) continue;
          s.hit.set(e.id, s.t); hit(e, s.dmg, s.m, s.x, s.y, !!s.sec);
          if (s.boom) { blast(s.x, s.y, s.boom, s.dmg * 0.8, { m: s.m, col: '#ff8a3a', sec: true }); s.life = 0; break; }
          if (s.split && !s.splitDone) { s.splitDone = true; for (let i = 0; i < s.split; i++) { const a = Math.atan2(s.vy, s.vx) + rnd(-1.2, 1.2); shots.push(mkShot({ x: s.x, y: s.y, vx: Math.cos(a) * 240, vy: Math.sin(a) * 240, r: 2, dmg: s.dmg * 0.4, life: 0.4, shape: 'splitter', col: s.col, m: {}, sec: true, hit: new Map([[e.id, 0]]) })); } }
          if (s.bounce > 0) { s.bounce--; const skip = new Set([...s.hit.keys()].map((id) => enemies.find((x) => x.id === id)).filter(Boolean)); const n2 = nearest(s.x, s.y, 140, skip); if (n2) { const a = Math.atan2(n2.y - s.y, n2.x - s.x), sp = Math.hypot(s.vx, s.vy); s.vx = Math.cos(a) * sp; s.vy = Math.sin(a) * sp; s.life = Math.max(s.life, 0.6); } continue; }
          if (s.pierce < 99 && s.pierce-- <= 0) { s.life = 0; break; }
        }
      }
      for (let i = shots.length - 1; i >= 0; i--) { const s = shots[i]; if (s.life <= 0 || (!s.orbit && !s.spiral && !s.back && (Math.abs(s.x - P.x) > VW || Math.abs(s.y - P.y) > VH))) { if (s.pool && s.life <= 0) zones.push({ x: s.x, y: s.y, r: s.pool.r, kind: 'gift', life: s.pool.life, t: 0, tick: 0, dmg: s.pool.dmg, m: s.pool.m }); shots.splice(i, 1); } }
      // Zonen
      for (const z of zones) {
        z.t += dt; z.life -= dt;
        if (z.kind === 'gift') { z.tick -= dt; if (z.tick <= 0) { z.tick = 0.5; for (const e of near(z.x, z.y, z.r)) hit(e, z.dmg, z.m, z.x, z.y, true); } }
        else if (z.kind === 'wirbel') { const dx = P.x - z.x, dy = P.y - z.y, d = Math.hypot(dx, dy) || 1; if (d > 80) { z.vx += (dx / d) * 120 * dt; z.vy += (dy / d) * 120 * dt; } z.vx += rnd(-1, 1) * 200 * dt; z.vy += rnd(-1, 1) * 200 * dt; const sp = Math.hypot(z.vx, z.vy) || 1; if (sp > z.spd * 1.4) { z.vx *= z.spd * 1.4 / sp; z.vy *= z.spd * 1.4 / sp; } z.x += z.vx * dt; z.y += z.vy * dt; z.tick -= dt; if (z.tick <= 0) { z.tick = 0.3; for (const e of near(z.x, z.y, z.r)) hit(e, z.dmg, z.m, z.x, z.y, true); } if (Math.random() < dt * 20) fx.push({ k: 'funke', x: z.x + rnd(-z.r, z.r) * 0.5, y: z.y - rnd(0, z.r), t: 0, life: 0.4, col: Math.random() < 0.5 ? '#ffb040' : '#ff6a20' }); }
        else if (z.kind === 'pilz') { if (z.life <= dt) blast(z.x, z.y, z.trig, z.dmg, { m: z.m, col: '#c8e070', kind: 'sporen', life: 0.5 }); }
        else if (z.kind === 'netz') { z.tick -= dt; for (const e of near(z.x, z.y, z.r)) { e.slow = Math.max(e.slow, e.boss ? 0.4 : 0.85); e.slowT = Math.max(e.slowT, 0.4); } if (z.tick <= 0) { z.tick = 0.5; for (const e of near(z.x, z.y, z.r)) hit(e, z.dmg, z.m, z.x, z.y, true); } }
        else if (z.kind === 'falle') { if (z.t > 0.4 && near(z.x, z.y, 6).length) { blast(z.x, z.y, z.trig, z.dmg, { m: z.m, col: '#d0c0a0', kind: 'beben', life: 0.3 }); fx.push({ k: 'ring', x: z.x, y: z.y, r: z.trig, t: 0, life: 0.25, col: '#e0d0b0' }); z.life = 0; } }
        else if (z.kind === 'rune') { if (near(z.x, z.y, 8).length) { blast(z.x, z.y, z.trig, z.dmg, { m: z.m, col: '#b8a0f0', kind: 'rune' }); z.life = 0; } }
      }
      for (let i = zones.length - 1; i >= 0; i--) if (zones[i].life <= 0) zones.splice(i, 1);
      // Beschwörungen
      for (const s of summons) {
        s.life -= dt; s.cd -= dt;
        if (s.kind === 'rabe') {
          if (!s.dive) { s.a += dt * 2.2; s.x += (P.x + Math.cos(s.a) * 26 - s.x) * Math.min(1, dt * 6); s.y += (P.y - 8 + Math.sin(s.a) * 14 - s.y) * Math.min(1, dt * 6); if (s.cd <= 0) { const e = nearest(P.x, P.y, s.st.area); if (e) { s.dive = e; s.cd = s.st.cd; } } }
          else { const e = s.dive, a = Math.atan2(e.y - s.y, e.x - s.x); s.x += Math.cos(a) * s.st.spd * dt; s.y += Math.sin(a) * s.st.spd * dt; if (e.dead || Math.hypot(e.x - s.x, e.y - s.y) < e.r + 3) { if (!e.dead) hit(e, s.st.dmg, s.st.m, s.x, s.y); s.dive = null; } }
        } else if (s.kind === 'wolf' || s.kind === 'jagdwolf') {
          const e = s.tgt && !s.tgt.dead ? s.tgt : (s.tgt = nearest(s.x, s.y, 200));
          const tx = e ? e.x : P.x + Math.cos(s.a + t) * 24, ty = e ? e.y : P.y + Math.sin(s.a + t) * 18, a = Math.atan2(ty - s.y, tx - s.x), d = Math.hypot(tx - s.x, ty - s.y);
          if (d > 4) { s.x += Math.cos(a) * s.st.spd * dt; s.y += Math.sin(a) * s.st.spd * dt; s.fx = Math.cos(a); }
          if (Math.hypot(P.x - s.x, P.y - s.y) > 260) { s.x = P.x; s.y = P.y; }
          if (e && d < e.r + 6 && s.cd <= 0) { hit(e, s.st.dmg, s.st.m, s.x, s.y); s.cd = s.kind === 'jagdwolf' ? 0.35 : 0.6; }
        } else if (s.kind === 'ratte') {
          const e = s.tgt && !s.tgt.dead ? s.tgt : (s.tgt = nearest(s.x, s.y, 160)); if (e) { const a = Math.atan2(e.y - s.y, e.x - s.x); s.x += Math.cos(a) * s.st.spd * dt; s.y += Math.sin(a) * s.st.spd * dt; s.fx = Math.cos(a); if (Math.hypot(e.x - s.x, e.y - s.y) < e.r + 4 && s.cd <= 0) { hit(e, s.st.dmg, {}, s.x, s.y, true); s.cd = 0.5; } }
        } else if (s.kind === 'biene') {
          const e = s.tgt && !s.tgt.dead ? s.tgt : (s.tgt = nearest(s.x, s.y, 180)); s.a += dt * 9;
          const tx = (e ? e.x : P.x) + Math.cos(s.a) * 5, ty = (e ? e.y : P.y) + Math.sin(s.a * 1.3) * 5, a = Math.atan2(ty - s.y, tx - s.x);
          s.x += Math.cos(a) * s.st.spd * dt; s.y += Math.sin(a) * s.st.spd * dt;
          if (e && Math.hypot(e.x - s.x, e.y - s.y) < e.r + 3 && s.cd <= 0) { hit(e, s.st.dmg, s.st.m, s.x, s.y, true); s.cd = 0.4; }
        }
      }
      for (let i = summons.length - 1; i >= 0; i--) if (summons[i].life <= 0) summons.splice(i, 1);
      // Gegner
      for (const e of enemies) {
        if (e.dead) continue;
        e.anim += dt * 5; e.flash -= dt; if (e.hitT > 0) e.hitT -= dt; if (e.sq > 0) e.sq -= dt;
        // Wirkungen über Zeit
        if (e.burnT > 0) { e.burnT -= dt; e.hp -= e.burnDps * dt; if (Math.random() < dt * 4) fx.push({ k: 'funke', x: e.x + rnd(-e.r, e.r), y: e.y - e.r, t: 0, life: 0.4, col: '#ff8a3a' }); }
        if (e.poisonT > 0) { e.poisonT -= dt; e.hp -= e.poisonDps * e.poisonN * dt; } else e.poisonN = 0;
        if (e.bleedT > 0) { e.bleedT -= dt; e.hp -= e.bleedDps * e.bleedN * dt; } else e.bleedN = 0;
        if (e.curseT > 0) e.curseT -= dt; else e.curse = 0;
        if (e.markT > 0) e.markT -= dt;
        if (e.slowT > 0) e.slowT -= dt; else e.slow = 0;
        if (e.hp <= 0) { tod(e); continue; }
        if (e.freezeT > 0) { e.freezeT -= dt; continue; }
        if (e.stunT > 0) { e.stunT -= dt; e.x += e.kx * dt; e.y += e.ky * dt; e.kx *= 0.85; e.ky *= 0.85; continue; }
        const dx = P.x - e.x, dy = P.y - e.y, d = Math.hypot(dx, dy) || 1;
        let sp = e.spd * (1 - e.slow) * (RM('sturmauge') && d < 75 ? 0.45 : 1);
        let vx = (dx / d) * sp, vy = (dy / d) * sp;
        if (e.geht) { vx = -vx * 1.2; vy = -vy * 1.2; if (d > Math.max(VW, VH) * 0.75) { e.dead = true; continue; } } else if (EIG) { const v = [vx, vy]; eigenGang(e, dx, dy, d, v, dt); vx = v[0]; vy = v[1]; }
        if (ARCH[e.arch].wobble) { e.wob += dt * 6; vx += Math.cos(e.wob) * 25; vy += Math.sin(e.wob * 1.3) * 25; }
        if (ARCH[e.arch].shoot && !e.boss) { if (d < 110) { vx = -vx * 0.6; vy = -vy * 0.6; } else if (d < 150) { vx *= 0.1; vy *= 0.1; } e.shootT -= dt; if (e.shootT <= 0 && d < 220) { e.shootT = rnd(2.2, 3); if (Math.random() < 0.3 && effT() > 300) gefahr(P.x + P.fx * 20, P.y + P.fy * 20, 24, 1.1, e.dmg * 1.6); else enemyShots.push({ x: e.x, y: e.y, vx: (dx / d) * 130, vy: (dy / d) * 130, life: 2.5, dmg: e.dmg * (effT() < 240 ? 0.6 : 0.85) }); } }
        if ((ARCH[e.arch].charge || e.boss) && !e.dashing) { e.chargeT -= dt; if (e.chargeT <= 0 && d < 180) { e.dashing = 0.55; e.dvx = (dx / d) * sp * 4.2; e.dvy = (dy / d) * sp * 4.2; e.chargeT = e.boss ? 3.5 : rnd(4, 7); } }
        if (e.dashing) { vx = e.dvx; vy = e.dvy; e.dashing -= dt; if (e.dashing <= 0) e.dashing = 0; }
        if ((e.elite || e.boss) && d < 260) { e.hazT = (e.hazT ?? 3) - dt; if (e.hazT <= 0) { e.hazT = e.boss ? 3 : 5; const n = e.boss ? 6 : 3; for (let i = 0; i < n; i++) { const a = (i / n) * TAU + rnd(0, 1); gefahr(P.x + Math.cos(a) * rnd(0, 45), P.y + Math.sin(a) * rnd(0, 35), e.boss ? 34 : 28, 1.25, e.dmg * (e.boss ? 1.1 : 0.85)); } } }
        if (e.boss && Math.random() < dt * 0.25) { for (let i = 0; i < 12; i++) { const a = (i / 12) * TAU; enemyShots.push({ x: e.x, y: e.y, vx: Math.cos(a) * 90, vy: Math.sin(a) * 90, life: 3, dmg: e.dmg * 0.5 }); } }
        if (e.spez) spezFaehigkeit(e, dt, d);
        e.x += (vx + e.kx) * dt; e.y += (vy + e.ky) * dt; e.kx *= Math.pow(0.02, dt); e.ky *= Math.pow(0.02, dt);
        e.face = vx >= 0 ? 1 : -1;
        if (marsch) e.y = clamp(e.y, -KORR - 14, KORR + 14);
        // Gegner nicht übereinander
        if (Math.random() < 0.5) for (const o of near(e.x, e.y, e.r)) { if (o === e) continue; const ox = e.x - o.x, oy = e.y - o.y, ol = Math.hypot(ox, oy) || 0.01, push = (e.r + o.r - ol) * 0.5; if (push > 0) { e.x += (ox / ol) * push * 0.5; e.y += (oy / ol) * push * 0.5; } }
        // Berührung
        if (d < e.r + 5 && P.inv <= 0) treffer(e.dmg, e);
        // zu weit weg → neu platzieren
        if (d > Math.hypot(VW, VH) * 0.9 && !e.boss) { if (marsch) { const q3 = spawnPos(0, rnd(14, 40), {}); e.x = q3.x; e.y = q3.y; } else { const a = Math.atan2(P.fy, P.fx) + rnd(-0.8, 0.8), dist = Math.hypot(VW, VH) / 2 + 20; e.x = P.x + Math.cos(a) * dist; e.y = P.y + Math.sin(a) * dist; } }
      }
      for (let i = enemies.length - 1; i >= 0; i--) if (enemies[i].dead) enemies.splice(i, 1);
      // Gegnerische Geschosse werden von jeder eigenen Waffe abgefangen, die sie berührt (auch Schildwall, Morgenstern, Klingen)
      for (const s of enemyShots) { s.x += s.vx * dt; s.y += s.vy * dt; s.life -= dt; for (const sh of shots) if (sh.life > 0 && Math.hypot(sh.x - s.x, sh.y - s.y) < (sh.r || 4) + 4) { s.life = 0; break; } if (s.life <= 0) continue; if (Math.hypot(s.x - P.x, s.y - P.y) < 6 && P.inv <= 0) { treffer(s.dmg); s.life = 0; } }
      for (let i = enemyShots.length - 1; i >= 0; i--) if (enemyShots[i].life <= 0) enemyShots.splice(i, 1);
      // Erfahrung
      const mg = ST.magnet;
      // Magnetstein ab Stufe 8: einmal pro Minute fliegt alle Erfahrung der Karte her (beim Erreichen sofort)
      if ((owned.get('magnetstein')?.lv || 0) >= MAGNET_SOG_AB) { sogT -= dt; if (sogT <= 0 && gems.length) { sogT = 60; for (const gm of gems) gm.pull = true; meldung('Der Magnetstein zieht alle Erfahrung zu dir!', '#c8b0ff'); } }
      for (const gm of gems) { const dx = P.x - gm.x, dy = P.y - gm.y, d = Math.hypot(dx, dy); if (gm.pull || d < mg) { gm.pull = true; const sp = 160 + (gm.sp = (gm.sp || 0) + dt * 400); gm.x += (dx / (d || 1)) * Math.min(d, sp * dt); gm.y += (dy / (d || 1)) * Math.min(d, sp * dt); } if (d < 7) { gm.got = true; xp += gm.v * ST.xp; SFX.gem(); if (fx.length < 380) fx.push({ k: 'funke', x: P.x + rnd(-4, 4), y: P.y - 8, t: 0, life: 0.3, col: gm.v >= 20 ? '#ff90e0' : '#a0f0ff' }); } }
      for (let i = gems.length - 1; i >= 0; i--) if (gems[i].got) gems.splice(i, 1);
      if (gems.length > 350) { let big = 0; for (let i = gems.length - 1; i >= 0 && gems.length > 250; i--) { const gm = gems[i]; if (Math.hypot(gm.x - P.x, gm.y - P.y) > 150) { big += gm.v; gems.splice(i, 1); } } if (big) gems.push({ x: P.x + rnd(-100, 100), y: P.y + rnd(-80, 80), v: big }); }
      for (const pu of pickups) { if (Math.hypot(pu.x - P.x, pu.y - P.y) < 12) { pu.got = true; aufheben(pu); } }
      for (let i = pickups.length - 1; i >= 0; i--) if (pickups[i].got) pickups.splice(i, 1);
      while (xp >= xpNeed && !over) levelUp();
      // Effekte
      for (const f of fx) f.t += dt; for (let i = fx.length - 1; i >= 0; i--) if (fx[i].t >= fx[i].life) fx.splice(i, 1);
      for (const tx of texts) tx.t += dt; for (let i = texts.length - 1; i >= 0; i--) if (texts[i].t > 0.7) texts.splice(i, 1);
      // Ende?
      if (marsch && fortschritt >= strecke && !over) { meldung('Durchgebrochen!', '#ffe070', true); ende(true); }
      if (!marsch && !endlos && t >= dauer && !over) { if (bossOut && !bossKilled) { const b = enemies.find((e) => e.boss); if (b) meldung(`${b.name} zieht sich zurück!`, '#ffd070', true); } ende(true); }
    }
    const enemyShots = [];
    function treffer(dmg, von) {
      if (ST.ausweichen && Math.random() < ST.ausweichen) { P.inv = 0.3; fx.push({ k: 'ring', x: P.x, y: P.y - 6, r: 12, t: 0, life: 0.25, col: '#c8c0ff' }); return; }
      if (P.shield > 0) { P.shield--; P.inv = 0.5; fx.push({ k: 'ring', x: P.x, y: P.y, r: 14, t: 0, life: 0.25, col: '#9fd8ff' }); const sn = gl('sternenschild'); if (sn) blast(P.x, P.y, 90 * ST.area, (20 + sn * 6) * ST.dmg, { m: { knock: 60 }, col: '#fff0a0', kind: 'welle', life: 0.4 }); return; }
      const sh = gl('steinhaut'), ar = ST.armor + (P.hp < P.maxhp / 2 ? ST.lowArmor : 0) + (sh && SZ.still >= 0.6 ? 1 + sh * 0.4 : 0);
      const d = Math.max(1, dmg - ar); P.hp -= d; const qk = von ? (von.boss ? 'boss' : von.elite ? 'elite' : (von.arch || 'feind')) : (dmgQuelle || 'geschoss'); dmgLog[qk] = (dmgLog[qk] || 0) + d; dmgQuelle = null; P.inv = 0.5; const smv = gl('schattenmantel'); if (smv) { P.inv = 0.6 + smv * 0.1; SZ.kritT = 2; } zahl(P.x, P.y - 14, d, '#ff6050'); shake = Math.max(shake, 3); flash('rgba(200,30,20,.18)'); SFX.aua(); serie = 0; zeigeSerie();
      if (von && ST.thorns) hit(von, ST.thorns, {}, P.x, P.y, true);
      if (P.hp <= 0) {
        if (P.revive > 0) {
          P.revive--; P.reviveUsed = true; P.hp = P.maxhp * 0.6; P.inv = 2.5; blast(P.x, P.y, 220, 250 * ST.dmg, { m: { knock: 140 }, col: RM('phoenixfeder') ? '#ff9a3a' : '#9ff0a0', kind: 'welle', life: 0.7 });
          if (RM('phoenixfeder') && !P.phoenix) { P.phoenix = true; meldung('Phönixfeder! Du erhebst dich aus der Asche.', '#ff9a3a', true); } else meldung('Trollblut! Du stehst wieder auf.', '#9ff0a0', true);
        } else ende(false);
      }
    }
    function nimmRelikt(r) {
      relics.add(r.id); if (r.id === 'phoenixfeder') P.revive += 1;
      recompute(); renderBar();
      zeremonie({ titel: 'Relikt gefunden!', name: r.name, text: r.text, icon: { id: r.id, farbe: r.farbe, name: r.name }, extra: { relikt: true }, farbe: '#ffc840' });
    }
    function aufheben(pu) {
      if (pu.k === 'herz' || pu.k === 'brot') { SFX.herz(); const v = Math.round(35 * ST.pickupHeal); heal(v); meldung(`+${v} Leben`, '#ff8080'); fx.push({ k: 'ring', x: P.x, y: P.y, r: 22, t: 0, life: 0.4, col: '#ff8080' }); }
      else if (pu.k === 'magnet') { for (const gm of gems) gm.pull = true; meldung('Alle Erfahrung fliegt zu dir!', '#c8b0ff'); }
      else if (pu.k === 'truhe') truheOeffnen(pu);
    }
    function truheOeffnen(pu) {
      SFX.truhe(!!pu.boss);
      const got = [];
      const fb = fusionBereit();
      let fusion = null;
      if (fb.length) { const f = fb[0], o = owned.get(f.id); o.fused = f.partner; recompute(); fusion = f; }
      // Relikt aus Anführer-Truhen (selten)
      let relikt = null; const frei = RELIKTE.filter((r) => !relics.has(r.id));
      if (frei.length && Math.random() < (pu.boss ? 0.35 : 0.04) + ST.luck * 0.02) { relikt = pick(frei); relics.add(relikt.id); if (relikt.id === 'phoenixfeder') P.revive += 1; }
      const n = fusion ? Math.max(1, pu.n - 2) : pu.n;
      // Alles ausgebaut und Ausrüstung voll: die Truhe bietet neue Items zur Auswahl an (bis TRUHE_MAX)
      const keineUpgrades = !ITEMS.some((it) => owned.has(it.id) && owned.get(it.id).lv < 10);
      if (keineUpgrades && owned.size >= MAX_ITEMS && owned.size < TRUHE_MAX) {
        recompute(); renderBar(); truheWahl = true; curOffers = angebote(true); zeigeAuswahl(false); return;
      }
      for (let i = 0; i < n; i++) {
        const pool = ITEMS.filter((it) => owned.has(it.id) && owned.get(it.id).lv < 10); const cand = pool.length ? pool : owned.size < MAX_ITEMS ? ITEMS.filter((it) => !owned.has(it.id)) : []; if (!cand.length) break;
        const ws = cand.map(gewicht), sum = ws.reduce((a, b) => a + b, 0); let r = Math.random() * sum, j = 0; while (r > ws[j] && j < ws.length - 1) { r -= ws[j]; j++; }
        const q = seltenheit(); nimm(cand[j].id, true, q); got.push({ it: cand[j], lv: owned.get(cand[j].id).lv, q });
      }
      recompute(); renderBar();
      zeigeTruhe({ fusion, relikt, got, gold: !!pu.boss });
    }

    /* ───────── Anzeigen und Effekte ───────── */
    function flash(col) { const f = el('div', 'hb-flash'); f.style.background = col; root.append(f); setTimeout(() => f.remove(), 400); }
    function stufenEffekt() {
      SFX.stufe();
      fx.push({ k: 'lvlup', x: P.x, y: P.y, t: 0, life: 0.9 });
      for (let i = 0; i < 26; i++) { const a = rnd(0, TAU), v = rnd(40, 110); fx.push({ k: 'glitzer', x: P.x, y: P.y - 6, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 40, t: 0, life: rnd(0.5, 1), col: pick(['#ffe070', '#fff6c0', '#9ad0ff']) }); }
      const b = el('div', 'hb-lvlbanner'); b.innerHTML = `<span class="hb-lvlword">Stufe</span><span class="hb-lvlnum">${lvl}</span>`; root.append(b); setTimeout(() => b.remove(), 1500);
      flash('rgba(255,230,140,.22)');
    }
    function aufstiegAnzeige(it, lv, q, neu) {
      const d = el('div', 'hb-upgrade' + (q ? ' q' + q : '')); d.append(itemIcon(it, true, { q: owned.get(it.id)?.q || 0 }));
      const tx = el('div', 'hb-uptext'); tx.append(el('b', null, neu ? `Neu: ${it.name}` : `${owned.get(it.id)?.fused ? fusionsName(it.id) : it.name}`), el('span', null, neu ? 'Stufe 1' : `Stufe ${lv}${lv >= 10 ? ' – Maximum!' : ''}`));
      if (q) { const sp = el('span', 'hb-upq', SELTEN[q].name); sp.style.color = SELTEN[q].farbe; tx.append(sp); }
      d.append(tx); hud.append(d); setTimeout(() => d.classList.add('weg'), 1400); setTimeout(() => d.remove(), 1900);
      for (let i = 0; i < 14; i++) { const a = rnd(0, TAU), v = rnd(30, 70); fx.push({ k: 'glitzer', x: P.x, y: P.y - 8, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 30, t: 0, life: rnd(0.4, 0.8), col: q ? SELTEN[q].farbe : '#9ad0ff' }); }
    }
    function zeremonie({ titel, name, text, icon, extra = {}, farbe = '#d8a0ff', liste = null, gold = false }) {
      paused = true; modal.hidden = false; modal.innerHTML = '';
      const box = el('div', 'hb-box hb-zeremonie' + (gold || extra.relikt ? ' gold' : ''));
      const strahl = el('div', 'hb-strahlen'); strahl.style.setProperty('--fc', farbe); box.append(strahl);
      const ic = itemIcon(icon, true, extra); ic.classList.add('hb-zicon'); box.append(el('div', 'hb-ztitel', titel), ic, el('div', 'hb-zname', name));
      box.lastChild.style.color = farbe; if (text) box.append(el('p', 'hb-sub hb-ztext', text));
      if (liste) box.append(liste);
      const row = el('div', 'hb-row center'), b = el('button', 'hb-btn', 'Weiter'); b.onclick = () => { modal.hidden = true; modal.innerHTML = ''; paused = false; last = performance.now(); if (levelQueue > 0) zeigeAuswahl(); }; row.append(b); box.append(row);
      modal.append(box); flash('rgba(255,255,255,.35)');
      if (opts.autopilot) setTimeout(() => b.click(), 60);
      else if (autoLvl) setTimeout(() => { if (b.isConnected && !modal.hidden) b.click(); }, 1600);
    }
    function zeigeTruhe({ fusion, relikt, got, gold }) {
      const liste = el('div', 'hb-truhenliste');
      for (const g2 of got) { const r = el('div', 'hb-truhenitem' + (g2.q ? ' q' + g2.q : '')); r.append(itemIcon(g2.it, false, { q: owned.get(g2.it.id)?.q || 0 }), el('span', null, `${g2.it.name} → ${g2.lv}`)); if (g2.q) { const sp = el('small', null, ` ${SELTEN[g2.q].name}`); sp.style.color = SELTEN[g2.q].farbe; r.append(sp); } liste.append(r); }
      if (relikt) { const r = el('div', 'hb-truhenitem gold'); r.append(itemIcon({ id: relikt.id, farbe: relikt.farbe, name: relikt.name }, false, { relikt: true }), el('span', null, `Relikt: ${relikt.name}`)); liste.prepend(r); }
      if (fusion) { const it = ITEM[fusion.id], pt = ITEM[fusion.partner]; zeremonie({ titel: 'Fusion!', name: fusionsName(fusion.id), text: `${it.name} und ${pt.name} verschmelzen. ${PRAEG[pt.praeg].text(owned.get(fusion.partner).lv * 2.5)} – dazu mehr Schaden, Tempo und Reichweite.`, icon: it, farbe: '#d8a0ff', liste, gold }); }
      else zeremonie({ titel: gold ? 'Goldene Truhe!' : 'Truhe geöffnet!', name: relikt ? relikt.name : `${got.length} Verbesserungen`, text: relikt ? relikt.text : '', icon: relikt ? { id: relikt.id, farbe: relikt.farbe, name: relikt.name } : { id: gold ? 'truhegold' : 'truhe', name: 'Truhe', farbe: '#e0b040' }, extra: relikt ? { relikt: true } : {}, farbe: relikt ? '#ffc840' : '#ffd070', liste, gold });
    }

    /* ───────── Zeichnen ───────── */
    function draw() {
      const cx = Math.round(P.x - VW / 2 + (shake ? rnd(-shake, shake) : 0)), cy = Math.round(P.y - VH / 2 + (shake ? rnd(-shake, shake) : 0));
      g.save(); g.translate(-cx, -cy);
      g.fillStyle = ground; g.fillRect(cx, cy, VW, VH);
      // Deko
      const C = 64, gx0 = Math.floor(cx / C) - 1, gy0 = Math.floor(cy / C) - 1, gx1 = Math.ceil((cx + VW) / C), gy1 = Math.ceil((cy + VH) / C);
      for (let gx = gx0; gx <= gx1; gx++) for (let gy = gy0; gy <= gy1; gy++) {
        let h = (gx * 73856093) ^ (gy * 19349663); h = (h ^ (h >>> 13)) * 1274126177; const r = ((h >>> 0) % 1000) / 1000;
        if (r < B.dichte && Math.abs(gx * C - P.x0) + Math.abs(gy * C - P.y0) > 90) { const k = B.deko[(h >>> 4) % B.deko.length], ox = (h >>> 8) % 40, oy = (h >>> 16) % 40; g.drawImage(deko[k], gx * C + ox, gy * C + oy); }
      }
      if (marsch) {
        g.fillStyle = 'rgba(10,14,8,.55)'; g.fillRect(cx, cy, VW, -KORR - 14 - cy); g.fillRect(cx, KORR + 14, VW, cy + VH - KORR - 14);
        const T0 = Math.floor(cx / 18) - 1; for (let i = T0; i < T0 + VW / 18 + 3; i++) { const h = ((i * 2654435761) >>> 0) % 100; const sp = deko[B.deko[0]]; g.drawImage(sp, i * 18 - 4, -KORR - 30 - (h % 8)); g.drawImage(sp, i * 18 + 5, KORR - 2 + (h % 6)); }
        if (strecke - P.x < VW) { const gx2 = strecke; g.fillStyle = '#e8d070'; g.fillRect(gx2, -KORR, 3, KORR * 2); for (let y = -KORR; y < KORR; y += 26) { g.fillStyle = '#c03a2a'; g.fillRect(gx2 + 3, y, 12, 8); g.fillStyle = '#7a5232'; g.fillRect(gx2 - 1, y, 2, 20); } }
      }
      eigenBoden(cx, cy);
      // Zonen
      for (const z of zones) {
        if (z.kind === 'wirbel') { const r = z.r; for (let i = 0; i < 6; i++) { const a = t * 9 + i * 1.05, rr = r * (0.3 + 0.12 * i); g.fillStyle = i % 2 ? '#ff9a3a' : '#ffd060'; g.globalAlpha = 0.75; g.fillRect(z.x + Math.cos(a) * rr - 2, z.y - i * 3 + Math.sin(a) * rr * 0.4 - 2, 4, 4); } g.globalAlpha = 0.25; g.fillStyle = '#ff7a2a'; g.beginPath(); ell(z.x, z.y, r, r * 0.5, 0, 0, TAU); g.fill(); g.globalAlpha = 1; continue; }
        if (z.kind === 'pilz') { const k2 = Math.min(1, z.t / 1.1); g.fillStyle = '#e8dcc0'; g.fillRect(z.x - 1, z.y - 3 * k2, 2, 3 * k2); g.fillStyle = '#d04a3a'; g.fillRect(z.x - 3 * k2, z.y - 5 * k2, 6 * k2, 3 * k2); g.fillStyle = '#fff'; g.fillRect(z.x - 1, z.y - 5 * k2, 1, 1); continue; }
        if (z.kind === 'netz') { g.globalAlpha = 0.6 * Math.min(1, z.life); g.strokeStyle = '#e8e8d8'; g.lineWidth = 1; for (let i = 0; i < 6; i++) { const a = (i / 6) * Math.PI; g.beginPath(); g.moveTo(z.x - Math.cos(a) * z.r, z.y - Math.sin(a) * z.r * 0.6); g.lineTo(z.x + Math.cos(a) * z.r, z.y + Math.sin(a) * z.r * 0.6); g.stroke(); } g.beginPath(); ell(z.x, z.y, z.r * 0.6, z.r * 0.36, 0, 0, TAU); g.stroke(); g.globalAlpha = 1; continue; }
        if (z.kind === 'falle') { g.fillStyle = '#5a4a3a'; g.fillRect(z.x - 5, z.y - 1, 10, 3); g.fillStyle = '#c8c0b0'; for (let i = -4; i <= 4; i += 2) g.fillRect(z.x + i, z.y - 3, 1, 2); continue; }
        if (z.kind === 'gift') { g.globalAlpha = (z.col ? 0.5 : 0.35) * Math.min(1, z.life); g.fillStyle = z.col || '#7ab83a'; g.beginPath(); ell(z.x, z.y, z.r, z.r * 0.6, 0, 0, TAU); g.fill(); g.globalAlpha = 1; }
        else if (z.kind === 'rune') { g.fillStyle = (Math.floor(z.t * 4) % 2) ? '#c8b0ff' : '#8a70d0'; g.fillRect(z.x - 3, z.y - 3, 6, 6); g.fillStyle = '#2a2048'; g.fillRect(z.x - 1, z.y - 2, 2, 4); }
      }
      if (owned.has('kraeuterbeutel')) { const r = owned.get('kraeuterbeutel').st.area; g.globalAlpha = 0.13 + Math.sin(t * 3) * 0.03; g.fillStyle = '#9ad070'; g.beginPath(); ell(P.x, P.y, r, r * 0.7, 0, 0, TAU); g.fill(); g.globalAlpha = 1; }
      if (legends.has('seuchenwind')) { g.globalAlpha = 0.18; g.fillStyle = '#9ae04a'; g.beginPath(); ell(P.x, P.y, 120 * ST.area, 84 * ST.area, 0, 0, TAU); g.fill(); g.globalAlpha = 1; }
      for (const h of hazards) { const k2 = Math.min(1, h.t / h.delay); g.globalAlpha = 0.28 + 0.2 * Math.sin(t * 20); g.fillStyle = '#ff3020'; g.beginPath(); ell(h.x, h.y, h.r * k2, h.r * 0.75 * k2, 0, 0, TAU); g.fill(); g.globalAlpha = 0.9; g.strokeStyle = '#ff6a50'; g.lineWidth = 1; g.beginPath(); ell(h.x, h.y, h.r, h.r * 0.75, 0, 0, TAU); g.stroke(); g.globalAlpha = 1; }
      { const lg = g.createRadialGradient(P.x, P.y - 4, 4, P.x, P.y - 4, 70); lg.addColorStop(0, 'rgba(255,240,200,.16)'); lg.addColorStop(1, 'rgba(255,240,200,0)'); g.fillStyle = lg; g.fillRect(P.x - 70, P.y - 74, 140, 140); }
      // Erfahrung & Fundstücke
      for (const gm of gems) { if (!onScreen(gm.x, gm.y)) continue; g.globalAlpha = 0.25 + 0.15 * Math.sin(t * 6 + gm.x); g.fillStyle = gm.v >= 20 ? '#ff70d0' : gm.v >= 3 ? '#60e0ff' : '#70a0ff'; g.beginPath(); ell(gm.x, gm.y - 1, 4, 3, 0, 0, TAU); g.fill(); g.globalAlpha = 1; g.fillStyle = gm.v >= 20 ? '#ff70d0' : gm.v >= 3 ? '#60e0ff' : '#70a0ff'; const s = gm.v >= 20 ? 3 : 2; g.fillRect(gm.x - s / 2, gm.y - s, s, s * 2); g.fillStyle = '#ffffff'; g.fillRect(gm.x - s / 2, gm.y - s, 1, 1); }
      for (const pu of pickups) {
        const bob = Math.sin(t * 4) * 2, k3 = pu.k === 'truhe' ? (pu.boss ? 'truhegold' : 'truhe') : pu.k === 'magnet' ? 'mondstein' : 'herz', im = bild(k3), sz = pu.k === 'truhe' ? 24 : 16;
        g.globalAlpha = 0.35 + 0.15 * Math.sin(t * 5); g.fillStyle = pu.k === 'truhe' ? '#ffd070' : pu.k === 'herz' ? '#ff6060' : '#c8b0ff'; g.beginPath(); ell(pu.x, pu.y + 2, sz * 0.6, sz * 0.25, 0, 0, TAU); g.fill(); g.globalAlpha = 1;
        if (im && im.complete) g.drawImage(im, Math.round(pu.x - sz / 2), Math.round(pu.y - sz + bob), sz, sz);
        if (pu.k === 'truhe' && Math.random() < 0.3) fx.push({ k: 'funke', x: pu.x + rnd(-10, 10), y: pu.y - rnd(4, 20), t: 0, life: 0.5, col: '#fff0a0' });
      }
      // Gegner
      enemies.sort((a, b) => a.y - b.y);
      for (const e of enemies) {
        if (!onScreen(e.x, e.y, 30)) continue;
        g.fillStyle = 'rgba(0,0,0,.28)'; g.beginPath(); ell(e.x, e.y + e.r * 0.65, e.r * 1.05, e.r * 0.38, 0, 0, TAU); g.fill();
        const fr = Math.floor(e.anim) % 2, sp = e.spr;
        const tint = e.flash > 0 ? 'weiss' : e.freezeT > 0 ? 'eis' : e.poisonN > 0 ? 'gift' : null, scv = tint ? getoent(sp.cv, tint) : sp.cv;
        // Treffer: kurz breit und flach gedrückt
        const sqx = e.sq > 0 ? 1 + e.sq * 1.6 : 1, sqy = e.sq > 0 ? 1 - e.sq * 1.4 : 1;
        const gm = e.gross || (e.elite ? 1.5 : 1);
        if (e.spez) { g.globalAlpha = 0.35 + Math.sin(t * 6) * 0.1; g.fillStyle = e.col; g.beginPath(); ell(e.x, e.y + e.r * 0.5, e.r * 1.3, e.r * 0.5, 0, 0, TAU); g.fill(); g.globalAlpha = 1; }
        if (sp.kind === 'mon') { const s = sp.size * gm; g.save(); g.translate(e.x, e.y + s * 0.35); if (e.face < 0) g.scale(-1, 1); g.scale(sqx, sqy); g.drawImage(scv, fr * sp.size, 0, sp.size, sp.size, -s / 2, -s * 0.85 - s * 0.15, s, s); g.restore(); }
        else { const reit = (EIG === 'falbenbund' || EIG === 'ostmark') && e.arch === 'schnell' && !e.maske; if (reit) { const f = e.face < 0 ? -1 : 1, q = Math.floor(e.anim * 2) % 2, X = Math.round(e.x), Y = Math.round(e.y); g.fillStyle = e.flash > 0 ? '#fff' : ['#8a5e36', '#c8a064', '#4a3426'][e.id % 3]; g.fillRect(X - 8, Y - 2, 16, 6); g.fillRect(X + (f > 0 ? 7 : -10), Y - 7, 3, 7); g.fillRect(X + (f > 0 ? 8 : -13), Y - 8, 5, 3); g.fillRect(X - 7 + q, Y + 4, 2, 4); g.fillRect(X - 3 - q, Y + 4, 2, 4); g.fillRect(X + 2 + q, Y + 4, 2, 4); g.fillRect(X + 6 - q, Y + 4, 2, 4); g.fillStyle = '#2a1c14'; g.fillRect(X - f * 9 - 1, Y - 2, 2, 6); }
          const sc2 = sp.scale * gm * (reit ? 0.9 : 1), row = e.face < 0 ? 3 : 2, w2 = SW * sc2 * sqx, h2 = SH * sc2 * sqy; g.drawImage(scv, (e.stunT > 0 ? 0 : Math.floor(e.anim) % 4) * SW, row * SH, SW, SH, Math.round(e.x - w2 / 2), Math.round(e.y - h2 + (reit ? -1 : 4)), w2, h2); }
        // Kleiner Lebensbalken unter großen Gegnern (Boss, Anführer, Spezialgegner, verwundete Brocken)
        if (e.elite || e.boss || e.spez || (e.arch === 'tank' && e.hp < e.maxhp) || (e.hitT > 0 && e.hp < e.maxhp)) { const w = e.boss ? 36 : e.spez ? 28 : e.elite ? 20 : 14, h = e.boss || e.spez ? 3 : 2, y0 = e.y + e.r * (e.boss ? 0.9 : 0.75) + 3, q = Math.max(0, e.hp / e.maxhp); g.fillStyle = 'rgba(20,6,6,.85)'; g.fillRect(Math.round(e.x - w / 2) - 1, Math.round(y0) - 1, w + 2, h + 2); g.fillStyle = e.boss ? '#ff4040' : e.spez ? e.col : e.elite ? '#ffa040' : '#d06a50'; g.fillRect(Math.round(e.x - w / 2), Math.round(y0), Math.max(0, Math.round(w * q)), h); }
        if (e.burnT > 0) { g.fillStyle = '#ff8a3a'; g.fillRect(e.x - 1, e.y - e.r - 4, 2, 2); }
      }
      for (const v of EG.raben) { const w = Math.sin(t * 22 + v.x) > 0 ? -2 : 1; g.fillStyle = '#1c1a22'; g.fillRect(v.x - 2, v.y - 1, 4, 3); g.fillRect(v.x - 5, v.y + w, 3, 1); g.fillRect(v.x + 2, v.y + w, 3, 1); }
      // Beschwörungen
      for (const s of summons) {
        if (s.kind === 'rabe') { g.fillStyle = '#2a2830'; const wy = Math.sin(t * 20) > 0 ? -2 : 1; g.fillRect(s.x - 2, s.y - 1, 4, 3); g.fillRect(s.x - 4, s.y + wy, 2, 1); g.fillRect(s.x + 2, s.y + wy, 2, 1); g.fillStyle = '#e0c040'; g.fillRect(s.x + 2, s.y, 1, 1); }
        else if (s.kind === 'wolf' || s.kind === 'jagdwolf') { g.globalAlpha = 0.85; g.fillStyle = s.kind === 'jagdwolf' ? '#c0d0ff' : '#a8b8d0'; const f = s.fx < 0 ? -1 : 1; g.fillRect(s.x - 5, s.y - 3, 10, 4); g.fillRect(s.x + 3 * f - 1, s.y - 5, 4, 3); g.fillRect(s.x - 4, s.y + 1, 2, 3); g.fillRect(s.x + 2, s.y + 1, 2, 3); g.fillStyle = '#ffffff'; g.fillRect(s.x + 4 * f, s.y - 4, 1, 1); g.globalAlpha = 1; }
        else if (s.kind === 'ratte') { g.fillStyle = '#7a6a5a'; const f2 = s.fx < 0 ? -1 : 1; g.fillRect(s.x - 3, s.y - 2, 6, 3); g.fillRect(s.x + 3 * f2 - 1, s.y - 3, 2, 2); g.fillStyle = '#ffd040'; g.fillRect(s.x - 1, s.y - 4, 2, 1); }
        else if (s.kind === 'biene') { g.fillStyle = '#f0c030'; g.fillRect(s.x - 1, s.y - 1, 2, 2); g.fillStyle = '#202020'; g.fillRect(s.x, s.y - 1, 1, 2); }
      }
      // Helfer
      if (aktiv) { const a = aktiv; g.globalAlpha = a.life - a.t < 1 ? (a.life - a.t) : 1; if (a.cv) g.drawImage(a.cv, (Math.floor(t * 8) % 4) * SW, 2 * SH, SW, SH, Math.round(a.x - SW / 2), Math.round(a.y - SH + 4), SW, SH); else { g.fillStyle = '#9fd8ff'; g.fillRect(a.x - 3, a.y - 10, 6, 10); } g.fillStyle = '#9fd8ff'; g.fillRect(a.x - 1, a.y - SH - 1, 2, 2); g.globalAlpha = 1; }
      // Spieler
      const fr = P.moving ? Math.floor(P.walk) % 4 : 4 + (Math.floor(t * 2) % 2), row = P.dir;
      if (P.inv > 0 && Math.floor(t * 20) % 2) g.globalAlpha = 0.5;
      g.fillStyle = 'rgba(0,0,0,.3)'; g.fillRect(P.x - 5, P.y + 3, 10, 2);
      g.drawImage(heroCv, fr * SW, row * SH, SW, SH, Math.round(P.x - SW / 2), Math.round(P.y - SH + 4), SW, SH);
      g.globalAlpha = 1;
      if (P.shield > 0) { g.strokeStyle = '#9fd8ff'; g.globalAlpha = 0.6; g.beginPath(); arcS(P.x, P.y - 6, 11, 0, TAU); g.stroke(); g.globalAlpha = 1; }
      if (owned.has('gewitterwolke')) { const cy = P.y - 36 + Math.sin(t * 2) * 2; g.globalAlpha = 0.8; g.fillStyle = '#6a7090'; g.fillRect(P.x - 10, cy, 20, 5); g.fillRect(P.x - 6, cy - 3, 12, 4); g.fillStyle = '#9098b8'; g.fillRect(P.x - 5, cy - 2, 6, 2); g.globalAlpha = 1; }
      // Leben unter der Figur
      g.fillStyle = '#300'; g.fillRect(P.x - 9, P.y + 6, 18, 2); g.fillStyle = P.hp / P.maxhp < 0.3 ? '#ff5040' : '#60d060'; g.fillRect(P.x - 9, P.y + 6, 18 * Math.max(0, P.hp / P.maxhp), 2);
      // Geschosse
      for (const s of shots) {
        if (!onScreen(s.x, s.y, 10)) continue;
        const a = s.orbit || s.spiral ? s.rot : Math.atan2(s.vy, s.vx);
        g.save(); g.translate(s.x, s.y);
        if (s.fade) g.globalAlpha = Math.max(0, s.life / 0.4);
        g.fillStyle = s.col;
        switch (s.shape) {
          case 'pfeil': g.rotate(a); g.fillRect(-5, 0, 8, 1); g.fillStyle = '#c0c0c8'; g.fillRect(3, -1, 2, 3); g.fillStyle = '#e8e0cc'; g.fillRect(-6, -1, 2, 3); break;
          case 'bolzen': g.rotate(a); g.fillRect(-5, -1, 10, 2); g.fillStyle = '#d0d0d8'; g.fillRect(4, -1, 3, 2); break;
          case 'messer': g.rotate(a); g.fillRect(-3, 0, 6, 1); g.fillStyle = '#6a4a30'; g.fillRect(-5, 0, 2, 1); break;
          case 'axt': g.rotate(s.rot); g.fillStyle = '#7a5232'; g.fillRect(-1, -5, 2, 10); g.fillStyle = s.col; g.fillRect(1, -5, 4, 5); break;
          case 'bumerang': g.rotate(s.rot); g.fillRect(-5, -1, 6, 2); g.fillRect(-1, -1, 2, 6); break;
          case 'stein': g.fillRect(-2, -2, 4, 4); g.fillStyle = '#e0e0e0'; g.fillRect(-2, -2, 1, 1); break;
          case 'flamme': { const s2 = 2 + (1 - s.life / 0.4) * 4; g.fillStyle = s.life > 0.25 ? '#ffe070' : '#ff7a2a'; g.fillRect(-s2 / 2, -s2 / 2, s2, s2); break; }
          case 'glut': g.fillStyle = '#ff4a1a'; g.fillRect(-3, -3, 6, 6); g.fillStyle = '#ffd060'; g.fillRect(-1, -2, 2, 2); break;
          case 'kristall': g.rotate(t * 3); g.fillRect(-1, -4, 2, 8); g.fillRect(-3, -1, 6, 2); break;
          case 'kugel': g.fillStyle = '#5a5a60'; g.fillRect(-4, -4, 8, 8); g.fillStyle = '#c0c4cc'; g.fillRect(-3, -3, 2, 2); g.fillStyle = '#8a8a90'; g.fillRect(-6, -1, 2, 2); g.fillRect(4, -1, 2, 2); g.fillRect(-1, -6, 2, 2); g.fillRect(-1, 4, 2, 2); break;
          case 'geist': g.globalAlpha = 0.85; g.fillRect(-2, -2, 4, 4); g.fillStyle = '#ffffff'; g.fillRect(-1, -1, 1, 1); g.globalAlpha = 0.4; g.fillRect(-1 - Math.cos(a) * 4, -1 - Math.sin(a) * 4, 2, 2); break;
          case 'sichel': g.rotate(s.rot); g.fillRect(-4, -4, 2, 8); g.fillRect(-2, -5, 4, 2); g.fillRect(-2, 3, 4, 2); break;
          case 'dart': g.rotate(a); g.fillRect(-3, 0, 6, 1); g.fillStyle = '#5a8a2a'; g.fillRect(-4, -1, 2, 3); break;
          case 'kugelblitz': { const r2 = 4 + Math.sin(t * 30) * 1; g.fillStyle = '#fff6a0'; g.fillRect(-r2 / 2, -r2 / 2, r2, r2); g.fillStyle = '#ffffff'; g.fillRect(-1, -1, 2, 2); g.fillStyle = '#f0e070'; for (let i = 0; i < 4; i++) { const aa = t * 12 + i * 1.57; g.fillRect(Math.cos(aa) * 6 - 1, Math.sin(aa) * 6 - 1, 2, 2); } break; }
          case 'eisspeer': g.rotate(a); g.fillStyle = '#c8f0ff'; g.fillRect(-8, -1, 14, 2); g.fillStyle = '#ffffff'; g.fillRect(4, -2, 4, 4); g.fillStyle = '#8ad0f0'; g.fillRect(-9, -2, 2, 4); break;
          case 'schild': g.fillStyle = '#6a4a2a'; g.fillRect(-5, -5, 10, 10); g.fillStyle = '#a88a5a'; g.fillRect(-4, -4, 8, 8); g.fillStyle = '#e0b040'; g.fillRect(-1, -1, 2, 2); break;
          case 'falke': { g.rotate(a); const wy2 = Math.sin(t * 25) > 0 ? -4 : 1; g.fillStyle = '#9a6a3a'; g.fillRect(-4, -1, 8, 3); g.fillRect(-2, wy2, 5, 2); g.fillRect(-2, -wy2 - 1, 5, 2); g.fillStyle = '#e0b040'; g.fillRect(4, 0, 2, 1); break; }
          case 'krug': g.fillStyle = '#6a8a3a'; g.fillRect(-2, -3, 4, 5); g.fillStyle = '#c8b090'; g.fillRect(-1, -4, 2, 1); break;
          case 'irrlicht': { g.globalAlpha = 0.5; g.fillStyle = '#90e070'; g.fillRect(-3, -3, 6, 6); g.globalAlpha = 1; g.fillStyle = '#f0ffe0'; g.fillRect(-1.5, -1.5, 3, 3); break; }
          case 'haken': g.rotate(a); g.fillStyle = '#6a5a4a'; g.fillRect(-10, 0, 10, 1); g.fillStyle = '#c8d8e0'; g.fillRect(0, -1, 4, 3); g.fillRect(2, -3, 2, 2); break;
          case 'schneeball': { const r3 = s.r; g.fillStyle = '#c8e0f0'; g.beginPath(); arcS(0, 0, r3, 0, TAU); g.fill(); g.fillStyle = '#ffffff'; g.beginPath(); arcS(-r3 * 0.25, -r3 * 0.25, r3 * 0.55, 0, TAU); g.fill(); break; }
          case 'funke': g.fillStyle = '#ffe080'; g.fillRect(-1, -1, 2, 2); g.globalAlpha = 0.5; g.fillStyle = '#ff8030'; g.fillRect(-1 - Math.cos(a) * 3, -1 - Math.sin(a) * 3, 2, 2); break;
          case 'keiler': { g.scale(s.vx < 0 ? -1 : 1, 1); g.fillStyle = '#6a4a30'; g.fillRect(-7, -4, 12, 6); g.fillRect(4, -3, 4, 4); g.fillStyle = '#f0e8d0'; g.fillRect(7, 0, 2, 1); g.fillStyle = '#4a3020'; g.fillRect(-6, 2, 2, 2); g.fillRect(2, 2, 2, 2); break; }
          default: g.fillRect(-1, -1, 2, 2);
        }
        g.restore();
      }
      for (const s of enemyShots) { g.fillStyle = '#ff5050'; g.fillRect(s.x - 2, s.y - 2, 4, 4); g.fillStyle = '#ffd0d0'; g.fillRect(s.x - 1, s.y - 1, 2, 2); }
      // Effekte
      for (const f of fx) {
        const k = f.t / f.life;
        g.globalAlpha = Math.max(0, 1 - k);
        if (f.k === 'ring' || f.k === 'welle' || f.k === 'rune' || f.k === 'eis') { g.strokeStyle = f.col; g.lineWidth = f.k === 'welle' ? 3 : 1.5; g.beginPath(); ell(f.x, f.y, f.r * (f.k === 'welle' ? k : 0.6 + k * 0.4), f.r * 0.7 * (f.k === 'welle' ? k : 0.6 + k * 0.4), 0, 0, TAU); g.stroke(); g.lineWidth = 1; }
        else if (f.k === 'beben') { g.fillStyle = f.col; g.globalAlpha *= 0.35; g.beginPath(); ell(f.x, f.y, f.r * (0.4 + k * 0.6), f.r * 0.6 * (0.4 + k * 0.6), 0, 0, TAU); g.fill(); }
        else if (f.k === 'wurzel') { g.fillStyle = '#7a5a2a'; for (let i = 0; i < 5; i++) { const a = i * 1.26, l = f.r * (0.3 + 0.7 * Math.min(1, k * 3)); g.fillRect(f.x + Math.cos(a) * l * 0.5 - 1, f.y + Math.sin(a) * l * 0.35 - 4, 2, 6); } }
        else if (f.k === 'hieb') { g.strokeStyle = f.col; g.lineWidth = 2; g.beginPath(); arcS(f.x, f.y - 4, f.r * 0.85, f.a - f.s * (1 - k * 0.3), f.a + f.s * (k * 1.6 - 0.6)); g.stroke(); g.lineWidth = 1; }
        else if (f.k === 'stoss' || f.k === 'strahl' || f.k === 'dornen') { g.strokeStyle = f.col; g.lineWidth = f.k === 'strahl' ? 3 : 2; g.beginPath(); g.moveTo(f.x, f.y - 4); g.lineTo(f.x2, f.y2 - 4); g.stroke(); if (f.k === 'dornen') { g.fillStyle = f.col; for (let i = 1; i < 6; i++) { const px = f.x + (f.x2 - f.x) * i / 6, py = f.y + (f.y2 - f.y) * i / 6; g.fillRect(px - 1, py - 6, 2, 5); } } g.lineWidth = 1; }
        else if (f.k === 'prall') { g.strokeStyle = f.col; g.fillStyle = f.col; const rr2 = f.r * (0.4 + k * 0.8); g.lineWidth = 1; g.beginPath(); ell(f.x, f.y, rr2, rr2 * 0.75, 0, 0, TAU); g.stroke(); for (let i = -1; i <= 1; i++) { const aa = f.a + Math.PI + i * 0.7, l = 2 + k * f.r; g.fillRect(f.x + Math.cos(aa) * l - 1, f.y + Math.sin(aa) * l - 1, 2, 2); } g.fillRect(f.x - 1, f.y - 1, 2, 2); }
        else if (f.k === 'blitz') { g.strokeStyle = '#fff6a0'; g.beginPath(); g.moveTo(f.x, f.y); const mx2 = (f.x + f.x2) / 2 + rnd(-5, 5), my2 = (f.y + f.y2) / 2 + rnd(-5, 5); g.lineTo(mx2, my2); g.lineTo(f.x2, f.y2); g.stroke(); }
        else if (f.k === 'einschlag') { g.strokeStyle = '#fff6a0'; g.lineWidth = 2; g.beginPath(); g.moveTo(f.x + rnd(-6, 6), f.y - 120); g.lineTo(f.x + rnd(-6, 6), f.y - 60); g.lineTo(f.x + rnd(-4, 4), f.y - 30); g.lineTo(f.x, f.y); g.stroke(); g.lineWidth = 1; g.fillStyle = '#ffffa0'; g.fillRect(f.x - 3, f.y - 2, 6, 3); }
        else if (f.k === 'zapfen') { g.fillStyle = '#c8f0ff'; const y = f.y - 80 * (1 - k); g.fillRect(f.x - 1, y - 8, 3, 8); g.fillRect(f.x, y, 1, 2); }
        else if (f.k === 'netzflug') { g.strokeStyle = '#e8e8d8'; g.lineWidth = 1; g.beginPath(); g.moveTo(f.x, f.y); g.lineTo(f.x + (f.x2 - f.x) * k, f.y + (f.y2 - f.y) * k - Math.sin(k * Math.PI) * 20); g.stroke(); }
        else if (f.k === 'pfeilfall') { g.fillStyle = '#e8e0c8'; const y = f.y - 50 * (1 - k); g.fillRect(f.x, y - 6, 1, 6); }
        else if (f.k === 'puff') { g.fillStyle = f.col; const r = f.r * (0.5 + k); g.fillRect(f.x - r, f.y - 1, 2, 2); g.fillRect(f.x + r - 2, f.y - 1, 2, 2); g.fillRect(f.x - 1, f.y - r, 2, 2); g.fillRect(f.x - 1, f.y + r - 2, 2, 2); }
        else if (f.k === 'funke') { g.fillStyle = f.col; g.fillRect(f.x, f.y - k * 6, 1, 1); }
        else if (f.k === 'splitter') { g.fillStyle = f.col; const px = f.x + f.vx * f.t, py = f.y + f.vy * f.t + 160 * f.t * f.t; g.fillRect(Math.round(px), Math.round(py), f.s, f.s); }
        else if (f.k === 'glitzer') { g.fillStyle = f.col; const px = f.x + f.vx * f.t, py = f.y + f.vy * f.t + 60 * f.t * f.t; g.fillRect(px - 1, py - 1, 2, 2); }
        else if (f.k === 'lvlup') { g.globalAlpha = Math.max(0, 1 - k); g.strokeStyle = '#ffe070'; g.lineWidth = 3; g.beginPath(); ell(f.x, f.y - 4, 10 + k * 70, (10 + k * 70) * 0.6, 0, 0, TAU); g.stroke(); g.strokeStyle = '#fff6c0'; g.lineWidth = 1; g.beginPath(); ell(f.x, f.y - 4, 4 + k * 45, (4 + k * 45) * 0.6, 0, 0, TAU); g.stroke(); for (let i = 0; i < 8; i++) { const aa = i * 0.785 + k * 2; g.fillStyle = '#ffe070'; g.fillRect(f.x + Math.cos(aa) * k * 50 - 1, f.y - 4 + Math.sin(aa) * k * 30 - 6 * k - 1, 2, 2); } g.lineWidth = 1; }
        else if (f.k === 'einschlagrot') { g.fillStyle = '#ff6a40'; g.globalAlpha = Math.max(0, 1 - k) * 0.8; g.beginPath(); ell(f.x, f.y, f.r * (0.8 + k * 0.4), f.r * 0.75 * (0.8 + k * 0.4), 0, 0, TAU); g.fill(); }
        else if (f.k === 'fels') { if (f.t >= 0) { const y = f.y - 90 * (1 - Math.min(1, f.t / f.life)); g.globalAlpha = 1; g.fillStyle = '#7a6a5a'; g.fillRect(f.x - 3, y - 6, 6, 6); g.fillStyle = '#a89888'; g.fillRect(f.x - 2, y - 6, 2, 2); } }
        else if (f.k === 'staub' || f.k === 'sporen' || f.k === 'krater') { g.fillStyle = f.col; g.globalAlpha = Math.max(0, 1 - k) * 0.6; for (let i = 0; i < 8; i++) { const aa = i * 0.785, rr = f.r * (0.3 + k * 0.7); g.fillRect(f.x + Math.cos(aa) * rr - 2, f.y + Math.sin(aa) * rr * 0.6 - 2, 4, 4); } if (f.k === 'krater') { g.globalAlpha = Math.max(0, 1 - k); g.strokeStyle = '#fff8c0'; g.lineWidth = 2; g.beginPath(); ell(f.x, f.y, f.r * k, f.r * 0.6 * k, 0, 0, TAU); g.stroke(); g.lineWidth = 1; } }
        else if (f.k === 'stern') { const y = f.y - 140 * (1 - k), x = f.x - 60 * (1 - k); g.fillStyle = '#fff8c0'; g.fillRect(x - 2, y - 2, 4, 4); g.globalAlpha = 0.5; g.fillRect(x - 8 * 1.5, y - 8 * 2.3, 8, 2); g.globalAlpha = 0.35; g.fillStyle = '#ffd060'; g.beginPath(); ell(f.x, f.y, 14 * k, 9 * k, 0, 0, TAU); g.fill(); }
        else if (f.k === 'peitsche') { g.strokeStyle = f.col; g.lineWidth = 2; g.beginPath(); g.moveTo(f.x, f.y - 4); const mx3 = (f.x + f.x2) / 2, my3 = f.y - 14 * (1 - k); g.quadraticCurveTo(mx3, my3, f.x2, f.y2 - 4); g.stroke(); g.lineWidth = 1; }
      }
      g.globalAlpha = 1;
      // Zahlen
      for (const tx of texts) { g.globalAlpha = Math.min(1, 1.6 - tx.t / 0.7 * 1.6); const y = tx.y - tx.t * 18 - (tx.big ? 4 : 0); pixelZahl(g, String(tx.v), tx.x, y, tx.big ? 2 : 1, tx.col); }
      g.globalAlpha = 1;
      g.restore();
      himmel();
      if (!vignette) { vignette = document.createElement('canvas'); vignette.width = VW; vignette.height = VH; const vg = vignette.getContext('2d'), gr = vg.createRadialGradient(VW / 2, VH / 2, Math.min(VW, VH) * 0.35, VW / 2, VH / 2, Math.hypot(VW, VH) * 0.55); gr.addColorStop(0, 'rgba(8,6,14,0)'); gr.addColorStop(1, 'rgba(8,6,14,.55)'); vg.fillStyle = gr; vg.fillRect(0, 0, VW, VH); }
      g.drawImage(vignette, 0, 0);
      for (const pu of pickups) { if (pu.k !== 'truhe' || onScreen(pu.x, pu.y, -12)) continue; const a = Math.atan2(pu.y - P.y, pu.x - P.x), ex = clamp(VW / 2 + Math.cos(a) * VW, 16, VW - 16), ey = clamp(VH / 2 + Math.sin(a) * VH, 30, VH - 16); g.save(); g.translate(ex, ey); g.rotate(a); g.fillStyle = '#ffd070'; g.beginPath(); g.moveTo(8, 0); g.lineTo(-4, -6); g.lineTo(-4, 6); g.fill(); g.restore(); const im = bild('truhe'); if (im && im.complete) g.drawImage(im, ex - 8 - Math.cos(a) * 14, ey - 8 - Math.sin(a) * 14, 16, 16); }
      // Rand rot bei wenig Leben
      if (P.hp / P.maxhp < 0.3) { g.fillStyle = `rgba(200,0,0,${0.12 + Math.sin(t * 6) * 0.06})`; g.fillRect(0, 0, VW, 3); g.fillRect(0, VH - 3, VW, 3); g.fillRect(0, 0, 3, VH); g.fillRect(VW - 3, 0, 3, VH); }
      // HUD
      hZeit.textContent = marsch ? `${Math.min(100, Math.floor((fortschritt / strecke) * 100))} %` : endlos ? fmtZeit(t) : fmtZeit(Math.max(0, dauer - t));
      hpFill.style.width = `${Math.max(0, (P.hp / P.maxhp) * 100)}%`; hpText.textContent = `${Math.max(0, Math.ceil(P.hp))} / ${P.maxhp}`; hpBar.classList.toggle('low', P.hp / P.maxhp < 0.3);
      if (marsch) mFill.style.width = `${Math.min(100, (fortschritt / strecke) * 100)}%`;
      hKills.textContent = `☠ ${kills}`; hLv.textContent = `Stufe ${lvl}`;
      xpFill.style.width = `${Math.min(100, (xp / xpNeed) * 100)}%`;
    }

    /* ───────── Start / Schleife / Ende ───────── */
    let last = performance.now(), raf = 0, drawFehler = false;
    function loop(now) {
      if (over) return;
      raf = requestAnimationFrame(loop);
      let dt = Math.max(0, Math.min(0.05, (now - last) / 1000)); last = Math.max(last, now); // rAF-Zeit kann vor performance.now() liegen → nie negativ
      if (opts.speedup) dt *= opts.speedup;
      if (hitstop > 0) { hitstop -= dt; dt = 0; }
      if (!paused && dt > 0) { const steps = dt > 0.034 ? 2 : 1; for (let i = 0; i < steps && !over && !paused; i++) { try { update(dt / steps); } catch (err) { if (!drawFehler) { drawFehler = true; console.error('Kampf-Fehler', err); } } } }
      try { draw(); } catch (err) { if (!drawFehler) { drawFehler = true; console.error('Kampf-Zeichenfehler', err); } }
    }
    function ende(sieg, aufgegeben = false) {
      if (over) return; over = true; cancelAnimationFrame(raf);
      removeEventListener('keydown', kd); removeEventListener('keyup', ku); removeEventListener('resize', resize); document.removeEventListener('visibilitychange', vis);
      draw();
      const res = { sieg, aufgegeben, kills, stufe: lvl, zeit: Math.round(t), boss: bossKilled, serie: serieMax, items: [...owned.values()].map((o) => [o.id, o.lv]), legenden: [...legends.keys()] };
      modal.hidden = false; modal.innerHTML = '';
      const box = el('div', 'hb-box'); box.append(el('h3', 'hb-h', endlos ? 'Die Übung ist vorbei' : sieg ? 'Sieg!' : aufgegeben ? 'Rückzug' : 'Du bist gefallen'));
      box.append(el('p', 'hb-sub', `${fmtZeit(t)} überstanden · ${kills} Gegner besiegt · Stufe ${lvl}${bossKilled ? ' · Anführer besiegt' : ''}`));
      if (serieMax >= 10) box.append(el('p', 'hb-sub', `Höchste Serie: ${serieMax.toLocaleString('de-DE')}× am Stück`));
      try { dispatchEvent(new CustomEvent('mh-kampf-ende', { detail: res })); } catch { /* */ }
      if (opts.rekord != null) box.append(el('p', 'hb-sub', t > opts.rekord ? 'Neuer Rekord!' : `Dein Rekord: ${fmtZeit(opts.rekord)}`));
      const ks = aktiveKombis(); if (ks.length || legends.size) box.append(el('p', 'hb-sub', `${ks.length} Kombis${legends.size ? `, ${legends.size} Legende${legends.size > 1 ? 'n' : ''}` : ''}`));
      const w = el('div', 'hb-build'); for (const o of [...owned.values()].sort((a, b) => b.lv - a.lv).slice(0, 18)) { const r = el('div', 'hb-bitem'); r.append(itemIcon(ITEM[o.id]), el('span', null, `${ITEM[o.id].name} · ${o.lv}`)); w.append(r); } box.append(w);
      const b = el('button', 'hb-btn', 'Weiter'); b.onclick = () => { root.remove(); resolve(res); };
      box.append(el('div', 'hb-row')); box.lastChild.append(b); modal.append(box);
      if (opts.autoclose) setTimeout(() => b.click(), 50);
    }

    // Startausrüstung
    recompute();
    for (const [id, lv] of Object.entries(meta.start)) { for (let i = 0; i < lv; i++) nimm(id, true); }
    if (!owned.size) nimm(pick(['kurzschwert', 'bogen', 'wurfmesser', 'wurfaxt']), true);
    P.x0 = 0; P.y0 = 0; P.hp = ST.maxhp;
    // Einleitung
    paused = true; modal.hidden = false;
    const intro = el('div', 'hb-box');
    intro.append(el('h3', 'hb-h', opts.titel || 'Kampf'));
    if (opts.text) intro.append(el('p', 'hb-sub', opts.text));
    intro.append(el('p', 'hb-sub', `${marsch ? 'Schlag dich nach rechts durch die Horden bis zum Ziel (⚑) – je schneller du vorstößt, desto heftiger wird es.' : endlos ? 'Halte so lange durch, wie du kannst.' : `Überstehe ${fmtZeit(dauer)}.`} Du greifst von selbst an – du bestimmst nur, wohin du läufst (WASD/Pfeiltasten oder mit dem Finger ziehen). Gegner hinterlassen Erfahrung; bei jedem Aufstieg wählst du ein Item. Partner-Items verstärken sich; ist eine Waffe auf Stufe 6 und hat eine Kombi, verschmilzt sie in der nächsten Truhe. Weiche roten Kreisen aus!`));
    const start = [...owned.values()].map((o) => `${ITEM[o.id].name} ${o.lv}`).join(', ');
    intro.append(el('p', 'hb-sub', `Zu Beginn: ${start}.${helferListe.length ? ` Unterstützung: ${helferListe.map((h) => h.name).join(', ')}.` : ''}`));
    if (meta.quellen.length) intro.append(el('p', 'hb-sub small', meta.quellen.slice(0, 5).join(' · ')));
    // Schwerpunkt: ein Merkmal, dessen Items öfter angeboten werden (und dessen Set um 1 früher greift)
    const swBox = el('div', 'hb-sw'); swBox.append(el('p', 'hb-sub small', 'Schwerpunkt (Items dieses Merkmals kommen dreimal so oft, ihr Set zählt +1):'));
    const swRow = el('div', 'hb-swrow');
    const swWahl = (tag) => { sw.tag = tag; try { localStorage.setItem('mh_schwerpunkt', tag); } catch { /* egal */ } for (const b of swRow.children) b.classList.toggle('an', b.dataset.tag === tag); recompute(); };
    for (const [tag, M] of [['', { name: 'Keiner', farbe: '#a89878' }], ...Object.entries(MERKMALE)]) { const b = el('button', 'hb-swbtn', M.name); b.dataset.tag = tag; b.style.borderColor = M.farbe; b.onclick = () => swWahl(tag); swRow.append(b); }
    swBox.append(swRow); intro.append(swBox); swWahl(sw.tag);
    const go = el('button', 'hb-btn', 'Los!'); go.onclick = () => { modal.hidden = true; paused = false; last = performance.now(); SFX.start(); };
    const row0 = el('div', 'hb-row'); row0.append(go); intro.append(row0); modal.append(intro);
    if (opts.autostart) go.click();
    raf = requestAnimationFrame(loop);
    if (opts.debug) opts.debug({ P, enemies, dmgLog, owned, nimm, get ST() { return ST; }, get t() { return t; }, get lvl() { return lvl; }, get kills() { return kills; }, aktiveKombis, legends, modal, zeigeAuswahl, ende, truheOeffnen, nimmRelikt, fusionBereit, SZ, sw, spawnSpezial, get spezialAt() { return spezialAt; } });
  });
}
