// Szene: Kamera, Ebenen, Filmeffekte, Leben (Wind, Vögel, Wetter, Rauch, Atmung) und Testmodus.
import { W, H, setMood, PLOTS, ROADS, TREES, PLAZA, BUILDINGS, buildingSprite, WORLD_VERSION, depthScale, LANTERNS, LAND, setLand, LAND_IDS, horizonY, WX0, WX1, WW, RAND, groundCol, STREAMS } from './world.js?v=25';
import { Nature } from './nature.js?v=22';
import { HERO_PLAN, sheetData, SW, SH, FOOT, DIRS } from './chars.js?v=24';
import { heroSprite, HERO_W, HERO_H, HERO_OXL, HERO_TW, HERO_TH, poseOfDay } from './hero.js?v=21';
import { VILLAGERS } from './villagers.js?v=1';
import { Village } from './life.js?v=43';
import { rechneDorf, einwachsen, malLicht, Weidevieh } from './malerisch.js?v=2';
import { ackerPlaetze, ackerBild, flaechenMaske, FLUR } from './aecker.js?v=3';
import './buildings.js?v=21'; // meldet die zusätzlichen Bausätze an
import './gebaeude_neu.js?v=19'; // die 50 Gebäude aus Migration 077
import * as CORE from './core.js?v=3';
import { drawExtra, drawScaffold } from './extras.js?v=4';
import { ringPunkte, zeichneUmfassung, umfassungPunkte, zaunDebug, mauerHoehe, mauerStuecke, istAussen } from './umfassung.js?v=31';
import { baecheUnten, QUERGASSEN } from './unten_wege.js?v=2';
import { zeichneOben, zeichneUnten, sonneWeich, OBEN_H, UNTEN_H, OBEN_UEBER } from './filler.js?v=10';

const ZOOMS = { dorf: { w: 680, cx: 470, cy: 362 }, grossdorf: { w: 820, cx: 480, cy: 316 }, stadt: { w: 960, cx: 480, cy: 270 }, umland: { w: 1440, cx: 480, cy: 330 } };
const LAYOUT_KEY = 'mossheart_test_layout_v2';
const DEFAULT_LAYOUT = [['langhaus', 1], ['wohnhaus', 3], ['schmiede', 4], ['scheune', 6], ['wachturm', 9], ['feld', 92]];
const MOOD_HOUR = { morgen: 8.5, mittag: 14, abend: 18.5, nacht: 23.5 };
// Vorstadt unterhalb des Dorfes: Bauplätze 24–47 und 64–68 in fünf Reihen, dazu 48–63 und 69–72 links und rechts im Umland (Marktflecken, Stadt, Großstadt)
const VH = UNTEN_H, VS_SIZES = ['M', 'S', 'M', 'S', 'M', 'L', 'M', 'S', 'M', 'L', 'S', 'M', 'S', 'M', 'L', 'M', 'S', 'M', 'L', 'S', 'M', 'S', 'M', 'L'];
const VS_GROESSE = (id) => (id <= 47 ? VS_SIZES[id - 24] : ['M', 'S', 'L', 'M', 'S'][id - 64]);
const VS_REIHEN = [{ y: 62, ids: [24, 29], ab: 1 }, { y: 134, ids: [30, 37], ab: 2 }, { y: 206, ids: [38, 42], ab: 3 }, { y: 272, ids: [43, 47], ab: 3 }, { y: 342, ids: [64, 68], ab: 3 }];
const VS_RAD = { L: 34, M: 28, S: 24 }, VS_GASSE = 480, VS_TIEFE = [0, 100, 172, VH];
// Seitenplätze links und rechts der Reihen (im verbreiterten Umland): je Reihe außen groß, innen mittel
const VS_SEITE = [48, 52, 56, 60, 69], VS_SEITE_X = { links: [-160, -48], rechts: [1120, 1008] }, VS_SEITE_GR = ['L', 'M'];
function vorstadtPlaetze() {
  const out = [];
  VS_REIHEN.forEach((r, ri) => {
    const sc = depthScale(H) * 0.92;
    ['links', 'rechts'].forEach((seite, si) => VS_SEITE_X[seite].forEach((x0, k) => {
      const id = VS_SEITE[ri] + si * 2 + k, size = VS_SEITE_GR[k];
      out.push({ id, x: x0 + ((id * 37) % 13) - 6, y: H + r.y + ((id * 17) % 7) - 3, s: sc, size, rad: VS_RAD[size] * sc, road: 'vorstadt', shadow: 0, ab: r.ab, seite: true });
    }));
  });
  for (const r of VS_REIHEN) {
    const ids = []; for (let i = r.ids[0]; i <= r.ids[1]; i++) ids.push(i);
    const nl = Math.ceil(ids.length / 2), nr = ids.length - nl;
    ids.forEach((id, k) => {
      const links = k < nl, j = links ? k : k - nl, n = links ? nl : nr;
      const x0 = links ? 70 : VS_GASSE + 70, x1 = links ? VS_GASSE - 70 : W - 70;
      const x = Math.round(n === 1 ? (x0 + x1) / 2 : x0 + (x1 - x0) * j / (n - 1) + ((id * 37) % 13) - 6);
      const size = VS_GROESSE(id), sc = depthScale(H) * 0.92;
      out.push({ id, x, y: H + r.y + ((id * 17) % 7) - 3, s: sc, size, rad: VS_RAD[size] * sc, road: 'vorstadt', shadow: 0, ab: r.ab });
    });
  }
  return out;
}
const VORSTADT = vorstadtPlaetze();
// Wolkenschatten: ausgefranster Fleck aus Rauschen, wenige Deckungsstufen, wird vierfach vergrößert (Pixel-Stil)
function wolkenFleck(k) {
  const w = 110, h = 34, cv = document.createElement('canvas'); cv.width = w; cv.height = h;
  const c = cv.getContext('2d'), img = c.createImageData(w, h), nz = CORE.makeNoise(71 + k * 13);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const ex = (x - w / 2) / (w / 2), ey = (y - h / 2) / (h / 2), e = 1 - ex * ex - ey * ey;
    let v = e * 0.95 + (nz.fbm(x * 0.06, y * 0.12, 4) - 0.5) * 1.5;
    v = Math.max(0, Math.min(1, v * 1.4));
    const a = Math.round(v * 3) / 3 * 0.11, i = (y * w + x) * 4;   // höchstens 11 % dunkler, drei Stufen
    img.data[i] = 20; img.data[i + 1] = 25; img.data[i + 2] = 40; img.data[i + 3] = Math.round(a * 255);
  }
  c.putImageData(img, 0, 0); return cv;
}

export function realMood(date = new Date()) {
  const h = date.getHours(), m = date.getMonth();
  const time = h >= 5 && h < 10 ? 'morgen' : h >= 10 && h < 17 ? 'mittag' : h >= 17 && h < 21 ? 'abend' : 'nacht';
  const season = m >= 2 && m <= 4 ? 'fruehling' : m >= 5 && m <= 7 ? 'sommer' : m >= 8 && m <= 10 ? 'herbst' : 'winter';
  return { time, season };
}

/* --- kleiner IndexedDB-Zwischenspeicher für die gezeichnete Welt --- */
function idb() { return new Promise((res) => { try { const r = indexedDB.open('mossheart', 1); r.onupgradeneeded = () => r.result.createObjectStore('worlds'); r.onsuccess = () => res(r.result); r.onerror = () => res(null); } catch { res(null); } }); }
async function cacheGet(key) { const db = await idb(); if (!db) return null; return new Promise((res) => { try { const t = db.transaction('worlds').objectStore('worlds').get(key); t.onsuccess = () => res(t.result || null); t.onerror = () => res(null); } catch { res(null); } }); }
async function cachePut(key, val) { const db = await idb(); if (!db) return; try { db.transaction('worlds', 'readwrite').objectStore('worlds').put(val, key); } catch { /* egal */ } }

// Nutzflächen am Dorfrand: reine Flächen ohne Haus, große Plätze und Weiden
const MAL_VERSION = 1, NUR_FLAECHE = new Set(['fischteich', 'obstgarten', 'zitrusgarten', 'gemuesegarten', 'kraeutergarten']), PLATZ_DRAUSSEN = new Set(['steinbruch', 'lehmgrube', 'erzgrube', 'festwiese', 'turnierplatz', 'schiessplatz']), WEIDE = { stall: 'kuh', pferdestall: 'pferd', schweinekoben: 'schwein', huehnerhof: 'huhn' };
export class Scene {
  constructor(root, hooks = {}) {
    this.root = root; this.hooks = hooks;
    this.mood = realMood(); this.auto = true;
    this.zoom = 'dorf'; this.mouse = [0, 0]; this.smooth = [0, 0];
    this.weather = { kind: 'klar', target: 'klar', mix: 0, next: performance.now() + 120000 + Math.random() * 120000, forced: false };
    this.showPlots = false; this.showRoads = false; this.selected = null;
    this.layout = this.loadLayout();
    this.sprites = []; this.hero = null; this.heroFrames = null; this.extras = []; this.baustelle = null;
    this.particles = []; this.birds = null; this.nextBirds = performance.now() + 15000;
    // Grafik: 'auto' misst die ersten Sekunden und schaltet bei Ruckeln auf „flüssig“; 'schoen' = alle Effekte; 'fluessig' = sparsam
    { let gm = 'auto', ga = ''; try { gm = localStorage.getItem('mossheart_grafik') || 'auto'; ga = localStorage.getItem('mossheart_grafik_auto') || ''; } catch { /* */ }
      this.gfx = gm; this.spar = gm === 'fluessig' || (gm === 'auto' && ga === 'spar'); this.perf = { n: 0, sum: 0, done: gm !== 'auto' || ga === 'spar' }; }
    this.pal = null; this.ready = false;
    { let l0 = 'hochtal'; try { l0 = localStorage.getItem('mossheart_land') || l0; } catch { /* */ } this.land = LAND_IDS.includes(l0) ? l0 : 'hochtal'; setLand(this.land); }
    this.village = new Village(); this.nature = new Nature(); this.showNames = false; this.residentsSet = false; this.selection = null; this.camTarget = null;
    this.build();
    this.worker = new Worker(new URL('./worker.js?v=22', import.meta.url), { type: 'module' });
    this.worker.onmessage = (e) => this.onWorld(e.data);
    this.loadMood(this.mood.time, this.echteZeit || this.mood.season);
    window.addEventListener('resize', () => this.applyCamera(true));
    root.addEventListener('pointermove', (e) => this.onMove(e));
    root.addEventListener('pointerleave', () => { this.mouse = [0, 0]; this.hooks.onHover?.(null); });
    root.addEventListener('click', (e) => this.onClick(e));
    // Rechtsklick bzw. langes Drücken: Optionen für Bewohner, Gebäude und das Brett
    root.addEventListener('contextmenu', (e) => { if (e.target.closest('.ui')) return; e.preventDefault(); this.kontext(e.clientX, e.clientY); });
    { let lt = null, lp = null; const stop = () => { clearTimeout(lt); lt = null; };
      root.addEventListener('pointerdown', (e) => { if (e.pointerType !== 'touch' || e.target.closest('.ui')) return; lp = [e.clientX, e.clientY]; stop(); lt = setTimeout(() => { lt = null; this.dragMoved = true; this.kontext(lp[0], lp[1]); }, 550); });
      root.addEventListener('pointermove', (e) => { if (lt && lp && Math.hypot(e.clientX - lp[0], e.clientY - lp[1]) > 10) stop(); });
      root.addEventListener('pointerup', stop); root.addEventListener('pointercancel', stop); }
    this.initGestures();
    window.addEventListener('deviceorientation', (e) => { if (e.gamma != null) this.mouse = [Math.max(-1, Math.min(1, e.gamma / 25)), Math.max(-1, Math.min(1, (e.beta - 40) / 25))]; });
    requestAnimationFrame((t) => this.loop(t));
    setInterval(() => { if (this.auto) { const m = realMood(); if (m.time !== this.mood.time || m.season !== (this.echteZeit || this.mood.season)) this.setMood(m.time, m.season, true); } }, 60000);
  }
  loadLayout() { try { const v = JSON.parse(localStorage.getItem(LAYOUT_KEY)); if (Array.isArray(v) && v.length) return v; } catch { /* */ } return DEFAULT_LAYOUT.map((x) => x.slice()); }
  saveLayout() { try { localStorage.setItem(LAYOUT_KEY, JSON.stringify(this.layout)); } catch { /* */ } }
  // Anordnung aus der Datenbank übernehmen (ohne erneut zu speichern)
  // Ausbaustufen je Bauplatz ({ '3': 4 }): größere Stufen sieht man den Häusern an
  setStufen(d) { const neu = d || {}; if (JSON.stringify(neu) === JSON.stringify(this.stufen || {})) return; this.stufen = neu; this.rebuildSprites(); }
  setLayout(layout) { if (!Array.isArray(layout) || !layout.length || JSON.stringify(layout) === JSON.stringify(this.layout)) return; this.layout = layout.map((x) => x.slice()); this.saveLayout(); this.rebuildSprites(); }
  setBaustelle(b) { const k = JSON.stringify(b); if (k === this._bauKey) return; this._bauKey = k; this.baustelle = b; this.rebuildSprites(); }
  setExtras(list) { const k = JSON.stringify(list || []); if (k === this._extrasKey) return; this._extrasKey = k; this.extras = list || []; this.rebuildSprites(); }
  // Das eigene Dorf wird belagert: Vorkriegsstimmung (dunkler Himmel, Fackeln, Schützen auf den Mauern, Leute rüsten sich)
  setKrieg(on) {
    on = !!on; if (on === !!this.krieg) return;
    this.krieg = on; this.village.krieg = on; this.village.mauer = this.mauer; this.village._kp = null;
    this.root.classList.toggle('krieg', on); this._wf = null; this.embers = [];
    for (const p of this.village.people) p.goalKey = null;   // sofort neu entscheiden
  }
  resetLayout() { this.layout = DEFAULT_LAYOUT.map((x) => x.slice()); this.saveLayout(); this.rebuildSprites(); }

  build() {
    const mk = (cls, parent, w, h) => { const c = document.createElement('canvas'); c.className = cls; if (w) { c.width = w; c.height = h; } parent.appendChild(c); return c; };
    this.root.innerHTML = '';
    this.world = document.createElement('div'); this.world.className = 'world'; this.root.appendChild(this.world);
    // Landschaft über und unter der Welt (Himmel bzw. Boden), damit hohe Bildschirme und der Platz hinter dem Menü gefüllt sind
    const oben = mk('lyr oben', this.world, WW, OBEN_H + OBEN_UEBER); oben.style.top = `${-OBEN_H}px`; oben.style.height = `${OBEN_H + OBEN_UEBER}px`;
    this.cv = {
      oben, back: mk('lyr back', this.world, WW, H), mid: mk('lyr mid', this.world, WW, H), roads: mk('lyr roads', this.world, WW, H),
      village: mk('lyr village', this.world, WW, H + VH), anim: mk('lyr anim', this.world, WW, H + VH), front: mk('lyr front', this.world, WW, H), vorn: mk('lyr mid', this.world, WW, H),
      glow: mk('lyr glow', this.world, WW * 2, (H + OBEN_H) * 2), marks: mk('lyr marks', this.world, WW * 2, (H + VH) * 2), lbl: mk('lyr marks', this.world, WW * 2, (H + VH) * 2),
    };
    // Licht (Sonnenschein) reicht auch über den oberen Rand in den Himmel, sonst bricht es dort hart ab
    this.cv.glow.style.top = `${-OBEN_H}px`; this.cv.glow.style.height = `${H + OBEN_H}px`;
    this.cv.unten = mk('lyr unten', this.world, WW, UNTEN_H); this.cv.unten.style.top = `${H}px`; this.cv.unten.style.height = `${UNTEN_H}px`;
    // alle Weltebenen reichen links und rechts um RAND über das alte 960er-Bild hinaus (Koordinaten bleiben gleich)
    for (const cv of Object.values(this.cv)) { cv.style.left = `${-RAND}px`; cv.style.width = `${WW}px`; }
    this.world.insertBefore(this.cv.unten, this.cv.mid); // Boden der Vorstadt liegt unter den Gebäuden
    this.world.insertBefore(this.cv.vorn, this.cv.anim); // Vordergrund-Bäume über der Mauer, unter Held und Figuren
    for (const k of ['village', 'anim', 'marks', 'lbl']) this.cv[k].style.height = `${H + VH}px`;
    this.cv.roads.style.opacity = 0;
    this.heroWrap = document.createElement('div'); this.heroWrap.className = 'herowrap'; this.root.appendChild(this.heroWrap);
    this.cv.hero = mk('hero held', this.heroWrap, HERO_TW, HERO_TH); this.cv.heroFx = mk('hero', this.heroWrap, HERO_TW, HERO_TH);
    this.cv.weather = mk('screen weather', this.root, 480, 270);
    this.fogEl = document.createElement('div'); this.fogEl.className = 'screen fog'; this.root.appendChild(this.fogEl);
    this.dimEl = document.createElement('div'); this.dimEl.className = 'screen dimm'; this.root.appendChild(this.dimEl);
    this.kriegEl = document.createElement('div'); this.kriegEl.className = 'screen kriegsdunst'; this.root.appendChild(this.kriegEl);
    this.cv.shade = mk('screen shade', this.root, 320, 180); this.cv.grain = mk('screen grain', this.root, 320, 180);
    this.root.classList.toggle('gfx-spar', !!this.spar);
    this.loader = document.createElement('div'); this.loader.className = 'loader'; this.loader.textContent = 'Die Welt wird gezeichnet …'; this.root.appendChild(this.loader);
    this.applyCamera(true);
  }

  /* ---------- Welt laden ---------- */
  setMood(time, season, auto = false) { this.auto = auto; this.loadMood(time, season); }
  // Gegend des Dorfes (jedes Dorf hat eine eigene Landschaft)
  setLand(id, persist = true) {
    if (!LAND_IDS.includes(id) || id === this.land) return;
    this.land = id; setLand(id); if (persist) try { localStorage.setItem('mossheart_land', id); } catch { /* */ }
    this.selection = null; this.camTarget = null; this.nature = new Nature();
    this.loadMood(this.mood.time, this.echteZeit || this.mood.season);
  }
  async loadMood(time, season) {
    // Auf den Sonneninseln ist immer Sommer; die wirkliche Jahreszeit bleibt für andere Dörfer gemerkt
    this.echteZeit = season; if (this.land === 'insel') season = 'sommer';
    this.mood = { time, season };
    this.hooks.onMood?.(this.mood, this.auto);
    const land = this.land, key = `${WORLD_VERSION}|${land}|${time}|${season}`;
    this.loader.style.display = 'grid';
    const cached = await cacheGet(key);
    if (cached && this.mood.time === time && this.mood.season === season && this.land === land) { this.applyWorld(cached, time, season); return; }
    this.reqId = (this.reqId || 0) + 1;
    this.worker.postMessage({ time, season, land, id: this.reqId, key });
    this.pendingKey = key;
  }
  onWorld(d) {
    if (!d.ok) { this.loader.textContent = 'Fehler beim Zeichnen: ' + d.error; console.error(d.error); return; }
    if (d.id !== this.reqId) return;
    const val = { pal: d.pal, back: d.back, mid: d.mid, roads: d.roads, front: d.front, vorn: d.vorn };
    cachePut(this.pendingKey, val);
    this.applyWorld(val, this.mood.time, this.mood.season);
  }
  applyWorld(v, time, season) {
    setMood(time, season);
    this.pal = v.pal;
    const put = (cv, data) => cv.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(data), WW, H), 0, 0);
    { const d = v.back; this.root.style.background = `rgb(${d[0]},${d[1]},${d[2]})`; }
    let back = v.back; try { back = sonneWeich(new Uint8ClampedArray(v.back), WW, H, time, RAND); } catch (e) { console.warn('Sonnenhof', e); }
    put(this.cv.back, back); put(this.cv.mid, v.mid); put(this.cv.roads, v.roads); put(this.cv.front, v.front); put(this.cv.vorn, v.vorn);
    try { zeichneOben(this.cv.oben, new Uint8ClampedArray(back), WW, { time, weather: this.weather?.kind, land: this.land, ox: RAND }); } catch (e) { console.warn('Himmel oben', e); }
    try {
      zeichneUnten(this.cv.unten, [new Uint8ClampedArray(v.front), new Uint8ClampedArray(v.mid), new Uint8ClampedArray(v.back)], WW, H, { season, land: this.land, roads: ROADS, ox: RAND, frei: VORSTADT, streams: STREAMS, grund: (x, y) => groundCol(LAND, x, y) });
    } catch (e) { console.warn('Rand-Landschaft', e); }
    this.rebuildSprites();
    this.makeHeroFrames();
    if (!this.residentsSet) this.setResidents(null); else this.village.refreshSheets();
    this.drawHero(0, true);
    this.makeGrass();
    this.drawShade();
    if (!this.malWartet || this.mal) this.loader.style.display = 'none';
    this.ready = true;
    this.hooks.onReady?.();
  }
  setSiedlung(st) { st = Math.max(0, Math.min(3, Number(st) || 0)); if (st === this.siedlung) return; this.siedlung = st; this.rebuildSprites(); this.applyCamera(); }
  vorstadtStufe() { let st = this.siedlung || 0; for (const [, pid] of this.layout) { const v = VORSTADT.find((p) => p.id === pid) || LAND.SEITE?.find((p) => p.id === pid); if (v) st = Math.max(st, v.ab); } return st; }
  ensureVorstadt() { const st = this.vorstadtStufe(); for (const v of [...VORSTADT, ...(LAND.SEITE || [])]) { const i = PLOTS.findIndex((p) => p.id === v.id); if (v.ab <= st && i < 0) PLOTS.push(v); else if (v.ab > st && i >= 0) PLOTS.splice(i, 1); } return st; }
  // Gassen und Hofflächen der Vorstadt (unter den Gebäuden)
  // Noch gesperrte Bauplätze (Vorstadt und Umland) sind zugewachsen: Bäume, Büsche, Felsen. Mit der nächsten Siedlungsstufe wird gerodet.
  zeichneHindernisse(c, st) {
    const se = this.mood.season, w = se === 'winter';
    const nadel = w ? ['#2a4434', '#3a5a46', '#e8eef4'] : ['#1f3a26', '#2e5232', '#4b7243'];
    const laub = w ? ['#4a3e34', '#5e4e40', '#e8eef4'] : se === 'herbst' ? ['#8a3a26', '#cf6a35', '#f2a75a'] : se === 'fruehling' ? ['#3a6a34', '#5a8a44', '#e8b8c4'] : ['#2f5a34', '#4f7f3c', '#7fa652'];
    const stein = w ? ['#7a808a', '#a8b0ba', '#eef2f6'] : ['#5e6268', '#7e8288', '#a4a8ac'];
    const px = (x, y, wd, col) => { c.fillStyle = col; c.fillRect(Math.round(x), Math.round(y), Math.max(1, Math.round(wd)), 1); };
    const palme = (x, y, h) => {
      const nx = (k) => x + Math.sin(x) * h * 0.14 * (k / h) ** 2, o = Math.round(h * 0.8);
      for (let k = 0; k < o; k++) { c.fillStyle = k % 4 === 0 ? '#6a4c34' : '#8a6848'; c.fillRect(Math.round(nx(k) - 1), Math.round(y - k), 2, 1); }
      for (let f = 0; f < 9; f++) { const a = -Math.PI * (0.02 + 0.96 * f / 8), l = h * 0.36; for (let t = 0; t <= l; t++) { const u = t / l, b = Math.max(1, Math.round(Math.sin(Math.PI * Math.min(1, u * 1.05)) * h * 0.06)), fx = Math.round(nx(o) + Math.cos(a) * t * 1.15), fy = Math.round(y - o + Math.sin(a) * t * 0.75 + u * u * l * 0.62); c.fillStyle = '#4f8040'; c.fillRect(fx, fy, 1, b); c.fillStyle = '#9ab85a'; c.fillRect(fx, fy, 1, 1); } }
    };
    const tanne = this.land === 'insel' ? (x, y, h) => palme(x, y, h * 1.15) : (x, y, h) => { c.fillStyle = '#3a2a1e'; c.fillRect(Math.round(x) - 1, Math.round(y) - 3, 2, 4); for (let k = 0; k < h; k++) { const t = k / h, band = (k % Math.max(4, Math.round(h / 4))) / Math.max(4, Math.round(h / 4)), hw = h * 0.3 * (1 - t) * (0.65 + band * 0.35); px(x - hw, y - 3 - k, hw * 2 + 1, nadel[0]); px(x - hw, y - 3 - k, hw * 0.9, nadel[1]); if (w && band < 0.2) px(x - hw + 1, y - 3 - k, hw * 1.6, nadel[2]); } };
    const busch = (x, y, r) => { for (const [ox, oy, rr] of [[-r * 0.5, 0, r * 0.7], [r * 0.5, 0, r * 0.65], [0, -r * 0.45, r * 0.75]]) for (let dy = -rr; dy <= rr * 0.6; dy++) { const hw = Math.sqrt(Math.max(0, rr * rr - dy * dy)); px(x + ox - hw, y + oy + dy - rr * 0.6, hw * 2, dy < -rr * 0.3 ? laub[1] : laub[0]); if (dy < -rr * 0.5 && ((x + dy) | 0) % 3 === 0) px(x + ox - hw * 0.3, y + oy + dy - rr * 0.6, 1, laub[2]); } };
    const fels = (x, y, r) => { for (let dy = -r * 0.6; dy <= 0; dy++) { const hw = r * Math.sqrt(Math.max(0, 1 - (dy / (r * 0.6)) ** 2)); px(x - hw, y + dy, hw * 2, dy < -r * 0.35 ? stein[1] : stein[0]); } px(x - r * 0.3, y - r * 0.55, r * 0.4, stein[2]); };
    const gesperrt = [...VORSTADT, ...(LAND.SEITE || [])].filter((p) => p.ab > st).sort((a, b) => a.y - b.y);
    for (const p of gesperrt) {
      let sd = p.id * 9973 + 17; const rnd = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
      const sc = p.s || 1, items = [], waldig = rnd() < 0.6;
      for (let i = 0, n = 4 + Math.floor(rnd() * 3); i < n; i++) items.push([p.x + (rnd() - 0.5) * p.rad * 1.9, p.y - 2 + (rnd() - 0.5) * p.rad * 0.55, rnd()]);
      items.sort((a, b) => a[1] - b[1]);
      for (const [x, y, k] of items) { if (k < (waldig ? 0.6 : 0.25)) tanne(x, y, (18 + k * 34) * sc); else if (k < 0.82) busch(x, y, (5 + k * 6) * sc); else fels(x, y, (6 + k * 6) * sc); }
    }
  }
  zeichneVorstadt(c, st) {
    this.zeichneHindernisse(c, st);
    if (!st) return;
    const w = this.mood.season === 'winter', herbst = this.mood.season === 'herbst';
    const erde = w ? '#bcc6d2' : herbst ? '#8c704e' : '#94785a', rand = w ? '#98a4b2' : herbst ? '#6a5236' : '#705a40', hell = w ? '#e4eaf0' : '#b0946c';
    // Quergassen vor jeder Reihe (die Hauptgasse gehört zum Boden, siehe filler.js)
    for (const r of VS_REIHEN) { if (r.ab > st) continue; const xs = VORSTADT.filter((p) => p.ab === r.ab && p.y > H + r.y - 8 && p.y < H + r.y + 8).map((p) => p.x); const y = H + r.y + 14, xa = Math.min(...xs) - 20, xb = Math.max(...xs) + 20; for (let x = xa; x < xb; x += 4) { const yy = y + Math.sin(x / 85 + r.y) * 2.5, b = 8 + Math.sin(x / 37) * 1.5, rd = Math.min(1, (x - xa) / 30, (xb - x) / 30); c.globalAlpha = 0.85 * rd; c.fillStyle = erde; c.fillRect(x, Math.round(yy - b / 2), 4, Math.round(b)); c.globalAlpha = 0.3 * rd; c.fillStyle = rand; c.fillRect(x, Math.round(yy + b / 2), 4, 1); if ((x / 4) % 5 === 1) { c.globalAlpha = 0.6 * rd; c.fillStyle = hell; c.fillRect(x + 1, Math.round(yy - 1), 2, 1); } } c.globalAlpha = 1; }
    // festgetretene Hofflächen auf freien Plätzen
    for (const p of VORSTADT) { if (istAussen(p.id) || p.ab > st || this.layout.some((l) => l[1] === p.id)) continue; c.fillStyle = w ? 'rgba(200,210,222,.55)' : 'rgba(120,98,70,.38)'; c.beginPath(); c.ellipse(p.x, p.y - 2, p.rad * 0.95, p.rad * 0.34, 0, 0, 7); c.fill(); for (let k = 0; k < 4; k++) { c.fillStyle = '#6a4a2c'; c.fillRect(Math.round(p.x - p.rad * 0.9 + k * p.rad * 0.6), Math.round(p.y - 7), 2, 6); } }
    // Stege, wo eine Quergasse den Bach quert
    for (const bach of baecheUnten(STREAMS, H, VH, VORSTADT)) for (const r of VS_REIHEN) { if (r.ab > st) continue; const y = H + r.y + 14, q = bach.pts.find((v) => v[1] >= y); if (!q) continue; const b2 = bach.w / 2 + 5; c.fillStyle = '#4a3420'; c.fillRect(Math.round(q[0] - b2), y - 6, Math.round(b2 * 2), 12); for (let x = -b2; x < b2; x += 4) { c.fillStyle = w ? '#d8dee6' : '#8a6a44'; c.fillRect(Math.round(q[0] + x), y - 5, 3, 10); } }
    // Tageslicht: Felder, Gassen und Bewuchs nachts abdunkeln, abends und morgens leicht einfärben (nur auf bereits Gezeichnetem)
    const ton = { nacht: 'rgba(22,30,78,.56)', abend: 'rgba(150,70,40,.2)', morgen: 'rgba(120,110,140,.14)' }[this.mood.time];
    if (ton) { c.save(); c.globalCompositeOperation = 'source-atop'; c.fillStyle = ton; c.fillRect(WX0, 0, WW, H + VH); c.restore(); }
  }
  // Je Stufe des Feldes ein Acker am Dorfrand; wird gerade einer angelegt, wächst er von einer Seite her
  legeAecker(vst, bau) {
    const B = this.baustelle, hat = this.layout.some((l) => l[0] === 'feld'), stufe = hat ? Math.min(8, this.stufen?.[FLUR] || 1) : 0, neu = B && B.gebaeude === 'feld' ? 1 : 0;
    if (!stufe && !neu) return;
    const haeuser = bau ? [...this.sprites, bau] : this.sprites, gesperrt = [...VORSTADT, ...(LAND.SEITE || [])].filter((p) => p.ab > vst);
    const key = [LAND.id, vst, this.mauer, stufe + neu, haeuser.map((s) => s.plotId + s.type + s.x + ',' + s.y + ',' + s.h).join()].join('|');
    if (this.ackerKey !== key) { this.village.nav.build(haeuser); this.ackerPl = ackerPlaetze(this.village.nav, haeuser, stufe + neu, gesperrt); this.ackerKey = key; }
    const zaun = this.extras.some((e) => e.gebaeude === 'feld' && e.zusatz === 'zaun' && e.status !== 'bau');
    this.sprites = [...this.ackerPl.map((f, i) => ackerBild(f, i, { zaun, anteil: i < stufe ? 1 : 0.15 + 0.8 * Math.max(0, Math.min(1, B.fortschritt || 0)) })), ...this.sprites];
  }
  /* ---------- Gemaltes Dorfbild (game/malerisch.js) ---------- */
  setStil(an) { an = !!an; if (an === !!this.stil) return; this.stil = an; this.mal = null; if (this.ready) { this.rebuildSprites(); this.makeGrass(); } }
  // Häuser stehen leicht versetzt und sind nicht alle gleich groß; die Plätze selbst bleiben dieselben
  setzePlaetze() {
    const z = (n) => { const h = Math.sin(n * 127.1) * 43758.5453; return h - Math.floor(h); };
    for (const p of new Set([...PLOTS, ...VORSTADT, ...(LAND.SEITE || [])])) { p.o ??= { x: p.x, y: p.y, s: p.s }; Object.assign(p, p.o); if (!this.stil) continue; const aus = p.y > H || p.ab != null, x = p.x + Math.round((z(p.id) - 0.5) * (aus ? 30 : 11)), y = p.y + Math.round((z(p.id + 50) - 0.5) * (aus ? 20 : 7)); p.s = p.o.s * (0.94 + z(p.id + 90) * 0.13); if (aus || (!LAND.inFace(x, y, 5) && !LAND.onStream(x, y, 7))) { p.x = x; p.y = y; } }
  }
  // Was draußen liegt: [Bauplatz, Gebäudeart, Flächenart, Wünsche an Form und Lage]
  flaechenListe(dabei) {
    const out = [], stufe = (id) => Math.max(1, this.stufen?.[id] || 1), nah = (x, y) => Math.max(0, y - horizonY(x) - 70) * 0.25; // möglichst am Waldrand
    const mittel = [[120, 44], [100, 38], [84, 32]], klein = [[92, 34], [76, 30], [62, 26]], gross = [[168, 56], [140, 50], [112, 42]];
    for (const [t, id] of this.layout) { if (id >= 90) continue; const s = stufe(id), add = (art, m, mehr = {}) => out.push({ id, typ: t, art, stufe: s, formen: m, voll: 0.74, ...mehr });
      if (PLATZ_DRAUSSEN.has(t)) { const rad = PLOTS.find((p) => p.id === id)?.rad || 28; add('platz', [[rad * 2.9, rad * 1.5], [rad * 2.5, rad * 1.3]], { voll: 0.86, vor: -3 }); }
      else if (t === 'fischteich') add('teich', s > 2 ? [[138, 42], [116, 38], [96, 32]] : klein, { voll: 0.9, vor: -2 });
      else if (t === 'obstgarten' || t === 'zitrusgarten') for (let k = 0; k < 1 + (s > 2); k++) add(t === 'obstgarten' ? 'obst' : 'zitrus', mittel, { vor: k });
      else if (t === 'gemuesegarten' || t === 'kraeutergarten') add(t === 'gemuesegarten' ? 'beet' : 'kraut', klein, { vor: 0 });
      else if (WEIDE[t]) add('weide', t === 'huehnerhof' ? klein : gross, { tier: WEIDE[t], zahl: t === 'huehnerhof' ? 4 + s : t === 'schweinekoben' ? 3 + s : 2 + s, vor: 1 });
      else if (t === 'imkerei') add('bienen', klein, { vor: 2 });
      else if (t === 'holzfaeller') add('schlag', klein, { wert: nah, vor: 3 });
      else if (t === 'foersterei') add('schonung', klein, { wert: nah, vor: 3 });
    }
    return out.filter((q) => dabei(q.id)).sort((a, b) => a.vor - b.vor);
  }
  legeFlaechen(vst, bau) {
    const B = this.baustelle, hat = this.layout.some((l) => l[0] === 'feld'), fs = hat ? Math.min(8, this.stufen?.[FLUR] || 1) : 0, neu = B && B.gebaeude === 'feld' ? 1 : 0, nF = fs + neu, liste = this.flaechenListe((id) => PLOTS.some((p) => p.id === id));
    const haeuser = bau ? [...this.sprites, bau] : this.sprites, gesperrt = [...VORSTADT, ...(LAND.SEITE || [])].filter((p) => p.ab > vst), nav = this.village.nav; nav.geh = null;
    const key = [LAND.id, vst, this.mauer, nF, JSON.stringify(liste), haeuser.map((s) => s.plotId + s.type + s.x + ',' + s.y + ',' + s.h).join()].join('|');
    if (this.flKey !== key) {
      nav.build(haeuser); const wuensche = []; liste.forEach((q, k) => { wuensche[nF + k] = { ...q, min: -46 }; }); const alle = ackerPlaetze(nav, haeuser, nF + liste.length, gesperrt, wuensche), fehlt = nF + liste.length - alle.length; // ohne Platz für ein Feld rücken die übrigen auf
      for (const f of alle) if (f) f.natur = true; this.ackerPl = alle.slice(0, nF - fehlt); this.flPl = alle.slice(nF - fehlt).map((f, k) => ({ q: liste[k], f })); this.flKey = key;
    }
    this.flaechen = [];
    for (const { q, f } of this.flPl) {
      const p = PLOTS.find((z) => z.id === q.id); if (!f) { if (q.art === 'platz' || NUR_FLAECHE.has(q.typ)) this.sprites.push(buildingSprite(q.typ, p, this.pal, q.stufe)); continue; }
      if (q.art === 'platz' || NUR_FLAECHE.has(q.typ)) { if (!this.flaechen.some((z) => z.plotId === q.id)) { p.x = Math.round(f.x); p.y = Math.round(f.y + f.h * 0.34); p.s = depthScale(Math.min(H, p.y)) * (p.y > H ? 0.92 : 1); } }
      if (q.art === 'platz') { this.sprites.push(buildingSprite(q.typ, p, this.pal, q.stufe)); continue; }
      const m = flaechenMaske(f, q.art === 'teich'); if (!m) continue;
      this.flaechen.push(Object.assign(m, { type: q.typ, plotId: q.id, art: q.art, stufe: q.stufe, tier: q.tier, zahl: q.zahl, f, flaeche: true, info: { chimneys: [], windows: [], forge: null } }));
    }
    const zaun = this.extras.some((e) => e.gebaeude === 'feld' && e.zusatz === 'zaun' && e.status !== 'bau');
    const aecker = this.ackerPl.map((f, i) => ackerBild(f, i, { zaun, anteil: i < fs ? 1 : 0.15 + 0.8 * Math.max(0, Math.min(1, B?.fortschritt || 0)) }));
    this.beete = this.flaechen.filter((m) => m.art === 'beet' || m.art === 'kraut').map((m) => ackerBild(m.f, m.art === 'kraut' ? 4 : 1, { zaun: true }));
    this.sprites = [...aecker, ...this.sprites];
    this.vieh ??= new Weidevieh(); this.vieh.setze(this.flaechen.filter((m) => m.art === 'weide'), key);
  }
  // Alles, worin oder worauf gearbeitet wird: Häuser, Baustelle und reine Nutzflächen
  dorfSprites() { return [...this.sprites, ...(this.bauSprite ? [this.bauSprite] : []), ...(this.flaechen || []).filter((m) => NUR_FLAECHE.has(m.type))]; }
  // Auftrag für den Maler im Hintergrund; bis er fertig ist, bleibt das bisherige Bild stehen
  bestelleBild(vst, bau) {
    const jz = this.mood.season, hs = [...this.sprites.filter((s) => s.type !== 'feld'), ...(bau && !this.sprites.includes(bau) ? [bau] : [])], ring = this.mauer ? (this.mauer === 'steinmauer' ? ['innen', 'aussen'] : ['aussen']).flatMap((w) => ringPunkte(w)).map((q) => [q[0], q[1], !!q.tor || q.torEnde != null]) : [];
    const wild = this.wild ?? [0.9, 0.65, 0.45, 0.3][vst], fl = (m) => ({ art: m.art, stufe: m.stufe, x: m.x, y: m.y, w: m.w, h: m.h, maske: m.maske }), ac = this.sprites.filter((s) => s.acker);
    const key = [MAL_VERSION, this.land, jz, vst, wild, hs.map((s) => [s.type, s.plotId, s.x, s.y, s.w, s.h]), this.flaechen.map((m) => [m.art, m.stufe, m.x, m.y, m.w, m.h]), ac.map((s) => [s.x, s.y, s.w, s.h]), this.mauer].join('|');
    if (this.mal?.key === key || this.malWartet === key) return;
    this.malWartet = key; if (!this.mal) { this.loader.textContent = 'Dein Dorf wird gemalt …'; this.loader.style.display = 'grid'; setTimeout(() => { if (this.malWartet) this.loader.style.display = 'none'; }, 25000); }
    const E = { land: this.land, jz, st: vst, wild, ring, frei: PLOTS.filter((p) => p.id < 90 && !this.layout.some((l) => l[1] === p.id)).map((p) => ({ x: p.x, y: p.y, rad: p.rad })), plaetzeUnten: VORSTADT.map((p) => ({ x: p.o?.x ?? p.x, y: p.o?.y ?? p.y })),
      haeuser: hs.map((s) => { const a = new Uint8Array(s.w * s.h); for (let i = 0; i < a.length; i++) a[i] = s.data[i * 4 + 3] > 100 ? 1 : 0; return { type: s.type, x: s.x, y: s.y, w: s.w, h: s.h, a, px: PLOTS.find((p) => p.id === s.plotId)?.x }; }),
      aecker: ac.map((s) => { const m = new Uint8Array(s.w * s.h); for (let y = 0; y < s.h; y++) for (let x = 0; x < s.w; x++) m[y * s.w + x] = s.drin(s.x + x, s.y + y) ? 1 : 0; return { x: s.x, y: s.y, w: s.w, h: s.h, maske: m }; }), nutz: this.flaechen.map(fl) };
    const fertig = (r, merken) => { if (this.malWartet !== key) return; this.malWartet = null; this.mal = { key, r, land: E.land }; if (merken) cachePut('mal', { key, r }); this.loader.style.display = 'none'; this.loader.textContent = 'Die Welt wird gezeichnet …'; this.rebuildSprites(); this.makeGrass(); };
    const selbst = () => { try { fertig(rechneDorf(E), true); } catch (e) { console.warn('Dorfbild', e); this.stil = false; this.malWartet = null; this.loader.style.display = 'none'; this.rebuildSprites(); this.makeGrass(); } };
    cacheGet('mal').then((c) => {
      if (this.malWartet !== key) return; if (c?.key === key) return fertig(c.r, false);
      if (!this.maler) { try { this.maler = new Worker(new URL('./malworker.js?v=2', import.meta.url), { type: 'module' }); this.maler.onmessage = (e) => { const a = this.malAuftrag; if (!a || e.data.id !== a.id) return; if (e.data.ok) a.fertig(e.data.r, true); else { console.warn('Dorfbild', e.data.error); a.selbst(); } }; this.maler.onerror = () => { this.maler = null; this.malAuftrag?.selbst(); }; } catch { this.maler = null; } }
      if (!this.maler) return selbst(); this.malAuftrag = { id: (this.malAuftrag?.id || 0) + 1, fertig, selbst }; this.maler.postMessage({ id: this.malAuftrag.id, E });
    });
  }
  // Gemaltes in die Farben der Tageszeit tauchen (gemalt wird bei Mittagslicht)
  malTon() { const t = () => CORE.add(CORE.AMB, CORE.sc(CORE.LIGHT, 0.75)); setMood('mittag', this.mood.season); const a = t(); setMood(this.mood.time, this.mood.season); const b = t(); return b.map((v, i) => +(v / a[i]).toFixed(3)); }
  // Dorfbrunnen und Laternen gehörten bisher zum Hintergrundbild
  brunnenUndLaternen(m) {
    if (m.extra) return m.extra; const ton = m.ton.split(',').map(Number), mk = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'); return [c, (hex, x, y, b, hh) => { const n = parseInt(hex.slice(1), 16); g.fillStyle = `rgb(${[n >> 16, (n >> 8) & 255, n & 255].map((v, i) => Math.min(255, v * ton[i]) | 0)})`; g.fillRect(x, y, b, hh); }]; }, winter = this.mood.season === 'winter', out = [];
    { const [c, P] = mk(30, 34); for (let y = 0; y < 9; y++) for (let x = 0; x < 22; x++) { const u = (x - 10.5) / 11, o = Math.sqrt(Math.max(0, 1 - u * u)) * 4; if (Math.abs(u) > 1) continue; if (y < 4 - o || y > 4 + o + 5 * (Math.abs(u) < 1)) continue; P((x + (y >> 1) * 3) % 5 === 0 || y % 3 === 2 ? '#5a5c60' : u < -0.2 ? '#b0aca0' : '#8e8c86', 4 + x, 22 + y, 1, 1); } for (let x = 0; x < 16; x++) P('#1c2c34', 7 + x, 24 + (x < 2 || x > 13 ? 1 : 0), 1, x < 2 || x > 13 ? 1 : 3); P('#5a4029', 5, 8, 2, 17); P('#43301f', 23, 8, 2, 17); P('#7a5938', 6, 13, 18, 2); P('#c8b088', 14, 15, 1, 7); P('#7a5938', 12, 20, 5, 4); for (let k = 0; k < 8; k++) for (let x = 3 - 0; x < 27; x++) { const a = Math.abs(x - 14.5); if (a > 2 + k * 1.5) continue; P(winter ? '#eef3f9' : (x + k * 2) % 4 === 0 ? '#6a4a2c' : k % 2 ? '#a87c4a' : '#8f683c', x, 1 + k, 1, 1); } out.push({ canvas: c, x: PLAZA.x - 15, y: PLAZA.y - 26, w: 30, h: 34, fuss: PLAZA.y + 4 }); }
    for (const [lx, ly] of LANTERNS) { const [c, P] = mk(7, 15); P('#4a3424', 1, 3, 1, 12); P('#3a2a1e', 1, 3, 4, 1); P('#2c2622', 3, 4, 3, 1); P('#e8c87a', 3, 5, 3, 3); P('#2c2622', 3, 8, 3, 1); out.push({ canvas: c, x: lx - 1, y: ly - 14, w: 7, h: 15, fuss: ly }); }
    return (m.extra = out);
  }
  malEbenen() {
    const m = this.mal, ton = this.malTon(), tk = ton.join(); if (m.ton === tk) return m; m.ton = tk; m.an = {}; m.extra = null;
    const leinwand = (d, w, h) => { const o = new Uint8ClampedArray(d); if (ton.some((v) => v !== 1)) for (let i = 0; i < o.length; i += 4) if (o[i + 3]) { o[i] = d[i] * ton[0]; o[i + 1] = d[i + 1] * ton[1]; o[i + 2] = d[i + 2] * ton[2]; } const c = document.createElement('canvas'); c.width = w; c.height = h; c.getContext('2d').putImageData(new ImageData(o, w, h), 0, 0); return c; };
    m.boden = leinwand(m.r.boden, WW, H + VH); for (const [k, b] of Object.entries(m.r.bilder)) m.an[k] = leinwand(b.data, b.w, b.h);
    m.stehend = m.r.stehend.map((s) => { const b = m.r.bilder[s.key]; return { canvas: m.an[s.key], x: s.x - Math.round(b.cx), y: s.y - Math.round(b.fuss), w: b.w, h: b.h, fuss: s.y, baum: s.baum, fx: s.x }; }); return m;
  }
  rebuildSprites() {
    if (!this.pal) return;
    if (this.mal && this.mal.land !== this.land) this.mal = null;
    const vst = this.ensureVorstadt(); this.setzePlaetze();
    setMood(this.mood.time, this.mood.season);
    this.mauer = this.layout.some((l) => l[0] === 'steinmauer') ? 'steinmauer' : this.layout.some((l) => l[0] === 'palisade') ? 'palisade' : null;
    if (this.village) { this.village.mauer = this.mauer; this.village._kp = null; }
    this.sprites = this.layout.filter(([t]) => !this.stil || (!PLATZ_DRAUSSEN.has(t) && !NUR_FLAECHE.has(t))).filter(([, plotId]) => plotId < 90 && PLOTS.some((p) => p.id === plotId)).map(([type, plotId]) => { const plot = PLOTS.find((p) => p.id === plotId); return buildingSprite(type, plot, this.pal, this.stufen?.[plotId] || 1); }).sort((a, b) => (a.type === 'feld' ? -1 : 0) - (b.type === 'feld' ? -1 : 0) || tiefeVon(a) - tiefeVon(b));
    const c = this.cv.village.getContext('2d'); c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, WW, H + VH); c.setTransform(1, 0, 0, 1, RAND, 0);
    if (!this.stil) this.flaechen = this.beete = null;
    if (!this.stil || !this.mal) this.zeichneVorstadt(c, vst);
    // Baustelle eines neuen Gebäudes: wächst mit dem Fortschritt von unten nach oben (kein echtes Gebäude, nur Bild)
    const B = this.baustelle, bplot = B && PLOTS.find((p) => p.id === B.plot);
    let bau = null;
    if (B && bplot && B.art === 'neu' && !this.layout.some((l) => l[1] === B.plot)) {
      try { bau = buildingSprite(B.gebaeude, bplot, this.pal); bau.isBau = true; } catch { bau = null; }
    }
    this.bauSprite = bau;
    // Laufraster reicht bis zur letzten freigeschalteten Vorstadtgasse; Mauern gelten auch für die Bewohner
    Object.assign(this.village.nav, { tief: vst ? QUERGASSEN[[0, 0, 1, 4][vst]] + 14 : 0, mauer: this.mauer, vorstadt: VORSTADT });
    if (this.stil) { this.legeFlaechen(vst, bau); this.sprites.sort((a, b) => (a.type === 'feld' ? -1 : 0) - (b.type === 'feld' ? -1 : 0) || tiefeVon(a) - tiefeVon(b)); this.bestelleBild(vst, bau); } else { this.village.nav.geh = null; this.legeAecker(vst, bau); }
    const mal = this.stil && this.mal ? this.malEbenen() : null;
    if (mal) { c.drawImage(mal.boden, WX0, 0); const wild = this.wild ?? [0.9, 0.65, 0.45, 0.3][vst]; for (const s of this.sprites) if (s.type !== 'feld' && !s.alt) { s.alt = true; s.data = einwachsen(s, wild, this.mood.season, mal.ton.split(',').map(Number)); } }
    const order = bau ? [...this.sprites, bau].sort((a, b) => tiefeVon(a) - tiefeVon(b)) : this.sprites;
    const wallBau = B && B.art === 'neu' && (B.plot === 90 || B.plot === 91) ? B : null;
    // Mauerstücke werden zwischen die Gebäude sortiert: was weiter vorne steht (größeres y am Fuß), wird später gezeichnet
    const mauern = (y0, y1) => {
      // Palisade außen um Kern und Vorstadt, Steinmauer innen um den Stadtkern
      if (this.mauer) zeichneUmfassung(c, 'palisade', 1, y0, y1);
      if (this.mauer === 'steinmauer') zeichneUmfassung(c, 'steinmauer', 1, y0, y1);
      if (wallBau && wallBau.gebaeude !== this.mauer) zeichneUmfassung(c, wallBau.gebaeude, 0.08 + 0.92 * Math.max(0, Math.min(1, wallBau.fortschritt || 0)), y0, y1);
    };
    const flach = [...order.filter((s) => s.type === 'feld' && !s.isBau), ...(this.beete || [])], stehend = order.filter((s) => !(s.type === 'feld' && !s.isBau));
    // Reihenfolge nach der echten Bodenlinie (Langhäuser reichen schräg nach hinten), Brett nach seinem Fußpunkt einsortiert
    const brettY = PLAZA.y + 4 * depthScale(PLAZA.y), reihe = nachBoden(stehend);
    const tiefe = []; let brettDrin = false;
    for (const s2 of reihe) { if (!brettDrin && tiefeVon(s2) > brettY) { tiefe.push({ y: brettY, brett: true }); brettDrin = true; } tiefe.push({ y: tiefeVon(s2), s: s2 }); }
    if (!brettDrin) tiefe.push({ y: brettY, brett: true });
    // Bäume, Körbe, Holzstapel, Brunnen und Laternen nach ihrem Fußpunkt zwischen die Häuser einreihen
    if (mal) { const dazu = [...mal.stehend, ...this.brunnenUndLaternen(mal)].sort((a, b) => a.fuss - b.fuss), alt = tiefe.splice(0); let k = 0; for (const it of alt) { while (k < dazu.length && dazu[k].fuss < it.y) tiefe.push({ y: dazu[k].fuss, ding: dazu[k++] }); tiefe.push(it); } while (k < dazu.length) tiefe.push({ y: dazu[k].fuss, ding: dazu[k++] }); this.malDazu = dazu; }
    let yv = -Infinity;
    for (const it of [...flach.map((s) => ({ s, flach: true })), ...tiefe]) {
      if (!it.flach && it.y > yv) { mauern(yv, it.y); yv = it.y; }
      if (it.ding) { c.drawImage(it.ding.canvas, it.ding.x, it.ding.y); continue; }
      if (it.brett) { this.brett = zeichneBrett(c); continue; }
      const s = it.s;
      const tmp = document.createElement('canvas'); tmp.width = s.w; tmp.height = s.h;
      tmp.getContext('2d').putImageData(new ImageData(s.data, s.w, s.h), 0, 0);
      s.canvas = tmp;
      if (s.isBau) {
        const f = 0.2 + 0.8 * Math.max(0, Math.min(1, B.fortschritt || 0)), vh = Math.max(4, Math.round(s.h * f));
        c.save(); c.globalAlpha = 0.9; c.drawImage(tmp, 0, s.h - vh, s.w, vh, s.x, s.y + s.h - vh, s.w, vh); c.restore();
        drawScaffold(c, s, bplot, 'neu', f);
        continue;
      }
      c.drawImage(tmp, s.x, s.y);
      // Zusätze, die Bewohner gebaut haben (oder gerade bauen)
      const plot = PLOTS.find((p) => p.id === s.plotId);
      if (s.acker && s.nr === 0) for (const e of this.extras) if (e.gebaeude === 'feld' && e.zusatz === 'vogelscheuche') drawExtra(c, s, { x: s.mitte[0], y: s.mitte[1], s: 1 }, e.zusatz, e.status);
      for (const e of this.extras) if (e.plot === s.plotId && e.gebaeude === s.type && plot) drawExtra(c, s, plot, e.zusatz, e.status);
      if (B && B.art === 'ausbau' && B.plot === s.plotId && plot) drawScaffold(c, s, plot, 'ausbau', 1);
    }
    mauern(yv, Infinity);
    if (mal) malLicht(c, this.mood.time);
    if (this.mauer) zaunDebug(c);
    this.village.bauPlot = this.baustelle?.plot || null;
    this.village.siedlung = vst; this.village.mauerStuecke = [...(mauerStuecke(this.mauer) || []), ...(mal ? this.malDazu : [])]; this.village.flaechen = this.flaechen;
    this.nature.gemalt = !!mal; this.village.nav.geh = mal ? { ...mal.r, x0: WX0 } : null;
    // Große Felsen und Bäume am unteren Bildrand stünden sonst mitten in den Feldern der Vorstadt
    this.cv.front.style.display = vst || this.stil ? 'none' : ''; for (const k of ['vorn', 'mid', 'unten']) this.cv[k].style.display = mal ? 'none' : ''; this.cv.roads.style.display = mal && !this.showRoads ? 'none' : ''; // das gemalte Bild deckt sie ganz zu
    this.village.setSprites(this.dorfSprites());
    this.filterGrass();
    this.drawMarks();
    this.hooks.onLayout?.(this.layout);
  }

  /* ---------- Kamera ---------- */
  // man sieht immer auch die nächste, noch zugewachsene Reihe der Vorstadt
  unterH() { return VS_TIEFE[Math.min(3, (this.vorstadtStufe ? this.vorstadtStufe() : 0) + 1)] || 0; }
  setZoom(z) { const p = ZOOMS[z]; this.zoom = z; this.view = { w: p.w, cx: p.cx, cy: p.cy }; this.applyCamera(); }
  computeCam() {
    const rw = this.root.clientWidth || window.innerWidth, rh = this.root.clientHeight || window.innerHeight, portrait = rw < rh * 0.9;
    // Was unten vom Menü (Dock) verdeckt wird: so weit darf man die Welt nach oben schieben, damit nichts darunter verschwindet
    let inset = 0; try { const dk = document.getElementById('dock'), rr = this.root.getBoundingClientRect(); if (dk && !dk.hidden) { const dr = dk.getBoundingClientRect(); if (dr.height > 0) inset = Math.max(0, Math.min(rh * 0.45, rr.bottom - dr.top)); } } catch { /* */ }
    if (!this.view) { const p = ZOOMS[this.zoom || 'dorf']; this.view = { w: p.w, cx: p.cx, cy: p.cy }; }
    const v = this.view; let scale, vx, vy;
    if (portrait) {
      // Hochformat (Handy): mehr Breite zeigen; unten bis über das Menü schiebbar, oben geht der Himmel weiter
      // so weit herauszoomen, bis Welt, Vorstadt und etwas Himmel den Bildschirm füllen (nicht weiter, sonst nur Himmel)
      v.w = Math.min(v.w, Math.max(680, rw * (H + this.unterH() + 320) / Math.max(1, rh - inset) / 0.46));
      const pw = v.w * 0.46; scale = rw / pw;
      vx = Math.max(WX0, Math.min(WX1 - pw, v.cx - pw / 2));
      const sichtH = (rh - inset) / scale, vyMax = H + this.unterH() - sichtH, vyMin = Math.min(0, vyMax);
      vy = Math.min(vyMax, Math.max(vyMin, v.cy - sichtH / 2));
      v.cx = vx + pw / 2;
    } else {
      scale = Math.max(rw / v.w, rh / (v.w * 9 / 16));
      const vw = rw / scale, vh = rh / scale, sichtH = vh - inset / scale;
      // ist die Ansicht höher als Welt + Vorstadt (weit herausgezoomt), darf oben der Himmel mit ins Bild
      vx = Math.max(WX0, Math.min(WX1 - vw, v.cx - vw / 2)); vy = Math.max(Math.min(0, H + this.unterH() - sichtH), Math.min(H + this.unterH() - sichtH, v.cy - sichtH / 2));
      v.cx = vx + vw / 2; v.cy = vy + sichtH / 2;
    }
    return { scale, vx, vy, rw, rh, portrait, inset };
  }
  applyCamera(instant = false) {
    const { scale, vx, vy, rw, rh } = this.computeCam();
    this.cam = { scale, vx, vy };
    const ease = 'cubic-bezier(.45,.05,.25,1)';
    this.world.style.transition = instant ? 'none' : `transform 3.2s ${ease}`;
    this.world.style.transform = `translate(${-vx * scale}px, ${-vy * scale}px) scale(${scale})`;
    // Held sitzt unten links am Bildschirmrand und schaut über die Stadt: fest am Bildschirm, klein, Füße knapp über Menü bzw. Bildrand
    const { portrait, inset } = this.computeCam(), fig = (portrait ? 0.12 : 0.17) * rh, hs = Math.min(scale, fig / 100);
    this.heroWrap.style.transition = instant ? 'opacity .25s' : `width 1.6s ${ease}, height 1.6s ${ease}, left 1.6s ${ease}, top 1.6s ${ease}, opacity .25s`;
    this.heroWrap.style.width = `${HERO_TW * hs}px`; this.heroWrap.style.height = `${HERO_TH * hs}px`;
    this.heroWrap.style.left = `${Math.round((portrait ? 0.2 : 0.085) * rw - (HERO_OXL + 125) * hs)}px`;
    this.heroWrap.style.top = `${Math.round(rh - (portrait ? inset : 0) - (portrait ? 258 : 264) * hs)}px`;
    // beim Verschieben und Zoomen wird er durchscheinend, damit man auch die Ecke unter ihm sehen kann
    if (instant && this.sprites.length) { this.heroWrap.classList.add('zieht'); clearTimeout(this.heroZeit); this.heroZeit = setTimeout(() => this.heroWrap.classList.remove('zieht'), 1400); }
    // Tiefenunschärfe: Berge weich, Vordergrund am Weltrand leicht weich
    this.cv.back.style.filter = this.cv.oben.style.filter = this.spar ? '' : `blur(${(0.9 / scale) * (this.view.w > 900 ? 1.2 : 1.6)}px)`;
    this.cv.front.style.filter = this.spar ? '' : `blur(${0.8 / scale}px)`;
  }
  imBild(p) { const k = this.cam; if (!k) return true; const x = (p.x - k.vx) * k.scale, y = (p.y - k.vy) * k.scale; return x > 90 && x < this.root.clientWidth - 90 && y > 90 && y < this.root.clientHeight - 60; }
  // Zoomen um einen Bildschirmpunkt (Mausrad, zwei Finger)
  zoomAt(clientX, clientY, newW) {
    const r = this.root.getBoundingClientRect(), sx = clientX - r.left, sy = clientY - r.top, c = this.cam;
    const wx = c.vx + sx / c.scale, wy = c.vy + sy / c.scale;
    this.view.w = Math.max(360, Math.min(WW, newW));
    const n = this.computeCam();
    this.view.cx = wx - (sx - n.rw / 2) / n.scale; this.view.cy = wy - (sy - (n.rh - n.inset) / 2) / n.scale;
    this.zoom = null; this.applyCamera(true); this.hooks.onZoom?.();
  }
  panBy(dx, dy) { if (this.camTarget?.person) this.camTarget = null; this.view.cx -= dx / this.cam.scale; this.view.cy -= dy / this.cam.scale; this.zoom = null; this.applyCamera(true); }
  initGestures() {
    const root = this.root, ptrs = new Map();
    root.addEventListener('wheel', (e) => { e.preventDefault(); this.camTarget = null; this.zoomAt(e.clientX, e.clientY, this.view.w * Math.exp(e.deltaY * (e.deltaMode ? 0.05 : 0.0015))); }, { passive: false });
    root.addEventListener('pointerdown', (e) => {
      if (e.pointerType === 'mouse' && e.button !== 0) return;
      ptrs.set(e.pointerId, { x: e.clientX, y: e.clientY });
      if (ptrs.size === 1) this.drag = { x: e.clientX, y: e.clientY, lx: e.clientX, ly: e.clientY, moved: false };
      if (ptrs.size === 2) { const [a, b] = [...ptrs.values()]; this.pinch = { d: Math.hypot(a.x - b.x, a.y - b.y) || 1, w: this.view.w, mx: (a.x + b.x) / 2, my: (a.y + b.y) / 2 }; if (this.drag) this.drag.moved = true; }
    });
    root.addEventListener('pointermove', (e) => {
      if (!ptrs.has(e.pointerId)) return;
      ptrs.set(e.pointerId, { x: e.clientX, y: e.clientY });
      if (this.pinch && ptrs.size >= 2) {
        const [a, b] = [...ptrs.values()], d = Math.hypot(a.x - b.x, a.y - b.y) || 1, mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2;
        this.panBy(mx - this.pinch.mx, my - this.pinch.my); this.pinch.mx = mx; this.pinch.my = my;
        this.zoomAt(mx, my, this.pinch.w * this.pinch.d / d);
      } else if (this.drag) {
        if (Math.abs(e.clientX - this.drag.x) + Math.abs(e.clientY - this.drag.y) > 6) this.drag.moved = true;
        if (this.drag.moved) { this.panBy(e.clientX - this.drag.lx, e.clientY - this.drag.ly); this.root.style.cursor = 'grabbing'; }
        this.drag.lx = e.clientX; this.drag.ly = e.clientY;
      }
    });
    const end = (e) => { ptrs.delete(e.pointerId); if (ptrs.size < 2) this.pinch = null; if (ptrs.size === 0 && this.drag) { this.dragMoved = this.drag.moved; this.drag = null; this.root.style.cursor = 'default'; } };
    root.addEventListener('pointerup', end); root.addEventListener('pointercancel', end);
  }
  toScreen(wx, wy) { const m = this.world.getBoundingClientRect(); return [m.left + wx * m.width / W, m.top + wy * m.height / H]; }
  toWorld(clientX, clientY) {
    const r = this.root.getBoundingClientRect(), m = this.world.getBoundingClientRect();
    return [(clientX - m.left) / (m.width / W), (clientY - m.top) / (m.height / H), clientX - r.left, clientY - r.top];
  }

  /* ---------- Interaktion ---------- */
  spriteAt(wx, wy) {
    for (let i = this.sprites.length - 1; i >= 0; i--) {
      const s = this.sprites[i], x = Math.floor(wx - s.x), y = Math.floor(wy - s.y);
      if (x >= 0 && y >= 0 && x < s.w && y < s.h && s.data[(y * s.w + x) * 4 + 3]) return s;
    }
    for (const f of this.flaechen || []) if (f.drin(wx, wy)) return f;
    return null;
  }
  plotAt(wx, wy) { return PLOTS.find((p) => Math.hypot((wx - p.x) / (p.rad * 0.7), (wy - p.y) / (p.rad * 0.35)) < 1) || null; }
  onMove(e) {
    if (this.drag && this.drag.moved) return;
    const r = this.root.getBoundingClientRect();
    this.mouse = [((e.clientX - r.left) / r.width) * 2 - 1, ((e.clientY - r.top) / r.height) * 2 - 1];
    if (!this.ready) return;
    const [wx, wy, sx, sy] = this.toWorld(e.clientX, e.clientY);
    const v = this.village.hit(wx, wy);
    if (v) { this.hooks.onHover?.({ kind: 'villager', person: v, x: sx, y: sy }); this.root.style.cursor = 'pointer'; return; }
    const s = this.spriteAt(wx, wy);
    const bs = this.bauSprite, onBau = !s && bs && wx >= bs.x && wx < bs.x + bs.w && wy >= bs.y + bs.h * 0.4 && wy < bs.y + bs.h + 4;
    if (onBau) { this.hooks.onHover?.({ kind: 'baustelle', baustelle: this.baustelle, x: sx, y: sy }); this.root.style.cursor = 'default'; return; }
    const p = !s && this.showPlots ? this.plotAt(wx, wy) : null;
    this.hooks.onHover?.(s ? { kind: 'building', sprite: s, building: BUILDINGS[s.type], plot: PLOTS.find((q) => q.id === s.plotId), x: sx, y: sy } : p ? { kind: 'plot', plot: p, x: sx, y: sy } : null);
    this.root.style.cursor = s || p ? 'pointer' : 'default';
  }
  onClick(e) {
    if (this.dragMoved) { this.dragMoved = false; return; }
    if (!this.ready || e.target.closest('.ui')) return;
    const [wx, wy] = this.toWorld(e.clientX, e.clientY);
    const s = this.spriteAt(wx, wy);
    if (!this.showPlots) {
      const bt = this.brett;
      if (bt && wx > bt.x - 4 && wx < bt.x + bt.w + 4 && wy > bt.y - 4 && wy < bt.y + bt.h + 2) { this.hooks.onBrett?.(); return; }
      const v = this.village.hit(wx, wy);
      if (v) return this.select({ kind: 'villager', person: v });
      if (s) return this.select({ kind: 'building', sprite: s });
      return this.select(null);
    }
    if (this.showPlots) {
      if (s && s.plotId < 90) {
        const a = this.layout.find((l) => l[1] === this.selected), b = this.layout.find((l) => l[1] === s.plotId);
        if (a && b && a !== b) { const t = a[1]; a[1] = b[1]; b[1] = t; this.selected = null; this.selPlot = null; this.saveLayout(); this.rebuildSprites(); this.hooks.onSelect?.(null); return; }
        this.selected = s.plotId === this.selected ? null : s.plotId; this.selPlot = null; this.drawMarks(); this.hooks.onSelect?.(this.selected); return;
      }
      const p = this.plotAt(wx, wy);
      if (p && this.selected != null) {
        const from = this.layout.find((l) => l[1] === this.selected), occupant = this.layout.find((l) => l[1] === p.id);
        if (from) { if (occupant) occupant[1] = this.selected; from[1] = p.id; }
        this.selected = null; this.saveLayout(); this.rebuildSprites(); this.hooks.onSelect?.(null);
      } else if (p) { this.selPlot = this.selPlot === p.id ? null : p.id; this.drawMarks(); this.hooks.onSelect?.(null); }
    }
  }
  kontext(cx, cy) {
    if (!this.ready || this.showPlots) return;
    const [wx, wy] = this.toWorld(cx, cy), bt = this.brett;
    if (bt && wx > bt.x - 4 && wx < bt.x + bt.w + 4 && wy > bt.y - 4 && wy < bt.y + bt.h + 2) return this.hooks.onKontext?.({ kind: 'brett', x: cx, y: cy });
    const v = this.village.hit(wx, wy); if (v) return this.hooks.onKontext?.({ kind: 'villager', person: v, x: cx, y: cy });
    const s = this.spriteAt(wx, wy); if (s) return this.hooks.onKontext?.({ kind: 'building', sprite: s, x: cx, y: cy });
  }
  togglePlots(v) { this.showPlots = v ?? !this.showPlots; this.selected = null; this.selPlot = null; this.drawMarks(); this.hooks.onPlots?.(this.showPlots); }
  toggleRoads(v) { this.showRoads = v ?? !this.showRoads; this.cv.roads.style.opacity = this.showRoads ? 1 : 0; this.cv.roads.style.display = ''; }
  drawMarks() {
    const c = this.cv.marks.getContext('2d'); c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, WW * 2, (H + VH) * 2); c.setTransform(1, 0, 0, 1, RAND * 2, 0);
    if (!this.showPlots) return;
    c.imageSmoothingEnabled = false;
    for (const p of PLOTS) {
      const used = this.layout.find((l) => l[1] === p.id), sel = this.selected === p.id || this.selPlot === p.id;
      c.strokeStyle = sel ? '#ffe08a' : used ? 'rgba(255,255,255,.35)' : 'rgba(255,224,138,.85)';
      c.lineWidth = sel ? 4 : 3; c.setLineDash(used ? [3, 3] : [6, 4]);
      c.beginPath(); c.ellipse(p.x * 2, p.y * 2, p.rad * 1.3, p.rad * 0.6, 0, 0, Math.PI * 2); c.stroke();
      c.setLineDash([]); c.fillStyle = 'rgba(20,16,12,.8)'; c.fillRect(p.x * 2 - 13, p.y * 2 - 10, 26, 20);
      c.fillStyle = sel ? '#ffe08a' : '#efe6cf'; c.font = '800 17px "Alegreya Sans", sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle';
      c.fillText(String(p.id), p.x * 2, p.y * 2 + 1);
    }
  }
  // Testmodus: Gebäude setzen / abreißen
  placeBuilding(type, plotId) { const cur = this.layout.find((l) => l[1] === plotId); if (cur) cur[0] = type; else this.layout.push([type, plotId]); this.selPlot = null; this.selected = null; this.saveLayout(); this.rebuildSprites(); this.hooks.onSelect?.(null); }
  removeBuilding(plotId) { this.layout = this.layout.filter((l) => l[1] !== plotId); this.selPlot = null; this.selected = null; this.saveLayout(); this.rebuildSprites(); this.hooks.onSelect?.(null); }
  typeAt(plotId) { return this.layout.find((l) => l[1] === plotId)?.[0] || null; }
  // Das Wetter kommt vom Server (game/wetter.js); „auto“ nur noch ohne Verbindung
  setWeather(kind, sofort = false) { if (sofort && kind !== 'auto') { this.weather.kind = kind; this.weather.mix = 1; } this.weather.target = kind; this.weather.forced = kind !== 'auto'; if (kind === 'auto') { this.weather.forced = false; this.weather.target = 'klar'; } this.hooks.onWeather?.(this.weather.target); }

  /* ---------- Auswahl: hineinzoomen, folgen, Ring ---------- */
  select(obj) {
    if (this.selection?.person) this.selection.person.talking = false;
    this.selection = obj;
    if (obj) {
      const plot = obj.sprite && PLOTS.find((p) => p.id === obj.sprite.plotId);
      this.camTarget = obj.kind === 'villager' ? { w: 400, person: obj.person } : { w: 470, cx: plot ? plot.x : obj.sprite.x + obj.sprite.w / 2, cy: (plot ? plot.y : obj.sprite.y + obj.sprite.h) - 30 };
    } else this.camTarget = null;
    this.hooks.onSelectObject?.(obj);
  }
  stepCamera(dt) {
    const tg = this.camTarget; if (!tg || (this.drag && this.drag.moved) || this.pinch) return;
    if (tg.person) { tg.cx = tg.person.x; tg.cy = tg.person.y - 14; }
    const v = this.view, k = 1 - Math.exp(-dt * 2.6);
    v.w += (tg.w - v.w) * k; v.cx += (tg.cx - v.cx) * k; v.cy += (tg.cy - v.cy) * k; this.zoom = null;
    this.applyCamera(true);
    if (!tg.person && Math.abs(tg.w - v.w) < 1 && Math.abs(tg.cx - v.cx) < 1) this.camTarget = null;
  }
  drawSelection(c, t) {
    const sel = this.selection; if (!sel) return;
    const pulse = 0.55 + Math.sin(t / 300) * 0.25;
    c.strokeStyle = `rgba(255,214,120,${pulse.toFixed(2)})`; c.lineWidth = 1;
    if (sel.kind === 'villager') { const p = sel.person; if (p.state === 'inside') return; c.beginPath(); c.ellipse(Math.round(p.x) + 0.5, Math.round(p.y) + 1.5, 7, 2.5, 0, 0, Math.PI * 2); c.stroke(); }
    else { const plot = PLOTS.find((q) => q.id === sel.sprite.plotId); if (!plot) return; c.beginPath(); c.ellipse(plot.x, plot.y + 2, plot.rad * 0.95, plot.rad * 0.32, 0, 0, Math.PI * 2); c.stroke(); }
  }

  /* ---------- Dorfbewohner ---------- */
  setResidents(data) {
    // data aus get_my_residents(); ohne Daten (lokaler Test) acht Beispiel-Bewohner
    this.residentsSet = true;
    let list = data && Array.isArray(data.residents) && data.residents.length ? data.residents : null, wand = (data && data.wanderer) || [];
    if (!list) { const pick = VILLAGERS.slice(0, 16).filter((_, i) => i % 2 === 0); list = pick.map((v, i) => ({ id: 1000 + i, name: v.name, job: v.beruf, look: v, stimmung: ['freundlich', 'herzlich', 'zurückhaltend'][i % 3], freund: null, erinnerung: null })); wand = VILLAGERS.slice(30, 34).map((v, i) => ({ id: 2000 + i, name: v.name, job: v.beruf, look: v })); }
    setMood(this.mood.time, this.mood.season);
    this.village.setPeople(list, wand);
    if (this.sprites.length) this.village.setSprites(this.dorfSprites());
  }
  sceneHour() { if (this.auto) { const d = new Date(); return d.getHours() + d.getMinutes() / 60; } return MOOD_HOUR[this.mood.time]; }
  toggleNames(v) { this.showNames = v ?? !this.showNames; }

  /* ---------- Held ---------- */
  setAway(on) { this.away = !!on; if (this.heroWrap) this.heroWrap.style.display = on ? 'none' : ''; }
  setBusy(text) { if (!this.heroWrap) return; let t = this.heroWrap.querySelector('.hero-busy'); if (!text) { t?.remove(); return; } if (!t) { t = document.createElement('div'); t.className = 'hero-busy'; this.heroWrap.append(t); } t.textContent = text; }
  setHeroPlan(plan) { this.heroPlan = plan; if (!this.pal) return; setMood(this.mood.time, this.mood.season); this.makeHeroFrames(); this.drawHero(this.heroFrame || 0, true); }
  // Pose des Tages (wechselt um Mitternacht); im Testmodus fest einstellbar
  heroPose() { const p = this.heroPlan || HERO_PLAN; if (this.forcedPose) return this.forcedPose; let h = 0; for (const ch of String(p.name || '')) h = (h * 31 + ch.charCodeAt(0)) | 0; return poseOfDay(h); }
  setPose(pose) { this.forcedPose = pose || null; if (this.pal) { setMood(this.mood.time, this.mood.season); this.makeHeroFrames(); this.drawHero(this.heroFrame || 0, true); } }
  makeHeroFrames() { const plan = this.heroPlan || HERO_PLAN, pose = this.heroPose(); this.poseDay = new Date().toDateString(); this.heroFrames = [heroSprite(plan, 0, pose, true), heroSprite(plan, 1, pose, true)]; }
  restoreMood() { setMood(this.mood.time, this.mood.season); }
  drawHero(frame, force = false) {
    if (!this.heroFrames || (!force && frame === this.heroFrame)) return;
    this.heroFrame = frame;
    this.cv.hero.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(this.heroFrames[frame].data), HERO_TW, HERO_TH), 0, 0);
  }

  /* ---------- Gras im Wind: vorgezeichnete Büschel in 5 Neigungen ---------- */
  makeGrass() {
    setMood(this.mood.time, this.mood.season);
    const S = CORE.S, flat = (h, k) => { const c = CORE.mul(CORE.hex(h), CORE.add(CORE.AMB, CORE.sc(CORE.LIGHT, k))); return `rgb(${Math.min(255, c[0] * 255) | 0},${Math.min(255, c[1] * 255) | 0},${Math.min(255, c[2] * 255) | 0})`; };
    const colors = [S.grass[1], S.grass[2], S.dry, S.grass[1]];
    this.grassVariants = [];
    for (let v = 0; v < 12; v++) {
      const blades = 2 + (v % 3), hgt = 3 + (v % 4), base = colors[v % (S.groundSnow ? 2 : colors.length)];
      const frames = [];
      for (let f = 0; f < 5; f++) {
        const cv = document.createElement('canvas'); cv.width = 16; cv.height = 16; const c = cv.getContext('2d');
        const lean = (f - 2) * 0.55;
        for (let b = 0; b < blades; b++) for (let k = 0; k < hgt - (b % 2); k++) {
          const t = k / hgt; c.fillStyle = flat(S.groundSnow && t < 0.35 ? '#dfe5ee' : base, t > 0.6 ? 1 : t > 0.3 ? 0.7 : 0.45);
          c.fillRect(Math.round(8 + b - blades / 2 + lean * t * t * 4 + (b - blades / 2) * t * 0.6), 15 - k, 1, 1);
        }
        frames.push(cv);
      }
      this.grassVariants.push(frames);
    }
    const rnd = CORE.rng(5); this.grass = [];
    for (let i = 0; i < 1050; i++) {
      const x = WX0 + rnd() * WW, y = 300 + rnd() * 240;
      if (PLOTS.some((p) => Math.hypot((p.x - x) / (p.rad * 0.9), (p.y - y) / (p.rad * 0.45)) < 1)) continue;
      if (Math.hypot(x - PLAZA.x, (y - PLAZA.y) * 2) < 34) continue;
      if (y < horizonY(x) + 8 || LAND.inFace(x, y, 2) || LAND.onStream(x, y, 3)) continue;
      this.grass.push({ x, y, v: Math.floor(rnd() * 12), ph: rnd() * 6.28 });
    }
    this.grass.sort((a, b) => a.y - b.y);
    this.filterGrass();
  }

  filterGrass() {
    if (!this.grass) return;
    const hidden = (g) => this.sprites.some((s) => { if (s.acker) return s.drin(g.x, g.y) || s.drin(g.x, g.y - 3); if (g.x < s.x || g.x >= s.x + s.w || g.y < s.y || g.y > s.y + s.h + 3) return false; for (let dy = 0; dy < 16; dy++) { const yy = Math.floor(g.y - dy - s.y), xx = Math.floor(g.x - s.x); if (yy >= 0 && yy < s.h && s.data[(yy * s.w + xx) * 4 + 3]) return true; } return false; });
    this.grassVis = this.grass.filter((g) => !hidden(g));
  }
  /* ---------- Licht, Vignette, Korn ---------- */
  drawShade() {
    const c = this.cv.shade.getContext('2d'), w = 320, h = 180;
    const tint = { morgen: 'rgb(255,246,236)', mittag: '#fff', abend: 'rgb(255,232,222)', nacht: 'rgb(214,222,255)' }[this.mood.time];
    c.fillStyle = tint; c.fillRect(0, 0, w, h);
    const g = c.createRadialGradient(w * 0.55, h * 0.5, h * 0.32, w * 0.55, h * 0.5, h * 1.05);
    g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, this.mood.time === 'nacht' ? 'rgba(5,8,25,.62)' : 'rgba(30,22,36,.48)');
    c.fillStyle = g; c.fillRect(0, 0, w, h);
  }
  drawGrain() {
    const c = this.cv.grain.getContext('2d'), img = c.createImageData(320, 180);
    for (let i = 0; i < img.data.length; i += 4) { const v = Math.random() * 255; img.data[i] = img.data[i + 1] = img.data[i + 2] = v; img.data[i + 3] = 255; }
    c.putImageData(img, 0, 0);
  }

  /* ---------- Hauptschleife ---------- */
  // Grafikmodus umschalten ('auto' | 'schoen' | 'fluessig')
  setGrafik(m) {
    this.gfx = m; try { localStorage.setItem('mossheart_grafik', m); if (m !== 'auto') localStorage.removeItem('mossheart_grafik_auto'); } catch { /* */ }
    this.spar = m === 'fluessig'; this.perf = { n: 0, sum: 0, done: m !== 'auto' }; this.root.classList.toggle('gfx-spar', this.spar); this._off = null; this._wf = null; this.applyCamera(true);
  }
  loop(t) {
    requestAnimationFrame((tt) => this.loop(tt));
    if (!this.ready) return;
    // höchstens 60 Bilder pro Sekunde (bei 120/144-Hz-Bildschirmen sonst doppelte Arbeit), im Sparmodus 30
    const minDt = this.spar ? 31 : 15.5;
    if (this.lastT && t - this.lastT < minDt) return;
    const raw = t - (this.lastT || t), dt = Math.min(0.05, raw / 1000); this.lastT = t;
    // automatische Messung: ruckelt es in den ersten Sekunden, wird auf „flüssig“ geschaltet
    if (!this.perf.done && raw > 0 && !document.hidden) {
      if (this.perf.skip === undefined) this.perf.skip = t + 2500;
      if (t > this.perf.skip) { this.perf.n++; this.perf.sum += raw;
        if (this.perf.n >= 120) { this.perf.done = true; const avg = this.perf.sum / this.perf.n;
          if (avg > 26) { this.spar = true; this.root.classList.add('gfx-spar'); try { localStorage.setItem('mossheart_grafik_auto', 'spar'); } catch { /* */ } this._off = null; this._wf = null; this.applyCamera(true); this.hooks.onGrafik?.('fluessig', avg); } } }
    }
    // sanfte Parallaxe (nur neu setzen, wenn sie sich wirklich bewegt)
    this.smooth[0] += (this.mouse[0] - this.smooth[0]) * 0.03; this.smooth[1] += (this.mouse[1] - this.smooth[1]) * 0.03;
    this.stepCamera(dt);
    const [mx, my] = this.smooth, key = this.spar ? 'spar' : `${mx.toFixed(3)}|${my.toFixed(3)}`;
    if (key !== this._off) {
      this._off = key; const k0 = this.spar ? 0 : 1;
      const off = (k) => `translate(${(-mx * k * k0).toFixed(2)}px, ${(-my * k * 0.5 * k0).toFixed(2)}px)`;
      this.cv.back.style.transform = this.cv.oben.style.transform = off(1.2); this.cv.unten.style.transform = off(2.6); this.cv.mid.style.transform = this.cv.vorn.style.transform = this.cv.roads.style.transform = this.cv.village.style.transform = this.cv.anim.style.transform = this.cv.glow.style.transform = this.cv.marks.style.transform = this.cv.lbl.style.transform = off(2.6); this.cv.front.style.transform = off(4.5);
      this.heroWrap.style.transform = `translate(${(-mx * 14 * k0).toFixed(1)}px, ${(-my * 6 * k0).toFixed(1)}px)`;
    }
    this.updateWeather(t, dt);
    this.drawAnim(t, dt);
    // Lichtschein flackert langsam: 10× pro Sekunde reicht (im Sparmodus 4×)
    if (t - (this.lastGlow || 0) > (this.spar ? 250 : 100)) { this.drawGlow(t); this.lastGlow = t; }
    this.drawHeroFx(t);
    if (!this.spar && t - (this.lastGrain || 0) > 110) { this.drawGrain(); this.lastGrain = t; }
  }
  updateWeather(t, dt) {
    const w = this.weather;
    if (!w.forced && t > w.next) {
      const opts = this.mood.season === 'winter' ? ['klar', 'klar', 'wolkig', 'schnee', 'nebel'] : ['klar', 'klar', 'klar', 'wolkig', 'regen', 'nebel'];
      w.target = opts[Math.floor(Math.random() * opts.length)]; w.next = t + 180000 + Math.random() * 240000; this.hooks.onWeather?.(w.target);
    }
    if (this.krieg && !w.forced && w.target === 'klar') w.target = 'wolkig';   // vor der Schlacht zieht der Himmel zu
    if (w.kind !== w.target) { w.mix -= dt / 12; if (w.mix <= 0) { w.mix = 0; w.kind = w.target; } } else w.mix = Math.min(1, w.mix + dt / 12);
    const k = w.kind, m = w.mix;
    const dim = Math.max(this.krieg ? 0.14 : 0, ({ wolkig: 0.1, regen: 0.2, nebel: 0.08, schnee: 0.12, gewitter: 0.34, sturm: 0.26, schneesturm: 0.16 }[k] || 0) * m);
    const wf = this.spar ? '' : (dim ? `brightness(${(1 - dim).toFixed(2)}) saturate(${(1 - dim * (this.krieg ? 2.2 : 0.8)).toFixed(2)})` : '') + (this.krieg ? ' contrast(1.06) sepia(0.12)' : '');
    if (wf !== this._wf) { this._wf = wf; this.world.style.filter = wf; }
    const dop = this.spar ? (dim * 0.9).toFixed(2) : '0'; if (dop !== this._dop) { this._dop = dop; this.dimEl.style.opacity = dop; }
    this.fogEl.style.opacity = ({ nebel: 0.55, regen: 0.18, gewitter: 0.2, sturm: 0.22, schneesturm: 0.62 }[k] || 0) * m;
    this.wind = 1 + ({ regen: 1.4, wolkig: 0.5, schnee: 0.3, gewitter: 2, sturm: 3.2, schneesturm: 2.6 }[k] || 0) * m;
    // Regen/Schnee auf dem Bildschirm
    const c = this.cv.weather.getContext('2d'); c.clearRect(0, 0, 480, 270);
    const sturm = k === 'sturm' || k === 'schneesturm' || k === 'gewitter';
    if (sturm && m > 0.02) {
      // Sturm treibt Regen und Schnee schräg durchs Bild, in Böen mal dichter, mal dünner
      const weiss = k === 'schneesturm', boe = 0.78 + 0.22 * Math.sin(t / 2300) * Math.sin(t / 900), n = Math.round((weiss ? 520 : k === 'gewitter' ? 380 : 340) * m * boe * (this.spar ? 0.5 : 1));
      for (let i = 0; i < n; i++) {
        const sp = weiss ? 1500 + (i % 9) * 170 : 640 + (i % 7) * 50, ph = ((t / sp) + i * 0.6180339) % 1, zug = weiss ? 330 : k === 'sturm' ? 190 : 110;
        const x = ((i * 97.3 + ph * zug + (weiss ? Math.sin(t / 500 + i) * 5 : 0)) % 500) - 10, y = ph * 290 - 10;
        if (weiss) { c.fillStyle = i % 5 ? 'rgba(244,248,255,.9)' : 'rgba(214,226,242,.75)'; c.fillRect(x | 0, y | 0, i % 3 ? 2 : 3, i % 4 ? 1 : 2); }
        else { c.fillStyle = 'rgba(190,210,235,.42)'; c.fillRect(x | 0, y | 0, 1, 3); c.fillRect((x + (k === 'sturm' ? 2 : 1)) | 0, (y + 3) | 0, 1, 3); }
      }
      // Wetterleuchten: ein einzelnes, weiches Aufhellen alle 9 bis 20 Sekunden
      if (k === 'gewitter') { if (!this.blitz || t > this.blitz + 900) { if (!this.blitz || t > this.blitzNext) { this.blitz = t; this.blitzNext = t + 9000 + Math.random() * 11000; } } const q = (t - this.blitz) / 700; if (q >= 0 && q < 1) { c.fillStyle = `rgba(226,234,255,${(0.3 * (1 - q) * m).toFixed(3)})`; c.fillRect(0, 0, 480, 270); } }
    }
    if ((k === 'regen' || k === 'schnee') && m > 0.02) {
      const n = Math.round((k === 'regen' ? 260 : 160) * m * (this.spar ? 0.5 : 1));
      for (let i = 0; i < n; i++) {
        const sp = k === 'regen' ? 900 + (i % 7) * 60 : 9000 + (i % 11) * 900, ph = ((t / sp) + i * 0.6180339) % 1;
        const x = (i * 97.3 + ph * (k === 'regen' ? 90 : 30) + Math.sin(t / 1300 + i) * (k === 'schnee' ? 6 : 0)) % 480, y = ph * 290 - 10;
        if (k === 'regen') { c.fillStyle = 'rgba(190,210,235,.38)'; c.fillRect(x | 0, y | 0, 1, 4); c.fillRect((x + 1) | 0, (y + 4) | 0, 1, 2); }
        else { c.fillStyle = 'rgba(245,248,255,.85)'; c.fillRect(x | 0, y | 0, i % 3 ? 1 : 2, 1); }
      }
    }
  }
  drawAnim(t, dt) {
    const c = this.cv.anim.getContext('2d'); c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, WW, H + VH); c.setTransform(1, 0, 0, 1, RAND, 0);
    // Wolkenschatten bei bewölktem Himmel
    if (['wolkig', 'regen', 'sturm', 'gewitter'].includes(this.weather.kind)) {
      // weiche, unregelmäßige Flecken in groben Pixeln (vorher harte Ellipsen, die wie runde Schatten aussahen)
      if (!this.wolkenFlecken) this.wolkenFlecken = [0, 1, 2].map((k) => wolkenFleck(k));
      c.save(); c.globalAlpha = Math.min(1, 0.85 * this.weather.mix); c.imageSmoothingEnabled = false;
      for (let i = 0; i < 4; i++) { const f = this.wolkenFlecken[i % 3], x = ((t / 1100 + i * 470) % (WW + 900)) - 450 + WX0, y = 330 + ((i * 97) % 220); c.drawImage(f, Math.round(x), Math.round(y), f.width * 4, f.height * 4); }
      c.restore();
    }
    // Gras im Wind (ruhig)
    const wind = this.wind || 1;
    for (const g of this.grassVis || this.grass) {
      const s = Math.sin(t / (3200 / wind) + g.x * 0.018 + g.ph * 0.15) * 0.5 + Math.sin(t / 7100 + g.x * 0.004) * 0.5;
      const f = Math.max(0, Math.min(4, Math.round(2 + s * 1.6 * Math.min(1.4, wind))));
      c.drawImage(this.grassVariants[g.v][f], Math.round(g.x - 8), Math.round(g.y - 15));
    }
    // Ökosystem (Pfützen, Spuren, Wasser, Tiere), Dorfbewohner (Tagesablauf, Wege, Verdeckung), Namensschilder
    const hour = this.sceneHour();
    this.nature.drawGround(c, t);
    this.drawSelection(c, t);
    this.nature.update(dt, t, { hour, weather: this.weather.kind, season: this.mood.season, people: this.village.visible(), sprites: this.sprites });
    this.nature.drawAnimals(c, t);
    if (this.stil && this.mal && this.vieh) this.vieh.zeichne(c, dt, this.mal.ton || '1,1,1', hour >= 21 || hour < 6 || ['schneesturm', 'sturm', 'gewitter'].includes(this.weather.kind));
    this.village.update(dt, hour, t, this.weather.kind);
    const vis = this.village.draw(c, t);
    if (this.krieg) this.drawKrieg(c, t, dt);
    for (const sp of this.sprites) if (sp.info.sails) this.drawSails(c, sp.info.sails, t);
    const lc = this.cv.lbl.getContext('2d'), selName = this.selection?.kind === 'villager' && vis.includes(this.selection.person);
    const redet = !this.krieg && (this.village.gerede.tick(vis.filter((p) => this.imBild(p)), this.mood), vis.some((p) => p.sagt));
    if (this.showNames || selName || redet || this._lblDirty) { lc.setTransform(1, 0, 0, 1, 0, 0); lc.clearRect(0, 0, WW * 2, (H + VH) * 2); lc.setTransform(1, 0, 0, 1, RAND * 2, 0); this._lblDirty = false; }
    if (this.showNames) { this.village.drawNames(lc, vis, 2); this._lblDirty = true; }
    else if (selName) { this.village.drawNames(lc, [this.selection.person], 2); this._lblDirty = true; }
    if (redet) { this.village.gerede.zeichne(lc, vis, 2); this._lblDirty = true; }
    // Rauch aus Schornsteinen und Esse
    const night = this.mood.time === 'nacht';
    for (const s of this.sprites) for (const ch of s.info.chimneys) for (let i = 0; i < 7; i++) {
      const ph = ((t / 5200) + i / 7 + ch[0] * 0.013) % 1;
      c.fillStyle = night ? `rgba(150,160,190,${(0.55 * (1 - ph)).toFixed(2)})` : `rgba(232,230,224,${(0.6 * (1 - ph)).toFixed(2)})`;
      const sz = ph > 0.45 ? 2 : 1; c.fillRect(Math.round(ch[0] + ph * 12 * wind + Math.sin(ph * 5 + i) * 1.5), Math.round(ch[1] - ph * 34), sz, sz);
    }
    // fallende Blätter / Blüten
    const kind = this.mood.season === 'herbst' ? 'laub' : this.mood.season === 'fruehling' ? 'bluete' : this.mood.season === 'sommer' ? 'blatt' : null;
    const rate = kind === 'laub' ? 0.9 : kind === 'bluete' ? 0.6 : kind === 'blatt' ? 0.12 : 0;
    if (Math.random() < rate * dt * 4) { const [tx, ty, ts] = TREES[Math.floor(Math.random() * TREES.length)]; this.particles.push({ x: tx + (Math.random() - 0.5) * ts * 0.9, y: ty - ts * (0.5 + Math.random() * 0.4), vy: 4 + Math.random() * 4, ph: Math.random() * 6, life: 0, ground: ty + Math.random() * 6, col: kind === 'laub' ? (Math.random() < 0.5 ? '#d9743a' : '#e8a24a') : kind === 'bluete' ? '#f3c3cc' : '#7fa652' }); }
    this.particles = this.particles.filter((p) => p.life < 14);
    for (const p of this.particles) {
      p.life += dt;
      if (p.y < p.ground) { p.y += p.vy * dt; p.x += (Math.sin(t / 900 + p.ph) * 6 + 3 * wind) * dt; }
      c.globalAlpha = p.life > 11 ? Math.max(0, (14 - p.life) / 3) : 1; c.fillStyle = p.col; c.fillRect(Math.round(p.x), Math.round(p.y), 1, 1); c.globalAlpha = 1;
    }
    // Vögel ab und zu
    if (!this.birds && t > this.nextBirds && (this.krieg || (!night && !['regen', 'sturm', 'gewitter', 'schneesturm'].includes(this.weather.kind)))) { this.birds = { t0: t, y: 110 + Math.random() * 120, n: this.krieg ? 6 + Math.floor(Math.random() * 5) : 3 + Math.floor(Math.random() * 4), dir: Math.random() < 0.5 ? 1 : -1, dur: 32000 + Math.random() * 14000 }; }
    if (this.birds) {
      const b = this.birds, ph = (t - b.t0) / b.dur;
      if (ph > 1) { this.birds = null; this.nextBirds = t + (this.krieg ? 9000 + Math.random() * 12000 : 40000 + Math.random() * 80000); }
      else for (let i = 0; i < b.n; i++) {
        const x = b.dir > 0 ? WX0 - 30 + ph * (WW + 60) - i * 9 : WX1 + 30 - ph * (WW + 60) + i * 9, y = b.y + (i % 2) * 5 + Math.sin(ph * 14 + i) * 2, f = Math.floor(t / 420 + i) % 2;
        c.fillStyle = 'rgba(35,35,48,.75)'; c.fillRect(x | 0, y | 0, 1, 1); c.fillRect((x - 1) | 0, (y - f) | 0, 1, 1); c.fillRect((x + 1) | 0, (y - f) | 0, 1, 1); c.fillRect((x - 2) | 0, (y - 1 + f) | 0, 1, 1); c.fillRect((x + 2) | 0, (y - 1 + f) | 0, 1, 1);
      }
    }
  }
  // Feuerkörbe: an den Toren und am Dorfplatz
  kriegFeuer() {
    if (this._kf && this._kfKey === this.mauer) return this._kf;
    const pts = umfassungPunkte(this.mauer), tore = []; let last = -99;
    pts.forEach((q, i) => { if (q.tor && !q.hinten && i - last > 12) { tore.push([Math.round(q[0]) + (tore.length % 2 ? 7 : -7), Math.round(q[1]) - 2]); last = i; } });
    this._kfKey = this.mauer; this._kf = [...tore.slice(0, 4), [Math.round(PLAZA.x - 26), Math.round(PLAZA.y + 2)], [Math.round(PLAZA.x + 26), Math.round(PLAZA.y + 4)]];
    return this._kf;
  }
  drawKrieg(c, t, dt) {
    // Bogenschützen auf der Mauer (nur mit Palisade oder Steinmauer) – dort, wo kein Haus davor steht
    if (this.mauer) {
      const stein = this.mauer === 'steinmauer';
      // Plätze einmal bestimmen: nur wo die Mauer wirklich gezeichnet ist und kein Haus davor steht
      const key = this.mauer + '|' + this.sprites.length + '|' + (this._bauKey || '');
      if (this._schuetzenKey !== key) {
        this._schuetzenKey = key; this._schuetzen = [];
        const vc = this.cv.village.getContext('2d', { willReadFrequently: true });
        umfassungPunkte(this.mauer).forEach((q, i) => {
          if (q.tor || q.wasser || i % 13 !== 5) return;
          const h = mauerHoehe(stein, q[1], i), x = Math.round(q[0]) + 1, y = Math.round(q[1]) - h;
          if (x < WX0 + 2 || x > WX1 - 2 || y < 2 || y > H + VH - 2) return;
          let da = 0; try { da = vc.getImageData(x + RAND, y + 1, 1, 1).data[3]; } catch { /* */ }
          if (!da) return;
          if (this.sprites.some((sp) => x >= sp.x && x <= sp.x + sp.w && y - 9 >= sp.y && y - 9 <= sp.y + sp.h && sp.y + sp.h > q[1])) return;
          this._schuetzen.push({ x, y, i, hinten: q.hinten });
        });
      }
      for (const { x, y, i, hinten } of this._schuetzen) {
        const q = { hinten };
        const ziel = ((t / 1000 + i * 0.37) % 6) < 1.2, dir = q.hinten ? -1 : 1;
        c.fillStyle = '#2e2a26'; c.fillRect(x - 1, y - 6, 3, 5);                 // Leib (dunkler Waffenrock)
        c.fillStyle = (i % 2) ? '#7a2e24' : '#3a4a6a'; c.fillRect(x - 1, y - 5, 3, 2);
        c.fillStyle = '#d8b090'; c.fillRect(x, y - 8, 1, 2);                    // Kopf
        c.fillStyle = '#5f6470'; c.fillRect(x - 1, y - 9, 3, 1);                // Helm
        const bx = x + (ziel ? 3 : 2) * (i % 2 ? 1 : -1);
        c.fillStyle = '#7a5634'; for (let k = 0; k < 7; k++) c.fillRect(bx + Math.round(Math.sin((k / 6) * Math.PI) * (ziel ? 2 : 1)) * (i % 2 ? 1 : -1), y - 10 + k, 1, 1);
        if (ziel) { c.fillStyle = '#d8d0bc'; c.fillRect(bx - (i % 2 ? 3 : -1), y - 7, 3, 1); }
        if (dir < 0) { c.fillStyle = 'rgba(20,16,12,.25)'; c.fillRect(x - 1, y - 9, 3, 8); }
      }
    }
    // Feuerkörbe mit flackernder Glut und Funken
    const night = this.mood.time === 'nacht' || this.mood.time === 'abend';
    for (const [fx, fy] of this.kriegFeuer()) {
      c.fillStyle = '#2a2420'; c.fillRect(fx - 3, fy - 4, 7, 2); c.fillRect(fx - 1, fy - 2, 1, 3); c.fillRect(fx + 2, fy - 2, 1, 3); c.fillRect(fx, fy - 2, 1, 2);
      for (let k = 0; k < 7; k++) { const fl = Math.sin(t / 90 + k * 1.7 + fx) * 0.5 + 0.5, hgt = 2 + Math.round(fl * 4); c.fillStyle = k % 3 ? '#ff9a3a' : '#ffd060'; c.fillRect(fx - 3 + k, fy - 4 - hgt, 1, hgt); }
      if (Math.random() < dt * (night ? 6 : 3)) (this.embers ||= []).push({ x: fx + (Math.random() - 0.5) * 4, y: fy - 8, vx: (Math.random() - 0.3) * 6, vy: -10 - Math.random() * 12, life: 0, max: 1.4 + Math.random() * 1.6 });
    }
    this.embers = (this.embers || []).filter((e) => (e.life += dt) < e.max);
    for (const e of this.embers) { e.x += (e.vx + 4 * (this.wind || 1)) * dt; e.y += e.vy * dt; c.globalAlpha = Math.max(0, 1 - e.life / e.max); c.fillStyle = e.life < 0.5 ? '#ffd060' : '#ff7a2a'; c.fillRect(Math.round(e.x), Math.round(e.y), 1, 1); }
    c.globalAlpha = 1;
  }
  drawSails(c, [hx, hy, len], t) {
    const wind = ['sturm', 'schneesturm'].includes(this.weather.kind) ? 2.6 : ['regen', 'gewitter'].includes(this.weather.kind) ? 1.8 : this.weather.kind === 'klar' ? 0.8 : 1.2, a0 = (t / 5200) * wind;
    const tone = (hx) => { const m = CORE.mul(CORE.hex(hx), CORE.add(CORE.AMB, CORE.sc(CORE.LIGHT, 0.75))); return `rgb(${Math.min(255, m[0] * 255) | 0},${Math.min(255, m[1] * 255) | 0},${Math.min(255, m[2] * 255) | 0})`; };
    const C1 = tone('#4a3424'), C2 = tone('#6b5038'), C3 = tone('#d8d0bc'), C4 = tone('#ece6d6');
    for (let b = 0; b < 4; b++) {
      const a = a0 + b * Math.PI / 2, dx = Math.cos(a), dy = Math.sin(a), px = -dy, py = dx;
      for (let k = 2; k <= len; k++) {
        const x = hx + dx * k, y = hy + dy * k * 0.9;
        c.fillStyle = C1; c.fillRect(Math.round(x), Math.round(y), 1, 1);
        if (k > len * 0.3) for (let w = 1; w <= 4; w++) { c.fillStyle = (k + w) % 5 === 0 ? C2 : (w > 2 ? C3 : C4); c.fillRect(Math.round(x + px * w), Math.round(y + py * w * 0.9), 1, 1); }
      }
    }
  }
  drawGlow(t) {
    const c = this.cv.glow.getContext('2d'), S2 = 2; c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, WW * 2, (H + OBEN_H) * 2); c.setTransform(1, 0, 0, 1, RAND * S2, OBEN_H * S2);
    const glow = (x, y, r, col, a) => { const g = c.createRadialGradient(x * S2, y * S2, 0, x * S2, y * S2, r * S2); g.addColorStop(0, `rgba(${col},${a})`); g.addColorStop(1, `rgba(${col},0)`); c.fillStyle = g; c.fillRect((x - r) * S2, (y - r) * S2, r * 2 * S2, r * 2 * S2); };
    const T = CORE.TIMES[this.mood.time], [sx, sy] = T.sun.map((v) => v * CORE.K);
    const wf = 1 - ({ klar: 0, wolkig: 0.5, regen: 0.85, nebel: 0.6, schnee: 0.6, gewitter: 0.95, sturm: 0.9, schneesturm: 0.95 }[this.weather.kind] || 0) * this.weather.mix;
    if (T.body === 'sun') { glow(sx, sy, 230, this.mood.time === 'abend' ? '255,190,130' : '255,240,210', (this.mood.time === 'mittag' ? 0.22 : 0.42) * wf);
      // Staub im Licht
      for (let i = 0; i < 26; i++) { const ph = ((t / 16000) + i / 26) % 1; const x = 260 + ((i * 53) % 520) - ph * 40, y = 220 + ((i * 97) % 250) - ph * 25; c.fillStyle = `rgba(255,240,200,${(0.4 * wf * Math.sin(ph * Math.PI)).toFixed(2)})`; c.fillRect(x * S2, y * S2, S2, S2); }
    } else glow(sx, sy, 80, '190,205,255', 0.35 * wf);
    if (this.mood.time === 'nacht' || this.mood.time === 'abend') for (const [lx, ly] of LANTERNS) glow(lx + 2, ly - 12, 16, '255,200,120', (this.mood.time === 'nacht' ? 0.6 : 0.3) + Math.sin(t / 700 + lx) * 0.04);
    if (this.mood.time === 'nacht' || this.mood.time === 'abend') for (const s of this.sprites) { for (const w of s.info.windows) glow(w[0], w[1], 12, '255,190,100', this.mood.time === 'nacht' ? 0.55 : 0.25); }
    if (this.krieg) for (const [fx, fy] of this.kriegFeuer()) glow(fx, fy - 6, 26, '255,140,60', (this.mood.time === 'nacht' || this.mood.time === 'abend' ? 0.75 : 0.35) + Math.sin(t / 160 + fx) * 0.08);
    for (const s of this.sprites) if (s.info.forge) glow(s.info.forge[0], s.info.forge[1], 14, '255,140,60', (this.mood.time === 'nacht' ? 0.7 : 0.35) + Math.sin(t / 380) * 0.08);
    if (this.mood.time === 'nacht' && this.mood.season !== 'winter') for (let i = 0; i < 16; i++) { const ph = ((t / 9000) + i / 16) % 1, a = Math.sin(ph * Math.PI); c.fillStyle = `rgba(210,255,150,${(a * 0.9).toFixed(2)})`; c.fillRect((300 + ((i * 71) % 420) + Math.sin(ph * 6 + i) * 6) * S2, (420 + ((i * 37) % 90) - a * 8) * S2, S2, S2); }
  }
  drawHeroFx(t) {
    // ruhiges Atmen: 6,4 s pro Atemzug (2,6 s ein, Rest aus)
    const cyc = 6400, ph = (t % cyc) / cyc, frame = ph > 0.08 && ph < 0.45 ? 1 : 0;
    if (this.poseDay && this.poseDay !== new Date().toDateString() && this.pal) { setMood(this.mood.time, this.mood.season); this.makeHeroFrames(); this.drawHero(frame, true); }
    this.drawHero(frame);
    const c = this.cv.heroFx.getContext('2d'); c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, HERO_TW, HERO_TH); c.setTransform(1, 0, 0, 1, HERO_OXL, 0);
    if (!this.heroFrames) return;
    const F = this.heroFrames[frame];
    if (F.pipe) {
      // Pfeife: Glut, dünner Rauchfaden, alle ~3 Atemzüge ein Zug mit Rauchwolke
      const [px, py] = F.pipe, breath = Math.floor(t / cyc), puff = breath % 3 === 0, inhale = puff && ph > 0.08 && ph < 0.45;
      c.fillStyle = inhale ? 'rgba(255,170,80,.95)' : 'rgba(255,120,50,.7)'; c.fillRect(Math.round(px), Math.round(py), 1, 1);
      for (let i = 0; i < 6; i++) { const q = ((t / 4200) + i / 6) % 1; c.fillStyle = `rgba(232,230,226,${(0.45 * (1 - q)).toFixed(2)})`; c.fillRect(Math.round(px + q * 6 + Math.sin(q * 5 + i) * 1.2), Math.round(py - 2 - q * 22), 1, 1); }
      if (puff && ph > 0.5) { const q = (ph - 0.5) / 0.5; for (let i = 0; i < 9; i++) { const k = q * (0.6 + i * 0.05); c.fillStyle = `rgba(236,234,230,${(0.6 * (1 - q)).toFixed(2)})`; const sz = k > 0.3 ? 2 : 1; c.fillRect(Math.round(px - 4 + k * 16 + Math.sin(i * 2 + k * 4) * 2), Math.round(py - 4 - k * 18 - i * 0.6), sz, sz); } }
    }
    if (F.fire) {
      // Lagerfeuer: Glut, flackernde Flammen, Funken, Rauch und warmes Licht
      const [fx, fy] = F.fire, night = this.mood.time === 'nacht' || this.mood.time === 'abend';
      const g = c.createRadialGradient(fx, fy - 6, 1, fx, fy - 6, night ? 60 : 34); g.addColorStop(0, `rgba(255,170,80,${night ? 0.32 : 0.16})`); g.addColorStop(1, 'rgba(255,140,60,0)'); c.fillStyle = g; c.fillRect(fx - 70, fy - 70, 140, 100);
      const cols = ['#fff2b0', '#ffd060', '#ff9a30', '#e05a20'];
      for (let i = 0; i < 26; i++) {
        const lane = (i % 7) - 3, life = ((t / (380 + (i % 5) * 70)) + i * 0.37) % 1, hgt = (1 - Math.abs(lane) / 4) * 15;
        const x = fx + lane * 1.6 + Math.sin(t / 120 + i) * (1 + life * 1.5), y = fy - 2 - life * hgt;
        c.fillStyle = cols[Math.min(3, Math.floor(life * 4 + Math.abs(lane) * 0.3))]; c.globalAlpha = 1 - life * 0.6; c.fillRect(Math.round(x), Math.round(y), life < 0.4 ? 2 : 1, life < 0.5 ? 2 : 1);
      }
      c.globalAlpha = 1;
      for (let i = 0; i < 5; i++) { const q = ((t / 1700) + i / 5) % 1; c.fillStyle = `rgba(255,${200 - q * 80 | 0},90,${(1 - q).toFixed(2)})`; c.fillRect(Math.round(fx + Math.sin(i * 3 + q * 6) * 5), Math.round(fy - 10 - q * 34), 1, 1); }
      for (let i = 0; i < 7; i++) { const q = ((t / 5200) + i / 7) % 1; c.fillStyle = `rgba(200,200,205,${(0.35 * (1 - q)).toFixed(2)})`; c.fillRect(Math.round(fx + q * 10 + Math.sin(q * 6 + i) * 2), Math.round(fy - 16 - q * 40), q > 0.4 ? 2 : 1, q > 0.4 ? 2 : 1); }
    }
  }
}

// Schwarzes Brett am Dorfplatz (klickbar: Neuigkeiten oder Quests)
// Tiefe eines Gebäudes = Standort seines Bauplatzes auf dem Boden (nicht die Bildunterkante – die hängt von Schatten und Form ab)
// Bodenlinie eines Gebäudes an Spalte x (vorderste Fußlinie aller Baukörper), null wenn dort kein Grundriss liegt
function boden(s, x) {
  let best = null;
  for (const f of s.fuss || []) {
    let y = null;
    if (x >= f.x - f.W2 && x <= f.x + f.W2) y = f.y;
    else if (x > f.x + f.W2 && x <= f.x + f.W2 + f.depth) y = f.y - (x - f.x - f.W2) * f.dd;
    if (y != null && (best == null || y > best)) best = y;
  }
  if (best == null && !(s.fuss && s.fuss.length)) { const p = PLOTS.find((q) => q.id === s.plotId); if (p && x >= s.x + s.w * 0.15 && x <= s.x + s.w * 0.85) best = p.y; }
  return best;
}
// >0: a steht vor b (später zeichnen), <0: b vor a, 0: berühren sich nicht / unklar
function vorne(a, b) {
  const x0 = Math.max(a.x, b.x), x1 = Math.min(a.x + a.w, b.x + b.w);
  if (x1 - x0 < 2 || a.y >= b.y + b.h || b.y >= a.y + a.h) return 0;
  const d = [];
  for (let x = x0; x < x1; x++) { const ya = boden(a, x), yb = boden(b, x); if (ya != null && yb != null) d.push(ya - yb); }
  if (d.length < 2) return 0;
  d.sort((p, q) => p - q); const m = d[d.length >> 1];
  return Math.abs(m) < 1 ? 0 : m;
}
// Zeichenreihenfolge: wer an gemeinsamen Spalten weiter unten fußt, kommt später; sonst nach Bauplatz-Tiefe
function nachBoden(list) {
  const n = list.length, vor = list.map(() => new Set()), grad = new Array(n).fill(0);
  for (let i = 0; i < n; i++) for (let j = i + 1; j < n; j++) { const v = vorne(list[i], list[j]); if (v > 0) { vor[j].add(i); } else if (v < 0) { vor[i].add(j); } }
  for (let i = 0; i < n; i++) for (const j of vor[i]) grad[j]++;
  const out = [], fertig = new Array(n).fill(false);
  while (out.length < n) {
    let k = -1;
    for (let i = 0; i < n; i++) if (!fertig[i] && grad[i] === 0 && (k < 0 || tiefeVon(list[i]) < tiefeVon(list[k]))) k = i;
    if (k < 0) for (let i = 0; i < n; i++) if (!fertig[i] && (k < 0 || tiefeVon(list[i]) < tiefeVon(list[k]))) k = i; // Kreis: nach Tiefe auflösen
    fertig[k] = true; out.push(list[k]); for (const j of vor[k]) grad[j]--;
  }
  return out;
}
function tiefeVon(s) { const p = PLOTS.find((q) => q.id === s.plotId); return p ? p.y : s.y + s.h; }
function zeichneBrett(c) {
  const s = depthScale(PLAZA.y), x0 = Math.round(PLAZA.x + 44 * s), y1 = Math.round(PLAZA.y + 4 * s);
  const w = Math.round(22 * s), h = Math.round(15 * s), post = Math.round(13 * s), x = x0, y = y1 - post - h;
  c.fillStyle = 'rgba(0,0,0,.25)'; c.fillRect(x - 1, y1 - 1, w + 4, 3);
  c.fillStyle = '#3a2618'; c.fillRect(x + 2, y + h - 2, 3, post + 2); c.fillRect(x + w - 5, y + h - 2, 3, post + 2);
  c.fillStyle = '#2a1a10'; c.fillRect(x - 1, y - 1, w + 2, h + 2);
  c.fillStyle = '#6b4a2e'; c.fillRect(x, y, w, h);
  c.fillStyle = '#5a3c24'; for (let i = 3; i < h; i += 4) c.fillRect(x, y + i, w, 1);
  c.fillStyle = '#3a2618'; c.fillRect(x - 2, y - 3, w + 4, 2);
  const zet = [[2, 2, 6, 6, '#efe3c2'], [9, 3, 5, 7, '#e6d6ae'], [15, 2, 5, 5, '#f2e8cc'], [4, 9, 7, 4, '#e9dcb8'], [13, 8, 6, 5, '#efe3c2']];
  for (const [zx, zy, zw, zh, col] of zet) { c.fillStyle = col; c.fillRect(x + Math.round(zx * s), y + Math.round(zy * s), Math.max(2, Math.round(zw * s)), Math.max(2, Math.round(zh * s))); c.fillStyle = '#b04a32'; c.fillRect(x + Math.round((zx + zw / 2) * s), y + Math.round(zy * s), 1, 1); }
  return { x, y: y - 3, w, h: h + post + 3 };
}
