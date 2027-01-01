import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { SUPABASE_URL, SUPABASE_ANON_KEY, PUSH_PUBLIC_KEY } from './config.js?v=8';
import { Scene } from './game/scene.js?v=65';
import { openCreator } from './game/creator.js?v=27';
import { buildTalk } from './game/dialog.js?v=11';
import { CHECKS, ATTRS, HERKUNFT, charAttrs, checkOdds, fertOdds, oddsWord } from './game/rules.js?v=2';
import { planFromLook, portraitSprite, RACES, PW, PH } from './game/chars.js?v=24';
import { gearFromInventory } from './game/hero.js?v=21';
import { landFor } from './game/lands.js?v=14';
import { setMood } from './game/core.js?v=3';
import { CATALOG, KATEGORIEN, STUFEN, summary } from './game/buildings.js?v=21';
import { wetterLaden, wetterDaten, wetterJetzt, wetterAb, naechsterSturm, wetterBild, szeneArt, grad, WETTER_NAME, ZONEN, STURM } from './game/wetter.js?v=2';
import { drawIcon } from './game/icons.js?v=7';
import { lehenBild } from './game/lehenbild.js?v=2';
import { SW, SH } from './game/chars.js?v=24';
import { hochzeitEinladung, hochzeitFeier } from './game/hochzeit.js?v=23';
import { naturBild, werkBild } from './game/fundbilder.js?v=1';
import { selbstAus } from './game/ausblenden.js?v=2';
import { openQuest, ortBildCanvas, dauerText } from './game/questui.js?v=52';
import { Weltkarte, reiseDaten, reiseZeichner, streckeMelden, SONDER_AKTION, SONDER_NAME, istQuestOrt } from './game/weltkarte.js?v=55';
let weltkarte = null;
import { koennenLaden } from './game/koennen.js?v=2';
import { playMinigame, erklaerungenZuruecksetzen } from './game/minigames.js?v=5';
import { playBattle } from './game/horde.js?v=39';
import { TEILE } from './game/einfuehrung.js?v=3';
import { iconURL } from './game/kampf_icons.js?v=4';
const KAMPF = () => `<img class="q-kicon" src="${iconURL('kampf')}" alt="">`;

const $ = (id) => document.getElementById(id);
const esc = (t) => String(t ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const db = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
// supabase-js schickt einen rpc-Aufruf erst ab, wenn jemand auf das Ergebnis wartet. Reine Speicher-Aufrufe
// („gelesen“, „schon gefragt“) gingen dadurch nie raus. So wird jeder Aufruf sofort und genau einmal gesendet.
{ const rpc0 = db.rpc.bind(db); db.rpc = (...args) => rpc0(...args).then((r) => r); }

/* ───────────── Anmeldung / Registrierung ───────────── */
let mode = 'login';
function setMode(next) {
  mode = next;
  $('tab-login').classList.toggle('active', mode === 'login');
  $('tab-register').classList.toggle('active', mode === 'register');
  $('name-label').hidden = mode !== 'register';
  $('character').required = mode === 'register';
  $('submit-btn').textContent = mode === 'login' ? 'Anmelden' : 'Registrieren';
  $('forgot-btn').hidden = mode !== 'login';
  $('password').autocomplete = mode === 'login' ? 'current-password' : 'new-password';
  showMsg('auth-msg', '');
}
function showMsg(id, text, type = '') { const el = $(id); el.textContent = text; el.className = 'msg ' + type; }
$('tab-login').onclick = () => setMode('login');
function setPwVisible(b, show) { const i = $(b.dataset.for); i.type = show ? 'text' : 'password'; b.textContent = show ? 'Verbergen' : 'Zeigen'; b.setAttribute('aria-pressed', String(show)); b.setAttribute('aria-label', show ? 'Passwort verbergen' : 'Passwort anzeigen'); b.title = b.getAttribute('aria-label'); }
document.querySelectorAll('.pw-toggle').forEach((b) => { b.onclick = () => { setPwVisible(b, $(b.dataset.for).type === 'password'); $(b.dataset.for).focus(); }; });
// Passwort vergessen: Mail mit Link zurück ins Spiel (?reset=1), dort neues Passwort festlegen
let recovering = /[?&]reset=1/.test(location.search);
$('forgot-btn').onclick = async () => {
  const email = $('email').value.trim();
  if (!email || !$('email').checkValidity()) { showMsg('auth-msg', 'Gib oben zuerst deine E-Mail-Adresse ein.', 'error'); $('email').focus(); return; }
  $('forgot-btn').disabled = true; showMsg('auth-msg', '…');
  try {
    const { error } = await db.auth.resetPasswordForEmail(email, { redirectTo: location.origin + location.pathname + '?reset=1' });
    if (error) throw error;
    showMsg('auth-msg', 'Falls es ein Konto mit dieser Adresse gibt, ist jetzt eine Mail mit einem Link unterwegs. Schau auch im Spam-Ordner nach.', 'ok');
  } catch (err) { showMsg('auth-msg', translateError(err), 'error'); } finally { $('forgot-btn').disabled = false; }
};
function showRecover() { db.auth.getUser?.().then(({ data }) => { if (data?.user?.email) $('recover-user').value = data.user.email; }).catch(() => {}); $('auth-screen').hidden = false; $('game').hidden = true; $('auth-form').hidden = true; document.querySelector('.tabs').hidden = true; $('recover-form').hidden = false; setTimeout(() => $('new-password').focus(), 50); }
$('recover-form').addEventListener('submit', async (e) => {
  e.preventDefault();
  const pw = $('new-password').value; $('recover-btn').disabled = true; showMsg('recover-msg', '…');
  try {
    const { error } = await db.auth.updateUser({ password: pw });
    if (error) throw error;
    showMsg('recover-msg', 'Gespeichert. Du wirst angemeldet …', 'ok');
    recovering = false; history.replaceState(null, '', location.pathname);
    $('new-password').value = ''; setPwVisible(document.querySelector('[data-for=new-password]'), false);
    setTimeout(() => { $('recover-form').hidden = true; $('auth-form').hidden = false; document.querySelector('.tabs').hidden = false; showMsg('recover-msg', ''); startGame(); }, 700);
  } catch (err) { showMsg('recover-msg', /session|jwt|expired/i.test(err?.message || '') ? 'Der Link ist abgelaufen. Fordere bitte einen neuen an.' : translateError(err), 'error'); } finally { $('recover-btn').disabled = false; }
});
$('tab-register').onclick = () => setMode('register');
$('auth-form').addEventListener('submit', async (e) => {
  e.preventDefault();
  const btn = $('submit-btn'); btn.disabled = true; showMsg('auth-msg', '…');
  try {
    const email = $('email').value.trim(), password = $('password').value;
    if (mode === 'register') {
      const name = $('character').value.trim();
      const { data: free, error: nameErr } = await db.rpc('character_name_available', { p_name: name });
      if (nameErr) throw nameErr;
      if (!free) { showMsg('auth-msg', 'Dieser Charaktername ist schon vergeben.', 'error'); return; }
      const { data, error } = await db.auth.signUp({ email, password, options: { data: { character_name: name } } });
      if (error) throw error;
      if (!data.session) showMsg('auth-msg', 'Fast geschafft: Bitte bestätige deine E-Mail und melde dich dann an.', 'ok');
    } else {
      const { error } = await db.auth.signInWithPassword({ email, password });
      if (error) throw error;
    }
  } catch (err) { showMsg('auth-msg', translateError(err), 'error'); } finally { btn.disabled = false; }
});
function translateError(err) {
  const m = (err && err.message) || String(err);
  if (/invalid login credentials/i.test(m)) return 'E-Mail oder Passwort falsch.';
  if (/already registered/i.test(m)) return 'Diese E-Mail ist schon registriert.';
  if (/password/i.test(m) && /characters/i.test(m)) return 'Passwort zu kurz (mind. 8 Zeichen).';
  if (/email not confirmed/i.test(m)) return 'Bitte bestätige zuerst deine E-Mail.';
  if (/rate limit/i.test(m)) return 'Zu viele Versuche. Warte kurz und probiere es erneut.';
  return 'Fehler: ' + m;
}

/* ───────────── Spiel-Oberfläche ───────────── */
const MENUS = [
  { id: 'dorf', name: 'Dorf', tip: 'Dorfverwaltung: wie es dem Dorf geht, Bauliste und Bauaufträge, Gäste einladen, Rat und Arbeitstag.' },
  { id: 'bewohner', name: 'Bewohner', tip: 'Deine Dorfbewohner, ihre Berufe und Beziehungen.' },
  { id: 'charakter', name: 'Charakter', tip: 'Dein Held: Aussehen, Fähigkeiten, Erfahrungen.' },
  { id: 'inventar', name: 'Inventar', tip: 'Ausrüstung und Gegenstände.' },
  { id: 'training', name: 'Üben', tip: 'Keine Lust auf Geschichten? Dein Charakter packt im Dorf mit an oder übt – bis zu 15 Stunden. So steigen deine Fertigkeiten.' },
  { id: 'quests', name: 'Quests', tip: 'Abenteuer: täglich Leicht, Mittel, Schwer – und dein eigenes, von der KI erzähltes Abenteuer.' },
  { id: 'quest', name: 'Tagebuch', tip: 'Dein Postfach: die Chronik des Mooslands, Neues zu dir, deinem Dorf, deiner Gilde und der Welt – dazu Gerüchte und Abmachungen.' },
  { id: 'karte', name: 'Karte', tip: 'Die Weltkarte mit allen Dörfern.' },
  { id: 'diplomatie', name: 'Diplomatie', tip: 'Menschen, Dörfer und Städte – wie sie zu dir stehen. Dazu die Rangliste der Dörfer.' },
  { id: 'gilde', name: 'Gilde', tip: 'Deine Gilde: Gefährten aus allen Dörfern, Ränge, Fertigkeiten und Aufträge – geheim oder offen.' },
];
const TIME_NAMES = { morgen: 'Morgen', mittag: 'Mittag', abend: 'Abend', nacht: 'Nacht' };
const SEASON_NAMES = { fruehling: 'Frühling', sommer: 'Sommer', herbst: 'Herbst', winter: 'Winter' };
const WEATHER_NAMES = { klar: 'Klar', wolkig: 'Wolkig', regen: 'Regen', nebel: 'Nebel', schnee: 'Schnee', gewitter: 'Gewitter', sturm: 'Sturm', schneesturm: 'Schneesturm', hitze: 'Hitze' };
let scene = null, active = 'dorf', village = null, weatherNow = 'klar', me = null;

function buildDock() {
  const dock = $('dock'); dock.innerHTML = '';
  for (const m of MENUS) {
    const b = document.createElement('button');
    b.type = 'button'; b.className = 'dock-btn' + (m.locked ? ' locked' : '') + (m.id === active ? ' active' : ''); b.dataset.menu = m.id;
    const cv = document.createElement('canvas'); drawIcon(cv, m.id, m.locked, 3);
    const label = document.createElement('span'); label.textContent = m.name;
    b.append(cv, label);
    if (m.id === 'quest') { const z = document.createElement('span'); z.className = 'dock-zahl'; z.id = 'post-zahl'; z.hidden = true; b.append(z); }
    b.onmouseenter = () => showTip(`<b>${m.name}</b><br>${m.tip}`, b);
    b.onmouseleave = hideTip;
    b.onclick = () => { if (!m.locked) openMenu(m.id); else showTip(`<b>${m.name}</b><br>${m.tip}`, b); };
    dock.append(b);
  }
}
function showTip(html, anchorOrPoint) {
  const t = $('tooltip'); selbstAus(t); t.innerHTML = html; t.hidden = false;
  let x, y;
  if (anchorOrPoint instanceof Element) { const r = anchorOrPoint.getBoundingClientRect(); x = r.left + r.width / 2 - t.offsetWidth / 2; y = r.top - t.offsetHeight - 10; }
  else { x = anchorOrPoint.x + 16; y = anchorOrPoint.y + 16; if (x + t.offsetWidth > innerWidth - 8) x = anchorOrPoint.x - t.offsetWidth - 12; if (y + t.offsetHeight > innerHeight - 90) y = anchorOrPoint.y - t.offsetHeight - 12; }
  t.style.left = Math.max(6, Math.min(innerWidth - t.offsetWidth - 6, x)) + 'px'; t.style.top = Math.max(6, y) + 'px';
}
function hideTip() { $('tooltip').hidden = true; }

function openMenu(id) {
  if (id === 'karte') { closePanel(); weltkarte ||= new Weltkarte({ db, aktion: karteAktion, kontext: karteKontext, onClose: () => document.querySelectorAll('.dock-btn').forEach((b) => b.classList.toggle('active', b.dataset.menu === active)) }); weltkarte.oeffnen(); document.querySelectorAll('.dock-btn').forEach((b) => b.classList.toggle('active', b.dataset.menu === 'karte')); return; }
  const same = id === active && !$('panel').hidden;
  active = id;
  document.querySelectorAll('.dock-btn').forEach((b) => b.classList.toggle('active', b.dataset.menu === id));
  $('banner-title').textContent = MENUS.find((m) => m.id === id).name;
  if (same) { closePanel(); return; }
  renderPanel(id);
}
function closePanel() { $('panel').hidden = true; document.body.classList.remove('panel-breit'); if (scene && scene.showPlots) scene.togglePlots(false); }
$('panel-close').onclick = closePanel;

const btn = (label, on, onclick) => { const b = document.createElement('button'); b.type = 'button'; b.className = 'px-btn' + (on ? ' on' : ''); b.textContent = label; b.onclick = onclick; return b; };
const h3 = (t) => { const e = document.createElement('h3'); e.textContent = t; return e; };
const p = (t, cls) => { const e = document.createElement('p'); e.textContent = t; if (cls) e.className = cls; return e; };
const ph = (html, cls) => { const e = document.createElement('p'); e.innerHTML = html; if (cls) e.className = cls; return e; };
const p_ = p;
const row = (...items) => { const e = document.createElement('div'); e.className = 'row'; e.append(...items); return e; };
// Überschrift eines Abschnitts, der anfangs zugeklappt ist (bis der Spieler ihn einmal öffnet)
const h3zu = (t) => { const e = h3(t); e.dataset.zu = '1'; return e; };

// ───────── Auf- und zuklappbare Abschnitte: Jede Überschrift im Menü klappt ihren Abschnitt,
// der Zustand wird je Spieler gemerkt (Datenbank, dazu ein Zwischenspeicher im Browser) ─────────
let klappUid = '', uiKlapp = {}, klappPuffer = {}, klappTimer = 0;
const klappLS = () => 'ms_klapp_' + (klappUid || 'x');
function klappLokal() { try { uiKlapp = JSON.parse(localStorage.getItem(klappLS()) || '{}') || {}; } catch { uiKlapp = {}; } }
async function klappLaden() {
  klappLokal(); koennenLaden(db);
  const { data } = await db.rpc('ui_zustand');
  if (data && typeof data === 'object' && data.klapp && typeof data.klapp === 'object') { uiKlapp = { ...data.klapp, ...klappPuffer }; try { localStorage.setItem(klappLS(), JSON.stringify(uiKlapp)); } catch { /* egal */ } }
}
function klappMerken(key, offen) {
  uiKlapp[key] = offen; klappPuffer[key] = offen;
  try { localStorage.setItem(klappLS(), JSON.stringify(uiKlapp)); } catch { /* egal */ }
  clearTimeout(klappTimer);
  klappTimer = setTimeout(() => { const w = klappPuffer; klappPuffer = {}; db.rpc('ui_klapp_setzen', { p_werte: w }); }, 700);
}
// Schlüssel: Menü · gewählter Reiter · Überschrift (ohne Zahlen, damit er stabil bleibt)
function klappKey(d) {
  const s = d.querySelector(':scope > summary'); if (!s) return null;
  const titel = (s.querySelector('h3')?.textContent || s.childNodes[0]?.textContent || s.textContent || '').replace(/\(.*?\)/g, '').replace(/\s[–—-]\s.*$/, '').replace(/\d+([.,]\d+)?/g, '#').replace(/\s+/g, ' ').trim().slice(0, 60);
  if (!titel) return null;
  const reiter = [...$('panel-body').querySelectorAll('[class*="tabs"] button.on')].map((b) => b.textContent.trim()).join('/');
  return `${active}|${reiter}|${titel}`.slice(0, 120);
}
function klappAnwenden(d) {
  if (d.dataset.kk) return; const key = klappKey(d); if (!key) return;
  d.dataset.kk = key; d._standard = d.open;
  if (key in uiKlapp) d.open = !!uiKlapp[key];
  d.addEventListener('toggle', () => { const vorher = key in uiKlapp ? uiKlapp[key] : d._standard; if (d.open !== vorher) klappMerken(key, d.open); });
}
const istKlappGrenze = (n) => n.nodeType === 1 && (n.tagName === 'H3' || (n.tagName === 'DETAILS' && n.classList.contains('klapp')) || n.classList.contains('klapp-ende'));
function klappAbschnitte(root) {
  for (const h of root.querySelectorAll('h3')) {
    if (h.closest('summary') || h.closest('.no-klapp') || h.dataset.nk || /kopf/.test(h.parentElement?.className || '')) continue;
    const par = h.parentElement, disp = getComputedStyle(par).display;
    if (disp.includes('grid') || disp.includes('flex')) { h.dataset.nk = '1'; continue; }
    const d = document.createElement('details'); d.className = 'klapp'; d.open = !h.dataset.zu;
    const s = document.createElement('summary'); h.before(d); s.append(h); d.append(s);
    const body = document.createElement('div'); body.className = 'klapp-inhalt'; d.append(body);
    let n = d.nextSibling; while (n && !istKlappGrenze(n)) { const nx = n.nextSibling; body.append(n); n = nx; }
  }
  // Was später hinter einen Abschnitt gehängt wird (nachgeladen), gehört noch zu ihm
  for (const d of root.querySelectorAll('details.klapp')) {
    const body = d.querySelector(':scope > .klapp-inhalt'); if (!body) continue;
    let n = d.nextSibling; while (n && !istKlappGrenze(n)) { const nx = n.nextSibling; body.append(n); n = nx; }
  }
  for (const d of root.querySelectorAll('details')) klappAnwenden(d);
}
{ let geplant = false; new MutationObserver(() => { if (geplant) return; geplant = true; requestAnimationFrame(() => { geplant = false; if (active !== 'quests') klappAbschnitte($('panel-body')); }); }).observe($('panel-body'), { childList: true, subtree: true }); }

function renderPanel(id) {
  const body = $('panel-body'); body.innerHTML = '';
  $('panel').classList.toggle('breit', id === 'quests');
  document.body.classList.toggle('panel-breit', id === 'quests');
  $('panel-title').textContent = MENUS.find((m) => m.id === id).name;
  if (id === 'dorf') {
    renderDorf(body);
  } else if (id === 'diplomatie') {
    renderDiplomatie(body);
  } else if (id === 'karte') {
    body.append(p('Die große Weltkarte folgt. Bisher bekannte Dörfer:', 'muted'));
    const ul = document.createElement('ul'); ul.className = 'chiefs'; body.append(ul);
    db.rpc('get_world_map').then(({ data, error }) => {
      if (error) { ul.append(p('Konnte die Karte nicht laden.', 'error')); return; }
      for (const v of data || []) {
        const li = document.createElement('li');
        const a = document.createElement('span'); a.textContent = v.character_name + (v.is_me ? ' (du)' : ''); if (v.is_me) a.className = 'me';
        const b = document.createElement('span'); b.className = 'muted'; b.textContent = `${v.village_name} · (${v.x} | ${v.y})`;
        li.append(a, b); ul.append(li);
      }
    });
  } else if (id === 'charakter') {
    if (me && me.look) {
      const cv = document.createElement('canvas'); cv.className = 'portrait'; cv.width = PW; cv.height = PH;
      setMood('mittag', 'sommer'); cv.getContext('2d').putImageData(new ImageData(portraitSprite(planFromLook(me.look, me.name)).data, PW, PH), 0, 0); scene?.restoreMood();
      const r = RACES[me.look.race];
      const wrap = document.createElement('div'); wrap.className = 'charbox'; const t = document.createElement('div');
      const hk = HERKUNFT[me.herkunft || me.look.herkunft || 'waldlaeufer'];
      t.innerHTML = `<b>${esc(me.name)}</b><br>${esc(r.name)} · ${me.beruf ? `<b>${esc(me.beruf)}</b>` : '<i>noch ohne Beruf</i>'}<br><span class="small muted">Herkunft: ${esc(hk.name)} – ${esc(hk.desc)}</span>`;
      wrap.append(cv, t); body.append(wrap);
      const bb = document.createElement('div'); bb.className = 'beruf-box'; body.append(bb); berufBox(bb);
      body.append(p('Würfe in Gesprächen und Abenteuern hängen von deinen Fertigkeiten ab: je Stufe +1, im eigenen Beruf +2. Fertigkeiten steigen durch Üben, Abenteuer, Gilde und Kämpfe.', 'muted small'));
      const fb = document.createElement('div'); body.append(fb);
      const rb = document.createElement('div'); rb.className = 'ruhm-box'; fb.before(rb); ruhmBox(rb);
      const ob = document.createElement('div'); ob.className = 'orden-box'; fb.before(ob); ordenBox(ob);
      db.rpc('beschaeftigung_status').then(({ data }) => { if (data) fb.append(fertigkeitenListe(data.fertigkeiten || {}, data.segen)); });
    }
    body.append(row(btn('Aussehen ändern', false, () => showCreator(false))));
  } else if (id === 'gilde') {
    renderGilde(body);
  } else if (id === 'training') {
    renderBeschaeftigung(body);
  } else if (id === 'quests') {
    renderQuests(body);
  } else if (id === 'quest') {
    renderPostfach(body);
  } else if (id === 'bewohner') {
    const all = scene ? scene.village.info() : [], info = all.filter((r) => !r.person?.namenlos), viele = all.filter((r) => r.person?.namenlos);
    body.append(p(all.length ? `${all.length === 1 ? 'Eine Person lebt' : all.length + ' Leute leben'} in deinem Dorf. ${info.length === 1 ? 'Eine Person kennst' : info.length + ' kennst'} du mit Namen – mit ihnen kannst du reden, Freundschaft schließen und auf Reisen gehen.` : 'Noch wohnt niemand hier.', 'muted small'));
    const ul = document.createElement('ul'); ul.className = 'residents'; body.append(ul);
    if (viele.length) {
      const jobs = {}; for (const r of viele) jobs[r.job] = (jobs[r.job] || 0) + 1;
      const krank = viele.filter((r) => r.person?.zustand && r.person.zustand !== 'gesund').length;
      const lp = p('', 'small'); lp.innerHTML = Object.entries(jobs).map(([j, n]) => `<span data-job="${esc(j)}">${n > 1 ? `${n}× ${esc(j)}` : esc(j)}</span>`).join(', ') + '.' + (krank ? ` ${krank === 1 ? 'Eine Person ist' : krank + ' sind'} gerade krank oder verletzt.` : '');
      body.append(h3('Die Leute im Dorf'), lp);
    }
    for (const r of info) {
      const li = document.createElement('li');
      const cv = document.createElement('canvas'); cv.width = SW; cv.height = SH; if (r.cv) cv.getContext('2d').drawImage(r.cv, 4 * SW, 0, SW, SH, 0, 0, SW, SH);
      const t = document.createElement('div');
      t.innerHTML = `<b>${esc(r.name)}</b> <span class="muted">· <span data-job="${esc(r.job)}">${esc(r.job)}</span></span>${r.nebenberufe?.length ? `<br><span class="small muted">kann auch: ${r.nebenberufe.map((nb) => `<span data-job="${esc(nb)}" data-neben="1">${esc(nb)}</span>`).join(', ')}</span>` : ''}<br><span class="small">wirkt ${esc(r.stimmung)} · ${esc(r.activity)}</span><br><span class="small muted">${r.erinnerung ? 'Erinnert sich: ' + esc(r.erinnerung) : 'Noch keine gemeinsamen Erlebnisse.'}</span>`;
      li.append(cv, t); ul.append(li);
    }
    berufTipps(body); body.append(p('Tipp: Fahr mit der Maus über einen Beruf (oder tipp ihn an), um zu sehen, in welchem Gebäude er wirkt und ob es schon steht.', 'small muted'));
  } else if (id === 'inventar') {
    renderInventory(body);
  }
  $('panel').hidden = false;
}
/* ───────────── Berufe: wo sie wirken (Tooltip) ───────────── */
let berufCache = null;
async function berufDaten() { if (!berufCache) { const { data } = await db.rpc('beruf_hilfe'); berufCache = Object.fromEntries((data || []).map((b) => [b.job, b])); setTimeout(() => { berufCache = null; }, 120000); } return berufCache; }
const RES_WIRK = { nahrung: 'Nahrung', holz: 'Holz', stein: 'Stein', waren: 'Waren', stimmung: 'Stimmung', schutz: 'Schutz', gesundheit: 'Gesundheit', wissen: 'Wissen' };
function berufHtml(job, b, nebenberuf, gast) {
  if (!b) return `<b>${esc(job)}</b><br><span class="small">Kein fester Arbeitsplatz – hilft dort aus, wo gerade jemand fehlt.</span>`;
  const wirkt = RES_WIRK[b.res] || b.res || '';
  let h = `<b>${esc(job)}</b>${wirkt ? ` <span class="small">· bringt ${esc(wirkt)}${b.saison ? ' (je nach Jahreszeit)' : ''}</span>` : ''}<br>`;
  if (!b.gebaeude) h += '<span class="small">Braucht kein eigenes Gebäude – wirkt im ganzen Dorf.</span>';
  else if (b.im_dorf) h += `<span class="small">Wirkt in: <b>${esc(b.gebaeude_name || b.gebaeude)}</b> ✓ steht in deinem Dorf – ${gast ? (nebenberuf ? 'könnte dort einspringen' : 'würde dort sofort voll mitarbeiten') : nebenberuf ? 'könnte dort einspringen' : 'kann dort voll arbeiten'}.</span>`;
  else h += `<span class="small">Wirkt in: <b>${esc(b.gebaeude_name || b.gebaeude)}</b> ✗ noch nicht gebaut – ${gast ? 'würde erst etwas bringen, wenn es steht' : nebenberuf ? 'bringt erst etwas, wenn es steht' : 'hilft bis dahin nur anderswo aus'}.</span>`;
  if (b.bewohner || b.kann_auch) h += `<br><span class="small muted">Im Dorf: ${b.bewohner || 0}× als Beruf${b.kann_auch ? `, ${b.kann_auch}× als Nebenberuf` : ''}</span>`;
  return h;
}
// Alle Elemente mit data-job bekommen den Tooltip (Maus) bzw. zeigen ihn beim Antippen
function berufTipps(root) {
  for (const el of root.querySelectorAll('[data-job]')) {
    if (el.dataset.tipp) continue; el.dataset.tipp = '1'; el.classList.add('beruf-tipp');
    const zeig = async (e) => { e?.stopPropagation?.(); const d = await berufDaten(); showTip(berufHtml(el.dataset.job, d[el.dataset.job], el.dataset.neben === '1', el.dataset.gast === '1'), el); };
    el.addEventListener('mouseenter', zeig); el.addEventListener('click', zeig);
  }
}
/* ───────────── Dorf: Ampeln statt Zahlen ───────────── */
const SEASON_DE = { fruehling: 'Frühling', sommer: 'Sommer', herbst: 'Herbst', winter: 'Winter' };
const stufeWort = (l) => (l >= 6 ? 'prächtig ausgebaut' : l >= 4 ? 'aus Stein' : l === 3 ? 'gut ausgebaut' : l === 2 ? 'ausgebaut' : 'einfach');
const groß = (t) => (t ? t.charAt(0).toUpperCase() + t.slice(1) : '');
const nom = (dat) => (dat || '').replace(/^einen /, 'ein ');
const liste = (a) => (a && a.length ? (a.length === 1 ? a[0] : a.slice(0, -1).join(', ') + ' und ' + a[a.length - 1]) : '');
function agoText(iso) {
  const d = new Date(iso), now = new Date(), day = (x) => new Date(x.getFullYear(), x.getMonth(), x.getDate()).getTime(), diff = Math.round((day(now) - day(d)) / 86400000);
  if (now - d < 3600000) return 'gerade eben';
  if (diff === 0) return 'heute'; if (diff === 1) return 'gestern'; if (diff === 2) return 'vorgestern';
  return 'am ' + d.toLocaleDateString('de-DE', { weekday: 'long' });
}
function toast(html, ms = 6000) {
  let t = $('toast'); if (!t) { t = document.createElement('div'); t.id = 'toast'; t.className = 'toast ui'; document.body.append(t); t.onclick = () => { t.hidden = true; }; }
  t.innerHTML = html; t.hidden = false; t.classList.remove('blendet-aus'); clearTimeout(t._tm); t._tm = setTimeout(() => { t.classList.add('blendet-aus'); t._tm = setTimeout(() => { t.hidden = true; t.classList.remove('blendet-aus'); }, 700); }, ms);
}
// „Mit anpacken“ führt direkt zur Baustellen-Arbeit unter Üben (dort zählt jede Stunde wie drei Stunden Dorfarbeit)
let uebenFokus = null;
async function mithelfen() {
  if (!imDorf()) return;
  uebenFokus = 'bau'; openMenu('training');
}
async function showVorschlaege(box) {
  if (!imDorf()) return;
  box.innerHTML = '<p class="muted small">Der Dorfrat überlegt …</p>';
  const { data, error } = await db.rpc('dorf_vorschlaege');
  if (error) { box.innerHTML = `<p class="error">${esc(error.message)}</p>`; return; }
  box.innerHTML = '';
  box.append(p(amt?.amt?.ich ? 'Was soll als Nächstes gebaut werden? Als Dorfmeister bestimmst du es – einmal am Tag.' : 'Was sollte als Nächstes entstehen? Einmal am Tag kannst du etwas vorschlagen – gehört wirst du erst, wenn man dich schätzt.', 'small muted'));
  for (const v of data || []) {
    const it = document.createElement('div'); it.className = 'bitem';
    const t = document.createElement('div'); t.innerHTML = `<b>${esc(v.art === 'ausbau' ? v.name + ' ausbauen' : v.name)}</b><br><span class="small muted">${esc(v.grund)}</span>`;
    const b = btn(amt?.amt?.ich ? 'Anordnen' : 'Vorschlagen', false, async () => {
      const r = await db.rpc('dorf_vorschlagen', { p_gebaeude: v.gebaeude });
      if (r.error) return toast(esc(r.error.message));
      toast(r.data.ok ? esc(r.data.text) : r.data.grund === 'schon_heute' ? 'Du hast heute schon etwas vorgeschlagen.' : 'Das geht gerade nicht.');
      await loadVillageState();
    });
    it.append(t, b); box.append(it);
  }
  if (!(data || []).length) box.append(p('Gerade gibt es nichts, was der Dorfrat bauen könnte.', 'small muted'));
}
const FOKUS = { ausgewogen: ['Ausgewogen', 'Kein besonderer Schwerpunkt.'], nahrung: ['Nahrung', 'Felder, Jagd und Vorräte zuerst (+25 %).'], baustoffe: ['Holz & Stein', 'Mehr Baumaterial für schnellere Bauten (+20 %).'], handwerk: ['Handwerk', 'Werkstätten arbeiten mehr Waren (+30 %).'], wachstum: ['Wachstum', 'Mehr Bittsteller und Zuzug.'] };
function renderFuehrung(body) {
  const A = amt; if (!A) return;
  const box = document.createElement('div'); box.className = 'fuehrung';
  if (A.amt.ich) {
    box.innerHTML = `<div class="fh-kopf"><span class="amt-label">Dorfmeister</span><b>Du führst das Dorf</b><span class="small">Volle Kraft · ${esc(A.amt.gunst)}</span></div>`;
    box.append(h3('Schwerpunkt der Ratssitzung'));
    const r = document.createElement('div'); r.className = 'row fokus-row';
    for (const [k, [n, d]] of Object.entries(FOKUS)) { const b = btn(n, A.amt.fokus === k, async () => { const { data, error } = await db.rpc('amt_fokus', { p_fokus: k }); if (error || !data?.ok) return toast(esc(error?.message || data?.grund)); await loadAmt(false); renderPanel('dorf'); }); b.title = d; r.append(b); }
    box.append(r, p(FOKUS[A.amt.fokus]?.[1] || '', 'small muted'));
    if (A.offen.length) box.append(p(`Am Brett ${A.offen.length === 1 ? 'wartet ein Aushang' : `warten ${A.offen.length} Aushänge`} auf deine Entscheidung.`, 'small fh-warn'), row(btn('Zum Brett', true, () => openMenu('quests'))));
    const rt = btn('Amt niederlegen', false, () => {
      rt.remove(); const msg = p('Wirklich? Dann führt der Vorsteher das Dorf wieder – nur mit halber Kraft. Erneut antreten kannst du frühestens in drei Tagen.', 'small');
      box.append(msg, row(btn('Ja, niederlegen', false, async () => { await db.rpc('amt_ruecktritt'); await loadAmt(false); renderPanel('dorf'); }), btn('Doch nicht', true, () => renderPanel('dorf'))));
    });
    box.append(row(rt));
  } else {
    box.innerHTML = `<div class="fh-kopf"><span class="amt-label">Vorsteher</span><b>${esc(A.amt.vorsteher || 'Ein Bewohner')} führt das Dorf</b><span class="small">Nur halbe Kraft, bis ein Dorfmeister gewählt ist.</span></div>`;
    box.append(ansehenBar(A.ansehen));
    box.append(p(A.chronik ? `Hauptquest: Kapitel ${A.chronik.kapitel} – ${A.chronik.titel}` : '', 'small'), row(btn('Zum Brett', false, () => openMenu('quests'))));
  }
  body.append(box);
}
// Dorfverwaltung: Reiter Übersicht · Bauen · Bewohner · Rat
let dorfReiter = 'uebersicht', dorfZeig = () => {}, dorfLagerBox = null, lehenBekannt = false;
const dorfLagerNeu = (d) => { if (dorfLagerBox?.isConnected) dorfLagerBox.replaceChildren(resLager(d)); };
function renderDorf(body) {
  const meister = !!amt?.amt?.ich;
  const kopf = document.createElement('div'); kopf.className = 'dorf-kopf';
  kopf.innerHTML = `<b>${esc(village ? village.village_name : 'Dein Dorf')}</b><span>${meister ? 'Du bist Dorfmeister' : amt?.amt?.vorsteher ? esc(amt.amt.vorsteher) + ' führt das Dorf' : ''}</span>`;
  body.append(kopf);
  const tabs = document.createElement('div'); tabs.className = 'dorf-tabs2'; body.append(tabs);
  // Das Lager steht in allen Reitern gleich oben
  dorfLagerBox = document.createElement('div'); dorfLagerBox.className = 'dorf-lager'; body.append(dorfLagerBox);
  db.rpc('dorf_bauliste').then(({ data }) => { if (data) dorfLagerNeu(data); });
  const inhalt = document.createElement('div'); body.append(inhalt);
  const R = [['uebersicht', 'Übersicht', 'dorf', 'Wie es dem Dorf geht und was du gerade tun kannst.'],
    ['bauen', 'Bauen', 'bauen', meister ? 'Lager, Bauliste und neue Bauaufträge – du bestimmst, was entsteht.' : 'Lager, was gebaut wird und was du vorschlagen kannst.'],
    ['bewohner', 'Bewohner', 'bewohner', 'Wer hier lebt, wer gebraucht wird, Gäste einladen und Leute anwerben.'],
    ['rat', meister ? 'Rat' : 'Führung', 'rat', meister ? 'Schwerpunkt, Arbeitstag und Aushänge – deine Werkzeuge als Dorfmeister.' : 'Wer das Dorf führt und wie du selbst Dorfmeister wirst.']];
  dorfZeig = (id) => {
    dorfReiter = id; tabs.querySelectorAll('button').forEach((b) => b.classList.toggle('on', b.dataset.r === id)); inhalt.innerHTML = '';
    if (id === 'bauen') renderBauen(inhalt); else if (id === 'bewohner') renderBewohner(inhalt); else if (id === 'rat') renderRat(inhalt); else if (id === 'lehen') renderLehenReiter(inhalt); else renderDorfUebersicht(inhalt);
  };
  const reiterKnopf = ([id, name, ic, tip]) => {
    const b = document.createElement('button'); b.type = 'button'; b.dataset.r = id; b.className = 'dorf-tab'; b.title = tip;
    const cv = document.createElement('canvas'); drawIcon(cv, ic, false, 2); b.append(cv, Object.assign(document.createElement('span'), { textContent: name }));
    b.onclick = () => dorfZeig(id); tabs.append(b); return b;
  };
  for (const r of R) reiterKnopf(r);
  // Reiter „Lehen“ nur für Lehnsherren
  const lehenTab = (an) => { if (an && !tabs.querySelector('[data-r="lehen"]')) reiterKnopf(['lehen', 'Lehen', 'lehen', 'Deine Lehen: wie es ihnen geht, Leitlinie und Statthalter, Anliegen.']).classList.toggle('on', dorfReiter === 'lehen'); };
  lehenTab(lehenBekannt);
  if (dorfReiter === 'lehen' && !lehenBekannt) dorfReiter = 'uebersicht';
  dorfZeig(dorfReiter);
  Promise.all([db.rpc('lehen_uebersicht'), bauauftragInfo()]).then(([{ data }, bau]) => { lehenBekannt = !!data?.lehen?.length || !!bau?.orte?.length; if (tabs.isConnected) lehenTab(lehenBekannt); });
}
const RES_NAME = { holz: 'Holz', stein: 'Stein', waren: 'Waren', nahrung: 'Nahrung' };
const RES_ICON = { nahrung: '🌾', holz: '🌲', stein: '🪨', waren: '🛠️' };
const resMit = (k) => `${RES_ICON[k] || ''} ${RES_NAME[k] || k}`.trim();
// Lager eines Dorfs – in allen Dorfansichten gleich (Übersicht, Bauen)
function resLager(d) {
  const lager = document.createElement('div'); lager.className = 'ue-lager';
  for (const k of ['holz', 'stein', 'waren', 'nahrung']) {
    const v = d.res?.[k] || 0, cap = d.cap?.[k] || 1, t = d.pro_tag?.[k] || 0;
    const c = document.createElement('div'); c.className = 'ue-res';
    c.title = k === 'nahrung' || k === 'holz' ? 'Am Tag, unterm Strich: was nach Essen, Heizen und Bauen übrig bleibt' : 'Am Tag, unterm Strich';
    c.innerHTML = `<span><i class="res-ic">${RES_ICON[k]}</i>${RES_NAME[k]}</span><b>${Math.floor(v)}<small> / ${cap}</small></b><div class="bar"><span style="width:${Math.min(100, (v / cap) * 100)}%"></span></div><em class="${t < 0 ? 'bad' : 'ok'}">${t > 0 ? '+' : t < 0 ? '−' : '±'}${String(Math.abs(t)).replace('.', ',')}<span class="am-tag"> am Tag</span><span class="pro-tag">/Tag</span></em>`;
    lager.append(c);
  }
  return lager;
}
const kostenText = (k, fehlt) => Object.entries(k || {}).map(([r, v]) => `${v} ${RES_NAME[r] || r}${fehlt?.[r] ? ` (fehlt ${fehlt[r]})` : ''}`).join(', ');
const etaText = (h) => (h == null ? 'kommt so kaum zusammen – Material besorgen' : h <= 0 ? 'Material liegt bereit' : h < 24 ? `Material in etwa ${Math.max(1, Math.round(h))} Std. zusammen` : `Material in etwa ${Math.round(h / 24)} Tagen zusammen`);
const PLAN_PHASE = { 1: 'Grundversorgung', 2: 'Handwerk und Baustoffe', 3: 'Wachstum', 4: 'Festigung', 5: 'Blüte' };
// Der ganze Bauplan zum Aufklappen: was erledigt ist, was als Nächstes kommt
function bauplanUebersicht(plan) {
  const fertig = plan.filter((s) => s.erledigt).length, naechster = plan.find((s) => !s.erledigt);
  const d = document.createElement('details'); d.className = 'kat bauplan';
  d.innerHTML = `<summary>Der Bauplan <span class="small muted">– ${fertig} von ${plan.length} Schritten erledigt${naechster ? ' · Phase ' + naechster.phase + ': ' + esc(PLAN_PHASE[naechster.phase]) : ''}</span></summary>`;
  d.append(p('Eine bewährte Reihenfolge für ein starkes Dorf. Dörfer ohne Dorfmeister bauen ganz langsam in genau dieser Reihenfolge. Ist ein Schritt gerade nicht möglich (Lager zu klein, kein Bauplatz), kommt der nächste an die Reihe.', 'small muted'));
  for (const ph of [1, 2, 3, 4, 5]) {
    const st = plan.filter((s) => s.phase === ph); if (!st.length) continue;
    const g = document.createElement('div'); g.className = 'bp-phase';
    g.innerHTML = `<b class="small">Phase ${ph}: ${esc(PLAN_PHASE[ph])}</b><ol class="bp-liste">${st.map((s) => `<li class="${s.erledigt ? 'ok' : s === naechster ? 'jetzt' : ''}" value="${s.nr}" title="${esc(s.grund)}">${s.erledigt ? '✓ ' : s === naechster ? '➜ ' : ''}${esc(s.name)}${s.anzahl > 1 ? ' Nr. ' + s.anzahl : ''}${s.stufe > 1 ? ' auf Stufe ' + s.stufe : ''}</li>`).join('')}</ol>`;
    d.append(g);
  }
  return d;
}
async function renderBauen(box) {
  box.append(p('…', 'small muted'));
  const { data: d, error } = await db.rpc('dorf_bauliste');
  box.innerHTML = ''; if (error || !d) { box.append(p(error?.message || 'Gerade nicht erreichbar.', 'error')); return; }
  const neu = () => { box.innerHTML = ''; renderBauen(box); loadVillageState(); };
  const tu = async (fn, args) => { const { data: r, error: e } = await db.rpc(fn, args); if (e) { toast(esc(e.message), 6000); return null; } if (r?.text) toast(esc(r.text), 7000); neu(); return r; };
  // Lager
  dorfLagerNeu(d);
  // Versorgung: warum etwas steigt oder sinkt
  const vs = document.createElement('div'); vs.className = 'bau-versorgung small';
  const jzName = { winter: 'Im Winter', fruehling: 'Im Frühling', sommer: 'Im Sommer', herbst: 'Im Herbst' }[d.jahreszeit] || 'Gerade';
  const ausN = Math.round((d.aushilfe?.nahrung || 0) * 24), ausH = Math.round((d.aushilfe?.holz || 0) * 24);
  const netN = d.pro_tag?.nahrung || 0, erzeugtN = Math.max(0, Math.round(netN + (d.essen_tag || 0))), vorrat = Math.floor(d.res?.nahrung || 0);
  let vt = `${jzName} essen ${d.bewohner} Leute etwa ${d.essen_tag} Nahrung am Tag${d.heizen_tag ? ` und verheizen ${String(d.heizen_tag).replace('.', ',')} Holz` : ''}. Erzeugt werden gerade etwa ${erzeugtN} Nahrung am Tag – `
    + (netN > 0 ? `unterm Strich bleiben ${String(netN).replace('.', ',')} übrig, die Nahrung im Lager wächst.` : netN < 0 ? `unterm Strich fehlen ${String(-netN).replace('.', ',')} am Tag${vorrat > 0 ? `, in etwa ${Math.max(1, Math.round(vorrat / -netN))} ${Math.round(vorrat / -netN) === 1 ? 'Tag' : 'Tagen'} sind die Vorräte aufgebraucht` : ''}.` : 'es reicht gerade so.');
  if (ausN || ausH) vt += ` Reicht das nicht, packen alle mit an – Beeren, Fallen, Eisfischen, Reisig (${[ausN ? '+' + ausN + ' Nahrung' : '', ausH ? '+' + ausH + ' Holz' : ''].filter(Boolean).join(', ')} am Tag). Das deckt die Grundversorgung, bremst aber den Bau etwas.`;
  vs.append(p(vt, 'small muted'));
  const nb = Object.entries(d.neben || {}).filter(([k, v]) => RES_NAME[k] && v * 24 >= 0.5).map(([k, v]) => '+' + String(Math.round(v * 24 * 10) / 10).replace('.', ',') + ' ' + RES_NAME[k]);
  if (nb.length) vs.append(p(`Jeder Bewohner hat einen Hauptberuf und drei Nebenberufe. Was knapp ist, darin helfen die Leute nebenbei mehr mit – zusammen gerade ${nb.join(', ')} am Tag.`, 'small muted'));
  for (const h of d.helfer || []) vs.append(p(`${h.name} (${h.beruf}) hat keine eigene Werkstatt und hilft solange in der ${h.hilft} aus.`, 'small muted'));
  if (d.eigene?.ertrag && Object.keys(d.eigene.ertrag).length) vs.append(p(`Deine Arbeit „${d.eigene.name}“ bringt zum Feierabend gegen ${clock(d.eigene.bis)} Uhr ${Object.entries(d.eigene.ertrag).map(([k, v]) => '+' + v + ' ' + RES_NAME[k]).join(', ')} ins Lager – das steht noch nicht in „am Tag“.`, 'small ok'));
  box.append(vs);
  // Im Bau
  box.append(h3('Gerade im Bau'));
  if (d.bau) {
    const b = document.createElement('div'); b.className = 'bau-box';
    const eta = d.bau.eta || {}, hl = eta.helfer || [], ich = hl.find((x) => x.ich);
    b.innerHTML = `<b>${esc(d.bau.art === 'ausbau' ? d.bau.name + ' wird ausgebaut (Stufe ' + d.bau.stufe + ')' : d.bau.name)}</b><div class="bar"><span style="width:${Math.round(d.bau.fortschritt * 100)}%"></span></div><span class="small ${hl.length ? 'ok' : ''}">Mit aktueller Arbeitslast fertig ${esc(fertigUm(d.bau.fertig_etwa))}.</span>`;
    if (hl.length) {
      b.append(p(`Es packen mit an: ${hl.map((x) => `${x.ich ? 'du' : x.name} bis ${clock(x.bis)} Uhr (+${String(x.pro_h).replace('.', ',')} Bauarbeit pro Stunde)`).join(', ')}. Das Dorf selbst schafft etwa ${String(eta.dorf_pro_h).replace('.', ',')} pro Stunde – ohne weitere Hilfe wäre es erst ${fertigUm(eta.ohne_hilfe)} fertig.`, 'small muted'));
      if (ich) b.append(p('Deine Arbeit wird alle 30 Minuten gutgeschrieben – der Balken wächst schon während du mitarbeitest.', 'small muted'));
    }
    if (!ich) b.append(row(btn('Mit anpacken', false, mithelfen)));
    box.append(b);
  } else box.append(p('Gerade wird nichts gebaut.', 'small muted'));
  if (d.meister) {
    const plBox = document.createElement('div'); plBox.className = 'bauplatz-box';
    plBox.append(h3('Lage der Gebäude'), p('Stell Gebäude auf andere Plätze: erst ein Gebäude anklicken, dann den neuen Platz oder ein zweites Gebäude zum Tauschen. Die Lage wird sofort gespeichert.', 'small muted'));
    plBox.append(btn(scene?.showPlots ? 'Umstellen beenden' : 'Plätze umstellen', true, () => { $('panel').hidden = true; document.body.classList.remove('panel-breit'); scene.togglePlots(!scene.showPlots); }));
    box.append(plBox);
  }
  // Bauliste
  box.append(h3('Bauliste'));
  box.append(p(d.meister ? 'Was hier steht, wird der Reihe nach gebaut, immer eins nach dem anderen. Ist ein Bau fertig und das Material da, beginnt sofort der nächste. Bis zu sieben Aufträge – umsortieren und streichen jederzeit.' : 'Was der Dorfrat als Nächstes bauen will. Bestimmen kann das nur ein Dorfmeister – du kannst etwas vorschlagen.', 'small muted'));
  if (!d.liste.length) box.append(p(d.meister ? 'Die Bauliste ist leer. Wähle unten etwas aus – sonst entscheidet der Rat selbst.' : 'Gerade ist nichts geplant.', 'small'));
  const mitEigener = (q, i) => { const f = q.fehlt || {}, e = d.eigene?.ertrag || {}; if (i !== 0 || !Object.keys(f).length) return false; return Object.entries(f).every(([k, v]) => (e[k] || 0) >= v); };
  d.liste.forEach((q, i) => {
    const z = document.createElement('div'); z.className = 'bau-auftrag' + (i === 0 ? ' erster' : '');
    z.innerHTML = `<span class="bau-nr">${i + 1}</span><div class="bau-info"><b>${esc(q.art === 'ausbau' ? q.name + ' ausbauen (Stufe ' + q.stufe + ')' : q.name)}</b><span class="small">${esc(kostenText(q.kosten, q.fehlt))}</span>${mitEigener(q, i) ? `<span class="small ok">Mit deiner Arbeit gegen ${clock(d.eigene.bis)} Uhr beisammen</span>` : `<span class="small ${Object.keys(q.fehlt || {}).length ? 'warn' : 'ok'}">${esc(etaText(q.eta_h))}${Object.keys(q.fehlt || {}).length ? '' : d.bau && i === 0 ? ' · beginnt nach dem laufenden Bau' : i > 0 ? ` · wartet auf Nr. ${i}` : ''}</span>`}${q.vom_meister ? '' : '<span class="small muted">vom Rat geplant</span>'}</div>`;
    if (d.meister) {
      const k = document.createElement('div'); k.className = 'bau-knoepfe';
      const hoch = btn('▲', false, () => tu('dorf_bau_aendern', { p_id: q.id, p_aktion: 'hoch' })); hoch.title = 'Nach vorn'; hoch.disabled = i === 0;
      const runter = btn('▼', false, () => tu('dorf_bau_aendern', { p_id: q.id, p_aktion: 'runter' })); runter.title = 'Nach hinten'; runter.disabled = i === d.liste.length - 1;
      const weg = btn('✕', false, () => tu('dorf_bau_aendern', { p_id: q.id, p_aktion: 'entfernen' })); weg.title = 'Streichen';
      if (q.vom_meister) k.append(hoch, runter, weg); z.append(k);
    }
    box.append(z);
  });
  const erster = d.liste[0], bereit = d.liste.slice(1).find((q) => !Object.keys(q.fehlt || {}).length);
  if (d.meister && !d.bau && erster && Object.keys(erster.fehlt || {}).length && bereit) box.append(p(`Tipp: Für ${bereit.name} liegt das Material schon bereit. Schieb es nach vorn, dann geht es sofort los.`, 'small fh-warn'));
  // Optionen
  box.append(h3(d.meister ? 'Neuen Bauauftrag erteilen' : 'Im Dorfrat vorschlagen'));
  if (!d.meister) box.append(p(d.vorschlag_ab ? `Dein nächster Vorschlag ist ${whenText(d.vorschlag_ab)} möglich.` : 'Einmal am Tag kannst du etwas vorschlagen – gehört wirst du, wenn man dich schätzt (Ansehen 70).', 'small muted'));
  box.append(p('Ganz oben steht, was als Nächstes am meisten bringt: erst Dringendes, dann der nächste Schritt im Bauplan. Wer einfach immer das Oberste nimmt, bekommt langsam, aber sicher ein solides Dorf. Wer mitdenkt – Handel, eigene Arbeit, passende Werkstätten für eure Leute –, kommt schneller voran.', 'small muted'));
  if (d.bauplan?.length) box.append(bauplanUebersicht(d.bauplan));
  const liste = document.createElement('div'); liste.className = 'bau-optionen';
  // gleiche Vorschläge (z. B. zwei Wohnhäuser auf Stufe 2) nur einmal
  const gesehen = new Set(), optionen = d.optionen.filter((o) => { const k = o.art + o.gebaeude + o.stufe; if (gesehen.has(k)) return false; gesehen.add(k); return true; });
  let mehr = null;
  optionen.forEach((o, i) => {
    if (i === 6) { mehr = document.createElement('details'); mehr.className = 'kat bau-mehr'; mehr.innerHTML = `<summary>Weitere Möglichkeiten (${optionen.length - 6})</summary>`; }
    const z = document.createElement('div'); z.className = 'bau-option' + (o.empfohlen ? ' empfohlen' : '') + (o.dringend ? ' dringend' : '');
    const marke = o.dringend ? '<span class="tag-dringend">dringend</span>' : o.plan ? `<span class="tag-plan" title="Schritt ${o.plan} im Bauplan">Bauplan ${o.plan}</span>` : '';
    z.innerHTML = `<div class="bau-info"><b>${esc(o.art === 'ausbau' ? o.name + ' ausbauen → Stufe ' + o.stufe : o.name)}</b>${o.empfohlen || marke ? `<span class="bau-tags">${o.empfohlen ? '<span class="tag-empf">empfohlen</span>' : ''}${marke}</span>` : ''}<span class="small">${esc(o.wirkung || '')}</span><span class="small muted">${esc(o.grund || '')}</span><span class="small">Kosten: ${esc(kostenText(o.kosten, o.fehlt))}</span></div>`;
    const b = d.meister ? btn('Auf die Bauliste', !!o.empfohlen, () => tu('dorf_bau_anordnen', { p_gebaeude: o.gebaeude, p_plot: o.plot }))
      : btn('Vorschlagen', false, async () => { const { data: r, error: e } = await db.rpc('dorf_vorschlagen', { p_gebaeude: o.gebaeude }); if (e) return toast(esc(e.message)); toast(r.ok ? esc(r.text) : r.grund === 'schon_heute' ? 'Du hast heute schon etwas vorgeschlagen.' : 'Das geht gerade nicht.'); neu(); });
    if (d.meister && d.liste.filter((q) => q.vom_meister).length >= 7) { b.disabled = true; b.title = 'Die Bauliste ist voll'; }
    if (!d.meister && d.vorschlag_ab) b.disabled = true;
    z.append(b); (mehr || liste).append(z);
  });
  if (mehr) liste.append(mehr);
  if (!optionen.length) liste.append(p('Gerade gibt es keinen freien Bauplatz für etwas Sinnvolles.', 'small muted'));
  box.append(liste);
  const gesp = [...(d.ausbau_gesperrt || []), ...d.gesperrt];
  if (gesp.length) {
    const g = document.createElement('details'); g.className = 'kat'; g.innerHTML = `<summary>Noch nicht möglich (${gesp.length})</summary>`;
    if (d.ausbau_gesperrt?.length) g.append(p('Für höhere Ausbaustufen muss das Material ins Lager passen. Ein Holzplatz oder Lagerhaus schafft Platz.', 'small muted'));
    for (const x of gesp) g.append(p(`${x.name}: ${x.grund}`, 'small'));
    box.append(g);
  }
  // Material
  box.append(h3('Material besorgen'));
  const m = document.createElement('ul'); m.className = 'small bau-tipps';
  m.innerHTML = `${d.meister ? `<li><b>Arbeitstag ausrufen</b> (Reiter Rat): das ganze Dorf schlägt einen Tag lang Holz oder bricht Steine${d.arbeitstag_ab ? ` – wieder ${esc(whenText(d.arbeitstag_ab))}` : ' – heute noch möglich'}.</li>` : ''}
    <li><b>Selbst anpacken</b>: unter Üben → „Holz schlagen“ oder auf der Baustelle mitarbeiten.</li>
    <li><b>Handelsabkommen</b>: Diplomatie → Handel. Ein Partner mit Holz- oder Steinüberschuss hilft aus, wenn euch etwas fehlt.</li>
    <li><b>Freunde fragen</b>: Mitspieler können dir einen Karren schicken (Diplomatie → Freunde).</li>`;
  box.append(m);
  const kn = document.createElement('div'); kn.className = 'row';
  if (d.meister) kn.append(btn('Zum Rat', false, () => dorfZeig('rat')));
  kn.append(btn('Üben', false, () => openMenu('training')), btn('Handel', false, () => { diplReiter = 'handel'; openMenu('diplomatie'); }));
  box.append(kn);
}
async function renderBewohner(box) {
  box.append(p('…', 'small muted'));
  const [{ data: g, error }, { data: aw }] = await Promise.all([db.rpc('dorf_gaeste'), db.rpc('anwerbung_info')]);
  box.innerHTML = ''; if (error || !g) { box.append(p(error?.message || 'Gerade nicht erreichbar.', 'error')); return; }
  box.append(p(`Im Dorf leben ${g.bewohner} Leute, Wohnraum gibt es für ${g.wohnraum}. ${g.bewohner > g.wohnraum ? 'Es ist zu eng – das drückt auf die Stimmung. Ein Wohnhaus oder eine Hütte schafft Platz.' : g.bewohner === g.wohnraum ? 'Alle Betten sind belegt.' : 'Es ist noch Platz.'}`, 'small'));
  if (aw?.einwohner) box.append(p(`Mit ihren Familien zählt das Dorf ${aw.einwohner} Einwohner: In jedem belegten Bett lebt ein Haushalt mit im Schnitt ${String(aw.je_bett).replace('.', ',')} Leuten. Die Familien versorgen sich selbst (Gärten, Kleinvieh) und stellen im Ernstfall Wehrfähige. Mit jeder Siedlungsstufe werden die Haushalte größer.`, 'small muted'));
  if (aw) renderAnwerbung(box, aw);
  box.append(h3('Heute bei euch zu Gast'));
  box.append(p(`Wanderer, die heute durchs Dorf ziehen – heute ${g.anzahl || 3}. Wer dich mag, wer hier Arbeit findet und wem das Dorf gefällt, bleibt eher. Reden hebt die Aussicht. Jeden kannst du alle drei Tage fragen. Mehr Gäste bringen ${g.gasthaus ? 'dein Gasthaus (+2, steht schon)' : 'ein Gasthaus (+2)'} und ein Aushang (+2).`, 'small muted'));
  // Aushang „Leute gesucht“
  { const ah = document.createElement('div'); ah.className = 'aushang-box'; box.append(ah);
    if (g.aushang) ah.append(p(`📜 Am Brett hängt ein Aushang: ${g.aushang.job ? g.aushang.job + ' gesucht' : 'Leute gesucht'} – noch bis ${whenText(g.aushang.bis)}. Es kommen mehr Gäste vorbei${g.aushang.job ? ', wer als ' + g.aushang.job + ' unterwegs ist, zuerst' : ''}.`, 'small'));
    if (g.darf) {
      const sel = document.createElement('select'); sel.className = 'aushang-sel';
      berufDaten().then((bd) => {
        const nuetzlich = (j) => bd[j]?.gebaeude && bd[j].im_dorf && !bd[j].bewohner;
        const liste = (g.unterwegs_berufe || []).slice().sort((a2, b2) => nuetzlich(b2) - nuetzlich(a2) || a2.localeCompare(b2));
        sel.innerHTML = `<option value="">Irgendwen – Hauptsache mehr Leute</option>` + liste.map((j) => `<option value="${esc(j)}">${esc(j)}${nuetzlich(j) ? ' ★ hätte bei euch gleich Arbeit' : ''}</option>`).join('');
      });
      const ab = btn(g.aushang ? 'Neuen Aushang (10 Waren)' : 'Aushang machen (10 Waren)', !g.aushang, async () => { ab.disabled = true; const { data: r, error: e } = await db.rpc('dorf_aushang_taube', { p_job: sel.value || null }); if (e) { toast(esc(e.message), 7000); ab.disabled = false; return; } toast(esc(r.text), 8000); box.innerHTML = ''; renderBewohner(box); });
      ah.append(p('Leute gesucht – drei Tage am Brett. In der Liste stehen die Berufe, die gerade im Land unterwegs sind (★ = hätte bei euch gleich Arbeit).', 'small muted'), row(sel, ab));
    } }
  if (!g.gaeste.length) box.append(p('Heute ist niemand auf der Durchreise.', 'small muted'));
  for (const w of g.gaeste) {
    const z = document.createElement('div'); z.className = 'g-mitglied gast';
    z.append(portraitCanvas(planFromLook(w.look, w.name), 40));
    const info = document.createElement('div'); info.className = 'g-minfo';
    const au = w.aussicht || {}, ch = Math.round(au.chance || 0);
    info.innerHTML = `<b>${esc(w.name)}</b>${w.gesucht ? ' <span class="reich-tag">gesucht</span>' : ''}<br><span class="small muted"><span data-job="${esc(w.job)}" data-gast="1">${esc(w.job)}</span>${w.nebenberufe?.length ? ', kann auch ' + w.nebenberufe.map((nb) => `<span data-job="${esc(nb)}" data-gast="1" data-neben="1">${esc(nb)}</span>`).join(', ') : ''} · ${esc(w.wesen || '')}</span><br><span class="small">${esc(groß(w.stimmung))}${w.arbeitsplatz ? ' · fände bei euch Arbeit' : ''}${w.gefragt_ab ? ' · wieder fragen ' + esc(whenText(w.gefragt_ab)) : ''}</span><br><span class="small gast-aussicht a-${ch >= 60 ? 'gut' : ch >= 40 ? 'knapp' : 'schlecht'}" title="${esc((au.gruende || []).map((x) => `${x.pp > 0 ? '+' : ''}${x.pp} ${x.text}`).join('\n'))}">Aussicht ${ch} % – ${esc((au.gruende || []).filter((x) => x.text !== 'Grundlage' && x.pp !== 0).map((x) => x.text).join(', ') || 'kennt euch noch nicht')}</span>`;
    z.append(info);
    const b = btn(w.gefragt_ab ? 'Gefragt' : 'Einladen', !w.gefragt_ab, async () => {
      b.disabled = true; const { data: r, error: e } = await db.rpc('dorf_einladen_taube', { p_npc: w.id });
      if (e) { toast(esc(e.message), 7000); b.disabled = false; return; }
      toast(esc(r.text), 9000);
      if (r.ok) { const rr = await db.rpc('get_my_residents'); if (!rr.error && scene) scene.setResidents(imDorfFilter(rr.data)); loadVillageState(); }
      box.innerHTML = ''; renderBewohner(box);
    });
    b.disabled = !!w.gefragt_ab || !g.darf; if (!g.darf) b.title = 'Nur der Dorfmeister oder wer sehr angesehen ist (Ansehen 70)';
    z.append(b); box.append(z);
  }
  if (!g.darf) box.append(p('Fremde ins Dorf holen darf der Dorfmeister – oder wer im Dorf sehr angesehen ist (Ansehen 70).', 'small muted'));
  if (!g.platz) box.append(p('Für neue Leute fehlt gerade der Platz. Erst Wohnraum bauen.', 'small fh-warn'));
  box.append(h3('Wer bei euch lebt'));
  box.append(p('Alle Bewohner mit Stimmung und Erinnerungen findest du unter Diplomatie → Dorfbewohner. Neue Familien, die von selbst kommen, bitten am Aushang um Aufnahme – dort entscheidest du als Dorfmeister.', 'small muted'));
  box.append(row(btn('Dorfbewohner', false, () => { diplReiter = 'leute'; openMenu('diplomatie'); }), btn('Zum Aushang', false, () => openMenu('quests'))));
  berufTipps(box);
}
const ANW_GRUPPE = { nahrung: 'Nahrung', holz: 'Holz', stein: 'Stein', waren: 'Werkzeug und Waren', stimmung: 'Stimmung', schutz: 'Schutz' };
function renderAnwerbung(box, a) {
  const neu = () => { box.innerHTML = ''; renderBewohner(box); };
  const los = async (job) => {
    const { data: r, error: e } = await db.rpc('anwerbung_start', { p_job: job });
    if (e) return toast(esc(e.message), 7000);
    toast(esc(r.text), 9000); await loadAmt(false); neu();
  };
  box.append(h3('Gesucht im Dorf'));
  if (!a.gesucht?.length) box.append(p('Gerade fehlt niemand Bestimmtes.', 'small muted'));
  else box.append(p('Diese Leute würden euch gerade am meisten helfen:', 'small muted'));
  for (const x of a.gesucht || []) {
    const z = document.createElement('div'); z.className = 'bau-option anw-gesucht';
    z.innerHTML = `<div class="bau-info"><b data-job="${esc(x.job)}">${esc(x.job)}</b><span class="small">${esc(x.grund)}</span></div>`;
    const b = btn('Suchen gehen', false, () => los(x.job)); b.disabled = !!a.aktiv || !a.darf; if (!a.darf) b.title = 'Nur der Dorfmeister oder wer sehr angesehen ist (Ansehen 70)';
    z.append(b); box.append(z);
  }
  box.append(h3('Anwerbereise'));
  if (a.aktiv) {
    const k = a.aktiv, c = document.createElement('div'); c.className = 'bau-box anw-aktiv';
    const l = k.lage || {};
    const wann = k.heim_an ? `Daheim gegen ${clock(k.heim_an)} Uhr.` : l.art === 'ort' ? `Zieht gegen ${clock(l.bis)} Uhr weiter.` : `Ankunft gegen ${clock(l.bis)} Uhr.`;
    c.innerHTML = `<b>${esc(k.titel)}</b><span class="small">${esc(wann)} Unterwegs seit ${clock(k.start)} Uhr.</span>`;
    const ul = document.createElement('ul'); ul.className = 'small anw-stationen';
    ul.innerHTML = (k.stationen || []).map((s) => `<li class="${s.ergebnis}">${esc(s.ort)} – ${s.ergebnis === 'gefunden' ? 'gefunden!' : s.ergebnis === 'sucht' ? 'hört sich gerade um …' : 'niemand Passendes'}</li>`).join('') || '<li>Noch auf dem Weg zum ersten Ort.</li>';
    c.append(ul);
    const knoepfe = [btn('Auf der Karte', false, () => openMenu('karte'))];
    if (k.abbrechbar) knoepfe.push(btn('Suche abbrechen', false, async () => { const { data: r, error: e } = await db.rpc('anwerbung_abbrechen'); if (e) return toast(esc(e.message), 6000); toast(esc(r.text), 7000); await loadAmt(false); neu(); }));
    c.append(row(...knoepfe)); box.append(c);
    return;
  }
  if (a.letzte?.ergebnis) box.append(p(a.letzte.ergebnis, 'small ' + (a.letzte.status === 'fertig' ? 'ok' : 'muted')));
  box.append(p('Zieh selbst von Ort zu Ort und hör dich nach einem bestimmten Beruf um. In großen Städten findet man eher jemanden als in kleinen Weilern. Spätestens nach einem Tag hast du jemanden – meist schon nach ein paar Stunden. Solange bist du unterwegs und kannst im Dorf nichts tun.', 'small muted'));
  const z = document.createElement('div'); z.className = 'anw-wahl';
  const sel = document.createElement('select'); sel.className = 'px-select';
  const gruppen = {};
  for (const b of a.berufe || []) (gruppen[b.res] ||= []).push(b);
  const empf = new Set((a.gesucht || []).map((x) => x.job));
  for (const [res, liste] of Object.entries(gruppen)) {
    const og = document.createElement('optgroup'); og.label = ANW_GRUPPE[res] || res;
    for (const b of liste) { const o = document.createElement('option'); o.value = b.job; o.textContent = `${b.job}${empf.has(b.job) ? ' ★' : ''}${b.gebaeude ? (b.arbeit ? ` · ${b.gebaeude} vorhanden` : ` · bräuchte ${b.gebaeude}`) : ''}`; og.append(o); }
    sel.append(og);
  }
  if (a.gesucht?.[0]) sel.value = a.gesucht[0].job;
  const b = btn('Losziehen', true, () => los(sel.value)); b.disabled = !a.darf;
  z.append(sel, b); box.append(z);
  if (!a.darf) box.append(p('Leute anwerben darf der Dorfmeister – oder wer im Dorf sehr angesehen ist (Ansehen 70).', 'small muted'));
  else if (a.bewohner > a.wohnraum) box.append(p('Es ist schon eng. Ein Neuer drückt die Stimmung, bis neuer Wohnraum steht.', 'small fh-warn'));
}
const ARBEITSTAG = [['holz', 'Holz schlagen', 'Das halbe Dorf zieht mit Äxten in den Wald. Viel Holz, kostet Nahrung, alle sind müde (Stimmung −2).'],
  ['stein', 'Steine brechen', 'Mit Hacken und Keilen an den Hang. Stein, kostet Nahrung (Stimmung −3).'],
  ['nahrung', 'Sammeltag', 'Beeren, Pilze, Fallen und Netze. Bringt Nahrung (Stimmung −1).'],
  ['fest', 'Dorffest', 'Essen, Tanz und Musik. Kostet Nahrung und ein paar Waren, hebt die Stimmung deutlich (+8).']];
function renderRat(box) {
  renderFuehrung(box);
  if (!amt?.amt?.ich) return;
  // Bitten um Einzug (Mitspieler, die hier wohnen möchten)
  const bitten = document.createElement('div'); box.append(bitten);
  db.rpc('umzug_offen').then(({ data: l }) => {
    if (!Array.isArray(l) || !l.length || !bitten.isConnected) return;
    bitten.append(h3('Bitten um Einzug'), p('Als Dorfmeister entscheidest du, wer hier wohnen darf. Eine Zusage gilt 7 Tage.', 'small muted'));
    for (const a of l) {
      const r = document.createElement('div'); r.className = 'bau-option';
      r.innerHTML = `<div class="bau-info"><b>${esc(a.name)}</b><span class="small">${a.von ? 'wohnt bisher in ' + esc(a.von) + ' · ' : ''}fragt ${esc(agoText(a.seit))}</span></div>`;
      for (const ja of [true, false]) r.append(btn(ja ? 'Aufnehmen' : 'Ablehnen', ja, async () => { const { data: x, error } = await db.rpc('umzug_entscheiden_taube', { p_id: a.id, p_ja: ja }); toast(esc(error ? error.message : x.text), 6000); box.innerHTML = ''; renderRat(box); }));
      bitten.append(r);
    }
  });
  box.append(h3('Arbeitstag ausrufen'));
  box.append(p('Einmal am Tag kannst du das ganze Dorf für eine Sache einspannen – so kommt schnell zusammen, was für die Bauliste fehlt.', 'small muted'));
  const z = document.createElement('div'); z.className = 'arbeitstag'; box.append(z);
  db.rpc('dorf_bauliste').then(({ data: d }) => {
    if (d?.arbeitstag_ab) { z.append(p(`Die Leute haben gerade erst einen Arbeitstag hinter sich. Wieder ${whenText(d.arbeitstag_ab)}.`, 'small')); return; }
    for (const [id, name, text] of ARBEITSTAG) {
      const r = document.createElement('div'); r.className = 'bau-option';
      r.innerHTML = `<div class="bau-info"><b>${name}</b><span class="small">${text}</span></div>`;
      r.append(btn('Ausrufen', false, async () => { const { data: x, error } = await db.rpc('dorf_arbeitstag', { p_art: id }); if (error) return toast(esc(error.message), 6000); toast(esc(x.text), 9000); loadVillageState(); box.innerHTML = ''; renderRat(box); }));
      z.append(r);
    }
  });
}
// ───────── Siedlungsstufe: Dorf → Marktflecken → Stadt → Großstadt ─────────
const SIED_VORTEIL = {
  1: ['6 neue Bauplätze in der Vorstadt', 'Wohn-, Lager- und Marktgebäude eine Stufe höher', '+8 % Produktion, +25 % Lager, +10 % Bautempo', 'Wochenmarkt-Symbol auf der Karte', 'Unterhalt: 2 Waren am Tag'],
  2: ['8 weitere Bauplätze in der Vorstadt', 'alle Gebäude eine Stufe höher', 'Markt, Gasthaus und Schmiede je zweimal', '+16 % Produktion, +50 % Lager, +20 % Bautempo', 'auf der Karte eine Stadt – schwerer zu erobern, aber auch begehrter', 'Unterhalt: 5 Waren am Tag'],
  3: ['10 weitere Bauplätze in der Vorstadt', 'alle Gebäude zwei Stufen höher', '+25 % Produktion, doppelte Lager, +30 % Bautempo', 'auf der Karte eine Großstadt, die ein Reich tragen kann', 'Unterhalt: 12 Waren am Tag'],
};
const SIED_PROJEKT = { 1: 'Marktrecht erwirken', 2: 'Stadtrecht erwirken', 3: 'Zur Großstadt ausbauen' };
async function renderSiedlung(box, ort = null) {
  const { data: s, error } = await db.rpc('siedlung_status', ort ? { p_ort: ort } : {});
  if (error || !s || !box.isConnected) return;
  if (s.eigen) scene.setSiedlung?.(s.stufe);
  box.innerHTML = '';
  box.append(h3(`Siedlungsstufe: ${s.name}`));
  if (s.stufe > 0) {
    const b = s.boni || {};
    box.append(p(`${s.plaetze} Bauplätze · +${Math.round((b.prod - 1) * 100)} % Produktion · +${Math.round((b.lager - 1) * 100)} % Lager · +${Math.round((b.bau - 1) * 100)} % Bautempo · Unterhalt ${b.unterhalt} Waren am Tag${s.stadtrecht ? ' · ' + (s.stadtrecht === 'frei' ? 'Freistadt' : 'Stadtrecht des Königs') : ''}`, 'small muted'));
    if (s.ruhen) box.append(p('Die Vorteile ruhen: Es leben zu wenige Leute im Ort. Mit neuen Bewohnern gelten sie wieder.', 'small fh-warn'));
  }
  const pj = s.projekt;
  if (pj) {
    const k = document.createElement('div'); k.className = 'sied-projekt';
    k.innerHTML = `<b>Großer Ausbau: ${esc(SIED_PROJEKT[pj.ziel] || pj.name)}</b>${pj.stadtrecht ? `<span class="small muted"> · ${pj.stadtrecht === 'frei' ? 'als Freistadt' : 'mit dem Recht des Königs'}</span>` : ''}`;
    if (pj.status === 'material') {
      k.append(p('Erst wird Material gesammelt. Alles, was über ein Viertel des Lagers hinausgeht, kommt automatisch auf die Baustelle. Dorfmeister anderer Orte können etwas schicken.', 'small'));
      for (const r of ['holz', 'stein', 'waren']) {
        const soll = pj.kosten?.[r] || 0, ist = Math.min(soll, Math.floor(pj.geliefert?.[r] || 0)); if (!soll) continue;
        const z = document.createElement('div'); z.className = 'bau-res'; z.innerHTML = `<b>${resMit(r)}</b><span>${ist} / ${soll}</span><span class="bar"><span style="width:${Math.round(ist / soll * 100)}%"></span></span>`; k.append(z);
      }
    } else {
      k.append(p('Alles Material liegt bereit – jetzt wird gebaut. „Mit anpacken“ (Üben → „Auf der Baustelle mitarbeiten“) geht direkt in den großen Ausbau.', 'small'));
      const z = document.createElement('div'); z.className = 'bau-res'; z.innerHTML = `<b>Bauarbeit</b><span>${pj.arbeit_ist} / ${pj.arbeit_soll}</span><span class="bar"><span style="width:${Math.round(pj.arbeit_ist / pj.arbeit_soll * 100)}%"></span></span>`; k.append(z);
      if (s.eigen) k.append(row(btn('Mit anpacken', true, mithelfen)));
    }
    if (!s.eigen && s.darf_spenden) {
      const sp = document.createElement('div'); sp.className = 'row';
      for (const [r, m] of [['holz', 50], ['stein', 50], ['waren', 15]]) sp.append(btn(`${m} ${RES_NAME[r]} schicken`, false, async () => { const { data: x, error: e } = await db.rpc('siedlung_spenden', { p_ort: ort, p_res: r, p_menge: m }); toast(esc(e ? e.message : x.text), 7000); renderSiedlung(box, ort); }));
      k.append(p('Aus eurem Dorflager etwas schicken – dafür steigt dein Ansehen dort:', 'small'), sp);
    }
    if (pj.ehrentafel?.length) {
      const et = document.createElement('details'); et.className = 'kat'; et.innerHTML = `<summary>Ehrentafel (${pj.ehrentafel.length})</summary>`;
      for (const e of pj.ehrentafel.slice(0, 12)) et.append(p(`${e.name}: ${e.material ? e.material + ' Material' : ''}${e.material && e.arbeit ? ' · ' : ''}${e.arbeit ? e.arbeit + ' Bauarbeit' : ''}`, 'small'));
      k.append(et);
    }
    box.append(k); return;
  }
  const n = s.naechste;
  if (!n?.ziel) { box.append(p('Größer geht es nicht – ihr seid eine Großstadt.', 'small')); return; }
  const k = document.createElement('div'); k.className = 'sied-naechste';
  k.innerHTML = `<b>Nächste Stufe: ${esc(n.name)}</b><ul class="small sied-vorteile">${(SIED_VORTEIL[n.ziel] || []).map((t) => `<li>${esc(t)}</li>`).join('')}</ul>`;
  const cl = document.createElement('ul'); cl.className = 'sied-check small';
  cl.innerHTML = (n.punkte || []).map((x) => `<li class="${x.ok ? 'ok' : ''}">${x.ok ? '✓' : '✗'} ${esc(x.text)}${x.soll != null && !x.ok ? ` <span class="muted">(${x.ist} von ${x.soll})</span>` : ''}</li>`).join('');
  k.append(cl);
  if (s.kosten) k.append(p(`Großer Ausbau „${SIED_PROJEKT[n.ziel]}“: ${kostenText(s.kosten)} und ${s.arbeit} Bauarbeit – je nach Dorf einige Tage bis Wochen.`, 'small muted'));
  if (s.eigen && s.meister) {
    const start = async (recht) => { const { data: x, error: e } = await db.rpc('siedlung_starten', recht ? { p_stadtrecht: recht } : {}); toast(esc(e ? e.message : x.text), 9000); renderSiedlung(box, ort); };
    if (n.ziel === 2) {
      k.append(p('Das Stadtrecht vergibt eigentlich der König. Vom König erbeten heißt: täglich 5 % der Waren als Abgabe, dafür Schutz und gute Beziehungen. Als Freistadt zahlt ihr nichts – aber die Krone wird es euch übel nehmen.', 'small'));
      const a = btn('Vom König erbitten', true, () => start('koenig')), b2 = btn('Freistadt ausrufen', false, () => start('frei'));
      a.disabled = b2.disabled = !n.alle_ok; k.append(row(a, b2));
    } else { const b = btn(`${SIED_PROJEKT[n.ziel]} – großen Ausbau beginnen`, true, () => start(null)); b.disabled = !n.alle_ok; k.append(row(b)); }
    if (!n.alle_ok) k.append(p('Sobald alle Punkte erfüllt sind, kannst du den großen Ausbau beginnen.', 'small muted'));
  } else if (s.eigen) k.append(p('Den großen Ausbau beginnt der Dorfmeister, sobald alles erfüllt ist.', 'small muted'));
  box.append(k);
}
// Zahl für die Bilanz: +12, −3,5 oder ·
const bilZahl = (v) => { const r = Math.round((v || 0) * 10) / 10; return Math.abs(r) < 0.05 ? '<i class="bil-0">·</i>' : `<span class="${r > 0 ? 'ok' : 'bad'}">${r > 0 ? '+' : '−'}${String(Math.abs(r)).replace('.', ',')}</span>`; };
const STIMMUNG_W = (s) => (s >= 80 ? 'prächtig' : s >= 65 ? 'gut' : s >= 45 ? 'durchwachsen' : s >= 30 ? 'gedrückt' : 'schlecht');
// Rohstoffe am Tag: woher sie kommen und wohin sie gehen
function bilanzTabelle(b, lager) {
  const RK = ['holz', 'stein', 'waren', 'nahrung'];
  const t = document.createElement('table'); t.className = 'bil'; t.title = 'Am Tag. Lehen zahlen stündlich, das Reich einmal am Tag. Bauaufträge ziehen ihr Material beim Baubeginn ab und stehen hier nicht drin.';
  const zeile = (name, titel, w, cls = '') => `<tr class="${cls}" title="${esc(titel || '')}"><th>${esc(name)}</th>${RK.map((k) => `<td>${bilZahl(w?.[k])}</td>`).join('')}</tr>`;
  const leer = (w) => !RK.some((k) => Math.abs(w?.[k] || 0) >= 0.05);
  t.innerHTML = `<thead><tr><th></th>${RK.map((k) => `<th title="${RES_NAME[k]}">${RES_ICON[k]}<small>${RES_NAME[k]}</small></th>`).join('')}</tr></thead><tbody>`
    + b.quellen.map((q) => zeile(q.name, q.text, q.werte, (['lehen', 'reich'].includes(q.id) ? 'aussen' : '') + (leer(q.werte) ? ' leer' : ''))).join('')
    + zeile('Unterm Strich', 'Alles zusammen, am Tag', b.summe, 'summe') + '</tbody>';
  const box = document.createElement('div'); box.className = 'bil-box'; box.append(t);
  const voll = RK.filter((k) => lager?.res && lager?.cap && (lager.res[k] || 0) >= (lager.cap[k] || 1) * 0.97 && (b.summe[k] || 0) > 0);
  const hinweise = [];
  if (voll.length) hinweise.push(`Lager voll bei ${voll.map((k) => RES_NAME[k]).join(', ')} – was darüber hinaus hereinkommt, verfällt. Größere Lager bauen oder handeln.`);
  if (b.ration) hinweise.push('Die Nahrung ist knapp: Es wird mit kleineren Rationen gegessen, das drückt auf Dauer die Stimmung.');
  for (const h of hinweise) box.append(p(h, 'small muted'));
  return box;
}
function renderDorfUebersicht(body) {
  const D = villageState?.dorf;
  if (!D) { body.append(p('Einen Moment – das Dorf wird gerade erfasst …', 'muted small')); return; }
  // Kennzahlen in einer Zeile
  const kz = document.createElement('div'); kz.className = 'ue-kennzahlen'; body.append(kz);
  kz.innerHTML = `<span title="Jahreszeit">${esc(SEASON_DE[D.jahreszeit] || '')}</span><span title="Stimmung im Dorf">☺ ${esc(D.stimmung)}</span>`;
  const lager = document.createElement('i'); lager.hidden = true; body.append(lager);   // Merker: Ansicht noch offen?
  // Rohstoffe am Tag (Bilanz)
  body.append(h3('Rohstoffe am Tag'));
  const bilBox = document.createElement('div'); bilBox.append(p('…', 'small muted')); body.append(bilBox);
  // Was du tun kannst
  body.append(h3('Was du hier tun kannst'));
  const kacheln = document.createElement('div'); kacheln.className = 'ue-kacheln'; body.append(kacheln);
  const kachel = (ic, titel, text, knopf, onclick, warn) => {
    const k = document.createElement('button'); k.type = 'button'; k.className = 'ue-kachel' + (warn ? ' warn' : '');
    const cv = document.createElement('canvas'); drawIcon(cv, ic, false, 2);
    k.append(cv); const t = document.createElement('div'); t.innerHTML = `<b>${esc(titel)}</b><span>${esc(text)}</span><i>${esc(knopf)} ›</i>`; k.append(t);
    k.onclick = onclick; kacheln.append(k); return k;
  };
  // Baustelle und Plan in einem Kasten
  body.append(h3('Baustelle'));
  const bau = document.createElement('div'); bau.className = 'bau-box'; body.append(bau);
  if (D.bau) {
    const b = D.bau;
    bau.innerHTML = `<b>${esc(b.art === 'ausbau' ? b.name + ' wird ausgebaut' : groß(nom(b.dat)) + ' entsteht')}</b>
      <div class="bar"><span style="width:${Math.round(b.fortschritt * 100)}%"></span></div>
      <span class="small">${Math.round(b.fortschritt * 100)} % · ${esc(b.baumeister || 'Die Bewohner')} ${b.baumeister && b.baumeister.includes(' und ') ? 'bauen' : 'baut'} daran · fertig ${esc(whenText(b.fertig_etwa))}</span>`;
  } else bau.innerHTML = `<span class="small">${D.plan ? 'Die Baustelle ruht – es fehlt noch Material.' : 'Gerade wird nichts gebaut.'}</span>`;
  if (D.plan) { const pl = D.plan; bau.insertAdjacentHTML('beforeend', `<br><span class="small muted">Danach: ${esc(pl.art === 'ausbau' ? pl.name + ' ausbauen' : groß(nom(pl.dat)))}${pl.fehlt?.length ? ` – es fehlt noch an ${esc(liste(pl.fehlt))}` : ' – Material liegt bereit'}</span>`); }
  const hb = btn('Mit anpacken', false, mithelfen); hb.title = 'Öffnet Üben → Auf der Baustelle mitarbeiten';
  bau.append(row(hb, btn('Zur Bauliste', false, () => dorfZeig('bauen'))));
  // Lehen und Reich
  body.append(h3('Lehen, Reich & Handel'));
  const lr = document.createElement('div'); lr.append(p('…', 'small muted')); body.append(lr);
  Promise.all([db.rpc('dorf_bauliste'), db.rpc('anwerbung_info'), db.rpc('beschaeftigung_status'), db.rpc('dorf_bilanz')]).then(([{ data: d }, { data: aw }, { data: be }, { data: bil }]) => {
    if (!lager.isConnected) return;
    if (d) dorfLagerNeu(d);
    if (bil) {
      kz.insertAdjacentHTML('beforeend', `<span title="Einwohner mit Familien · ansprechbare Bewohner / Betten">👥 ${bil.einwohner ?? bil.bewohner} Einwohner · ${bil.bewohner} / ${bil.wohnraum} Betten</span><span title="Stimmung">Stimmung ${bil.stimmung} (${STIMMUNG_W(bil.stimmung)})</span><span title="Schutz durch Wachen, Mauern und Türme">🛡 Schutz ${String(bil.schutz).replace('.', ',')}</span><span title="Ungefähre Kampfkraft deiner Leute">⚔ Stärke ${bil.staerke}</span>${bil.fokus ? `<span title="Schwerpunkt der Ratssitzung">Fokus: ${esc(FOKUS[bil.fokus]?.[0] || bil.fokus)}</span>` : ''}`);
      kz.querySelector('[title="Stimmung im Dorf"]')?.remove();
      bilBox.replaceChildren(bilanzTabelle(bil, d));
      lr.replaceChildren();
      if (bil.lehen?.length) {
        const ul = document.createElement('ul'); ul.className = 'ue-lehen small';
        ul.innerHTML = bil.lehen.map((l) => `<li><b>${esc(l.name)}</b> · Abgaben ${l.abgaben} % · ${Object.entries(l.tag || {}).map(([k, v]) => `${RES_ICON[k] || ''} +${String(v).replace('.', ',')}`).join(' ') || 'zahlt gerade nichts'} am Tag <span class="${l.unruhe >= 50 ? 'bad' : 'muted'}">· Unruhe ${l.unruhe}</span></li>`).join('');
        lr.append(ul);
      } else lr.append(p('Noch keine Lehen. Nachbarorte gewinnst du per Lehenseid oder Eroberung (Rechtsklick auf der Karte).', 'small muted'));
      lr.append(p(bil.reich ? `Dein Reich „${bil.reich.name}“: ${bil.reich.orte.length ? bil.reich.orte.length + ' Dörfer zahlen Abgaben (' + bil.reich.orte.join(', ') + ')' : 'noch kein Dorf, das Abgaben zahlt – lade freie Dörfer ein'}.` : 'Du hast kein eigenes Reich gegründet.', 'small'));
      lr.append(p(bil.handel ? `${bil.handel} ${bil.handel === 1 ? 'Handelsabkommen läuft' : 'Handelsabkommen laufen'}.` : 'Kein Handelsabkommen.', 'small muted'));
      lr.append(row(btn('Zur Diplomatie', false, () => openMenu('diplomatie'))));
    } else { bilBox.replaceChildren(p('Die Rechnung ist gerade nicht erreichbar.', 'small muted')); lr.replaceChildren(); }
    const meister = !!amt?.amt?.ich;
    const liste_n = d?.liste?.length || 0;
    kachel('bauen', meister ? 'Bauaufträge erteilen' : 'Bauen & vorschlagen',
      d?.bau ? `Im Bau: ${d.bau.name} (${Math.round((d.bau.fortschritt || 0) * 100)} %)${liste_n ? ` · ${liste_n} auf der Bauliste` : ''}` : liste_n ? `${liste_n} Auftrag${liste_n > 1 ? 'e' : ''} warten auf Material` : 'Gerade wird nichts gebaut – such etwas aus.',
      'Zum Bauen', () => dorfZeig('bauen'), !d?.bau && !liste_n && meister);
    const ges = aw?.gesucht?.[0];
    kachel('bewohner', 'Bewohner & Anwerben', `${aw?.einwohner ? aw.einwohner + ' Einwohner · ' : ''}${aw?.bewohner ?? '?'} Bewohner, ${aw?.wohnraum ?? '?'} Betten${ges ? ` · gesucht: ${ges.job}` : ''}${aw?.aktiv ? ' · du bist auf Anwerbereise' : ''}`, 'Zu den Bewohnern', () => dorfZeig('bewohner'), (aw?.bewohner || 0) > (aw?.wohnraum || 0));
    if (meister) kachel('rat', 'Arbeitstag ausrufen', d?.arbeitstag_ab ? `Wieder ${whenText(d.arbeitstag_ab)}.` : 'Heute möglich: Das ganze Dorf hilft einen Tag lang bei einer Sache.', 'Zum Rat', () => dorfZeig('rat'), !d?.arbeitstag_ab);
    if (amt?.offen?.length) kachel('quests', 'Aushänge entscheiden', `${amt.offen.length} ${amt.offen.length === 1 ? 'Aushang wartet' : 'Aushänge warten'} am Brett auf dich.`, 'Zum Brett', () => openMenu('quests'), true);
    kachel('training', be?.aktiv ? 'Du bist beschäftigt' : 'Selbst mit anpacken', be?.aktiv ? `${be.aktiv.name} – bis gegen ${clock(be.aktiv.bis)} Uhr.` : 'Holz, Stein, Felder – bringt dem Dorf Rohstoffe und dir Übung.', 'Zum Üben', () => openMenu('training'));
  });
  // Gemeinsames Werk aller Dörfer
  body.append(row(btn('Das gemeinsame Werk ansehen', false, showWerk)));
  // Siedlungsstufe
  body.append(h3zu('Siedlungsstufe'));
  const sied = document.createElement('div'); sied.className = 'sied'; body.append(sied); renderSiedlung(sied);
  // Ampeln
  body.append(h3zu('Wie es dem Dorf geht'));
  const ul = document.createElement('ul'); ul.className = 'ampel-list ampel-grid'; body.append(ul);
  for (const a of D.ampeln || []) { const li = document.createElement('li'); li.className = 'a-' + (a.ampel || 'gruen'); li.innerHTML = `<i class="dot"></i><div><b>${esc(a.name)}</b><br><span class="small">${esc(a.text)}</span></div>`; ul.append(li); }
  // Güter
  body.append(h3zu('Was es bei uns gibt'));
  for (const [kat, name] of [['essen', 'Essen und Nahrung'], ['bau', 'Baumaterial'], ['handwerk', 'Handwerk']]) {
    const items = (D.gueter || []).filter((g) => g.kat === kat); if (!items.length) continue;
    const det = document.createElement('details'); det.className = 'kat';
    const sum = document.createElement('summary'); sum.textContent = name; det.append(sum);
    for (const g of items) { const it = document.createElement('div'); it.className = 'gut'; it.innerHTML = `<div><b>${esc(g.name)}:</b> ${esc(g.menge || '')}<br><span class="small">${esc(g.text)}</span></div>`; det.append(it); }
    body.append(det);
  }
  // Chronik
  body.append(h3zu('Dorfchronik'));
  const cl = document.createElement('ul'); cl.className = 'journal'; body.append(cl);
  (D.chronik || []).forEach((e, i) => { const li = document.createElement('li'); li.innerHTML = `<span class="small muted">${esc(agoText(e.at))}</span><br><span class="small">${esc(e.text)}</span>`; if (i >= 5) li.hidden = true; cl.append(li); });
  if ((D.chronik || []).length > 5) { const mb = btn('Ältere Einträge zeigen', false, () => { cl.querySelectorAll('li[hidden]').forEach((li) => { li.hidden = false; }); mb.remove(); }); body.append(row(mb)); }
  // Ansicht: Ausschnitt und Namen (Tageszeit, Jahreszeit und Wetter laufen immer echt mit)
  body.append(h3zu('Ansicht'));
  body.append(row(...[['dorf', 'Dorf'], ['grossdorf', 'Großes Dorf'], ['stadt', 'Stadt'], ['umland', 'Mit Umland']].map(([z, n]) => btn(n, scene.zoom === z, () => { scene.setZoom(z); renderPanel('dorf'); })),
    btn(scene.showNames ? 'Namen ausblenden' : 'Namen anzeigen', scene.showNames, () => { scene.toggleNames(); renderPanel('dorf'); })));
}
// Gebäude in Worten: Stufe, wer dort arbeitet, was es bewirkt
function buildingInfo(s) {
  const c = CATALOG[s.type], lvl = villageState?.dorf?.stufen?.[String(s.plotId)] || 1;
  const workers = scene.village.people.filter((q) => !q.wanderer && scene.village.spriteOf(scene.village.placeFor(q)) === s).map((q) => q.name);
  const bau = villageState?.baustelle && villageState.baustelle.plot === s.plotId && villageState.baustelle.art === 'ausbau';
  return { name: c?.name || s.type, lvl, stufe: stufeWort(lvl), workers, folge: c?.folgen?.[0] || '', bau };
}
// Held: Aussehen aus der Erstellung, Kleidung und Waffe aus Rolle + Inventar
let heroInv = null;
function heroPlan() { const plan = planFromLook(me?.look, me?.name); plan.herkunft = me?.herkunft || me?.look?.herkunft || 'waldlaeufer'; plan.gear = gearFromInventory(plan.herkunft, heroInv); return plan; }
function refreshHero(reloadInv = false) {
  if (!scene || !me?.look) return;
  if (!reloadInv) { scene.setHeroPlan(heroPlan()); return; }
  db.rpc('get_inventory').then(({ data, error }) => { if (!error && data) heroInv = data; scene.setHeroPlan(heroPlan()); });
}
async function showCreator(first, roleFocus = false) {
  hideTip();
  const berufe = await berufeLaden();
  openCreator({ berufe, beruf: me?.beruf || null,
    root: $('creator'), name: me?.name || 'Du', look: me?.look ? { ...me.look, herkunft: me.rolle_gewaehlt === false ? (me.look.herkunft || 'waldlaeufer') : (me.herkunft || me.look.herkunft) } : null, first, roleFocus,
    restoreMood: () => scene?.restoreMood(),
    onSave: async (look) => {
      const beruf = look.beruf; delete look.beruf;
      const { data, error } = await db.rpc('save_character', { p_look: look });
      if (error) throw new Error(error.message);
      if (beruf && beruf !== me?.beruf) { const { data: x, error: e2 } = await db.rpc('beruf_waehlen', { p_job: beruf }); if (e2) toast(esc(e2.message), 8000); else toast(esc(x.text), 9000); }
      { const { data: m } = await db.rpc('get_my_character'); if (m) Object.assign(data && typeof data === 'object' ? data : {}, { beruf: m.beruf, beruf_ab: m.beruf_ab, fert: m.fert, beruf_fert: m.beruf_fert }); if (m && me) Object.assign(me, { beruf: m.beruf, beruf_ab: m.beruf_ab, fert: m.fert, beruf_fert: m.beruf_fert }); }
      me = data && typeof data === 'object' && data.look ? data : { ...(me || {}), look };
      refreshHero(true);
      if (!$('panel').hidden && active === 'charakter') renderPanel('charakter');
      if (first) setTimeout(startregionAnbieten, 700);
    },
  });
}
/* ───────────── Auswahl-Karte und Gespräche ───────────── */
const NEUTR = new Set(['wohnhaus', 'langhaus', 'gasthaus', 'feld', 'saegewerk', 'heilerhaus', 'lagerhaus']), MASK = new Set(['stall', 'markt', 'schrein', 'alchemistenturm', 'wachturm']);
const genusVon = (t) => CATALOG[t]?.genus || (NEUTR.has(t) ? 'n' : MASK.has(t) ? 'm' : 'f');
const withArticle = (t) => ({ n: 'das ', m: 'der ', f: 'die ' }[genusVon(t)]) + (CATALOG[t]?.name || t);
const withArticleAkk = (t) => ({ n: 'das ', m: 'den ', f: 'die ' }[genusVon(t)]) + (CATALOG[t]?.name || t);
let selTimer = 0;
function portraitCanvas(plan, size = 96) { const cv = document.createElement('canvas'); cv.width = PW; cv.height = PH; cv.style.width = cv.style.height = size + 'px'; cv.className = 'portrait'; cv.getContext('2d').putImageData(new ImageData(portraitSprite(plan).data, PW, PH), 0, 0); return cv; }
// Nach einem Abbruch: wer draußen war, läuft jetzt heim
function abbruchFolge(d) {
  if (d?.weg) toast(`<b>Du machst dich auf den Heimweg nach ${esc(d.heim || 'Hause')}.</b> Ca. ${esc(dauerText(d.weg))} zu Fuß – Ankunft gegen ${clock(d.ankunft)} Uhr.`, 9000);
  else if (d?.ort_name) toast(`Du bleibst vorerst in ${esc(d.ort_name)}.`, 6000);
  loadAmt(false);
}
window.__abbruchFolge = abbruchFolge;
// ───────── Schlachten ─────────
const SCH_ART = { belagerung: 'Belagerung', feldschlacht: 'Offene Schlacht', zweikampf: 'Zweikampf' };
// Belagerung nur im Krieg oder bei geplanten Angriffen – sonst ist es ein Überfall
const schArt = (x) => (x?.art === 'belagerung' && x.echt === false ? 'Überfall' : SCH_ART[x?.art] || 'Schlacht');
let schlachtCache = [], schlachtGezeigt = new Set(), schlachtErsterLauf = true;
async function schlachtLaden() { const { data, error } = await db.rpc('schlacht_status'); if (error) { console.warn('Schlacht:', error.message); return schlachtCache; } schlachtCache = Array.isArray(data) ? data : []; return schlachtCache; }
const restText = (iso) => { const m = Math.max(0, Math.round((Date.parse(iso) - Date.now()) / 60000)); return m >= 60 ? `${Math.floor(m / 60)} Std. ${m % 60} Min.` : `${m} Min.`; };
const aussicht = (p) => (p >= 70 ? 'sehr gut' : p >= 55 ? 'gut' : p >= 45 ? 'ausgeglichen' : p >= 30 ? 'schlecht' : 'sehr schlecht');
// ───────── Statusleiste oben rechts: Schlacht, Beschäftigung, Reise – untereinander, einzeln ausblendbar ─────────
const HUD_ZU = (() => { try { return new Set(JSON.parse(localStorage.getItem('mh_hud_zu') || '[]')); } catch { return new Set(); } })();
const laufend = new Map();
function hudSpeichern() { try { localStorage.setItem('mh_hud_zu', JSON.stringify([...HUD_ZU].slice(-60))); } catch { /* egal */ } }
function hudSlot(id) {
  let st = $('hud-stack'); if (!st) { st = document.createElement('div'); st.id = 'hud-stack'; st.className = 'ui'; document.body.append(st); }
  let b = $(id); if (!b) { b = document.createElement('div'); b.id = id; b.className = 'ui hud-item'; const reihe = ['schlacht-banner', 'unterwegs-banner', 'besch-banner']; const vor = [...st.children].find((c) => reihe.indexOf(c.id) > reihe.indexOf(id)); vor ? st.insertBefore(b, vor) : st.append(b); }
  return b;
}
function hudFertig(b, key, info) {
  const x = document.createElement('button'); x.type = 'button'; x.className = 'hud-zu'; x.textContent = '×'; x.title = 'Ausblenden – im Tagebuch unter „Zu tun“ findest du es wieder';
  x.onclick = (e) => { e.stopPropagation(); HUD_ZU.add(key); hudSpeichern(); b.hidden = true; hudMessen(); if (active === 'quest' && !$('panel').hidden && postReiter === 'todo') renderPanel('quest'); };
  b.append(x); b.hidden = HUD_ZU.has(key); laufend.set(b.id, { ...info, key, el: b }); hudMessen();
}
function hudMessen() { requestAnimationFrame(() => { const st = $('hud-stack'); const h = st ? [...st.children].filter((c) => !c.hidden).reduce((a, c) => a + c.offsetHeight + 4, 0) : 0; document.documentElement.style.setProperty('--hud-h', h + 'px'); document.body.classList.toggle('hud-an', h > 0); }); }
function hudWeg(id) { $(id)?.remove(); laufend.delete(id); hudMessen(); }
function hudZeigen(id) { const l = laufend.get(id); if (!l) return; HUD_ZU.delete(l.key); hudSpeichern(); l.el.hidden = false; hudMessen(); }
async function schlachtCheck() {
  const list = await schlachtLaden();
  let b = $('schlacht-banner');
  const meine = list.find((x) => x.meine && x.status !== 'vorbei') || list.find((x) => x.betroffen && x.status !== 'vorbei');
  document.body.classList.toggle('sch-banner', !!meine);
  // Wird das eigene Dorf belagert, rüstet es sich sichtbar zum Kampf
  scene?.setKrieg?.(list.some((x) => x.betroffen && x.art === 'belagerung' && x.status !== 'vorbei' && x.seite !== 'A'));
  if (!meine) { hudWeg('schlacht-banner'); } else {
    b = hudSlot('schlacht-banner');
    const wo = meine.ort_name ? ` – ${meine.ort_name}` : '';
    const txt = meine.status === 'angekuendigt' ? `${schArt(meine)}: ${schGegen(meine)}` : meine.status === 'vorbereitung' ? `${schArt(meine)}${wo}! Noch ${restText(meine.prep_bis)} Vorbereitung${meine.hier || meine.unterwegs_hin ? '' : meine.auto ? ' · du gehst ' + clock(meine.los_um) + ' von selbst los' : meine.los_um ? ' · Aufbruch bis ' + clock(meine.los_um) : ''}` : meine.mein_kampf == null ? 'Der Kampf beginnt – du wirst gebraucht!' : 'Der Kampf läuft – warte auf die anderen';
    b.innerHTML = `<span>⚔ ${esc(txt)}</span>`; b.onclick = () => showSchlacht(meine.id);
    hudFertig(b, 'sch' + meine.id + meine.status, { label: schArt(meine), titel: txt, auf: () => showSchlacht(meine.id) });
  }
  // Beim Login öffnet sich nichts von selbst – laufende Kämpfe stehen im Postfach-Fenster
  const ersterLauf = schlachtErsterLauf; schlachtErsterLauf = false;
  for (const x of list) {
    const key = x.id + ':' + x.status;
    if (ersterLauf) { schlachtGezeigt.add(key); if (x.hilfe_von) schlachtGezeigt.add('h' + x.id); if (x.status === 'vorbei') schlachtGezeigt.add('e' + x.id); continue; }
    if ((x.betroffen || x.meine) && ['vorbereitung', 'kampf'].includes(x.status) && !schlachtGezeigt.has(key)) { schlachtGezeigt.add(key); showSchlacht(x.id); break; }
    if (x.hilfe_von && !x.meine && !schlachtGezeigt.has('h' + x.id)) { schlachtGezeigt.add('h' + x.id); toast(`<b>Eine Brieftaube von ${esc(x.hilfe_von)}:</b> „Hilf uns bei ${esc(x.ort_name)}!“ – ${esc(x.a_name)} gegen ${esc(x.v_name)}. Auf der Karte kannst du beitreten.`, 12000); }
    if (x.status === 'vorbei' && x.meine && !schlachtGezeigt.has('e' + x.id)) { schlachtGezeigt.add('e' + x.id); if (!sessionStorage.getItem('sch_e' + x.id)) { sessionStorage.setItem('sch_e' + x.id, '1'); showSchlacht(x.id); } }
  }
}
// Links steht immer die eigene Seite (Unbeteiligte: die Verteidiger), rechts die Gegenseite
const schLinks = (sc) => (sc.seite === 'A' ? 'A' : 'V');
const schGegen = (sc) => (schLinks(sc) === 'A' ? `${sc.a_name} gegen ${sc.v_name}` : `${sc.v_name} gegen ${sc.a_name}`);
// Eigene Teilnahme: drei Karten zum Antippen
const ICH_WAHL = [['hier', '🏠 Ich bleibe hier', 'Ihr macht das.'], ['nach', '⏳ Ich komme nach', 'Du brichst von selbst rechtzeitig auf.'], ['direkt', '⚔ Ich komme direkt mit', 'Du gehst sofort los.']];
function ichWahl(aktiv, wenn) {
  const d = document.createElement('div'); d.className = 'ich-wahl';
  for (const [id, t, u] of ICH_WAHL) { const b = document.createElement('button'); b.type = 'button'; b.dataset.ich = id; b.className = id === aktiv ? 'an' : ''; b.innerHTML = `<b>${t}</b><span>${u}</span>`; b.onclick = () => { if (b.classList.contains('an')) return; d.querySelectorAll('button').forEach((x) => x.classList.toggle('an', x === b)); wenn?.(id); }; d.append(b); }
  return d;
}
async function schlachtAufruf(box, s, rpc, neu) {
  const [{ data: v }, { data: info }] = await Promise.all([db.rpc('schlacht_verbuendete'), db.rpc('schlacht_dorf_info', { p_id: s.id })]);
  const verb = v || [], d = info || {}, fest = s.seite, dorf = !!d.leute && d.rechtzeitig;
  const form = document.createElement('div'); form.className = 'sch-join';
  box.append(h3(fest ? 'Verstärkung aus dem Dorf' : 'Mitmachen?'));
  if (!fest) box.append(p(`Bis ${s.ort_name} brauchst du ca. ${dauerText(s.minuten || 0).replace(/\.$/, '')}.${s.prep_bis ? ' Gekämpft wird ab ' + clock(s.prep_bis) + ' Uhr.' : ''}`, 'small'));
  const grund = !d.leute ? 'Gerade ist niemand frei.' : !d.rechtzeitig ? `Der Marsch dauert ca. ${dauerText(d.marsch || 0)}, das reicht nicht mehr.` : '';
  const wahl = (wert, titel, text, an, zu) => `<label class="small${zu ? ' muted' : ''}"><input type="radio" name="swer" value="${wert}"${an ? ' checked' : ''}${zu ? ' disabled' : ''}> <span><b>${titel}</b> – ${text}</span></label>`;
  form.innerHTML = `<div class="sch-schritt"><b>Wer geht?</b>
      ${wahl('fragen', `Ganz ${esc(d.dorf || 'dein Dorf')} fragen`, dorf ? `Jeder entscheidet selbst. Von ${d.leute} freien Leuten kommen wohl etwa ${d.erwartet} mit.` : grund, dorf, !dorf)}
      ${wahl('alle', 'Alle müssen mitkommen', !d.darf_alle ? 'Das kann nur der Dorfmeister befehlen.' : dorf ? `Alle ${d.leute} ziehen los. Wer nicht will, kämpft mit halber Kraft. Stimmung etwa −${d.stimmung}.` : grund, false, !dorf || !d.darf_alle)}
      ${verb.length ? wahl('auswahl', 'Nur Vertraute', 'Du suchst sie einzeln aus.', false) : ''}
      ${fest ? '' : wahl('allein', 'Nur ich', 'Du gehst allein.', !dorf)}
      <div class="sch-vertraute" hidden>${verb.map((x) => `<label class="small"><input type="checkbox" value="${x.id}"> ${esc(x.name)} (${esc(x.wohnort)}${x.lebensretter ? ', verdankt dir das Leben' : ''})</label>`).join('')}</div>
      <p class="small muted sch-vorrat"></p></div>`;
  let ich = fest ? 'hier' : 'nach';
  if (!fest) {
    const w = document.createElement('div'); w.className = 'sch-schritt'; w.innerHTML = '<b>Und du?</b>'; w.append(ichWahl(ich, (x) => { ich = x; zeig(); }));
    if (d.hauptquest) w.append(p(`Deine Hauptgeschichte „${d.hauptquest}“ geht vor. Mit „Ich komme nach“ brichst du danach auf.`, 'small muted'));
    form.append(w);
    form.insertAdjacentHTML('beforeend', `<div class="sch-schritt"><b>Für wen?</b><label><input type="radio" name="sseite" value="V" checked> ${esc(s.v_name)}</label><label><input type="radio" name="sseite" value="A"> ${esc(s.a_name)}</label></div>`);
  }
  form.insertAdjacentHTML('beforeend', `<div class="sch-schritt"><b>Wie?</b>
        <label class="small"><input type="radio" name="smod" value="offen" checked> <span><b>Öffentlich</b> – alle sehen, auf wessen Seite ihr steht.</span></label>
        <label class="small"><input type="radio" name="smod" value="hinterhalt"> <span><b>Hinterhalt</b> – ihr zieht vermummt los und wartet abseits. Das bringt einen Überraschungsvorteil.</span></label>
        ${fest ? '' : `<label class="small"><input type="radio" name="smod" value="geheim"> <span><b>Im Geheimen</b> (nur mit Gilde) – du kämpfst nicht, sondern schlägst vorher zu.</span></label>
        <select class="sch-geheim" hidden><option value="vergiften">Wasservorräte vergiften</option><option value="waffen">Waffen stehlen</option><option value="lager">Lager anzünden</option><option value="meucheln">Den Heerführer meucheln (gefürchtete Gilde)</option></select>`}</div>`);
  const wert = (n) => form.querySelector(`input[name=${n}]:checked`)?.value;
  const b = btn('Losschicken', true, async () => {
    const npcs = [...form.querySelectorAll('.sch-vertraute input:checked')].map((x) => +x.value);
    b.disabled = true;
    const r = await rpc('schlacht_aufruf', { p_id: s.id, p_seite: fest || wert('sseite'), p_modus: wert('smod'), p_wer: wert('swer'), p_npcs: npcs, p_ich: ich, p_geheim: form.querySelector('.sch-geheim')?.value || null });
    b.disabled = false; if (!r) return;
    if (r.geheim) toast(esc(r.geheim), 9000);
    if (r.ok === false) return;
    loadAmt(false); neu();
  });
  const zeig = () => {
    const wer = wert('swer'), n = wer === 'alle' ? d.leute : d.erwartet;
    form.querySelector('.sch-vertraute').hidden = wer !== 'auswahl';
    const g = form.querySelector('.sch-geheim'); if (g) g.hidden = wert('smod') !== 'geheim';
    form.querySelector('.sch-vorrat').textContent = ['fragen', 'alle'].includes(wer) ? `Marsch ca. ${dauerText(d.marsch || 0)} · ${wer === 'alle' ? '' : 'etwa '}${n * d.vorrat} Nahrung für unterwegs (im Lager ${d.nahrung}).` : '';
    b.textContent = ich === 'hier' ? 'Losschicken' : ich === 'nach' ? (wer === 'allein' ? 'Beitreten' : 'Losschicken und nachkommen') : 'Beitreten und losgehen';
    b.disabled = !wer || (ich === 'hier' && (wer === 'allein' || wert('smod') === 'geheim'));
  };
  form.onchange = zeig; zeig();
  form.append(row(b)); box.append(form);
}
async function showSchlacht(id) {
  await schlachtLaden(); const s = schlachtCache.find((x) => x.id === id); if (!s) { toast('Diesen Kampf gibt es nicht mehr.'); return; }
  document.querySelector('.sch-overlay')?.remove();
  const { ov, box, close } = amtOverlay(); ov.classList.add('sch-overlay'); box.classList.add('sch-box');
  const neu = () => { close(); setTimeout(() => showSchlacht(id), 150); schlachtCheck(); };
  const meineSeite = s.seite, wir = meineSeite === 'A' ? s.a_name : s.v_name, die = meineSeite === 'A' ? s.v_name : s.a_name;
  box.insertAdjacentHTML('beforeend', `<span class="amt-label">${esc(schArt(s))} · ${esc(s.ort_name)}</span><h2>${esc(schGegen(s))}</h2>${s.grund ? `<p class="small">${esc(s.grund)}</p>` : ''}`);
  const msg = p('', 'small error');
  const rpc = async (n, a) => { msg.textContent = ''; const { data, error } = await db.rpc(n, a); if (error) { msg.textContent = error.message; return null; } if (data?.text) toast(esc(data.text), 7000); return data || true; };
  // Ergebnis
  if (s.status === 'vorbei' && s.ergebnis?.ausgang === 'abgezogen') { box.append(h3('Abgezogen'), p(s.ergebnis.text || '', ''), row(btn('Schließen', true, close))); return; }
  if (s.status === 'vorbei' && s.ergebnis) {
    const e = s.ergebnis, gewonnen = meineSeite ? (meineSeite === 'V') === e.v_sieg : null;
    box.append(h3(gewonnen === null ? `${e.sieger} gewinnt` : gewonnen ? 'Sieg!' : 'Niederlage'), p(e.text, ''), p(`Aussichten vor dem Würfeln: ${e.p} % – gewürfelt: ${e.wurf}`, 'small muted'));
    box.append(row(btn('Schließen', true, close))); return;
  }
  // Kräfteverhältnis
  const c = s.chance, kr = s.kraefte || {};
  const anteil = c ? (meineSeite === 'A' ? 100 - c.anteil_v : c.anteil_v) : Math.round(100 * kr.schaetzung_v / Math.max(1, kr.schaetzung_v + kr.schaetzung_a));
  const bar = document.createElement('div'); bar.className = 'sch-bar'; bar.innerHTML = `<i style="width:${anteil}%"></i><span>${esc(meineSeite ? wir : s.v_name)}</span><span>${esc(meineSeite ? die : s.a_name)}</span>`;
  box.append(h3('Kräfteverhältnis'), bar);
  const gegnerZahl = meineSeite === 'A' ? kr.schaetzung_v : kr.schaetzung_a;
  if (meineSeite) box.append(p(`${kr.genau ? 'Die Kundschafter zählen' : 'Vom Blick über die Mauer: etwa'} ${gegnerZahl} Kämpfer auf der Gegenseite.${c ? ' Aussichten: ' + aussicht(meineSeite === 'A' ? 100 - c.p : c.p) + '.' : ''}`, 'small'));
  const seiten = document.createElement('div'); seiten.className = 'sch-seiten';
  const liste = (titel, arr) => { const d = document.createElement('div'); d.innerHTML = `<b>${esc(titel)}</b>`; const ul = document.createElement('ul'); ul.className = 'small';
    for (const t of arr || []) { const li = document.createElement('li'); li.textContent = `${t.name}${t.herkunft && t.typ !== 'ort' ? ' aus ' + t.herkunft : ''}${t.kaempfer > 1 ? ' (' + t.kaempfer + ')' : ''}${t.abgezogen ? ' – abgezogen' : t.vor_ort === false ? ' – nicht vor Ort' : t.unterwegs ? ' – unterwegs' : ''}${t.modus === 'hinterhalt' ? ' – im Hinterhalt' : t.modus === 'geheim' ? ' – im Geheimen' : ''}`; ul.append(li); }
    if (!ul.children.length) ul.innerHTML = '<li class="muted">Noch keine Verstärkung</li>'; d.append(ul); return d; };
  if (schLinks(s) === 'A') seiten.append(liste(s.a_name, kr.a), liste(s.v_name, kr.v)); else seiten.append(liste(s.v_name, kr.v), liste(s.a_name, kr.a));
  box.append(seiten);
  if (c && meineSeite) {
    const f = (c.faktoren || []).map((x) => ({ ...x, pp: meineSeite === 'A' ? -x.pp : x.pp }));
    const plus = f.filter((x) => x.pp > 0), minus = f.filter((x) => x.pp < 0);
    const vn = document.createElement('div'); vn.className = 'sch-faktoren';
    vn.innerHTML = `<div class="plus"><b class="sch-fkopf">Für ${esc(wir)}</b>${plus.map((x) => `<div>+ ${esc(x.text)}</div>`).join('') || '<div class="muted">Noch keine Vorteile</div>'}</div><div class="minus"><b class="sch-fkopf">Für ${esc(die)}</b>${minus.map((x) => `<div>+ ${esc(x.text)}</div>`).join('') || '<div class="muted">Noch keine Vorteile</div>'}</div>`;
    box.append(h3('Vor- und Nachteile'), vn);
    if (s.gefahr && meineSeite === 'V' && s.art === 'belagerung') box.append(p('Lebensgefahr: Geht dieser Kampf schlecht aus, könnten Dorfbewohner sterben. Wer Kinder und Alte in Sicherheit bringt, verringert das.', 'small sch-gefahr'));
  }
  // Reise zum Kampfort: wann losgehen, automatisch aufbrechen
  if (meineSeite && ['angekuendigt', 'vorbereitung'].includes(s.status)) {
    const rz = document.createElement('div'); rz.className = 'sch-reise';
    rz.append(h3(`Zur Schlacht nach ${s.ort_name}`));
    if (s.hier) rz.append(p(`Du bist schon in ${s.ort_name}. Bleib bis zum Kampfbeginn${s.prep_bis ? ' um ' + clock(s.prep_bis) + ' Uhr' : ''} hier – oder lass dich rechtzeitig zurückbringen, wenn du vorher noch woanders hin willst.`, 'small'));
    else if (s.unterwegs_hin) rz.append(p(`Du bist auf dem Weg nach ${s.ort_name}${s.ankunft_bei ? ' – Ankunft gegen ' + clock(s.ankunft_bei) + ' Uhr' : ''}.`, 'small'));
    else {
      const spaet = s.los_um && Date.parse(s.los_um) < Date.now();
      rz.append(p(`Von hier bis ${s.ort_name}: ca. ${dauerText(s.minuten || 0)} zu Fuß. ${s.los_um ? (spaet ? 'Du müsstest schon unterwegs sein – brich jetzt auf, sonst kommst du zu spät.' : `Brich spätestens um ${clock(s.los_um)} Uhr auf, um rechtzeitig zum Kampfbeginn (${clock(s.prep_bis)} Uhr) dort zu sein.`) : ''} Bis dahin kannst du alles andere tun.`, 'small'));
    }
    const jetzt = s.hier || s.unterwegs_hin ? 'direkt' : s.auto ? 'nach' : 'hier';
    rz.append(ichWahl(jetzt, async (w) => { const r = await rpc('schlacht_teilnahme', { p_id: s.id, p_wahl: w }); if (r) { loadAmt(false); neu(); } }));
    rz.append(p(s.hauptquest ? `Deine Hauptgeschichte „${s.hauptquest}“ geht vor. Danach brichst du auf.` : s.auto ? 'Du brichst von selbst rechtzeitig auf, mit 10 Minuten Puffer. Üben, Reisen und Nebenquests enden dann; nur eine Hauptquest geht vor.' : 'Du bleibst gerade hier. Entschieden wird dann ohne dein Zutun.', 'small muted'));
    box.append(rz);
  }
  // Vorbereitung
  if (meineSeite && s.status === 'angekuendigt') box.append(p('Die Vorbereitung beginnt, sobald die Verteidiger davon erfahren – spätestens nach zwei Tagen.', 'small muted'));
  if (meineSeite && s.status === 'vorbereitung') {
    box.append(h3(`Vorbereitung – noch ${restText(s.prep_bis)}`), p(`Jede Aufgabe kostet echte Zeit, und du kannst immer nur eine auf einmal angehen. Alles schaffst du nicht – wähle, was am meisten hilft. Die Aufgabe läuft im Hintergrund weiter: Du kannst reisen und alles andere tun.${!s.angekommen ? ' Du bist nicht vor Ort: Boten richten es für dich aus, das dauert ein Viertel länger.' : ''}`, 'small muted'));
    const laeuft = (s.aufgaben || []).find((a) => !a.fertig);
    if (laeuft) box.append(p(`Gerade dabei: ${(s.katalog.find((k) => k.id === laeuft.aufgabe) || {}).name} – fertig um ${clock(laeuft.bis)} Uhr.`, 'small'));
    const kat = document.createElement('div'); kat.className = 'sch-katalog';
    const restMin = (Date.parse(s.prep_bis) - Date.now()) / 60000;
    for (const k of s.katalog || []) {
      const fertig = (s.aufgaben || []).find((a) => a.aufgabe === k.id && a.fertig);
      const d = document.createElement('div'); d.className = 'sch-aufgabe' + (k.erledigt ? ' erledigt' : '');
      d.innerHTML = `<b>${esc(k.name)}</b> <span class="small muted">· ${dauerText(k.min)}${k.risiko >= 0.25 ? ' · riskant' : k.risiko >= 0.1 ? ' · etwas Risiko' : ''}${k.andere ? ' · schon von ' + esc(k.andere) : ''}</span><div class="small">${esc(fertig ? fertig.text : k.text)}</div>`;
      if (!k.erledigt) { const fern = !s.angekommen, min = Math.ceil(k.min * (fern ? 1.25 : 1)); const b2 = btn(fern ? `Per Boten angehen · ${dauerText(min)}` : 'Angehen', false, async () => { if (await rpc('schlacht_aufgabe', { p_id: s.id, p_aufgabe: k.id })) neu(); }); b2.disabled = !!laeuft || min > restMin; d.append(b2); }
      kat.append(d);
    }
    box.append(kat);
    // Beistand verbündeter Höfe (nur für den Herrscher eines Reichs im Krieg)
    const bs = document.createElement('div'); box.append(bs);
    db.rpc('krieg_beistand_info', { p_id: s.id }).then(({ data }) => {
      if (!data?.length || !bs.isConnected) return;
      bs.append(h3('Beistand verbündeter Höfe'), p('Als Herrscher kannst du jeden Verbündeten in diesem Krieg einmal je Schlacht um Truppen bitten. Ob er zusagt, hängt von seiner Gunst ab – und eine Zusage kostet Gunst. Bekommst du Hilfe, ruft auch die Gegenseite ihre Verbündeten.', 'small muted'));
      for (const h of data) {
        const t = h.gefragt ? (h.ja ? `${h.herrscher} hat Truppen geschickt.` : `${h.herrscher} hat abgelehnt.`) : h.zu_spaet ? `Von dort ca. ${dauerText(h.minuten).replace(/\.$/, '')} – die Truppen kämen zu spät.` : `${h.gunst}. Aussicht: ${h.aussicht}. Anmarsch ca. ${dauerText(h.minuten).replace(/\.$/, '')}.`;
        const b3 = btn(`👑 ${h.name} um Beistand bitten`, false, async () => { b3.disabled = true; const r = await rpc('krieg_beistand_bitten', { p_id: s.id, p_reich: h.reich }); if (r) { toast(r.text, 12000); neu(); } else b3.disabled = false; });
        b3.disabled = !!h.gefragt || !!h.zu_spaet;
        bs.append(p(t, 'small'), row(b3));
      }
    });
    // Brieftauben an Mitspieler
    const sp = document.createElement('div'); box.append(sp);
    db.rpc('gilde_spieler_liste').then(({ data }) => {
      if (!data?.length || !sp.isConnected) return;
      const sel = document.createElement('select'); sel.innerHTML = data.map((x) => `<option value="${x.id}">${esc(x.name)} (${esc(x.wohnort || '?')})</option>`).join('');
      sp.append(p('Mitspieler per Brieftaube um Hilfe bitten:', 'small'), row(sel, btn('Brieftaube schicken', false, () => rpc('schlacht_hilfe_rufen', { p_id: s.id, p_an: sel.value }))));
    });
  }
  // Das Reich zusammentrommeln (für wen ein Reich führt, auch ohne selbst mitzukämpfen)
  if (['angekuendigt', 'vorbereitung'].includes(s.status) && s.art !== 'zweikampf') {
    const ag = document.createElement('div'); ag.className = 'aufgebot'; box.append(ag);
    db.rpc('reich_aufgebot_info', { p_id: s.id }).then(({ data: d }) => {
      if (!d?.darf || !ag.isConnected) return;
      const uhr = (t) => new Date(t).toLocaleTimeString('de-DE', { timeZone: 'Europe/Berlin', hour: '2-digit', minute: '2-digit' });
      ag.append(h3('Das Reich zusammentrommeln'), p(`Schick Brieftauben von ${d.sender} an die Orte von ${d.reich_name}, die nächsten zuerst. Jeder Ort berät selbst, ob und wie viele Leute er schickt: Lehen fast immer, Dörfer je nach Beziehung, Wohlstand und Wesen, kleine Orte ein, zwei Leute. Wer zusagt, marschiert los und zählt, wenn er vor dem Kampf ankommt. Insgesamt kommen höchstens etwa ${String(d.obergrenze).replace('.', ',')} an Stärke dazu (die Hälfte des Gegners, jetzt ${String(d.gegner).replace('.', ',')} gegen eure ${String(d.eigen).replace('.', ',')}).`, 'small muted'));
      if (d.gerufen.length) {
        const jetzt = Date.now(), ul = document.createElement('ul'); ul.className = 'small ag-liste';
        const zus = d.gerufen.filter((g) => g.status === 'zusage'), leute = zus.reduce((a, g) => a + (g.mann || 0), 0);
        ul.innerHTML = d.gerufen.map((g) => {
          const t = Date.parse(g.taube_an) > jetzt ? `🕊 Taube unterwegs, kommt gegen ${uhr(g.taube_an)} Uhr an`
            : g.status === 'offen' ? '… berät sich'
            : g.status === 'zusage' ? `⚔ schickt ${g.mann} ${g.mann === 1 ? 'Mann' : 'Leute'}${g.ankunft ? (Date.parse(g.ankunft) > jetzt ? `, Ankunft ${uhr(g.ankunft)} Uhr` : ', angekommen') : ''}`
            : g.status === 'vorbei' ? 'zu spät, der Kampf läuft' : `✗ ${g.grund || 'abgesagt'}`;
          return `<li class="ag-${g.status}"><b>${esc(g.name)}</b>: ${esc(t)}</li>`;
        }).join('');
        ag.append(p(`${d.gerufen.length} ${d.gerufen.length === 1 ? 'Ort' : 'Orte'} gefragt · ${zus.length} Zusagen, zusammen ${leute} Leute.${d.gegenruf ? ` Auch die Gegenseite hat Boten ausgeschickt: ${d.gegenruf} ${d.gegenruf === 1 ? 'Ort folgt' : 'Orte folgen'} ihr.` : ''}`, 'small'), ul);
      }
      const K = d.kandidaten || [];
      if (!d.offen || !K.length) { if (!d.gerufen.length) ag.append(p('In deinem Reich gibt es keinen Ort, den du fragen könntest.', 'small muted')); return; }
      const sl = document.createElement('input'); sl.type = 'range'; sl.min = 1; sl.max = K.length; sl.value = Math.min(K.length, d.gerufen.length ? K.length : 8);
      const info = document.createElement('p'); info.className = 'small';
      const zeig = () => {
        const n = +sl.value, w = K.slice(0, n), spaet = w.filter((k) => !k.rechtzeitig).length, lehen = w.filter((k) => k.lehen).length, klein = w.filter((k) => k.klein).length;
        info.innerHTML = `<b>${n} ${n === 1 ? 'Brieftaube' : 'Brieftauben'}</b> an ${esc(w.slice(0, 4).map((k) => k.name).join(', '))}${n > 4 ? ` und ${n - 4} weitere` : ''}. Die erste kommt nach etwa ${Math.min(...w.map((k) => k.taube))} Min. an, die letzte nach ${Math.max(...w.map((k) => k.taube))} Min.${lehen ? ` Darunter ${lehen} ${lehen === 1 ? 'Lehen' : 'Lehen'}.` : ''}${klein ? ` ${klein} kleine Orte schicken höchstens ein, zwei Leute.` : ''}${spaet ? ` <span class="neg">${spaet} kämen vermutlich zu spät.</span>` : ''}`;
      };
      sl.oninput = zeig; zeig();
      const b = btn(d.gerufen.length ? '🕊 Weitere Brieftauben schicken' : '🕊 Das Reich um Unterstützung rufen', true, async () => {
        b.disabled = true; const r = await rpc('reich_aufgebot_rufen', { p_id: s.id, p_anzahl: +sl.value });
        if (r) { toast(esc(r.text), 10000); neu(); } else b.disabled = false;
      });
      const lab = document.createElement('label'); lab.className = 'small ag-schieber'; lab.append('Wie viele Orte fragen? ', sl);
      ag.append(lab, info, row(b));
    });
  }
  // Die Gilde rufen
  if (meineSeite && ['angekuendigt', 'vorbereitung'].includes(s.status) && s.art !== 'zweikampf') {
    const gz = document.createElement('div'); box.append(gz);
    db.rpc('gilde_schatten').then(({ data: sch }) => {
      if (!sch || !gz.isConnected) return;
      const gerufen = [...(kr.v || []), ...(kr.a || [])].some((t) => t.typ === 'ort' && /Zeichen|Gilde/.test(t.name) && (t.name.includes(sch.gilde) || t.name.includes(sch.zeichen)));
      gz.append(h3(sch.geheim ? 'Die Bruderschaft rufen' : 'Die Gilde rufen'));
      if (sch.stufe < 1) { gz.append(p(`Deine Gilde wirft noch keinen Schatten (${sch.naechste}). Erst dann kommt sie, wenn du rufst.`, 'small muted')); return; }
      if (gerufen) { gz.append(p('Deine Gilde steht schon an deiner Seite.', 'small')); return; }
      gz.append(p(`Deine Gilde ist ${sch.wort}. Ihre freien Leute kämpfen mit${sch.stufe >= 2 ? ' – und beim Gegner verlieren manche den Mut, wenn sie hören, wer auf deiner Seite steht' : ''}. Einmal pro Kampf.`, 'small'));
      const b = btn(sch.geheim ? 'Das Zeichen senden' : 'Die Gilde rufen', true, async () => { b.disabled = true; if (await rpc('gilde_schlacht_rufen', { p_id: s.id })) neu(); else b.disabled = false; });
      gz.append(row(b));
    });
  }
  // Kampf
  if (meineSeite && s.status === 'kampf') {
    if (s.mein_kampf != null) box.append(p(`Du hast gekämpft (${s.mein_kampf >= 0 ? '+' : ''}${Math.round(s.mein_kampf)} auf die Aussichten). Sobald alle gekämpft haben, fällt die Entscheidung – spätestens ${s.entscheid_bis ? 'um ' + clock(s.entscheid_bis) + ' Uhr' : '12 Stunden nach dem ersten Kampf'}. Wer bis dahin nicht gekämpft hat, zählt nicht mit. Bis dahin kannst du alles andere tun.`, 'small'));
    else if (!s.angekommen || s.unterwegs_hin) box.append(p(`Du bist noch auf dem Weg nach ${s.ort_name}${s.ankunft_bei ? ' – Ankunft gegen ' + clock(s.ankunft_bei) + ' Uhr' : ''}. Danach kannst du kämpfen.`, 'small muted'));
    else if (!s.hier) box.append(p(`Gekämpft wird in ${s.ort_name}. Bis dorthin sind es ca. ${dauerText(s.minuten || 0)} zu Fuß – entschieden wird spätestens um ${clock(s.entscheid_bis || s.ende_bis)} Uhr. Wer bis dahin nicht gekämpft hat, zählt nicht mit.`, 'small'),
      row(btn(`Hinreisen · ca. ${dauerText(s.minuten || 0)}`, true, async () => { const r = await rpc('reise_start', { p_ziel: s.ort }); if (r) { toast(`Du brichst auf – Ankunft gegen ${clock(r.ankunft)} Uhr.`, 8000); loadAmt(false); neu(); } })));
    else box.append(p('Je länger du durchhältst, desto besser stehen die Aussichten: Überlebst du die ganze Zeit, hilft das stark – fällst du früh, schadet es. Entschieden wird am Ende trotzdem mit einem Würfel.', 'small'),
      row(btn(`In den Kampf (${s.art === 'zweikampf' ? 10 : 15} Min.)`, true, async () => {
        close(); const dauer = s.art === 'zweikampf' ? 600 : 900; const { data: kw } = await db.rpc('kampf_werte');
        const res = await playBattle({ titel: `${schArt(s)} bei ${s.ort_name}`, text: s.grund || '', dauer, schwer: anteil >= 60 ? 1 : anteil >= 40 ? 2 : 3, gegner: s.gegner || 'banditen', ort: 'wald', eigen: s.gegner_reich, wetter: s.wetter, stunde: new Date().getHours(), heroPlan: heroPlan(), meta: kw || {} });
        const { data, error } = await db.rpc('schlacht_kampf_ende', { p_id: s.id, p_zeit: Math.round(res?.zeit || 0), p_dauer: dauer, p_sieg: !!res?.sieg });
        if (error) toast(esc(error.message)); else toast(`<b>${data.mod >= 0 ? 'Gut gekämpft!' : 'Hart getroffen.'}</b> ${data.mod >= 0 ? '+' : ''}${Math.round(data.mod)} auf die Aussichten.`, 8000);
        refreshHero(true); setTimeout(() => showSchlacht(s.id), 400);
      })));
  }
  // Beitreten oder (wer schon dabei ist) das eigene Dorf nachholen
  const offen = ['angekuendigt', 'vorbereitung'].includes(s.status) && s.art !== 'zweikampf' && !s.betroffen;
  if (offen && !meineSeite) await schlachtAufruf(box, s, rpc, neu);
  else if (offen && !s.gesandt) { const halt = document.createElement('div'); const b = btn('📯 Leute aus dem Dorf dazuholen', false, async () => { b.disabled = true; await schlachtAufruf(halt, s, rpc, neu); b.parentElement.remove(); }); box.append(row(b), halt); }
  box.append(msg, row(btn('Schließen', false, close)));
}
// Rammbock & Belagerungsgerät: Haken im Angriffsdialog (nur mit Belagerungswerkstatt)
async function geraetHaken() {
  const { data: o } = await db.rpc('angriff_optionen');
  if (!o?.werkstatt) return null;
  const lab = document.createElement('label'); lab.className = 'small geraet-haken';
  const genug = (o.holz || 0) >= o.kosten;
  lab.innerHTML = `<input type="checkbox"${genug ? '' : ' disabled'}> 🪵 <b>Rammbock und Belagerungsgerät mitnehmen</b> (${o.kosten} Holz${genug ? '' : ` – ihr habt nur ${o.holz}`}). Stark gegen Tore und Mauern${o.zeugmeister ? ', vom Zeugmeister besonders wuchtig gebaut' : ''} – aber langsam: Gekämpft wird erst nach 18 statt 12 Stunden.`;
  return lab;
}
async function angriffPlanen(o) {
  const d = (await diplOrte()).find((x) => x.id === o.id);
  const ohne = d && d.stufe >= 0;
  const haken = await geraetHaken();
  if (!(await bestaetige({ titel: `Angriff auf ${o.name}?`, text: `Deine Leute ziehen mit dir gegen ${o.name}. Beide Seiten haben 12 Stunden zur Vorbereitung, dann wird gekämpft.${ohne ? ` Ihr steht mit ${o.name} nicht in Feindschaft (${d.name_stufe}) – ein Überfall ohne Grund kostet dich Ansehen und das Vertrauen der Nachbarn.` : ''}`, ja: 'Angreifen', extra: haken }))) return;
  const { data, error } = await db.rpc('schlacht_angriff_mit', { p_ziel: o.id, p_erobern: false, p_geraet: !!haken?.querySelector('input')?.checked });
  if (error) { toast(esc(error.message)); return; }
  toast(esc(data.text), 8000); await schlachtCheck(); showSchlacht(data.id);
}
async function zweikampfFordern(o) {
  const { data } = await db.rpc('gilde_spieler_liste'); const dort = (data || []).filter((x) => x.wohnort === o.name);
  if (!dort.length) { toast('Hier wohnt niemand, den du fordern könntest.'); return; }
  const g = dort[0];
  if (!(await bestaetige({ titel: `${g.name} herausfordern?`, text: `Ein Zweikampf vor allen Leuten. Beide habt ihr 12 Stunden zur Vorbereitung, dann kämpft jeder seinen Kampf. Wer verliert, verliert vor allem an Ansehen.`, ja: 'Herausfordern' }))) return;
  const { data: r, error } = await db.rpc('schlacht_fordern', { p_gegner: g.id });
  if (error) { toast(esc(error.message)); return; }
  toast(esc(r.text), 8000); schlachtCheck();
}
// Rechtsklick / langes Drücken: kleines Menü mit allem, was man hier tun könnte
function kontextMenu(x, y, titel, items) {
  document.querySelector('.kmenu')?.remove();
  const m = document.createElement('div'); m.className = 'kmenu ui'; document.body.append(m);
  const h = document.createElement('div'); h.className = 'kmenu-h'; h.textContent = titel; m.append(h);
  const fill = (list) => {
    m.querySelectorAll('.kmenu-i, .kmenu-info').forEach((e) => e.remove());
    for (const it of list) {
      if (!it) continue;
      if (!it.onclick) { const d = document.createElement('div'); d.className = 'kmenu-info'; d.innerHTML = it.html || esc(it.text); m.append(d); continue; }
      const b = document.createElement('button'); b.type = 'button'; b.className = 'kmenu-i'; b.innerHTML = `${esc(it.text)}${it.sub ? `<span>${esc(it.sub)}</span>` : ''}`; b.disabled = !!it.disabled;
      b.onclick = () => { m.remove(); it.onclick(); }; m.append(b);
    }
    const r = m.getBoundingClientRect(); m.style.left = Math.max(6, Math.min(innerWidth - r.width - 6, x)) + 'px'; m.style.top = Math.max(6, Math.min(innerHeight - r.height - 6, y)) + 'px';
  };
  fill(Array.isArray(items) ? items : [{ text: '…' }]);
  if (items && typeof items.then === 'function') items.then((l) => m.isConnected && fill(l));
  const weg = (e) => { if (e.type === 'keydown' ? e.key === 'Escape' : !m.contains(e.target)) { m.remove(); removeEventListener('pointerdown', weg, true); removeEventListener('keydown', weg); } };
  setTimeout(() => { addEventListener('pointerdown', weg, true); addEventListener('keydown', weg); }, 0);
  return m;
}
let peopleCache = null, peopleAt = 0;
async function personInfo(id) { if (!peopleCache || Date.now() - peopleAt > 60000) { const { data } = await db.rpc('get_people_notes'); peopleCache = Array.isArray(data) ? data : []; peopleAt = Date.now(); } return peopleCache.find((x) => +x.id === +id); }
function szeneKontext(h) {
  if (h.kind === 'brett') return kontextMenu(h.x, h.y, 'Schwarzes Brett', [{ text: 'Neuigkeiten lesen', onclick: () => showDorfLog(true) }, { text: 'Zu den Quests', onclick: () => openMenu('quests') }]);
  if (h.kind === 'building') {
    const bi = buildingInfo(h.sprite);
    return kontextMenu(h.x, h.y, bi.name, [{ text: bi.stufe }, bi.workers.length ? { text: 'Hier arbeiten: ' + bi.workers.join(', ') } : null,
      { text: 'Näher ansehen', onclick: () => scene.select({ kind: 'building', sprite: h.sprite }) }, { text: 'Dorf-Übersicht', onclick: () => openMenu('dorf') }]);
  }
  const pp = h.person;
  if (pp.namenlos) return kontextMenu(h.x, h.y, pp.job, [{ text: 'Ihren Namen kennst du noch nicht.' }, { text: 'Kamera folgen', onclick: () => scene.select({ kind: 'villager', person: pp }) }]);
  return kontextMenu(h.x, h.y, pp.name, personInfo(pp.id).then((x) => [
    x ? { html: `${esc(pp.job || x.beruf || '')}<br>Beziehung: <b>${esc(x.stufe_name)}</b>${x.stufe != null ? ` (${x.stufe > 0 ? '+' : ''}${x.stufe})` : ''}` } : { text: pp.job || '' },
    { text: 'Ansprechen', onclick: () => startTalk(pp) },
    { text: 'Kamera folgen', onclick: () => scene.select({ kind: 'villager', person: pp }) },
    { text: 'Im Notizbuch nachlesen', onclick: () => { diplReiter = 'leute'; openMenu('diplomatie'); } },
  ]));
}
async function karteKontext(o, x, y) {
  kontextMenu(x, y, o.name, (async () => {
    if (o.art === 'sonder') {
      const typ = (o.spezial || [])[0];
      if (!bauOrte) await bauauftragInfo();
    if (bauOrte?.has(o.id)) out.push({ text: '🕊 Bauauftrag schicken', sub: 'mit oder ohne Rohstoffe', onclick: async () => { const bi = await bauauftragInfo(), bo = bi?.orte?.find((x) => x.id === o.id); if (!bo) return; weltkarte?.schliessen?.(); if (bo.unterwegs) toast(`Nach ${esc(bo.name)} ist schon ein Auftrag unterwegs, an gegen ${uhrzeit(bo.unterwegs.an)} Uhr.`); else bauauftragDialog(bo, bi); } });
    if (reichGruender === null) reichGruender = (await db.rpc('mein_gegruendetes_reich')).data || '';
      const einl = reichGruender && o.reich !== reichGruender ? [{ text: '👑 In dein Reich einladen', sub: 'Questort · +15 Macht, kleine Vorteile', onclick: () => { weltkarte?.schliessen?.(); reichEinladungOeffnen(o.id); } }] : [];
      const z = await reiseZiele(), ziel = (z?.ziele || []).find((q) => q.id === o.id), out = [{ html: `<span class="muted">${esc(SONDER_NAME[typ] || 'Ort')}${istQuestOrt(o) ? ' · hierhin führt eine Geschichte' : ' · einmal pro Woche etwas Besonderes'}</span>` }];
      if (ziel?.hier) out.push({ text: 'Ort ansehen', onclick: () => { weltkarte?.schliessen?.(); openOrt(); } });
      else if (ziel) out.push({ text: ziel.aktuelles_ziel ? 'Hier gehst du gerade hin' : z.zustand === 'weg' ? 'Stattdessen hierhin' : 'Hinreisen', sub: 'ca. ' + dauerText(ziel.minuten), disabled: ziel.aktuelles_ziel || !['daheim', 'ort', 'weg'].includes(z.zustand), onclick: () => reisen(ziel, z) });
      out.push({ text: 'Alles über den Ort', onclick: () => weltkarte?.karte?.(o) });
      out.push(...einl);
      return out;
    }
    const [z, kampf, dipl, rang] = await Promise.all([reiseZiele(), db.rpc('welt_kampf_info', { p_ort: o.id }).then((r) => r.data || []), diplOrte(), rangliste()]);
    const ziel = (z?.ziele || []).find((q) => q.id === o.id), d = dipl.find((q) => q.id === o.id), rg = rang.find((q) => q.id === o.id), out = [];
    if (rg) out.push({ html: `Rang <b>${rg.rang}.</b>${rg.vorher && rg.vorher !== rg.rang ? (rg.vorher > rg.rang ? ' <span class="rang-auf">▲</span>' : ' <span class="rang-ab">▼</span>') : ''}` });
    if (d) out.push({ html: `Zu deinem Dorf: <b>${esc(d.name_stufe)}</b> (${d.stufe > 0 ? '+' : ''}${d.stufe})` });
    if (ziel?.hier) { out.push({ text: z.zustand === 'ort' ? 'Hier bist du gerade.' : 'Hier ist dein Zuhause.' }); if (z.zustand === 'ort') out.push({ text: 'Ort ansehen', onclick: () => { weltkarte?.schliessen?.(); openOrt(); } }); }
    else if (ziel) out.push({ text: ziel.aktuelles_ziel ? 'Hier gehst du gerade hin' : z.zustand === 'weg' ? (ziel.heim ? 'Stattdessen heimreisen' : 'Stattdessen hierhin') : ziel.heim ? 'Heimreisen' : 'Hinreisen', sub: 'ca. ' + dauerText(ziel.minuten) + (z.zustand === 'weg' && !ziel.aktuelles_ziel ? ' ab hier' : ''), disabled: ziel.aktuelles_ziel || !['daheim', 'ort', 'weg'].includes(z.zustand), onclick: () => reisen(ziel, z) });
    if (ziel && !ziel.hier && !['daheim', 'ort', 'weg'].includes(z?.zustand)) out.push({ text: z.zustand === 'quest' ? 'Gerade bist du auf einer Reise.' : 'Wähle erst deinen Weg nach dem Abenteuer.' });
    for (const k of kampf) {
      if (k.fehde) {
        const frei = ['daheim', 'ort'].includes(z?.zustand);
        if (k.meine_seite || k.geholfen) out.push({ text: `⚔ Fehde mit ${k.gegen} – du hast schon für ${k.meine_seite === 'a' ? k.a_name : k.b_name} gekämpft.` });
        else if (k.hier) out.push({ text: `⚔ Für ${k.fuer} kämpfen`, sub: `Fehde gegen ${k.gegen}`, onclick: () => kartenKampf(k) });
        else out.push({ text: `⚔ Für ${k.fuer} kämpfen`, sub: ziel && frei ? `erst hinreisen · ca. ${dauerText(ziel.minuten)}` : 'nur vor Ort möglich', disabled: !(ziel && frei), onclick: () => reisen(ziel, z) });
        continue;
      }
      out.push(k.geholfen ? { text: `⚔ ${k.text} – du hast hier schon gekämpft.` } : k.hier ? { text: '⚔ Mitkämpfen', sub: k.text, onclick: () => kartenKampf(k) } : { text: `⚔ ${k.text} – mitkämpfen kannst du nur vor Ort.` });
    }
    const gs = gildeCache || (await gildeStatus());
    if (gs?.gilde && ['meister', 'gildenmeister'].includes(gs.ich?.rang) && !ziel?.hier && !(gs.auftraege || []).some((a) => a.status === 'werbung'))
      out.push({ text: `${(ZEICHEN[gs.gilde.zeichen] || ZEICHEN.feder)[1]} Gildenauftrag planen`, sub: gs.gilde.name, onclick: () => { weltkarte?.schliessen?.(); gildeAuftragDialog(o); } });
    for (const sc of (await schlachtLaden()).filter((x) => x.ort === o.id && x.status !== 'vorbei')) out.push({ text: `⚔ ${schArt(sc)}: ${schGegen(sc)}`, sub: sc.meine ? 'du bist dabei' : 'ansehen / beitreten', onclick: () => { weltkarte?.schliessen?.(); showSchlacht(sc.id); } });
    if (!ziel?.hier && ['dorf', 'burg', 'stadt', 'grossstadt', 'kloster'].includes(o.art) && o.id !== z?.heim && !o.herr_ich) out.push({ text: '⚔ Angriff planen', sub: 'Belagerung', onclick: () => { weltkarte?.schliessen?.(); angriffPlanen(o); } });
    if (!ziel?.hier && o.spieler && !o.spieler.ich) out.push({ text: '⚔ Zum Zweikampf fordern', onclick: () => { weltkarte?.schliessen?.(); zweikampfFordern(o); } });
    if (o.spieler && !o.spieler.ich) out.push({ text: `🎁 ${o.spieler.name} helfen`, sub: 'Vorräte, Gegenstände, Bewaffnete', onclick: () => { weltkarte?.schliessen?.(); hilfeOeffnen(o.id); } });
    if (o.id !== z?.heim && !(o.spieler?.ich)) {
      const hb = (handelCache && Date.now() - handelCache.t < 60000 ? handelCache.d : (handelCache = { t: Date.now(), d: (await db.rpc('handel_status')).data }).d)?.abkommen?.find((a) => a.partner === o.id && ['aktiv', 'angefragt'].includes(a.status));
      if (hb?.status === 'aktiv') out.push({ text: '⇄ Handelsabkommen besteht', sub: 'ansehen', onclick: () => { weltkarte?.schliessen?.(); diplReiter = 'handel'; openMenu('diplomatie'); } });
      else if (hb) out.push({ text: '⇄ Handelsabkommen angefragt', sub: 'wartet auf Antwort', onclick: () => { weltkarte?.schliessen?.(); diplReiter = 'handel'; openMenu('diplomatie'); } });
      else out.push({ text: '⇄ Handelsabkommen anbieten', sub: d ? dauerText(d.minuten) : '', onclick: () => { handelCache = null; handelAnbieten(o); } });
    }
    if (reichGruender === null) reichGruender = (await db.rpc('mein_gegruendetes_reich')).data || '';
    if (reichGruender && o.reich && o.reich !== 'frei' && o.reich !== reichGruender && o.id !== z?.heim) out.push({ text: '⚔ Krieg erklären', sub: 'dem Reich dieses Orts', onclick: () => { weltkarte?.schliessen?.(); kriegErklaerenOeffnen(o.reich); } });
    if (reichGruender && o.id !== z?.heim && ['dorf', 'kloster'].includes(o.art) && o.reich !== reichGruender) out.push({ text: '👑 In dein Reich einladen', sub: 'abwägen lassen, überzeugen', onclick: () => { weltkarte?.schliessen?.(); reichEinladungOeffnen(o.id); } });
    const li = o.id !== z?.heim ? (await db.rpc('lehen_info', { p_ort: o.id })).data : null;
    if (li?.moeglich) {
      if (li.laeuft) out.push(li.meine ? { text: '🤝 Lehenseid: deine Werbung', sub: 'ansehen', onclick: () => { weltkarte?.schliessen?.(); lehenOeffnen(); } } : { text: `🤝 ${li.von} wirbt um ${o.name}` });
      else out.push({ text: '🤝 Um den Lehenseid werben', sub: li.ok ? 'friedlich – braucht einige Tage' : 'Voraussetzungen ansehen', onclick: () => lehenStartDialog(o, li) });
    }
    if (o.id !== z?.heim && !o.herr_ich) out.push({ text: '⚑ Erobern', sub: o.herr ? 'gehört ' + o.herr : 'Feldzug', onclick: () => { weltkarte?.schliessen?.(); eroberungPlanen(o); } });
    if (o.spieler?.ich && o.herr && !o.herr_ich) out.push({ text: '⚑ Befreien', sub: 'gegen ' + o.herr, onclick: () => { weltkarte?.schliessen?.(); eroberungPlanen(o); } });
    out.push({ text: 'Alles über den Ort', onclick: () => weltkarte?.karte?.(o) });
    return out;
  })());
}

function showSelCard(obj) {
  const card = $('selcard'); clearInterval(selTimer);
  if (!obj) { card.hidden = true; return; }
  hideTip(); card.hidden = false; card.innerHTML = '';
  const close = document.createElement('button'); close.className = 'px-btn icon sc-close'; close.textContent = '✕'; close.onclick = () => scene.select(null); card.append(close);
  if (obj.kind === 'villager' && obj.person?.spieler) {
    const p = obj.person, head = document.createElement('div'); head.className = 'sc-head';
    const info = document.createElement('div'); head.append(portraitCanvas(p.plan), info); card.append(head);
    info.innerHTML = `<b>${esc(p.name)}</b> <span class="tag-spieler">Spieler</span><br><span class="small">${esc(p.rolle || '')}</span><br><span class="small muted">${esc(p.activity || '')}</span>`;
    card.append(row(btn('Kamera folgen', false, () => scene.select(obj)), btn('Zur Quest einladen', true, () => questEinladen(p.uid, p.name))));
    card.append(p_('Als Gefährte begleitet dich ' + p.name + ' auf deiner laufenden Quest: +2 auf jede Probe, und ihr bekommt beide etwas davon.', 'small muted'));
    return;
  }
  if (obj.kind === 'villager') {
    const p = obj.person, head = document.createElement('div'); head.className = 'sc-head';
    const info = document.createElement('div'); head.append(portraitCanvas(p.plan), info); card.append(head);
    if (p.namenlos) {
      info.innerHTML = `<b>${esc(p.job)}</b>${p.nebenberufe?.length ? `<br><span class="small muted">kann auch: ${esc(p.nebenberufe.join(', '))}</span>` : ''}<br><span class="small">Eine der vielen Leute im Dorf${p.zustand !== 'gesund' && p.zustand ? (p.zustand === 'krank' ? ' – liegt krank im Bett' : ' – ist verletzt') : ''}.</span><br><span class="small muted">${esc(p.activity || '')}</span>`;
      card.append(row(btn('Kamera folgen', false, () => scene.select(obj))), p_(`Ihren Namen kennst du nicht. Was du für das Dorf tust, spricht sich aber auch bei ihnen herum.`, 'small muted'));
      return;
    }
    const upd = () => { info.innerHTML = `<b>${esc(p.name)}</b>${p.zustand === 'krank' ? ' <span class="small">· krank</span>' : p.zustand === 'verletzt' ? ' <span class="small">· verletzt</span>' : ''}<br>${esc(p.wanderer ? 'Wanderer · ' + p.job : p.job)}${!p.wanderer && p.nebenberufe?.length ? `<br><span class="small muted">kann auch: ${esc(p.nebenberufe.join(', '))}</span>` : ''}<br><span class="small">${p.stimmung ? 'wirkt ' + esc(p.stimmung) : ''}${p.wesen ? ' · ' + esc(p.wesen) : ''}</span><br><span class="small muted">${esc(p.activity || '')}</span>${p.erinnerung ? `<br><span class="small muted">Erinnert sich: ${esc(p.erinnerung)}</span>` : ''}`; };
    upd(); selTimer = setInterval(upd, 1000);
    const quest = btn('Auf Quest mitnehmen', false, () => {}); quest.disabled = true; quest.title = 'Quests werden nach dem Tutorial freigeschaltet';
    card.append(row(btn('Ansprechen', false, () => startTalk(p)), quest, btn('Kamera folgen', false, () => scene.select(obj))));
    if (p.wanderer && Number.isFinite(+p.id)) {
      const wb = btn('Einladen zu bleiben', true, async () => {
        wb.disabled = true; const { data, error } = await db.rpc('dorf_einladen_taube', { p_npc: +p.id });
        if (error) { toast(esc(error.message), 7000); wb.disabled = false; return; }
        toast(esc(data.text), 9000);
        if (data.ok) { const r = await db.rpc('get_my_residents'); if (!r.error) scene.setResidents(imDorfFilter(r.data)); loadVillageState(); scene.select(null); }
      });
      card.append(row(wb));
    }
    if (amt?.amt?.ich && !p.wanderer && Number.isFinite(+p.id) && +p.id !== +amt.amt.vorsteher_id) {
      const person = p, para = (t, c) => { const e = document.createElement('p'); e.textContent = t; e.className = c; return e; };
      const vb = btn('Aus dem Dorf weisen', false, () => {
        vb.remove(); card.append(para(`${person.name} wirklich fortschicken? Die anderen werden es dir übel nehmen, und die Stimmung sinkt.`, 'small'), row(btn('Ja, fortschicken', false, async () => {
          const { data, error } = await db.rpc('amt_verbannen', { p_npc: +person.id });
          if (error || !data?.ok) return toast(esc(error?.message || data?.grund));
          toast(esc(data.text), 8000); scene.select(null);
          const r = await db.rpc('get_my_residents'); if (!r.error) scene.setResidents(imDorfFilter(r.data));
          loadVillageState(); loadAmt(false);
        }), btn('Nein', true, () => showSelCard(obj))));
      });
      card.append(row(vb));
    }
  } else {
    const s = obj.sprite, bi = buildingInfo(s);
    const h = document.createElement('div'); h.innerHTML = `<b>${esc(bi.name)}</b><br><span class="small muted">${esc(groß(bi.stufe))}${bi.bau ? ' · wird gerade ausgebaut' : ''}</span>`; card.append(h);
    const dwellers = scene.village.people.filter((q) => q.home === s);
    if (bi.workers.length) card.append(p('Arbeiten hier: ' + bi.workers.join(', '), 'small'));
    if (dwellers.length) card.append(p('Wohnen hier: ' + dwellers.map((q) => q.name).join(', '), 'small'));
    if (bi.folge) card.append(p('• ' + bi.folge, 'small muted'));
    const D = villageState?.dorf;
    const up = bi.bau ? btn('Mit anpacken', false, mithelfen)
      : btn('Ausbau vorschlagen', false, async () => {
        if (!imDorf()) return;
        const r = await db.rpc('dorf_vorschlagen', { p_gebaeude: s.type });
        if (r.error) return toast(esc(r.error.message));
        toast(r.data.ok ? esc(r.data.text) : r.data.grund === 'schon_heute' ? 'Du hast heute schon etwas im Dorfrat vorgeschlagen.' : 'Der Dorfrat sieht dafür gerade keinen Grund – oder das Lager ist zu klein dafür.');
        loadVillageState();
      });
    if (bi.bau && D?.hilfe_ab) up.disabled = true;
    if (!bi.bau && D?.vorschlag_ab) { up.disabled = true; up.title = 'Du hast heute schon etwas vorgeschlagen'; }
    const team = btn('Bewohner ansehen', false, () => openMenu('diplomatie')); team.disabled = !bi.workers.length && !dwellers.length;
    card.append(row(up, team));
  }
}
const BUILDINGS_NAME = (t) => t;
async function startTalk(p, thema = null) { // thema: Gerücht, wegen dem man kommt (Wegweiser)
  if (questWin || !imDorf(p)) return;
  const box = $('dialog'); p.talking = true; box.hidden = false; box.innerHTML = '<p class="muted small">…</p>'; $('selcard').hidden = true; clearInterval(selTimer); document.body.classList.add('im-dialog');
  const online = p.id && p.id < 1000, conv = (crypto.randomUUID ? crypto.randomUUID() : String(Date.now()) + Math.random()).slice(0, 36);
  // Was diese Figur weiß (nur Schlüssel, keine Geheimnisse) und ob die KI heute noch antworten kann
  let brief = null;
  if (online) {
    const [b1, b2] = await Promise.all([db.rpc('get_npc_brief', { p_npc: p.id }), db.rpc('ai_status')]);
    if (!b1.error) brief = b1.data; if (!b2.error && b2.data) aiState = b2.data;
  }
  box.innerHTML = '';
  const fr = p.fremd ? null : scene.village.people.find((q) => q.id === p.freund);
  const race = me?.race || me?.look?.race || 'mensch', herk = me?.herkunft || me?.look?.herkunft || 'waldlaeufer', attrs = me?.attrs || charAttrs(race, herk), fert = me?.fert || {}, bfert = me?.beruf_fert || [];
  const gebaeude = p.fremd ? [] : [...new Set(scene.sprites.map((s) => s.type).filter((x) => x !== 'feld'))].map((g) => ({ nom: withArticle(g), akk: withArticleAkk(g) }));
  const t = buildTalk({ name: p.name, job: p.job, wesen: p.wesen || 'bodenständig', stimmung: p.stimmung || 'fremd', time: scene.mood.time, weather: weatherNow, season: scene.mood.season, freund: fr?.name, gebaeude, du: me?.name || 'du',
    race, herkunft: herk, attrs, CHECKS, ATTRS, HERKUNFT, odds: (id) => oddsWord(fertOdds(id, fert[id] || 0, bfert.includes(id))), fert, beruf: me?.beruf || null, bfert, wissen: brief?.wissen || null, gefragt: brief?.gefragt || [], deals: brief?.auftrag_optionen || [], neuigkeiten: brief?.neuigkeiten || [], abmachung: brief?.abmachung || null, holz: brief?.holz, rivale: brief?.rivale || null, dorf: brief?.dorf || null, whenText });
  const head = document.createElement('div'); head.className = 'dl-head'; const log = document.createElement('div'); log.className = 'dl-log';
  const nameEl = document.createElement('div'); nameEl.innerHTML = `<b>${esc(p.name)}</b> <span class="muted small">· ${esc(p.job)}</span>`;
  const right = document.createElement('div'); right.className = 'dl-right'; right.append(nameEl, log);
  head.append(portraitCanvas(p.plan, 110), right); box.append(head);
  const opts = document.createElement('ol'); opts.className = 'dl-opts'; box.append(opts);
  let cur = null, left = t.patience + 6, lastReact = 'neutral', busy = false, ideas = [], spoken = 0, aiUsed = 0, closed = false;
  const history = [], highlights = [];
  const say = (who, text, cls) => { const el = document.createElement('p'); el.className = cls || who; el.textContent = text; log.append(el); log.scrollTop = log.scrollHeight; if (who === 'me' || who === 'npc') history.push({ wer: who === 'me' ? 'ich' : 'npc', text }); if (who === 'me') spoken++; };
  const note = (html) => { const el = document.createElement('p'); el.className = 'note'; el.innerHTML = html; log.append(el); log.scrollTop = log.scrollHeight; };
  const end = () => {
    if (closed) return; closed = true;
    document.removeEventListener('keydown', onKey); p.talking = false; box.hidden = true; box.innerHTML = ''; document.body.classList.remove('im-dialog'); setTimeout(() => wegweiser(true), 900); if (p.fremd) p.onEnde?.();
    if (scene.selection?.person === p) showSelCard(scene.selection);
    if (online && spoken >= 2) writeEncounterNote(p, history, highlights, spoken, aiUsed);
  };
  const finish = (react) => { opts.innerHTML = ''; setTimeout(() => { say('npc', t.bye(react)); const li = document.createElement('li'); li.append(btn('Gespräch beenden', false, end)); opts.append(li); }, 600); };
  const onKey = (e) => { if (busy || e.target.tagName === 'INPUT') return; const n = Number(e.key); if (n >= 1 && n <= 9) opts.querySelectorAll('button.dl-topic, button.dl-opt:not(:disabled)')[n - 1]?.click(); if (e.key === 'Escape') end(); };
  document.addEventListener('keydown', onKey);
  const addJournal = async (j) => {
    if (!j) return; journalLocal.set(j.key, { ...j, npc: p.name, kind: 'geruecht', status: 'offen' }); highlights.push(`Ich habe etwas erfahren: ${j.title}.`);
    if (online) { const { error } = await db.rpc('add_journal', { p_kind: 'geruecht', p_key: j.key, p_title: j.title, p_text: j.text, p_npc: p.id }); if (error) console.warn('Tagebuch:', error.message); }
    note(`Tagebuch: <b>${esc(j.title)}</b>`);
  };
  const rollLine = (r) => `${esc(CHECKS[r.eigenschaft]?.name || ATTRS[r.eigenschaft] || r.eigenschaft)}-Probe · Wurf <b>${r.wurf}</b> + ${Math.abs(r.mod)} Übung${r.bonus ? ` + ${r.bonus} (${esc(r.beruf || 'Beruf')})` : ''} = ${r.gesamt} gegen ${r.dc} · <b class="${r.erfolg ? 'ok' : 'bad'}">${r.wurf === 20 ? 'Kritischer Erfolg' : r.wurf === 1 ? 'Patzer' : r.erfolg ? 'Erfolg' : 'Misserfolg'}</b>`;
  const tone = async (tn, topic) => {
    if (online) { const { data, error } = await db.rpc('talk_to_npc', { p_npc: p.id, p_tone: tn, p_topic: topic || 'alltag', p_conv: conv }); if (!error && data) return data; if (error) console.warn('Gespräch:', error.message); }
    return { reaktion: { freundlich: 'freundlich', loben: 'erfreut', scherzen: Math.random() < 0.5 ? 'erfreut' : 'kuehl', helfen: 'erfreut', fragen: 'freundlich', kritisieren: 'kuehl' }[tn] };
  };
  const apply = (res) => { if (!res) return; if (res.reaktion) lastReact = p.lastReact = res.reaktion; if (res.stimmung) p.stimmung = res.stimmung; if (res.erinnerung) p.erinnerung = res.erinnerung; };
  const after = () => {
    left--; busy = false; if (left <= 0 || lastReact === 'veraergert' || lastReact === 'kurz') return finish(lastReact);
    // Ist ein Thema ausgeschöpft, rundet die Figur es ab und es geht zurück zur Themen-Übersicht
    if (cur && t.exhausted(cur)) { busy = true; setTimeout(() => { say('npc', t.wrap()); cur = null; busy = false; offer(); }, 650); return; }
    offer();
  };
  const item = (o, i) => {
    const li = document.createElement('li'); const b = document.createElement('button'); b.type = 'button'; b.className = 'dl-opt' + (o.kind === 'check' ? ' check' : o.kind === 'free' || o.kind === 'idea' ? ' free' : '') + (o.kind === 'hub' ? ' back' : '') + (o.kind === 'bye' ? ' bye' : '') + (o.deeper ? ' deeper' : '') + (o.off ? ' off' : '');
    b.innerHTML = `<span class="num">${o.off ? '–' : i + 1 + '.'}</span> ${o.deeper ? '<span class="arrow">↳</span> ' : ''}${o.tag ? `<span class="tag">${esc(o.tag)}</span> ` : ''}<span class="txt">${esc(o.text)}</span>${o.hint ? ` <span class="hint">(${esc(o.hint)})</span>` : ''}${o.why ? `<span class="why">${esc(o.why)}</span>` : ''}`;
    if (o.off) b.disabled = true; else b.onclick = () => { if (!busy) choose(o); };
    li.append(b); return li;
  };
  const topicCard = (o, i) => {
    const li = document.createElement('li'); li.className = 'dl-topic-li'; const b = document.createElement('button'); b.type = 'button'; b.className = 'dl-topic' + (o.visited ? ' visited' : '');
    b.innerHTML = `<span class="num">${i + 1}</span><span class="tl">${esc(o.label)}</span><span class="tq">${esc(o.text)}</span>${o.visited ? '<span class="tv">besprochen</span>' : ''}`;
    b.onclick = () => { if (!busy) choose(o); }; li.append(b); return li;
  };
  const offer = () => {
    opts.innerHTML = '';
    const list = t.options(cur);
    if (aiState.verfuegbar) for (const idea of ideas) list.unshift({ kind: 'idea', tag: '[Idee · 1 Inspiration]', text: idea });
    let n = 0;
    const head = document.createElement('li'); head.className = 'dl-section';
    if (!cur) {
      head.textContent = 'Worüber möchtest du reden?'; opts.append(head);
      const grid = document.createElement('li'); grid.className = 'dl-topics'; const ul = document.createElement('ul'); grid.append(ul); opts.append(grid);
      for (const o of list.filter((x) => x.kind === 'enter')) ul.append(topicCard(o, n++));
      for (const o of list.filter((x) => x.kind !== 'enter')) opts.append(item(o, n++));
    } else {
      head.innerHTML = `Thema: <b>${esc(t.hubTopics().find((h) => h.topic === cur.topic)?.label || '')}</b>`; opts.append(head);
      for (const o of list) opts.append(item(o, n++));
      opts.append(item({ kind: 'hub', text: 'Über etwas anderes reden …' }, n++));
    }
    if (online) {
      const insp = typeof aiState.rest === 'number' ? ` · Inspiration ${aiState.rest}/${aiState.max || 10}` : '';
      if (aiState.verfuegbar) opts.append(item({ kind: 'free', tag: `[Eigene Worte${insp}]`, text: 'Selbst etwas sagen …' }, n++));
      else opts.append(item({ kind: 'free', off: true, tag: `[Eigene Worte${insp}]`, text: 'Selbst etwas sagen …', why: aiWhy(aiState) }, n));
    }
    opts.append(item({ kind: 'bye', text: 'Verabschieden.' }, n));
  };
  const freeForm = () => {
    opts.innerHTML = '';
    const li = document.createElement('li'); li.className = 'dl-free';
    const f = document.createElement('form'); const inp = document.createElement('input'); inp.type = 'text'; inp.maxLength = 300; inp.placeholder = `Was sagst du zu ${p.name}?`; inp.autocomplete = 'off';
    const send = btn('Sagen', true, () => {}); send.type = 'submit'; const back = btn('Zurück', false, () => offer());
    f.append(inp, send, back); li.append(f); opts.append(li); setTimeout(() => inp.focus(), 30);
    f.onsubmit = (e) => { e.preventDefault(); const v = inp.value.trim(); if (v) freeSay(v); };
  };
  const freeSay = async (text) => {
    busy = true; ideas = []; opts.innerHTML = '<li class="muted small">…</li>'; say('me', text);
    let res = null;
    try {
      const { data, error } = await db.functions.invoke('npc-talk', { body: { npc: p.id, conv, text, verlauf: history.slice(-11, -1), gebaeude: gebaeude.map((g) => g.nom), umgebung: `${TIME_NAMES[scene.mood.time]}, ${SEASON_NAMES[scene.mood.season]}, ${WETTER_NAME[wetterJetzt()] || WEATHER_NAMES[weatherNow] || 'klar'}` } });
      if (error) console.warn('KI:', error.message); else res = data;
    } catch (e) { console.warn('KI:', e); }
    if (!res || res.fallback || !res.antwort) {
      if (res && ['gemini_limit', 'tageslimit', 'inspiration'].includes(res.grund) && !res.kurz) aiState = { ...aiState, verfuegbar: false, ki: res.grund === 'inspiration', grund: res.grund, bis: res.bis, rest: res.grund === 'inspiration' ? 0 : aiState.rest };
      note(`<span class="muted">(${esc(aiWhy(res || {}))} – ${esc(p.name)} antwortet aus dem Bauch heraus)</span>`);
      const r = await tone('fragen', cur?.topic); apply(r); say('npc', t.reaction(r.reaktion)); return after();
    }
    aiUsed++; if (typeof res.rest === 'number') { aiState.rest = res.rest; if (res.rest <= 0) aiState = { ...aiState, verfuegbar: false, ki: true, grund: 'inspiration', bis: null }; }
    if (res.probe) { note(rollLine(res.probe)); highlights.push(res.probe.erfolg ? `Mein Versuch (${CHECKS[res.probe.id]?.name}) gelang.` : `Mein Versuch (${CHECKS[res.probe.id]?.name}) ging daneben.`); }
    apply(res); say('npc', res.antwort);
    if (res.zusage) { note(`Zusage: <b>${esc(res.zusage.text)}</b> <span class="muted">(im Notizbuch unter Diplomatie)</span>`); highlights.push(`${p.name} hat mir etwas zugesagt: ${res.zusage.text}.`); }
    if (res.journal) { note(`Tagebuch: <b>${esc(res.journal.title)}</b>`); highlights.push(`Ich habe etwas erfahren: ${res.journal.title}.`); }
    if (res.auftrag?.ok) { note(`Abmachung: <b>${esc(p.name)} macht ${esc(res.auftrag.titel)}</b>${res.auftrag.holz ? ' · braucht Holz aus dem Dorflager' : ` · fertig ${esc(whenText(res.auftrag.faellig_at))}`} <span class="muted">(Tagebuch)</span>`); highlights.push(`Wir haben eine Abmachung: ${p.name} macht ${res.auftrag.titel}.`); const st = await db.rpc('get_npc_brief', { p_npc: p.id }); if (!st.error) { brief = st.data; t.setDeal(brief.abmachung, brief.holz); } loadVillageState(); }
    ideas = res.vorschlaege || [];
    after();
  };
  const personal = async (what) => {
    let r = null;
    if (online) { const { data, error } = await db.rpc('ask_personal', { p_npc: p.id, p_what: what, p_conv: conv }); if (!error) r = data; else console.warn('Persönlich:', error.message); }
    t.markPersonal(what);
    if (r?.ok) { say('npc', r.text); note(`Notizbuch: <b>Neues über ${esc(p.name)}</b>`); highlights.push(what === 'geheimnis' ? `${p.name} hat mir ein Geheimnis anvertraut.` : what === 'ziel' ? `Ich weiß jetzt, was ${p.name} sich vom Leben wünscht.` : what === 'angst' ? `${p.name} hat mir von einer Angst erzählt.` : `Ich weiß jetzt, woher ${p.name} kommt.`); }
    else say('npc', t.refuse());
  };
  const choose = async (o) => {
    if (o.kind === 'bye') { opts.innerHTML = ''; say('me', o.text); say('npc', t.bye(lastReact)); setTimeout(end, 1500); return; }
    if (o.kind === 'free') return freeForm();
    if (o.kind === 'idea') return freeSay(o.text);
    busy = true; ideas = []; opts.innerHTML = '<li class="muted small">…</li>'; say('me', o.text);
    if (o.kind === 'hub') { cur = null; setTimeout(() => { busy = false; offer(); }, 250); return; }
    if (o.kind === 'enter') {
      cur = t.enterTopic(o.topic); t.resetThread();
      setTimeout(() => { say('npc', cur.text); busy = false; if (t.exhausted(cur) && cur.topic === 'geruechte') { cur = null; } offer(); }, 500); return;
    }
    if (o.kind === 'deal' || o.kind === 'deliver') {
      let r = { ok: false, grund: 'offline' };
      if (online) { const { data, error } = o.kind === 'deal' ? await db.rpc('create_deal', { p_npc: p.id, p_vorlage: o.vorlage }) : await db.rpc('deliver_deal', { p_deal: brief.abmachung.id }); if (!error && data) r = data; else if (error) console.warn('Abmachung:', error.message); }
      setTimeout(async () => {
        say('npc', t.dealText(r, o.kind));
        if (r.ok) {
          if (o.kind === 'deal') { const d = brief.auftrag_optionen.find((x) => x.id === o.vorlage); note(`Abmachung: <b>${esc(p.name)} macht ${esc(d?.titel || '')}</b>${r.holz ? ' · braucht Holz aus dem Dorflager' : ''} <span class="muted">(Tagebuch)</span>`); highlights.push(`Wir haben eine Abmachung: ${p.name} macht ${d?.titel}.`); brief.abmachung = { id: null, titel: d?.titel, holz: r.holz, status: r.status, faellig_at: r.faellig_at }; brief.auftrag_optionen = []; }
          else { note(`Holz aus dem Lager geholt · <b>fertig ${esc(whenText(r.faellig_at))}</b>`); highlights.push(`Ich habe ${p.name} Holz aus dem Lager gebracht.`); brief.abmachung.status = 'in_arbeit'; brief.abmachung.faellig_at = r.faellig_at; brief.holz = r.holz; }
          t.setDeal?.(brief.abmachung, brief.holz); await loadVillageState();
          if (o.kind === 'deal' && r.status === 'wartet_holz') { const st = await db.rpc('get_npc_brief', { p_npc: p.id }); if (!st.error) { brief.abmachung = st.data.abmachung; t.setDeal?.(brief.abmachung, st.data.holz); } }
        }
        after();
      }, 600); return;
    }
    if (o.kind === 'personal') { apply(await tone('fragen', 'persoenlich')); setTimeout(async () => { await personal(o.what); after(); }, 500); return; }
    if (o.kind === 'follow') {
      t.markAsked(o.id); t.unlock(o.nach); apply(await tone('fragen', cur?.topic));
      setTimeout(async () => { say('npc', o.answer); if (o.journal) await addJournal(t.journal(o.journal)); after(); }, 500); return;
    }
    if (o.kind === 'check') {
      t.markChecked(o.check); let r = null;
      if (online) { const { data, error } = await db.rpc('talk_check', { p_npc: p.id, p_check: o.check, p_conv: conv }); if (!error && data) r = data; else if (error) console.warn('Probe:', error.message); }
      if (!r) { const ch = CHECKS[o.check], w = 1 + Math.floor(Math.random() * 20), md = (me?.fert || {})[o.check] || 0, bo = (me?.beruf_fert || []).includes(o.check) ? 2 : 0; r = { wurf: w, mod: md, bonus: bo, dc: ch.dc, gesamt: w + md + bo, erfolg: w === 20 || (w !== 1 && w + md + bo >= ch.dc), eigenschaft: o.check, beruf: me?.beruf, reaktion: 'neutral' }; }
      note(rollLine(r)); apply(r); highlights.push(r.erfolg ? `${CHECKS[o.check].name} bei ${p.name}: gelungen.` : `${CHECKS[o.check].name} bei ${p.name}: ging daneben.`);
      setTimeout(async () => {
        if (o.def.personal && r.erfolg) await personal(o.def.personal);
        else { say('npc', t.checkText(o.def, r.erfolg)); if (r.erfolg && o.def.j) await addJournal(t.journal(o.def.j)); }
        after();
      }, 700); return;
    }
    t.useTone(); const r = await tone(o.tone, cur?.topic); apply(r);
    setTimeout(() => { say('npc', t.reaction(r.reaktion, o.tone, cur?.topic)); after(); }, 450);
  };
  if (thema) { cur = t.enterTopic('geruechte', thema); t.resetThread(); say('npc', cur.text); busy = false; offer(); return; }
  say('npc', t.opener());
  // Hat die Figur etwas über dich gehört? Dann spricht sie es vielleicht an.
  const heard = brief?.gehoert?.[0];
  const frisch = (brief?.neuigkeiten || []).find((n) => n.frisch);
  if (heard && Math.random() < 0.6) setTimeout(() => say('npc', `Ich hab da was gehört … ${heard} Stimmt das?`), 300);
  else if (frisch && Math.random() < 0.7) setTimeout(() => say('npc', `Hast du schon gehört? ${frisch.text}`), 300);
  cur = null; busy = true; setTimeout(() => { busy = false; offer(); }, heard ? 900 : 400);
}
if (location.hostname === 'localhost') window.__dev = { startTalk: (i = 0) => startTalk(scene.village.people.filter((q) => q.id)[i]), scene: () => scene, karte: () => weltkarte, ort: () => openOrt() };
let aiState = { verfuegbar: true };
let villageState = null, layoutSynced = false, newsShown = false;
// „Morgen früh“, „heute gegen 18 Uhr“ … aus einem Zeitpunkt
function whenText(iso) {
  if (!iso) return 'bald';
  const d = new Date(iso), now = new Date(), h = d.getHours(), clock = d.toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' });
  const day = (x) => new Date(x.getFullYear(), x.getMonth(), x.getDate()).getTime(), diff = Math.round((day(d) - day(now)) / 86400000);
  if (d <= now) return 'jetzt';
  const part = h < 5 ? 'in der Nacht' : h < 11 ? 'früh' : h < 14 ? 'gegen Mittag' : h < 18 ? 'am Nachmittag' : 'am Abend';
  if (diff === 0) return `heute ${part} (ca. ${clock} Uhr)`;
  if (diff === 1) return `morgen ${part} (ca. ${clock} Uhr)`;
  return `am ${d.toLocaleDateString('de-DE', { weekday: 'long' })} (ca. ${clock} Uhr)`;
}
// Lage der Gebäude speichern (nur im Umstell-Modus, kurz verzögert, damit nicht bei jedem Klick ein Aufruf geht)
let layoutTimer = null;
function layoutSpeichernLater(l) {
  clearTimeout(layoutTimer);
  layoutTimer = setTimeout(async () => {
    const { error } = await db.rpc('dorf_layout_speichern', { p_layout: l });
    if (error) { toast(esc(error.message), 7000); loadVillageState(); } else toast('Die Anordnung ist gespeichert.', 3000);
  }, 800);
}
async function loadVillageState() {
  const { data, error } = await db.rpc('get_village_state');
  if (error || !data) { if (error) console.warn('Dorf:', error.message); return; }
  villageState = data; wegweiser();
  if (Array.isArray(data.layout) && data.layout.length) { scene.stufen = scene.stufen || {}; scene.setLayout(data.layout); scene.setStufen?.(data.dorf?.stufen); }
  scene.setBaustelle?.(data.baustelle || null);
  scene.setSiedlung?.(data.siedlung || 0);
  layoutSynced = true;
  // Neuigkeiten seit dem letzten Besuch (einmal pro Sitzung)
  // Nach dem Login nur ein einziges Fenster: das Postfach mit Zählern je Bereich
  if (!newsShown) { newsShown = true; db.rpc('dorf_gesehen'); setTimeout(() => postfachPopup(), 2200); }
  const bau = data.auftraege.filter((a) => a.status === 'in_arbeit').map((a) => ({ plot: a.plot, gebaeude: a.gebaeude, zusatz: a.zusatz, status: 'bau' }));
  scene.setExtras([...data.extras, ...bau]);
  scene.village?.setTasks(data.auftraege.filter((a) => a.status === 'in_arbeit').map((a) => ({ npc_id: a.npc_id, plot: a.plot, text: `arbeitet an: ${a.titel}` })));
  if (!$('panel').hidden && (active === 'dorf' || active === 'quest')) renderPanel(active);
}
function fertigUm(iso) {
  if (!iso) return 'bald';
  const d = new Date(iso), now = new Date(); if (d <= now) return 'jetzt gleich';
  const day = (x) => new Date(x.getFullYear(), x.getMonth(), x.getDate()).getTime(), diff = Math.round((day(d) - day(now)) / 86400000);
  const c = d.toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' });
  return diff === 0 ? `heute gegen ${c} Uhr` : diff === 1 ? `morgen gegen ${c} Uhr` : `am ${d.toLocaleDateString('de-DE', { weekday: 'long' })} gegen ${c} Uhr`;
}
const clock = (iso) => { try { return new Date(iso).toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' }); } catch { return ''; } };
function aiWhy(st) {
  if (st.grund === 'gemini_limit' && st.bis) return `KI-Kontingent erschöpft – bis ca. ${clock(st.bis)} Uhr nur vorgegebene Antworten`;
  if (st.grund === 'gemini_limit') return 'KI gerade ausgelastet – kurz warten';
  if (st.grund === 'gemini_ueberlastet') return 'Googles KI ist gerade überlastet – gleich nochmal versuchen';
  if (st.grund === 'inspiration') return 'Deine 10 Inspirationen für heute sind verbraucht – ab Mitternacht wieder';
  if (st.grund === 'tageslimit') return 'Für heute genug KI genutzt – ab Mitternacht wieder';
  if (st.grund === 'kein_schluessel') return 'KI noch nicht eingerichtet';
  if (st.grund === 'zu_schnell') return 'kurz durchatmen';
  return 'KI gerade nicht erreichbar';
}
// Nach jedem Gespräch: eine Notiz ins Notizbuch über diese Person (mit KI persönlich formuliert, sonst aus den Höhepunkten)
async function writeEncounterNote(p, history, highlights, spoken, aiUsed) {
  if (aiState.ki !== false && (aiUsed > 0 || spoken >= 4)) {
    try {
      const { data } = await db.functions.invoke('npc-talk', { body: { modus: 'abschluss', npc: p.id, verlauf: history.slice(-16) } });
      if (data?.notiz) return;
      if (data?.grund && ['gemini_limit', 'tageslimit'].includes(data.grund) && data.bis) aiState = { ...aiState, verfuegbar: false, ki: false, grund: data.grund, bis: data.bis };
    } catch (e) { console.warn('Notiz:', e); }
  }
  const mood = { 'treu ergeben': 'Ich spüre, dass ich mich auf ' + p.name + ' verlassen kann.', herzlich: 'Ich hatte ein gutes Gefühl dabei.', freundlich: 'Ein angenehmes Gespräch.', zurückhaltend: p.name + ' blieb mir gegenüber reserviert.', misstrauisch: p.name + ' traut mir nicht über den Weg.', feindselig: p.name + ' war offen feindselig.' }[p.stimmung] || '';
  const topics = history.filter((h) => h.wer === 'ich').slice(0, 2).map((h) => `„${h.text.slice(0, 60)}“`).join(', ');
  const txt = [`Habe mit ${p.name} gesprochen${topics ? ` (u. a. ${topics})` : ''}.`, ...highlights.slice(0, 3), mood].filter(Boolean).join(' ');
  db.rpc('add_note', { p_npc: p.id, p_kind: 'begegnung', p_text: txt }).then(({ error }) => error && console.warn('Notiz:', error.message));
}
const journalLocal = new Map();
// Diplomatie: Notizbuch über Menschen – keine Zahlen, nur Eindrücke, Erlebtes, Gefallen
/* ───────────── Abenteuer (Quests) und Inventar ───────────── */
const bonusText = (b) => Object.entries(b || {}).map(([k, n]) => `${CHECKS[k]?.name || k} ${n > 0 ? '+' : '−'}${Math.abs(n)}`).join(', ');
const companionCv = (id) => scene?.village.people.find((q) => q.id === id)?.cv || null;
let questWin = null;
function launchQuest(view) {
  closePanel(); $('dialog').hidden = true; $('selcard').hidden = true;
  setTimeout(() => { loadAmt(false); db.rpc('get_my_residents').then(({ data, error }) => { if (!error) scene.setResidents(imDorfFilter(data)); }); }, 600);
  questWin = openQuest({ db, box: $('questbox'), view, heroPlan: heroPlan(), companionCv, CHECKS, ATTRS, reiseKarte: async () => reiseZeichner(await reiseDaten(db, true)),
    onClose: (changed, extra) => { questWin = null; if (changed) { loadVillageState(); refreshHero(true); } checkAmtPopups(); if (extra?.abschluss) showAbschluss(extra); db.rpc('get_my_residents').then(({ data, error }) => { if (!error) scene.setResidents(imDorfFilter(data)); }); if (['quest', 'quests', 'inventar'].includes(active) && !$('panel').hidden) renderPanel(active); } });
}
async function resumeQuest(run) {
  const { data, error } = await db.rpc('quest_view', { p_run: run });
  if (error) { console.warn('Quest:', error.message); return; }
  launchQuest(data);
}
// Begleiter-Auswahl (höchstens zwei, wer eine Rolle spielt, kann nicht mit)
function companionPicker(list, blocked = new Set()) {
  const pick = document.createElement('div'); pick.className = 'pick'; const chosen = new Set();
  pick.append(p('Wer kommt mit? (höchstens zwei – passende Berufe helfen bei Proben)', 'muted small'));
  for (const b of list) {
    const ok = b.bereit && !blocked.has(b.id);
    const l = document.createElement('label'); l.className = 'pick-row' + (ok ? '' : ' off');
    const cb = document.createElement('input'); cb.type = 'checkbox'; cb.disabled = !ok;
    cb.onchange = () => { if (cb.checked) { if (chosen.size >= 2) { cb.checked = false; return; } chosen.add(b.id); } else chosen.delete(b.id); };
    const t = document.createElement('span'); t.innerHTML = `${esc(b.name)} <span class="muted">· ${esc(b.beruf)} · ${esc(b.stimmung)}</span>${blocked.has(b.id) ? ' <span class="muted">(spielt in der Geschichte mit)</span>' : b.bereit ? '' : ' <span class="muted">(will nicht mit)</span>'}`;
    l.append(cb, t); pick.append(l);
  }
  return { el: pick, chosen };
}
// Einmal am Tag: wer im Dorf heute um Hilfe bittet
// ───────── Wegweiser: immer genau ein Vorschlag, jederzeit wegklickbar ─────────
let wwListe = [], wwPos = 0, wwGruss = null, wwZeit = 0, wwGesehen = new Set(), wwGrussAlt = null;
const wwTag = () => new Date().toLocaleDateString('de-DE');
const wwAus = () => { try { return localStorage.getItem('mh_ww_aus') === '1'; } catch { return false; } };
try { const z = JSON.parse(localStorage.getItem('mh_ww_gesehen') || '{}'); if (z.tag === wwTag()) wwGesehen = new Set(z.ids); } catch { /* egal */ }
function wwMerken(id) { wwGesehen.add(id); try { localStorage.setItem('mh_ww_gesehen', JSON.stringify({ tag: wwTag(), ids: [...wwGesehen] })); } catch { /* egal */ } }
async function wegweiser(sofort = false) {
  if (wwAus()) { hudWeg('wegweiser'); return; }
  if (!sofort && Date.now() - wwZeit < 2500) return;
  wwZeit = Date.now();
  const { data, error } = await db.rpc('naechster_schritt'); if (error || !data) { if (error) console.warn('Wegweiser:', error.message); return; }
  if (data.gruss && data.gruss !== wwGrussAlt) wwGruss = wwGrussAlt = data.gruss; // nur einmal grüßen, nicht vor jedem Vorschlag
  const vorher = wwListe[wwPos]?.id; wwListe = (data.schritte || []).filter((x) => !wwGesehen.has(x.id)); wwPos = sofort ? 0 : Math.max(0, wwListe.findIndex((x) => x.id === vorher)); wwZeichnen();
}
function wwZeichnen() {
  const s = wwListe[wwPos]; if (!s || wwGesehen.has('tag')) { hudWeg('wegweiser'); return; }
  const b = hudSlot('wegweiser'); b.innerHTML = '';
  const t = document.createElement('div'); t.className = 'ww-text'; t.innerHTML = `${wwGruss ? `<span class="ww-gruss">${esc(wwGruss)}</span>` : ''}${esc(s.text)}`;
  const k = document.createElement('div'); k.className = 'ww-knoepfe';
  const los = btn(s.knopf, true, async () => { if (los.disabled) return; los.disabled = true; wwGruss = null; try { await wwTun(s); } finally { los.disabled = false; } }); k.append(los);
  if (wwListe.length > 1) { const n = document.createElement('button'); n.type = 'button'; n.className = 'ww-anderes'; n.textContent = 'Etwas anderes'; n.onclick = () => { wwGruss = null; wwPos = (wwPos + 1) % wwListe.length; wwZeichnen(); }; k.append(n); }
  const x = document.createElement('button'); x.type = 'button'; x.className = 'hud-zu'; x.textContent = '×'; x.title = 'Für heute ausblenden'; x.setAttribute('aria-label', 'Vorschläge für heute ausblenden');
  x.onclick = () => { wwMerken('tag'); hudWeg('wegweiser'); toast('Heute keine Vorschläge mehr. Ganz abschalten kannst du sie im ⚙-Menü.'); };
  b.append(t, k, x); hudMessen();
}
async function wwTun(s) {
  const fehler = (e) => toast(esc(e.message), 7000);
  if (s.art === 'menu') { wwMerken(s.id); wwListe = wwListe.filter((x) => x.id !== s.id); wwPos = 0; if (active !== s.ziel || $('panel').hidden) openMenu(s.ziel); wwZeichnen(); return; }
  if (s.art === 'todo') { wwMerken(s.id); postReiter = 'todo'; if (active !== 'quest' || $('panel').hidden) openMenu('quest'); else renderPanel('quest'); return wegweiser(true); }
  if (s.art === 'quest_weiter') return resumeQuest(s.ziel);
  if (s.art === 'quest' || s.art === 'feuer') { const { data, error } = s.art === 'feuer' ? await db.rpc('erstes_feuer_start') : await db.rpc('quest_start', { p_quest: s.ziel, p_begleiter: [] }); if (error) return fehler(error); if (!data?.ok) return toast(esc(data?.grund || 'Das geht gerade nicht.')); return launchQuest(data.view); }
  if (s.art === 'heim') { const { data, error } = await db.rpc('reise_start', { p_ziel: 'heim' }); if (error) return fehler(error); toast(`Du machst dich auf den Heimweg. Ankunft gegen ${clock(data.ankunft)} Uhr.`, 7000); await loadAmt(false); return wegweiser(true); }
  if (s.art === 'ansehen') { wwMerken(s.id); closePanel(); const sp = scene?.sprites.find((q) => q.plotId === s.ziel); if (sp) scene.select({ kind: 'building', sprite: sp }); else openMenu('dorf'); return wegweiser(true); }
  if (s.art === 'ort') { closePanel(); return openOrt(); }
  if (s.art === 'ausflug') { const z = await reiseZiele(true), ziel = (z?.ziele || []).find((q) => q.id === s.ziel); if (!ziel || !ziel.minuten) return toast('Das geht gerade nicht.'); await reisen(ziel, z); return wegweiser(true); }
  if (s.art === 'werk') { closePanel(); wwMerken(s.id); await showWerk(); return wegweiser(true); }
  if (s.art === 'lagerfeuer') { closePanel(); wwMerken(s.id); await showFeuerabend(); return wegweiser(true); }
  if (s.art === 'freund') { closePanel(); wwMerken(s.id); await showFreund(); return wegweiser(true); }
  if (s.art === 'nachhall') { closePanel(); wwMerken(s.id); showNachhall(s); return wegweiser(true); }
  if (s.art === 'reden') { closePanel(); const w = scene?.village.people.find((q) => q.id === s.ziel); if (!w) { openMenu('bewohner'); return; } wwMerken(s.id); scene.select({ kind: 'villager', person: w }); return startTalk(w, s.thema || null); }
  if (s.art === 'helfen') {
    if (!imDorf()) return; closePanel(); const m = s.spiel, ok = await playMinigame(m.art, { schwer: m.schwer, titel: m.titel, text: m.text });
    const { data: r, error } = await db.rpc('tagwerk_fertig', { p_id: s.ziel, p_erfolg: ok }); if (error) return fehler(error);
    if (r.ok) toast(`<b>${esc(m.npc)}:</b> „${esc(r.text)}“${r.extra ? '<br>' + esc(r.extra) : ''}`, 9000);
    db.rpc('get_my_residents').then(({ data: d, error: e }) => { if (!e) scene.setResidents(imDorfFilter(d)); }); await loadAmt(); return wegweiser(true);
  }
}
async function heuteHinweis() {
  if (!wwAus()) return; // der Wegweiser zeigt das schon
  const key = 'mh_heute_' + new Date().toLocaleDateString('de-DE');
  try { if (localStorage.getItem(key)) return; } catch { /* egal */ }
  const { data, error } = await db.rpc('heute'); if (error || !data) return;
  const offen = (data.tagwerk || []).filter((t) => t.status === 'offen');
  if (!offen.length) return;
  { const sig = offen.map((t) => t.npc).sort().join('|'); let alt0 = ''; try { alt0 = localStorage.getItem('mh_heute_sig') || ''; localStorage.setItem('mh_heute_sig', sig); } catch { /* egal */ } if (sig === alt0) return; }
  const namen = offen.map((t) => esc(t.npc)); const liste = namen.length > 1 ? namen.slice(0, -1).join(', ') + ' und ' + namen.at(-1) : namen[0];
  toast(`<b>Heute im Dorf:</b> ${liste} ${offen.length > 1 ? 'könnten' : 'könnte'} deine Hilfe gebrauchen. Schau unter <b>Quests</b> vorbei.`, 9000);
  try { localStorage.setItem(key, '1'); } catch { /* egal */ }
}
function renderGeruechte(body) {
    body.append(p('Was du in Gesprächen erfährst, landet hier. Aus manchen Gerüchten werden Abenteuer.', 'muted small'));
    if (villageState?.auftraege?.length) {
      body.append(h3('Abmachungen'));
      const ab = document.createElement('ul'); ab.className = 'journal'; body.append(ab);
      for (const a of villageState.auftraege) { const li = document.createElement('li'); li.innerHTML = `<b>${esc(a.npc)}: ${esc(a.titel)}</b><br><span class="small">${a.status === 'wartet_holz' ? 'Wartet darauf, dass ich Holz aus dem Dorflager bringe.' : `In Arbeit – fertig ${esc(whenText(a.faellig_at))}.`}</span>`; ab.append(li); }
      body.append(h3('Gerüchte und Hinweise'));
    }
    const ul = document.createElement('ul'); ul.className = 'journal'; body.append(ul);
    const show = (list) => {
      ul.innerHTML = '';
      if (!list.length) { ul.append(p('Noch keine Einträge. Hör dich im Dorf um – manche wissen mehr, als sie sagen.', 'muted small')); return; }
      for (const j of list) { const li = document.createElement('li'); li.innerHTML = `<b>${esc(j.title)}</b>${j.npc ? ` <span class="muted small">· von ${esc(j.npc)}</span>` : ''}<br><span class="small">${esc(j.text)}</span>`; ul.append(li); }
    };
    show([...journalLocal.values()].reverse());
    db.rpc('get_journal').then(({ data, error }) => { if (!error && Array.isArray(data) && active === 'quest' && postReiter === 'geruechte') show(data); });
}

/* ───────────── Postfach im Tagebuch: Chronik und Neuigkeiten ───────────── */
const POST_KAT = [['todo', 'Zu tun', '⚑'], ['chronik', 'Chronik', '❦'], ['charakter', 'Du', '☻'], ['dorf', 'Dorf', '⌂'], ['gilde', 'Gilde', '✒'], ['welt', 'Weltgeschehen', '✷'], ['updates', 'Neuerungen', '✦']];
const POST_LEER = { todo: 'Nichts zu tun.', chronik: 'Die Geschichte des Mooslands hat noch nicht begonnen.', charakter: 'Gerade gibt es nichts Neues über dich.', dorf: 'Im Dorf war es ruhig.', gilde: 'Du bist in keiner Gilde – oder sie hat gerade nichts zu berichten.', welt: 'Aus der Welt ist nichts Neues zu hören.', updates: 'Keine Neuerungen.' };
const AKT = { 1: 'Erster Akt · Rabenbriefe', 2: 'Zweiter Akt · Der Kronenkrieg', 3: 'Dritter Akt · Wer die Krone trägt' };
let postCache = null, postReiter = 'chronik', postAuf = null;
async function postLaden() { const { data, error } = await db.rpc('news_postfach'); if (error || !data) { if (error) console.warn('Postfach:', error.message); return postCache; } postCache = data; postZaehlerSetzen(); return data; }
function postSumme(d = postCache) { return (d ? Object.values(d.zaehler || {}).reduce((a, b) => a + (b || 0), 0) : 0) + hinweise.length; }
function postZaehlerSetzen() { const z = $('post-zahl'); if (!z) return; const n = postSumme(); z.hidden = !n; z.textContent = n > 99 ? '99+' : n; z.classList.toggle('dringend', hinweise.some((h) => h.typ !== 'info')); }
async function postZaehler() { await postLaden(); if (active === 'quest' && !$('panel').hidden && !['geruechte', 'todo'].includes(postReiter)) renderPanel('quest'); }
async function postGelesen(keys) {
  keys = keys.filter(Boolean); if (!keys.length || !postCache) return;
  for (const it of postCache.items) if (keys.includes(it.key) && !it.gelesen) { it.gelesen = true; postCache.zaehler[it.kat] = Math.max(0, (postCache.zaehler[it.kat] || 0) - 1); }
  postZaehlerSetzen(); await db.rpc('news_lesen', { p_keys: keys });
}
const absaetze = (t) => String(t || '').split(/\n{2,}/).map((x) => `<p>${esc(x).replace(/\n/g, '<br>')}</p>`).join('');
let postTodoGezeigt = false;
function renderPostfach(body) {
  if (!postTodoGezeigt && hinweise.some((h) => h.typ !== 'info') && postReiter === 'chronik') { postReiter = 'todo'; postTodoGezeigt = true; }
  const tabs = document.createElement('div'); tabs.className = 'post-tabs'; body.append(tabs);
  const inhalt = document.createElement('div'); body.append(inhalt);
  const zeichne = () => {
    tabs.innerHTML = '';
    for (const [k, n, ic] of [...POST_KAT, ['geruechte', 'Gerüchte', '✎']]) {
      const z = k === 'todo' ? hinweise.length : postCache?.zaehler?.[k] || 0;
      const b = document.createElement('button'); b.type = 'button'; b.className = 'post-tab' + (k === postReiter ? ' an' : '') + (z ? ' neu' : '');
      b.innerHTML = `<span class="pt-ic">${ic}</span>${esc(n)}${z ? `<span class="pt-zahl${k === 'todo' && hinweise.some((h) => h.typ !== 'info') ? ' dringend' : ''}">${z}</span>` : ''}`;
      b.onclick = () => { postReiter = k; postAuf = null; zeichne(); };
      tabs.append(b);
    }
    inhalt.innerHTML = '';
    if (postReiter === 'geruechte') { renderGeruechte(inhalt); return; }
    if (postReiter === 'todo') { renderZuTun(inhalt, zeichne); return; }
    if (!postCache) { inhalt.append(p('Das Postfach wird geholt …', 'muted small')); return; }
    const items = postCache.items.filter((x) => x.kat === postReiter);
    if (postReiter === 'chronik') {
      const k = postCache.kapitel;
      const pi = p('', 'small post-intro'); pi.innerHTML = `<b>Die Krone des Mooslands</b> – eine Geschichte für alle Abenteurer zugleich. ${k?.nr ? `Gerade läuft Kapitel ${k.nr} von 12.` : ''} ${k?.naechstes && k.nr < 12 ? `Das nächste Kapitel folgt ${esc(whenText(k.naechstes))}.` : ''} Was ihr tut, verändert, wie sie ausgeht.`; inhalt.append(pi);
    }
    if (postReiter === 'charakter') inhalt.append(row(btn('Fundbuch aufschlagen', false, showFundbuch)));
    const ung = items.filter((x) => !x.gelesen);
    if (ung.length > 1) inhalt.append(row(btn(`Alle ${ung.length} als gelesen markieren`, false, async () => { await postGelesen(ung.map((x) => x.key)); zeichne(); })));
    if (!items.length) { inhalt.append(p(POST_LEER[postReiter], 'muted small')); return; }
    const ul = document.createElement('ul'); ul.className = 'post-liste'; inhalt.append(ul);
    let aktZuletzt = null;
    for (const it of items) {
      if (postReiter === 'chronik' && it.ref?.akt && it.ref.akt !== aktZuletzt) { aktZuletzt = it.ref.akt; const t = document.createElement('li'); t.className = 'post-akt'; t.textContent = AKT[it.ref.akt] || ''; ul.append(t); }
      const li = document.createElement('li'); li.className = 'post-item' + (it.gelesen ? ' gelesen' : ' ungelesen') + (postAuf === it.key ? ' auf' : '');
      const kurz = String(it.text || '').replace(/\s+/g, ' ').slice(0, 110);
      li.innerHTML = `<div class="pi-kopf"><b>${esc(it.titel)}</b><span class="pi-zeit">${esc(agoText(it.at))}</span></div>` +
        (postAuf === it.key ? `<div class="pi-text">${absaetze(it.text)}</div>` : `<div class="pi-kurz small">${esc(kurz)}${(it.text || '').length > 110 ? ' …' : ''}</div>`);
      if (postAuf === it.key && it.aktion && (it.ref?.story_wahl || it.ref?.herrscher)) {
        const r = document.createElement('div'); r.className = 'row';
        for (const [k, t] of it.ref.optionen || []) r.append(btn(t, it.ref.story_wahl ? true : k === 'ja', async (e) => {
          e.stopPropagation();
          const { data: x, error } = it.ref.story_wahl ? await db.rpc('story_waehlen', { p_kapitel: Number(it.ref.story_wahl), p_wahl: k }) : await db.rpc('herrscher_antwort', { p_id: Number(it.ref.herrscher), p_wahl: k });
          toast(esc(error ? error.message : x.text), 9000); if (!error && it.ref.herrscher) it.aktion = false; hinweiseCheck(); postZaehler();
        }));
        li.append(r);
      }
      li.onclick = async () => { postAuf = postAuf === it.key ? null : it.key; if (!it.gelesen) await postGelesen([it.key]); zeichne(); };
      ul.append(li);
    }
  };
  zeichne();
  postLaden().then(() => { if (active === 'quest' && body.isConnected) zeichne(); });
}
// Nach dem Login: ein einziges Fenster mit Zählern je Bereich – lesen oder später
async function postfachPopup() {
  const [d, kl] = await Promise.all([postLaden(), schlachtLaden(), hinweiseCheck()]); if (!d || questWin || document.querySelector('.post-ov')) return;
  const kaempfe = (kl || []).filter((x) => (x.meine || x.betroffen) && x.status !== 'vorbei');
  const n = postSumme(d); if (!n && !kaempfe.length) return;
  const { box, close } = amtOverlay(); box.classList.add('abschluss', 'post-ov');
  const kap = d.items.find((x) => x.kat === 'chronik' && !x.gelesen);
  box.innerHTML = `<span class="amt-label">Dein Postfach</span><h2>${!n ? 'Willkommen zurück' : n === 1 ? 'Eine Neuigkeit wartet' : n + ' Neuigkeiten warten'}</h2>` +
    (kap ? `<p class="small post-teaser"><b>${esc(kap.titel)}</b><br>${esc(String(kap.text).split(/\n/)[0].slice(0, 170))} …</p>` : '');
  const ul = document.createElement('div'); ul.className = 'post-kats'; box.append(ul);
  for (const [k, name, ic] of POST_KAT) {
    const z = k === 'todo' ? hinweise.length : d.zaehler?.[k] || 0;
    const r = document.createElement('button'); r.type = 'button'; r.className = 'post-kat' + (z ? ' neu' : '');
    r.innerHTML = `<span class="pt-ic">${ic}</span><span>${esc(name)}</span><span class="pk-zahl">${z || '–'}</span>`;
    r.disabled = !z; r.onclick = () => { close(); postReiter = k; postAuf = null; openMenu('quest'); };
    ul.append(r);
  }
  for (const x of kaempfe.slice(0, 2)) {
    const r = document.createElement('button'); r.type = 'button'; r.className = 'post-kampf';
    r.innerHTML = `<b>⚔ ${esc(schArt(x))} – ${esc(x.ort_name || '')}</b><span class="small">${esc(schGegen(x))} · ${x.status === 'vorbereitung' ? 'noch ' + esc(restText(x.prep_bis)) + ' Vorbereitung' : x.status === 'kampf' ? 'der Kampf läuft' : 'angekündigt'}${x.meine && !x.betroffen ? ' · du hilfst mit' : ''}</span>`;
    r.onclick = () => { close(); showSchlacht(x.id); }; box.append(r);
  }
  if (d.offen) box.append(p(`${d.offen === 1 ? 'Eine Entscheidung wartet' : d.offen + ' Entscheidungen warten'} auf dich (unter „Du“).`, 'small ok'));
  box.append(row(btn('Lesen', true, () => { close(); postReiter = (POST_KAT.find(([k]) => (k === 'todo' ? hinweise.length : d.zaehler?.[k])) || ['chronik'])[0]; postAuf = null; openMenu('quest'); }), btn('Später', false, close)));
}
// Beruf: frei wählbar aus allen Dorfberufen, Wechsel alle 7 Tage
let berufeCache = null;
async function berufeLaden() { if (berufeCache) return berufeCache; const { data } = await db.rpc('berufe_liste'); berufeCache = Array.isArray(data) ? data : []; return berufeCache; }
const BERUF_RES = { holz: 'Holz', stein: 'Stein', nahrung: 'Nahrung', waren: 'Werkzeug & Waren', stimmung: 'Stimmung', schutz: 'Schutz' };
function berufText(b) {
  if (!b) return '';
  return `Arbeitet ${b.gebaeude_name ? 'im ' + b.gebaeude_name : 'ohne feste Werkstatt'} und bringt dem Dorf ${BERUF_RES[b.res] || b.res}. Würfe mit ${b.fert.map(FERT_NAME).join(' und ')} +2. Doppelte Erfahrung und Wirkung beim Üben: ${b.uebung.length ? b.uebung.join(', ') : '–'}.`;
}
function berufWahl(liste, wert) {
  const sel = document.createElement('select'); sel.className = 'beruf-sel';
  sel.innerHTML = '<option value="">– Beruf wählen –</option>' + Object.entries(BERUF_RES).map(([res, nm]) => {
    const js = liste.filter((b) => b.res === res); return js.length ? `<optgroup label="${esc(nm)}">${js.map((b) => `<option value="${esc(b.job)}"${b.job === wert ? ' selected' : ''}>${esc(b.job)}</option>`).join('')}</optgroup>` : '';
  }).join('');
  return sel;
}
async function berufBox(el) {
  const liste = await berufeLaden(); if (!el.isConnected) return;
  el.innerHTML = ''; el.append(h3('Beruf'));
  const mein = liste.find((b) => b.job === me?.beruf);
  const pb = p('', 'small'); pb.innerHTML = mein ? `<b>${esc(mein.job)}</b>: ${esc(berufText(mein))}` : 'Du hast noch keinen Beruf. Wähle frei aus allen Berufen des Dorfs – du arbeitest dann wie die Bewohner an deinem Arbeitsplatz und wohnst dort.'; el.append(pb);
  const sel = berufWahl(liste, me?.beruf), info = p('', 'small muted');
  const zeig = () => { const b = liste.find((x) => x.job === sel.value); info.textContent = b && b.job !== me?.beruf ? berufText(b) : ''; };
  sel.onchange = zeig;
  const gesperrt = me?.beruf_ab && new Date(me.beruf_ab) > new Date();
  const k = btn(me?.beruf ? 'Beruf wechseln' : 'Beruf wählen', true, async () => {
    if (!sel.value) return; const { data: x, error } = await db.rpc('beruf_waehlen', { p_job: sel.value });
    toast(esc(error ? error.message : x.text), 9000);
    if (!error) { const { data: m } = await db.rpc('get_my_character'); if (m) me = { ...me, ...m }; renderPanel('charakter'); loadVillageState?.(); }
  });
  if (gesperrt) { sel.disabled = true; k.disabled = true; }
  el.append(row(sel, k), info);
  if (gesperrt) el.append(p(`Umlernen braucht Zeit: wechseln kannst du wieder ab ${new Date(me.beruf_ab).toLocaleString('de-DE', { day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' })} Uhr.`, 'small muted'));
}
// Orden und verdiente Titel im Charakterprofil (nur was man sich verdient hat)
async function ordenBox(el) {
  const { data: a } = await db.rpc('spieler_auszeichnungen'); if (!a || !el.isConnected) return;
  const k = a.kombi || {}, o = k.orden || {}, tl = a.titel || [];
  const zahl = (n) => Number(n || 0).toLocaleString('de-DE');
  let h = '<div class="ans-head"><span>Orden und Titel</span></div>';
  if (o.stufe > 0) h += `<div class="orden orden-${o.metall}"><span class="orden-medaille" aria-hidden="true"></span><div><b>${esc(o.name)}</b><div class="small">Höchste Kombi: ${zahl(k.wert)}× Serie${o.naechste ? ` · nächste Stufe ab ${zahl(o.naechste)}×` : ' · höchste Stufe'}</div></div></div>`;
  else h += `<div class="small muted">Höchste Kombi: ${zahl(k.wert)}×. Den ersten Orden gibt es ab 100 Treffern am Stück.</div>`;
  if (tl.length) h += `<div class="titel-liste">${tl.map((t) => `<span class="titel" title="${esc(t.text)}">${esc(t.name)}</span>`).join('')}</div><div class="small muted">${tl.map((t) => `<b>${esc(t.name)}:</b> ${esc(t.text)}`).join('<br>')}</div>`;
  else h += '<div class="small muted">Noch keine Titel – die bekommt man nur für echte Taten.</div>';
  el.innerHTML = h;
}
async function ruhmBox(el) {
  const { data: r } = await db.rpc('ruhm_info'); if (!r || !el.isConnected) return;
  const ziel = r.naechstes_bei, pr = Math.min(100, Math.round((r.ruhm / ziel) * 100));
  el.innerHTML = `<div class="ans-head"><span>Ruhm</span><b>${r.ruhm}</b></div><div class="ruhm-bar"><span style="width:${pr}%"></span></div>
    <div class="small">Nebendörfer: ${r.nebendoerfer} von ${r.max} · das nächste ab ${ziel} Ruhm.<br>Eroberungen ab ${r.erobern_ab} Ruhm, gegen einen Kriegsgegner schon ab ${r.erobern_krieg_ab}.</div>
    <div class="small muted">So wächst dein Ruhm: ${r.quellen.map(esc).join(' · ')}.</div>`;
}
addEventListener('mh-kampf-ende', async (e) => {
  const r = e.detail || {}; if (!r.serie || r.serie < 10) return;
  const { data } = await db.rpc('kampf_rekord', { p_serie: r.serie, p_kills: r.kills || 0 });
  if (data && data.orden) toast(`<b>Neuer Orden: ${esc(data.orden.name)}</b> – für ${Number(data.wert).toLocaleString('de-DE')} Treffer am Stück. Zu sehen in deinem Charakterprofil.`, 10000);
  else if (data && data.rekord) toast(`Neue höchste Kombi: ${Number(data.wert).toLocaleString('de-DE')}× Serie!`, 6000);
});
/* ───────────── Dorf-Log und Schwarzes Brett ───────────── */
async function geredeLaden() { if (!scene || !scene.village) return; const { data } = await db.rpc('dorf_log'); if (Array.isArray(data)) scene.village.gerede.setChronik(data); }
async function showDorfLog(immer) {
  const { data, error } = await db.rpc('dorf_log'); if (error || !Array.isArray(data)) return;
  if (!immer && !data.some((e) => e.neu)) { db.rpc('dorf_gesehen'); return; }
  const { box, close } = amtOverlay(); box.classList.add('abschluss', 'dorflog');
  const zeit = (t) => new Date(t).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' });
  // automatisch nach dem Login nur das Neue; Bekanntes nur, wenn man die Chronik selbst öffnet
  const alt = immer ? data.filter((e) => !e.neu).reverse() : [], neu = data.filter((e) => e.neu).reverse();
  if (!immer) db.rpc('dorf_gesehen');
  box.innerHTML = `<span class="amt-label">Dorfchronik</span><h2>${neu.length ? 'Seit deinem letzten Besuch' : 'Was zuletzt im Dorf geschah'}</h2>
    <ul class="dorflog-liste">${alt.map((e) => `<li class="alt"><span class="zeit">${esc(zeit(e.at))}</span> ${esc(e.text)}</li>`).join('')}${neu.map((e) => `<li class="neu"><span class="zeit">${esc(zeit(e.at))}</span> ${esc(e.text)}</li>`).join('')}</ul>`;
  box.append(row(btn('Gelesen', true, () => { close(); db.rpc('dorf_gesehen'); })));
  const ul = box.querySelector('.dorflog-liste'); requestAnimationFrame(() => { ul.scrollTop = ul.scrollHeight; });
}
function brettWahl() {
  const { box, close } = amtOverlay(); box.classList.add('frage');
  box.innerHTML = '<span class="amt-label">Schwarzes Brett</span><h2>Was willst du lesen?</h2><p class="small">Am Brett hängt, was im Dorf geschehen ist – und was es zu tun gibt.</p>';
  box.append(row(btn('Neuigkeiten', true, () => { close(); showDorfLog(true); }), btn('Quests', true, () => { close(); openMenu('quests'); }), btn('Schließen', false, close)));
}

/* ───────────── Weltgeschichte: gemeinsame Ereignisse und Nachrichten ───────────── */
let newsOffen = false; const newsGezeigt = new Set();
function showNachrichten(alle) {
  const liste = (alle || []).filter((n) => !newsGezeigt.has(n.id));
  if (!liste.length || newsOffen || questWin) return; newsOffen = true; liste.forEach((n) => newsGezeigt.add(n.id)); db.rpc('nachrichten_gesehen');
  const { box, close } = amtOverlay(); box.classList.add('abschluss', 'nachrichten');
  box.innerHTML = `<span class="amt-label">Neuigkeiten erreichen dich</span><h2>Was man sich erzählt</h2>
    <ul class="abs-ertrag">${liste.map((n) => `<li><b>${esc(n.titel)}</b>${n.von ? ` <span class="small muted">· aus ${esc(n.von)}</span>` : ''}<br>${esc(n.text)}${n.ich ? '<br><span class="small ok">Das warst du.</span>' : ''}</li>`).join('')}</ul>
    <p class="small muted">Nachrichten reisen mit Boten und Händlern – ferne Orte erfahren es später, und manchmal verzerrt.</p>`;
  box.append(row(btn('Verstanden', true, () => { close(); newsOffen = false; db.rpc('nachrichten_gesehen'); })));
}
function renderWelt(wrap, list) {
  wrap.append(schild('Was im Land geschieht'));
  wrap.append(p('Weltereignisse gibt es nur einmal. Wer sie zuerst zu Ende bringt, schreibt Geschichte – für alle Spieler. Die anderen erfahren davon, sobald die Nachricht bei ihnen ankommt.', 'brett-hinweis small'));
  const g = document.createElement('div'); g.className = 'zettel-grid'; wrap.append(g);
  list.welt.forEach((w, i) => {
    const z = zettel('weltquest' + (w.geschehen ? ' erledigt' : ''), ROT[(i + 3) % ROT.length]);
    z.innerHTML = `<span class="q-slot">Weltereignis</span>${w.dauer?.kampf ? ` <span class="q-kampfbadge">${KAMPF()}Kampf</span>` : ''}<b class="auf-titel">${esc(w.titel)}</b><p class="small">${esc(w.kurz)}</p>`;
    if (w.geschehen) z.append(p(`Geschehen: ${w.geschehen.titel} – ${w.geschehen.ich ? 'durch dich' : 'durch ' + (w.geschehen.wer || 'jemanden')}, ${new Date(w.geschehen.seit).toLocaleDateString('de-DE')}.`, 'small welt-geschehen'));
    else if (w.laeuft) z.append(row(btn('Weiterspielen', true, () => { const r = list.laufend?.run; if (r) resumeQuest(r); })));
    else if (!w.hier) z.append(p(`Beginnt in ${w.fundort_name}. Reise dorthin (Karte → ${w.fundort_name} → Hinreisen).`, 'muted small'));
    else if (list.laufend) z.append(p('Erst die laufende Reise beenden.', 'muted small'));
    else {
      const msg = p('', 'small error');
      const go = async (beg) => {
        if (!(await aufbruchOk(w.id, w.titel))) return;
        const { data: r, error: e } = await db.rpc('quest_start', { p_quest: w.id, p_begleiter: beg });
        if (e) { msg.textContent = e.message; return; } if (!r.ok) { msg.textContent = r.grund; return; }
        launchQuest(r.view);
      };
      if (w.fundort) z.append(row(btn('Darauf einlassen', true, () => go([]))), msg);
      else {
        const open = btn('Ansehen', false, () => { open.remove(); const pk = companionPicker(list.begleiter); z.append(pk.el, row(btn('Aufbrechen', true, () => go([...pk.chosen]))), msg); });
        z.append(row(open));
      }
    }
    g.append(z);
  });
}
/* ───────────── Reisen, fremde Orte, Beschäftigung, Abschluss ───────────── */
const ORT_ART = { grossstadt: 'Großstadt', stadt: 'Stadt', dorf: 'Dorf', burg: 'Burg', kloster: 'Kloster', sonder: 'Ort' };
const FERT_IDS = ['anpacken', 'flink', 'spuren', 'heilkunde', 'ueberreden', 'einschuechtern', 'beruhigen', 'feilschen', 'menschenkenntnis', 'altes_wissen', 'kampf'];
const FERT_STUFE = ['Ungeübt', 'Anfänger', 'Geübt', 'Erfahren', 'Gewandt', 'Meister', 'Großmeister'];
const FERT_NAME = (id) => (id === 'kampf' ? 'Waffenübung' : CHECKS[id]?.name || id);
function bestaetige({ titel, text, ja = 'Ja', nein = 'Abbrechen', extra = null }) {
  return new Promise((res) => {
    const { box, close } = amtOverlay(); box.classList.add('frage');
    box.innerHTML = `<h2>${esc(titel)}</h2><p>${esc(text)}</p>`;
    if (extra) box.append(extra);
    box.append(row(btn(ja, true, () => { close(); res(true); }), btn(nein, false, () => { close(); res(false); })));
  });
}
// Vor langen Entscheidungen: wie lange bin ich weg?
async function aufbruchOk(id, titel) {
  const { data: d, error } = await db.rpc('quest_dauer', { p_quest: id });
  if (error || !d || (d.max || 0) < 20) return true;
  const weg = d.min === d.max ? `ca. ${dauerText(d.max)}` : `je nach Weg ${dauerText(d.min)} bis ${dauerText(d.max)}`;
  return bestaetige({ titel: `Aufbrechen: ${titel}`, text: `Die Wege dauern ${weg}${d.heimweg ? `, dazu kommt der Rückweg (ca. ${dauerText(d.heimweg)})` : ''}.${d.anzeige && d.kampf ? ` ${d.anzeige === 'Belagerung' ? 'Es geht um eine Belagerung' : d.anzeige === 'Schlacht' ? 'Es wird eine Schlacht geben' : 'Es wird gekämpft'} (ca. ${d.kampf} Min.).` : ''} Solange du fort bist, kannst du im Dorf nichts tun und dein Platz dort bleibt leer.`, ja: 'Aufbrechen' });
}
let zieleCache = null, zieleAt = 0;
async function reiseZiele(neu = false) {
  if (!neu && zieleCache && Date.now() - zieleAt < 20000) return zieleCache;
  if (unterwegs) await wegGemeldet();
  const { data, error } = await db.rpc('reise_ziele'); if (error) { console.warn('Reiseziele:', error.message); return null; }
  zieleCache = data; zieleAt = Date.now(); return data;
}
async function reisen(ziel, z) {
  const an = new Date(Date.now() + ziel.minuten * 60000).toISOString();
  // Steht man in einer Kampfliste, die noch nicht begonnen hat: zum Beginn zählt nur, wer dort ist
  const liste = (schlachtCache || []).find((x) => x.meine && ['angekuendigt', 'vorbereitung'].includes(x.status) && x.ort_name !== ziel.name);
  if (ziel.sturm_ab) { toast(`<b>Sturm auf See.</b> Kein Seemann fährt jetzt hinaus. Nächste ruhige Abfahrt: ${uhrzeit(ziel.sturm_ab)} Uhr.`, 8000); return; }
  const ok = await bestaetige({ titel: ziel.heim ? `Heim nach ${ziel.name}` : `Reise nach ${ziel.name}`,
    text: `${z.zustand === 'weg' ? 'Du drehst ab und gehst von deiner jetzigen Stelle aus weiter: ' : `Von ${z.von_name || 'hier'} aus `}bist du ca. ${dauerText(ziel.minuten)} ${ziel.see ? 'unterwegs, erst zum Wasser und dann mit dem Schiff' : 'zu Fuß unterwegs'} – Ankunft gegen ${clock(an)} Uhr.${ziel.heim ? '' : ' Solange du fort bist, kannst du daheim nichts tun und dein Platz im Dorf bleibt leer.'}${liste ? ` Achtung: Du stehst in der Kampfliste von ${liste.ort_name}. Bist du zum Kampfbeginn gegen ${clock(liste.prep_bis)} Uhr nicht dort, zählst du nicht mit und verlierst etwas Ansehen.` : ''}`, ja: 'Aufbrechen' });
  if (!ok) return;
  if (unterwegs) await wegGemeldet();
  const { data, error } = await db.rpc('reise_start', { p_ziel: ziel.heim ? 'heim' : ziel.id });
  if (error) { toast(esc(error.message)); return; }
  zieleCache = null; document.querySelector('.ort-overlay')?.remove();
  toast(`<b>Du brichst auf nach ${esc(data.ziel_name)}.</b> Ankunft gegen ${clock(data.ankunft)} Uhr.${data.warnung ? '<br>' + esc(data.warnung) : ''}`, 9000);
  loadAmt(false);
}
// Info-Karte der Weltkarte: Reise-Knopf für die Orte, die man besuchen kann
function karteAktion(o, box) {
  const kampf = document.createElement('div'); kampf.className = 'wk-kampf'; box.append(kampf);
  const lehen = document.createElement('div'); box.append(lehen);
  db.rpc('lehen_info', { p_ort: o.id }).then(({ data: li }) => {
    if (!lehen.isConnected || !li?.moeglich) return;
    if (li.laeuft) { lehen.append(p(li.meine ? `Du wirbst um den Lehenseid von ${o.name}.` : `${li.von} wirbt um den Lehenseid von ${o.name}.`, 'small')); if (li.meine) lehen.append(row(btn('Werbung ansehen', false, () => { weltkarte?.schliessen?.(); lehenOeffnen(); }))); return; }
    lehen.append(row(btn('🤝 Um den Lehenseid werben', false, () => lehenStartDialog(o, li))));
  });
  db.rpc('welt_kampf_info', { p_ort: o.id }).then(({ data }) => {
    if (!kampf.isConnected || !Array.isArray(data)) return;
    for (const k of data) {
      const d = document.createElement('div'); d.className = 'wk-kampf-item';
      if (k.fehde) {
        d.innerHTML = `<b>⚔ Fehde: ${esc(k.a_name)} gegen ${esc(k.b_name)}</b><p class="small">${esc(k.text)}</p><p class="small muted">Wer mitkämpft, gibt den Ausschlag. Bisher gesiegt: ${k.helfer_a} für ${esc(k.a_name)}, ${k.helfer_b} für ${esc(k.b_name)}.</p>`;
        if (k.meine_seite || k.geholfen) d.append(p(`Du hast schon für ${esc(k.meine_seite === 'a' ? k.a_name : k.b_name)} gekämpft.`, 'small muted'));
        else if (!k.hier) d.append(p(`Um für ${esc(k.fuer)} zu kämpfen, musst du in ${esc(k.fuer)} sein.`, 'small muted'));
        else d.append(row(btn(`Für ${k.fuer} kämpfen`, true, () => kartenKampf(k))));
        kampf.append(d); continue;
      }
      d.innerHTML = `<b>⚔ ${esc(k.text)}</b>`;
      if (k.geholfen) d.append(p('Du hast hier schon gekämpft.', 'small muted'));
      else if (!k.hier) d.append(p(`Um mitzukämpfen, musst du in ${esc(k.ort_name || o.name)} sein.`, 'small muted'));
      else d.append(row(btn('Mitkämpfen', true, () => kartenKampf(k))));
      kampf.append(d);
    }
  });
  const slot = document.createElement('div'); slot.className = 'wk-reise'; box.append(slot);
  reiseZiele().then((z) => {
    if (!z || !slot.isConnected) return; const ziel = (z.ziele || []).find((x) => x.id === o.id); if (!ziel) return;
    if (ziel.hier) {
      slot.append(p(z.zustand === 'ort' ? 'Hier bist du gerade.' : 'Hier ist dein Zuhause.', 'small muted'));
      if (z.zustand === 'ort') slot.append(row(btn('Ort ansehen', true, () => { weltkarte?.schliessen?.(); openOrt(); })));
      return;
    }
    if (ziel.aktuelles_ziel) { slot.append(p('Hierhin bist du gerade unterwegs.', 'small muted')); return; }
    if (!['daheim', 'ort', 'weg'].includes(z.zustand)) { slot.append(p(z.zustand === 'quest' ? 'Du bist gerade auf einer Reise. Wenn sie zu Ende ist, kannst du von hier aus losziehen.' : z.zustand === 'weg' ? 'Du bist schon zu Fuß unterwegs.' : 'Wähle erst deinen Weg nach dem Abenteuer.', 'small muted')); return; }
    slot.append(row(btn(`${z.zustand === 'weg' ? 'Stattdessen hierhin' : ziel.heim ? 'Heimreisen' : 'Hinreisen'} · ca. ${dauerText(ziel.minuten)}`, true, () => reisen(ziel, z))));
  });
}
async function kartenKampf(k) {
  if (questWin) return;
  // Fehde gegen einen Ort, mit dessen Reich Frieden herrscht: erst nachfragen
  if (k.fehde) {
    const { data: fr } = await db.rpc('fehde_friede_pruefen', { p_ereignis: k.id });
    if (fr?.bricht && !(await bestaetige({ titel: `Den Frieden mit ${fr.reich} brechen?`, text: fr.text, ja: 'Trotzdem kämpfen', nein: 'Lieber raushalten' }))) return;
  }
  const { data: kw } = await db.rpc('kampf_werte');
  weltkarte?.schliessen?.();
  const res = await playBattle({ titel: k.fehde ? `Für ${k.fuer} gegen ${k.gegen}` : k.text, text: k.fehde ? `Die Leute von ${k.fuer} verlassen sich auf dich.` : 'Die Leute verlassen sich auf dich.', dauer: 180, schwer: 2, gegner: k.gegner, ort: 'wald', heroPlan: heroPlan(), meta: kw || {} });
  const ok = !!(res && (res.sieg || res.erfolg || res === true));
  const { data, error } = await db.rpc('welt_kampf_ende', { p_ereignis: k.id, p_erfolg: ok });
  toast(error ? esc(error.message) : `<b>${ok ? 'Gesiegt!' : 'Zurückgeschlagen.'}</b> ${esc(data?.text || '')}`, 8000);
  loadAmt(false); refreshHero(true);
}
// Stiller Ort: sich umsehen. Was man entdeckt, steht im Fundbuch (Tagebuch → „Du“)
async function fundZeigen(box) {
  const { data: f, error } = await db.rpc('ort_umsehen'); if (!box.isConnected) return;
  if (error || !f) { if (error) console.warn('Umsehen:', error.message); box.append(p('Ein stiller Ort. Du bleibst eine Weile und lauschst.', 'small')); return; }
  box.className = 'fund';
  box.innerHTML = `<p>${esc(f.stimmung)}</p><h3>${esc(f.titel)}</h3><p class="nh-text">${esc(f.text)}</p><p class="small muted">${f.neu ? 'Steht jetzt in deinem Fundbuch' : 'Das kennst du schon aus deinem Fundbuch'} (${f.gefunden} von ${f.gesamt}).${f.rest ? ' Hier gibt es noch etwas zu entdecken, an einem anderen Tag.' : ''}</p>`;
}
async function showFundbuch() {
  const { data: d, error } = await db.rpc('fundbuch_liste'); if (error || !d) { toast(esc(error?.message || 'Das Fundbuch klemmt gerade.')); return; }
  const { box, close } = amtOverlay(); box.classList.add('nachhall');
  box.innerHTML = `<span class="amt-label">Dein Fundbuch</span><h2>${d.funde.length} von ${d.gesamt} Funden</h2>` + (d.funde.length ? d.funde.map((f) => `<div class="fund"><h3>${esc(f.titel)}</h3><p>${esc(f.text)}</p><p class="small muted">${esc(f.ort)}</p></div>`).join('') : '<p>Noch leer. An stillen Orten auf der Karte gibt es etwas zu entdecken, zum Beispiel am Steg oder beim hohlen Baum.</p>');
  const teil = (titel, html) => { const x = document.createElement('div'); x.innerHTML = `<h2 class="fund-teil">${titel}</h2>${html}`; box.append(x); };
  if (d.natur?.length) {
    const da = d.natur.filter((n) => n.name), gr = document.createElement('div'); gr.className = 'natur-gitter'; const info = p(da.length ? 'Tippe auf ein Bild.' : 'Wer arbeitet, sieht etwas. Nach jeder Arbeit unter „Üben“ kann hier ein Bild dazukommen.', 'small natur-info');
    const ZEIT = { fruehling: 'Frühling', sommer: 'Sommer', herbst: 'Herbst', winter: 'Winter' }, WO = { wald: 'beim Holzschlagen oder auf der Pirsch', wiese: 'auf dem Feld oder beim Kräutersammeln', hang: 'am Hang oder im Steinbruch', dorf: 'mitten im Dorf', wasser: 'dort, wo Wasser ist' };
    for (const n of d.natur) { const b = document.createElement('button'); b.type = 'button'; b.className = 'natur-karte' + (n.name ? '' : ' leer'); b.append(naturBild(n, 48)); b.setAttribute('aria-label', n.name || 'Noch nicht gesehen'); b.onclick = () => { info.innerHTML = n.name ? `<b>${esc(n.name)}</b> ${esc(n.text)} <span class="muted">Zuerst gesehen in ${esc(n.ort || 'der Gegend')}${n.anzahl > 1 ? `, seitdem ${n.anzahl}-mal` : ''}.</span>` : `Noch nicht gesehen. Zu finden ${n.jz.length === 4 ? 'das ganze Jahr' : 'im ' + liste(n.jz.map((z) => ZEIT[z]))}, ${WO[n.wo[0]]}.`; }; gr.append(b); }
    teil(`Pflanzen und Tiere · ${da.length} von ${d.natur.length}`, ''); box.append(info, gr);
  }
  if (d.geschichten?.length) teil('Am Feuer gehört', d.geschichten.map((g) => `<details class="fund"><summary><b>${esc(g.titel)}</b> <span class="small muted">${esc(g.name || '')} · ${g.gehoert < g.gesamt ? `${g.gehoert} von ${g.gesamt} Abenden` : 'ganz gehört'}</span></summary>${(g.kapitel || []).map((k) => `<p>${esc(k)}</p>`).join('')}</details>`).join(''));
  if (d.freunde?.length) teil('Von Freunden', d.freunde.map((f) => `<div class="fund"><h3>${esc(f.titel)}</h3><p>${esc(f.text)}</p><p class="small muted">${esc(f.name)}</p></div>`).join(''));
  box.append(row(btn('Zuklappen', true, close)));
}
// Ein fremder Ort: Leute, Spieler, Aufgaben, Weiterreise
async function openOrt() {
  const { data: o, error } = await db.rpc('ort_besuch');
  if (error || !o) { toast(error ? esc(error.message) : 'Du bist gerade nicht in einem fremden Ort.'); return; }
  document.querySelector('.ort-overlay')?.remove();
  const { ov, box, close } = amtOverlay(); ov.classList.add('ort-overlay'); box.classList.add('ort-box');
  box.append(ortBildCanvas(o.bild, scene?.echteZeit || scene?.mood?.season));
  const kopf = document.createElement('div');
  kopf.innerHTML = `<span class="amt-label">${esc(ORT_ART[o.art] || 'Ort')}${o.reich?.name ? ' · ' + esc(o.reich.name) : ''}</span><h2>${esc(o.name)}</h2><p>${esc(o.text || '')}</p>${o.existenz ? `<p class="small muted">${esc(o.existenz)}</p>` : ''}`;
  if (o.art === 'sonder') {
    box.append(kopf);
    const typ = (o.spezial || [])[0];
    if (!SONDER_AKTION.has(typ)) { const fd = document.createElement('div'); box.append(fd, btn('Weiter', true, close)); fundZeigen(fd); return; }
    box.append(h3('Was man hier tun kann'));
    const ak = document.createElement('div'); ak.className = 'sonder-aktionen'; box.append(ak, btn('Schließen', false, close)); ak.append(p('…', 'muted small'));
    const { data: si } = await db.rpc('sonder_info', { p_ort: o.id });
    ak.innerHTML = '';
    if (!si) return;
    if (si.frei_ab) { ak.append(p(`Das hast du hier vor Kurzem schon getan. Wieder möglich ab ${new Date(si.frei_ab).toLocaleDateString('de-DE', { weekday: 'long', day: 'numeric', month: 'long' })}.`, 'muted small')); return; }
    const tun = async (wahl, titel) => {
      if (!(await bestaetige({ titel: `${titel}?`, text: si.tage === 3 ? 'Das geht hier alle drei Tage.' : 'Das geht hier nur einmal pro Woche.', ja: 'Ja' }))) return;
      const { data: r, error } = await db.rpc('sonder_aktion', { p_ort: o.id, p_wahl: wahl });
      if (error) { toast(esc(error.message)); return; }
      ak.innerHTML = ''; ak.append(p(esc(r.text)));
      if (r.reise) { close(); loadVillageState?.(); }
    };
    if (typ === 'klause') {
      ak.append(p('Der Einsiedler lehrt dich eine Fertigkeit deiner Wahl – ein großer Schritt nach vorn.', 'small'));
      const sel = document.createElement('select'); sel.className = 'sonder-sel'; sel.innerHTML = si.aktionen.map((a) => `<option value="${esc(a.id)}">${esc(FERT_NAME(a.id))}</option>`).join('');
      ak.append(sel, btn('Lernen', true, () => tun(sel.value, `${FERT_NAME(sel.value)} lernen`)));
    } else {
      for (const a of si.aktionen) {
        const r = document.createElement('div'); r.className = 'sonder-row';
        r.innerHTML = `<div><b>${esc(a.titel)}</b>${a.gut ? ' <span class="small rang-auf">guter Kurs</span>' : ''}${a.text ? `<br><span class="small muted">${esc(a.text)}</span>` : ''}</div>`;
        r.append(btn(typ === 'markt' || typ === 'inselmarkt' ? 'Tauschen' : typ === 'hexe' ? 'Brauen lassen' : typ === 'faehre' || typ === 'leuchtturm' ? 'Übersetzen' : 'Los', true, () => tun(a.id, a.titel)));
        ak.append(r);
      }
    }
    return;
  }
  box.append(kopf, h3('Leute hier'));
  const grid = document.createElement('div'); grid.className = 'ort-leute'; box.append(grid);
  const karte = (look, name, html, cls) => { const d = document.createElement('div'); d.className = 'ort-person ' + (cls || ''); d.append(portraitCanvas(planFromLook(look, name), 56)); const t = document.createElement('div'); t.innerHTML = html; d.append(t); grid.append(d); return t; };
  for (const sp of o.spieler || []) karte(sp.look, sp.name, `<b>${esc(sp.name)}</b> <span class="tag-spieler">Spieler</span><br><span class="small">${sp.hausherr ? 'wohnt hier' : 'zu Gast aus ' + esc(sp.heimat || 'der Fremde')}</span>`, 'spieler');
  for (const n of o.bewohner || []) {
    if (n.namenlos) { karte(n.look, n.name, `<span>${esc(n.beruf)}</span><br><span class="small">kennt dich nicht</span>`, 'grau'); continue; }
    const t = karte(n.look, n.name, `<b>${esc(n.name)}</b> · <span class="small">${esc(n.beruf)}</span><br><span class="small muted">${esc(n.kennt ? n.stimmung : 'fremd')}${n.zustand !== 'gesund' ? ' · ' + esc(n.zustand) : ''}</span>`);
    t.append(btn('Ansprechen', false, () => {
      close();
      startTalk({ id: n.id, name: n.name, job: n.beruf, plan: planFromLook(n.look, n.name), wesen: n.wesen, stimmung: n.kennt ? n.stimmung : 'fremd', fremd: true, onEnde: () => setTimeout(openOrt, 250) });
    }));
  }
  if (!(o.spieler || []).length && !(o.bewohner || []).length) grid.append(p('Gerade ist niemand vor der Tür, der Zeit für dich hat.', 'muted small'));
  if ((o.neuigkeiten || []).length) {
    box.append(h3('Was man sich hier erzählt'));
    const ul = document.createElement('ul'); ul.className = 'ort-news';
    ul.innerHTML = o.neuigkeiten.map((n) => `<li>${n.titel ? `<b>${esc(n.titel)}</b><br>` : ''}${esc(n.text)} <span class="small muted">· ${esc(n.quelle)}</span></li>`).join('');
    box.append(ul);
  }
  if ((o.quests || []).length) {
    box.append(h3('Was es hier zu tun gibt'));
    for (const q of o.quests) {
      const z = document.createElement('div'); z.className = 'ort-quest';
      z.innerHTML = `<b>${esc(q.titel)}</b><p class="small">${esc(q.kurz || q.beschreibung || '')}</p>${q.dauer?.kampf ? `<p class="small q-kampfhint">${KAMPF()}Mit Kampf (ca. ${q.dauer.kampf} Min.)</p>` : ''}`;
      const msg = p('', 'small error');
      z.append(row(btn('Darauf einlassen', true, async () => {
        if (!(await aufbruchOk(q.id, q.titel))) return;
        const { data: r, error: e } = await db.rpc('quest_start', { p_quest: q.id, p_begleiter: [] });
        if (e) { msg.textContent = e.message; return; } if (!r.ok) { msg.textContent = r.grund; return; }
        close(); launchQuest(r.view);
      })), msg);
      box.append(z);
    }
  }
  // Großer Ausbau in einem fremden Spielerort: mithelfen
  if (o.art !== 'sonder') { const sd = document.createElement('div'); sd.className = 'sied'; box.append(sd); db.rpc('siedlung_status', { p_ort: o.id }).then(({ data: s }) => { if (s?.projekt && !s.eigen && sd.isConnected) renderSiedlung(sd, o.id); }); }
  // Hier wohnen? (nur in Dörfern)
  const ein = document.createElement('div'); ein.className = 'ort-einzug'; box.append(ein);
  db.rpc('dorf_einzug_info').then(({ data: e }) => {
    if (!e || !ein.isConnected) return;
    if (!e.kann) { if (e.grund) ein.append(h3('Hier wohnen?'), p(e.grund, 'small muted')); return; }
    ein.append(h3('Hier wohnen?'));
    const folgen = [
      e.zurueck ? 'Du kehrst zurück: Dein altes Ansehen hier gilt wieder.' : 'Hier kennt dich noch kaum jemand – dein Ansehen beginnt bei null.',
      'Die sieben Tage bis zur Wahl beginnen von vorn. Gewählt wird jeden Montag um 18 Uhr.',
      e.spieler?.length ? `Hier wohnt schon ${liste(e.spieler)}. Ihr wärt Nachbarn – und Konkurrenten um das Amt des Dorfmeisters.` : '',
      e.jarl ? 'Du bist Dorfmeister in deinem Dorf. Wenn du gehst, legst du das Amt nieder.' : '',
      'Dein bisheriges Dorf lebt ohne dich weiter. Nach einem Umzug kannst du 14 Tage lang nicht erneut umziehen.'].filter(Boolean);
    ein.append(p(folgen.join(' '), 'small'));
    const msg = p('', 'small error');
    const zust = e.zustimmung || 'vorsteher', mei = esc(e.meister || 'der Dorfmeister');
    if (e.sperre_bis) { ein.append(p(`Du bist erst vor kurzem umgezogen. Wieder umziehen kannst du ab dem ${new Date(e.sperre_bis).toLocaleDateString('de-DE', { day: '2-digit', month: '2-digit' })} um ${clock(e.sperre_bis)} Uhr.`, 'small fh-warn')); return; }
    if (zust === 'noetig') ein.append(p(`Hier bestimmt Dorfmeister ${mei}, wer einziehen darf. Du kannst darum bitten.`, 'small muted'));
    if (zust === 'offen') { ein.append(p(`Deine Bitte liegt bei ${mei}. Sobald die Antwort da ist, bekommst du einen Hinweis.`, 'small')); return; }
    if (zust === 'abgelehnt') { ein.append(p(`${mei} möchte dich gerade nicht aufnehmen. In ein paar Tagen kannst du noch einmal fragen.`, 'small fh-warn')); return; }
    if (zust === 'angenommen') ein.append(p(`${mei} hat zugestimmt – du darfst einziehen.`, 'small ok'));
    const bitte = zust === 'noetig';
    ein.append(row(btn(bitte ? 'Um Einzug bitten' : `In ${e.name} einziehen`, !bitte, async () => {
      if (!bitte && !(await bestaetige({ titel: `Nach ${e.name} ziehen?`, text: folgen.join(' '), ja: 'Ja, hier wohne ich jetzt' }))) return;
      const { data: r, error: er } = await db.rpc('dorf_einziehen');
      if (er) { msg.textContent = er.message; return; }
      if (r?.wartet) { close(); toast(esc(r.text), 9000); return; }
      close(); toast(`<b>Willkommen in ${esc(r.dorf)}.</b> Ab heute ist das dein Zuhause.`, 6000); setTimeout(() => location.reload(), 1800);
    })), msg);
  });
  box.append(h3('Weiterreisen'));
  const wl = document.createElement('div'); wl.className = 'ort-weiter'; box.append(wl);
  reiseZiele(true).then((z) => {
    for (const ziel of (z?.ziele || []).filter((x) => !x.hier)) wl.append(btn(`${ziel.heim ? 'Heim nach ' : ''}${ziel.name} · ca. ${dauerText(ziel.minuten)}`, !!ziel.heim, () => { close(); reisen(ziel, z); }));
  });
  box.append(row(btn('Schließen', false, close)));
}
// Zusammenfassung nach einem Abenteuer
function showAbschluss({ abschluss: a, weg }) {
  if (!a) return;
  const { box, close } = amtOverlay(); box.classList.add('abschluss');
  const ert = (a.ertrag || []).filter(Boolean);
  const wege = (a.wege || []).slice().reverse();
  const wegTxt = !weg ? '' : weg.daheim ? (weg.minuten ? `Du machst dich auf den Heimweg. <b>Zurück im Dorf gegen ${clock(weg.ankunft)} Uhr</b> (ca. ${dauerText(weg.minuten)}). Bis dahin ist dein Platz im Dorf leer.` : 'Du bist wieder daheim.')
    : weg.minuten ? `Du ziehst weiter nach <b>${esc(weg.ziel_name)}</b> – Ankunft gegen ${clock(weg.ankunft)} Uhr (ca. ${dauerText(weg.minuten)}).` : `Du bleibst in <b>${esc(weg.ziel_name)}</b> und siehst dich um.`;
  box.innerHTML = `<span class="amt-label">Abenteuer abgeschlossen</span><h2>${esc(a.titel)}</h2>
    <p class="small muted">${[a.minuten >= 2 ? `${dauerText(a.minuten)} seit dem Aufbruch` : '', a.gelaufen >= 1 ? `${dauerText(a.gelaufen)} auf Wegen` : '', a.begleiter?.length ? `mit ${esc(liste(a.begleiter))}` : ''].filter(Boolean).join(' · ')}</p>
    ${wege.length ? `<h4>Deine Entscheidungen</h4><ol class="abs-wege">${wege.map((w) => `<li>${esc(w)}</li>`).join('')}</ol>` : ''}
    ${ert.length ? `<h4>Was es dir eingebracht hat</h4><ul class="abs-ertrag">${ert.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : '<p class="small muted">Diesmal bleibt dir vor allem die Erinnerung.</p>'}
    ${wegTxt ? `<p class="abs-weg">${wegTxt}</p>` : ''}`;
  box.append(row(btn('Weiter', true, () => { close(); if (weg && !weg.daheim && !weg.minuten) openOrt(); })));
  loadAmt(false);
}
// Das gemeinsame Werk: alle Dörfer bauen daran, auch wenn gerade niemand spielt
const WERK_ORT = { bruecke: 'fluss', rasthaus: 'wald', turm: 'wald', tisch: 'dorf', garten: 'dorf' };
async function showWerk() {
  const { data: w, error } = await db.rpc('werk_status'); if (error || !w) return toast(esc(error?.message || 'Gerade wird an nichts Gemeinsamem gebaut.'));
  document.querySelector('.werk-ov')?.remove(); const { ov, box, close } = amtOverlay(); ov.classList.add('werk-ov'); box.classList.add('ort-box'); const jz = scene?.echteZeit || scene?.mood?.season;
  box.append(werkBild(w.id, Number(w.anteil), ortBildCanvas(WERK_ORT[w.id] || 'wald', jz))); const k = document.createElement('div'), pz = Math.round(w.anteil * 100);
  k.innerHTML = `<span class="amt-label">Das gemeinsame Werk</span><h2>${esc(w.name)}</h2><p>${esc(w.text)}</p>${w.status === 'im_bau' ? `<div class="bar"><span style="width:${pz}%"></span></div><p class="small muted">${pz} % geschafft. Nachbarn bringen jeden Tag etwas. Es eilt nicht.</p>` : ''}`; box.append(k);
  if (w.status === 'im_bau') for (const t of w.teile || []) { const z = document.createElement('div'); z.className = 'sonder-row'; z.innerHTML = `<div><b>${esc(t.name)}</b> <span class="small">${t.ist} von ${t.soll}</span><br><span class="small muted">In deinem Lager: ${t.lager}</span></div>`;
    const m = Math.min(10, t.kann); if (t.ist >= t.soll) z.append(p('Reicht schon', 'small ok')); else if (m < 1) z.append(p(w.rest_heute < 1 ? 'Morgen wieder' : 'Zu knapp im Lager', 'small muted')); else z.append(btn(`${m} schicken`, true, async () => { const { data: d, error: e } = await db.rpc('werk_beitragen', { p_res: t.res, p_menge: m }); toast(esc(e ? e.message : d.text)); loadVillageState(); if (!e) { close(); showWerk(); } })); box.append(z); }
  const namen = (w.tafel || []).map((t) => `<span class="${t.spieler ? 'tafel-sp' : ''}">${esc(t.name)}${t.ich ? ' (du)' : ''}</span>`); if (namen.length) { const t = document.createElement('div'); t.className = 'werk-tafel'; t.innerHTML = `<b>Auf der Tafel</b><p>${namen.join(' · ')}</p>`; box.append(t); }
  for (const f of w.fertig || []) { const t = document.createElement('div'); t.className = 'fund'; t.innerHTML = `<h3>${esc(f.name)}</h3><p>${esc(f.ende)}</p>${f.namen?.length ? `<p class="small muted">Gebaut mit ${esc(liste(f.namen))}</p>` : ''}`; box.append(t); }
  box.append(row(btn('Schließen', false, close)));
}
const BRIEF_SAETZE = ['Ich habe oft an Euch gedacht.', 'Schreibt wieder, wenn Ihr mögt.', 'Hier ist immer ein Platz für Euch.'];
// Geschichten am Feuer: ein Kapitel am Tag, wer fehlt, hört später weiter
async function showFeuerabend() {
  const { data: f, error } = await db.rpc('feuer_hoeren'); if (error) return toast(esc(error.message)); if (!f?.ok) return toast(esc(f?.grund || 'Heute ist es still am Feuer.'));
  const { box, close } = amtOverlay(); box.classList.add('nachhall', 'am-feuer'); const bild = ortBildCanvas('feuer'); bild.classList.add('feuer-bild'); feuerFlackern(bild);
  const kopf = document.createElement('div'); kopf.className = 'freund-kopf'; kopf.append(portraitCanvas(planFromLook(f.look, f.name), 64)); const t = document.createElement('div'); t.innerHTML = `<span class="amt-label">${esc(f.name)} erzählt · ${f.kapitel}. Abend</span><h2>${esc(f.titel)}</h2>`; kopf.append(t);
  box.append(bild, kopf); if (f.vorher) box.append(p(esc(f.vorher), 'small muted')); const x = p(`„${esc(f.text)}“`, 'nh-text'); box.append(x, p(f.letzt ? 'Die ganze Geschichte steht in deinem Fundbuch.' : 'Morgen geht es weiter. Und wenn du erst später kommst, wartet die Geschichte.', 'small muted'));
  box.append(row(btn(f.letzt ? 'Danke für die Geschichte' : 'Bis morgen am Feuer', true, close)));
}
function feuerFlackern(cv) {
  const c = cv.getContext('2d'), grund = c.getImageData(0, 0, cv.width, cv.height), ruhig = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const zeichne = () => {
    c.putImageData(grund, 0, 0); const x = cv.width / 2, y = 90, g = c.createRadialGradient(x, y - 6, 3, x, y - 6, 74); g.addColorStop(0, `rgba(255,170,80,${0.34 + Math.random() * 0.08})`); g.addColorStop(1, 'rgba(255,170,80,0)'); c.fillStyle = g; c.fillRect(0, 0, cv.width, cv.height);
    c.fillStyle = '#4a3020'; c.fillRect(x - 9, y - 1, 18, 2); c.fillRect(x - 6, y - 3, 12, 2);
    for (let i = 0; i < 26; i++) { const h = 4 + Math.random() * 15, xx = x - 6 + Math.random() * 12; c.fillStyle = h > 14 ? '#ffe08a' : h > 8 ? '#f0a040' : '#c04a20'; c.fillRect(Math.round(xx), Math.round(y - 2 - h), 1, Math.round(h * 0.6)); }
    if (!ruhig && (cv.isConnected || !cv._an)) { cv._an = cv._an || cv.isConnected; setTimeout(zeichne, 120); }
  };
  zeichne();
}
// Freundschaft: ein eigener Augenblick, wenn man sich nahe genug ist
async function showFreund() {
  const { data: f, error } = await db.rpc('freund_moment'); if (error) return toast(esc(error.message)); if (!f?.ok) return;
  const { box, close } = amtOverlay(); box.classList.add('nachhall'); const kopf = document.createElement('div'); kopf.className = 'freund-kopf'; kopf.append(portraitCanvas(planFromLook(f.look, f.name), 72));
  const t = document.createElement('div'); t.innerHTML = `<span class="amt-label">${['', 'Ein Augenblick', 'Unter vier Augen', 'Ein Andenken'][f.stufe]}</span><h2>${esc(f.titel || f.name)}</h2>`; kopf.append(t); const text = p(esc(f.text), 'nh-text'), unten = document.createElement('div'); box.append(kopf, text, unten);
  const ende = () => { unten.innerHTML = ''; unten.append(row(btn(f.stufe === 2 ? 'Es bleibt unter uns' : f.stufe === 3 ? 'Gut aufheben' : 'Weitergehen', true, close))); };
  if (!f.optionen) return ende();
  unten.className = 'nh-antwort'; f.optionen.forEach((o, i) => unten.append(btn(o, false, async () => { const { data: d, error: e } = await db.rpc('freund_moment', { p_wahl: i + 1 }); if (e) return toast(esc(e.message)); if (d?.ok) text.textContent = d.text; unten.className = ''; ende(); })));
}
// Nachhall: ein Brief oder Besuch, ein bis drei Tage nach einer Geschichte. Bleibt danach im Tagebuch unter „Du“.
function showNachhall({ ziel, brief: b }) {
  const { box, close } = amtOverlay(); box.classList.add('nachhall', b.art === 'brief' ? 'als-brief' : 'als-besuch');
  box.innerHTML = `<span class="amt-label">${b.art === 'brief' ? 'Ein Brief' : 'Besuch'} · nach „${esc(b.titel)}“</span><h2>${esc(b.art === 'brief' ? `Von ${b.von}`.replace('Von dem ', 'Vom ') : b.von)}</h2><p class="nh-text">${esc(b.text)}</p><p class="small muted">Zum Nachlesen im Tagebuch unter „Du“.</p>`;
  if (b.antwort) { // zwei bis vier Tage später kommt noch ein Brief
    const a = document.createElement('div'); a.className = 'nh-antwort'; a.append(p('Ein Satz zurück?', 'small muted'));
    BRIEF_SAETZE.forEach((satz, i) => a.append(btn(`„${satz}“`, false, async () => { const { error } = await db.rpc('brief_antworten', { p_id: ziel, p_wahl: i + 1 }); if (error) return toast(esc(error.message)); a.innerHTML = ''; a.append(p('Die Taube ist unterwegs.', 'small')); })));
    box.append(a);
  }
  box.append(row(btn(b.art === 'brief' ? 'Zusammenfalten' : 'Danke, dass du es erzählst', true, close)));
  db.rpc('news_lesen', { p_keys: ['b:' + ziel] }).then(({ error }) => { if (error) console.warn('Nachhall:', error.message); else postZaehler(); });
}
// Beschäftigung (bis 15 Stunden) und Fertigkeiten
function fertigkeitenListe(f, segen = []) {
  const d = document.createElement('div'); d.className = 'fert-liste';
  const sg = {}; (segen || []).forEach((x) => (x.skills || []).forEach((k) => { if (!sg[k] || x.bis > sg[k]) sg[k] = x.bis; }));
  const bisTxt = (t) => new Date(t).toLocaleString('de-DE', { weekday: 'short', day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' }).replace(',', '');
  d.innerHTML = `<h4>Deine Fertigkeiten</h4><p class="small muted">Steigen beim Üben und vor allem in Quests, Gildenaufträgen und Schlachten. Ab „Anfänger“ +1 auf Proben, ab „Erfahren“ +2, ab „Meister“ +3. Waffenübung macht dich im Kampf stärker.</p>
    ${(segen || []).length ? `<div class="fert-segen"><b>Segen aktiv – doppelte Erfahrung</b>${segen.map((x) => `<div class="small"><span class="segen-x">×2</span> ${esc(x.titel)}: ${esc((x.skills || []).map(FERT_NAME).join(', '))} <span class="muted">bis ${esc(bisTxt(x.bis))} Uhr</span></div>`).join('')}<p class="small muted">Gilt für Quests, Gilde und Kämpfe, nicht fürs Üben.</p></div>` : ''}
    <ul>${FERT_IDS.map((id) => { const x = f[id] || { xp: 0, stufe: 0 }; const ST = [0, 40, 120, 260, 480, 800, 1400], prev = ST[x.stufe] || 0, nxt = ST[x.stufe + 1] || 1400; const t = x.stufe >= 6 ? 1 : (x.xp - prev) / (nxt - prev);
      return `<li${sg[id] ? ' class="hat-segen"' : ''}><span>${esc(FERT_NAME(id))}${sg[id] ? ` <span class="segen-x" title="Doppelte Erfahrung bis ${esc(bisTxt(sg[id]))} Uhr">×2</span>` : ''}</span><span class="fert-stufe">${esc(FERT_STUFE[x.stufe] || '')}</span><span class="fert-bar"><i style="width:${Math.round(Math.max(0, Math.min(1, t)) * 100)}%"></i></span></li>`; }).join('')}</ul>`;
  return d;
}
function showFeierabend(r) {
  if (!r) return;
  const { box, close } = amtOverlay(); box.classList.add('abschluss');
  box.innerHTML = `<span class="amt-label">${r.abbruch ? 'Früher aufgehört' : 'Feierabend'}</span><h2>${esc(r.name)}</h2>
    <p>${esc(dauerText(r.stunden * 60))} gearbeitet${r.mit ? ` – zusammen mit ${esc(r.mit)}` : ''}.</p>${r.ertrag ? `<p>${esc(r.ertrag)}</p>` : ''}
    ${r.beruf_x2 ? '<p class="small ok">Im eigenen Beruf: doppelte Erfahrung und Wirkung.</p>' : ''}<h4>Geübt</h4><ul class="abs-ertrag">${(r.fertigkeiten || []).map((f) => `<li>${esc(FERT_NAME(f.id))}: ${esc(FERT_STUFE[f.nachher] || '')}${f.nachher > f.vorher ? ' <b class="ok">– du bist besser geworden!</b>' : ''}</li>`).join('')}</ul>`;
  if (r.natur) { const n = document.createElement('div'); n.className = 'natur-fund'; n.append(naturBild(r.natur, 84)); const t = document.createElement('div'); t.innerHTML = `<span class="amt-label">${r.natur.neu ? 'Zum ersten Mal gesehen' : 'Wieder gesehen'}</span><b>${esc(r.natur.name)}</b><br><span class="small">${esc(r.natur.text)}</span>${r.natur.neu ? `<br><span class="small muted">Steht im Fundbuch (${r.natur.gesehen} von ${r.natur.gesamt}).</span>` : ''}`; n.append(t); box.append(n); }
  box.append(row(btn('Gut', true, close)));
  setBesch(null);
}
// Hinweis oben rechts, solange der Charakter beschäftigt ist
function setBesch(a) {
  if (!a) { hudWeg('besch-banner'); return; }
  const b = hudSlot('besch-banner');
  b.innerHTML = `<span class="ub-label">Beschäftigt</span><b>${esc(a.name)}</b><span class="small">Du ${esc(a.taetigkeit)} – bis gegen ${clock(a.bis)} Uhr.</span>`;
  b.append(btn('Ansehen', false, () => openMenu('training')));
  hudFertig(b, 'besch' + a.start, { label: 'Beschäftigt', titel: a.name, text: `bis gegen ${clock(a.bis)} Uhr`, auf: () => openMenu('training') });
}
async function beschCheck() {
  const { data, error } = await db.rpc('beschaeftigung_status'); if (error || !data) return;
  setBesch(data.aktiv);
  if (data.fertig) showFeierabend(data.fertig);
  return data;
}
function renderBeschaeftigung(wrap) {
  wrap.append(schild('Den Tag verbringen'));
  const box = document.createElement('div'); box.className = 'besch'; box.append(p('…', 'small muted')); wrap.append(box);
  db.rpc('beschaeftigung_status').then(({ data: b, error }) => {
    box.innerHTML = ''; if (error || !b) { box.append(p('Konnte nicht geladen werden.', 'error')); return; }
    if (b.fertig) showFeierabend(b.fertig);
    setBesch(b.aktiv);
    box.append(p('Keine Lust auf Geschichten? Dann pack im Dorf mit an oder übe etwas. Dein Charakter bleibt bis zu 15 Stunden dabei, ist so lange beschäftigt und im Dorf zu sehen. Du kannst jederzeit aufhören und bekommst Erfahrung und Ertrag für die Zeit bis dahin. Wer etwas oft tut, wird darin besser.', 'brett-hinweis small'));
    if (b.aktiv) {
      const z = zettel('besch-aktiv', -0.4), ab = new Date(b.aktiv.start).getTime(), bis = new Date(b.aktiv.bis).getTime();
      z.innerHTML = `<b>${esc(b.aktiv.name)}</b><p class="small">Du ${esc(b.aktiv.taetigkeit)} – bis gegen ${clock(b.aktiv.bis)} Uhr.</p><div class="besch-bar"><span></span></div><p class="small muted besch-rest"></p>`;
      const upd = () => {
        const bar = z.querySelector('.besch-bar span'); if (!bar || !bar.isConnected) return clearInterval(window.__beschTimer);
        bar.style.width = (Math.min(1, (Date.now() - ab) / (bis - ab)) * 100).toFixed(1) + '%';
        const ms = bis - Date.now(); z.querySelector('.besch-rest').textContent = ms > 0 ? `noch ${dauerText(ms / 60000)}` : 'Feierabend!';
        if (ms <= 0) { clearInterval(window.__beschTimer); beschCheck().then(() => { if (active === 'training' && !$('panel').hidden) renderPanel('training'); }); }
      };
      z.append(row(btn('Aufhören (anteilig)', false, async () => {
        const { data, error: e } = await db.rpc('beschaeftigung_abbrechen'); if (e) { toast(esc(e.message)); return; }
        if (data?.ergebnis) showFeierabend(data.ergebnis); setBesch(null); renderPanel('training');
      })));
      box.append(z); upd(); clearInterval(window.__beschTimer); window.__beschTimer = setInterval(upd, 15000);
    } else if (!b.frei) box.append(p('Gerade bist du nicht im Dorf. Beschäftigen kannst du dich, wenn du daheim bist.', 'muted small'));
    const g = document.createElement('div'); g.className = 'zettel-grid besch-grid'; box.append(g);
    b.arten.forEach((a, i) => {
      const z = zettel('besch-art', ROT[(i + 1) % ROT.length]);
      const ert = Object.entries(a.ertrag || {}).map(([k, v]) => k === 'bau' ? `${String(v).replace('.', ',')} Bauarbeit` : `${String(v).replace('.', ',')} ${RES_NAME[k] || k}`).join(' und ');
      z.innerHTML = `<b>${esc(a.name)}</b>${a.beruf_x2 ? ` <span class="segen-x" title="Dein Beruf (${esc(b.beruf || '')}): doppelte Erfahrung und doppelte Wirkung">×2 Beruf</span>` : ''}<p class="small">${esc(a.text)}</p>${ert ? `<p class="small besch-ertrag">Bringt dem Dorf etwa <b>${esc(ert)}</b> pro Stunde${a.bonus ? ` (inkl. +${a.bonus} % durch deine Übung)` : ''}.</p>` : ''}<p class="small muted">Übt: ${a.fert.map((f) => `${esc(FERT_NAME(f))} (${esc(FERT_STUFE[b.fertigkeiten[f]?.stufe || 0])})`).join(', ')}</p>`;
      if (!b.aktiv && b.frei) {
        const msg = p('', 'small error');
        z.append(row(btn('Loslegen', true, async () => {
          if (!imDorf()) return;
          const { error: e } = await db.rpc('beschaeftigung_start', { p_art: a.id });
          if (e) { msg.textContent = e.message; return; }
          toast(`<b>${esc(a.name)}</b> – höchstens bis ${clock(new Date(Date.now() + 15 * 3600e3).toISOString())} Uhr. Aufhören kannst du jederzeit.`); beschCheck(); renderPanel('training');
        })), msg);
      }
      if (uebenFokus === 'bau' && a.ertrag?.bau) { z.classList.add('besch-fokus'); setTimeout(() => z.scrollIntoView({ behavior: 'smooth', block: 'center' }), 120); }
      g.append(z);
    });
    if (uebenFokus === 'bau' && !b.aktiv && !b.arten.some((a) => a.ertrag?.bau)) toast('Gerade gibt es im Dorf keine Baustelle, auf der du mitarbeiten kannst.', 6000);
    if (uebenFokus === 'bau' && b.aktiv) toast(`Du bist gerade beschäftigt: <b>${esc(b.aktiv.name)}</b>. Hör auf, wenn du stattdessen auf der Baustelle mitarbeiten willst.`, 7000);
    uebenFokus = null;
    box.append(fertigkeitenListe(b.fertigkeiten || {}, b.segen));
  });
}
// Neue Geschichten, wenn nur noch wenige ungespielt sind (die KI schreibt nach festem Bauplan)
let nachschubLaeuft = false, nachschubVersucht = false;
function nachschub(n) {
  if (!n?.noetig || n.schreibt || nachschubLaeuft || nachschubVersucht) return;
  nachschubVersucht = true; nachschubLaeuft = true;
  db.functions.invoke('quest-weaver', { body: { nachschub: true } }).then(({ data, error }) => {
    nachschubLaeuft = false;
    if (error || !data?.ok) { console.warn('Nachschub:', error?.message || data?.grund); return; }
    toast(`<b>Eine neue Geschichte ist da:</b> „${esc(data.titel)}“. Du findest sie unter Quests bei den Geschichten.`, 9000);
    if (active === 'quests' && !$('panel').hidden) renderPanel('quests');
  });
}

// Ein Aushang wird im Hintergrund geschrieben (still, ohne Hinweis); danach das Brett neu zeichnen
let brettLaedt = false;
function brettNachladen() {
  if (brettLaedt) return; brettLaedt = true;
  db.functions.invoke('quest-weaver', { body: { nachschub: true } }).then(({ data, error }) => {
    brettLaedt = false;
    if (error || !data?.ok) console.warn('Brett:', error?.message || data?.grund);
    if (active === 'quests' && !$('panel').hidden) renderPanel('quests');
  });
}

/* ───────────── Schwarzes Brett: Hauptquest, Aushänge, Bitten, Aufträge ───────────── */
let amt = null, unterwegs = null;
function imDorf(p) {
  if (p?.fremd) return true;
  if (!unterwegs) return true;
  if (p && (unterwegs.begleiter || []).map(Number).includes(Number(p.id))) return true;
  const u = unterwegs;
  toast(u.zustand === 'ort' ? `<b>Du bist in ${esc(u.ort_name)}.</b> Daheim kannst du erst wieder etwas tun, wenn du zurückgereist bist.`
    : u.zustand === 'weg' ? `<b>Du bist auf dem Weg nach ${esc(u.nach_name)}</b> (Ankunft gegen ${clock(u.bis)} Uhr).`
    : u.zustand === 'gilde' ? `<b>Du bist mit der Gilde unterwegs</b> („${esc(u.titel)}“ in ${esc(u.ort_name)}). Daheim bist du gegen ${clock(u.ende)} Uhr.`
    : u.zustand === 'wahl' ? '<b>Dein Abenteuer ist vorbei.</b> Wähle erst deinen Weg: heimkehren, bleiben oder weiterziehen.'
    : `<b>Du bist unterwegs</b> („${esc(u.titel)}“). Im Dorf kannst du erst wieder etwas tun, wenn du zurück bist.`, 6000);
  return false;
}
// Unterwegs: dem Server einmal je Reise den echten Weg melden, damit man beim Umplanen genau von der jetzigen Stelle weitergeht
let wegKey = null, wegLauf = Promise.resolve(false);
function wegMelden() {
  const u = unterwegs; if (!u) return Promise.resolve(false);
  const k = JSON.stringify([u.zustand, u.von, u.nach, u.ab, u.bis, u.run, u.phase]); if (k === wegKey) return wegLauf;
  wegKey = k; wegLauf = reiseDaten(db, true).then((d) => streckeMelden(db, d)).catch((e) => { console.warn('Weg:', e); wegKey = null; return false; });
  return wegLauf;
}
const wegGemeldet = () => Promise.race([wegMelden(), new Promise((r) => setTimeout(r, 8000))]);
function setUnterwegs(neu) {
  unterwegs = neu || null;
  if (unterwegs) wegMelden();
  document.body.classList.toggle('unterwegs', !!unterwegs);
  scene?.setAway?.(!!unterwegs);
  if (!unterwegs) { hudWeg('unterwegs-banner'); return; }
  const b = hudSlot('unterwegs-banner');
  const u = unterwegs;
  if (u.zustand === 'weg') {
    b.innerHTML = `<span class="ub-label">Unterwegs</span><b>Nach ${esc(u.nach_name)}</b><span class="small">Ankunft gegen ${clock(u.bis)} Uhr · noch <span class="ub-rest"></span></span>`;
    const tick = () => { const el = b.querySelector('.ub-rest'); if (!el || !el.isConnected) return clearInterval(window.__ubTimer); const ms = new Date(u.bis) - Date.now(); if (ms <= 0) { clearInterval(window.__ubTimer); el.textContent = 'gleich da'; setTimeout(() => loadAmt(false), 1500); return; } el.textContent = dauerText(ms / 60000); };
    clearInterval(window.__ubTimer); tick(); window.__ubTimer = setInterval(tick, 20000);
    b.append(btn('Karte', false, () => openMenu('karte')));
  } else if (u.zustand === 'gilde') {
    // Gildenauftrag: Hinweg, am Ort, Heimweg – immer anklickbar wie eine Quest
    const was = u.phase === 'hin' ? `Auf dem Weg nach ${esc(u.ort_name)} – Ankunft gegen ${clock(u.bis)} Uhr` : u.phase === 'dort' ? `In ${esc(u.ort_name)} – Heimweg ab ${clock(u.bis)} Uhr, daheim gegen ${clock(u.ende)} Uhr` : `Auf dem Heimweg – daheim gegen ${clock(u.ende)} Uhr`;
    const kurz = u.phase === 'hin' ? `→ ${esc(u.ort_name)}` : u.phase === 'dort' ? `${esc(u.ort_name)} bis ${clock(u.ende)}` : `Heimweg bis ${clock(u.ende)}`;
    b.innerHTML = `<span class="ub-label ub-breit">Gildenauftrag</span><span class="ub-label ub-schmal">Gilde</span><b class="ub-breit">${esc(u.titel.replace(/^Gildenauftrag: /, ''))}</b><b class="ub-schmal">${kurz}</b><span class="small">${was}</span>`;
    const kb = btn('Karte', false, () => openMenu('karte')); kb.classList.add('ub-breit');
    b.append(kb, btn('Auftrag', true, () => openMenu('gilde')));
    clearTimeout(window.__ubGilde); const ms = new Date(u.bis) - Date.now(); if (ms > 0 && ms < 864e5) window.__ubGilde = setTimeout(() => loadAmt(false), ms + 4000);
  } else if (u.zustand === 'ort') {
    const k = (schlachtCache || []).find((x) => x.meine && x.status !== 'vorbei' && x.ort_name === u.ort_name);
    b.innerHTML = `<span class="ub-label">In der Fremde</span><b>${esc(u.ort_name)}</b><span class="small">${k ? `Du hilfst bei der Verteidigung gegen ${esc(k.a_name)}. Nach dem Kampf kannst du heimreisen.` : 'Dein Platz im Dorf ist leer, bis du zurückkehrst.'}</span>`;
    if (k) b.append(btn('Zum Kampf', false, () => showSchlacht(k.id)));
    b.append(btn('Ort ansehen', true, () => openOrt()));
  } else if (u.zustand === 'suche') {
    const wann = u.heimweg || u.gefunden ? `Daheim gegen ${clock(u.heim_an)} Uhr` : u.reist ? `Ankunft gegen ${clock(u.bis)} Uhr` : `Weiter gegen ${clock(u.bis)} Uhr`;
    b.innerHTML = `<span class="ub-label">Anwerbereise</span><b>${esc(u.titel)}</b><span class="small">${wann}</span>`;
    b.append(btn('Karte', false, () => openMenu('karte')), btn('Stand', true, () => { dorfReiter = 'bewohner'; openMenu('dorf'); }));
    clearTimeout(window.__ubSuche); const ms = new Date(u.bis) - Date.now(); if (ms > 0 && ms < 864e5) window.__ubSuche = setTimeout(() => loadAmt(false), ms + 4000);
  } else if (u.zustand === 'wahl') {
    b.innerHTML = `<span class="ub-label">Reise zu Ende</span><b>${esc(u.titel)}</b><span class="small">Wohin jetzt? Heim, bleiben oder weiterziehen.</span>`;
    b.append(btn('Weg wählen', true, () => resumeQuest(u.run)));
  } else {
    b.innerHTML = `<span class="ub-label">Unterwegs</span><b>${esc(u.titel)}</b><span class="small">Dein Platz im Dorf ist leer, bis du zurückkehrst.</span>`;
    b.append(btn(u.reist ? 'Zur Reise' : 'Weiterspielen', true, () => resumeQuest(u.run)));
  }
  hudFertig(b, 'ub' + u.zustand + (u.bis || u.titel || u.ort_name || ''), { label: b.querySelector('.ub-label')?.textContent || 'Unterwegs', titel: b.querySelector('b')?.textContent || '', auf: () => [...b.querySelectorAll('.px-btn')].pop()?.click() });
}
const imDorfFilter = (d) => {
  if (!d || !Array.isArray(d.residents)) return d;
  // Mitspieler, die gerade im Dorf sind, laufen als Figur mit herum
  const sp = (d.spieler || []).filter((x) => x.look).map((x, i) => ({ id: 900000 + i, uid: x.id, name: x.name, job: x.jobs?.[0] || x.beruf || 'Mitspieler', beruf: x.beruf || null, look: planFromLook(x.look, x.name), spieler: true, stimmung: 'freundlich',
    taetig: x.taetig || null, taetigkeit: x.taetigkeit || null,
    rolle: x.taetigkeit ? `${x.taetigkeit}${x.bis ? ' – bis gegen ' + clock(x.bis) + ' Uhr' : ''}` : (x.zuhause ? 'wohnt hier' : 'zu Besuch') }));
  return { ...d, residents: [...d.residents.filter((r) => !r.unterwegs), ...sp] };
};
const ART_NAME = { rechtsfall: 'Rechtsfall', krise: 'Krise', koenig: 'Brief des Königs', bittsteller: 'Bittsteller', handel: 'Handel', nachbarn: 'Nachbarn', dorfleben: 'Dorfleben', bau: 'Bauen & Schützen' };
async function loadAmt(showChange = true) {
  const { data, error } = await db.rpc('amt_status');
  if (error || !data?.ansehen) { if (error) console.warn('Amt:', error.message); return amt; }
  const before = amt;
  amt = data;
  setUnterwegs(data.unterwegs);
  if (data.nachrichten?.length) db.rpc('nachrichten_gesehen'); // stehen jetzt im Postfach (Weltgeschehen)
  pruefeHochzeit();
  if (showChange && before && data.ansehen.stufe > before.ansehen.stufe) toast(`<b>Im Dorf sagt man jetzt über dich:</b> „${esc(data.ansehen.wort)}“${data.ansehen.kandidat && !before.ansehen.kandidat ? '<br>Man nennt deinen Namen, wenn von der Versammlung die Rede ist.' : ''}`, 9000);
  return amt;
}
// Hochzeit: Band oben, Einladung vorher, Feier-Screen währenddessen
let hzAt = 0, hzStand = null;
async function pruefeHochzeit(sofort = false) {
  if (!sofort && Date.now() - hzAt < 120000) return; hzAt = Date.now();
  const { data: st, error } = await db.rpc('hochzeit_status');
  let band = $('hz-band');
  if (error || !st || typeof st !== 'object' || !st.a || (st.phase === 'vorbei' && !st.umzug)) { band?.remove(); hzStand = null; return; }
  hzStand = st; st.ich = village?.character_name || me?.name;
  if (!band) { band = document.createElement('button'); band.id = 'hz-band'; document.body.append(band); }
  band.className = 'hz-band ' + st.phase;
  const paar = `${esc(st.b.name)} &amp; ${esc(st.a.name)}`;
  band.innerHTML = st.umzug && st.phase !== 'bald' ? `<span class="hz-ring"></span> Ihr seid verheiratet! <b>Zu ${esc(st.umzug.partner)} ziehen?</b>`
    : st.phase === 'feier' ? `<span class="hz-ring"></span> Die Hochzeit von ${paar} läuft – <b>jetzt mitfeiern!</b>`
    : `<span class="hz-ring"></span> Hochzeit: ${paar} · ${new Date(st.am).toLocaleDateString('de-DE', { weekday: 'short' })} ${clock(st.am)} Uhr · ${esc(st.ort_name)}${st.zugesagt ? ' ✓' : ''}`;
  const deps = { rpc: (n, a) => db.rpc(n, a), toast, onChange: () => pruefeHochzeit(true), reload: () => location.reload(), restoreMood: () => scene?.restoreMood() };
  band.onclick = () => (hzStand.phase === 'bald' ? hochzeitEinladung(hzStand, deps) : hochzeitFeier(hzStand, deps));
  const key = 'hz-gesehen-' + st.id + '-' + st.phase;
  if (st.phase === 'feier' && !sessionStorage.getItem(key) && !document.querySelector('.hz-ov')) { sessionStorage.setItem(key, '1'); hochzeitFeier(st, deps); }
}
async function checkAmtPopups() {
  await loadAmt();
  const w = amt?.wahl;
  if (w && !w.gesehen && (w.status === 'gewaehlt' || w.status === 'verloren')) showWahl(w);
  else if (amt?.lagerfeuer?.neu && !unterwegs && !document.querySelector('.amt-overlay')) showLagerfeuer(amt.lagerfeuer);
}
function showLagerfeuer(lf) {
  const { box, close } = amtOverlay(); box.classList.add('lagerfeuer');
  const me = village?.character_name || 'du', r = lf.redner || { name: 'Jemand', beruf: '' };
  const grund = lf.krisen?.length ? `uns durch „${lf.krisen[0]}“ gebracht` : lf.taten?.length ? `„${lf.taten[0]}“ bestanden` : 'sich um jeden von uns gekümmert';
  const cv = document.createElement('canvas'); cv.width = 240; cv.height = 90; cv.className = 'lf-szene';
  box.append(cv);
  const h = document.createElement('div');
  h.innerHTML = `<span class="amt-label">Am Lagerfeuer</span><h2>„Wie wäre es mit ${esc(me)}?“</h2>`;
  box.append(h);
  const port = r.look ? portraitCanvas({ ...r.look, name: r.name, beruf: r.beruf }) : null; if (port) { port.className = 'lf-port'; box.append(port); }
  box.append(p(`Der Abend ist kalt, das Feuer knistert. ${r.name}${r.beruf ? ', ' + (r.beruf) : ''}, steht auf und räuspert sich: „Ich sag’s, wie es ist. ${me} hat ${grund}. Ich finde, ${me} wäre ein guter Anführer – jemand, der bei uns die wichtigen Entscheidungen trifft.“`, ''),
    p(`${lf.zweiter ? lf.zweiter + ' nickt sofort. ' : ''}${lf.volk?.ja ? 'Von den Bänken kommt zustimmendes Gemurmel.' : 'Ein paar Leute sehen sich unsicher an – aber niemand widerspricht.'} ${lf.vorsteher ? lf.vorsteher + ' schweigt und stochert im Feuer.' : ''}`, 'small'),
    p('Nimmst du an, kommt es zur Bürgerversammlung (Hauptquest, Kapitel 3). Lehnst du ab, bleibst du einer von allen – das Dorf wächst trotzdem weiter. Das Angebot steht.', 'small muted'));
  const msg = p('', 'small error');
  box.append(row(btn('Ich stelle mich zur Wahl', true, async () => { if (!imDorf()) return; const { data, error } = await db.rpc('amt_lagerfeuer', { p_ja: true }); if (error) { msg.textContent = error.message; return; } close(); toast(esc(data.text), 7000); await loadAmt(false); if (!$('panel').hidden && active === 'quests') renderPanel('quests'); }),
    btn('Noch nicht', false, async () => { await db.rpc('amt_lagerfeuer', { p_ja: false }); close(); await loadAmt(false); })), msg);
  // kleine Szene: Nacht, Feuer, Silhouetten
  const c = cv.getContext('2d'); let raf = 0; const t0 = performance.now();
  const draw = (t) => {
    if (!cv.isConnected) return cancelAnimationFrame(raf);
    const k = (t - t0) / 1000; const g = c.createLinearGradient(0, 0, 0, 90); g.addColorStop(0, '#0b1020'); g.addColorStop(1, '#1e2436'); c.fillStyle = g; c.fillRect(0, 0, 240, 90);
    for (let i = 0; i < 30; i++) { c.fillStyle = `rgba(255,255,230,${0.3 + 0.3 * Math.sin(k * 2 + i)})`; c.fillRect((i * 53) % 240, (i * 29) % 40, 1, 1); }
    c.fillStyle = '#141a14'; c.fillRect(0, 70, 240, 20);
    const fl = 0.7 + 0.3 * Math.sin(k * 9) * Math.sin(k * 5.3); const rg = c.createRadialGradient(120, 70, 2, 120, 70, 70); rg.addColorStop(0, `rgba(255,170,70,${0.45 * fl})`); rg.addColorStop(1, 'rgba(255,170,70,0)'); c.fillStyle = rg; c.fillRect(0, 0, 240, 90);
    for (let i = 0; i < 5; i++) { c.fillStyle = i % 2 ? '#ffb040' : '#e85a20'; const hh = 8 + 6 * Math.abs(Math.sin(k * 7 + i)); c.beginPath(); c.moveTo(114 + i * 3, 72); c.lineTo(116 + i * 3, 72 - hh); c.lineTo(118 + i * 3, 72); c.fill(); }
    c.fillStyle = '#4a3020'; c.fillRect(110, 72, 20, 3);
    const sil = [[60, 0], [82, 1], [158, 1], [180, 0], [140, 2]]; for (const [x, st] of sil) { const up = st === 2 ? 6 : 0; c.fillStyle = '#05070a'; c.fillRect(x - 4, 56 - up, 8, 16 + up); c.beginPath(); c.arc(x, 52 - up, 4, 0, 7); c.fill(); }
    raf = requestAnimationFrame(draw);
  };
  raf = requestAnimationFrame(draw);
}
function zettel(cls = '', rot = 0) { const z = document.createElement('div'); z.className = 'zettel ' + cls; z.style.setProperty('--rot', rot + 'deg'); return z; }
function schild(text) { const s = document.createElement('div'); s.className = 'brett-schild'; s.textContent = text; return s; }
const ROT = [-1.4, 0.9, -0.6, 1.3, -1.1, 0.5, 1.6, -0.8];
function ansehenBar(a, meister = false) {
  const d = document.createElement('div'); d.className = 'ans';
  const steps = ['Neu im Dorf', 'Man kennt dich', 'Man schätzt dich', 'Man hört auf dich', 'Man vertraut dir'];
  d.innerHTML = `<div class="ans-head"><span>Ansehen im Dorf</span><b>${esc(a.wort)}</b></div><div class="ans-bar">${steps.map((s, i) => `<span class="${i <= a.stufe ? 'on' : ''}${i === 3 ? ' wahl' : ''}" title="${esc(s)}"></span>`).join('')}</div>
    <div class="ans-legend small">${meister ? 'Hältst du dein Ansehen hoch, folgt dir das Dorf auch in schweren Zeiten.' : 'Ansehen öffnet dir die Türen im Dorfrat. Zur Wahl schlagen dich aber die Leute selbst vor – wenn du dir ihr Vertrauen verdient hast.'}</div>`;
  if (a.zuletzt?.length) { const z = document.createElement('div'); z.className = 'ans-last small'; z.innerHTML = a.zuletzt.slice(0, 3).map((x) => `<span>${x.delta > 0 ? '+' : '−'} ${esc(x.grund)}</span>`).join(''); d.append(z); }
  return d;
}
// Kalendertage in Berliner Zeit (nicht Stunden), damit heute 18 Uhr nicht „morgen“ heißt
const berlinTag = (d) => { const [y, m, t] = new Date(d).toLocaleDateString('en-CA', { timeZone: 'Europe/Berlin' }).split('-').map(Number); return Date.UTC(y, m - 1, t) / 86400000; };
const istWahltag = (t) => !!t && berlinTag(t) === berlinTag(Date.now());
function wahlHinweis(t, frei) {
  const tage = berlinTag(t) - berlinTag(Date.now()), uhr = new Date(t).toLocaleTimeString('de-DE', { timeZone: 'Europe/Berlin', hour: '2-digit', minute: '2-digit' });
  if (tage <= 0) return p(`Heute ist Wahl des Dorfmeisters – um ${uhr} Uhr wird abgestimmt.${frei ? ' Bis dahin kannst du zur Versammlung gehen und dich selbst zur Wahl stellen.' : ''}`, 'small wahl-hinweis heute');
  const wann = tage === 1 ? 'morgen' : `in ${tage} Tagen`;
  return p(`Die nächste Wahl des Dorfmeisters ist ${wann} (${new Date(t).toLocaleDateString('de-DE', { timeZone: 'Europe/Berlin', weekday: 'long', day: 'numeric', month: 'long' })}, ${uhr} Uhr).`, 'small wahl-hinweis');
}
function wegBox(w) {
  const d = document.createElement('div'); d.className = 'weg';
  const fz = w.fuersprecher.map((f) => `<span class="${f.ja ? 'ja' : ''}">${f.ja ? '✓ ' : ''}${esc(f.name)} <i>(${esc(f.wort)})</i></span>`);
  if (w.volk) fz.push(`<span class="${w.volk.ja ? 'ja' : ''}">${w.volk.ja ? '✓ ' : ''}die Leute im Dorf <i>(${esc(w.volk.wort)})</i></span>`);
  const wege = ['drei Fürsprecher und eine große Tat', 'zwei Fürsprecher und eine abgewendete Krise', 'fast alle mögen dich sehr'];
  d.innerHTML = `<b>Weg zur Versammlung</b>
    <div class="small"><u>Wer hinter dir steht:</u> ${fz.join(', ') || 'noch niemand'}</div>
    <div class="small"><u>Große Taten:</u> ${w.taten.length ? w.taten.map((t) => '✓ ' + esc(t)).join(', ') : 'noch keine <i>(eine schwere Reise oder eine große Geschichte bestehen)</i>'}</div>
    <div class="small"><u>Abgewendete Krisen:</u> ${w.krisen.length ? w.krisen.map((t) => '✓ ' + esc(t)).join(', ') : 'noch keine <i>(hilf, wenn am Brett „Hilfe gesucht“ hängt)</i>'}</div>
    ${w.zeit_ok === false ? `<div class="small weg-zeit">Du lebst noch nicht lange hier: Frühestens ab <b>${esc(new Date(w.ab).toLocaleDateString('de-DE', { weekday: 'long', day: 'numeric', month: 'long' }))}</b> kann man dich vorschlagen.</div>` : ''}
    <div class="small weg-wege">Einer dieser Wege genügt: ${wege.map((t, i) => `<span class="${w.wege[i] ? 'ja' : ''}">${w.wege[i] ? '✓ ' : ''}${t}</span>`).join(' · ')}</div>`;
  return d;
}
function renderHaupt(wrap, list) {
  const A = amt; if (!A) return;
  const z = zettel('haupt', -0.4);
  const c = A.chronik;
  const amtTxt = A.amt.ich ? `Du bist Dorfmeister von ${esc(village?.village_name || 'deinem Dorf')}.` : `${esc(A.amt.vorsteher || 'Der Vorsteher')} führt das Dorf als Vorsteher – mit halber Kraft.`;
  z.innerHTML = `<div class="haupt-kopf"><span class="haupt-label">Hauptquest · Chronik des Dorfes</span>${c ? `<h3 class="no-klapp">Kapitel ${c.kapitel}: ${esc(c.titel)}</h3>` : '<h3 class="no-klapp">Fortsetzung folgt</h3>'}</div>
    <p class="small">${c ? esc(c.kurz) : A.amt.ich ? 'Als Dorfmeister wartet bald der König auf dich. Die nächsten Kapitel der Chronik sind in Arbeit.' : 'Die Chronik geht bald weiter.'}</p>
    <p class="small haupt-amt">${amtTxt}</p>`;
  z.append(ansehenBar(A.ansehen, A.amt.ich));
  if (!A.amt.ich && A.naechste_wahl && !A.lagerfeuer) z.append(wahlHinweis(A.naechste_wahl, c?.kapitel === 3 && c.frei && !c.run));
  if (A.lagerfeuer && !A.amt.ich) z.append(row(btn('Zum Lagerfeuer', true, () => showLagerfeuer(A.lagerfeuer))));
  if (c) {
    if (c.run) z.append(row(btn('Weiterspielen', true, () => resumeQuest(c.run))));
    else if (c.frei) {
      const open = btn(c.kapitel === 3 && istWahltag(A.naechste_wahl) ? 'Zur Versammlung' : c.erledigt ? 'Erneut antreten' : 'Aufbrechen', true, () => {
        open.remove(); const pk = companionPicker(list.begleiter); const msg = p('', 'small error');
        z.append(pk.el, row(btn('Los geht’s', true, async () => {
          if (!(await aufbruchOk('chronik_' + c.kapitel, c.titel))) return;
          const { data: r, error: e } = await db.rpc('chronik_start', { p_begleiter: [...pk.chosen] });
          if (e) { msg.textContent = e.message; return; } if (!r.ok) { msg.textContent = r.grund; return; }
          launchQuest(r.view);
        })), msg);
      });
      z.append(row(open));
    } else if (c.kapitel !== 3) z.append(p(c.grund || '', 'small haupt-grund'));
  }
  wrap.append(z);
}
function renderAushaenge(wrap) {
  const A = amt; if (!A) return;
  const kr = A.krisen || [], tr = A.trauer || [];
  if (A.amt.ich && !A.offen.length && A.naechster) {
    wrap.append(schild('Dein Tisch als Dorfmeister'));
    const zz = zettel('aushang', -0.6); zz.innerHTML = `<span class="aus-art">Für heute erledigt</span><p class="small">Alles entschieden. Die nächste Sache liegt ${esc(whenText(A.naechster))} auf deinem Tisch – jeden Tag genau eine.</p>`; wrap.append(zz);
  }
  if (!A.offen.length && !A.aushaenge.length && !kr.length && !tr.length) return;
  wrap.append(schild(A.offen.length ? 'Aushänge · Entscheidung nötig' : kr.length ? 'Aushänge · Hilfe gesucht' : 'Aushänge'));
  const g = document.createElement('div'); g.className = 'zettel-grid'; wrap.append(g);
  kr.forEach((e, i) => {
    const z = zettel('aushang offen krise', ROT[(i + 1) % ROT.length]);
    z.innerHTML = `<span class="aus-art">Krise · Hilfe gesucht</span><b>${esc(e.titel)}</b><p class="small">${esc(e.text)}</p><p class="small muted">Wenn niemand hilft, entscheidet ${esc(A.amt.vorsteher || 'der Vorsteher')} ${esc(whenText(e.frist))} allein – mit allen Folgen.</p>`;
    if (e.geholfen) z.append(p('Du hast schon mit angepackt.', 'small'));
    else z.append(row(btn(e.hilfe.text, true, async () => {
      if (!imDorf()) return;
      const ok = await playMinigame(e.hilfe.spiel, { schwer: 2, titel: e.titel, text: e.hilfe.text });
      const { data: r, error: er } = await db.rpc('krise_helfen', { p_ereignis: e.id, p_erfolg: ok });
      if (er || !r?.ok) { toast(esc(er?.message || r?.grund || 'Das hat nicht geklappt.')); return; }
      const { box, close } = amtOverlay(); box.classList.add('aushang-rolle');
      box.innerHTML = `<span class="amt-label">${r.erfolg ? 'Krise abgewendet' : 'Krise'}</span><h2>${esc(e.titel)}</h2>`;
      box.append(p(r.text, 'ent-ergebnis'), p(r.erfolg ? 'Das wird man dir im Dorf nicht vergessen.' : 'Trotzdem: Man hat gesehen, dass du da warst.', 'small muted'), row(btn('Schließen', true, async () => { close(); await loadAmt(); loadVillageState(); if (!$('panel').hidden && active === 'quests') renderPanel('quests'); })));
    })));
    g.append(z);
  });
  tr.forEach((e, i) => { const z = zettel('aushang trauer', ROT[(i + 4) % ROT.length]); z.innerHTML = `<span class="aus-art">In Erinnerung</span><p class="small">${esc(e.text)}</p>`; g.append(z); });
  A.offen.forEach((e, i) => {
    const z = zettel('aushang offen', ROT[i % ROT.length]);
    z.innerHTML = `<span class="aus-art">${esc(ART_NAME[e.art] || 'Aushang')} · Heute auf deinem Tisch</span><b>${esc(e.titel)}</b><p class="small">${esc(e.text)}</p><p class="small muted">${e.frist ? `Entscheide bis ${esc(whenText(e.frist))}, sonst entscheidet ${esc(A.amt.vorsteher || 'der Vorsteher')}.` : 'Niemand entscheidet für dich – die Sache bleibt liegen, bis du dich festlegst. Erst danach kommt die nächste.'}</p>`;
    z.append(row(btn('Entscheiden', true, () => showEntscheidung(e))));
    g.append(z);
  });
  if (!A.offen.length) A.aushaenge.slice(0, 3).forEach((e, i) => {
    const z = zettel('aushang', ROT[(i + 3) % ROT.length]);
    z.innerHTML = `<span class="aus-art">${esc(ART_NAME[e.art] || 'Bekanntmachung')}</span><b>${esc(e.titel)}</b><p class="small">${esc(e.ergebnis || '')}</p><p class="small muted">${e.von === 'spieler' ? 'Deine Entscheidung' : 'Entschieden von ' + esc(A.amt.vorsteher || 'dem Vorsteher')}: „${esc(e.wahl || '')}“</p>`;
    g.append(z);
  });
}
function renderHeute(wrap, h) {
  wrap.append(schild('Heute im Dorf'));
  const g = document.createElement('div'); g.className = 'zettel-grid'; wrap.append(g);
  const tw = h.tagwerk || [];
  if (!tw.length) { const z = zettel('klein', 0.7); z.append(p('Heute bittet dich niemand um etwas. Genieß den Tag.', 'small')); g.append(z); }
  tw.forEach((t, i) => {
    const z = zettel('klein' + (t.status !== 'offen' ? ' erledigt' : ''), ROT[i % ROT.length]);
    z.innerHTML = `<b>${esc(t.titel)}</b><span class="small muted"> · ${esc(t.npc)}${t.namenlos ? '' : ` (${esc(t.beruf)})`}</span><p class="small">„${esc(t.bitte)}“</p>`;
    if (t.status === 'offen') {
      z.append(row(btn('Helfen', true, async () => {
        if (!imDorf()) return;
        const ok = await playMinigame(t.art, { schwer: t.schwer, titel: t.titel, text: t.npc + ': „' + t.bitte + '“' });
        const { data: r, error: e } = await db.rpc('tagwerk_fertig', { p_id: t.id, p_erfolg: ok });
        if (e) { toast('Das hat nicht geklappt: ' + esc(e.message)); return; }
        if (r.ok) toast(`<b>${esc(t.npc)}:</b> „${esc(r.text)}“${r.extra ? '<br>' + esc(r.extra) : ''}`, 9000);
        await loadAmt();
        if (!$('panel').hidden && active === 'quests') renderPanel('quests');
      })));
    } else z.append(p((t.status === 'erledigt' ? '✓ ' : '✗ ') + (t.ergebnis || ''), 'muted small'));
    g.append(z);
  });
}
function renderUnterwegs(wrap, h, imBrett = false) {
  let g = wrap;
  if (!imBrett) { wrap.append(schild('Hinaus vor das Dorf')); g = document.createElement('div'); g.className = 'zettel-grid'; wrap.append(g); }
  const e = h.erkunden || {};
  const ec = zettel('erkunden', -0.9);
  ec.innerHTML = `<div class="auf-kopf"><span class="q-slot">Streifzug</span><span class="auf-zeit">⏳ ca. 10–20 Min.</span></div><b class="auf-titel">Umgebung erkunden</b><p class="small auf-kurz">Kurze Streifzüge rund ums Dorf: Bachläufe, Ruinen, Fremde am Weg. Du bist gleich wieder zurück.</p>`;
  if (e.lauf) ec.append(row(btn('Weiter erkunden', true, () => resumeQuest(e.lauf))));
  else if (e.rest > 0) {
    const msg = p('', 'small error');
    ec.append(row(btn(`Losziehen (heute noch ${e.rest}×)`, true, async () => {
      if (!imDorf()) return;
      const { data: r, error: er } = await db.rpc('erkunden_start');
      if (er) { msg.textContent = er.message; return; }
      if (!r.ok) { msg.textContent = r.grund === 'muede' ? 'Für heute bist du genug herumgestreift.' : 'Gerade gibt es nichts zu entdecken.'; return; }
      resumeQuest(r.run);
    })), msg);
  } else ec.append(p('Für heute bist du genug herumgestreift. Morgen gibt es Neues.', 'muted small'));
  g.append(ec);
}
const SLOT = { einfach: ['Leicht', 'q-leicht'], einfach2: ['Leicht', 'q-leicht'], mittel: ['Mittel', 'q-mittel'], mittel2: ['Mittel', 'q-mittel'], schwer: ['Schwer', 'q-schwer'], individuell: ['Individuell', 'q-indiv'], folge: ['Folgeauftrag', 'q-folge'] };
const slotInfo = (s) => SLOT[s] || (String(s).startsWith('folge') ? SLOT.folge : SLOT[String(s).split('_')[0]] || ['Auftrag', '']);
// Gesamtdauer eines Auftrags grob schätzen: Wege (Mitte zwischen kürzestem und längstem), Heimweg und Lesen
function auftragDauer(o) {
  const d = o.dauer || {}, weg = ((d.min || 0) + (d.max || 0)) / 2 + (d.heimweg || 0), lesen = Math.min(45, Math.max(6, (o.szenen || 8) * 0.7));
  const m = weg + lesen;
  if (m < 55) return `ca. ${Math.max(10, Math.round(m / 5) * 5)} Min.`;
  if (m < 36 * 60) { const h = Math.round(m / 30) / 2; return `ca. ${String(h).replace('.', ',')} Std.`; }
  return `ca. ${Math.round(m / 1440)} Tage`;
}
const ANZEIGE = { Kampf: 'Kampf', Schlacht: 'Schlacht', Belagerung: 'Belagerung' };
function auftragZettel(o, i, list) {
  const [lab, cls] = slotInfo(o.slot);
  const z = zettel('auftrag ' + cls + (o.folge ? ' q-folge' : '') + (o.status === 'erledigt' ? ' erledigt' : ''), ROT[(i + 2) % ROT.length]);
  const bleibt = o.bis && o.status === 'offen' ? Math.round((new Date(o.bis + 'T23:59:59') - Date.now()) / 86400000) : null;
  z.innerHTML = `<div class="auf-kopf"><span class="q-slot">${lab}</span><span class="auf-zeit" title="Geschätzte Gesamtdauer mit Wegen">⏳ ${esc(auftragDauer(o))}</span>${o.anzeige ? `<span class="q-kampfbadge">${KAMPF()}${esc(ANZEIGE[o.anzeige] || o.anzeige)}</span>` : ''}</div>
    <b class="auf-titel">${esc(o.titel)}</b>${o.status === 'angenommen' ? ' <span class="muted small">· läuft</span>' : ''}
    <p class="small auf-kurz">${esc(o.kurz)}</p>
    <p class="muted small auf-fuss">${o.rollen.length ? 'Mit ' + o.rollen.map((r) => `${esc(r.name)} <i>(${esc(r.beruf)})</i>`).join(', ') : ''}${bleibt != null ? ` · ${bleibt <= 0 ? 'nur noch heute am Brett' : `hängt noch ${bleibt + 1} Tage`}` : o.folge ? ' · wartet auf dich' : ''}</p>`;
  if (o.status === 'offen' && list.laufend) z.append(p('Erst die laufende Reise beenden.', 'muted small'));
  if (o.status === 'offen' && !list.laufend) {
    const open = btn('Ansehen', false, () => {
      open.remove();
      const pk = companionPicker(list.begleiter, new Set(o.rollen.map((r) => r.id))); const msg = p('', 'small error');
      z.classList.add('aufgeklappt'); z.append(pk.el, row(btn('Aufbrechen', true, async () => {
        if (o.template && !(await aufbruchOk(o.template, o.titel))) return;
        const { data: r, error: e } = await db.rpc('quest_take', { p_angebot: o.id, p_begleiter: [...pk.chosen] });
        if (e) { msg.textContent = e.message; return; } if (!r.ok) { msg.textContent = r.grund; return; }
        launchQuest(r.view);
      })), msg);
    });
    z.append(row(open));
  }
  return z;
}
function taubeZettel(sc, i) {
  const z = zettel('taube', ROT[(i + 4) % ROT.length]);
  z.innerHTML = `<div class="auf-kopf"><span class="q-slot">Brieftaube</span><span class="q-kampfbadge">${KAMPF()}${esc(schArt(sc))}</span></div>
    <b class="auf-titel">${esc(schGegen(sc))}</b><p class="small auf-kurz">${esc(sc.grund || '')}</p>
    <p class="muted small auf-fuss">bei ${esc(sc.ort_name || '')}${sc.meine ? ' · du bist dabei' : sc.betroffen ? ' · es geht um dein Dorf' : ' · jeder kann sich anschließen'}</p>`;
  z.append(row(btn(sc.meine ? 'Zur Schlacht' : 'Ansehen', !!sc.betroffen, () => showSchlacht(sc.id))));
  return z;
}
function renderQuests(body) {
  const wrap = document.createElement('div'); wrap.className = 'brett brett-gross'; wrap.append(p('…', 'small')); body.append(wrap);
  Promise.all([db.rpc('quest_board'), db.rpc('quest_list'), db.rpc('heute'), loadAmt(false), schlachtLaden()]).then(([b, l, hh, , sch]) => {
    wrap.innerHTML = '';
    if (b.error || l.error) { wrap.append(p('Konnte die Quests nicht laden.', 'error')); return; }
    const board = b.data, list = l.data;
    // Links: das Dorf (Hauptquest, laufend, Aushänge, Bitten). Rechts: das große Brett mit allen Aufträgen.
    const links = document.createElement('div'); links.className = 'brett-links';
    const rechts = document.createElement('div'); rechts.className = 'brett-rechts';
    // (beide Spalten werden erst gefüllt und am Ende auf ein Brett sortiert: Hauptquest in der Mitte, darunter höchstens 4 Zettel)
    renderHaupt(links, list);
    if (list.laufend) {
      const run = (board.angebote || []).find((o) => o.run === list.laufend.run);
      const q = list.quests.find((x) => x.id === list.laufend.quest);
      const z = zettel('laufend', 0.6);
      z.innerHTML = `<b>Unterwegs: ${esc(list.laufend.titel || run?.titel || q?.titel || 'ein Abenteuer')}</b>`;
      z.append(row(btn('Weiterspielen', true, () => resumeQuest(list.laufend.run)), btn('Abbrechen', false, async () => { const { data } = await db.rpc('quest_abort', { p_run: list.laufend.run }); abbruchFolge(data); renderPanel('quests'); })));
      links.append(z);
    }
    if (list.welt?.length) renderWelt(links, list);
    renderAushaenge(links);
    if (hh.data) renderHeute(links, hh.data); else if (hh.error) console.warn('Heute:', hh.error.message);
    // Das große Brett
    rechts.append(schild('Aufträge am Brett'));
    rechts.append(p(`Am Brett hängen höchstens ${board.max || 5} Aufträge, bunt gemischt. Ist ein Platz frei, kommt alle drei bis fünf Stunden ein neuer dazu${board.neu_ab ? ` (der nächste gegen ${clock(board.neu_ab)} Uhr)` : ''}. Was eine Woche niemand nimmt, wird abgenommen.`, 'brett-hinweis small'));
    if (board.nachladen) brettNachladen();
    // Das Brett aus dunklem Holz, die Zettel daran angenagelt; Erledigtes wird abgenommen
    const holz = document.createElement('div'); holz.className = 'brett-holz';
    const g = document.createElement('div'); g.className = 'zettel-grid brett-grid'; holz.append(g); rechts.append(holz);
    let i = 0;
    for (const sc of (sch || []).filter((x) => x.status !== 'vorbei' && x.art !== 'zweikampf')) g.append(taubeZettel(sc, i++));
    for (const o of board.angebote.filter((x) => x.slot !== 'individuell' && x.status !== 'erledigt')) g.append(auftragZettel(o, i++, list));
    // Eigenes Abenteuer (KI) als Zettel im selben Brett
    const ind = board.angebote.find((x) => x.slot === 'individuell');
    const ic = zettel('indiv', ROT[(i++ + 3) % ROT.length]);
    if (ind?.status === 'erledigt') ic.hidden = true;
    else if (ind && ind.status !== 'fehlgeschlagen') {
      ic.innerHTML = `<div class="auf-kopf"><span class="q-slot">Eigenes Abenteuer</span></div><b class="auf-titel">${esc(ind.titel)}</b><p class="small">Ziel: ${esc(ind.ziel || '')}</p><p class="muted small">${ind.status === 'erledigt' ? 'Heute schon erlebt. Morgen kannst du ein neues Ziel setzen.' : ind.status === 'wird_geschrieben' ? 'Die Geschichte wird gerade geschrieben …' : 'Läuft.'}</p>`;
    } else {
      ic.innerHTML = `<div class="auf-kopf"><span class="q-slot">Eigenes Abenteuer</span></div><b class="auf-titel">Ein Ziel, eine Geschichte</b><p class="small auf-kurz">Setz dir ein Ziel – daraus wird eine Geschichte mit Wendungen und Folgen. Einmal am Tag.</p>`;
      if (list.laufend) ic.append(p('Erst das laufende Abenteuer beenden.', 'muted small'));
      else {
        const open = btn('Ziel setzen', false, () => {
          open.remove(); ic.classList.add('aufgeklappt');
          const ta = document.createElement('textarea'); ta.className = 'q-goal'; ta.maxLength = 200; ta.rows = 2; ta.placeholder = 'z. B. „Ein Bündnis mit dem Dorf am Fluss schließen“';
          const pk = companionPicker(list.begleiter); const msg = p('', 'small error');
          ic.append(ta, pk.el, row(btn('Abenteuer erschaffen', true, async () => {
            const ziel = ta.value.trim(); if (ziel.length < 8) { msg.textContent = 'Beschreib dein Ziel in ein paar Worten.'; return; }
            msg.textContent = '';
            const { data: r, error: e } = await db.rpc('quest_custom_start', { p_ziel: ziel, p_begleiter: [...pk.chosen] });
            if (e) { msg.textContent = e.message; return; } if (!r.ok) { msg.textContent = r.grund; return; }
            launchQuest(r.view);
            db.functions.invoke('quest-weaver', { body: { run: r.view.run } }).then(({ data: w, error: we }) => { if (we || !w?.ok) console.warn('Quest-Weber:', we?.message || w?.grund); });
          })), msg);
          ta.focus();
        });
        ic.append(row(open));
      }
    }
    g.append(ic);
    // Umgebung erkunden – ebenfalls ein Zettel am Brett
    if (hh.data) renderUnterwegs(g, hh.data, true);
    // Größere Geschichten
    if (list.nachschub) nachschub(list.nachschub);
    if (list.quests.length) {
      rechts.append(schild('Geschichten'));
      if (list.nachschub?.schreibt || nachschubLaeuft) rechts.append(p('Eine neue Geschichte wird gerade für dich geschrieben … sie erscheint hier in ein paar Minuten.', 'brett-hinweis small'));
      const g2 = document.createElement('div'); g2.className = 'zettel-grid brett-grid'; rechts.append(g2);
      list.quests.forEach((q, k) => {
        const z = zettel('geschichte' + (q.offen ? '' : ' gesperrt'), ROT[(k + 5) % ROT.length]);
        z.innerHTML = `<div class="auf-kopf"><span class="q-slot">Geschichte</span></div><b class="auf-titel">${esc(q.titel)}</b><p class="small auf-kurz">${esc(q.beschreibung)}</p>`;
        if (!q.offen) { z.append(p(q.hinweis ? `Du weißt noch zu wenig darüber. Vielleicht erzählen dir ${q.hinweis} mehr.` : 'Du weißt noch zu wenig darüber.', 'muted small')); g2.append(z); return; }
        if (q.erledigt) { z.append(p('Diese Geschichte hast du schon erlebt.', 'muted small')); g2.append(z); return; }
        if (list.laufend) z.append(p('Erst die laufende Reise beenden.', 'muted small'));
        if (!list.laufend) {
          const open = btn('Ansehen', false, () => {
            open.remove(); z.classList.add('aufgeklappt'); const pk = companionPicker(list.begleiter); const msg = p('', 'small error');
            z.append(pk.el, row(btn('Aufbrechen', true, async () => {
              if (!(await aufbruchOk(q.id, q.titel))) return;
              const { data: r, error: e } = await db.rpc('quest_start', { p_quest: q.id, p_begleiter: [...pk.chosen] });
              if (e) { msg.textContent = e.message; return; } if (!r.ok) { msg.textContent = r.grund; return; }
              launchQuest(r.view);
            })), msg);
          });
          z.append(row(open));
        }
        g2.append(z);
      });
    }
    brettOrdnen(wrap, links, rechts, board);
  });
}
// Ein aufgeräumtes Brett: Hauptquest mittig oben, darunter links und rechts die (höchstens) 4 wichtigsten Zettel, der Rest eingeklappt
function brettWert(z) {
  const c = z.classList;
  if (c.contains('laufend')) return 100;
  if (c.contains('aushang') && c.contains('offen')) return c.contains('krise') ? 92 : 90;
  if (c.contains('taube')) return 85;
  if (c.contains('auftrag')) return c.contains('q-folge') ? 75 : 60;
  if (c.contains('weltquest')) return 70;
  if (c.contains('geschichte')) return c.contains('gesperrt') ? 5 : 55;
  if (c.contains('klein')) return 45;
  if (c.contains('indiv')) return 40;
  if (c.contains('erkunden')) return 35;
  return 10;
}
function brettOrdnen(wrap, links, rechts, board) {
  const alle = [...links.querySelectorAll('.zettel'), ...rechts.querySelectorAll('.zettel')]
    .filter((z) => !z.hidden && !z.classList.contains('erledigt') && !z.parentElement.closest('.zettel'));
  const haupt = alle.find((z) => z.classList.contains('haupt'));
  const rest = alle.filter((z) => z !== haupt).map((z, k) => ({ z, w: brettWert(z), k })).sort((a, b) => b.w - a.w || a.k - b.k).map((x) => x.z);
  wrap.innerHTML = ''; wrap.className = 'brett brett-ordnung';
  const holz = document.createElement('div'); holz.className = 'brett-holz brett-voll';
  if (haupt) { const m = document.createElement('div'); m.className = 'brett-mitte'; haupt.style.setProperty('--rot', '-0.4deg'); m.append(haupt); holz.append(m); }
  const vier = document.createElement('div'); vier.className = 'brett-vier';
  rest.slice(0, 4).forEach((z, k) => { z.style.setProperty('--rot', ROT[(k + 1) % ROT.length] + 'deg'); vier.append(z); });
  if (!rest.length) { const z = zettel('klein', 0.8); z.append(p('Gerade hängt nichts weiter am Brett. Schau später wieder vorbei.', 'small')); vier.append(z); }
  holz.append(vier);
  wrap.append(holz);
  const mehr = rest.slice(4);
  if (mehr.length) {
    const box = document.createElement('div'); box.className = 'brett-vier brett-mehr'; box.hidden = true;
    mehr.forEach((z, k) => { z.style.setProperty('--rot', ROT[(k + 3) % ROT.length] + 'deg'); box.append(z); });
    const b = btn(`Weitere Zettel ansehen (${mehr.length})`, false, () => { box.hidden = !box.hidden; b.textContent = box.hidden ? `Weitere Zettel ansehen (${mehr.length})` : 'Weitere Zettel wieder einklappen'; });
    b.classList.add('brett-mehr-knopf');
    holz.append(row(b), box);
  }
  wrap.append(p(`Neue Aufträge kommen alle drei bis fünf Stunden, solange Platz ist${board.neu_ab ? ` – der nächste gegen ${clock(board.neu_ab)} Uhr` : ''}. Was eine Woche niemand nimmt, wird abgenommen.`, 'brett-hinweis small'));
}
/* ───────────── Einführung: Spielteile erklären und abhaken ───────────── */
let einf = { gelernt: [], gefragt: true };
async function einfuehrungLaden() { const { data } = await db.rpc('einfuehrung_status'); if (data) einf = { gelernt: data.gelernt || [], gefragt: !!data.gefragt }; return einf; }
let einfGefragtLokal = false; try { einfGefragtLokal = localStorage.getItem('mh_einf_gefragt') === '1'; } catch { /* */ }
async function einfuehrungAnbieten() {
  if (einfGefragtLokal || !wwAus()) return; // der Wegweiser führt sanfter; die Einführung bleibt im ⚙-Menü
  await einfuehrungLaden(); if (einf.gefragt) { try { localStorage.setItem('mh_einf_gefragt', '1'); } catch { /* */ } return; }
  // nicht über andere Fenster legen: warten, bis alles zu ist
  if (document.querySelector('.amt-overlay') || questWin || !$('panel').hidden) { setTimeout(einfuehrungAnbieten, 8000); return; }
  einfGefragtLokal = true; try { localStorage.setItem('mh_einf_gefragt', '1'); } catch { /* */ } db.rpc('einfuehrung_gefragt');
  const { box, close } = amtOverlay(); box.classList.add('frage', 'einf-box');
  box.innerHTML = '<span class="amt-label">Einführung</span><h2>Soll ich dir etwas zeigen?</h2><p>Mossheart hat viele Teile: Dorf, Bauen, Bewohner, Quests, Kämpfe, Gilde, Weltkarte und mehr. Such dir aus, was du lernen möchtest. Ich erkläre es dir kurz, und du hakst es danach ab.</p><p class="small muted">Du findest die Einführung jederzeit im ⚙-Menü.</p>';
  box.append(row(btn('Ja, zeig mir die Übersicht', true, () => { close(); db.rpc('einfuehrung_gefragt'); einf.gefragt = true; showEinfuehrung(); }), btn('Später', false, () => { close(); db.rpc('einfuehrung_gefragt'); einf.gefragt = true; toast('Die Einführung findest du jederzeit im ⚙-Menü.'); })));
}
async function showEinfuehrung(startId) {
  await einfuehrungLaden();
  const { box, close } = amtOverlay(); box.classList.add('einf-box');
  const liste = () => {
    const n = TEILE.filter((t) => einf.gelernt.includes(t.id)).length;
    box.innerHTML = `<span class="amt-label">Einführung</span><h2>Was möchtest du lernen?</h2><p class="small">Wähle einen Teil des Spiels. Gelerntes wird abgehakt. Du kannst es trotzdem jederzeit wieder ansehen.</p>
      <div class="einf-fortschritt"><i style="width:${Math.round((n / TEILE.length) * 100)}%"></i><span>${n} von ${TEILE.length} gelernt</span></div>`;
    const grid = document.createElement('div'); grid.className = 'einf-grid';
    for (const t of TEILE) {
      const k = document.createElement('button'); k.type = 'button'; k.className = 'einf-kachel' + (einf.gelernt.includes(t.id) ? ' gelernt' : '');
      const cv = document.createElement('canvas'); drawIcon(cv, t.icon, false, 2);
      const tx = document.createElement('span'); tx.innerHTML = `<b>${esc(t.titel)}</b><br><span class="small">${esc(t.kurz)}</span>`;
      k.append(cv, tx); if (einf.gelernt.includes(t.id)) k.append(Object.assign(document.createElement('span'), { className: 'einf-haken', textContent: '✓' }));
      k.onclick = () => teil(t); grid.append(k);
    }
    box.append(grid, row(btn('Schließen', false, close)));
  };
  const teil = (t) => {
    const ok = einf.gelernt.includes(t.id);
    box.innerHTML = `<span class="amt-label">Einführung${ok ? ' · gelernt ✓' : ''}</span><h2>${esc(t.titel)}</h2><ol class="einf-schritte">${t.schritte.map((x) => `<li>${esc(x)}</li>`).join('')}</ol>`;
    const knoepfe = [btn(ok ? 'Zurück zur Übersicht' : 'Verstanden ✓', true, async () => { if (!ok) { const { data } = await db.rpc('einfuehrung_gelernt', { p_id: t.id }); if (data) einf.gelernt = data.gelernt || []; toast(`„${t.titel}“ abgehakt.`); } liste(); })];
    if (t.ziel) knoepfe.push(btn('Zeig es mir', false, () => { close(); openMenu(t.ziel); }));
    if (!ok) knoepfe.push(btn('Zurück', false, liste));
    box.append(row(...knoepfe));
  };
  const st = startId && TEILE.find((t) => t.id === startId); if (st) teil(st); else liste();
}

/* ───────────── Pop-ups: Bürgerversammlung, Entscheidungen ───────────── */
function amtOverlay() { const ov = document.createElement('div'); ov.className = 'amt-overlay ui'; const box = document.createElement('div'); box.className = 'amt-rolle'; ov.append(box); document.body.append(ov); requestAnimationFrame(() => ov.classList.add('auf')); return { ov, box, close: () => { ov.classList.remove('auf'); setTimeout(() => ov.remove(), 250); } }; }
function bohnen(ja, nein) {
  const d = document.createElement('div'); d.className = 'bohnen';
  const krug = (n, cls, label) => `<div class="krug"><div class="krug-bohnen">${Array.from({ length: n }, (_, i) => `<i class="bohne ${cls}" style="--d:${(i * 0.09).toFixed(2)}s"></i>`).join('')}</div><span class="small">${label}: <b>${n}</b></span></div>`;
  d.innerHTML = krug(ja, 'weiss', 'Für dich') + krug(nein, 'schwarz', 'Dagegen');
  return d;
}
function showWahl(w) {
  const { box, close } = amtOverlay();
  const gew = w.status === 'gewaehlt';
  box.innerHTML = `<div class="amt-siegel"></div><span class="amt-label">Bürgerversammlung</span><h2>${gew ? 'Das Dorf hat dich gewählt' : esc(w.gegner || 'Der Vorsteher') + ' bleibt Vorsteher'}</h2>`;
  box.append(bohnen(w.ja, w.nein));
  if (gew) {
    box.append(p(`Mit ${w.ja} zu ${w.nein} Stimmen hat dich die Versammlung zum Dorfmeister gewählt. ${w.gegner || 'Der Vorsteher'} reicht dir die Hand. Alle warten auf deine Antwort.`, ''));
    const wahl = document.createElement('div'); wahl.className = 'amt-wahl';
    const ja = document.createElement('div'); ja.className = 'amt-opt ja';
    ja.innerHTML = '<b>Den Amtseid leisten</b><ul class="small"><li>Du erteilst Bauaufträge und legst den Schwerpunkt des Dorfes fest.</li><li>Du entscheidest, wer einziehen darf – und wer gehen muss.</li><li>Du sprichst Recht, führst durch Krisen und antwortest dem König als seine rechte Hand.</li><li>Das Dorf entwickelt sich mit <b>voller Kraft</b>.</li></ul>';
    const nein = document.createElement('div'); nein.className = 'amt-opt nein';
    nein.innerHTML = `<b>Ablehnen</b><ul class="small"><li>Du bleibst Bewohner und kümmerst dich um deine eigenen Wege.</li><li>${esc(w.gegner || 'Der Vorsteher')} führt das Dorf weiter – automatisch, aber nur mit <b>halber Kraft</b>.</li><li>In ein paar Tagen kannst du erneut antreten.</li></ul>`;
    const msg = p('', 'small error');
    const antworten = async (j) => {
      const { data: r, error: e } = await db.rpc('amt_antwort', { p_ja: j });
      if (e || !r?.ok) { msg.textContent = e?.message || r?.grund || 'Das hat nicht geklappt.'; return; }
      box.innerHTML = `<div class="amt-siegel ${j ? 'gold' : ''}"></div><span class="amt-label">${j ? 'Amtseid' : 'Entscheidung'}</span><h2>${j ? 'Dorfmeister von ' + esc(village?.village_name || 'deinem Dorf') : 'Du bleibst Bewohner'}</h2>`;
      box.append(p(r.text, ''), row(btn('Weiter', true, async () => { close(); await loadAmt(false); loadVillageState(); if (!$('panel').hidden && ['quests', 'dorf'].includes(active)) renderPanel(active); })));
    };
    ja.append(row(btn('Den Eid leisten', true, () => antworten(true)))); nein.append(row(btn('Ablehnen', false, () => antworten(false))));
    wahl.append(ja, nein); box.append(wahl, msg);
  } else {
    box.append(p(`Die Versammlung stimmte ${w.nein} zu ${w.ja}. Die meisten Stimmen gingen an ${w.gegner || 'den Vorsteher'} – die Leute vertrauen dir noch nicht genug. Am nächsten Montag um 18 Uhr wird wieder gewählt.`, ''));
    box.append(row(btn('Verstanden', true, async () => { await db.rpc('amt_gesehen', { p_wahl: w.id }); close(); loadAmt(false); })));
  }
}
function showEntscheidung(e) {
  if (!imDorf()) return;
  const { box, close } = amtOverlay();
  box.classList.add('aushang-rolle');
  box.innerHTML = `<span class="amt-label">${esc(ART_NAME[e.art] || 'Aushang')}</span><h2>${esc(e.titel)}</h2>`;
  box.append(p(e.text, ''));
  const opts = document.createElement('div'); opts.className = 'ent-opts';
  e.optionen.forEach((t, i) => opts.append(btn(t, false, async () => {
    opts.querySelectorAll('button').forEach((b) => { b.disabled = true; });
    const { data: r, error: er } = await db.rpc('amt_entscheiden_taube', { p_ereignis: e.id, p_wahl: i });
    if (er || !r?.ok) { opts.append(p(er?.message || r?.grund || 'Das hat nicht geklappt.', 'small error')); return; }
    opts.remove(); spaeter.remove(); box.append(p('„' + t + '“', 'small muted'), p(r.text, 'ent-ergebnis'));
    box.append(row(btn('Schließen', true, async () => { close(); await loadAmt(false); loadVillageState(); if (!$('panel').hidden && ['quests', 'dorf'].includes(active)) renderPanel(active); })));
  })));
  if (e.gilde) {
    const gb = btn('', false, async () => {
      opts.querySelectorAll('button').forEach((b) => { b.disabled = true; });
      const { data: r, error: er } = await db.rpc('amt_entscheiden_taube', { p_ereignis: e.id, p_wahl: 99 });
      if (er || !r?.ok) { opts.append(p(er?.message || r?.grund || 'Das hat nicht geklappt.', 'small error')); opts.querySelectorAll('button').forEach((b) => { b.disabled = false; }); return; }
      opts.remove(); spaeter.remove(); box.append(p('„' + e.gilde.text + '“', 'small muted'), p(r.text, 'ent-ergebnis'));
      box.append(row(btn('Schließen', true, async () => { close(); await loadAmt(false); loadVillageState(); if (!$('panel').hidden && ['quests', 'dorf'].includes(active)) renderPanel(active); })));
    });
    gb.classList.add('gilde-opt'); gb.innerHTML = `<span class="tag">[Gilde]</span> ${esc(e.gilde.text)} <span class="small muted">(${esc(e.gilde.hint)})</span>`;
    opts.append(gb);
  }
  const spaeter = row(btn('Später entscheiden', false, close));
  box.append(opts, spaeter);
}
function renderAdventures(body) {
  body.append(h3('Abenteuer'));
  const wrap = document.createElement('div'); wrap.className = 'adventures'; wrap.append(p('…', 'muted small')); body.append(wrap);
  db.rpc('quest_list').then(({ data, error }) => {
    wrap.innerHTML = '';
    if (error) { wrap.append(p('Konnte die Abenteuer nicht laden.', 'error')); return; }
    if (data.laufend) {
      const q = data.quests.find((x) => x.id === data.laufend.quest);
      wrap.append(p(`Du bist mitten in „${q?.titel || 'einem Abenteuer'}“.`, 'small'), row(btn('Weiterspielen', true, () => resumeQuest(data.laufend.run))));
      return;
    }
    for (const q of data.quests) {
      const card = document.createElement('div'); card.className = 'adv';
      card.innerHTML = `<b>${esc(q.titel)}</b><br><span class="small">${esc(q.beschreibung)}</span>`;
      if (!q.offen) { card.append(p(q.hinweis ? `Du weißt noch zu wenig darüber. Vielleicht erzählen dir ${q.hinweis} mehr.` : 'Du weißt noch zu wenig darüber.', 'muted small')); wrap.append(card); continue; }
      if (q.erledigt) { card.append(p('Diese Geschichte hast du schon erlebt.', 'muted small')); wrap.append(card); continue; }
      const pick = document.createElement('div'); pick.className = 'pick';
      pick.append(p('Wer kommt mit? (höchstens zwei – passende Berufe helfen bei Proben)', 'muted small'));
      const chosen = new Set();
      for (const b of data.begleiter) {
        const l = document.createElement('label'); l.className = 'pick-row' + (b.bereit ? '' : ' off');
        const cb = document.createElement('input'); cb.type = 'checkbox'; cb.disabled = !b.bereit;
        cb.onchange = () => { if (cb.checked) { if (chosen.size >= 2) { cb.checked = false; return; } chosen.add(b.id); } else chosen.delete(b.id); };
        const t = document.createElement('span'); t.innerHTML = `${esc(b.name)} <span class="muted">· ${esc(b.beruf)} · ${esc(b.stimmung)}</span>${b.bereit ? '' : ' <span class="muted">(will nicht mit)</span>'}`;
        l.append(cb, t); pick.append(l);
      }
      const msg = p('', 'small error');
      pick.append(row(btn('Aufbrechen', true, async () => {
        const { data: r, error: e } = await db.rpc('quest_start', { p_quest: q.id, p_begleiter: [...chosen] });
        if (e) { msg.textContent = e.message; return; }
        if (!r.ok) { msg.textContent = r.grund; return; }
        launchQuest(r.view);
      })), msg);
      card.append(pick); wrap.append(card);
    }
  });
}
function renderInventory(body) {
  const wrap = document.createElement('div'); wrap.append(p('…', 'muted small')); body.append(wrap);
  db.rpc('get_inventory').then(({ data, error }) => {
    wrap.innerHTML = '';
    if (error) { wrap.append(p('Konnte das Inventar nicht laden.', 'error')); return; }
    if (JSON.stringify(heroInv) !== JSON.stringify(data)) { heroInv = data; refreshHero(); }
    const z = data.zustand;
    wrap.append(p(z?.zustand === 'verletzt' ? `Du bist verletzt (Proben −2) – heilt bis ${clock(z.bis)} Uhr.` : 'Du bist gesund.', z?.zustand === 'verletzt' ? 'error small' : 'small'));
    const SPEZ = { neuwurf: 'Glücksbringer: einmal pro Abenteuer neu würfeln', unverwuestlich: 'nutzt sich nicht ab', erster_sicher_flink: 'erster Versuch (Flink) jedes Abenteuers gelingt' };
    const gear = data.ausruestung || [];
    if (gear.length) {
      body.append(h3('Ausrüstung'));
      body.append(p('Pro Art (Waffe, Rüstung, Kleidung, Talisman, Werkzeug) zählt automatisch dein bestes passendes Stück. Ausrüstung bringt höchstens +5 auf eine Probe.', 'muted small'));
      const ul = document.createElement('ul'); ul.className = 'journal gear'; body.append(ul);
      const ARTN = { waffe: 'Waffe', ruestung: 'Rüstung', kleidung: 'Kleidung', talisman: 'Talisman' };
      for (const g of gear) {
        const eff = [bonusText(g.bonus), g.schutz_basis ? `Schutz ${g.schutz}${g.zustand < 100 ? ` (Zustand ${g.zustand} %)` : ''}` : '', ...(g.spezial || []).map((x) => SPEZ[x] || x)].filter(Boolean).join(' · ');
        const li = document.createElement('li'); li.className = 'loot r-' + g.seltenheit;
        li.innerHTML = `<span class="loot-r">${esc(g.stufe)} · ${esc(ARTN[g.art] || g.art)}</span><br><b>${esc(g.name)}</b>${eff ? `<br><span class="small item-eff">${esc(eff)}</span>` : ''}<br><span class="small muted">${esc(g.beschreibung)}${(g.eigenschaften || []).map((e) => ' ' + esc(e.text)).join('')}${g.herkunft ? ` – gefunden: ${esc(g.herkunft)}` : ''}</span>`;
        const drop = document.createElement('button'); drop.type = 'button'; drop.className = 'link-btn small gear-drop'; drop.textContent = 'Ablegen';
        drop.onclick = async () => {
          if (drop.dataset.sure !== '1') { drop.dataset.sure = '1'; drop.textContent = g.legendaer ? 'Wirklich? Es kehrt in die Welt zurück' : 'Wirklich ablegen?'; setTimeout(() => { drop.dataset.sure = ''; drop.textContent = 'Ablegen'; }, 4000); return; }
          const { data: r } = await db.rpc('gear_discard', { p_id: g.id }); if (r?.ok) li.remove();
        };
        li.append(drop); ul.append(li);
      }
    }
    const ART = { waffe: 'Waffen', ruestung: 'Rüstung', werkzeug: 'Werkzeug', kleidung: 'Kleidung', fund: 'Funde' };
    for (const [art, name] of Object.entries(ART)) {
      const list = data.items.filter((i) => i.art === art); if (!list.length) continue;
      body.append(h3(gear.length ? name + ' (Grundausstattung)' : name)); const ul = document.createElement('ul'); ul.className = 'journal'; body.append(ul);
      for (const i of list) {
        const eff = [bonusText(i.bonus), i.schutz ? `Schutz ${i.schutz}` : ''].filter(Boolean).join(' · ');
        const li = document.createElement('li'); li.innerHTML = `<b>${esc(i.name)}</b>${i.menge > 1 ? ` ×${i.menge}` : ''}${eff ? ` <span class="small item-eff">${esc(eff)}</span>` : ''}<br><span class="small muted">${esc(i.beschreibung)}</span>`; ul.append(li);
      }
    }
    if ((data.chronik || []).length) {
      body.append(h3('Chronik')); const ul = document.createElement('ul'); ul.className = 'journal'; body.append(ul);
      for (const c of data.chronik) { const li = document.createElement('li'); li.className = 'small'; li.textContent = c.text; ul.append(li); }
    }
    body.append(p('Rüstung fängt Verletzungen ab. Waffen und Werkzeug erleichtern passende Proben und öffnen eigene Wahlmöglichkeiten in Abenteuern.', 'muted small'));
  });
}

// Diplomatie: drei Reiter – Menschen, Orte, Rangliste der Dörfer
let diplReiter = 'leute';
function renderDiplomatie(body) {
  const tabs = document.createElement('div'); tabs.className = 'dipl-tabs'; body.append(tabs);
  const inhalt = document.createElement('div'); body.append(inhalt);
  const R = [['leute', 'Dorfbewohner'], ['orte', 'Dörfer & Städte'], ['handel', 'Handel'], ['herrschaft', 'Herrschaft'], ['reiche', 'Reiche'], ['kriege', 'Kriege'], ['freunde', 'Freunde'], ['rang', 'Rangliste']];
  const zeig = (id) => { diplReiter = id; tabs.querySelectorAll('button').forEach((b) => b.classList.toggle('on', b.dataset.r === id)); inhalt.innerHTML = '';
    if (id === 'leute') renderPeople(inhalt); else if (id === 'orte') renderOrteDipl(inhalt); else if (id === 'handel') renderHandel(inhalt); else if (id === 'herrschaft') renderHerrschaft(inhalt); else if (id === 'reiche') renderReiche(inhalt); else if (id === 'kriege') renderKriege(inhalt); else if (id === 'freunde') renderFreunde(inhalt); else renderRangliste(inhalt); };
  for (const [id, name] of R) { const b = btn(name, false, () => zeig(id)); b.dataset.r = id; tabs.append(b); }
  zeig(diplReiter);
}
// Kriege: Herrscher gegen Herrscher, Kriegsstand, Wendungen – und wer an wessen Seite steht
function renderKriege(body) {
  body.append(p('Wer gegen wen kämpft – und wer an wessen Seite steht. Wer einen Krieg unterstützt, taucht hier mit seiner Figur auf. Am Ende gibt es Lohn, auch wenn der Krieg verloren geht: Erfahrung, Ruhm, Ruf beim Reich, ein Erinnerungsstück und die eigene Geschichte im Tagebuch.', 'muted small'));
  const box = document.createElement('div'); body.append(box); box.append(p('…', 'muted small'));
  db.rpc('krieg_uebersicht').then(({ data, error }) => {
    box.innerHTML = '';
    if (error) { box.append(p(error.message, 'error small')); return; }
    if (!data?.length) { box.append(p('Gerade herrscht Frieden zwischen den Reichen. Doch an den Höfen wird getuschelt – das Weltgeschehen auf der Karte verrät, wo es brodelt.', 'small')); return; }
    for (const k of data) {
      const aktiv = k.status === 'aktiv', karte = document.createElement('div'); karte.className = 'krieg-karte' + (aktiv ? '' : ' vorbei');
      const seite = (r, siege) => `<div class="kk-seite"><span class="kk-wappen" style="background:${esc(r.farbe || '#888')}" title="${esc(r.wappen || '')}"></span><b>${esc(r.herrscher)}</b><span class="small muted">${esc(r.name)} · ${esc(r.sitz || '')}</span><span class="kk-siege">${siege}</span></div>`;
      karte.innerHTML = `<div class="kk-kopf">${seite(k.a, k.siege_a)}<div class="kk-mitte">⚔<span class="small muted">${aktiv ? 'Krieg' : 'vorbei'}</span></div>${seite(k.b, k.siege_b)}</div>`;
      karte.append(p(aktiv ? `Seit ${agoText(k.beginn).replace(/^am /, '')} im Krieg · ${k.grund || 'alter Groll'}. Wer zuerst drei Schlachten gewinnt, gewinnt den Krieg – spätestens nach zwei Wochen ist Schluss.` : (k.ergebnis || 'Der Krieg ist vorbei.'), 'small'));
      if (k.schlacht) {
        const sc = k.schlacht, z = document.createElement('div'); z.className = 'kk-schlacht';
        z.innerHTML = `<span class="small"><b>${sc.status === 'kampf' ? 'Jetzt wird gekämpft' : 'Nächste Schlacht'}:</b> ${esc(schGegen(sc))} bei ${esc(sc.ort_name)}${sc.prep_bis && sc.status !== 'kampf' ? ' · gekämpft wird ' + esc(whenText(sc.prep_bis)) : ''}</span>`;
        z.append(btn('Zur Schlacht', true, () => showSchlacht(sc.id))); karte.append(z);
      }
      // Unterstützer als Figuren hinter ihrem Herrscher
      const reihen = document.createElement('div'); reihen.className = 'kk-reihen';
      for (const r of [k.a, k.b]) {
        const col = document.createElement('div'); col.className = 'kk-unterst';
        const leute = (k.unterstuetzer || []).filter((u) => u.seite === r.id);
        col.append(p(`An der Seite von ${r.herrscher}:`, 'small muted'));
        const fig = document.createElement('div'); fig.className = 'kk-figuren';
        if (!leute.length) fig.append(p('noch niemand', 'small muted'));
        for (const u of leute) {
          const f = document.createElement('div'); f.className = 'kk-figur' + (u.ich ? ' ich' : ''); f.title = `${u.name}: ${u.schlachten} ${u.schlachten === 1 ? 'Schlacht' : 'Schlachten'}`;
          try { f.append(portraitCanvas(planFromLook(u.look || {}, u.name), 40)); } catch { /* */ }
          const n = document.createElement('span'); n.className = 'small'; n.textContent = (u.ich ? 'Du' : u.name) + ' ×' + u.schlachten; f.append(n); fig.append(f);
        }
        col.append(fig); reihen.append(col);
      }
      karte.append(reihen);
      if (k.eingenommen?.length) karte.append(p(`Eingenommen: ${liste(k.eingenommen)}.`, 'small fh-warn'));
      if (k.chronik?.length) {
        const ch = document.createElement('details'); ch.className = 'kat'; ch.open = aktiv;
        ch.innerHTML = `<summary>Wendungen (${k.chronik.length})</summary>` + k.chronik.map((e) => `<div class="small kk-wendung"><b>${esc(e.titel)}</b> <span class="muted">· ${esc(agoText(e.at))} · zugunsten von ${esc(e.fuer === k.a.id ? k.a.name : k.b.name)}</span></div>`).join('');
        karte.append(ch);
      }
      box.append(karte);
    }
  });
}
// Balken −10 … +10
function diplBalken(stufe, name) {
  const w = document.createElement('div'); w.className = 'dipl-bar' + (stufe == null ? ' leer' : ''); w.title = stufe == null ? 'Unbekannt' : `${name} (${stufe > 0 ? '+' : ''}${stufe})`;
  const f = document.createElement('i'); const v = Math.max(-10, Math.min(10, stufe || 0));
  f.style.left = v < 0 ? `${50 + v * 5}%` : '50%'; f.style.width = `${Math.abs(v) * 5}%`; f.className = v < 0 ? 'neg' : 'pos'; w.append(f);
  const l = document.createElement('span'); l.textContent = stufe == null ? 'Unbekannt' : `${name} · ${stufe > 0 ? '+' : ''}${stufe}`; w.append(l);
  return w;
}
let diplOrteCache = null, rangCache = null, rangAt = 0;
async function diplOrte(neu = false) { if (!diplOrteCache || neu) { const { data } = await db.rpc('dipl_orte'); diplOrteCache = Array.isArray(data) ? data : []; } return diplOrteCache; }
async function rangliste(neu = false) { if (!rangCache || neu || Date.now() - rangAt > 300000) { const { data } = await db.rpc('dorf_rangliste'); rangCache = Array.isArray(data) ? data : []; rangAt = Date.now(); } return rangCache; }
function renderOrteDipl(body) {
  body.append(p('Wie die anderen Orte zu deinem Dorf stehen – von −10 (Erzfeinde) bis +10 (Blutsbund). Das ändert sich langsam: durch Hilfe, Handel, Taten – und durch Streit.', 'muted small'));
  const list = document.createElement('div'); list.className = 'dipl-liste'; body.append(list); list.append(p('…', 'muted small'));
  diplOrte(true).then((data) => {
    list.innerHTML = ''; if (!data.length) { list.append(p('Noch keine Beziehungen.', 'muted small')); return; }
    for (const o of data) {
      const r = document.createElement('div'); r.className = 'dipl-ort';
      r.innerHTML = `<div><b>${esc(o.name)}</b> <span class="small muted">· ${esc(ART_ORT[o.art] || o.art)}${o.spieler ? ' · ' + esc(o.spieler) : ''} · ${esc(dauerText(o.minuten))}</span><br><span class="small"><span class="wk-dot" style="background:${esc(o.farbe || '#999')}"></span>${esc(o.reich || '')}</span></div>`;
      r.append(diplBalken(o.stufe, o.name_stufe)); list.append(r);
    }
  });
}
const ART_ORT = { dorf: 'Dorf', stadt: 'Stadt', grossstadt: 'Große Stadt', burg: 'Burg', kloster: 'Kloster' };
function renderRangliste(body) {
  body.append(p('Das Machtverhältnis im Moosland: Jeder Ort wird im Hintergrund mit jedem verglichen – Bewohner, Krieger, Mauern, Gebäude. Gute Krieger zählen viel, aber gegen die Masse einer Stadt kommt ein Dorf nicht an. Die Pfeile zeigen, wer seit letzter Woche auf- oder abgestiegen ist.', 'muted small'));
  const ol = document.createElement('ol'); ol.className = 'rangliste'; body.append(ol); ol.append(p('…', 'muted small'));
  rangliste(true).then((data) => {
    ol.innerHTML = '';
    for (const d of data) {
      const li = document.createElement('li'); li.className = d.ich ? 'ich' : '';
      const seit = d.seit ? (Date.now() - Date.parse(d.seit) >= 6.5 * 864e5 ? 'seit letzter Woche' : 'seit ' + new Date(d.seit).toLocaleDateString('de-DE', { weekday: 'long' })) : '';
      const pfeil = d.vorher && d.vorher !== d.rang ? (d.vorher > d.rang ? `<span class="rang-auf" title="ist ${seit} aufgestiegen (von Platz ${d.vorher})">▲ ${d.vorher - d.rang}</span>` : `<span class="rang-ab" title="ist ${seit} abgestiegen (von Platz ${d.vorher})">▼ ${d.rang - d.vorher}</span>`) : '<span class="rang-gleich">–</span>';
      li.innerHTML = `<span class="rang-nr">${d.rang}.</span><span class="rang-name"><b>${esc(d.name)}</b>${d.ich ? ' (dein Dorf)' : ''}${!d.ich && d.art && d.art !== 'dorf' ? ` <span class="small muted">· ${esc(ART_ORT[d.art] || d.art)}</span>` : ''}${d.herr ? ` <span class="small muted">· ♛ ${esc(d.herr)}</span>` : ''}<br><span class="small"><span class="rang-dot" style="background:${esc(d.farbe || '#888')}"></span>${esc(d.reich || '')}${d.spieler ? ' · ' + esc(d.spieler) : ''}</span></span><span class="rang-pfeil">${pfeil}</span>`;
      ol.append(li);
    }
  });
}


// ───────── Handel ─────────
async function handelAnbieten(o) {
  if (!(await bestaetige({ titel: `Handelsabkommen mit ${o.name}?`, text: `Eure Händler kaufen und verkaufen dann automatisch miteinander: was bei euch knapp wird, kommt per Packesel von dort – was bei euch überläuft, geht dorthin. Abkommen verbessern die Beziehung, auch zu verfeindeten Orten. ${o.spieler && !o.spieler.ich ? 'Dort muss erst jemand zustimmen.' : 'Der Ort entscheidet nach Nutzen und Beziehung.'}`, ja: 'Anfragen' }))) return;
  const { data, error } = await db.rpc('handel_anfragen', { p_ziel: o.id });
  if (error) { toast(esc(error.message)); return; }
  toast(esc(data.text), 8000); diplOrteCache = null;
}
function renderHandel(body) {
  body.append(p('Eure Händler kaufen und verkaufen automatisch: Fällt etwas unter 10 % (oder fehlt es für den nächsten Bau), wird eingekauft. Steigt etwas über 90 %, wird verkauft, bevor eure Leute umsonst arbeiten. Packesel bringen die Waren in 10–20 Stunden. Neue Abkommen: Rechtsklick (oder lange drücken) auf einen Ort der Karte – auch mit verfeindeten Orten, nur nicht im Krieg.', 'muted small'));
  const box = document.createElement('div'); body.append(box); box.append(p('…', 'muted small'));
  db.rpc('handel_status').then(({ data: d }) => {
    box.innerHTML = '';
    if (!d) return;
    // Handelskasse
    if (d.kasse) {
      const K = d.kasse, k = document.createElement('div'); k.className = 'handel-kasse' + (K.gesperrt ? ' gesperrt' : '');
      const anteil = Math.max(0, Math.min(1, (K.guthaben + K.kredit) / (K.kredit * 2)));
      k.innerHTML = `<div class="hk-kopf"><b>Handelskasse</b><span>${K.guthaben >= 0 ? '+' : ''}${String(K.guthaben).replace('.', ',')} Warenwert</span></div>
        <div class="hk-bar" title="links: Kreditrahmen ausgeschöpft · Mitte: 0 · rechts: Guthaben"><i style="width:${Math.round(anteil * 100)}%"></i><b></b></div>
        <span class="small muted">${K.gesperrt ? '<span class="fh-warn">Keine Handelsschulden mehr möglich</span> – erst wenn ihr wieder etwas verkauft, wird wieder eingekauft.' : `Kreditrahmen: bis ${K.kredit} Warenwert ins Minus. Verkäufe füllen die Kasse, Einkäufe leeren sie.`}</span>
        <span class="small muted">Abkommen: <b>${d.anzahl} von ${d.max}</b> (${esc(d.stufe)}${d.kontor ? ' + Handelskontor' : ''}). Mehr Abkommen gibt es mit höherer Siedlungsstufe (Dorf 3, Marktflecken 4, Stadt 5, Großstadt 7)${d.kontor ? '' : ' und +2 mit einem Handelskontor'}.</span>`;
      box.append(k);
    }
    const vn = (l) => (l || []).map((x) => (x === 'Vorräte' ? 'Nahrung' : x)).join(', ');
    if (d.profil) box.append(p(`Euer Lager hat übrig: ${vn(d.profil.bietet_name) || 'nichts'} · wird knapp: ${vn(d.profil.braucht_name) || 'nichts'}`, 'small'));
    // Packesel unterwegs
    if (d.unterwegs?.length) {
      const u = document.createElement('details'); u.className = 'kat'; u.open = d.unterwegs.length <= 4;
      u.innerHTML = `<summary>Packesel unterwegs (${d.unterwegs.length})</summary>` + d.unterwegs.map((t) => `<div class="small handel-esel">${RES_ICON[t.res] || ''} <b>${t.menge} ${esc(RES_NAME[t.res] || t.res)}</b> ${t.an === d.heim ? `aus ${esc(t.von_name)} zu euch` : `nach ${esc(t.an_name)}`} · ${t.art === 'kauf' && t.an === d.heim ? '−' : '+'}${t.wert} Warenwert · Ankunft ${esc(whenText(t.ankunft))}</div>`).join('');
      box.append(u);
    }
    if (!d.abkommen?.length) { box.append(p('Noch keine Abkommen.', 'muted small')); return; }
    const BZ = (b) => b >= 3 ? 'sehr gut' : b >= 1 ? 'gut' : b <= -3 ? 'feindselig' : b <= -1 ? 'angespannt' : 'neutral';
    for (const a of d.abkommen) {
      const r = document.createElement('div'); r.className = 'handel-row' + (a.status !== 'aktiv' ? ' ' + a.status : '');
      const lage = a.status !== 'aktiv' ? (a.status === 'angefragt' ? (a.eingehend ? (a.angebot ? 'Ein Händler bietet euch ein Abkommen an – Antwort bis ' + clock(a.frist) + ' Uhr' : 'bietet euch ein Abkommen an') : 'Anfrage läuft – Antwort bis ' + clock(a.frist) + ' Uhr') : a.status === 'abgelehnt' ? 'abgelehnt' : 'beendet')
        : `${a.esel ? a.esel + (a.esel === 1 ? ' Packesel' : ' Packesel') + ' unterwegs · ' : ''}Beziehung ${BZ(a.beziehung)}`;
      r.innerHTML = `<div><b>${esc(a.partner_name)}</b> <span class="small muted">· ${esc(ART_ORT[a.partner_art] || '')}${a.ki ? '' : ' · Spieler'}</span><br>
        <span class="small">${esc(lage)}</span><br><span class="small muted">Hat übrig: ${esc(vn(a.profil?.bietet_name) || '–')} · sucht: ${esc(vn(a.profil?.braucht_name) || '–')}</span>
        ${a.status === 'aktiv' ? `<br><span class="small muted">Gekauft für ${a.bekommen} · verkauft für ${a.gegeben} Warenwert${(a.letzte || []).length ? ' · zuletzt: ' + a.letzte.slice(0, 3).map((l) => `${RES_ICON[l.res] || ''}${l.menge} ${l.an === d.heim ? '→ euch' : '→ ' + esc(a.partner_name)}`).join(', ') : ''}</span>` : ''}</div>`;
      const act = document.createElement('div'); act.className = 'handel-act';
      if (a.darf_antworten) {
        act.append(btn('Annehmen', true, async () => { const { data: x, error } = await db.rpc('handel_antwort', { p_id: a.id, p_ja: true }); toast(esc(error ? error.message : x.text)); renderHandel(clearIn(body)); hinweiseCheck(); }));
        act.append(btn('Ablehnen', false, async () => { const { data: x, error } = await db.rpc('handel_antwort', { p_id: a.id, p_ja: false }); toast(esc(error ? error.message : x.text)); renderHandel(clearIn(body)); hinweiseCheck(); }));
      } else if (d.darf && ['aktiv', 'angefragt'].includes(a.status)) {
        act.append(btn(a.status === 'aktiv' ? 'Kündigen' : 'Zurückziehen', false, async () => {
          if (a.status === 'aktiv' && !(await bestaetige({ titel: 'Abkommen kündigen?', text: 'Der Handelsweg wird geschlossen. Packesel, die schon unterwegs sind, kommen noch an.', ja: 'Kündigen' }))) return;
          const { data: x, error } = await db.rpc('handel_beenden', { p_id: a.id }); toast(esc(error ? error.message : x.text)); renderHandel(clearIn(body));
        }));
      }
      r.append(act); box.append(r);
    }
  });
}
function clearIn(el) { el.innerHTML = ''; return el; }

// ───────── Herrschaft (Phase 5) ─────────
const HALTUNG = { friedlich: ['Friedlich', 'weniger Unruhe, normale Abgaben'], wehrhaft: ['Wehrhaft', '+30 % Verteidigung, etwas weniger Abgaben'], angriffslustig: ['Angriffslustig', '+30 % Abgaben, stellt mehr Kämpfer – aber mehr Unruhe'] };
const LEHEN_ROLLE = { schutz: 'will Schutz', handel: 'will Wohlstand', recht: 'will die alten Rechte' };
const LEHEN_GUT = { holz: 'Holz', stein: 'Stein', waren: 'Waren', nahrung: 'Nahrung' };
function lehenOeffnen() { diplReiter = 'herrschaft'; openMenu('diplomatie'); }
function lehenStartDialog(o, li) {
  const { box, close } = amtOverlay(); box.classList.add('aushang-rolle');
  box.innerHTML = `<span class="amt-label">Lehenseid</span><h2>${esc(o.name)} für dich gewinnen</h2>`;
  box.append(p(`Ohne Schwert: Du wirbst um ${o.name}, bis der Rat des Ortes dir den Lehenseid leistet. Drei Leute haben dort das Sagen, und jede und jeder will etwas anderes. Gewinne sie mit Geschenken, mit Wachen, die du schickst, und in Audienzen vor Ort. Das dauert mindestens drei Tage, und es kann scheitern.`, 'small'));
  const ul = document.createElement('ul'); ul.className = 'small lehen-bed'; ul.innerHTML = (li.bedingungen || []).map((b) => `<li class="${b.ok ? (b.warn ? 'warn' : 'ok') : ''}">${b.ok ? (b.warn ? '⚠' : '✓') : '○'} ${esc(b.text)}</li>`).join(''); box.append(ul);
  const msg = p('', 'small error');
  const los = btn('Boten schicken', true, async () => {
    const { data, error } = await db.rpc('lehen_start', { p_ort: o.id });
    if (error) { msg.textContent = error.message; return; }
    close(); weltkarte?.schliessen?.(); toast(esc(data.text), 9000); lehenOeffnen();
  }); los.disabled = !li.ok;
  const fehlt = (li.bedingungen || []).filter((b) => !b.ok).map((b) => b.text);
  if (fehlt.length) { los.title = 'Noch nicht möglich:\n• ' + fehlt.join('\n• '); box.append(p(`Noch nicht möglich: ${fehlt.join(' · ')}`, 'small lehen-fehlt')); }
  box.append(msg, row(los, btn('Später', false, close)));
}
function renderLehen(box) {
  db.rpc('lehen_status').then(({ data: d }) => {
    const w = d?.werbung; if (!w) return;
    if (w.status !== 'laeuft' && w.ende && Date.now() - Date.parse(w.ende) > 3 * 86400000) return;
    const k = document.createElement('div'); k.className = 'lehen'; box.prepend(k);
    const titel = { laeuft: `Werben um ${w.ort_name}`, erfolg: `${w.ort_name} hat dir den Lehenseid geleistet`, abgelehnt: `${w.ort_name} hat abgelehnt`, abgebrochen: `Werben um ${w.ort_name} aufgegeben` }[w.status];
    k.innerHTML = `<div class="lehen-kopf"><span class="amt-label">Lehenseid</span><b>${esc(titel)}</b></div>`;
    if (w.status !== 'laeuft') { if (w.log?.[0]) k.append(p(w.log[0].text, 'small')); return; }
    const rat = document.createElement('div'); rat.className = 'lehen-rat';
    rat.innerHTML = w.rat.map((r) => `<div class="lehen-person ${r.zugetan ? 'zugetan' : ''}"><b>${esc(r.name)}</b><span class="small muted">${esc(r.titel)} · ${LEHEN_ROLLE[r.rolle]}</span><span class="small">${esc(r.name)} ${esc(r.wort)}.${r.zugetan ? ' ✓' : ''}</span></div>`).join('');
    k.append(rat, p(`${w.ort_name} und euer Dorf: ${w.freundschaft}${w.gruende?.length ? ' · Es zählt auch: ' + w.gruende.join(', ') : ''}`, 'small'));
    // Handlungen
    const akt = document.createElement('div'); akt.className = 'lehen-akt';
    const sel = document.createElement('select'); sel.innerHTML = Object.entries(LEHEN_GUT).map(([v, n]) => `<option value="${v}">${n}</option>`).join('');
    const tu = async (art, wert) => { const { data: r, error } = await db.rpc('lehen_aktion', { p_art: art, p_wert: wert ?? null }); if (error) { toast(esc(error.message), 6000); return null; } return r; };
    const neu = () => { const b2 = document.querySelector('.dipl-tabs [data-r="herrschaft"]'); b2?.click(); };
    const gb = btn('Geschenk schicken', false, async () => { const r = await tu('geschenk', sel.value); if (r) { toast(esc(r.text), 7000); neu(); } }); gb.disabled = w.geschenk_heute;
    const wachAktiv = w.wachen_bis && Date.parse(w.wachen_bis) > Date.now();
    const wb = btn(wachAktiv ? 'Deine Wachen sind dort' : 'Wachen schicken', false, async () => { const r = await tu('wachen'); if (r) { toast(esc(r.text), 7000); neu(); } }); wb.disabled = wachAktiv;
    const ab = btn(w.frage ? 'Audienz fortsetzen' : 'Audienz beim Rat', !!w.hier, async () => { const r = await tu('audienz'); if (r) lehenAudienz(neu); }); ab.disabled = !w.frage && (!w.hier || w.audienz_heute);
    const z1 = document.createElement('div'); z1.className = 'row'; z1.append(sel, gb); 
    akt.append(z1, p(w.geschenk_heute ? 'Heute ist schon ein Geschenk unterwegs.' : `Ein Karren aus deinem Dorf. Was ihnen fehlt, freut sie am meisten${w.braucht?.length ? ` – in ${w.ort_name} fehlt es an ${w.braucht.join(' und ')}` : ''}.`, 'small muted'));
    akt.append(row(wb), p(wachAktiv ? `Bis ${new Date(w.wachen_bis).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' })} halten deine Leute dort Wache.` : 'Vier deiner Leute halten dort zwei Tage Wache. Kostet Vorräte.', 'small muted'));
    akt.append(row(ab), p(w.hier ? (w.audienz_heute && !w.frage ? 'Der Rat hat dich heute schon angehört.' : 'Einmal am Tag hört dich der Rat an.') : `Für eine Audienz musst du selbst in ${w.ort_name} sein.`, 'small muted'));
    k.append(akt);
    // Huldigung
    const ul = document.createElement('ul'); ul.className = 'small lehen-bed';
    ul.innerHTML = w.bedingungen.map((b) => `<li class="${b.ok ? 'ok' : ''}">${b.ok ? '✓' : '○'} ${esc(b.text)}${!b.ok && b.ab ? ` (ab ${esc(new Date(b.ab).toLocaleString('de-DE', { weekday: 'long', hour: '2-digit', minute: '2-digit' }))})` : ''}</li>`).join('');
    k.append(h3('Die Huldigung'), p('Wenn alles bereit ist, rufst du den Rat zusammen. Drei Ratsleute und die Gemeinde stimmen ab – drei von vier Stimmen braucht es.', 'small muted'), ul);
    const hb = btn('Zur Huldigung rufen', true, () => lehenHuldigung(w, neu)); hb.disabled = !w.bereit; k.append(row(hb));
    if (w.log?.length) { const lg = document.createElement('details'); lg.className = 'lehen-log'; lg.innerHTML = `<summary class="small">Bisher geschehen</summary>${w.log.map((x) => `<p class="small">${esc(x.text)}</p>`).join('')}`; k.append(lg); }
    k.append(row(btn('Werben aufgeben', false, async () => { if (await bestaetige({ titel: 'Aufgeben?', text: `Das Werben um ${w.ort_name} endet. Alles, was du dort erreicht hast, verblasst.`, ja: 'Aufgeben' })) { await tu('aufgeben'); neu(); } })));
  });
}
async function lehenAudienz(neu) {
  const { data: d } = await db.rpc('lehen_status'); const f = d?.werbung?.frage; if (!f) return;
  const { box, close } = amtOverlay(); box.classList.add('aushang-rolle');
  box.innerHTML = `<span class="amt-label">Audienz in ${esc(d.werbung.ort_name)}</span>`;
  box.append(p(f.text, 'ent-text'));
  const wahl = document.createElement('div'); wahl.className = 'ent-opts';
  f.opts.forEach((o, i) => {
    const b = btn('', false, async () => {
      wahl.querySelectorAll('button').forEach((x) => { x.disabled = true; });
      const { data: r, error } = await db.rpc('lehen_antwort', { p_option: i });
      if (error) { toast(esc(error.message), 6000); wahl.querySelectorAll('button').forEach((x) => { x.disabled = false; }); return; }
      wahl.remove(); box.append(p(`${r.probe ? (r.erfolg ? 'Gelungen. ' : 'Misslungen. ') : ''}${r.text}`, 'ent-ergebnis'), row(btn('Weiter', true, () => { close(); neu(); })));
    });
    if (o.gilde) b.classList.add('gilde-opt');
    b.innerHTML = `${o.tag ? `<span class="tag">[${esc(o.tag)}]</span> ` : ''}${esc(o.text)}${o.kosten ? `<span class="small muted"> (kostet ${Object.keys(o.kosten).map((x) => LEHEN_GUT[x] || x).join(', ')} aus deinem Dorf)</span>` : ''}`;
    wahl.append(b);
  });
  box.append(wahl);
}
function lehenHuldigung(w, neu) {
  const { box, close } = amtOverlay(); box.classList.add('aushang-rolle');
  box.innerHTML = `<div class="amt-siegel gold"></div><span class="amt-label">Huldigung</span><h2>${esc(w.ort_name)}</h2>`;
  box.append(p(`Unter der Linde steht die halbe Gemeinde. ${w.rat.map((r) => r.name).join(', ')} sitzen am Tisch, das Gemeindebuch liegt offen. Bevor sie abstimmen, sollst du ein letztes Wort sagen. Was versprichst du ${w.ort_name}?`, 'small'));
  const V = [['schutz', 'Schutz', '„Niemand wird euch angreifen, ohne dass wir kommen.“'], ['handel', 'Wohlstand', '„Euer Handwerk wird blühen – mit uns, nicht für uns.“'], ['recht', 'Eure Rechte', '„Was hier seit hundert Jahren gilt, gilt auch morgen.“']];
  const wahl = document.createElement('div'); wahl.className = 'ent-opts';
  for (const [k, n, t] of V) {
    const b = btn('', false, async () => {
      wahl.remove(); const { data: r, error } = await db.rpc('lehen_huldigung', { p_versprechen: k });
      if (error) { box.append(p(error.message, 'small error'), row(btn('Schließen', false, close))); return; }
      const liste = document.createElement('div'); liste.className = 'lehen-stimmen'; box.append(liste);
      for (const st of r.stimmen) { await new Promise((ok) => setTimeout(ok, 900)); const e = document.createElement('div'); e.className = 'small ' + (st.ja ? 'ja' : 'nein'); e.innerHTML = `${st.ja ? '✓' : '✗'} <b>${esc(st.name)}</b> <span class="muted">(${esc(st.titel)})</span> – ${st.ja ? 'Ja' : 'Nein'}`; liste.append(e); }
      await new Promise((ok) => setTimeout(ok, 700));
      box.append(p(r.text, 'ent-ergebnis'), row(btn('Schließen', true, () => { close(); neu(); })));
    });
    b.innerHTML = `<b>${n}</b> – ${esc(t)}`; wahl.append(b);
  }
  box.append(wahl, row(btn('Doch noch nicht', false, close)));
}
// Einander helfen: Freunden Vorräte, Gegenstände und Bewaffnete schicken
const HILFE_GUT = [['holz', '🌲 Holz'], ['stein', '🪨 Stein'], ['waren', '🛠️ Waren'], ['nahrung', '🌾 Nahrung']];
const SELTEN_NAME = { gewoehnlich: 'gewöhnlich', gut: 'gut', selten: 'selten', meister: 'Meisterstück', legendaer: 'legendär' };
async function hilfeOeffnen(ort) {
  const { data: d, error } = await db.rpc('hilfe_info'); if (error || !d) { toast(esc(error?.message || 'Das geht gerade nicht.')); return; }
  const f = (d.freunde || []).find((x) => x.ort === ort || x.id === ort); if (!f) { toast('Dort wohnt gerade niemand, dem du etwas schicken kannst.'); return; }
  hilfeDialog(f, d);
}
async function questEinladen(uid, name) {
  if (!uid) return;
  const { data, error } = await db.rpc('quest_einladen', { p_an: uid });
  toast(esc(error ? error.message : data.text), 8000);
}
function renderFreunde(body) {
  body.append(p('Deine Mitspieler. Schick ihnen einen Karren mit Vorräten oder Ausrüstung, oder Bewaffnete, wenn ihr Dorf angegriffen wird. Pro Tag rollen höchstens zwei Karren aus deinem Dorf.', 'small muted'));
  const box = document.createElement('div'); body.append(box); box.append(p('…', 'muted small'));
  db.rpc('hilfe_info').then(({ data: d }) => {
    box.innerHTML = ''; if (!d) return;
    if (!d.freunde.length) { box.append(p('Noch spielt niemand sonst.', 'muted small')); return; }
    box.append(p(`Heute ${d.heute >= d.pro_tag ? 'sind schon beide Karren unterwegs' : `noch ${d.pro_tag - d.heute} von ${d.pro_tag} Karren frei`}.`, 'small'));
    const gezeigt = new Set();
    for (const f of d.freunde) {
      const r = document.createElement('div'); r.className = 'herr-row freund-row';
      r.innerHTML = `<b>${esc(f.name)}</b> <span class="small muted">· ${esc(f.dorf)}${f.minuten != null ? ' · ein Karren braucht ' + esc(dauerText(f.minuten)) : ''}</span>`;
      const k = btn('Etwas schicken', false, () => hilfeDialog(f, d)); k.disabled = d.heute >= d.pro_tag; r.append(row(k, btn('Zur Quest einladen', false, () => questEinladen(f.id, f.name))));
      for (const s of f.kaempfe) { if (gezeigt.has(s.id)) continue; gezeigt.add(s.id); r.append(hilfeKampfZeile(f, s, d, () => renderFreunde(clearIn(body)))); }
      box.append(r);
    }
  });
}
function hilfeKampfZeile(f, s, d, neu) {
  const z = document.createElement('div'); z.className = 'freund-kampf';
  z.innerHTML = `<span class="small">⚔ <b>${esc(s.titel)}</b> in ${esc(s.ort_name)}${s.bis ? ' · gekämpft wird ab ' + esc(new Date(s.bis).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' })) : ' · noch nicht begonnen'}</span>`;
  if (s.geschickt) { z.append(p('Deine Leute sind schon unterwegs.', 'small muted')); return z; }
  if (s.gegner) { z.append(p('Du stehst hier auf der anderen Seite.', 'small muted')); return z; }
  if (!d.lager) { z.append(p('Bewaffnete schickt nur der Dorfmeister.', 'small muted')); return z; }
  const sel = document.createElement('select'); for (let i = 1; i <= d.kaempfer_max; i++) sel.innerHTML += `<option value="${i}" ${i === d.kaempfer_max ? 'selected' : ''}>${i} Bewaffnete (${i * d.kaempfer_kosten} Vorräte)</option>`;
  const b = btn('Losschicken', true, async () => {
    b.disabled = true; const { data: r, error } = await db.rpc('hilfe_kaempfer', { p_schlacht: s.id, p_an: f.id, p_anzahl: +sel.value });
    toast(esc(error ? error.message : r.text), 8000); if (!error) neu?.(); else b.disabled = false;
  });
  const zr = document.createElement('div'); zr.className = 'row'; zr.append(sel, b); z.append(zr);
  z.append(p(`Ein Spieler zählt im Kampf wie drei Bewaffnete. Dein Dorf kann bis zu ${d.kaempfer_max} entbehren.${s.minuten != null ? ' Der Marsch dauert ca. ' + dauerText(s.minuten).replace(/\.$/, '') + '.' : ''}`, 'small muted'));
  return z;
}
function hilfeDialog(f, d) {
  const { box, close } = amtOverlay(); box.classList.add('aushang-rolle', 'hilfe-box');
  box.innerHTML = `<span class="amt-label">Ein Karren nach ${esc(f.dorf)}</span><h2>${esc(f.name)} helfen</h2>`;
  if (d.heute >= d.pro_tag) { box.append(p('Heute sind schon zwei Karren aus deinem Dorf unterwegs. Morgen wieder.', 'small'), row(btn('Schließen', false, close))); return; }
  box.append(p(`Der Karren ist etwa ${dauerText(f.minuten || 10)} unterwegs. Heute ${d.pro_tag - d.heute === 1 ? 'kann noch ein Karren' : 'können noch zwei Karren'} losfahren.`, 'small muted'));
  const menge = {};
  if (d.lager) {
    box.append(h3('Aus dem Dorflager'));
    const g = document.createElement('div'); g.className = 'hilfe-gueter';
    for (const [k, n] of HILFE_GUT) {
      const hat = Math.floor(d.res?.[k] || 0), mx = Math.min(d.max[k], hat);
      const l = document.createElement('label'); l.className = 'small';
      const i = document.createElement('input'); i.type = 'number'; i.min = 0; i.max = mx; i.step = 1; i.value = 0; i.disabled = mx <= 0; menge[k] = i;
      l.append(Object.assign(document.createElement('span'), { textContent: n }), i, Object.assign(document.createElement('span'), { className: 'muted', textContent: `im Lager ${hat} · höchstens ${d.max[k]}` })); g.append(l);
    }
    box.append(g);
  } else box.append(p('Über das Dorflager entscheidet euer Dorfmeister. Gegenstände kannst du aber selbst verschenken.', 'small muted'));
  const haken = [];
  if (d.items.length || d.gear.length) {
    box.append(h3('Gegenstände'));
    const l = document.createElement('div'); l.className = 'hilfe-liste';
    for (const it of d.items) { const c = document.createElement('label'); c.className = 'small'; const i = document.createElement('input'); i.type = 'checkbox'; haken.push(['item', it.id, i]); c.append(i, ` ${it.name}${it.menge > 1 ? ' (eins von ' + it.menge + ')' : ''}`); l.append(c); }
    for (const g of d.gear) { const c = document.createElement('label'); c.className = 'small'; const i = document.createElement('input'); i.type = 'checkbox'; haken.push(['gear', g.id, i]); c.append(i, ` ${g.name} `, Object.assign(document.createElement('span'), { className: 'muted', textContent: '(' + (SELTEN_NAME[g.seltenheit] || g.seltenheit) + ')' })); l.append(c); }
    box.append(l);
  }
  const zettel = document.createElement('input'); zettel.type = 'text'; zettel.maxLength = 200; zettel.placeholder = 'Ein paar Worte dazu (freiwillig)'; zettel.className = 'hilfe-zettel';
  const msg = p('', 'small error');
  const los = btn('Karren losschicken', true, async () => {
    const gueter = Object.fromEntries(Object.entries(menge).map(([k, i]) => [k, Math.max(0, Math.floor(+i.value || 0))]).filter(([, v]) => v > 0));
    const items = haken.filter(([t, , i]) => t === 'item' && i.checked).map(([, id]) => ({ id, menge: 1 }));
    const gear = haken.filter(([t, , i]) => t === 'gear' && i.checked).map(([, id]) => id);
    if (!Object.keys(gueter).length && !items.length && !gear.length) { msg.textContent = 'Der Karren ist noch leer.'; return; }
    los.disabled = true;
    const { data: r, error } = await db.rpc('hilfe_senden', { p_an: f.id, p_gueter: gueter, p_items: items, p_gear: gear.length ? gear : null, p_nachricht: zettel.value || null });
    if (error) { msg.textContent = error.message; los.disabled = false; return; }
    close(); toast(esc(r.text), 9000); loadVillageState?.(); if (document.querySelector('.dipl-tabs [data-r="freunde"].on')) document.querySelector('.dipl-tabs [data-r="freunde"]').click();
  });
  box.append(zettel, msg, row(los, btn('Abbrechen', false, close)));
}
// Reiter „Lehen“ im Dorf: jedes Lehen mit Bild, Lage, Statthalter und Leitlinie; Anliegen zum Entscheiden
const LEITLINIE = {
  ausgewogen: ['Ausgewogen', 'Von allem etwas.'],
  wachstum: ['Wachstum', 'Vor allem neue Häuser: mehr Leute, mit der Zeit mehr Abgaben.'],
  wohlstand: ['Wohlstand', 'Brunnen, Scheune, Mühle, Markt. Der Wohlstand steigt langsam, die Leute sind zufriedener.'],
  wehr: ['Wehr', 'Palisade und Wachtürme zuerst.'],
  abgaben: ['Abgaben eintreiben', '+25 % Abgaben, aber es wird langsamer gebaut, und die Unruhe steigt.'],
  spezial: ['Spezialität', 'Ausbauen, wovon der Ort lebt.'],
};
const fuehrungWort = (f) => f >= 1 ? 'sehr gut' : f >= 0.95 ? 'gut' : f >= 0.85 ? 'ordentlich' : 'schwach (nur der Dorfrat)';
const wohlWort = (w) => w < 32 ? 'arm' : w < 50 ? 'bescheiden' : w < 70 ? 'gut' : 'wohlhabend';
const unruheWort = (u) => u >= 85 ? 'Aufruhr droht' : u >= 60 ? 'es gärt' : u >= 30 ? 'Murren' : 'ruhig';
/* ───────────── Bauaufträge per Brieftaube an Orte im eigenen Reich ───────────── */
let bauOrte = null; // Kennungen der Orte, denen man Aufträge geben darf (für das Kartenmenü)
const uhrzeit = (t) => new Date(t).toLocaleString('de-DE', { timeZone: 'Europe/Berlin', ...(new Date(t) - Date.now() > 20 * 3600e3 ? { weekday: 'short' } : {}), hour: '2-digit', minute: '2-digit' });
const resText = (k) => Object.entries(k || {}).filter(([, v]) => +v > 0).map(([a, v]) => `${v} ${RES_NAME[a] || a}`).join(', ');
async function bauauftragInfo() { const { data } = await db.rpc('bauauftrag_info'); bauOrte = new Set((data?.orte || []).map((o) => o.id)); return data; }
function renderBauauftraege(box, info) {
  if (!info?.orte?.length) return;
  box.append(h3('Bauaufträge im Reich'), p('Schick eine Brieftaube mit einem Bauauftrag. Orte mit Angriffen stehen oben.', 'small muted'));
  const zeile = (o) => {
    const z = document.createElement('div'); z.className = 'ba-zeile' + (o.umkaempft || (o.angriffe && !o.mauer) ? ' not' : '');
    const lage = [o.umkaempft ? '<b class="neg">wird gerade angegriffen</b>' : o.angriffe ? `${o.angriffe} ${o.angriffe === 1 ? 'Angriff' : 'Angriffe'} in drei Wochen` : 'ruhig', ['<span class="neg">keine Mauer</span>', 'Palisade', 'Steinmauer'][o.mauer] || 'Mauer'];
    z.innerHTML = `<div class="ba-text"><b>${esc(o.name)}</b> <span class="small muted">${esc(o.leiter)}${o.leiter_spieler ? ' (Spieler)' : ''}</span><br><span class="small">${lage.join(' · ')}${o.im_bau ? ' · baut: ' + esc(o.im_bau) : ''}</span>${o.unterwegs ? `<br><span class="small ba-weg">${o.unterwegs.karren ? 'Karren' : 'Taube'} unterwegs (${esc(o.unterwegs.was)}), an gegen ${uhrzeit(o.unterwegs.an)} Uhr</span>` : ''}</div>`;
    if (!o.unterwegs) z.append(btn('Auftrag', !!(o.angriffe && !o.mauer), () => bauauftragDialog(o, info)));
    return z;
  };
  info.orte.slice(0, 4).forEach((o) => box.append(zeile(o)));
  if (info.orte.length > 4) { const m = document.createElement('details'); m.className = 'lk-ev'; m.innerHTML = `<summary class="small">${info.orte.length === 5 ? 'Ein weiterer Ort' : `Weitere ${info.orte.length - 4} Orte`}</summary>`; info.orte.slice(4).forEach((o) => m.append(zeile(o))); box.append(m); }
}
async function bauauftragDialog(o, info) {
  const { box, close } = amtOverlay(); box.classList.add('ba-dialog');
  box.innerHTML = `<span class="amt-label">Brieftaube nach ${esc(o.name)}</span><h2>Was soll gebaut werden?</h2><p class="small muted">Leitung: ${esc(o.leiter)}${o.leiter_spieler ? '. Hier führt ein Mitspieler: Dein Auftrag kommt als Bitte ans Ende seiner Bauliste.' : ''}</p>`;
  const liste = document.createElement('div'); liste.className = 'ba-liste'; liste.append(p('…', 'small muted')); const wahl = document.createElement('div'); wahl.className = 'ba-wahl'; box.append(liste, wahl, row(btn('Abbrechen', false, close)));
  const { data: opt, error } = await db.rpc('bauauftrag_optionen', { p_ort: o.id });
  liste.innerHTML = ''; if (error || !opt?.length) { liste.append(p(esc(error?.message || 'Hier kann gerade nichts gebaut werden.'), 'small')); return; }
  const gesperrt = o.material_ab && new Date(o.material_ab) > Date.now();
  const zeig = (x) => {
    [...liste.querySelectorAll('.ba-opt')].forEach((b) => b.classList.toggle('an', b.dataset.g === x.gebaeude)); wahl.innerHTML = '';
    const an = new Date(Date.now() + o.minuten * 60000), fehlt = Object.entries(x.material).filter(([k, v]) => +(info.res?.[k] || 0) < +v);
    const grund = !info.material_erlaubt ? 'Über das Lager entscheidet nur der Dorfmeister.' : gesperrt ? `Material nach ${esc(o.name)} geht wieder ab ${uhrzeit(o.material_ab)} Uhr.` : fehlt.length ? 'Dafür reicht dein Lager gerade nicht.' : '';
    const sende = (mit) => async () => {
      wahl.querySelectorAll('button').forEach((b) => { b.disabled = true; });
      const { data: e, error: er } = await db.rpc('bauauftrag_senden', { p_ort: o.id, p_gebaeude: x.gebaeude, p_material: mit });
      if (er) { toast(esc(er.message)); zeig(x); return; }
      close(); toast('🕊 ' + esc(e.text), 9000); loadVillageState?.();
      if (!$('panel').hidden && active === 'dorf' && dorfReiter === 'lehen') openMenu('dorf');
    };
    const karte = (titel, text, b) => { const d = document.createElement('div'); d.className = 'ba-karte'; d.innerHTML = `<b>${titel}</b><p class="small">${text}</p>`; d.append(b); return d; };
    const mit = btn('Mit Rohstoffen schicken', !grund, sende(true)); mit.disabled = !!grund;
    wahl.append(karte('Nur Auftrag', `Die Taube kommt gegen ${uhrzeit(an)} Uhr an. ${esc(o.name)} zahlt alles selbst (${resText(x.kosten)}).`, btn('Nur Auftrag schicken', !!grund, sende(false))),
      karte('Auftrag mit Rohstoffen', grund || `Du gibst ${resText(x.material)} aus deinem Lager dazu, rund ein Viertel der Kosten. Der Karren folgt der Taube. Das rechnet man dir dort und zu Hause hoch an.`, mit));
    wahl.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
  };
  for (const x of opt) {
    const b = document.createElement('button'); b.type = 'button'; b.className = 'ba-opt' + (x.schutz ? ' schutz' : ''); b.dataset.g = x.gebaeude;
    b.innerHTML = `<b>${esc(x.name)}</b><span class="small">${x.schutz ? 'Schutz · ' : ''}${esc(resText(x.kosten))}</span>`; b.onclick = () => zeig(x); liste.append(b);
  }
  const erst = opt.find((x) => x.schutz) || opt[0]; if (o.angriffe && erst.schutz) zeig(erst);
}
function renderLehenReiter(inhalt) {
  inhalt.append(p('Jedes Lehen führt ein Statthalter. Er baut nach deiner Leitlinie, und wie gut er das macht, hängt davon ab, wie sehr er dir vertraut. Etwa alle zwei bis drei Tage kommt ein Anliegen. Antwortest du nicht, entscheidet er nach 24 Std. selbst.', 'small muted'));
  const box = document.createElement('div'); box.className = 'lehen-reiter'; inhalt.append(box); box.append(p('…', 'muted small'));
  Promise.all([db.rpc('lehen_uebersicht'), db.rpc('herrschaft_status'), bauauftragInfo()]).then(([{ data: d, error }, { data: hs }, bau]) => {
    box.innerHTML = '';
    renderBauauftraege(box, bau);
    if (error || !d) { box.append(p(esc(error?.message || 'Konnte die Lehen nicht laden.'), 'muted small')); return; }
    if (!d.lehen.length) { box.append(p('Du hast noch keine Lehen. Nachbarorte gewinnst du per Lehenseid oder Eroberung (Rechtsklick auf der Karte).', 'muted small')); return; }
    const nameVon = Object.fromEntries(d.lehen.map((l) => [l.id, l.name]));
    // Anliegen
    box.append(h3('Anliegen'));
    if (!d.offen.length) box.append(p('Gerade liegt nichts an. Das nächste Anliegen kommt in ein paar Tagen.', 'small muted'));
    for (const a of d.offen) {
      const k = document.createElement('div'); k.className = 'la-karte';
      const sth = d.lehen.find((l) => l.id === a.orte[0])?.statthalter || 'Der Statthalter';
      const bis = new Date(a.frist).toLocaleString('de-DE', { timeZone: 'Europe/Berlin', weekday: 'short', hour: '2-digit', minute: '2-digit' });
      k.innerHTML = `<div class="la-kopf"><span class="amt-label">${a.orte.map((o) => esc(nameVon[o] || o)).join(' · ')}</span><b>${esc(a.titel)}</b></div><p class="small">${esc(a.text)}</p>
        <p class="small muted">Ohne Antwort entscheidet ${esc(sth)} ${esc(bis)} Uhr, vermutlich: „${esc(a.optionen[a.auto]?.t || '')}“</p>`;
      const akt = document.createElement('div'); akt.className = 'la-akt';
      a.optionen.forEach((o, i) => akt.append(btn(o.t, i === 0, async () => {
        akt.querySelectorAll('button').forEach((b) => { b.disabled = true; });
        const { data: x, error: e } = await db.rpc('lehen_anliegen_antwort', { p_id: a.id, p_wahl: i });
        toast(esc(e ? e.message : x.text), 9000);
        if (e) { akt.querySelectorAll('button').forEach((b) => { b.disabled = false; }); return; }
        hinweiseCheck?.(); loadVillageState?.(); inhalt.innerHTML = ''; renderLehenReiter(inhalt);
      })));
      k.append(akt); box.append(k);
    }
    // Die Lehen
    box.append(h3('Deine Lehen'));
    for (const l of d.lehen) {
      const k = document.createElement('div'); k.className = 'lehen-karte';
      k.insertAdjacentHTML('beforeend', `<div class="lk-kopf"><b>${esc(l.name)}</b><span class="small muted">${esc(ART_ORT[l.art] || '')}${l.spielerdorf ? ' · Spielerdorf' : ''} · ${l.geadelt ? 'durch Lehenseid' : 'erobert'}${l.wesen_wort ? ' · ' + esc(l.wesen_wort) : ''}</span></div>`);
      if (!l.spielerdorf) k.append(lehenBild(l, d.jahreszeit));
      const tag = Object.entries(l.tag || {}).filter(([, v]) => v > 0).map(([r, v]) => `${RES_ICON[r] || r} +${String(v).replace('.', ',')}`).join(' ');
      const vh = l.vorhaben, pr = vh ? Math.round(Math.min(1, +vh.fortschritt || 0) * 100) : 0;
      k.insertAdjacentHTML('beforeend', `<div class="lk-zahlen small">
          <span>🏠 <b>${l.haeuser}</b> Häuser</span><span>👪 <b>${l.einwohner}</b> Leute</span>
          <span>Wohlstand: <b>${wohlWort(l.wohlstand)}</b> (${l.wohlstand})</span><span>Unruhe: <b class="${l.unruhe >= 60 ? 'neg' : ''}">${unruheWort(l.unruhe)}</b> (${l.unruhe}/100)</span></div>
        <p class="small">Statthalter: <b>${esc(l.statthalter)}</b> · Führung ${fuehrungWort(+l.fuehrung)}${l.spielerdorf ? '' : ' · Leitlinie: <b>' + esc((LEITLINIE[l.leitlinie] || LEITLINIE.ausgewogen)[0]) + '</b>'}</p>
        ${l.spielerdorf ? '' : vh ? `<div class="lk-bau small"><span>Im Bau: <b>${esc(vh.name)}</b>${vh.stockt ? ' · ruht gerade' : ''}</span><span class="lk-balken"><i style="width:${pr}%"></i></span><span>${pr} %</span></div>` : '<p class="small muted">Gerade wird nichts gebaut.</p>'}
        <p class="small">Abgaben ${l.abgaben} %${l.abgaben_pause ? ' · ausgesetzt bis ' + new Date(l.abgaben_pause).toLocaleString('de-DE', { timeZone: 'Europe/Berlin', weekday: 'short', hour: '2-digit', minute: '2-digit' }) + ' Uhr' : tag ? ' · am Tag ' + tag : ''}</p>`);
      // Führung festlegen
      const f = document.createElement('div'); f.className = 'herr-form';
      const lab = (t, el) => { const x = document.createElement('label'); x.className = 'small herr-lab'; x.append(t, el); return x; };
      const ll = document.createElement('select'); ll.innerHTML = Object.entries(LEITLINIE).map(([key, v]) => `<option value="${key}" ${l.leitlinie === key ? 'selected' : ''}>${v[0]}</option>`).join('');
      const llText = document.createElement('span'); llText.className = 'small muted lk-ll'; const llZeig = () => { llText.textContent = LEITLINIE[ll.value][1]; }; ll.onchange = llZeig; llZeig();
      const st = document.createElement('select');
      st.innerHTML = '<option value="">– kein Statthalter –</option>' + (hs?.kandidaten || []).map((x) => `<option value="n${x.id}" ${l.statthalter_npc === x.id ? 'selected' : ''}>${esc(x.name)} (${esc(x.beruf || '')}, +${x.stufe})</option>`).join('')
        + (hs?.spieler || []).map((x) => `<option value="s${x.id}" ${l.statthalter_spieler === x.id ? 'selected' : ''}>Spieler: ${esc(x.name)}</option>`).join('');
      if (l.statthalter_npc && !(hs?.kandidaten || []).some((x) => x.id === l.statthalter_npc)) st.insertAdjacentHTML('beforeend', `<option value="n${l.statthalter_npc}" selected>${esc(l.statthalter)}</option>`);
      const ha = document.createElement('select'); ha.innerHTML = Object.entries(HALTUNG).map(([key, v]) => `<option value="${key}" ${l.haltung === key ? 'selected' : ''}>${v[0]}</option>`).join('');
      const ab = document.createElement('input'); ab.type = 'range'; ab.min = 0; ab.max = 30; ab.step = 5; ab.value = l.abgaben;
      const abl = document.createElement('span'); abl.className = 'small'; abl.textContent = `Abgaben ${l.abgaben} %`; ab.oninput = () => { abl.textContent = `Abgaben ${ab.value} %`; };
      if (!l.spielerdorf) f.append(lab('Leitlinie ', ll), llText);
      f.append(lab('Statthalter ', st), lab('Haltung ', ha), lab('', ab), abl);
      f.append(btn('Festlegen', true, async () => {
        const v = st.value;
        const { data: x, error: e } = await db.rpc('nebendorf_setzen', { p_ort: l.id, p_npc: v.startsWith('n') ? +v.slice(1) : null, p_spieler: v.startsWith('s') ? v.slice(1) : null, p_haltung: ha.value, p_abgaben: +ab.value });
        if (!e && !l.spielerdorf && ll.value !== l.leitlinie) { const { error: e2 } = await db.rpc('lehen_leitlinie_setzen', { p_ort: l.id, p_leitlinie: ll.value }); if (e2) { toast(esc(e2.message)); return; } }
        toast(esc(e ? e.message : x.text)); if (!e) { inhalt.innerHTML = ''; renderLehenReiter(inhalt); }
      }));
      const ein = document.createElement('details'); ein.className = 'lk-einst'; ein.innerHTML = '<summary class="small">Leitlinie, Statthalter, Haltung und Abgaben</summary>'; ein.append(f); k.append(ein);
      if (l.ereignisse?.length) {
        const ev = document.createElement('details'); ev.className = 'lk-ev'; ev.innerHTML = `<summary class="small">Zuletzt in ${esc(l.name)}</summary>` + l.ereignisse.map((x) => `<p class="small"><span class="muted">${esc(agoText(x.von))}:</span> ${esc(x.text)}</p>`).join('');
        k.append(ev);
      }
      box.append(k);
    }
    if (d.entschieden.length) {
      box.append(h3('Zuletzt entschieden'));
      const ul = document.createElement('ul'); ul.className = 'small lk-entsch';
      ul.innerHTML = d.entschieden.map((x) => `<li><b>${esc(x.titel)}</b>: „${esc(x.wahl || '')}“${x.durch === 'statthalter' ? ' <span class="muted">(Statthalter)</span>' : ''}<br><span class="muted">${esc(x.ergebnis || '')}</span></li>`).join('');
      box.append(ul);
    }
  });
}
function renderHerrschaft(body) {
  body.append(p('Eroberte Orte werden zu Nebendörfern. Dort entscheidest du nur Grundsätzliches: wer als Statthalter herrscht, welche Haltung gilt und wie hoch die Abgaben an dein Dorf sind. Hohe Abgaben und kein Statthalter lassen die Unruhe wachsen – bei 100 erheben sich die Leute.', 'muted small'));
  const lb = document.createElement('div'); body.prepend(lb); renderLehen(lb);
  body.append(row(btn('Deine Lehen im Dorf-Tab ansehen', false, () => { lehenBekannt = true; dorfReiter = 'lehen'; openMenu('dorf'); })));
  const box = document.createElement('div'); body.append(box); box.append(p('…', 'muted small'));
  db.rpc('herrschaft_status').then(({ data: d }) => {
    box.innerHTML = ''; if (!d) return;
    box.append(p(`Deine Streitmacht: etwa ${d.staerke} Kämpfer · Nebendörfer: ${d.nebendoerfer.length} von ${d.max} (mehr mit Ruhm)`, 'small'));
    if (!d.nebendoerfer.length) { box.append(p('Noch kein Nebendorf. Zwei Wege: friedlich über den Lehenseid (Rechtsklick auf ein Nachbardorf → „Um den Lehenseid werben“) oder mit Gewalt (→ „Erobern“; nötig sind Ruhm 60 und genug Kämpfer; ohne Feindschaft kostet es Ansehen).', 'muted small')); return; }
    for (const n of d.nebendoerfer) {
      const r = document.createElement('div'); r.className = 'herr-row';
      r.innerHTML = `<b>${esc(n.name)}</b> <span class="small muted">· ${esc(ART_ORT[n.art] || '')}${n.spielerdorf ? ' · Spielerdorf' : ''}${n.geadelt ? ' · durch Lehenseid' : ''}</span><br>
        <span class="small">Unruhe: <b class="${n.unruhe >= 60 ? 'neg' : ''}">${esc(n.unruhe_wort)}</b> (${n.unruhe}/100)${Object.keys(n.ertrag || {}).length ? ' · bisher erhalten: ' + Object.entries(n.ertrag).map(([k, v]) => `${RES_ICON[k] || k} ${Math.round(v)}`).join(' ') : ''}</span>`;
      const f = document.createElement('div'); f.className = 'herr-form';
      const st = document.createElement('select');
      st.innerHTML = `<option value="">– kein Statthalter –</option>` + d.kandidaten.map((k) => `<option value="n${k.id}" ${n.statthalter_npc === k.id ? 'selected' : ''}>${esc(k.name)} (${esc(k.beruf || '')}, +${k.stufe})</option>`).join('')
        + d.spieler.map((s2) => `<option value="s${s2.id}" ${n.statthalter_spieler === s2.id ? 'selected' : ''}>Spieler: ${esc(s2.name)}</option>`).join('');
      const ha = document.createElement('select'); ha.innerHTML = Object.entries(HALTUNG).map(([k, v]) => `<option value="${k}" ${n.haltung === k ? 'selected' : ''}>${v[0]} – ${v[1]}</option>`).join('');
      const ab = document.createElement('input'); ab.type = 'range'; ab.min = 0; ab.max = 30; ab.step = 5; ab.value = n.abgaben;
      const abl = document.createElement('span'); abl.className = 'small'; abl.textContent = `Abgaben ${n.abgaben} %`; ab.oninput = () => { abl.textContent = `Abgaben ${ab.value} %`; };
      const lab = (t, el) => { const l = document.createElement('label'); l.className = 'small herr-lab'; l.append(t, el); return l; };
      f.append(lab('Statthalter ', st), lab('Haltung ', ha), lab('', ab), abl);
      f.append(btn('Festlegen', true, async () => {
        const v = st.value; const { data: x, error } = await db.rpc('nebendorf_setzen', { p_ort: n.id, p_npc: v.startsWith('n') ? +v.slice(1) : null, p_spieler: v.startsWith('s') ? v.slice(1) : null, p_haltung: ha.value, p_abgaben: +ab.value });
        toast(esc(error ? error.message : x.text)); hinweiseCheck();
      }));
      if (!d.kandidaten.length) f.append(p('Statthalter kann nur werden, wer dir sehr vertraut (+7). Freunde dich mit Bewohnern an – oder setze einen Mitspieler ein.', 'muted small'));
      r.append(f); box.append(r);
    }
  });
}
// Reiche: Macht, Bündnisse, und wer ein ganzes Reich übernehmen kann
function renderReiche(body) {
  { const rg = document.createElement('details'); rg.className = 'lage-regeln'; rg.innerHTML = '<summary class="small">Wie Reiche funktionieren</summary><p class="small muted">Wer im selben Reich lebt, ist sich näher: Streit verfliegt schneller, Freundschaft wächst leichter, und bei Angriffen schicken Orte des Reichs eher Bewaffnete. Ein ganzes Reich fällt, wenn sein Sitz und mehr als die Hälfte seiner Orte erobert sind – dann könnt ihr es ins eigene Reich eingliedern, oder wer selbst die Mehrheit hält, ruft ein eigenes Reich aus. Wird ein Reich zu mächtig, verbünden sich die anderen gegen es, und in großen Reichen spalten sich ferne Orte ab.</p>'; body.append(rg); }
  const lage = document.createElement('div'); lage.className = 'lage'; body.append(lage); lageZeichnen(lage);
  body.append(h3('Die Reiche im Einzelnen'));
  const box = document.createElement('div'); body.append(box); box.append(p('…', 'muted small'));
  Promise.all([db.rpc('reiche_status'), db.rpc('herrscher_info'), reichGruender === null ? db.rpc('mein_gegruendetes_reich') : Promise.resolve({ data: reichGruender })]).then(([{ data: d, error }, { data: hi }, { data: rg }]) => {
    reichGruender = rg || '';
    box.innerHTML = ''; if (error || !d) { box.append(p(esc(error?.message || 'Konnte die Reiche nicht laden.'), 'muted small')); return; }
    const hmap = Object.fromEntries((hi || []).map((h) => [h.reich, h]));
    const max = Math.max(1, ...d.reiche.map((r) => r.macht));
    for (const r of d.reiche) {
      const zeile = document.createElement('div'); zeile.className = 'reich-row' + (r.mein ? ' mein' : '');
      const tags = [r.einfluss ? r.einfluss.name : '', r.mein ? 'dein Reich' : '', r.buendnis ? 'verbündet' : '', r.rivalitaet ? 'verfeindet' : '', r.bund_gegen ? 'im Bund gegen ' + r.bund_gegen : '',
        r.herkunft === 'abtruennig' ? 'abgespalten' : '', r.herkunft === 'spieler' ? 'von einem Spieler gegründet' : ''].filter(Boolean);
      zeile.innerHTML = `<div class="reich-kopf"><span class="wk-dot" style="background:${esc(r.farbe || '#999')}"></span><b>${esc(r.name)}</b>${tags.map((t) => `<span class="reich-tag">${esc(t)}</span>`).join('')}</div>
        <div class="small">${esc(r.herrscher || '')} · Sitz: ${esc(r.sitz_name || '–')} · ${r.orte} ${r.orte === 1 ? 'Ort' : 'Orte'}${r.spielerdoerfer ? ` (${r.spielerdoerfer} Spielerdörfer)` : ''}</div>
        <div class="reich-macht" title="Macht: Bewohner und Orte"><i style="width:${Math.round((r.macht / max) * 100)}%;background:${esc(r.farbe || '#999')}"></i></div>`;
      const h = hmap[r.id];
      if (h) {
        const hb = document.createElement('div'); hb.className = 'herrscher-box small';
        hb.innerHTML = `<b>${esc(h.herrscher)}</b> – ${esc(h.worte)}${h.wesen ? `<div class="muted">${esc(h.wesen)}</div>` : ''}${h.haltung ? `<div class="herrscher-haltung">${esc(h.haltung)}.</div>` : ''}` +
          (h.hoeren ? `<p class="reich-hoeren">${esc(h.hoeren)}</p>` : '') +
          (h.taten?.length ? `<ul class="herrscher-taten">${h.taten.map((t) => `<li><span class="pi-zeit">${esc(agoText(t.at))}</span> ${esc(t.text)}</li>`).join('')}</ul>` : '<div class="muted">Hat noch keine Entscheidung getroffen.</div>');
        zeile.append(hb);
      }
      if (r.mein && r.herkunft === 'spieler' && r.ich_gruender) {
        const ek = document.createElement('div'); ek.className = 'reich-einladen'; zeile.append(ek);
        ek.append(h3('Orte in dein Reich einladen'), p('Orte wägen ab: Beziehung, Handel, Schutz, Nähe, die Freunde und Feinde deines Reichs und ihre Treue zum bisherigen Herrn. Gesandte, Besuche und Aufträge dort überzeugen sie.', 'small muted'));
        db.rpc('reich_einladen_kandidaten').then(({ data: ks }) => {
          if (!ks?.length) { ek.append(p('Gerade kein Ort in der Nähe.', 'small muted')); return; }
          const ul = document.createElement('ul'); ul.className = 'einladen-liste';
          for (const kd of ks) {
            const li = document.createElement('li');
            li.innerHTML = `<b>${esc(kd.name)}</b> <span class="small muted">${esc(kd.reich || '')}</span> <span class="einl-aussicht a-${esc(kd.aussicht.replace(' ', '-'))}">${esc(kd.aussicht)}</span>${kd.status === 'werben' ? ' <span class="reich-tag">du wirbst</span>' : kd.status === 'bedenkzeit' ? ' <span class="reich-tag">denkt nach</span>' : ''}`;
            li.append(btn('Ansehen', false, () => reichEinladungOeffnen(kd.ort))); ul.append(li);
          }
          ek.append(ul);
        });
      }
      if (!r.mein && r.id !== 'frei' && reichGruender) { const kb = btn('⚔ Krieg erklären', false, () => kriegErklaerenOeffnen(r.id)); kb.title = 'Kriegsgrund, Verbündete und Kriegsziel ansehen'; zeile.append(row(kb)); }
      if (!r.mein) {
        const k = r.wir || r.ich, kz = (x) => `${x.gehalten} von ${x.gesamt} Orten${x.sitz ? ', Sitz gehalten' : ', Sitz nicht gehalten'}`;
        if (r.wir) zeile.append(p(`Dein Reich hält: ${kz(r.wir)}${r.ich && r.ich.gehalten !== r.wir.gehalten ? ` · du selbst: ${r.ich.gehalten}` : ''}`, 'small'));
        else if (r.ich) zeile.append(p(`Du hältst: ${kz(r.ich)}`, 'small'));
        const knoepfe = document.createElement('div'); knoepfe.className = 'row';
        if (r.wir) { const b = btn(`In ${d.mein_name} eingliedern`, true, () => reichUebernehmen(r, 'eingliedern', d)); b.disabled = !r.wir.ok; knoepfe.append(b); }
        if (r.ich) { const b = btn('Eigenes Reich ausrufen', false, () => reichUebernehmen(r, 'gruenden', d)); b.disabled = !r.ich.ok; knoepfe.append(b); }
        if (k && (r.wir?.ok || r.ich?.ok)) zeile.append(knoepfe); else if (k) { zeile.append(knoepfe); zeile.append(p(`Nötig: der Sitz ${r.sitz_name} und mehr als ${Math.floor(k.gesamt / 2)} Orte – erobern über die Karte (Rechtsklick → „Erobern“).`, 'muted small')); }
      }
      box.append(zeile);
    }
  });
}
// Die politische Lage: wer mit wem verbündet oder verfeindet ist, wer im Krieg steht und warum
const LAGE_ART = { buendnis: ['Bündnis', '🤝'], rivalitaet: ['Feindschaft', '⚔'], spannung: ['Spannung', '⚡'], annaeherung: ['Annäherung', '≈'] };
async function lageZeichnen(el) {
  el.append(p('Die Lage wird zusammengetragen …', 'muted small'));
  const [{ data: d, error }, { data: fehden }] = await Promise.all([db.rpc('politische_lage'), db.rpc('fehden_aktiv')]);
  el.innerHTML = '';
  if (error || !d) { el.append(p(esc(error?.message || 'Konnte die Lage nicht laden.'), 'muted small')); return; }
  const R = Object.fromEntries(d.reiche.map((r) => [r.id, r]));
  const nm = (id) => R[id]?.name || (id === d.mein_reich ? d.mein_name : id);
  const punkt = (id) => `<span class="wk-dot" style="background:${esc(R[id]?.farbe || '#999')}"></span>`;
  const nameH = (id) => `${punkt(id)}<b>${esc(nm(id))}</b>`;
  const liste = (ids) => { const n = ids.map(nm); return n.length <= 1 ? n.join('') : n.slice(0, -1).join(', ') + ' und ' + n[n.length - 1]; };
  const bez = d.beziehungen.filter((b) => R[b.a] && R[b.b]);
  const hat = (x, y, art) => bez.some((b) => b.art === art && ((b.a === x && b.b === y) || (b.a === y && b.b === x)));
  const partner = (x, art) => bez.filter((b) => b.art === art && (b.a === x || b.b === x)).map((b) => (b.a === x ? b.b : b.a));

  const ROLLE = { herrscher: ['Mit den Augen eines Herrschers', 'Deine Gesandten und Späher berichten dir, was an den Höfen vor sich geht – auch das, was nicht ausgerufen wird.'],
    vorsteher: ['Aus deinem Amt', 'Als Dorfmeister oder Lehnsherr erfährst du, was dein Reich betrifft. Alles andere ist Gerede.'],
    buerger: ['Was man so hört', 'Du kennst, was ausgerufen wird, und was man sich auf der Straße erzählt. Wer mehr wissen will, hört sich in der Schenke um.'] }[d.rolle || 'buerger'];
  const pers = document.createElement('div'); pers.className = 'lage-pers'; pers.innerHTML = `<b>${esc(ROLLE[0])}</b><span class="small">${esc(ROLLE[1])}</span>`; el.append(pers);
  // Geschichten, die gerade laufen – je nach Rolle: Bericht mit Entscheidung, Nachricht aus dem Amt oder Gerücht
  if ((d.faeden || []).length) {
    el.append(h3({ herrscher: 'Geheime Berichte', vorsteher: 'Was in deinem Amt ankommt', buerger: 'Was man sich erzählt' }[d.rolle] || 'Was man sich erzählt'));
    for (const f of d.faeden) {
      const z = document.createElement('div'); z.className = 'lage-faden fe-' + f.ebene;
      const quelle = { bericht: 'Geheimer Bericht', amt: 'Aus dem Amt', geruecht: 'Aufgeschnappt', strasse: 'Gerede' }[f.ebene] || '';
      z.innerHTML = `<div class="lf-kopf"><span class="lf-quelle">${esc(quelle)}</span><b>${esc(f.titel)}</b>${f.status === 'fertig' ? '<span class="pi-zeit">abgeschlossen</span>' : ''}</div><p class="small">${esc(f.text || '')}</p>`;
      if (f.verlauf?.length) z.insertAdjacentHTML('beforeend', `<details class="lf-verlauf"><summary class="small">Bisher</summary>${f.verlauf.map((v) => `<p class="small muted">${esc(v.text)}</p>`).join('')}</details>`);
      if (f.spuren > 0 && f.ebene === 'bericht') z.append(p(`Deine Leute haben ${f.spuren === 1 ? 'eine Spur' : f.spuren + ' Spuren'} gefunden – das verbessert deine Aussichten.`, 'small ok'));
      if (f.unterwegs) z.append(p('Deine Leute sind unterwegs. Bald weißt du mehr.', 'small muted'));
      else if (f.optionen?.length && f.status === 'laeuft') {
        const act = document.createElement('div'); act.className = 'hw-act';
        for (const o of f.optionen) {
          const k = o.kosten ? Object.entries(o.kosten).map(([r, v]) => `${v} ${RES_NAME[r] || r}`).join(', ') : '';
          const b = btn(o.text + (o.aussicht ? ` · ${o.aussicht}` : '') + (k ? ` · kostet ${k}` : ''), o.mission, async () => {
            const { data: x, error } = await db.rpc('faden_waehlen', { p_faden: f.id, p_wahl: o.id }); toast(esc(error ? error.message : x.text), 10000); if (!error) { hinweiseCheck(); el.innerHTML = ''; lageZeichnen(el); }
          });
          act.append(b);
        }
        z.append(act);
      } else if (f.kann_nachgehen) {
        z.append(row(btn('Der Sache nachgehen', true, async () => { const { data: x, error } = await db.rpc('faden_nachgehen', { p_faden: f.id }); toast(esc(error ? error.message : x.text), 9000); if (!error) { hinweiseCheck(); el.innerHTML = ''; lageZeichnen(el); } })));
      } else if (f.ebene === 'strasse') z.append(p('In der Schenke hört man mehr darüber.', 'small muted'));
      el.append(z);
    }
  }
  el.append(h3('Die Lage im Moosland'));
  const kurz = document.createElement('ul'); kurz.className = 'lage-kurz'; el.append(kurz);
  const satz = (html, cls = '') => { const li = document.createElement('li'); if (cls) li.className = cls; li.innerHTML = html; kurz.append(li); };
  // Kriege
  for (const k of d.kriege) {
    const a = [k.a, ...(k.a_mit || [])], b = [k.b, ...(k.b_mit || [])];
    const ziel = k.ziel === 'erobern' && k.ziel_ort ? `${k.ziel_ort} erobern` : k.ziel === 'tribut' ? 'Tribut erzwingen' : k.ziel === 'ehre' ? 'Ehre und Ruhm' : '';
    satz(`<span class="lage-ic">⚔</span><b>Krieg:</b> ${esc(liste(a))} gegen ${esc(liste(b))}. ${k.erklaert_von ? `Erklärt von ${esc(k.erklaert_von)} – ` : ''}Grund: ${esc(String(k.grund || 'alter Groll').replace(/ – Ziel:.*$/, ''))}.${ziel ? ` Ziel: ${esc(ziel)}.` : ''} Stand ${k.siege_a}:${k.siege_b} nach ${k.schlachten} ${k.schlachten === 1 ? 'Schlacht' : 'Schlachten'}.${k.seite ? ` <i>Du kämpfst auf der Seite von ${esc(nm(k.seite === 'a' ? k.a : k.b))}.</i>` : ''}`, 'krieg');
  }
  if (!d.kriege.length) satz(`<span class="lage-ic">☮</span>Gerade führt kein Reich Krieg.${(fehden || []).length ? ' Aber es gibt Fehden zwischen einzelnen Orten:' : ''}`);
  // Fehden: Kämpfe zwischen zwei Orten, ein paar Tage, ohne Eroberung (auf der Karte als rote Linie mit Schwertern)
  for (const f of fehden || []) {
    const bis = new Date(f.bis).toLocaleString('de-DE', { timeZone: 'Europe/Berlin', weekday: 'short', day: 'numeric', month: 'numeric', hour: '2-digit', minute: '2-digit' });
    satz(`<span class="lage-ic">⚔</span><b>Fehde:</b> ${esc(f.a_name)} (${esc(nm(f.a_reich))}) gegen ${esc(f.b_name)} (${esc(nm(f.b_reich))}). ${esc(String(f.text || '').replace(/^Fehde zwischen [^:]+: */, 'Grund: '))} Endet spätestens ${esc(bis)} Uhr. Erobert wird dabei nichts. Auf der Karte kannst du dich einer Seite anschließen.${f.bezug ? ` <b>${esc(f.bezug)}</b>` : ''}`, f.bezug ? 'lage-mein' : '');
  }
  for (const t of d.tribute || []) if (t.an !== d.mein_reich && t.von !== d.mein_reich) satz(`<span class="lage-ic">⚖</span>Man sagt, ${esc(nm(t.von))} zahle ${esc(nm(t.an))} Tribut, um den Frieden zu halten.`);
  // Lager: Läuft ein Krieg, ordnen sich die Reiche nach seinen Seiten. Wer mit beiden Seiten verbündet ist, steht dazwischen.
  const seiteVon = new Map(), zwischen = new Map();
  const hk = d.kriege[0];
  if (hk) {
    const A = [hk.a, ...(hk.a_mit || [])], B = [hk.b, ...(hk.b_mit || [])];
    A.forEach((x) => seiteVon.set(x, 'a')); B.forEach((x) => seiteVon.set(x, 'b'));
    for (const r of d.reiche) {
      if (seiteVon.has(r.id)) continue;
      const fr = partner(r.id, 'buendnis'), zuA = fr.filter((x) => A.includes(x)), zuB = fr.filter((x) => B.includes(x));
      if (zuA.length && zuB.length) zwischen.set(r.id, [zuA[0], zuB[0]]);
      else if (zuA.length) seiteVon.set(r.id, 'a+'); else if (zuB.length) seiteVon.set(r.id, 'b+');
    }
    for (const [s0, wer] of [['a', d.kriege[0].seite === 'b' ? 'Gegenseite' : 'Eure Seite'], ['b', d.kriege[0].seite === 'b' ? 'Eure Seite' : 'Gegenseite']]) {
      const drin = d.reiche.filter((r) => seiteVon.get(r.id) === s0).map((r) => r.id), nahe = d.reiche.filter((r) => seiteVon.get(r.id) === s0 + '+').map((r) => r.id);
      satz(`<span class="lage-ic">🤝</span><b>${hk.seite ? wer : s0 === 'a' ? 'Die eine Seite' : 'Die andere Seite'}:</b> ${esc(liste(drin))}${nahe.length ? `. Verbündet, aber nicht im Krieg: ${esc(liste(nahe))}` : ''}.`);
    }
  }
  // Was nicht zum Krieg gehört: weitere Lager über Bündnisse
  const drin = new Set([...seiteVon.keys(), ...zwischen.keys()]);
  for (const r of d.reiche) {
    if (drin.has(r.id)) continue;
    const g = [r.id]; drin.add(r.id);
    for (let i = 0; i < g.length; i++) for (const x of partner(g[i], 'buendnis')) if (!drin.has(x)) { drin.add(x); g.push(x); }
    if (g.length > 1) { const feinde = [...new Set(g.flatMap((x) => partner(x, 'rivalitaet')))].filter((x) => !g.includes(x)); satz(`<span class="lage-ic">🤝</span><b>Lager:</b> ${esc(liste(g))} stehen zusammen${feinde.length ? ` – verfeindet mit ${esc(liste(feinde))}` : ''}.`); }
  }
  for (const [id, [x, y]] of zwischen) satz(`<span class="lage-ic">⚖</span><b>Zwischen den Fronten:</b> ${esc(nm(id))} ist mit ${esc(nm(x))} und mit ${esc(nm(y))} verbündet und hält sich aus dem Krieg heraus.`);
  // Für dich
  if (d.mein_reich && d.mein_reich !== 'frei') {
    const fr = partner(d.mein_reich, 'buendnis'), fe = partner(d.mein_reich, 'rivalitaet'), sp = bez.filter((b) => b.art === 'spannung' && (b.a === d.mein_reich || b.b === d.mein_reich));
    const ei = R[d.mein_reich]?.einfluss, vt = ei?.vorteile || {};
    const ein = ei ? ` Man spricht von euch als <b>${esc(ei.name)}</b>${ei.stufe ? ' – eure Orte liefern mehr ab, eure Heere wiegen schwerer, und freie Orte schauen auf euch' : ''}.` : '';
    const trib = (d.tribute || []).filter((t) => t.an === d.mein_reich).map((t) => ` ${esc(nm(t.von))} zahlt euch täglich Tribut${t.text ? ` (${esc(t.text)})` : ''}, solange Frieden herrscht.`).join('');
    const trib2 = (d.tribute || []).filter((t) => t.von === d.mein_reich).map((t) => ` Ihr zahlt ${esc(nm(t.an))} täglich Tribut${t.text ? ` (${esc(t.text)})` : ''}.`).join('');
    satz(`<span class="lage-ic">☻</span><b>Für ${esc(d.mein_name)}:</b> ${fr.length ? `verbündet mit ${esc(liste(fr))}` : 'keine Verbündeten'} · ${fe.length ? `verfeindet mit ${esc(liste(fe))}` : 'keine erklärten Feinde'}.${ein}${trib}${trib2}${sp.map((b) => ` Vorsicht: ${esc(nm(b.a === d.mein_reich ? b.b : b.a))} misstraut euch (${esc(b.grund)}).`).join('')}`, 'du');
  } else satz('<span class="lage-ic">☻</span>Dein Dorf gehört keinem Reich an. Kriege zwischen den Reichen betreffen dich nur, wenn du dich einer Seite anschließt.', 'du');

  // Wer mit wem
  el.append(h3('Wer mit wem – und warum'));
  el.append(p(d.rolle === 'herrscher' ? 'Bündnisse und Feindschaften gelten für das ganze Reich. Spannungen und Annäherungen kennst nur du – deine Gesandten haben sie bemerkt.' : d.rolle === 'vorsteher' ? 'Bündnisse und Feindschaften gelten für das ganze Reich. Die Gründe kennst du nur, wo es dein eigenes Reich betrifft.' : 'Wer mit wem verbündet oder verfeindet ist, weiß jeder. Die Gründe kennen nur die Höfe.', 'small muted'));
  const tab = document.createElement('div'); tab.className = 'lage-bez'; el.append(tab);
  for (const art of ['buendnis', 'rivalitaet', 'spannung', 'annaeherung']) {
    const rs = bez.filter((b) => b.art === art); if (!rs.length) continue;
    const kopf = document.createElement('div'); kopf.className = 'lage-bez-kopf'; kopf.textContent = `${LAGE_ART[art][1]} ${LAGE_ART[art][0]}${rs.length > 1 && art !== 'spannung' && art !== 'annaeherung' ? (art === 'buendnis' ? 'se' : 'en') : ''}`; tab.append(kopf);
    for (const b of rs) {
      const z = document.createElement('div'); z.className = 'lage-zeile lz-' + art + (b.a === d.mein_reich || b.b === d.mein_reich ? ' mein' : '');
      z.innerHTML = `<div class="lz-paar">${nameH(b.a)}<span class="lz-ic">${LAGE_ART[art][1]}</span>${nameH(b.b)}</div><div class="small lz-grund">${b.grund ? esc(b.grund) : '<i>Gründe unbekannt</i>'}${b.gegen ? ` · gerichtet gegen ${esc(b.gegen)}` : ''} <span class="pi-zeit">seit ${esc(agoText(b.seit))}</span></div>`;
      tab.append(z);
    }
  }
  // Herrscher in einem Satz
  const hs = d.reiche;
  if (hs.length) {
    el.append(h3('Wer regiert'));
    el.append(p('Je mehr Orte zu einem Reich gehören, desto höher steigt es im Rang – vom Bund über Herrschaft und Fürstentum bis zum Königreich.' + (d.rolle === 'herrscher' ? ' Was deine Gesandten über die Herrscher sagen, steht dahinter.' : ''), 'small muted'));
    const ul = document.createElement('ul'); ul.className = 'lage-herrscher'; el.append(ul);
    for (const r of hs) { const li = document.createElement('li'); li.innerHTML = `${nameH(r.id)}${r.einfluss ? `<span class="reich-tag rang-${r.einfluss.stufe}">${esc(r.einfluss.name)}</span>` : ''} <span class="small">– ${esc(r.herrscher)} in ${esc(r.sitz_name || '?')}${r.wesen ? `: ${esc(r.wesen)}` : ''}</span>`; ul.append(li); }
  }
  // Was zuletzt geschah
  el.append(h3('Was zuletzt geschah'));
  if (!d.meldungen.length) el.append(p('In den letzten drei Wochen ist politisch nichts Großes geschehen.', 'muted small'));
  else {
    const ul = document.createElement('ul'); ul.className = 'post-liste lage-meld'; el.append(ul);
    const ic = { krieg: '⚔', frieden: '☮', buendnis: '🤝', intrige: '🗝', herrscher: '♛', reich: '⚑', aufstand: '🔥' };
    // Beitritte zu einem Reich zusammenfassen, doppelte Titel weglassen
    const meld = [];
    for (const m of d.meldungen) {
      const bt = m.art === 'reich' && /^(.+) tritt (.+) bei$/.exec(m.titel || '');
      const vor = meld[meld.length - 1];
      if (bt && vor?.beitritt === bt[2]) { vor.orte.push(bt[1]); continue; }
      meld.push(bt ? { ...m, beitritt: bt[2], orte: [bt[1]] } : m);
    }
    for (const m of meld) {
      if (m.beitritt && m.orte.length > 1) { m.titel = `${m.beitritt} wächst um ${m.orte.length} Orte`; m.text = `Neu dabei: ${liste(m.orte)}.`; }
      if (m.text === m.titel) m.text = '';
      if (m.quelle === 'gerede') { m.titel = 'Man erzählt sich …'; m.text = m.geruecht; m.geruecht = null; }
      const li = document.createElement('li'); li.className = 'post-item q-' + (m.quelle || 'bekanntmachung');
      li.innerHTML = `<div class="pi-kopf"><b>${m.quelle === 'gerede' ? '🗨' : ic[m.art] || '•'} ${esc(m.titel)}</b>${m.quelle && m.quelle !== 'bekanntmachung' ? `<span class="lf-quelle">${m.quelle === 'bericht' ? 'Bericht' : 'Gerede'}</span>` : ''}<span class="pi-zeit">${esc(agoText(m.at))}</span></div>${m.text ? `<div class="pi-kurz small">${esc(m.text)}</div>` : ''}${m.geruecht ? `<div class="small lz-geruecht">Gerücht: ${esc(m.geruecht)}</div>` : ''}`;
      ul.append(li);
    }
  }
}
let handelCache = null; // kurz gemerkter Handelsstand fürs Kontextmenü
let reichGruender = null; // Reich, das der Spieler selbst gegründet hat ('' = keins)
// Krieg erklären: Kriegsgrund wählen, sehen, wer mitzieht, Kriegsziel festlegen
async function kriegErklaerenOeffnen(reichId) {
  const { box, close } = amtOverlay(); box.classList.add('krieg-erkl');
  box.append(p('…', 'small muted'));
  const { data: i, error } = await db.rpc('krieg_erklaeren_info', { p_reich: reichId });
  box.innerHTML = '';
  if (error || !i) { box.append(p(esc(error?.message || 'Konnte nicht laden.'), 'small')); box.append(row(btn('Schließen', false, close))); return; }
  box.insertAdjacentHTML('beforeend', `<span class="amt-label">${esc(i.mein_name || 'Dein Reich')}</span><h2>⚔ Krieg gegen ${esc(i.reich_name)}</h2>`);
  if (!i.ok) { box.append(p(esc(i.sperre || 'Das geht gerade nicht.'), 'small')); box.append(row(btn('Schließen', false, close))); return; }
  let grund = i.gruende[0]?.id, ziel = 'erobern', zielOrt = i.ziele_orte[0]?.id || null;
  if (!i.ziele_orte.length) ziel = 'tribut';
  const wahl = (titel, opts, akt, set) => {
    box.append(h3(titel)); const ul = document.createElement('div'); ul.className = 'krieg-wahl'; box.append(ul);
    const male = () => { ul.innerHTML = ''; for (const o of opts) { const b = document.createElement('button'); b.type = 'button'; b.className = 'krieg-opt' + (o.id === akt() ? ' an' : ''); b.disabled = !!o.aus; b.innerHTML = `<b>${esc(o.name)}</b>${o.text ? `<span class="small">${esc(o.text)}</span>` : ''}`; b.onclick = () => { set(o.id); male(); }; ul.append(b); } };
    male();
  };
  wahl('Kriegsgrund', i.gruende.map((g) => ({ id: g.id, name: { treue: 'Bündnistreue', feind: 'Offene Feindschaft', ueberfall: 'Rache für einen Überfall', rivalitaet: 'Alte Feindschaft' }[g.id] || g.id, text: g.text.replace(/^Bündnistreue: /, '') })), () => grund, (v) => { grund = v; });
  box.append(h3('Wer zieht mit?'));
  const seite = (titel, l) => `<div class="krieg-seite"><b>${esc(titel)}</b><ul>${l.length ? l.map((m) => `<li class="${m.kommt ? 'ja' : 'nein'}">${m.kommt ? '⚔' : '–'} ${esc(m.name)} <span class="small muted">${esc(m.warum)}</span></li>`).join('') : '<li class="nein small muted">niemand</li>'}</ul></div>`;
  box.insertAdjacentHTML('beforeend', `<div class="krieg-seiten">${seite('Deine Seite: ' + i.mein_name, i.mit)}${seite('Gegenseite: ' + i.reich_name, i.gegner_mit)}</div>
    <p class="small">Macht ungefähr: <b>${i.macht.wir}</b> gegen <b>${i.macht.sie}</b>. Gekämpft wird in Schlachten um einzelne Orte – wer drei gewinnt, gewinnt den Krieg (spätestens nach 14 Tagen oder fünf Schlachten). Deine eigenen Kämpfe zählen mit.</p>`);
  const zielBox = document.createElement('div');
  wahl('Kriegsziel', [
    { id: 'erobern', name: 'Einen Ort erobern', text: 'Siegt deine Seite, wird der gewählte Ort dein Lehen.', aus: !i.ziele_orte.length },
    { id: 'tribut', name: 'Tribut erzwingen', text: 'Siegt deine Seite, zahlt der Gegner 120 Holz, 80 Stein, 25 Waren und 150 Nahrung an dein Dorf.' },
    { id: 'ehre', name: 'Ehre und Rache', text: 'Siegt deine Seite: +20 Ansehen und viel Ruhm.' }], () => ziel, (v) => { ziel = v; zielMalen(); });
  box.append(zielBox);
  const zielMalen = () => {
    zielBox.innerHTML = ''; if (ziel !== 'erobern') return;
    const sel = document.createElement('select'); sel.className = 'krieg-ort';
    for (const o of i.ziele_orte) { const op = document.createElement('option'); op.value = o.id; op.textContent = `${o.name} (${o.art === 'burg' ? 'Burg' : o.art === 'kloster' ? 'Kloster' : 'Dorf'}, ${o.min} Min.)`; if (o.id === zielOrt) op.selected = true; sel.append(op); }
    sel.onchange = () => { zielOrt = sel.value; }; zielBox.append(p('Welchen Ort?', 'small'), sel);
  };
  zielMalen();
  box.append(p('Verlierst du, kostet es Ansehen und dein Dorf zahlt Tribut. Ein Krieg lässt sich nicht zurücknehmen.', 'small muted'));
  box.append(row(btn('Krieg erklären', true, async () => {
    if (!await bestaetige({ titel: `Krieg gegen ${i.reich_name}?`, text: 'Die Kriegserklärung ist endgültig. Alle im Moosland werden davon hören.', ja: 'Ja, Krieg' })) return;
    const { data: r, error: e2 } = await db.rpc('krieg_erklaeren', { p_reich: reichId, p_grund: grund, p_ziel: ziel, p_ziel_ort: ziel === 'erobern' ? zielOrt : null });
    if (e2) { toast(esc(e2.message), 8000); return; }
    close(); toast(esc(r.text), 12000); if (active === 'diplomatie') renderPanel('diplomatie');
  }), btn('Abbrechen', false, close)));
}
// Ort ins eigene Reich einladen: Abwägung zeigen, überzeugen, Einladung aussprechen
async function reichEinladungOeffnen(ortId) {
  const { box, close } = amtOverlay(); box.classList.add('reich-einl');
  const rpc = async (n, a) => { const { data, error } = await db.rpc(n, a); if (error) { toast(esc(error.message), 8000); return null; } return data || true; };
  const neu = async () => {
    const { data: i, error } = await db.rpc('reich_einladung_info', { p_ort: ortId });
    box.innerHTML = ''; if (error || !i) { box.append(p(esc(error?.message || 'Konnte nicht laden.'), 'small')); box.append(row(btn('Schließen', false, close))); return; }
    box.insertAdjacentHTML('beforeend', `<span class="amt-label">${esc(i.reich_name || 'Dein Reich')}</span><h2>${esc(i.ort_name)} einladen</h2><p class="small">Gehört jetzt zu: ${esc(i.jetzt_reich || '–')}${i.spielerdorf ? ' · ein Spielerdorf – dessen Dorfmeister entscheidet selbst' : ''}</p>`);
    if (!i.ok) { box.append(p(esc(i.grund), 'small')); box.append(row(btn('Schließen', false, close))); return; }
    const a = i.abwaegung, e = i.einladung && ['werben', 'bedenkzeit'].includes(i.einladung.status) ? i.einladung : null;
    if (i.questort) box.append(p(`Ein Questort ohne eigenes Dorf. Im Reich bringt er: +15 Macht für dein Reich, +1 Ruhm für jedes Abenteuer dort, und die besondere Tat dieses Ortes kannst du alle 3 statt alle 7 Tage tun.${i.vertraut ? ' Man kennt dich hier schon gut – lädst du ein, entscheiden sie sofort.' : ` Kennt man dich hier (ab 3 Abenteuern oder Taten an diesem Ort, bisher ${i.erledigt}), entscheiden sie ohne Bedenkzeit.`}`, 'small'));
    box.append(h3('So wägt man dort ab'));
    const ul = document.createElement('ul'); ul.className = 'einl-faktoren';
    for (const fk of a.faktoren) { const li = document.createElement('li'); li.className = fk.pp > 0 ? 'plus' : fk.pp < 0 ? 'minus' : 'null'; li.textContent = `${fk.pp > 0 ? '+' : ''}${fk.pp} · ${fk.text}`; ul.append(li); }
    box.append(ul);
    const pr = Math.max(0, Math.min(100, Math.round(((a.summe + 40) / 100) * 100))), sw = Math.round(((a.schwelle + 40) / 100) * 100);
    box.insertAdjacentHTML('beforeend', `<div class="einl-bar"><i style="width:${pr}%"></i><b style="left:${sw}%"></b></div><p class="small">Zusammen <b>${a.summe}</b> Punkte – nötig sind etwa ${a.schwelle}. Aussicht: <b>${esc(a.aussicht)}</b>. Ganz sicher ist es nie: Beim Rat spielt auch die Stimmung des Tages mit.</p>`);
    if (!e) {
      const alt = i.einladung;
      if (alt?.status === 'abgelehnt' && alt.nochmal_ab && Date.parse(alt.nochmal_ab) > Date.now()) box.append(p(`Zuletzt abgelehnt. Wieder fragen ab ${new Date(alt.nochmal_ab).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' })} Uhr.`, 'small'));
      else box.append(row(btn('Um diesen Ort werben', true, async () => { const r = await rpc('reich_werben', { p_ort: ortId, p_art: 'start' }); if (r) { toast(esc(r.text), 7000); neu(); } })));
    } else if (e.status === 'bedenkzeit') {
      box.append(p(`Die Einladung ist ausgesprochen. ${i.spielerdorf ? 'Der Dorfmeister entscheidet' : 'Der Rat berät sich'} – Antwort spätestens ${new Date(e.antwort_ab).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' })} Uhr.`, 'small'));
    } else {
      box.append(h3(`Überzeugen · ${e.ueberzeugung} Punkte (höchstens 40 zählen)`));
      const w = i.werben || {}, lager = w.lager || {}, bed = w.bedarf || { res: [], gruende: [] }, mab = e.mission_ab || {}, laufend = e.missionen || [];
      const tun = async (art) => { const r = await rpc('reich_werben', { p_ort: ortId, p_art: art }); if (r) { toast(esc(r.text), 8000); neu(); } };
      if (bed.gruende?.length) box.append(ph(`<b>Was ${esc(i.ort_name)} gerade braucht:</b> ${bed.gruende.map(esc).join(' · ')}`, 'small einl-bedarf'));
      // Geschenke (einmal am Tag)
      box.append(ph(e.gesandt_heute ? '🎁 Geschenke: Heute ist schon eines unterwegs – morgen wieder.' : '🎁 <b>Ein Geschenk schicken</b> (eines am Tag) – was gebraucht wird, zählt mehr:', 'small'));
      const GES = [['holz', 40, 4], ['stein', 30, 4], ['nahrung', 50, 4], ['waren', 10, 5]];
      const gr = document.createElement('div'); gr.className = 'einl-knoepfe';
      for (const [k, m, pp] of GES) {
        const plus = pp + (bed.res?.includes(k) ? 3 : 0), fehlt = (lager[k] || 0) < m;
        const b = btn(`${RES_ICON[k]} ${m} ${RES_NAME[k]} · +${plus}${bed.res?.includes(k) ? ' ★' : ''}`, bed.res?.includes(k), () => tun('geschenk_' + k));
        b.disabled = e.gesandt_heute || fehlt; if (fehlt) b.title = `Dein Lager hat nur ${lager[k] || 0}`; gr.append(b);
      }
      box.append(gr);
      // Missionen (brauchen Zeit, wirken bei Rückkehr)
      box.append(ph('🧭 <b>Missionen</b> – deine Leute sind eine Weile unterwegs, die Überzeugung zählt bei ihrer Rückkehr:', 'small'));
      const zeitK = (t) => new Date(t).toLocaleString('de-DE', { weekday: 'short', hour: '2-digit', minute: '2-digit' });
      const MIS = [
        ['bauhilfe', `🔨 Beim Bau helfen${bed.vorhaben ? ` (${bed.vorhaben})` : ''}`, '25 Holz, 15 Stein · 6 Std.', 7, !bed.vorhaben ? `${i.ort_name} baut gerade nichts` : (lager.holz || 0) < 25 || (lager.stein || 0) < 15 ? 'Zu wenig Holz oder Stein' : null],
        ['handwerker', `🪚 Handwerker schicken${w.handwerker ? ` – ${w.handwerker}` : ''}`, '10 Holz · 12 Std.', bed.vorhaben ? 8 : 6, !w.handwerker ? 'Niemand im Dorf versteht ein Bauhandwerk' : (lager.holz || 0) < 10 ? 'Zu wenig Holz' : null],
        ['heiler', `🌿 Heiler schicken${w.heiler ? ` – ${w.heiler}` : ''}`, '10 Nahrung · 6 Std.', bed.krise ? 10 : 6, !w.heiler ? 'Niemand im Dorf kann heilen' : (lager.nahrung || 0) < 10 ? 'Zu wenig Nahrung' : null],
        ['patrouille', '🛡 Bewaffnete auf Wache schicken', '20 Nahrung · 8 Std.', 7, (lager.nahrung || 0) < 20 ? 'Zu wenig Nahrung' : null],
        ['fest', '🍺 Ein Fest ausrichten', '40 Nahrung, 5 Waren · 4 Std.', 8, (lager.nahrung || 0) < 40 || (lager.waren || 0) < 5 ? 'Zu wenig Nahrung oder Waren' : null],
        ['schlichten', '⚖ Einen Streit schlichten', 'nur vor Ort · sofort, mit Glück', '2–8', !w.hier ? `Nur, wenn du in ${i.ort_name} bist` : null],
      ];
      const ml = document.createElement('div'); ml.className = 'einl-missionen';
      for (const [art, name, kosten, pp, sperre] of MIS) {
        const lauf = laufend.find((m) => m.art === art), ab = mab[art] && Date.parse(mab[art]) > Date.now() ? mab[art] : null;
        const z = document.createElement('div'); z.className = 'einl-mission' + (lauf ? ' laeuft' : '');
        const info = lauf ? `unterwegs – zurück ${zeitK(lauf.bis)} Uhr` : ab ? `wieder ab ${zeitK(ab)} Uhr` : sperre || kosten;
        z.innerHTML = `<div><b>${esc(name)}</b><span class="small muted">${esc(info)}</span></div>`;
        const b = btn(`+${pp}`, false, () => tun(art)); b.disabled = !!(lauf || ab || sperre); b.title = kosten; z.append(b); ml.append(z);
      }
      box.append(ml);
      const bs = btn(e.besuch_heute ? 'Heute schon dort gewesen' : i.hier ? '💬 Mit den Leuten sprechen · +4' : '💬 Mit den Leuten sprechen (nur vor Ort) · +4', false, () => tun('besuch')); bs.disabled = e.besuch_heute || !i.hier;
      box.append(row(bs));
      box.append(p(i.questort ? `Taten vor Ort: Jede besondere Tat in ${i.ort_name} bringt +6 Überzeugung, jedes Abenteuer, das hierher führt, +8.` : i.auftraege > 0 ? `Aufträge: In ${i.ort_name} warten ${i.auftraege} Aufträge auf dich. Jeder erledigte Auftrag dort bringt +8 Überzeugung – schau vor Ort am Brett.` : `Aufträge: Jedes Abenteuer, das du in ${i.ort_name} annimmst und bestehst, bringt +8 Überzeugung.`, 'small'));
      box.append(h3('Die Einladung aussprechen'), p(i.spielerdorf ? 'Der Dorfmeister bekommt drei Tage Zeit zu entscheiden.' : i.vertraut ? 'Man kennt dich hier – sie entscheiden sofort.' : 'Der Rat berät drei Stunden. Lehnt er ab, kannst du nach zwei Tagen wieder fragen – ein Teil der Überzeugung bleibt.', 'small muted'));
      box.append(row(btn('Einladen', true, async () => { if (!(await bestaetige({ titel: `${i.ort_name} einladen?`, text: `Aussicht: ${a.aussicht} (${a.summe} von etwa ${a.schwelle} Punkten).`, ja: 'Einladen' }))) return; const r = await rpc('reich_werben', { p_ort: ortId, p_art: 'fragen' }); if (r) { toast(esc(r.text), 8000); neu(); } }),
        btn('Werben aufgeben', false, async () => { const r = await rpc('reich_werben', { p_ort: ortId, p_art: 'aufgeben' }); if (r) neu(); })));
    }
    if (i.einladung?.log?.length) { const d = document.createElement('details'); d.innerHTML = `<summary class="small">Bisher geschehen</summary><ul class="small">${i.einladung.log.slice().reverse().map((x) => `<li>${esc(x.text)}</li>`).join('')}</ul>`; box.append(d); }
    box.append(row(btn('Schließen', false, close)));
  };
  neu();
}
async function reichUebernehmen(r, modus, d) {
  let name = null, heim = false;
  if (modus === 'gruenden') {
    const ov = document.createElement('div'); ov.className = 'amt-overlay ui auf';
    const box = document.createElement('div'); box.className = 'amt-rolle auf'; ov.append(box); document.body.append(ov);
    box.append(h3('Ein eigenes Reich ausrufen'), p(`Die Orte von ${r.name} schwören dir die Treue. Wie soll dein Reich heißen?`, 'small'));
    const inp = document.createElement('input'); inp.type = 'text'; inp.maxLength = 40; inp.placeholder = 'z. B. Herzogtum Tannenwacht'; inp.className = 'reich-name';
    const cb = document.createElement('label'); cb.className = 'small'; cb.innerHTML = `<input type="checkbox"> Mein eigenes Dorf tritt dem neuen Reich bei (und verlässt ${esc(d.mein_name || 'sein Reich')})`;
    box.append(inp, cb);
    const ok = await new Promise((res) => { box.append(row(btn('Ausrufen', true, () => res(true)), btn('Abbrechen', false, () => res(false)))); ov.onclick = (e) => { if (e.target === ov) res(false); }; setTimeout(() => inp.focus(), 50); });
    name = inp.value.trim(); heim = cb.querySelector('input').checked; ov.remove();
    if (!ok) return;
  } else if (!(await bestaetige({ titel: `${r.name} eingliedern?`, text: `Alle Orte von ${r.name} gehören danach zu ${d.mein_name}. ${r.herrscher} wird abgesetzt, das Reich verschwindet von der Karte.`, ja: 'Eingliedern' }))) return;
  const { data, error } = await db.rpc('reich_uebernehmen', { p_reich: r.id, p_modus: modus, p_name: name, p_heim: heim });
  if (error) { toast(esc(error.message), 8000); return; }
  toast(`<b>${esc(data.text)}</b>`, 10000); if (weltkarte) weltkarte.reicheNeu = true;
  const b = document.querySelector('.dipl-tabs [data-r="reiche"]'); b?.click();
}
async function eroberungPlanen(o) {
  const { data: info } = await db.rpc('erobern_info', { p_ziel: o.id });
  if (!info) return;
  const haken = info.ok && !info.befreien ? await geraetHaken() : null;
  if (!info.ok) { const ruhmFehlt = (info.bedingungen || []).some((b) => !b.ok && b.text.startsWith('Ruhm')); toast(`<b>${esc(o.name)} erobern?</b><br>${(info.bedingungen || []).map((b) => `${b.ok ? (b.warn ? '⚠' : '✓') : '✗'} ${esc(b.text)}`).join('<br>') || esc(info.grund || '')}${ruhmFehlt ? '<br><span class="small">Ruhm bekommst du für gewonnene Schlachten, Bewaffnete in fremden Kämpfen, Kriegsenden und Gildenaufträge. Deinen Stand siehst du unter <b>Charakter</b>.</span>' : ''}`, 14000); return; }
  if (!(await bestaetige({ titel: info.befreien ? `${o.name} befreien?` : `${o.name} erobern?`, text: info.befreien ? info.text + ' Siegt ihr, ist euer Dorf wieder frei.' : `Eine Belagerung mit dem Ziel, ${o.name} zu erobern. Beide Seiten haben 12 Stunden zur Vorbereitung. Siegt ihr, wird ${o.name} dein Nebendorf – mit Statthalter, Abgaben und Unruhe.${info.ungerecht ? ` Achtung: Zwischen euch gibt es keine echte Feindschaft. Das ist erlaubt, kostet dich aber deutlich Ansehen, und ${o.name} sowie die Nachbarn werden dir das lange übelnehmen.` : ''}`, ja: info.befreien ? 'Erheben' : 'Feldzug beginnen', extra: haken }))) return;
  const { data, error } = await db.rpc('schlacht_angriff_mit', { p_ziel: o.id, p_erobern: true, p_geraet: !!haken?.querySelector('input')?.checked });
  if (error) { toast(esc(error.message)); return; }
  toast(esc(data.text), 8000); await schlachtCheck(); showSchlacht(data.id);
}

// ───────── Startregion (neue Spieler gründen ihr Dorf in einer von fünf Gegenden) ─────────
async function startregionAnbieten() {
  const { data: s } = await db.rpc('startregion_info');
  if (!s?.darf || document.querySelector('.sr-overlay')) return;
  const ov = document.createElement('div'); ov.className = 'amt-overlay ui sr-overlay';
  const box = document.createElement('div'); box.className = 'amt-rolle sr-box'; ov.append(box);
  box.append(h3('Wo soll euer Dorf entstehen?'));
  box.append(p('Eure Karren sind gepackt. Jede Gegend beginnt mit einer eigenen kleinen Geschichte. Umziehen kannst du später trotzdem.', 'small muted'));
  const msg = p('', 'small error'), alle = () => ov.querySelectorAll('button');
  for (const r of s.regionen || []) {
    const k = document.createElement('div'); k.className = 'sr-karte'; k.style.setProperty('--sr', r.farbe || '#c8a050');
    k.innerHTML = `<b>${esc(r.name)}</b><span class="small muted">${esc(r.herrscher || '')}${r.wappen ? ' · ' + esc(r.wappen) : ''}</span><p class="small">${esc(r.text || '')}</p><span class="small ${r.frei ? 'muted' : 'fh-warn'}">${r.frei ? `Noch ${r.frei} ${r.frei === 1 ? 'Platz' : 'Plätze'} frei` : 'Gerade kein Platz frei'}</span>`;
    const b = btn('Hier siedeln', true, async () => {
      alle().forEach((x) => { x.disabled = true; });
      const { data: w, error } = await db.rpc('startregion_waehlen', { p_reich: r.reich });
      if (error) { msg.textContent = error.message; alle().forEach((x) => { x.disabled = false; }); return; }
      ov.remove(); toast(`<b>${esc(w.text)}</b>`, 8000);
      const { data: v } = await db.rpc('get_my_village'); village = Array.isArray(v) ? v[0] : v; if (village && scene) scene.setLand(landFor(village));
      loadVillageState();
      const { data: q, error: qe } = await db.rpc('quest_start', { p_quest: w.quest, p_begleiter: [] });
      if (!qe && q?.ok) setTimeout(() => launchQuest(q.view), 1800);
    });
    b.disabled = !r.frei; k.append(b); box.append(k);
  }
  const frei = [...box.querySelectorAll('.sr-karte button:not(:disabled)')];
  if (frei.length > 1) box.append(row(btn('Mir ist jede recht, überrasch mich', false, () => frei[Math.floor(Math.random() * frei.length)].click())));
  box.append(msg);
  document.body.append(ov); requestAnimationFrame(() => ov.classList.add('auf'));
}

// ───────── Hinweise (im Tagebuch unter „Zu tun“) ─────────
let hinweise = [];
const HW_TYP = { entscheide: ['Entscheide mit', '⚑'], loese: ['Löse', '⚠'], info: ['Zur Info', 'ℹ'] };
async function hinweiseCheck() {
  const { data } = await db.rpc('hinweise_status'); hinweise = Array.isArray(data) ? data : [];
  postZaehlerSetzen();
  if (active === 'quest' && !$('panel').hidden && postReiter === 'todo') renderPanel('quest');
}
// eine Zeile „Zu tun“ – nachher(): neu zeichnen, wenn sie erledigt ist
function hinweisZeile(h, nachher) {
  const r = document.createElement('li'); r.className = 'hw-row hw-' + h.typ;
  const [tn, ti] = HW_TYP[h.typ] || HW_TYP.info;
  r.innerHTML = `<div class="hw-kopf"><span class="hw-typ">${ti} ${tn}</span><span class="pi-zeit">${esc(agoText(h.erstellt))}</span></div><b>${esc(h.titel)}</b><p class="small">${esc(h.text || '')}</p>`;
  const act = document.createElement('div'); act.className = 'hw-act';
  const weg = () => { hinweise = hinweise.filter((x) => x.id !== h.id); postZaehlerSetzen(); nachher?.(); };
  const fertig = async () => { await db.rpc('hinweis_erledigt', { p_id: h.id }); weg(); };
  // Veraltete Hinweise: ist der Kampf vorbei, verschwindet der Hinweis statt ins Leere zu führen
  if (h.ref?.schlacht) act.append(btn('Zur Schlacht', true, async () => { const liste = await schlachtLaden(); if (liste.some((x) => x.id === h.ref.schlacht)) showSchlacht(h.ref.schlacht); else { toast('Dieser Kampf ist vorbei.'); fertig(); } }));
  if (h.ref?.handel && h.typ === 'entscheide') for (const ja of [true, false]) act.append(btn(ja ? 'Abkommen annehmen' : 'Ablehnen', ja, async () => { const { data: x, error } = await db.rpc('handel_antwort', { p_id: h.ref.handel, p_ja: ja }); toast(esc(error ? error.message : x.text), 7000); fertig(); }));
  else if (h.ref?.handel || h.ref?.schuld) act.append(btn('Zum Handel', true, () => { diplReiter = 'handel'; openMenu('diplomatie'); }));
  if (h.ref?.gilde_angebot || h.ref?.gilde_geheim) act.append(btn('Zur Gilde', true, () => openMenu('gilde')));
  if (h.ref?.quest_gefaehrte) for (const ja of [true, false]) act.append(btn(ja ? 'Mitkommen' : 'Diesmal nicht', ja, async () => { const { data: x, error } = await db.rpc('quest_gefaehrte_antwort', { p_id: h.ref.quest_gefaehrte, p_ja: ja }); toast(esc(error ? error.message : x.text), 7000); fertig(); }));
  if (h.ref?.herrscher) for (const [k, t] of h.ref.optionen || []) act.append(btn(t, k === 'ja', async () => { const { data: x, error } = await db.rpc('herrscher_antwort', { p_id: Number(h.ref.herrscher), p_wahl: k }); toast(esc(error ? error.message : x.text), 9000); await hinweiseCheck(); weg(); postZaehler(); loadVillageState?.(); }));
  if (h.ref?.story_wahl) for (const [k, t] of h.ref.optionen || []) act.append(btn(t, true, async () => { const { data: x, error } = await db.rpc('story_waehlen', { p_kapitel: Number(h.ref.story_wahl), p_wahl: k }); toast(esc(error ? error.message : x.text), 8000); await hinweiseCheck(); weg(); postZaehler(); }));
  if (h.ref?.fehde_start) act.append(btn('Zur Karte', true, () => openMenu('karte')));
  if (h.ref?.lehen_anliegen && h.typ === 'entscheide') for (const [k, t] of h.ref.optionen || []) act.append(btn(t, k === 0, async () => { const { data: x, error } = await db.rpc('lehen_anliegen_antwort', { p_id: Number(h.ref.lehen_anliegen), p_wahl: k }); toast(esc(error ? error.message : x.text), 9000); if (!error) { await hinweiseCheck(); weg(); } }));
  if (h.ref?.lehen_anliegen || h.ref?.lehen_ergebnis) act.append(btn('Zu den Lehen', false, () => { lehenBekannt = true; dorfReiter = 'lehen'; openMenu('dorf'); }));
  if (h.ref?.nebendorf || h.ref?.unruhe) act.append(btn('Zur Herrschaft', true, () => { diplReiter = 'herrschaft'; openMenu('diplomatie'); }));
  if (h.ref?.reich_einladung && h.typ === 'entscheide') for (const ja of [true, false]) act.append(btn(ja ? 'Beitreten' : 'Ablehnen', ja, async () => { const { data: x, error } = await db.rpc('reich_einladung_antwort', { p_id: Number(h.ref.reich_einladung), p_ja: ja }); toast(esc(error ? error.message : x.text), 9000); await fertig(); if (weltkarte) weltkarte.reicheNeu = true; }));
  if (h.ref?.friedensbitte && h.typ === 'entscheide') for (const [k, t] of h.ref.optionen || [['ja', 'Frieden annehmen'], ['nein', 'Weiterkämpfen']]) act.append(btn(t, k === 'ja', async () => { const { data: x, error } = await db.rpc('friedensbitte_antwort', { p_id: Number(h.ref.friedensbitte), p_ja: k === 'ja' }); toast(esc(error ? error.message : x.text), 10000); await hinweiseCheck(); weg(); if (weltkarte) weltkarte.reicheNeu = true; }));
  if (h.ref?.faden && h.typ === 'entscheide') for (const [k, t] of h.ref.optionen || []) act.append(btn(t, k !== 'abwarten' && k !== 'ablehnen', async () => { const { data: x, error } = await db.rpc('faden_waehlen', { p_faden: Number(h.ref.faden), p_wahl: k }); toast(esc(error ? error.message : x.text), 10000); if (!error) { await hinweiseCheck(); weg(); } }));
  if (h.ref?.faden_spur) act.append(btn('Der Sache nachgehen', true, async () => { const { data: x, error } = await db.rpc('faden_nachgehen', { p_faden: Number(h.ref.faden_spur) }); toast(esc(error ? error.message : x.text), 9000); if (!error) { await hinweiseCheck(); weg(); } }));
  if (h.ref?.umzug) for (const ja of [true, false]) act.append(btn(ja ? 'Aufnehmen' : 'Ablehnen', ja, async () => { const { data: x, error } = await db.rpc('umzug_entscheiden_taube', { p_id: h.ref.umzug, p_ja: ja }); toast(esc(error ? error.message : x.text), 6000); fertig(); }));
  act.append(btn(h.typ === 'info' ? 'Erledigt' : 'Ausblenden', false, fertig));
  r.append(act); return r;
}
function renderZuTun(inhalt, neuZeichnen) {
  if (laufend.size) {
    const ul = document.createElement('ul'); ul.className = 'post-liste hw-liste'; inhalt.append(ul);
    const t = document.createElement('li'); t.className = 'post-akt'; t.textContent = 'Läuft gerade'; ul.append(t);
    for (const [id, l] of laufend) {
      const li = document.createElement('li'); li.className = 'hw-row hw-laeuft';
      li.innerHTML = `<div class="hw-kopf"><span class="hw-typ">${esc(l.label || '')}</span>${l.el.hidden ? '<span class="pi-zeit">oben ausgeblendet</span>' : ''}</div><b>${esc(l.titel || '')}</b>${l.text ? `<p class="small">${esc(l.text)}</p>` : ''}`;
      const act = document.createElement('div'); act.className = 'hw-act';
      act.append(btn('Öffnen', true, () => l.auf?.()));
      if (l.el.hidden) act.append(btn('Oben wieder anzeigen', false, () => { hudZeigen(id); neuZeichnen(); }));
      li.append(act); ul.append(li);
    }
  }
  const intro = p('Was gerade auf dich wartet: Entscheidungen, Dinge zum Lösen und Wichtiges zur Info. Erledigtes verschwindet von hier – die Geschichte dazu bleibt in den anderen Reitern.', 'small post-intro'); inhalt.append(intro);
  if (!hinweise.length) { inhalt.append(p('Gerade gibt es nichts, worum du dich kümmern müsstest.', 'muted small')); return; }
  const ordnung = { entscheide: 0, loese: 1, info: 2 };
  const liste = [...hinweise].sort((a, b) => (ordnung[a.typ] ?? 3) - (ordnung[b.typ] ?? 3) || String(b.erstellt).localeCompare(String(a.erstellt)));
  const infos = liste.filter((h) => h.typ === 'info');
  if (infos.length > 1) inhalt.append(row(btn(`Alle ${infos.length} Infos als erledigt markieren`, false, async () => { await Promise.all(infos.map((h) => db.rpc('hinweis_erledigt', { p_id: h.id }))); await hinweiseCheck(); neuZeichnen(); })));
  let gruppe = null; const ul = document.createElement('ul'); ul.className = 'post-liste hw-liste'; inhalt.append(ul);
  for (const h of liste) {
    if (h.typ !== gruppe) { gruppe = h.typ; const t = document.createElement('li'); t.className = 'post-akt'; t.textContent = { entscheide: 'Du entscheidest', loese: 'Zu lösen', info: 'Zur Info' }[h.typ] || ''; ul.append(t); }
    ul.append(hinweisZeile(h, neuZeichnen));
  }
}

// ───────── Gilde ─────────
const ZEICHEN = { feder: ['Schwarze Feder', '✒'], dolch: ['Gekreuzte Dolche', '⚔'], auge: ['Offenes Auge', '◉'], rabe: ['Rabe', '♠'], mond: ['Mondsichel', '☾'], wolf: ['Wolfskopf', '▼'] };
const GFARBEN = ['#1e1e28', '#5a1a1a', '#1a3a2a', '#2a2a5a', '#5a4a1a', '#4a1a4a'];
const RANG = { gildenmeister: 'Gildenmeister', meister: 'Meister', klinge: 'Klinge', anwaerter: 'Anwärter' };
const FERT = { kampf: 'Kampf', schleichen: 'Schleichen', gift: 'Gift', ueberzeugen: 'Überzeugen', spuren: 'Spuren' };
const RUF_STUFEN = [0, 15, 40, 80, 140];
function siegel(z, farbe, gross) { const d = document.createElement('span'); d.className = 'g-siegel' + (gross ? ' gross' : ''); d.style.background = farbe || '#1e1e28'; d.textContent = (ZEICHEN[z] || ZEICHEN.feder)[1]; d.title = (ZEICHEN[z] || ZEICHEN.feder)[0]; return d; }
let gildeCache = null;
async function gildeStatus() { const { data, error } = await db.rpc('gilde_status'); if (error) { console.warn('Gilde:', error.message); return null; } gildeCache = data; return data; }
// Gildenbrett: Nebenaufträge, auf die man Mitglieder schickt
const GK_ART = { furcht: 'bringt Furcht', ansehen: 'bringt Ansehen', neutral: '' };
const GUT_KURZ = { holz: 'Holz', stein: 'Stein', waren: 'Waren', nahrung: 'Nahrung' };
const GK_ROLLE = {
  geschenkt: ['Geschenkt', 'kaum zu verfehlen, wenig Lohn'],
  leicht: ['Leicht', 'schon mit zwei passenden Leuten sicher'],
  mittel: ['Mittel', 'mit einem guten Team machbar'],
  riskant: ['Riskant', 'nur mit den Besten – und etwas Glück'],
  meisterstueck: ['Meisterstück', 'nur mit den richtigen Spezialisten, dafür reicher Lohn'],
};
const sterne = (n) => '★'.repeat(n) + '☆'.repeat(Math.max(0, 5 - n));
const gkLohn = (l) => Object.entries(l || {}).map(([k, v]) => `${v} ${GUT_KURZ[k] || k}`).join(', ');
async function renderGildenbrett(box, meister, fertig) {
  box.innerHTML = '';
  const { data: b, error } = await db.rpc('gilde_brett');
  if (error || !b) { box.append(p(error ? error.message : '', 'small error')); return; }
  const neu = () => renderGildenbrett(box, meister, fertig);
  if (b.schatten) {
    const sc = b.schatten, z = document.createElement('div'); z.className = 'g-schatten stufe' + sc.stufe;
    z.innerHTML = `<b>Schatten der Gilde: ${esc(groß(sc.wort))}</b>${sc.kann.length ? `<ul class="small">${sc.kann.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : `<p class="small">Noch kennt niemand ${sc.geheim ? 'euer Zeichen' : 'euren Namen'}. Erfüllte Aufträge bringen Ruf – dann öffnet die Gilde dir Türen, in Gesprächen, am Aushang und in Kämpfen.</p>`}${sc.naechste ? `<p class="small muted">${esc(sc.naechste)}</p>` : ''}`;
    box.append(z);
  }
  box.append(h3('Nebenaufträge'));
  box.append(p(`Schick deine Leute los: Sie sind ein paar Stunden fort und kommen mit Erfahrung, Beute und ${b.geheim ? 'Furcht' : 'Ansehen'} für die Gilde zurück. Gleichzeitig unterwegs: ${b.belegt} von ${b.slots} Aufträgen${b.slots < 5 ? ' – mehr Ruf bringt mehr Plätze' : ''}.`, 'small muted'));
  // unterwegs
  for (const m of b.laufend || []) {
    const z = document.createElement('div'); z.className = 'gk-lauf';
    const anteil = Math.max(0, Math.min(1, (Date.now() - Date.parse(m.start)) / (Date.parse(m.ende) - Date.parse(m.start))));
    z.innerHTML = `<b>${esc(m.titel)}</b> <span class="small muted">· ${esc(m.ort_name)} · ${sterne(m.stufe)}</span><div class="bar"><span style="width:${Math.round(anteil * 100)}%"></span></div><span class="small">${esc(m.namen)} · zurück gegen ${clock(m.ende)} Uhr · Chance ${m.chance} %</span>`;
    box.append(z);
  }
  // Brett
  const frei = b.leute.filter((x) => x.frei);
  if (!b.kontrakte.length) box.append(p('Gerade hängt nichts am Brett. Bald kommen neue Aufträge.', 'small muted'));
  for (const k of b.kontrakte) {
    const z = document.createElement('div'); z.className = 'gk-karte';
    const fert = Object.entries(k.w).sort((a, c) => c[1] - a[1]).map(([f]) => FERT[f] || f).join(', ');
    const rl = GK_ROLLE[k.rolle];
    z.innerHTML = `<div class="gk-kopf"><b>${esc(k.titel)}</b><span class="gk-sterne" title="Schwierigkeit ${k.stufe} von 5">${sterne(k.stufe)}</span></div>
      ${rl ? `<p class="gk-rolle ${k.rolle}"><span>${esc(rl[0])}</span> <span class="small">${esc(rl[1])}${k.beste != null ? ` · mit deinen Besten bis zu <b>${k.beste} %</b>` : ''}</span></p>` : ''}
      <p class="small">${esc(k.text)}</p>
      <p class="small muted">Braucht: ${esc(fert)} · Dauer ${esc(dauerText(k.dauer_min))} · Verletzungsrisiko ${k.risiko} %</p>
      <p class="small">Lohn: ${esc(gkLohn(k.lohn))} · Ruf +${k.ruf}${GK_ART[k.art] ? ' · ' + GK_ART[k.art] : ''}</p>`;
    if (meister) {
      const wahl = document.createElement('div'); wahl.className = 'gk-wahl'; wahl.hidden = true;
      const auf = btn('Leute auswählen', false, () => { wahl.hidden = !wahl.hidden; auf.textContent = wahl.hidden ? 'Leute auswählen' : 'Zuklappen'; });
      auf.disabled = b.belegt >= b.slots || !frei.length;
      if (b.belegt >= b.slots) auf.title = 'Alle Plätze sind belegt';
      const chance = p('Wähle eine bis fünf Personen – je mehr, desto besser die Aussichten.', 'small'); const los = btn('Losschicken', true, async () => {
        los.disabled = true; const { data: r, error: e2 } = await db.rpc('gilde_mission_start', { p_kontrakt: k.id, p_mitglieder: gewaehlt() });
        if (e2) { chance.textContent = e2.message; los.disabled = false; return; }
        toast(esc(r.text), 8000); neu();
      }); los.disabled = true;
      const boxen = [];
      for (const m of b.leute) {
        const l = document.createElement('label'); l.className = 'gk-person' + (m.frei ? '' : ' weg');
        const i = document.createElement('input'); i.type = 'checkbox'; i.disabled = !m.frei; boxen.push([m.id, i]);
        const wert = Object.entries(k.w).reduce((s2, [f, w]) => s2 + (m.fert?.[f] || 0) * w, 0);
        l.append(i, Object.assign(document.createElement('span'), { innerHTML: `<b>${esc(m.ich ? m.name + ' (du selbst)' : m.name)}</b> <span class="small muted">Stufe ${m.stufe?.stufe || 1} · Eignung ${'●'.repeat(Math.max(1, Math.min(5, Math.round(wert)))) + '○'.repeat(5 - Math.max(1, Math.min(5, Math.round(wert))))}${m.frei ? '' : ' · ' + esc(m.warum || 'nicht da')}</span>` }));
        wahl.append(l);
      }
      const gewaehlt = () => boxen.filter(([, i]) => i.checked).map(([id]) => id);
      const pruef = async () => {
        const g2 = gewaehlt(); boxen.forEach(([id, i]) => { if (!i.checked) i.disabled = g2.length >= 5 || !b.leute.find((x) => x.id === id)?.frei; });
        if (!g2.length) { chance.textContent = 'Wähle eine bis fünf Personen – je mehr, desto besser die Aussichten.'; los.disabled = true; return; }
        const { data: v } = await db.rpc('gilde_mission_vorschau', { p_kontrakt: k.id, p_mitglieder: g2 });
        chance.textContent = v ? `Erfolgschance etwa ${v.chance} %${g2.some((id) => b.leute.find((x) => x.id === id)?.ich) ? ' – du bist dann ' + dauerText(v.dauer_min).replace(/\.$/, '') + ' lang unterwegs und kannst nichts anderes tun.' : '.'}` : '';
        los.disabled = false;
      };
      boxen.forEach(([, i]) => { i.onchange = pruef; });
      wahl.append(chance, row(los));
      z.append(row(auf), wahl);
    }
    box.append(z);
  }
  if (!meister) box.append(p('Aufträge vergeben die Meister und der Gildenmeister.', 'small muted'));
  if (fertig) gildeFertigZeigen(fertig, b.zurueck || []);
}
// Abgeschlossene Missionen: Nebenaufträge und große Aufträge zusammen, nur die letzten fünf, eingeklappt
function gildeFertigZeigen(f, zurueck) {
  const AUS = { erfolg: 'Erfolg', teil: 'Halber Erfolg', fehl: 'Fehlschlag' };
  const alle = [
    ...zurueck.map((m) => ({ t: Date.parse(m.ende), m, gross: false })),
    ...(f.gross || []).map((a) => ({ t: Date.parse(a.frist) || 0, m: a, gross: true })),
  ].sort((a, c) => c.t - a.t).slice(0, 5);
  f.el.innerHTML = '';
  if (!alle.length) { f.el.hidden = true; return; }
  f.el.hidden = false;
  const d = document.createElement('details'); d.className = 'gk-zurueck';
  d.innerHTML = `<summary>Abgeschlossene Missionen <span class="small muted">(die letzten ${alle.length})</span></summary>`;
  for (const { m, gross } of alle) {
    const e = m.ergebnis || {}, z = document.createElement('div'); z.className = 'g-auftrag fertig';
    if (gross) {
      z.innerHTML = `<b>${esc(m.art_name)} in ${esc(m.ziel)}</b> <span class="g-aus ${e.ausgang || 'abgesagt'}">${AUS[e.ausgang] || 'Abgesagt'}</span><p class="small">${esc(e.text || '')}</p>`;
      const info = e.info || {};
      if (info.staerke) z.append(p(`Erkundet: Rang ${info.rang} · ${info.staerke} · etwa ${info.kaempfer} Kämpfer · ${['keine Mauer', 'Palisade', 'Steinmauer', 'starke Mauern'][info.mauer || 0] || ''}`, 'small'));
      if (e.ruf) z.append(p(`Ruf der Gilde +${e.ruf}`, 'small muted'));
    } else {
      z.innerHTML = `<b>${esc(m.titel)}</b> <span class="g-aus ${e.ausgang}">${AUS[e.ausgang] || ''}</span> <span class="small muted">· ${esc(m.ort_name)} · ${agoText(m.ende)}</span><p class="small">${esc(e.text || '')}</p>${e.lohn && Object.keys(e.lohn).length ? `<p class="small muted">Beute: ${esc(gkLohn(e.lohn))}${e.ruf ? ' · Ruf +' + e.ruf : ''}</p>` : e.ruf ? `<p class="small muted">Ruf +${e.ruf}</p>` : ''}`;
    }
    d.append(z);
  }
  f.el.append(d);
}
async function renderGilde(body) {
  body.append(p('…', 'muted small'));
  const g = await gildeStatus(); if (active !== 'gilde') return; body.innerHTML = '';
  if (!g) { body.append(p('Die Gilde ist gerade nicht erreichbar.', 'error')); return; }
  const fehler = p('', 'small error');
  const rpc = async (name, args, nachher) => { fehler.textContent = ''; const { data, error } = await db.rpc(name, args); if (error) { fehler.textContent = error.message; return null; } if (data?.text) toast(esc(data.text), 7000); if (nachher !== false) renderPanel('gilde'); return data; };
  if (!g.gilde) {
    body.append(p('Eine Gilde ist ein Bund von Menschen, die einander bedingungslos vertrauen – aus deinem Dorf und aus anderen. Gemeinsam übernehmt ihr Aufträge, die einer allein nicht schafft. Offen getragen bringt das Ruhm. Im Geheimen bringt es Furcht – und niemand weiß, wer dahintersteckt.', 'small'));
    for (const e of g.einladungen || []) {
      const z = document.createElement('div'); z.className = 'g-karte';
      z.append(siegel(e.zeichen, e.farbe), document.createTextNode(' '));
      z.insertAdjacentHTML('beforeend', `<b>Eine Brieftaube von ${esc(e.von || 'jemandem')}</b><p class="small">Einladung in die Gilde „${esc(e.gilde)}“ (${e.geheim ? 'geheim' : 'öffentlich'}). Gilt bis ${clock(e.bis)} Uhr am ${new Date(e.bis).toLocaleDateString('de-DE', { day: '2-digit', month: '2-digit' })}.</p>`);
      z.append(row(btn('Beitreten', true, () => rpc('gilde_einladung_antwort', { p_id: e.id, p_ja: true })), btn('Ablehnen', false, () => rpc('gilde_einladung_antwort', { p_id: e.id, p_ja: false }))));
      body.append(z);
    }
    if (!g.kann_gruenden) { body.append(p(`Um eine eigene Gilde zu gründen, muss man dich kennen: Ruhm im Land ab 30 (du hast ${g.ruhm}) oder Ansehen im Dorf ab 100 (du hast ${g.ansehen}).`, 'muted small')); return; }
    body.append(h3('Eine Gilde gründen'));
    const f = document.createElement('div'); f.className = 'g-form';
    f.innerHTML = `<label>Name<input type="text" maxlength="40" placeholder="z. B. Die Stillen Klingen"></label><label>Zeichen<select>${Object.entries(ZEICHEN).map(([k, v]) => `<option value="${k}">${v[1]} ${v[0]}</option>`).join('')}</select></label>
      <div class="g-farben">${GFARBEN.map((c, i) => `<button type="button" class="g-farbe${i ? '' : ' on'}" data-c="${c}" style="background:${c}"></button>`).join('')}</div>
      <label class="g-modus"><input type="radio" name="gmod" value="1" checked> <b>Geheim</b> – die Leute hören nur Gerüchte über euer Zeichen. Ihr gewinnt Furcht, aber keinen persönlichen Ruhm.</label>
      <label class="g-modus"><input type="radio" name="gmod" value="0"> <b>Öffentlich</b> – jeder weiß, wer zu euch gehört. Erfolge bringen allen Mitgliedern Ruhm.</label>`;
    let farbe = GFARBEN[0]; f.querySelectorAll('.g-farbe').forEach((b) => { b.onclick = () => { farbe = b.dataset.c; f.querySelectorAll('.g-farbe').forEach((x) => x.classList.toggle('on', x === b)); }; });
    f.append(row(btn('Gilde gründen', true, () => rpc('gilde_gruenden', { p_name: f.querySelector('input[type=text]').value, p_zeichen: f.querySelector('select').value, p_farbe: farbe, p_geheim: f.querySelector('input[name=gmod]:checked').value === '1' }))));
    body.append(f, fehler);
    return;
  }
  const G = g.gilde, ich = g.ich || {}, gm = ich.rang === 'gildenmeister', meister = gm || ich.rang === 'meister';
  const kopf = document.createElement('div'); kopf.className = 'g-kopf'; kopf.append(siegel(G.zeichen, G.farbe, true));
  const naechste = RUF_STUFEN.find((x) => x > G.ruf), vorige = [...RUF_STUFEN].reverse().find((x) => x <= G.ruf) || 0;
  const t = document.createElement('div'); t.innerHTML = `<h3 class="no-klapp">${esc(G.name)}</h3><span class="g-badge ${G.geheim ? 'geheim' : 'offen'}">${G.geheim ? 'Geheim' : 'Öffentlich'}</span> <span class="small">Ruf: <b>${esc(G.ruf_wort)}</b> · ${g.mitglieder.length}/${G.max} Mitglieder · du bist ${esc(RANG[ich.rang] || '')}</span>
    <div class="g-ruf"><i style="width:${naechste ? Math.round(((G.ruf - vorige) / (naechste - vorige)) * 100) : 100}%"></i></div>`;
  kopf.append(t); body.append(kopf, fehler);
  for (const an of g.angebote || []) {
    const z = document.createElement('div'); z.className = 'g-karte bote'; z.innerHTML = `<b>Ein Bote</b><p class="small">${esc(an.text)}</p>`;
    const ja = { schutz: 'Unter Schutz stellen', anwaerter: 'Aufnehmen', geheimauftrag: 'Auftrag annehmen' }[an.art] || 'Bündnis annehmen';
    if (an.art === 'geheimauftrag') { z.classList.add('geheim'); z.querySelector('b').textContent = 'Ein Geheimauftrag'; z.append(p('Alle Gildenmitglieder, die gerade frei sind, und du selbst (falls du da bist) wären 20 Stunden fort. Dafür gibt es viel Erfahrung in Flinkheit, Menschenkenntnis und Spurenlesen, Waren und Ruf. Das Angebot gilt einen Tag.', 'small muted')); }
    else if (an.art === 'anwaerter') z.querySelector('b').textContent = 'Jemand will dazugehören'; else if (an.art === 'schutz') z.querySelector('b').textContent = 'Eine Bitte um Schutz';
    if (gm) z.append(row(btn(ja, true, () => rpc('gilde_angebot_antwort', { p_id: an.id, p_ja: true })), btn('Ablehnen', false, () => rpc('gilde_angebot_antwort', { p_id: an.id, p_ja: false }))));
    else z.append(p('Darüber entscheidet der Gildenmeister.', 'small muted'));
    body.append(z);
  }
  body.append(h3('Mitglieder und ihre Stufen'));
  const ml = document.createElement('div'); ml.className = 'g-mitglieder'; body.append(ml);
  for (const m of g.mitglieder) {
    const r = document.createElement('div'); r.className = 'g-mitglied' + (m.verletzt_bis ? ' verletzt' : '');
    r.append(portraitCanvas(planFromLook(m.look, m.name), 40));
    const info = document.createElement('div'); info.className = 'g-minfo';
    info.innerHTML = `<b>${esc(m.name)}</b>${m.spieler ? ' <span class="tag-spieler">Spieler</span>' : ''}${m.lebensretter ? ' <span class="g-badge leben" title="verdankt dir das Leben">❤</span>' : ''} <span class="small muted">· ${esc(RANG[m.rang])} · ${esc(m.wohnort || '')}${m.verletzt_bis ? ' · verletzt bis ' + clock(m.verletzt_bis) + ' Uhr' : ''}</span>
      <div class="g-stufe"><span>Stufe <b>${m.stufe?.stufe || 1}</b></span><span class="g-stufebar" title="${m.stufe?.stufe >= 10 ? 'Höchste Stufe' : 'bis zur nächsten Stufe'}"><i style="width:${Math.round((m.stufe?.anteil || 0) * 100)}%"></i></span></div>`;
    r.append(info);
    if (gm && !m.ich) {
      const sel = document.createElement('select'); sel.className = 'g-rangwahl';
      sel.innerHTML = ['anwaerter', 'klinge', 'meister'].map((x) => `<option value="${x}"${x === m.rang ? ' selected' : ''}>${RANG[x]}</option>`).join('') + '<option value="entlassen">Entlassen</option>';
      sel.onchange = () => rpc('gilde_rang', { p_mitglied: m.id, p_rang: sel.value });
      r.append(sel);
    }
    ml.append(r);
  }
  const brett = document.createElement('div'); brett.className = 'g-brett'; body.append(brett);
  const grossFertig = (g.auftraege || []).filter((a) => a.status !== 'werbung');
  const fertigEl = document.createElement('div'); fertigEl.className = 'g-fertig'; fertigEl.hidden = true;
  renderGildenbrett(brett, meister, { el: fertigEl, gross: grossFertig });
  body.append(h3('Große Aufträge gegen einen Ort'));
  const offenerAuftrag = (g.auftraege || []).some((a) => a.status === 'werbung');
  if (meister && !offenerAuftrag) body.append(p('Neuen Auftrag planen: Rechtsklick (am Handy: lange drücken) auf einen Ort der Weltkarte → „Gildenauftrag planen“.', 'small muted'), row(btn('Zur Karte', false, () => openMenu('karte'))));
  const grossOffen = (g.auftraege || []).filter((a) => a.status === 'werbung');
  if (!grossOffen.length) body.append(p(grossFertig.length ? 'Gerade läuft kein großer Auftrag.' : 'Noch keine Aufträge.', 'small muted'));
  for (const a of grossOffen) {
    const z = document.createElement('div'); z.className = 'g-auftrag ' + a.status;
    const e = a.ergebnis || {};
    if (a.status === 'werbung') {
      z.innerHTML = `<b>${esc(a.art_name)} in ${esc(a.ziel)}</b> <span class="small muted">· Zusagen bis ${clock(a.frist)} Uhr</span><p class="small">${a.zusagen} dabei · ${a.absagen} abgesagt · ${a.offen} noch ohne Antwort · Verletzungsrisiko ca. ${a.risiko} %</p>`;
      if (a.eingeladen && a.meine == null) z.append(row(btn('Ich bin dabei', true, () => rpc('gilde_auftrag_antwort', { p_auftrag: a.id, p_ja: true })), btn('Diesmal nicht', false, () => rpc('gilde_auftrag_antwort', { p_auftrag: a.id, p_ja: false }))));
      else if (a.meine != null) z.append(p(a.meine ? 'Du hast zugesagt.' : 'Du hast abgesagt.', 'small muted'));
    } else {
      const aus = { erfolg: 'Erfolg', teil: 'Halber Erfolg', fehl: 'Fehlschlag' }[e.ausgang] || 'Abgesagt';
      z.innerHTML = `<b>${esc(a.art_name)} in ${esc(a.ziel)}</b> <span class="g-aus ${e.ausgang || 'abgesagt'}">${aus}</span><p class="small">${esc(e.text || '')}</p>`;
      const info = e.info || {};
      if (info.staerke) z.append(p(`Erkundet: Rang ${info.rang} · ${info.staerke} · etwa ${info.kaempfer} Kämpfer · ${['keine Mauer', 'Palisade', 'Steinmauer', 'starke Mauern'][info.mauer || 0] || ''}`, 'small'));
      if (e.ruf) z.append(p(`Ruf der Gilde +${e.ruf}`, 'small muted'));
    }
    body.append(z);
  }
  body.append(fertigEl);
  if (meister) {
    body.append(h3('Einladen'));
    if ((g.kandidaten || []).length) {
      body.append(p('Nur wer dir sehr vertraut (Stufe +7 oder mehr) oder dir das Leben verdankt, folgt deinem Ruf.', 'small muted'));
      for (const k of g.kandidaten) {
        const r = document.createElement('div'); r.className = 'g-mitglied';
        r.append(portraitCanvas(planFromLook(k.look, k.name), 34));
        const i = document.createElement('div'); i.className = 'g-minfo'; i.innerHTML = `<b>${esc(k.name)}</b> <span class="small muted">· ${esc(k.beruf || '')} · ${esc(k.wohnort)} · ${k.lebensretter ? 'verdankt dir das Leben' : 'Stufe +' + k.stufe}</span>`;
        r.append(i, btn('Brieftaube schicken', false, () => rpc('gilde_einladen_npc', { p_npc: k.id })));
        body.append(r);
      }
    } else body.append(p('Gerade vertraut dir niemand außerhalb der Gilde genug. Hilf den Leuten, rette ihnen auf Reisen das Leben – dann folgen sie dir.', 'small muted'));
    const sp = document.createElement('div'); sp.className = 'g-spieler'; body.append(sp);
    db.rpc('gilde_spieler_liste').then(({ data }) => {
      const frei = (data || []).filter((x) => !x.in_gilde); if (!frei.length || !sp.isConnected) return;
      const sel = document.createElement('select'); sel.innerHTML = frei.map((x) => `<option value="${x.id}">${esc(x.name)} (${esc(x.wohnort || '?')})</option>`).join('');
      sp.append(p('Mitspieler per Brieftaube einladen – egal, in welchem Dorf sie wohnen:', 'small'), row(sel, btn('Brieftaube schicken', false, () => rpc('gilde_einladen_spieler', { p_player: sel.value }))));
    });
  }
  body.append(h3('Gilde'));
  if (gm) {
    const kann = new Date(G.modus_ab) <= new Date();
    body.append(p(G.geheim ? 'Ihr arbeitet im Verborgenen. Wird ein Mitglied bei einem Auftrag erkannt, ist es mit der Heimlichkeit vorbei – zumindest dort.' : 'Ihr tretet offen auf. Erfolge bringen allen Mitgliedern Ruhm, Feinde wissen aber auch, wen sie suchen müssen.', 'small'));
    const b = btn(G.geheim ? 'Offen auftreten' : 'In den Schatten gehen', false, () => rpc('gilde_modus', { p_geheim: !G.geheim })); b.disabled = !kann;
    body.append(row(b));
    if (!kann) body.append(p(`Wechseln geht wieder ab ${new Date(G.modus_ab).toLocaleDateString('de-DE', { day: '2-digit', month: '2-digit' })}.`, 'small muted'));
  }
  const vb = btn('Gilde verlassen', false, async () => { if (await bestaetige({ titel: 'Die Gilde verlassen?', text: gm ? 'Du bist Gildenmeister. Ein anderer Spieler übernimmt – gibt es keinen, löst sich die Gilde auf.' : 'Du verlässt die Gilde. Zurückkommen geht nur mit neuer Einladung.', ja: 'Verlassen' })) rpc('gilde_verlassen', {}); });
  body.append(row(vb));
}
// Auftrag über das Kontextmenü der Karte planen
async function gildeAuftragDialog(o) {
  const { box, close } = amtOverlay(); box.classList.add('g-plan');
  box.innerHTML = `<span class="amt-label">Gildenauftrag</span><h2>${esc(o.name)}</h2><p class="small">Wähle, was ihr dort tun wollt. Alle Mitglieder bekommen eine Brieftaube und haben 24 Stunden Zeit, zuzusagen. Je mehr mitmachen und je besser sie darin sind, desto besser die Chancen.</p>`;
  const liste = document.createElement('div'); liste.className = 'g-arten'; box.append(liste);
  const msg = p('', 'small error');
  for (const art of ['auskundschaften', 'einschuechtern', 'sabotage', 'diebstahl']) {
    const k = document.createElement('div'); k.className = 'g-art'; k.innerHTML = '…'; liste.append(k);
    db.rpc('gilde_auftrag_vorschau', { p_ziel: o.id, p_art: art }).then(({ data: v }) => {
      if (!v) { k.remove(); return; }
      k.innerHTML = `<b>${esc(v.art.name)}</b><p class="small">${esc(v.art.text)}</p><p class="small">Chance mit allen ${v.verfuegbar} Verfügbaren: <b>${v.chance_alle} %</b> · allein: ${v.chance_du} % · Verletzungsrisiko ca. ${Math.round(v.art.risiko * 100)} % · ${dauerText(v.minuten)} entfernt</p>`;
      k.append(row(btn('Diesen Auftrag planen', true, async () => {
        const { data, error } = await db.rpc('gilde_auftrag_planen', { p_ziel: o.id, p_art: art });
        if (error) { msg.textContent = error.message; return; }
        close(); toast(esc(data.text), 7000);
      })));
    });
  }
  box.append(msg, row(btn('Abbrechen', false, close)));
}
// Brieftauben beim Einloggen: Einladungen und Aufträge, auf die man antworten soll
let gildeGemeldet = new Set();
async function gildeCheck() {
  const g = await gildeStatus(); if (!g) return;
  for (const e of g.einladungen || []) if (!gildeGemeldet.has('e' + e.id)) { gildeGemeldet.add('e' + e.id); toast(`<b>Eine Brieftaube:</b> ${esc(e.von || 'Jemand')} lädt dich in die Gilde „${esc(e.gilde)}“ ein. Schau im Reiter <b>Gilde</b> nach.`, 10000); }
  for (const a of g.auftraege || []) if (a.status === 'werbung' && a.eingeladen && a.meine == null && !gildeGemeldet.has('a' + a.id)) { gildeGemeldet.add('a' + a.id); toast(`<b>Eine Brieftaube deiner Gilde:</b> ${esc(a.art_name)} in ${esc(a.ziel)}. Bist du dabei? Antwort im Reiter <b>Gilde</b>.`, 10000); }
}

function renderPeople(body) {
  body.append(p('Was ich über die Menschen im Tal weiß. Ich schreibe auf, was wir erlebt haben – und was ich von ihnen halte.', 'muted small'));
  const rep = document.createElement('div'); rep.className = 'rep'; body.append(rep);
  const list = document.createElement('div'); list.className = 'people'; body.append(list);
  list.append(p('…', 'muted small'));
  db.rpc('get_my_reputation').then(({ data, error }) => {
    if (error || !Array.isArray(data) || !data.length || active !== 'diplomatie') return;
    rep.innerHTML = `<h3>Was man sich über mich erzählt</h3><ul>${data.slice(0, 5).map((r) => `<li>${esc(r.wer)} hat von ${esc(r.quelle)} gehört: „${esc(r.text)}“</li>`).join('')}</ul>`;
  });
  db.rpc('get_people_notes').then(({ data, error }) => {
    if (active !== 'diplomatie') return; list.innerHTML = '';
    if (error || !Array.isArray(data)) { list.append(p('Das Notizbuch ist gerade nicht erreichbar.', 'muted small')); return; }
    const groups = { dorf: 'In meinem Dorf', begegnung: 'Unterwegs getroffen' };
    for (const [g, title] of Object.entries(groups)) {
      const ppl = data.filter((x) => x.gruppe === g); if (!ppl.length) continue;
      const h = document.createElement('h3'); h.textContent = title; list.append(h);
      for (const x of ppl.sort((a, b) => b.erlebt - a.erlebt)) {
        const det = document.createElement('details'); det.className = 'person';
        const sum = document.createElement('summary');
        const person = scene?.village.people.find((q) => q.id === x.id);
        if (person?.plan) sum.append(portraitCanvas(person.plan, 40));
        const t = document.createElement('div'); t.innerHTML = `<b>${esc(x.name)}</b> <span class="muted small">· ${esc(x.beruf)}</span><br><span class="small eindruck">${esc(x.eindruck)}</span>`; t.append(diplBalken(x.stufe, x.stufe_name)); sum.append(t); det.append(sum);
        const ul = document.createElement('ul'); ul.className = 'notes';
        for (const f of x.gefallen || []) { const li = document.createElement('li'); li.className = 'gefallen'; li.textContent = 'Offene Zusage: ' + f; ul.append(li); }
        for (const n of x.notizen || []) { const li = document.createElement('li'); li.className = n.art; li.innerHTML = `<span class="muted small">${new Date(n.am).toLocaleDateString('de-DE', { day: '2-digit', month: '2-digit' })}</span> ${esc(n.text)}`; ul.append(li); }
        if (!ul.children.length) { const li = document.createElement('li'); li.className = 'muted'; li.textContent = 'Noch nichts aufgeschrieben. Vielleicht sollte ich ' + x.name + ' einmal ansprechen.'; ul.append(li); }
        det.append(ul); list.append(det);
      }
    }
  });
}
const istNacht = () => scene?.mood?.time === 'nacht';
function updateChip() {
  if (!scene) return;
  const art = wetterJetzt(), jz = scene.echteZeit || scene.mood.season, chip = $('mood-chip'), name = WETTER_NAME[art] || WEATHER_NAMES[weatherNow] || 'Klar';
  chip.innerHTML = ''; if (art) chip.append(wetterBild(art, istNacht(), 2));
  const sp = document.createElement('span'); const gr = art && String(grad(wetterDaten().zone, art, undefined, jz)).replace('-', '−');
  sp.innerHTML = art ? `${gr}°<span class="wetter-wort"> · ${esc(istNacht() && art === 'sonne' ? 'Klar' : name)}</span>` : `${esc(TIME_NAMES[scene.mood.time])}`; chip.append(sp);
  const st = naechsterSturm(wetterDaten()?.zone); chip.classList.toggle('warnung', !!st && st[1] - Date.now() < 6 * 3600e3);
  chip.title = `${SEASON_NAMES[jz]} · ${TIME_NAMES[scene.mood.time]} · ${name}`;
}
// Wetter vom Server holen und in der Dorfszene zeigen (alle zehn Minuten neu, jede Minute geprüft)
async function wetterZeigen(sofort = false) {
  await wetterLaden(db); const a = wetterJetzt(); if (!a || !scene) return;
  const k = szeneArt(a); if (scene.weather.target !== k || !scene.weather.forced) scene.setWeather(k, sofort); updateChip();
}
setInterval(() => { if (scene && !$('game').hidden) wetterZeigen(); }, 60000);
// Das Wetterfenster: jetzt, die nächsten drei Tage, was es bewirkt, und wie es auf See aussieht
async function wetterOeffnen() {
  const d = await wetterLaden(db); if (!d) { toast('Das Wetter lässt sich gerade nicht lesen.'); return; }
  const { box, close } = amtOverlay(); box.classList.add('wetter'); const jz = scene?.echteZeit || scene?.mood.season || 'winter';
  const uhr = (ms) => new Date(ms).toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' }), tag = (ms) => { const a = new Date(ms).toDateString(), h = new Date(), m = new Date(Date.now() + 864e5); return a === h.toDateString() ? 'Heute' : a === m.toDateString() ? 'Morgen' : new Date(ms).toLocaleDateString('de-DE', { weekday: 'long' }); };
  const zeige = (zone) => {
    box.innerHTML = ''; const l = wetterAb(zone), art = l[0]?.[0] || 'wolkig', A = d.arten[art], st = l.find(([a]) => STURM.has(a)), eigen = zone === d.zone;
    const kopf = document.createElement('div'); kopf.className = 'wetter-kopf'; kopf.append(wetterBild(art, istNacht(), 4)); const t = document.createElement('div');
    t.innerHTML = `<span class="amt-label">${esc(ZONEN[zone])}${eigen ? ' · dein Dorf' : ''}</span><h2>${esc(A.name)}, ${String(grad(zone, art, undefined, jz)).replace("-", "−")}°</h2><p class="small">${esc(zone === 'meer' ? (A.sturm ? 'Die Schiffe liegen fest. Bei Sturm fährt kein Seemann hinaus.' : 'Die Schiffe fahren.') : A.text)}</p>`; kopf.append(t); box.append(kopf);
    if (st && st !== l[0]) box.append(Object.assign(document.createElement('p'), { className: 'wetter-warn', textContent: `${WETTER_NAME[st[0]]} ab ${tag(st[1])}, ${uhr(st[1])} Uhr, etwa ${Math.round((st[2] - st[1]) / 3600e3)} Std. lang.` }));
    if (zone !== 'meer') {
      const w = document.createElement('div'); w.className = 'wetter-wirkung'; const pz = (n, f, um = false) => { const q = Math.round((f - 1) * 100); return q ? `<span class="${(q > 0) !== um ? 'rang-auf' : 'rang-ab'}">${n} ${q > 0 ? '+' : '−'}${Math.abs(q)} %</span>` : ''; };
      const teile = [pz('Nahrung', A.nahrung), pz('Holz', A.holz), pz('Stein', A.stein), pz('Waren', A.waren), pz('Bauen', A.bau), pz('Heizen', A.heizen, true), pz('Wege', A.reise, true), A.stimmung ? `<span class="${A.stimmung > 0 ? 'rang-auf' : 'rang-ab'}">Stimmung ${A.stimmung > 0 ? '+' : '−'}${Math.abs(A.stimmung)}</span>` : ''].filter(Boolean);
      w.innerHTML = teile.length ? teile.join('') : '<span class="muted">Ganz normales Arbeitswetter.</span>'; box.append(w);
    }
    const v = document.createElement('div'); v.className = 'wetter-liste'; let letzter = '';
    for (const [a, von, bis] of l) { const tg = tag(Math.max(von, Date.now())); if (tg !== letzter) { v.append(Object.assign(document.createElement('div'), { className: 'wetter-tag', textContent: tg })); letzter = tg; } const z = document.createElement('div'); z.className = 'wetter-zeile' + (STURM.has(a) ? ' sturm' : ''); const h = new Date(Math.max(von, Date.now())).getHours(); z.append(wetterBild(a, h >= 20 || h < 6, 2)); const s1 = document.createElement('span'); s1.textContent = von <= Date.now() ? 'jetzt' : uhr(von); const s2 = document.createElement('b'); s2.textContent = WETTER_NAME[a]; const s3 = document.createElement('span'); s3.className = 'muted'; s3.textContent = `bis ${uhr(bis)}`; z.append(s1, s2, s3); v.append(z); }
    box.append(v);
    const g = document.createElement('div'); g.className = 'wetter-zonen'; for (const z of Object.keys(ZONEN)) { const b = document.createElement('button'); b.type = 'button'; b.className = 'wk-chip' + (z === zone ? ' on' : ''); b.append(wetterBild(wetterJetzt(z) || 'wolkig', istNacht(), 1), document.createTextNode(' ' + ZONEN[z])); b.onclick = () => zeige(z); g.append(b); } box.append(g, row(btn('Schließen', true, close)));
  };
  zeige(d.zone);
}
$('mood-chip').onclick = () => wetterOeffnen();

$('gear-btn').onclick = () => { $('gear-menu').hidden = !$('gear-menu').hidden; };
$('mg-erk-btn').onclick = () => { erklaerungenZuruecksetzen(); $('gear-menu').hidden = true; toast('Vor jedem Minispiel kommt wieder die Erklärung.'); };
$('logout-btn').onclick = () => db.auth.signOut();
$('push-btn').onclick = () => { $('gear-menu').hidden = true; pushDialog(); };
{ const w = $('ww-an'); w.checked = !wwAus(); w.onchange = () => { try { localStorage.setItem('mh_ww_aus', w.checked ? '0' : '1'); } catch { /* egal */ } if (w.checked) { wwGesehen.clear(); try { localStorage.removeItem('mh_ww_gesehen'); } catch { /* egal */ } } wegweiser(true); }; }
$('einf-btn').onclick = () => { $('gear-menu').hidden = true; showEinfuehrung(); };
{ const gw = $('grafik-wahl'); try { gw.value = localStorage.getItem('mossheart_grafik') || 'auto'; } catch { /* */ }
  gw.onchange = () => { scene?.setGrafik(gw.value); toast(gw.value === 'fluessig' ? 'Grafik auf „flüssig“: weniger Effekte, ruhiger auf schwächeren Geräten.' : gw.value === 'schoen' ? 'Grafik auf „schön“: alle Effekte an.' : 'Grafik automatisch: ruckelt es, wird auf „flüssig“ geschaltet.'); }; }

// Benachrichtigungen aufs Handy (Web Push)
const pushGeht = () => 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;
const istIOS = () => /iPad|iPhone|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
const istApp = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
const keyBytes = (s) => { s = s.replace(/-/g, '+').replace(/_/g, '/'); while (s.length % 4) s += '='; return Uint8Array.from(atob(s), (c) => c.charCodeAt(0)); };
const geraetName = () => { const u = navigator.userAgent; return (/Android/.test(u) ? 'Android' : istIOS() ? 'iPhone/iPad' : /Windows/.test(u) ? 'Windows' : /Mac/.test(u) ? 'Mac' : 'Gerät') + (/Firefox/.test(u) ? ' · Firefox' : /Edg\//.test(u) ? ' · Edge' : /Chrome/.test(u) ? ' · Chrome' : /Safari/.test(u) ? ' · Safari' : ''); };
async function pushAbo() { if (!pushGeht()) return null; const r = await navigator.serviceWorker.getRegistration('./'); return r ? r.pushManager.getSubscription() : null; }
async function pushSpeichern(sub) { const j = sub.toJSON(); return db.rpc('push_abo_speichern', { p_endpoint: j.endpoint, p_p256dh: j.keys.p256dh, p_auth: j.keys.auth, p_geraet: geraetName() }); }
async function pushAuffrischen() { try { if (pushGeht() && Notification.permission === 'granted') { const s = await pushAbo(); if (s) await pushSpeichern(s); } } catch { /* egal */ } }
async function pushDialog() {
  const { box, close } = amtOverlay(); box.classList.add('aushang-rolle');
  box.innerHTML = '<span class="amt-label">Benachrichtigungen</span><h2>Mossheart aufs Handy</h2>';
  box.append(p('Du bekommst eine Nachricht, wenn etwas auf dich wartet: Ankunft nach einer Reise, eine fertige Arbeit, eine Entscheidung im Dorf, ein Karren von Freunden, ein Kampf, die Wahl in einer Stunde. Nachts zwischen 22 und 8 Uhr wird gesammelt und morgens geschickt.', 'small'));
  const stand = p('…', 'small'); const knoepfe = document.createElement('div'); knoepfe.className = 'row'; const msg = p('', 'small error');
  box.append(stand, msg, knoepfe);
  const zeig = async () => {
    knoepfe.innerHTML = ''; msg.textContent = '';
    if (!pushGeht()) {
      stand.textContent = istIOS() && !istApp()
        ? 'Auf dem iPhone geht das nur, wenn Mossheart auf dem Home-Bildschirm liegt: In Safari unten auf „Teilen“ tippen → „Zum Home-Bildschirm“. Dann Mossheart über das neue Symbol öffnen und hier einschalten (ab iOS 16.4).'
        : 'Dieser Browser kann leider keine Benachrichtigungen empfangen. Am besten Chrome, Edge oder Firefox nehmen – auf dem iPhone über den Home-Bildschirm (siehe oben).';
      knoepfe.append(btn('Schließen', false, close)); return;
    }
    if (Notification.permission === 'denied') { stand.textContent = 'Benachrichtigungen sind für diese Seite im Browser gesperrt. In den Browser- bzw. Handy-Einstellungen für mossheart.onrender.com erlauben, dann hier erneut versuchen.'; knoepfe.append(btn('Schließen', false, close)); return; }
    const sub = await pushAbo();
    if (sub) {
      stand.textContent = `Auf diesem Gerät eingeschaltet (${geraetName()}).`;
      knoepfe.append(btn('Test schicken', true, async () => { await pushSpeichern(sub); const { data: r, error } = await db.rpc('push_test'); msg.className = error ? 'small error' : 'small'; msg.textContent = error ? error.message : r.text; }));
      knoepfe.append(btn('Ausschalten', false, async () => { const ep = sub.endpoint; await sub.unsubscribe().catch(() => {}); await db.rpc('push_abo_loeschen', { p_endpoint: ep }); zeig(); }));
    } else {
      stand.textContent = 'Auf diesem Gerät noch aus.';
      knoepfe.append(btn('Einschalten', true, async (ev) => {
        ev.target.disabled = true;
        try {
          if (await Notification.requestPermission() !== 'granted') { msg.textContent = 'Ohne Erlaubnis geht es nicht.'; ev.target.disabled = false; return; }
          const reg = await navigator.serviceWorker.register('./sw.js', { scope: './' }); await navigator.serviceWorker.ready;
          const s = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: keyBytes(PUSH_PUBLIC_KEY) });
          const { error } = await pushSpeichern(s); if (error) throw error;
          toast('Benachrichtigungen sind an. Probier „Test schicken“.'); zeig();
        } catch (e) { msg.textContent = 'Das hat nicht geklappt: ' + (e.message || e); ev.target.disabled = false; }
      }));
    }
    knoepfe.append(btn('Schließen', false, close));
  };
  zeig();
}

async function startGame() {
  $('auth-screen').hidden = true; $('game').hidden = false;
  pushAuffrischen();
  klappLaden();
  buildDock();
  wetterLaden(db).then(() => wetterZeigen(true));
  if (!scene) {
    scene = new Scene($('stage'), {
      onMood: () => setTimeout(updateChip),
      onWeather: (w) => { weatherNow = w; updateChip(); },
      onGrafik: () => toast('Das Bild hat geruckelt – die Grafik läuft jetzt im Modus „flüssig“. Umstellen kannst du das im ⚙-Menü.', 7000),
      onHover: (h) => {
        if (!h) return hideTip();
        if (h.kind === 'villager') { const p = h.person; if (p.spieler) return showTip(`<b>${esc(p.name)}</b> <span class="tag-spieler">Spieler</span><br><span class="small">${esc(p.rolle || '')}</span><div class="tt-actions">${esc(p.activity || '')}</div>`, { x: h.x, y: h.y }); if (p.namenlos) return showTip(`<b>${esc(p.job)}</b><br><span class="small">${p.zustand === 'krank' ? 'liegt krank' : p.zustand === 'verletzt' ? 'ist verletzt' : 'wohnt im Dorf'}</span><div class="tt-actions">${esc(p.activity || '')}</div>`, { x: h.x, y: h.y }); return showTip(p.wanderer ? `<b>${esc(p.name)}</b><br>Wanderer · ${esc(p.job)}<div class="tt-actions">${esc(p.activity)}</div>` : `<b>${esc(p.name)}</b><br>${esc(p.job)} · wirkt ${esc(p.stimmung)}<div class="tt-actions">${esc(p.activity || '')}${p.erinnerung ? '<br>Erinnert sich: ' + esc(p.erinnerung) : ''}</div>`, { x: h.x, y: h.y }); }
        if (h.kind === 'building') { const bi = buildingInfo(h.sprite); return showTip(`<b>${esc(bi.name)}</b> <span class="muted">· ${esc(bi.stufe)}</span><br>${bi.workers.length ? 'Hier arbeiten: ' + esc(bi.workers.join(', ')) + '<br>' : ''}<span class="small">${esc(bi.folge)}</span>${bi.bau ? '<div class="tt-actions">Wird gerade ausgebaut</div>' : ''}`, { x: h.x, y: h.y }); }
        if (h.kind === 'baustelle') return showTip(`<b>Baustelle</b><br>Hier entsteht ${esc(CATALOG[h.baustelle.gebaeude]?.name || '')}.<div class="tt-actions">${esc(villageState?.dorf?.bau?.baumeister || 'Die Bewohner')} bauen daran.</div>`, { x: h.x, y: h.y });
        else showTip(`<b>Bauplatz ${h.plot.id}</b><br>Platz bis Größe ${h.plot.size}${h.plot.shadow ? ' · im Bergschatten' : ''}<div class="tt-actions">frei</div>`, { x: h.x, y: h.y });
      },
      onReady: () => { updateChip(); wetterZeigen(true); },
      onSelectObject: (obj) => showSelCard(obj),
      onPlots: (on) => $('game').classList.toggle('placing', on),
      onSelect: () => { if (!$('panel').hidden && active === 'dorf') renderPanel('dorf'); },
      onBrett: () => brettWahl(),
      onKontext: (h) => szeneKontext(h),
      onLayout: (l) => { if (scene?.showPlots && layoutSynced) layoutSpeichernLater(l); },
    });
    window.mossheart = scene; // für Tests in der Konsole
  }
  db.rpc('get_my_residents').then(({ data, error }) => { if (error) console.warn('Bewohner:', error.message); scene.setResidents(error ? null : imDorfFilter(data)); });
  db.rpc('get_my_character').then(({ data, error }) => {
    if (error) console.warn('Charakter:', error.message);
    me = data && typeof data === 'object' ? data : { name: 'Du', look: null };
    if (me.look) { refreshHero(true); if (!me.startpaket) setTimeout(() => showCreator(false, true), 800); else setTimeout(startregionAnbieten, 1500); } else showCreator(true);
  });
  loadVillageState(); clearInterval(window.__villageTimer); clearInterval(window.__geredeTimer); geredeLaden(); window.__geredeTimer = setInterval(geredeLaden, 20 * 60000); window.__villageTimer = setInterval(() => { loadVillageState(); loadAmt(); beschCheck(); gildeCheck(); schlachtCheck(); hinweiseCheck(); postLaden(); }, 120000); setTimeout(hinweiseCheck, 3500); beschCheck(); setTimeout(gildeCheck, 4000); setTimeout(schlachtCheck, 2500);
  setTimeout(einfuehrungAnbieten, 9000);
  setTimeout(async () => { await checkAmtPopups(); if (amt?.offen?.length && !document.querySelector('.amt-overlay')) toast(`<b>Am Brett:</b> ${amt.offen.length === 1 ? 'Ein Aushang wartet' : amt.offen.length + ' Aushänge warten'} auf deine Entscheidung als Dorfmeister.`, 9000); }, 3000);
  const { data } = await db.rpc('get_my_village');
  village = Array.isArray(data) ? data[0] : data;
  $('who').textContent = village ? `Angemeldet als ${village.character_name}` : '';
  if (village) { scene.setLand(landFor(village)); scene.setStil(Number(village.id) === 2); } // gemaltes Dorfbild: zuerst nur Tannhöhe zum Ausprobieren
}
function stopGame() { $('game').hidden = true; $('auth-screen').hidden = false; $('password').value = ''; setPwVisible($('pw-toggle'), false); $('gear-menu').hidden = true; }
db.auth.onAuthStateChange((ev, session) => {
  if (ev === 'PASSWORD_RECOVERY') recovering = true;
  if (recovering) { if (session) showRecover(); return; }
  if (session) { klappUid = session.user?.id || ''; if ($('game').hidden) startGame(); } else stopGame();
});
setMode('login');

addEventListener('resize', () => hudMessen());

