// Alltag auf der Weltkarte: Tag und Nacht, Lichter, Fischerboote, Zugvögel und das, was jedes Reich ausmacht.
// Alles wird aus Uhrzeit und Ort berechnet, darum sehen alle Spieler dasselbe. Nichts davon ist eine Meldung, man sieht es nur, wenn man hinsieht.
import { punkt } from './welt_gelaende.js?v=12';
const TAU = Math.PI * 2;
const zz = (n) => { const x = Math.sin(n * 127.1 + 11.7) * 43758.5453; return x - Math.floor(x); };
const hs = (t) => { let h = 7; for (const c of String(t)) h = (h * 31 + c.charCodeAt(0)) % 99991; return h; };
// Reisende schaffen etwa 20 Schritte je Minute. Alles, was läuft, reitet oder rudert, hält sich an dieses Maß
const GANG = 0.00034, RITT = 0.0009, RUDER = 0.0006;
const SONNE = { winter: [8, 16.6], fruehling: [6.5, 19.6], sommer: [5.2, 21.4], herbst: [7.2, 18.2] };
export function dunkelheit(stunde, jz = 'winter') { const [a, b] = SONNE[jz] || SONNE.winter, f = (x) => Math.max(0, Math.min(1, x)); return Math.max(f((a + 0.5 - stunde) / 1.2), f((stunde - b + 0.5) / 1.2)); }

export class Leben {
  constructor(karte) { this.k = karte; this.kueste = new Map(); this.bahn = null; }
  // Nächstes offenes Wasser bei einem Ort (einmal je Ort gesucht, höchstens zwei je Bild)
  ufer(o) {
    if (this.kueste.has(o.id)) return this.kueste.get(o.id);
    if (this.suche <= 0) return null; this.suche--;
    let best = null;
    for (let w = 0; w < 16 && !best; w++) { const a = (w * 7 % 16) / 16 * TAU; for (let r = 24; r <= 216; r += 12) { const x = o.x + Math.cos(a) * r, y = o.y + Math.sin(a) * r; if (punkt(x, y).wasser === 1) { const X = x + Math.cos(a) * 85, Y = y + Math.sin(a) * 85; if (punkt(X, Y).wasser === 1 && punkt((x + X) / 2, (y + Y) / 2).wasser === 1) best = { x, y, X, Y, a }; break; } } }
    this.kueste.set(o.id, best); return best;
  }
  sicht(x, y, r = 40) { const k = this.k, X = k.sx(x), Y = k.sy(y); return X > -r && Y > -r && X < k.W + r && Y < k.H + r ? [X, Y] : null; }
  // Farbe in der Dunkelheit: dunkler und etwas blauer
  ton(f) { const n = Math.round((this.nacht || 0) * 10) / 10; if (!n || f[0] !== '#') return f; const key = f + n; if (!this.toene || this.toene.size > 600) this.toene = new Map(); let r = this.toene.get(key); if (!r) { const v = parseInt(f.slice(1), 16); r = `rgb(${Math.round((v >> 16) * (1 - 0.5 * n))},${Math.round(((v >> 8) & 255) * (1 - 0.44 * n))},${Math.round((v & 255) * (1 - 0.24 * n))})`; this.toene.set(key, r); } return r; }
  // Warmer Schein, zur Mitte hin stärker. Nicht aufhellend, sonst wird er auf Schnee zu einer weißen Kugel
  licht(c, X, Y, r, a = 1, f = '255,176,84') { let b = this.schein?.[f]; if (!b) { b = document.createElement('canvas'); b.width = b.height = 48; const g = b.getContext('2d'), v = g.createRadialGradient(24, 24, 0, 24, 24, 24); v.addColorStop(0, `rgba(${f},.62)`); v.addColorStop(0.35, `rgba(${f},.26)`); v.addColorStop(1, `rgba(${f},0)`); g.fillStyle = v; g.fillRect(0, 0, 48, 48); (this.schein ||= {})[f] = b; } const al = c.globalAlpha; c.globalAlpha = al * Math.max(0, Math.min(1, a)); c.drawImage(b, X - r * 1.3, Y - r * 1.3, r * 2.6, r * 2.6); c.globalAlpha = al; }
  zeichne(c, s, t, now, sturm) {
    const k = this.k, d = new Date(now), h = d.getHours() + d.getMinutes() / 60, jz = k.jz, nacht = dunkelheit(h, jz); this.h = h; this.nacht = nacht; this.suche = 2;
    if (nacht > 0) { c.fillStyle = `rgba(13,20,54,${0.44 * nacht})`; c.fillRect(k.sx(k.x0), k.sy(0), k.b * s, k.hh * s); }
    const wach = h < 5 ? 0.14 : h < 8 ? 0.55 : h < 17 ? 0.8 : h < 21.5 ? 0.95 : h < 23 ? 0.5 : 0.22;
    for (const o of k.daten.orte) {
      if (o.art === 'sonder') continue; const q = this.sicht(o.x, o.y, 90 * s + 20); if (!q) continue;
      if (nacht > 0.05) {
        const R = (k.bilder.get(o.id)?.r || 24) * 0.9;
        if (s < 0.42) this.licht(c, q[0], q[1], Math.max(5, R * s * 1.5), nacht * wach);
        else { const fe = k.bilder.get(o.id)?.fenster || [], g0 = hs(o.id) % 977; for (let i = 0; i < fe.length; i++) { const g = g0 + i * 7.31; if (zz(g) > wach) continue; const X = q[0] + fe[i][0] * s, Y = q[1] + fe[i][1] * s, fl = 0.85 + 0.15 * Math.sin(t / 700 + g); if (i % 3 === 0) this.licht(c, X, Y, Math.max(3, 5 * s), nacht * fl * 0.8); c.fillStyle = `rgba(255,214,130,${0.95 * nacht})`; c.fillRect(Math.round(X - 0.5 * s), Math.round(Y), Math.max(1, Math.round(s * 0.9)), Math.max(1, Math.round(s * 0.9))); } }
      }
      if (s > 0.5 && !sturm && ['insel', 'hafen', 'kueste', 'fjord'].includes(o.landschaft)) { const u = this.ufer(o); if (u) this.fischer(c, s, t, h, o, u, nacht); }
    }
    this.voegel(c, s, t, now, jz); if (!sturm) this.wal(c, s, t, now);
    for (const [id, r] of Object.entries(k.daten.reiche)) { const o = r.sitz && k.byId.get(r.sitz); if (!o) continue; const fest = r.fest_seit && now - Date.parse(r.fest_seit) < 26 * 3600e3 && now >= Date.parse(r.fest_seit); if (s > 0.3) this.fahne(c, s, t, o, r.farbe || '#d8a531'); try { this[id]?.(c, s, t, o, fest, r, sturm, now); } catch (e) { if (!this.gemeldet) { this.gemeldet = true; console.warn('Leben', id, e); } } }
  }
  /* ── Alltag ── */
  kahn(c, X, Y, m, dir, segel, lampe) { c.save(); c.translate(Math.round(X), Math.round(Y)); c.scale(m * dir, m); c.fillStyle = '#6a4628'; c.fillRect(-4, 0, 8, 1); c.fillStyle = '#4a301c'; c.fillRect(-3, 1, 6, 1); if (segel) { c.fillStyle = '#3a2a1a'; c.fillRect(0, -7, 1, 7); c.fillStyle = segel; for (let i = 0; i < 5; i++) c.fillRect(1, -6 + i, 1 + i * 0.7, 1); } else { c.fillStyle = '#2a2018'; c.fillRect(-1, -3, 2, 3); } c.restore(); if (lampe) { this.licht(c, X + 4 * m * dir, Y - m, 7 * m, lampe); c.fillStyle = '#ffe2a0'; c.fillRect(Math.round(X + 4 * m * dir), Math.round(Y - m), Math.ceil(m), Math.ceil(m)); } }
  fischer(c, s, t, h, o, u, nacht) { // früh hinaus, am Nachmittag heim
    const g = hs(o.id), n = 1 + g % 3, m = Math.max(0.8, Math.min(2, s));
    for (let i = 0; i < n; i++) {
      const ab = 5 + zz(g + i) * 2.5, an = 15 + zz(g + i + 9) * 3; let p = 0; if (h > ab && h < an) p = Math.min(1, (h - ab) / 1.2, (an - h) / 1.2); if (p <= 0.02) { if (s > 0.9) { const q = this.sicht(u.x + Math.cos(u.a + 1.57) * (i * 9 - 6), u.y + Math.sin(u.a + 1.57) * (i * 9 - 6)); if (q) this.kahn(c, q[0], q[1] + Math.sin(t / 700 + i) * 0.6, m, i % 2 ? 1 : -1, null, 0); } continue; }
      const ss = Math.sin(t / 42000 + i * 2.1 + g), x = u.x + (u.X - u.x) * p * (0.7 + 0.3 * zz(g + i + 4)) + Math.cos(u.a + 1.57) * (ss * 16 + (i - 1) * 20) * p, y = u.y + (u.Y - u.y) * p * (0.7 + 0.3 * zz(g + i + 4)) + Math.sin(u.a + 1.57) * (ss * 16 + (i - 1) * 20) * p, q = this.sicht(x, y); if (!q) continue;
      this.kahn(c, q[0], q[1] + Math.sin(t / 600 + i) * 0.7, m, Math.cos(t / 42000 + i * 2.1 + g) > 0 ? 1 : -1, '#efe6d0', nacht > 0.3 ? nacht : 0);
    }
    if (s > 0.8 && nacht < 0.5) for (let i = 0; i < 3; i++) this.vogel(c, this.k.sx(u.x + Math.cos(t / 2600 + i * 2 + g) * 26), this.k.sy(u.y + Math.sin(t / 2600 + i * 2 + g) * 13 - 14), s, t + i * 130, '#ffffff');
  }
  vogel(c, X, Y, s, t, f) { const m = Math.max(1, Math.min(2.2, s * 1.1)), w = Math.sin(t / 130) > 0 ? -1 : 1; c.fillStyle = f; c.fillRect(Math.round(X), Math.round(Y), Math.ceil(m), Math.ceil(m)); c.fillRect(Math.round(X - 2 * m), Math.round(Y + w * m), Math.ceil(2 * m), Math.ceil(m * 0.8)); c.fillRect(Math.round(X + m), Math.round(Y + w * m), Math.ceil(2 * m), Math.ceil(m * 0.8)); }
  voegel(c, s, t, now, jz) { // ab und zu zieht ein Schwarm über das Land: im Herbst nach Süden, im Frühling heim
    const P = 240000, n = Math.floor(now / P), p = (now % P) / 100000; if (p > 1 || this.nacht > 0.7) return;
    const sued = jz === 'herbst' || (jz !== 'fruehling' && zz(n) < 0.5), x0 = 300 + zz(n + 1) * 4800, dx = (zz(n + 2) - 0.5) * 1800, y = sued ? -100 + p * 3200 : 3100 - p * 3200, x = x0 + dx * p, v = sued ? -1 : 1;
    for (let i = -5; i <= 5; i++) { const q = this.sicht(x + i * 13, y + Math.abs(i) * 11 * v); if (q) this.vogel(c, q[0], q[1], s, t + i * 90, '#2e2a28'); }
  }
  wal(c, s, t, now) {
    if (s < 0.3) return; const n = Math.floor(now / 420000), x = -1380 + zz(n) * 1300, y = 250 + zz(n + 5) * 2500, p = ((t / 1000) % 13), q = this.sicht(x, y); if (!q || punkt(x, y).wasser !== 1 || p > 5) return;
    const m = Math.max(1, s * 1.4), a = Math.sin(p / 5 * Math.PI); c.globalAlpha = a; c.fillStyle = '#26384a'; c.beginPath(); c.ellipse(q[0], q[1], 11 * m, 3.4 * m * a, 0, Math.PI, 0); c.fill(); c.fillStyle = '#eef6fa'; for (let i = 0; i < 9; i++) c.fillRect(Math.round(q[0] - 5 * m + Math.sin(i * 2 + t / 90) * (i * 0.5) * m), Math.round(q[1] - (4 + i * 1.1) * m * a), Math.ceil(m * 0.8), Math.ceil(m * 0.8)); c.fillStyle = 'rgba(230,244,250,.5)'; c.fillRect(Math.round(q[0] - 14 * m), Math.round(q[1]), Math.round(28 * m), 1); c.globalAlpha = 1;
  }
  fahne(c, s, t, o, f) { const r = (o.art === 'grossstadt' ? 46 : 34) * s, q = this.sicht(o.x, o.y); if (!q) return; const m = Math.max(1, Math.min(2.2, s * 1.2)), X = Math.round(q[0] + r * 0.62), Y = Math.round(q[1] - r * 0.95); c.fillStyle = '#3a2a1a'; c.fillRect(X, Y, Math.ceil(m), Math.round(12 * m)); c.fillStyle = f; for (let i = 0; i < 9; i++) c.fillRect(X + Math.round((1 + i) * m), Y + Math.round(Math.sin(t / 210 + i * 0.7) * i * 0.14 * m), Math.ceil(m), Math.round(5 * m)); }
  mensch(c, X, Y, m, t, f, was) { const b = Math.sin(t / 170) > 0 ? 1 : 0; c.fillStyle = 'rgba(0,0,0,.25)'; c.fillRect(Math.round(X - m), Math.round(Y + 3 * m), Math.ceil(3 * m), Math.ceil(m * 0.6)); c.fillStyle = this.ton(f); c.fillRect(Math.round(X), Math.round(Y), Math.ceil(2 * m), Math.ceil(3 * m)); c.fillStyle = this.ton('#e4b48c'); c.fillRect(Math.round(X), Math.round(Y - 1.6 * m), Math.ceil(2 * m), Math.ceil(1.6 * m)); if (was === 'schaufel') { c.fillStyle = '#7a5a36'; c.fillRect(Math.round(X + 2 * m), Math.round(Y - b * m), Math.ceil(m * 0.7), Math.ceil(3.4 * m)); } if (was && was[0] === '#') { c.fillStyle = '#4a3420'; c.fillRect(Math.round(X + 2 * m), Math.round(Y - 6 * m), Math.ceil(m * 0.7), Math.ceil(8 * m)); c.fillStyle = this.ton(was); c.fillRect(Math.round(X + 2.6 * m), Math.round(Y - 6 * m + b * 0.5), Math.ceil(3 * m), Math.ceil(3 * m)); } if (was === 'fackel') { c.fillStyle = '#ffb040'; c.fillRect(Math.round(X + 2 * m), Math.round(Y - 2.6 * m), Math.ceil(m), Math.ceil(m * 1.4)); this.licht(c, X + 2 * m, Y - 2 * m, 8 * m, Math.max(0.25, this.nacht)); } }
  pferd(c, X, Y, m, dir, t, fell, mantel, banner) { const g = Math.floor(t / 110) % 2; c.save(); c.translate(Math.round(X), Math.round(Y)); c.scale(dir * m, m); c.fillStyle = 'rgba(0,0,0,.22)'; c.fillRect(-4, 4, 9, 1); c.fillStyle = fell; c.fillRect(-3, 0, 6, 2); c.fillRect(3, -2, 2, 3); c.fillRect(-4, 0, 1, 2); c.fillRect(g ? -3 : -2, 2, 1, 2); c.fillRect(g ? 2 : 1, 2, 1, 2); c.fillStyle = mantel; c.fillRect(-1, -3, 2, 3); c.fillStyle = '#e4b48c'; c.fillRect(-1, -4, 2, 1); if (banner) { c.fillStyle = '#4a3420'; c.fillRect(1, -9, 1, 7); c.fillStyle = banner; c.fillRect(-3, -9, 4, 3); } c.restore(); c.fillStyle = 'rgba(214,190,140,.35)'; for (let i = 0; i < 3; i++) c.fillRect(Math.round(X - dir * (6 + i * 3) * m), Math.round(Y + 3 * m - ((t / 90 + i * 2) % 3)), Math.ceil(m * 1.4), Math.ceil(m)); }
  kreis(o, a, r, f = 0.62) { return this.sicht(o.x + Math.cos(a) * r, o.y + Math.sin(a) * r * f); }
  glocke(c, o, s, t) { const q = this.sicht(o.x, o.y, 200 * s); if (!q) return; for (let i = 0; i < 3; i++) { const p = ((t / 2600) + i / 3) % 1; c.strokeStyle = `rgba(255,222,130,${0.5 * (1 - p)})`; c.lineWidth = Math.max(1, 1.6 * s); c.beginPath(); c.ellipse(q[0], q[1] - 10 * s, (16 + p * 90) * s, (10 + p * 56) * s, 0, 0, 7); c.stroke(); } }
  feuer(c, X, Y, m, t) { this.licht(c, X, Y, 16 * m, Math.max(0.3, this.nacht), '255,150,60'); for (let i = 0; i < 4; i++) { const f = 0.5 + 0.5 * Math.sin(t / 90 + i * 1.9); c.fillStyle = i % 2 ? '#ffcf5a' : '#f0702a'; c.fillRect(Math.round(X + (i - 1.5) * m), Math.round(Y - (1.5 + f * 2.6) * m), Math.ceil(m), Math.ceil((1.5 + f * 2.6) * m)); } }
  /* ── Jedes Reich auf seine Art ── */
  falbenbund(c, s, t, o, fest, r, sturm, now) { // Reiter, immer. Beim Großen Ritt die halbe Weite
    if (s < 0.28 || (this.nacht > 0.6 && !fest)) return; const n = fest ? 15 : 4, m = Math.max(0.9, Math.min(2.2, s * 1.1));
    for (let i = 0; i < n; i++) { const a = now / (200 / (RITT * (fest ? 1.6 : 1))) + i * (fest ? 0.16 : 0.11) + (zz(i) - 0.5) * 0.08, q = this.kreis(o, a, (fest ? 225 : 190) + zz(i + 7) * 26); if (q) this.pferd(c, q[0], q[1], m, Math.sin(a) > 0 ? -1 : 1, t + i * 70, ['#c8a064', '#8a5e36', '#e0cba0', '#5a4030'][i % 4], ['#d8b050', '#b0743a', '#8a9a5a'][i % 3], fest && i % 3 === 0 ? '#e8c050' : null); }
  }
  deichbund(c, s, t, o, fest) { // Schaufeln am Deich; wenn der Deich ruft, stehen sie in einer langen Reihe
    if (s < 0.5 || (this.nacht > 0.7 && !fest)) return; const n = fest ? 24 : 6, m = Math.max(0.9, Math.min(2, s));
    for (let i = 0; i < n; i++) { const q = this.kreis(o, 0.35 + (fest ? i * 0.105 : i * 0.1), 78); if (q) this.mensch(c, q[0], q[1], m, t + i * 210, ['#4a6fb0', '#7a8a9a', '#c8a050'][i % 3], fest && this.nacht > 0.3 && i % 2 ? 'fackel' : 'schaufel'); }
  }
  kapitaensrat(c, s, t, o, fest) { // abends ein paar Laternen am Kai; in der Nacht der Laternen treiben hunderte hinaus
    if (this.nacht < 0.15) return; const n = fest ? 120 : 7;
    for (let i = 0; i < n; i++) { const a = zz(i) * TAU, p = fest ? ((t / 900000) + zz(i + 3)) % 1 : 0.02 + 0.05 * zz(i + 3), r = 60 + p * 420, x = o.x + Math.cos(a) * r + Math.sin(t / 4000 + i) * 6, y = o.y + 20 + Math.sin(a) * r * 0.8; if (punkt(x, y).wasser !== 1) continue; const q = this.sicht(x, y); if (!q) continue; const al = this.nacht * Math.min(1, (1 - p) * 3) * (0.75 + 0.25 * Math.sin(t / 500 + i)); this.licht(c, q[0], q[1], Math.max(3, 9 * s), al); c.fillStyle = `rgba(255,${190 + i % 3 * 20},110,${al})`; c.fillRect(Math.round(q[0]), Math.round(q[1]), Math.max(1, Math.round(2 * s)), Math.max(1, Math.round(2.4 * s))); }
  }
  freibeuter(c, s, t, o, fest, r, sturm) { // kreuzen vor ihrer Insel und wechseln die Flagge, wenn es sich lohnt
    if (s < 0.28) return; if (!this.bahn) { this.bahn = []; for (let i = 0; i < 72; i++) { const a = i / 72 * TAU; let w = 0; for (let q = 150; q <= 420; q += 15) if (punkt(o.x + Math.cos(a) * q, o.y + Math.sin(a) * q * 0.8).wasser === 1 && punkt(o.x + Math.cos(a) * (q + 20), o.y + Math.sin(a) * (q + 20) * 0.8).wasser === 1) { w = q + 22; break; } this.bahn.push(w || 430); } for (let d = 0; d < 6; d++) this.bahn = this.bahn.map((v, i, A) => Math.max(v, (A[(i + 71) % 72] + v + A[(i + 1) % 72]) / 3)); }
    if (sturm) return; const n = fest ? 5 : 2, m = Math.max(0.9, Math.min(2.2, s * 1.2));
    for (let i = 0; i < n; i++) { const a = (t * RUDER * 2 / 300 + i / n * TAU) % TAU, k = a / TAU * 72, R = this.bahn[Math.floor(k) % 72] * (1 - k % 1) + this.bahn[(Math.floor(k) + 1) % 72] * (k % 1), x = o.x + Math.cos(a) * R, y = o.y + Math.sin(a) * R * 0.8; if (punkt(x, y).wasser !== 1) continue; const q = this.sicht(x, y); if (!q) continue; const brav = Math.sin(a) < 0.1, um = Math.abs(Math.sin(a) - 0.1) < 0.1; this.kahn(c, q[0], q[1] + Math.sin(t / 500 + i) * 0.7, m * 1.35, -Math.sin(a) > 0 ? 1 : -1, um ? (Math.floor(t / 180) % 2 ? '#2a2428' : '#f0c850') : brav ? '#f0c850' : '#2a2428', this.nacht > 0.4 && brav ? this.nacht : 0); }
    if (fest) { const q = this.sicht(o.x + 20, o.y + 30); if (q) this.feuer(c, q[0], q[1], m * 1.4, t); }
  }
  moosherz(c, s, t, o, fest) { // mittags und abends läuten die Glocken; am Glockentag ein Zug mit Bannern
    const h = this.h, l = (h >= 12 && h < 12.25) || (h >= 18 && h < 18.4) || (fest && h > 8 && h < 22); if (l) this.glocke(c, o, s, t);
    if (fest && s > 0.45) for (let i = 0; i < 18; i++) { const q = this.kreis(o, t * GANG / 66 + i * 0.085, 66); if (q) this.mensch(c, q[0], q[1], Math.max(0.9, Math.min(2, s)), t + i * 90, i % 2 ? '#8a3a2a' : '#4a6a3a', i % 3 === 0 ? '#d9a531' : this.nacht > 0.4 && i % 3 === 1 ? 'fackel' : null); }
  }
  rabenfels(c, s, t, o, fest) { // Raben über der Burg; nachts antwortet ein Turmfeuer dem anderen
    if (s > 0.4 && this.nacht < 0.8) for (let i = 0; i < 6; i++) { const a = t / 7000 + i * 1.05, q = this.kreis(o, a, 30 + i * 5, 0.5); if (q) this.vogel(c, q[0], q[1] - 26 * s, s, t + i * 110, '#1c1a20'); }
    if (this.nacht < 0.25) return; const L = this.k.daten.orte.filter((z) => z.reich === 'rabenfels' && (fest || z.art === 'burg' || z.art === 'stadt'));
    L.forEach((z, i) => { const an = fest || ((t / 4000) % (L.length + 3)) > i; if (!an) return; const T = this.k.bilder.get(z.id)?.turm; if (!T) return; const q = this.sicht(z.x + T[0], z.y + T[1]); if (q) this.feuer(c, q[0], q[1], Math.max(0.8, Math.min(2, s)), t + i * 300); });
  }
  salzbund(c, s, t, o, fest) { // ein Lichtstrahl sucht das Meer ab; beim Salzmarkt liegt der Hafen voller Segel
    const u = this.ufer(o); if (!u) return;
    const lx = u.x - Math.cos(u.a) * 20, ly = u.y - Math.sin(u.a) * 20, tq = this.sicht(lx, ly); if (tq && s > 0.45) { const P = (x, y, w, h2, f) => { c.fillStyle = f; c.fillRect(Math.round(tq[0] + x * s), Math.round(tq[1] + y * s), Math.ceil(w * s), Math.ceil(h2 * s)); }; P(-4, -1, 10, 2.5, 'rgba(16,20,30,.3)'); for (let i = 0; i < 6; i++) P(-2.5 + i * 0.15, -3 - i * 3, 5 - i * 0.3, 3.2, i % 2 ? '#b8503c' : '#ece6d8'); P(-3, -19.5, 6, 1.4, '#3a3434'); P(-1.6, -22.5, 3.2, 3, '#ffe890'); P(-2.4, -24, 4.8, 1.6, '#3a3434'); }
    if (this.nacht > 0.2) { const q = this.sicht(lx, ly - 21, 320 * s); if (q) { const a = u.a + Math.sin(t / 14000) * 1.1, L = 260 * s; c.globalCompositeOperation = 'lighter'; const g = c.createRadialGradient(q[0], q[1], 2, q[0], q[1], L); g.addColorStop(0, `rgba(255,236,170,${0.34 * this.nacht})`); g.addColorStop(1, 'rgba(255,236,170,0)'); c.fillStyle = g; c.beginPath(); c.moveTo(q[0], q[1]); c.arc(q[0], q[1], L, a - 0.12, a + 0.12); c.fill(); c.globalCompositeOperation = 'source-over'; } }
    if (fest && s > 0.4) for (let i = 0; i < 13; i++) { const p = 0.1 + zz(i) * 0.9, v = (zz(i + 20) - 0.5) * 90, x = u.x + (u.X - u.x) * p + Math.cos(u.a + 1.57) * v, y = u.y + (u.Y - u.y) * p + Math.sin(u.a + 1.57) * v; if (punkt(x, y).wasser !== 1) continue; const q = this.sicht(x, y); if (q) this.kahn(c, q[0], q[1] + Math.sin(t / 700 + i) * 0.6, Math.max(1, Math.min(2.4, s * 1.3)), i % 2 ? 1 : -1, ['#d85a4a', '#f0c850', '#5aa0c8', '#f4ecd8', '#7ab06a'][i % 5], this.nacht > 0.3 ? this.nacht : 0); }
  }
  ostmark(c, s, t, o, fest, r, sturm, now) { // nachts geht die Wache mit Fackeln von Burg zu Burg; am ersten Becher steht eine Tafel bis zum Brunnen
    const A = this.k.byId.get('ostwacht'), B = this.k.byId.get('kammwacht');
    // Sieben Leute im Gänsemarsch auf der Straße, im Schritt eines Reisenden; jede dritte trägt eine Fackel
    if (A && B && this.nacht > 0.3 && s > 0.5 && this.k.wegStelle(A, B, 0)) { const D = this.k.wegStelle(A, B, 0).L, p0 = (now * GANG / D) % 2, hin = p0 < 1, m = Math.max(0.8, Math.min(1.8, s * 0.8)); let mitte = null;
      for (let i = 0; i < 7; i++) { const w = this.k.wegStelle(A, B, (hin ? p0 : 2 - p0) + (hin ? -1 : 1) * i * 5.5 / D), q = this.sicht(w.x, w.y); if (!q) continue; if (i === 3) mitte = w; this.mensch(c, q[0] + (i % 2 ? 1.6 : -1.6) * s, q[1] - 3 * m, m, t + i * 130, i % 3 ? '#7a2a24' : '#5a5a62', i % 3 === 0 ? 'fackel' : null); }
      if (mitte) this.k.szTreffer?.push({ wx: mitte.x, wy: mitte.y, r: 24, html: '<b>Nachtwache der Ostmark</b><br><span class="small">Sieben Leute gehen heute Nacht die Straße zwischen Ostwacht und Kammwacht ab.</span>' }); }
    if (fest && s > 0.45) { const m = Math.max(0.9, Math.min(2, s)), q = this.sicht(o.x, o.y + 62); if (q) { c.fillStyle = '#8a6238'; c.fillRect(Math.round(q[0] - 60 * s), Math.round(q[1]), Math.round(120 * s), Math.ceil(2 * m)); for (let i = 0; i < 16; i++) { const X = q[0] + (-56 + i * 7.5) * s; this.mensch(c, X, q[1] + (i % 2 ? -4 * m : 3 * m) + (Math.sin(t / 240 + i) > 0.6 ? -m : 0), m * 0.9, t + i * 140, ['#8a3a4a', '#b0453b', '#c8a050', '#5a6a4a'][i % 4], null); if (i % 4 === 0) this.licht(c, X, q[1], 9 * m, Math.max(0.2, this.nacht)); } } }
  }
  nebelmoor(c, s, t, o, fest) { // Nebel in der Dämmerung, Kähne mit einem Licht
    const h = this.h, neb = Math.max(this.nacht * 0.8, h < 10.5 ? Math.max(0, 1 - Math.abs(h - 8) / 2.5) : 0); if (neb < 0.1 && !fest) return;
    for (const z of this.k.daten.orte) if (z.reich === 'nebelmoor' && z.art !== 'sonder') { const q = this.sicht(z.x, z.y, 160 * s); if (!q) continue; for (let i = 0; i < 5; i++) { c.fillStyle = `rgba(206,216,220,${0.13 * neb})`; c.beginPath(); c.ellipse(q[0] + Math.sin(t / 15000 + i * 1.7) * 60 * s, q[1] + (i - 2) * 16 * s, (62 + i * 8) * s, 11 * s, 0, 0, 7); c.fill(); } }
    if (s > 0.4) for (let i = 0, n = fest ? 16 : 3; i < n; i++) { const q = this.kreis(o, t * RUDER / 80 * (i % 2 ? 1 : -1) + i * (TAU / n), 62 + zz(i) * 60); if (q) this.kahn(c, q[0], q[1], Math.max(0.9, Math.min(2, s)), i % 2 ? 1 : -1, null, Math.max(0.35, this.nacht)); }
  }
}
