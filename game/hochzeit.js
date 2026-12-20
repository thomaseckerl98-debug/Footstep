// Mossheart: Hochzeit – Einladungskarte und Feier-Screen (Pixel-Szene bei Nacht mit Laternen, Feuern, Blüten und Gästen)
import { planFromLook, sheetData, portraitSprite, randomLook, SW, SH, PW, PH } from './chars.js?v=19';
import { setMood } from './world.js?v=18';
// Figuren in warmem Licht malen, danach stellt die App die Stimmung des Dorfs wieder her
let restore = null;
const hell = (fn) => { setMood('mittag', 'sommer'); try { return fn(); } finally { restore?.(); } };

const esc = (t) => String(t ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const uhr = (iso) => new Date(iso).toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' });
const tag = (iso) => new Date(iso).toLocaleDateString('de-DE', { weekday: 'long', day: 'numeric', month: 'long' });
const sheetCv = (look, name) => { const sh = hell(() => sheetData(planFromLook(look || {}, name))), cv = document.createElement('canvas'); cv.width = sh.w; cv.height = sh.h; cv.getContext('2d').putImageData(new ImageData(sh.data, sh.w, sh.h), 0, 0); return cv; };
const portraitCv = (look, name) => { const cv = document.createElement('canvas'); cv.width = PW; cv.height = PH; cv.getContext('2d').putImageData(new ImageData(hell(() => portraitSprite(planFromLook(look || {}, name))).data, PW, PH), 0, 0); return cv; };
let rnd = 7; const R = () => ((rnd = (rnd * 16807) % 2147483647) / 2147483647);

/* ---------------- Einladung (vor der Feier) ---------------- */
export function hochzeitEinladung(st, { rpc, toast, onChange, restoreMood }) {
  restore = restoreMood;
  const ov = document.createElement('div'); ov.className = 'hz-ov hz-karte-ov';
  const zu = st.gaeste.filter((g) => g).map((g) => g.name);
  ov.innerHTML = `<div class="hz-karte">
    <div class="hz-ranke"></div>
    <div class="hz-klein">Einladung zur Hochzeit</div>
    <div class="hz-paar"><span>${esc(st.b.name)}</span><i>&amp;</i><span>${esc(st.a.name)}</span></div>
    <div class="hz-portraits"></div>
    <div class="hz-wann">${esc(tag(st.am))} · ${uhr(st.am)} Uhr<br>auf dem Festplatz von ${esc(st.ort_name)}</div>
    <div class="hz-count"></div>
    <div class="hz-zu">${zu.length ? 'Zugesagt: ' + esc(zu.join(', ')) : 'Noch hat niemand zugesagt – sei die oder der Erste.'}</div>
    <div class="hz-knoepfe"></div>
    <div class="hz-ranke unten"></div></div>`;
  const pt = ov.querySelector('.hz-portraits');
  for (const p of [st.b, st.a]) { const f = document.createElement('div'); f.className = 'hz-rahmen'; f.append(portraitCv(p.look, p.name)); pt.append(f); }
  const cnt = ov.querySelector('.hz-count');
  const tick = () => { const ms = new Date(st.am) - Date.now(); if (ms <= 0) { cnt.textContent = 'Die Feier beginnt jetzt!'; return; } const h = Math.floor(ms / 36e5), m = Math.floor((ms % 36e5) / 6e4); const t = Math.floor(h / 24); cnt.textContent = `Noch ${h >= 24 ? t + (t === 1 ? ' Tag ' : ' Tage ') + (h % 24) + ' Std.' : h + ' Std. ' + m + ' Min.'}`; };
  tick(); const iv = setInterval(tick, 30000);
  const kn = ov.querySelector('.hz-knoepfe');
  const zu_b = document.createElement('button'); zu_b.className = 'hz-btn gold';
  zu_b.textContent = st.brautpaar ? 'Wir freuen uns auf euch!' : st.zugesagt ? 'Du hast zugesagt ✓' : 'Ich komme!';
  zu_b.disabled = st.brautpaar || st.zugesagt;
  zu_b.onclick = async () => { const { error } = await rpc('hochzeit_zusagen'); if (error) return toast(esc(error.message), 5000); zu_b.textContent = 'Du hast zugesagt ✓'; zu_b.disabled = true; toast('Du stehst auf der Gästeliste. Wenn die Feier beginnt, bekommst du Bescheid.', 6000); onChange?.(); };
  const zu_x = document.createElement('button'); zu_x.className = 'hz-btn'; zu_x.textContent = 'Schließen';
  const close = () => { clearInterval(iv); ov.remove(); };
  zu_x.onclick = close; ov.onclick = (e) => { if (e.target === ov) close(); };
  kn.append(zu_b, zu_x);
  document.body.append(ov);
}

/* ---------------- Die Feier ---------------- */
export function hochzeitFeier(st, { rpc, toast, onChange, reload, restoreMood }) {
  restore = restoreMood;
  const W = 320, H = 180;
  const ov = document.createElement('div'); ov.className = 'hz-ov hz-feier';
  ov.innerHTML = `<canvas class="hz-cv" width="${W}" height="${H}"></canvas>
    <div class="hz-titel"><div class="hz-klein">Hochzeit in ${esc(st.ort_name)} · ${esc(tag(st.am))}</div>
      <div class="hz-zeile"><div class="hz-rahmen l"></div><div class="hz-namen"><span>${esc(st.b.name)}</span><i>&amp;</i><span>${esc(st.a.name)}</span></div><div class="hz-rahmen r"></div></div></div>
    <div class="hz-wuensche"></div>
    <div class="hz-unten"><div class="hz-umzug"></div><div class="hz-leiste"></div></div>
    <button class="hz-zu" title="Schließen">✕</button>`;
  ov.querySelector('.hz-rahmen.l').append(portraitCv(st.b.look, st.b.name));
  ov.querySelector('.hz-rahmen.r').append(portraitCv(st.a.look, st.a.name));
  document.body.append(ov);
  const cv = ov.querySelector('.hz-cv'), x = cv.getContext('2d'); x.imageSmoothingEnabled = false;

  // Figuren: Brautpaar, Spieler-Gäste, dazu Leute aus dem Dorf
  rnd = 11;
  const paar = [sheetCv(st.b.look, st.b.name), sheetCv(st.a.look, st.a.name)];
  const gaeste = st.gaeste.filter((g) => g.dabei || g.zugesagt !== false).map((g) => ({ cv: sheetCv(g.look, g.name), name: g.name, spieler: true }));
  if (!st.brautpaar && st.dabei && !st.gaeste.some((g) => g.name === st.ich)) { /* eigener Eintrag kommt mit dem Status */ }
  while (gaeste.length < 16) { const lk = randomLook(); gaeste.push({ cv: sheetCv(lk, ''), name: '', spieler: false }); }
  const plaetze = [];
  for (let i = 0; i < gaeste.length; i++) {
    const seite = i % 2 ? 1 : -1, reihe = Math.floor(i / 6), k = Math.floor(i / 2) % 3;
    plaetze.push({ g: gaeste[i], x: 160 + seite * (34 + k * 17 + reihe * 9 + (R() * 6 - 3)), y: 143 + reihe * 13 + k * 2 + R() * 3, ph: R() * 6, tanz: R() < 0.55, dir: R() < 0.5 ? 1 : (seite < 0 ? 2 : 3) });
  }
  plaetze.sort((a, b) => a.y - b.y);

  // Hintergrund einmal vorzeichnen
  const bg = document.createElement('canvas'); bg.width = W; bg.height = H; const b = bg.getContext('2d');
  const sky = b.createLinearGradient(0, 0, 0, 120); sky.addColorStop(0, '#0b0d26'); sky.addColorStop(0.6, '#241a46'); sky.addColorStop(1, '#4a2e58');
  b.fillStyle = sky; b.fillRect(0, 0, W, 120);
  // Mond
  b.fillStyle = '#f4ecd0'; b.beginPath(); b.arc(268, 26, 9, 0, 7); b.fill(); b.fillStyle = '#e6dcbc'; b.fillRect(264, 23, 2, 2); b.fillRect(270, 28, 3, 2);
  // Berge
  const berg = (pts, col, schnee) => { b.fillStyle = col; b.beginPath(); b.moveTo(0, 120); for (const [px, py] of pts) b.lineTo(px, py); b.lineTo(W, 120); b.fill(); if (schnee) { b.fillStyle = schnee; for (const [px, py] of pts) if (py < 70) { b.beginPath(); b.moveTo(px - 7, py + 7); b.lineTo(px, py); b.lineTo(px + 7, py + 7); b.fill(); } } };
  berg([[0, 80], [30, 62], [58, 76], [92, 48], [126, 70], [160, 56], [196, 74], [232, 44], [268, 68], [300, 58], [320, 70]], '#2c2a4e', '#a8acd0');
  berg([[0, 96], [40, 86], [80, 94], [120, 84], [170, 92], [210, 82], [260, 92], [320, 86]], '#1e2238');
  // Waldkante
  b.fillStyle = '#121c1c'; for (let i = 0; i < W; i += 5) { const h = 10 + ((i * 37) % 9); b.beginPath(); b.moveTo(i - 3, 112); b.lineTo(i + 1, 112 - h); b.lineTo(i + 5, 112); b.fill(); }
  // Schnee und Festplatz
  const boden = b.createLinearGradient(0, 110, 0, H); boden.addColorStop(0, '#8e98b8'); boden.addColorStop(1, '#c8d0e4'); b.fillStyle = boden; b.fillRect(0, 110, W, H - 110);
  b.fillStyle = 'rgba(255,190,110,0.18)'; b.beginPath(); b.ellipse(160, 148, 120, 26, 0, 0, 7); b.fill();
  b.fillStyle = '#6a4a32'; b.fillRect(110, 134, 100, 3); // Tanzboden-Kante
  // Lange Tafel links
  b.fillStyle = '#5a3e28'; b.fillRect(8, 128, 46, 4); b.fillStyle = '#3e2a1c'; b.fillRect(10, 132, 2, 6); b.fillRect(50, 132, 2, 6);
  for (let i = 0; i < 6; i++) { b.fillStyle = ['#c8a040', '#e0d8c0', '#a04a3a'][i % 3]; b.fillRect(12 + i * 7, 125, 3, 3); }
  // Pfosten der Lichterketten
  const pfosten = [[18, 118], [104, 112], [216, 112], [302, 118]];
  b.fillStyle = '#3e2a1c'; for (const [px, py] of pfosten) b.fillRect(px - 1, py - 70, 2, 70);
  // Laternen-Ketten (Positionen merken)
  const laternen = [];
  for (let s = 0; s < pfosten.length - 1; s++) {
    const [x0, y0] = pfosten[s], [x1, y1] = pfosten[s + 1], top0 = y0 - 68, top1 = y1 - 68;
    b.strokeStyle = '#2a1e16'; b.beginPath();
    for (let t = 0; t <= 1.0001; t += 0.02) { const px = x0 + (x1 - x0) * t, py = top0 + (top1 - top0) * t + Math.sin(t * Math.PI) * 14; t === 0 ? b.moveTo(px, py) : b.lineTo(px, py); if (Math.abs((t * 100) % 12.5) < 1) laternen.push({ x: px, y: py + 1, c: ['#ffb84a', '#ff7a4a', '#ffe07a', '#ff9ac0'][laternen.length % 4], ph: laternen.length }); }
    b.stroke();
  }
  // Blumenbogen
  const bx = 160, by = 134;
  b.fillStyle = '#5a3e28'; b.fillRect(bx - 18, by - 38, 3, 38); b.fillRect(bx + 15, by - 38, 3, 38);
  for (let a = 0; a <= Math.PI; a += 0.06) { const px = bx + Math.cos(a) * 17, py = by - 38 - Math.sin(a) * 12; for (let k = 0; k < 3; k++) { b.fillStyle = (k + Math.round(a * 20)) % 3 === 0 ? '#3e6a3a' : (k + Math.round(a * 13)) % 2 ? '#f6c8d8' : '#fff4f0'; b.fillRect(Math.round(px + (k - 1) * 1.5), Math.round(py + (k % 2)), 2, 2); } }
  for (let k = 0; k < 38; k += 3) for (const sx of [bx - 17, bx + 16]) { b.fillStyle = k % 2 ? '#f6c8d8' : '#3e6a3a'; b.fillRect(sx + (k % 2), by - k, 2, 2); }

  // Teilchen
  const teile = [];
  const neu = (art) => { if (art === 'schnee') return { art, x: R() * W, y: -2, vx: 0.05 - R() * 0.1, vy: 0.15 + R() * 0.15 }; if (art === 'blatt') return { art, x: R() * W, y: -2, vx: 0.2 - R() * 0.4, vy: 0.25 + R() * 0.2, c: R() < 0.5 ? '#ffc8dc' : '#fff4f4', ph: R() * 6 }; if (art === 'laterne') return { art, x: 40 + R() * 240, y: 120, vx: 0.04 - R() * 0.08, vy: -0.12 - R() * 0.08, ph: R() * 6 }; return null; };
  for (let i = 0; i < 60; i++) { const t = neu(i % 3 ? 'schnee' : 'blatt'); t.y = R() * H; teile.push(t); }
  for (let i = 0; i < 5; i++) { const t = neu('laterne'); t.y = 30 + R() * 80; teile.push(t); }
  const funken = [];
  const feuer = [[64, 150], [256, 150]];
  const herzen = [];
  const burst = (cx, cy, n = 60) => { for (let i = 0; i < n; i++) { const a = R() * 6.28, v = 0.5 + R() * 1.6; funken.push({ x: cx, y: cy, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 0.6, t: 60 + R() * 40, c: ['#ffe07a', '#ffb84a', '#ff9ac0', '#fff'][i % 4] }); } };

  let f = 0, raf = 0, lebt = true;
  const frame = () => {
    if (!lebt) return; f++;
    x.drawImage(bg, 0, 0);
    // Sterne
    for (let i = 0; i < 46; i++) { const sx = (i * 71) % W, sy = (i * 37) % 70; const tw = Math.sin(f * 0.05 + i) > 0.6; x.fillStyle = tw ? '#ffffff' : '#9aa0d0'; x.fillRect(sx, sy, 1, 1); }
    // Licht der Laternen
    x.globalCompositeOperation = 'lighter';
    for (const l of laternen) { const g = x.createRadialGradient(l.x, l.y + 3, 0, l.x, l.y + 3, 14); g.addColorStop(0, 'rgba(255,170,80,0.32)'); g.addColorStop(1, 'rgba(255,170,80,0)'); x.fillStyle = g; x.fillRect(l.x - 14, l.y - 11, 28, 28); }
    for (const [fx, fy] of feuer) { const fl = 34 + Math.sin(f * 0.3) * 3; const g = x.createRadialGradient(fx, fy - 6, 0, fx, fy - 6, fl); g.addColorStop(0, 'rgba(255,150,60,0.45)'); g.addColorStop(1, 'rgba(255,120,40,0)'); x.fillStyle = g; x.fillRect(fx - fl, fy - 6 - fl, fl * 2, fl * 2); }
    x.globalCompositeOperation = 'source-over';
    for (const l of laternen) { const sw = Math.round(Math.sin(f * 0.04 + l.ph) * 1); x.fillStyle = '#2a1e16'; x.fillRect(l.x + sw, l.y, 1, 2); x.fillStyle = l.c; x.fillRect(l.x - 1 + sw, l.y + 2, 3, 4); x.fillStyle = '#fff4c0'; x.fillRect(l.x + sw, l.y + 3, 1, 2); }
    // Feuer
    for (const [fx, fy] of feuer) {
      x.fillStyle = '#3e2a1c'; x.fillRect(fx - 6, fy, 12, 2); x.fillRect(fx - 4, fy - 1, 8, 1);
      for (let k = 0; k < 9; k++) { const h = 4 + ((k * 7 + f) % 6) + (k % 3 === 1 ? 3 : 0); x.fillStyle = k % 3 === 1 ? '#ffe07a' : k % 2 ? '#ff9a3a' : '#e8582a'; x.fillRect(fx - 4 + k, fy - h, 1, h); }
      if (f % 3 === 0) funken.push({ x: fx + (R() * 6 - 3), y: fy - 8, vx: R() * 0.4 - 0.2, vy: -0.5 - R() * 0.6, t: 40 + R() * 30, c: '#ffb84a' });
    }
    // Figuren
    const zeichne = (sheet, px, py, dir, tanz, ph) => {
      const col = tanz ? Math.floor((f / 8 + ph) % 4) : 4 + Math.floor((f / 30 + ph) % 2);
      const hop = tanz ? Math.round(Math.abs(Math.sin(f / 8 + ph)) * 2) : 0;
      x.fillStyle = 'rgba(20,20,40,0.25)'; x.fillRect(Math.round(px - 4), Math.round(py), 8, 2);
      x.drawImage(sheet, col * SW, dir * SH, SW, SH, Math.round(px - SW / 2), Math.round(py - SH + 2 - hop), SW, SH);
    };
    const hinter = plaetze.filter((p) => p.y < by), vor = plaetze.filter((p) => p.y >= by);
    for (const p of hinter) zeichne(p.g.cv, p.x, p.y, p.dir, p.tanz, p.ph);
    zeichne(paar[0], bx - 6, by + 1, 0, false, 0); zeichne(paar[1], bx + 6, by + 1, 0, false, 1);
    for (const p of vor) zeichne(p.g.cv, p.x, p.y, p.dir, p.tanz, p.ph);
    // Herzen über dem Paar
    if (f % 50 === 0) herzen.push({ x: bx + (R() * 10 - 5), y: by - 22, t: 90 });
    for (const h of herzen) { h.y -= 0.25; h.t--; x.fillStyle = h.t > 30 ? '#ff6a8a' : 'rgba(255,106,138,' + h.t / 30 + ')'; const hx = Math.round(h.x + Math.sin(h.t / 10)), hy = Math.round(h.y); x.fillRect(hx - 2, hy, 2, 2); x.fillRect(hx + 1, hy, 2, 2); x.fillRect(hx - 2, hy + 1, 5, 2); x.fillRect(hx - 1, hy + 3, 3, 1); x.fillRect(hx, hy + 4, 1, 1); }
    for (let i = herzen.length - 1; i >= 0; i--) if (herzen[i].t <= 0) herzen.splice(i, 1);
    // Teilchen
    for (const t of teile) {
      t.x += t.vx + (t.art === 'blatt' ? Math.sin(f * 0.03 + t.ph) * 0.2 : 0); t.y += t.vy;
      if (t.art === 'laterne') { t.x += Math.sin(f * 0.01 + t.ph) * 0.05; const g = x.createRadialGradient(t.x, t.y, 0, t.x, t.y, 5); g.addColorStop(0, 'rgba(255,190,90,0.6)'); g.addColorStop(1, 'rgba(255,190,90,0)'); x.fillStyle = g; x.fillRect(t.x - 5, t.y - 5, 10, 10); x.fillStyle = '#ffcf6a'; x.fillRect(Math.round(t.x) - 1, Math.round(t.y) - 1, 2, 3); if (t.y < -6) Object.assign(t, neu('laterne')); continue; }
      x.fillStyle = t.art === 'schnee' ? '#f4f6ff' : t.c; x.fillRect(Math.round(t.x), Math.round(t.y), t.art === 'blatt' ? 2 : 1, 1);
      if (t.y > H || t.x < -4 || t.x > W + 4) Object.assign(t, neu(t.art));
    }
    for (const s of funken) { s.x += s.vx; s.y += s.vy; s.vy += 0.015; s.t--; x.fillStyle = s.c; x.globalAlpha = Math.max(0, Math.min(1, s.t / 30)); x.fillRect(Math.round(s.x), Math.round(s.y), 1, 1); }
    x.globalAlpha = 1;
    for (let i = funken.length - 1; i >= 0; i--) if (funken[i].t <= 0) funken.splice(i, 1);
    if (f % 420 === 0) burst(60 + R() * 200, 30 + R() * 30, 50);
    raf = requestAnimationFrame(frame);
  };
  raf = requestAnimationFrame(frame);

  // Glückwünsche
  const wb = ov.querySelector('.hz-wuensche');
  let liste = st.gaeste.filter((g) => g.wunsch).map((g) => ({ name: g.name, text: g.wunsch }));
  let wi = 0;
  const zeigeWunsch = () => {
    if (!liste.length) { wb.innerHTML = '<span class="hz-leer">Noch keine Glückwünsche – schreib den ersten!</span>'; return; }
    const w = liste[wi++ % liste.length]; wb.innerHTML = `<span class="hz-w">„${esc(w.text)}“</span><span class="hz-von">– ${esc(w.name)}</span>`;
    wb.classList.remove('an'); void wb.offsetWidth; wb.classList.add('an');
  };
  zeigeWunsch(); const wiv = setInterval(zeigeWunsch, 6000);

  // Leiste
  const lei = ov.querySelector('.hz-leiste');
  const inp = document.createElement('input'); inp.maxLength = 140; inp.placeholder = st.brautpaar ? 'Ein Wort an eure Gäste …' : 'Dein Glückwunsch an das Brautpaar …'; inp.value = st.mein_wunsch || '';
  const mit = document.createElement('button'); mit.className = 'hz-btn gold';
  const label = () => (st.dabei || st.brautpaar ? 'Glückwunsch senden' : 'Mitfeiern');
  mit.textContent = label();
  mit.onclick = async () => {
    const { data: r, error } = await rpc('hochzeit_mitfeiern', { p_wunsch: inp.value });
    if (error) return toast(esc(error.message), 6000);
    if (r?.neu) { toast('Du feierst mit! Das Dorf freut sich über jeden Gast.', 6000); burst(160, 90, 90); }
    st.dabei = true; mit.textContent = label();
    if (inp.value.trim()) { liste = liste.filter((w) => w.name !== (st.ich || 'Du')); liste.unshift({ name: st.ich || 'Du', text: inp.value.trim() }); wi = 0; zeigeWunsch(); }
    onChange?.();
  };
  const toast_b = document.createElement('button'); toast_b.className = 'hz-btn'; toast_b.textContent = 'Anstoßen!';
  toast_b.onclick = () => { burst(100 + R() * 120, 40 + R() * 30, 70); for (let i = 0; i < 4; i++) herzen.push({ x: bx + (R() * 30 - 15), y: by - 20, t: 90 }); };
  lei.append(inp, mit, toast_b);

  // Umzugsangebot (nur für die oder den Zweiten)
  if (st.umzug) {
    const u = ov.querySelector('.hz-umzug'), z = st.umzug;
    u.innerHTML = `<b>Zu ${esc(z.partner)} nach ${esc(z.dorf)} ziehen?</b><span>Ab heute seid ihr verheiratet. Du kannst sofort zu ${esc(z.partner)} ziehen – ohne Reise. Dein Ansehen beginnt in ${esc(z.dorf)} neu${z.meister ? ', und dein Amt als Dorfmeister legst du nieder' : ''}. Dein bisheriges Dorf lebt ohne dich weiter.</span>`;
    const ja = document.createElement('button'); ja.className = 'hz-btn gold'; ja.textContent = 'Ja, wir ziehen zusammen';
    const spaeter = document.createElement('button'); spaeter.className = 'hz-btn'; spaeter.textContent = 'Später';
    const nein = document.createElement('button'); nein.className = 'hz-btn'; nein.textContent = 'Ich bleibe, wo ich bin';
    ja.onclick = async () => { const { data: r, error } = await rpc('hochzeit_umzug', { p_annehmen: true }); if (error) return toast(esc(error.message), 6000); toast(esc(r.text), 6000); u.remove(); burst(160, 80, 120); setTimeout(() => reload?.(), 2500); };
    nein.onclick = async () => { const { data: r, error } = await rpc('hochzeit_umzug', { p_annehmen: false }); if (error) return toast(esc(error.message), 6000); toast(esc(r.text), 6000); u.remove(); onChange?.(); };
    spaeter.onclick = () => u.remove();
    const row = document.createElement('div'); row.className = 'hz-knoepfe'; row.append(ja, spaeter, nein); u.append(row);
  } else ov.querySelector('.hz-umzug').remove();

  const close = () => { lebt = false; cancelAnimationFrame(raf); clearInterval(wiv); ov.remove(); };
  ov.querySelector('.hz-zu').onclick = close;
  document.addEventListener('keydown', function esc_(e) { if (e.key === 'Escape') { close(); document.removeEventListener('keydown', esc_); } });
  setTimeout(() => burst(160, 70, 120), 600);
  return close;
}
