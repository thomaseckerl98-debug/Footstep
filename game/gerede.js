// Dorfgeflüster: Bewohner sagen ab und zu einen Satz – am liebsten über das, was im Dorf wirklich passiert ist (Dorfchronik), sonst über Jahreszeit und Tageszeit.
// Ohne KI und ohne Server-Schreibzugriff. Neue Sätze einfach unten ergänzen.
const wahl = (a) => a[Math.floor(Math.random() * a.length)];
// [Muster in der Chronik, Sätze]; $1, $2 = gefundene Teile
const AUS_CHRONIK = [
  [/^(?:Ein|Eine) (.+?) ist fertig/, ['$1 fertig! Das ging schneller als gedacht.', 'Hast du es gesehen? $1, ganz neu.', 'Neu im Dorf: $1. Ich hab zwei Nägel dazu gegeben.']],
  [/^(?:Der|Die|Das) (.+?) wurde ausgebaut/, ['$1 größer als vorher. Wir werden noch eine Stadt.', 'Beim Ausbau hab ich mir den Daumen blau gehauen.']],
  [/^(\S+) \((.+?)\) ist ins Dorf gezogen/, ['Hast du $1 schon getroffen? Beruf: $2.', '$1 ist neu hier. Bring mal Brot vorbei.', 'Noch ein Gesicht mehr am Brunnen: $1.']],
  [/^Abgaben aus (.+?) treffen ein/, ['Wieder ein Karren aus $1.', 'In $1 denken sie an uns. Oder an ihre Abgaben.']],
  [/^Packesel aus (.+?) sind angekommen/, ['Die Esel aus $1 haben an meinem Kohl geknabbert.', 'Aus $1 kam Nachschub. Gute Leute.']],
  [/^Verkauft nach (.+?):/, ['Unsere Ware geht bis nach $1. Stell dir vor.', '$1 kauft bei uns. Bei uns!']],
  [/^Nach dem Sturm/, ['Seit dem Sturm schaue ich öfter zum Himmel.', 'Nach dem Sturm hat hier jeder jedem geholfen.']],
  [/^(\S+) packt auf der Baustelle an/, ['$1 packt auf der Baustelle mit an. Mit den eigenen Händen!', 'Wenn $1 mithilft, hält die Wand auch.']],
  [/^(\S+) (?:bricht Steine|fällt|hackt|sammelt|angelt|jagt)/, ['$1 war heute früh schon fleißig.', 'Frag $1, wie der Rücken geht.']],
  [/^(\S+) hat (\S+) geholfen/, ['$2 erzählt allen, dass $1 geholfen hat.', 'Auf $1 ist Verlass.']],
  [/(?:Fest|Hochzeit|gefeiert)/, ['Vom Fest hab ich noch Musik im Ohr.', 'Wann feiern wir wieder?']],
  [/(?:Wölfe|Räuber|Banditen|Überfall)/, ['Ich verriegle abends jetzt zweimal.', 'Gut, dass wir zusammenhalten.']],
  [/(?:krank|Fieber|Seuche)/, ['Heißer Kräutersud und Ruhe. Hat meine Großmutter gesagt.', 'Hoffentlich sind bald alle wieder auf den Beinen.']],
];
const JAHR = {
  fruehling: ['Riechst du das? Es wird Frühling.', 'Die Schwalben sind wieder da.', 'Erste Blüten. Letzter Husten.', 'Heute wird gesät, morgen gehofft.'],
  sommer: ['Zu warm zum Arbeiten, zu schön zum Schlafen.', 'Am Bach ist es heute am besten.', 'Die Bienen haben mehr zu tun als ich.', 'Bald ist Heu dran.'],
  herbst: ['Überall Laub. Ich kehre seit Tagen.', 'Heute gibt es Kürbissuppe.', 'Holz stapeln, dann kommt der Winter ruhig ran.', 'Die Kraniche ziehen schon.'],
  winter: ['Meine Nase ist schon ganz rot.', 'Drinnen brennt Feuer, falls du dich wärmen willst.', 'Der Schnee knirscht heute besonders schön.', 'Im Teich haben sie ein Loch ins Eis gehackt.'],
};
const TAG = {
  morgen: ['Morgen! Auch schon wach?', 'Das Brot ist noch warm.', 'Erst mal wach werden.'],
  mittag: ['Mittag! Was gibt es bei euch?', 'Kurz hinsetzen, dann weiter.', 'Schöner Tag, oder?'],
  abend: ['Feierabend. Endlich.', 'Schau dir diesen Himmel an.', 'Kommst du noch mit ins Gasthaus?'],
  nacht: ['Leise, die Kinder schlafen.', 'So viele Sterne heute.', 'Ich dreh noch eine Runde, dann ist Schluss.'],
};
const ANTWORT = ['Sag bloß!', 'Hab ich auch gehört.', 'Na, wenn du das sagst.', 'Schön war das.', 'Ach was!', 'Darauf einen Apfelmost.', 'Das erzähl ich zu Hause.', 'Recht hast du.', 'Mal sehen, wie das weitergeht.'];

export class Gerede {
  constructor() { this.chronik = []; this.next = performance.now() + 5000; this.zuletzt = []; }
  // Einträge der Dorfchronik (neueste zuerst): nur die letzten zwei Tage zählen als Gesprächsstoff
  setChronik(log) {
    const ab = Date.now() - 48 * 3600e3, out = [];
    for (const e of log || []) { if (Date.parse(e.at) < ab) continue; for (const [m, saetze] of AUS_CHRONIK) { const t = m.exec(e.text || ''); if (!t) continue; out.push(saetze.map((s) => s.replace(/\$(\d)/g, (_, n) => t[+n] || ''))); break; } }
    this.chronik = out.slice(0, 14);
  }
  satz(mood) {
    for (let k = 0; k < 8; k++) {
      const r = Math.random(), s = r < 0.6 && this.chronik.length ? wahl(wahl(this.chronik)) : r < 0.82 ? wahl(JAHR[mood.season] || JAHR.sommer) : wahl(TAG[mood.time] || TAG.mittag);
      if (!this.zuletzt.includes(s)) { this.zuletzt.push(s); if (this.zuletzt.length > 14) this.zuletzt.shift(); return s; }
    }
    return null;
  }
  // höchstens ein Gespräch gleichzeitig; wer in Gesellschaft ist, bekommt eine Antwort
  tick(leute, mood) {
    const t = performance.now();
    if (this.antwort && t > this.antwort.ab) { const a = this.antwort; this.antwort = null; a.p.sagt = { text: wahl(ANTWORT), ab: t, bis: t + 3600 }; }
    if (t < this.next) return;
    this.next = t + (mood.time === 'nacht' ? 20000 : 11000) + Math.random() * 7000;
    const da = leute.filter((p) => !p.wanderer && p.alpha > 0.9); if (!da.length) return;
    const p = wahl(da), text = this.satz(mood); if (!text) return;
    p.sagt = { text, ab: t, bis: t + 5600 };
    const q = da.filter((o) => o !== p && Math.hypot(o.x - p.x, o.y - p.y) < 42)[0]; if (q) this.antwort = { p: q, ab: t + 3300 };
  }
  zeichne(c, leute, k) {
    const t = performance.now(); c.save(); c.font = '600 15px "Alegreya Sans", sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle';
    for (const p of leute) {
      const s = p.sagt; if (!s) continue; if (t > s.bis) { p.sagt = null; continue; }
      const zeilen = ['']; for (const w of s.text.split(' ')) { const z = zeilen[zeilen.length - 1]; if (z && c.measureText(z + ' ' + w).width > 190) zeilen.push(w); else zeilen[zeilen.length - 1] = z ? z + ' ' + w : w; }
      const b = Math.max(...zeilen.map((z) => c.measureText(z).width)) + 18, h = zeilen.length * 17 + 10, x = Math.round(p.x * k), y = Math.round((p.y - (p.namenlos || p.crowd ? 19 : 27)) * k) - 8;
      c.globalAlpha = Math.min(1, (t - s.ab) / 250, (s.bis - t) / 500);
      const X = Math.round(x - b / 2), Y = y - h, W = Math.round(b);
      c.fillStyle = '#3a2a1c'; c.fillRect(X + 2, Y - 2, W - 4, h + 4); c.fillRect(X - 2, Y + 2, W + 4, h - 4); c.fillRect(x - 4, y, 8, 6);
      c.fillStyle = '#f6edd6'; c.fillRect(X + 2, Y, W - 4, h); c.fillRect(X, Y + 2, W, h - 4); c.fillRect(x - 2, y - 1, 4, 5);
      c.fillStyle = '#3a2a1c'; zeilen.forEach((z, i) => c.fillText(z, x, Y + 14 + i * 17));
    }
    c.restore();
  }
}
