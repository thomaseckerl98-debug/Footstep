// Charaktererstellung: Auswahl von Volk, Gesicht, Haut, Haaren, Bart, Augen und Umhang mit Live-Vorschau.
import { setMood } from './core.js?v=3';
import { HERKUNFT } from './rules.js?v=2';
import { RACES, FACES, SKINS, HAIRS, HAIR_STYLES, BEARDS, EYES, CLOAKS, DEFAULT_LOOK, randomLook, planFromLook, portraitSprite, sheetData, SW, SH, PW, PH } from './chars.js?v=24';
import { heroSprite, HERO_W, gearFromInventory } from './hero.js?v=21';

const START = { waldlaeufer: 'Bogen, Lederwams', krieger: 'Schwert, Kettenhemd', haendler: 'Dolch, feine Kleidung', gelehrter: 'Alte Chronik, Laterne', heiler: 'Kräutertasche, Seil', schurke: 'Dolch, Dietrich, dunkler Umhang' };
import { iconURL } from './kampf_icons.js?v=4';
const ROLE_ICON = { waldlaeufer: 'bogen', krieger: 'kurzschwert', haendler: 'gluecksklee', gelehrter: 'geisterlaterne', heiler: 'kraeuterbeutel', schurke: 'wurfmesser' };

const esc = (t) => String(t ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
let raf = 0;

export function openCreator({ root, name, look, first, roleFocus = false, onSave, onCancel, restoreMood, berufe = [], beruf = null }) {
  let L = { ...DEFAULT_LOOK, herkunft: 'waldlaeufer', ...(look || {}), beruf: beruf || '' };
  const FN = { anpacken: 'Anpacken', flink: 'Flink', spuren: 'Spuren lesen', heilkunde: 'Heilkunde', ueberreden: 'Überreden', einschuechtern: 'Einschüchtern', beruhigen: 'Beruhigen', feilschen: 'Feilschen', menschenkenntnis: 'Menschenkenntnis', altes_wissen: 'Altes Wissen' };
  const RES = { holz: 'Holz', stein: 'Stein', nahrung: 'Nahrung', waren: 'Werkzeug & Waren', stimmung: 'Stimmung', schutz: 'Schutz' };
  root.hidden = false;
  root.innerHTML = `
    <div class="cr-wrap">
      <header class="cr-head"><h1>${first ? 'Erschaffe deinen Charakter' : roleFocus ? 'Wähle deine Rolle' : 'Aussehen ändern'}</h1><p class="muted">${esc(name)}${first ? ' – so wirst du im Dorf gesehen. Ein Klick genügt, alles lässt sich später ändern.' : roleFocus ? ' – neu: Deine Rolle bestimmt Ausrüstung und Aussehen. Einmalig bekommst du ihre Startausrüstung.' : ''}</p></header>
      <div class="cr-body">
        <section class="cr-preview px-frame">
          <div class="cr-row"><canvas id="cr-portrait" width="${PW}" height="${PH}"></canvas><canvas id="cr-small" width="${SW}" height="${SH}"></canvas></div>
          <canvas id="cr-hero" width="170" height="140"></canvas>
          <p id="cr-race" class="small"></p>
        </section>
        <section class="cr-options px-frame" id="cr-options"></section>
      </div>
      <footer class="cr-foot">
        <button type="button" class="px-btn" id="cr-random">Zufall</button>
        ${first ? '' : '<button type="button" class="px-btn" id="cr-cancel">Abbrechen</button>'}
        <button type="button" class="px-btn primary" id="cr-save">${first ? 'Charakter erschaffen' : 'Speichern'}</button>
        <p class="msg" id="cr-msg"></p>
      </footer>
    </div>`;
  const opts = root.querySelector('#cr-options');
  const group = (title, key, entries, swatch) => {
    const g = document.createElement('div'); g.className = 'cr-group';
    const h = document.createElement('h3'); h.textContent = title; g.append(h);
    const row = document.createElement('div'); row.className = 'row';
    for (const [val, label, col] of entries) {
      const b = document.createElement('button'); b.type = 'button'; b.className = 'px-btn' + (swatch ? ' swatch' : '');
      b.dataset.key = key; b.dataset.val = String(val); b.title = label;
      if (swatch) b.style.background = col; else b.textContent = label;
      b.onclick = () => { L[key] = key === 'skin' ? Number(val) : val; if (key === 'race' && val === 'elf' && !['keiner', 'stoppel'].includes(L.beard)) L.beard = 'keiner'; refresh(); };
      row.append(b);
    }
    g.append(row); opts.append(g);
  };
  if (berufe.length) { // Beruf: frei aus allen Dorfberufen – bestimmt Arbeitsplatz, Würfe (+2) und doppeltes Üben
    const g = document.createElement('div'); g.className = 'cr-group cr-beruf'; const h = document.createElement('h3'); h.textContent = 'Beruf'; g.append(h);
    const sel = document.createElement('select'); sel.className = 'beruf-sel'; sel.id = 'cr-beruf-sel';
    sel.innerHTML = '<option value="">– Beruf wählen –</option>' + Object.entries(RES).map(([res, nm]) => { const js = berufe.filter((b) => b.res === res); return js.length ? `<optgroup label="${esc(nm)}">${js.map((b) => `<option value="${esc(b.job)}">${esc(b.job)}</option>`).join('')}</optgroup>` : ''; }).join('');
    sel.value = L.beruf || ''; sel.onchange = () => { L.beruf = sel.value; refresh(); };
    if (beruf && !first) { const hint = document.createElement('p'); hint.className = 'small muted'; hint.textContent = 'Den Beruf kannst du alle 7 Tage wechseln.'; g.append(hint); }
    g.append(sel); opts.append(g);
  }
  { // Herkunft: Hintergrund und Startausrüstung
    const g = document.createElement('div'); g.className = 'cr-group cr-roles'; const h = document.createElement('h3'); h.textContent = 'Herkunft'; g.append(h);
    const row = document.createElement('div'); row.className = 'cr-rolegrid';
    for (const [k, hk] of Object.entries(HERKUNFT)) {
      const b = document.createElement('button'); b.type = 'button'; b.className = 'px-btn cr-role'; b.dataset.key = 'herkunft'; b.dataset.val = k;
      b.innerHTML = `<img class="cr-ri" alt="" src="${iconURL(ROLE_ICON[k])}"><b>${esc(hk.name)}</b><span class="small">${esc(hk.desc)}</span><span class="small muted">Start: ${esc(START[k] || '')}</span>`;
      b.onclick = () => { L.herkunft = k; refresh(); }; row.append(b);
    }
    g.append(row); opts.append(g);
  }
  group('Volk', 'race', Object.entries(RACES).map(([k, r]) => [k, r.name]));
  group('Gesicht', 'face', Object.entries(FACES).map(([k, n]) => [k, n]));
  group('Hautfarbe', 'skin', SKINS.map((c, i) => [i, `Ton ${i + 1}`, c]), true);
  group('Haarfarbe', 'hair', Object.entries(HAIRS).map(([k, c]) => [k, k, c]), true);
  group('Frisur', 'hairStyle', Object.entries(HAIR_STYLES).map(([k, n]) => [k, n]));
  group('Bart', 'beard', Object.entries(BEARDS).map(([k, n]) => [k, n]));
  group('Augen', 'eyes', Object.entries(EYES).map(([k, c]) => [k, k, c]), true);
  group('Umhang', 'cloak', Object.entries(CLOAKS).map(([k, c]) => [k, k, c]), true);

  const pc = root.querySelector('#cr-portrait'), sc = root.querySelector('#cr-small'), hc = root.querySelector('#cr-hero');
  let sheet = null;
  function refresh() {
    setMood('mittag', 'sommer');
    const plan = planFromLook(L, name); plan.herkunft = L.herkunft; plan.gear = gearFromInventory(L.herkunft, null);
    pc.getContext('2d').putImageData(new ImageData(portraitSprite(plan).data, PW, PH), 0, 0);
    const sh = sheetData(plan); sheet = document.createElement('canvas'); sheet.width = sh.w; sheet.height = sh.h; sheet.getContext('2d').putImageData(new ImageData(sh.data, sh.w, sh.h), 0, 0);
    const hero = heroSprite(plan, 0, 'wache'), tmp = document.createElement('canvas'); tmp.width = HERO_W; tmp.height = 270; tmp.getContext('2d').putImageData(new ImageData(hero.data, HERO_W, 270), 0, 0);
    const hx = hc.getContext('2d'); hx.clearRect(0, 0, 170, 140); hx.drawImage(tmp, 10, 110, 170, 140, 0, 0, 170, 140);
    restoreMood?.();
    root.querySelectorAll('.cr-options .px-btn').forEach((b) => b.classList.toggle('on', String(L[b.dataset.key]) === b.dataset.val));
    const hk = HERKUNFT[L.herkunft], bf = berufe.find((b) => b.job === L.beruf);
    root.querySelector('#cr-race').innerHTML = (bf ? `<b>${esc(bf.job)}</b>: arbeitet ${bf.gebaeude_name ? 'im ' + esc(bf.gebaeude_name) : 'ohne feste Werkstatt'}, bringt dem Dorf ${esc(RES[bf.res] || bf.res)}. Würfe mit ${bf.fert.map((f) => esc(FN[f] || f)).join(' und ')} +2, doppeltes Üben bei ${esc(bf.uebung.join(', ') || '–')}.<br>` : (berufe.length ? '<b>Beruf</b>: noch keiner gewählt.<br>' : ''))
      + `<b>${esc(hk.name)}</b>: ${esc(hk.desc)}<br><span class="small">Startausrüstung: ${esc(START[L.herkunft] || '')}</span><br><b>${esc(RACES[L.race].name)}</b>: ${esc(RACES[L.race].desc)}<br><span class="muted small">Würfe hängen von deinen Fertigkeiten ab – die steigen durch Üben, Abenteuer und Kämpfe.</span>`;
  }
  const dirs = [0, 2, 1, 3];
  const loop = (t) => { raf = requestAnimationFrame(loop); if (!sheet) return; const c = sc.getContext('2d'); c.clearRect(0, 0, SW, SH); const d = dirs[Math.floor(t / 2400) % 4], f = Math.floor(t / 220) % 4; c.drawImage(sheet, f * SW, d * SH, SW, SH, 0, 0, SW, SH); };
  cancelAnimationFrame(raf); raf = requestAnimationFrame(loop);
  refresh();
  root.querySelector('#cr-random').onclick = () => { L = { ...randomLook(), herkunft: L.herkunft, beruf: L.beruf }; refresh(); };
  const close = () => { cancelAnimationFrame(raf); root.hidden = true; root.innerHTML = ''; };
  if (!first) root.querySelector('#cr-cancel').onclick = () => { close(); onCancel?.(); };
  if (roleFocus) root.querySelector('#cr-save').textContent = 'Rolle übernehmen';
  root.querySelector('#cr-save').onclick = async () => {
    const btn = root.querySelector('#cr-save'), msg = root.querySelector('#cr-msg');
    if (first && berufe.length && !L.beruf) { msg.textContent = 'Wähle noch einen Beruf – er bestimmt, wo du im Dorf arbeitest.'; msg.className = 'msg error'; return; }
    btn.disabled = true; msg.textContent = 'Speichere …'; msg.className = 'msg';
    try { await onSave({ ...L }); close(); } catch (e) { msg.textContent = 'Fehler: ' + (e.message || e); msg.className = 'msg error'; btn.disabled = false; }
  };
}
