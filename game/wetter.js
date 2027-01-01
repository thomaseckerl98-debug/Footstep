// Wetter: Namen, kleine Pixelbilder, Vorhersage und Wirkung. Die Daten kommen vom Server (wetter_info), hier wird nur gezeigt.
export const WETTER_NAME = { sonne: 'Sonnig', heiter: 'Heiter', wolkig: 'Wolkig', regen: 'Regen', gewitter: 'Gewitter', sturm: 'Sturm', nebel: 'Nebel', schnee: 'Schneefall', schneesturm: 'Schneesturm', hitze: 'Hitze' };
export const ZONEN = { norden: 'Norden', mitte: 'Mitte', osten: 'Osten', sueden: 'Süden', inseln: 'Sonneninseln', meer: 'Auf See' };
export const STURM = new Set(['sturm', 'gewitter', 'schneesturm']);
// Mitte der Gegenden auf der Weltkarte (für die Wetterzeichen) und ihre Ausdehnung
export const ZONEN_FELD = { norden: [0, 0, 3900, 750, 2000, 330], mitte: [0, 750, 3900, 2000, 2150, 1420], sueden: [0, 2000, 3900, 3000, 2150, 2560], osten: [3900, 0, 5600, 3000, 4800, 1420], inseln: [-1536, 0, 0, 3000, -830, 1180], meer: [-500, 900, 260, 2900, -150, 2200] };
// Wie die Dorfszene es zeichnet
export const szeneArt = (a) => (a === 'sonne' || a === 'heiter' ? 'klar' : a || 'klar');
let daten = null, versatz = 0, geholt = 0, laeuft = null;
export const wetterDaten = () => daten;
export async function wetterLaden(db, neu = false) {
  if (!neu && daten && Date.now() - geholt < 600000) return daten;
  if (laeuft) return laeuft;
  laeuft = db.rpc('wetter_info').then(({ data, error }) => {
    laeuft = null; if (error || !data?.zonen) { if (error) console.warn('Wetter:', error.message); return daten; }
    for (const z in data.zonen) data.zonen[z] = data.zonen[z].map(([a, v, b]) => [a, Date.parse(v), Date.parse(b)]);
    daten = data; versatz = Date.parse(data.jetzt) - Date.now(); geholt = Date.now(); return daten;
  }, () => { laeuft = null; return daten; });
  return laeuft;
}
export const wetterJetzt = (zone = daten?.zone, t = Date.now() + versatz) => daten?.zonen?.[zone]?.find(([, v, b]) => t >= v && t < b)?.[0] || null;
export const wetterAb = (zone = daten?.zone, t = Date.now() + versatz) => (daten?.zonen?.[zone] || []).filter(([, , b]) => b > t);
export const naechsterSturm = (zone) => wetterAb(zone).find(([a]) => STURM.has(a)) || null;
export const sturmAufSee = () => STURM.has(wetterJetzt('meer'));
export const grad = (zone, art, std = new Date(Date.now() + versatz).getHours(), jz = 'winter') => {
  const b = zone === 'inseln' ? 23 : { winter: -1, fruehling: 11, sommer: 21, herbst: 10 }[jz] + ({ norden: -4, sueden: 3, meer: 2 }[zone] || 0);
  return Math.round(b + ({ sonne: 3, heiter: 1, regen: -1, gewitter: -2, sturm: -2, schnee: -2, schneesturm: -7, hitze: 9 }[art] || 0) + Math.sin((std - 9) / 24 * Math.PI * 2) * 3.5);
};
// Pixelbild 16 × 16
export function wetterBild(art, nacht = false, k = 2) {
  const cv = document.createElement('canvas'); cv.width = cv.height = 16 * k; cv.className = 'wetter-bild'; cv.setAttribute('aria-hidden', 'true'); zeichneWetterBild(cv.getContext('2d'), art, 0, 0, k, nacht); return cv;
}
export function zeichneWetterBild(c, art, X, Y, k, nacht = false) {
  const p = (x, y, w, h, f) => { c.fillStyle = f; c.fillRect(Math.round(X + x * k), Math.round(Y + y * k), Math.ceil(w * k), Math.ceil(h * k)); };
  const sonne = (x, y, r = 3) => {
    if (nacht) { for (let j = -r; j <= r; j++) { const h = Math.round(Math.sqrt(r * r - j * j)); p(x - h, y + j, h * 2, 1, '#e8e4c8'); } for (let j = -r; j <= r - 2; j++) { const h = Math.round(Math.sqrt(Math.max(0, r * r - (j + 1) * (j + 1)))); p(x - h + 3, y + j, Math.max(1, h * 2 - 2), 1, '#2a3350'); } return; }
    for (let j = -r; j <= r; j++) { const h = Math.round(Math.sqrt(r * r - j * j)); p(x - h, y + j, h * 2, 1, j < 0 ? '#ffe27a' : '#f4c23c'); }
    for (const [a, b] of [[0, -r - 2], [0, r + 2], [-r - 3, 0], [r + 2, 0], [-r - 1, -r - 1], [r, -r - 1], [-r - 1, r + 1], [r, r + 1]]) p(x + a, y + b, 1, 1, '#f4c23c');
  };
  const wolke = (x, y, d = 0) => { const f = d ? ['#8a93a4', '#6a7284', '#525a6c'] : ['#ffffff', '#dfe6ee', '#b4bfcc']; p(x + 3, y, 4, 1, f[0]); p(x + 2, y + 1, 7, 1, f[0]); p(x, y + 2, 11, 2, f[1]); p(x - 1, y + 4, 13, 1, f[1]); p(x, y + 5, 11, 1, f[2]); };
  if (art === 'sonne') sonne(8, 8, 4);
  else if (art === 'hitze') { sonne(8, 6, 4); for (const x of [3, 7, 11]) { p(x, 13, 1, 1, '#f08a3c'); p(x + 1, 14, 1, 1, '#f08a3c'); p(x, 15, 1, 1, '#f08a3c'); } }
  else if (art === 'heiter') { sonne(5, 5, 3); wolke(4, 8); }
  else if (art === 'wolkig') { wolke(1, 3, 1); wolke(3, 7); }
  else if (art === 'nebel') for (let i = 0; i < 5; i++) p(i % 2 ? 3 : 1, 3 + i * 2.4, i % 2 ? 11 : 13, 1.2, i % 2 ? '#c4ccd6' : '#eef1f5');
  else {
    wolke(2, 3, art !== 'schnee' && art !== 'regen' ? 1 : 0);
    if (art === 'regen' || art === 'gewitter') for (const [x, y] of [[3, 10], [6, 11], [9, 10], [12, 11], [4, 13], [10, 13]]) { p(x, y, 1, 2, '#6fb0e8'); }
    if (art === 'gewitter') { p(7, 9, 2, 2, '#ffd84a'); p(6, 11, 2, 1, '#ffd84a'); p(7, 12, 2, 1, '#ffd84a'); p(6, 13, 2, 1, '#ffd84a'); p(6, 14, 1, 1, '#ffd84a'); }
    if (art === 'schnee' || art === 'schneesturm') for (const [x, y] of [[3, 10], [7, 11], [11, 10], [5, 13], [9, 14], [13, 13]]) p(x, y, 1.4, 1.4, '#ffffff');
    if (art === 'sturm' || art === 'schneesturm') { p(1, 10, 9, 1, '#cfd9e6'); p(10, 9, 1, 1, '#cfd9e6'); p(4, 12, 10, 1, '#cfd9e6'); p(14, 13, 1, 1, '#cfd9e6'); p(2, 14, 6, 1, '#cfd9e6'); }
  }
}
