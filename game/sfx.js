// Kampfgeräusche, synthetisch mit WebAudio (keine Dateien). Gedrosselt, damit es bei 200 Gegnern nicht knattert.
let ctx = null, master = null, an = true;
try { an = localStorage.getItem('mossheart_ton') !== 'aus'; } catch { /* */ }
const zuletzt = {};
let gemT = 0, gemStufe = 0, rauschen = null;

function audio() {
  if (!an) return null;
  if (!ctx) {
    const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return null;
    ctx = new AC(); master = ctx.createGain(); master.gain.value = 0.32; master.connect(ctx.destination);
    // kurzer Rauschpuffer für Treffer und Einschläge
    rauschen = ctx.createBuffer(1, ctx.sampleRate * 0.25, ctx.sampleRate); const d = rauschen.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  }
  if (ctx.state === 'suspended') ctx.resume();
  return ctx;
}
const darf = (k, ms) => { const n = performance.now(); if (zuletzt[k] && n - zuletzt[k] < ms) return false; zuletzt[k] = n; return true; };

function ton(freq, dauer, { typ = 'square', vol = 0.2, bis = null, verz = 0 } = {}) {
  const c = audio(); if (!c) return; const t0 = c.currentTime + verz;
  const o = c.createOscillator(), gn = c.createGain(); o.type = typ; o.frequency.setValueAtTime(freq, t0);
  if (bis) o.frequency.exponentialRampToValueAtTime(Math.max(20, bis), t0 + dauer);
  gn.gain.setValueAtTime(vol, t0); gn.gain.exponentialRampToValueAtTime(0.001, t0 + dauer);
  o.connect(gn); gn.connect(master); o.start(t0); o.stop(t0 + dauer + 0.02);
}
function knall(dauer, { vol = 0.25, hoch = 1800, tief = 200 } = {}) {
  const c = audio(); if (!c) return; const t0 = c.currentTime;
  const s = c.createBufferSource(); s.buffer = rauschen; const f = c.createBiquadFilter(); f.type = 'bandpass';
  f.frequency.setValueAtTime(hoch, t0); f.frequency.exponentialRampToValueAtTime(tief, t0 + dauer);
  const gn = c.createGain(); gn.gain.setValueAtTime(vol, t0); gn.gain.exponentialRampToValueAtTime(0.001, t0 + dauer);
  s.connect(f); f.connect(gn); gn.connect(master); s.start(t0); s.stop(t0 + dauer + 0.02);
}

export const SFX = {
  get an() { return an; },
  umschalten() { an = !an; try { localStorage.setItem('mossheart_ton', an ? 'an' : 'aus'); } catch { /* */ } if (an) audio(); else if (ctx) ctx.suspend(); return an; },
  start() { audio(); },
  treffer() { if (darf('hit', 45)) knall(0.05, { vol: 0.12, hoch: 2600, tief: 900 }); },
  krit() { if (darf('krit', 70)) { ton(1320, 0.07, { typ: 'square', vol: 0.09 }); knall(0.06, { vol: 0.14, hoch: 3200, tief: 1200 }); } },
  tod(gross) { if (gross) { knall(0.35, { vol: 0.35, hoch: 900, tief: 80 }); ton(160, 0.4, { typ: 'triangle', vol: 0.25, bis: 50 }); } else if (darf('tod', 55)) ton(420 + Math.random() * 120, 0.06, { typ: 'square', vol: 0.06, bis: 180 }); },
  // Erfahrung einsammeln: Tonleiter steigt, solange man schnell hintereinander einsammelt
  gem() { if (!darf('gem', 28)) return; const n = performance.now(); gemStufe = n - gemT < 450 ? Math.min(gemStufe + 1, 24) : 0; gemT = n; ton(660 * Math.pow(2, gemStufe / 12), 0.06, { typ: 'sine', vol: 0.1 }); },
  aua() { if (darf('aua', 120)) { ton(140, 0.16, { typ: 'sawtooth', vol: 0.16, bis: 70 }); knall(0.1, { vol: 0.18, hoch: 600, tief: 120 }); } },
  stufe() { [523, 659, 784, 1047].forEach((f, i) => ton(f, 0.16, { typ: 'square', vol: 0.1, verz: i * 0.07 })); },
  truhe(gold) { const r = gold ? [523, 659, 784, 1047, 1319] : [392, 523, 659, 784]; r.forEach((f, i) => ton(f, 0.22, { typ: 'triangle', vol: 0.14, verz: i * 0.09 })); },
  boss() { ton(110, 0.9, { typ: 'sawtooth', vol: 0.18, bis: 98 }); ton(165, 0.9, { typ: 'sawtooth', vol: 0.1, bis: 147, verz: 0.05 }); },
  herz() { ton(880, 0.1, { typ: 'sine', vol: 0.12 }); ton(1175, 0.14, { typ: 'sine', vol: 0.12, verz: 0.08 }); },
  serie(n) { [784, 988, 1175, 1568].slice(0, n >= 250 ? 4 : n >= 100 ? 3 : 2).forEach((f, i) => ton(f, 0.12, { typ: 'square', vol: 0.09, verz: i * 0.06 })); },
  beben() { if (darf('beben', 150)) knall(0.3, { vol: 0.3, hoch: 500, tief: 60 }); },
  herzschlag() { if (darf('puls', 900)) { ton(70, 0.12, { typ: 'sine', vol: 0.3 }); ton(60, 0.12, { typ: 'sine', vol: 0.22, verz: 0.18 }); } },
};
