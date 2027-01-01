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
// Nach Beruf (Teil des Berufsnamens) und nach Wesen; {n} = Nachbar, der danebensteht
const BERUF = [
  [/Schmied|Waffen|Rüst|Plattner|Werkzeug/, ['Eisen verzeiht viel. Aber nicht alles.', 'Die Glut ist heute launisch.', 'Wer hat schon wieder meinen Hammer?', 'Ich höre nichts mehr. Was hast du gesagt?']],
  [/Bauer|Bäuerin|Großbauer|Gärtner|Obstbauer/, ['Der Boden sagt mir, was er braucht. Meistens Ruhe.', 'Meine Rüben sind krumm, aber ehrlich.', 'Die Krähen kennen mich inzwischen beim Namen.']],
  [/Hirt|Stall|Pferde|Geflügel|Schwein/, ['Eins fehlt. Nein, doch nicht. Ich habe mich selbst mitgezählt.', 'Die Ziege schaut mich so an. Ich habe nichts getan.', 'Tiere lügen nicht. Sie tun nur so, als hätten sie nichts gefressen.']],
  [/Holzf|Zimmer|Dachdeck|Tischler|Wagner|Förster/, ['Diese Bretter haben mehr Geschichten als ich.', 'Zweimal messen. Trotzdem daneben.', 'Riechst du das Harz? Besser als jede Seife.']],
  [/Stein|Bergmann|Erz|Lehm|Ziegler|Töpfer/, ['Der Stein war schon da, als hier noch keiner geschimpft hat.', 'Heute einen schönen gefunden. Zu schade zum Verbauen.', 'Staub ist auch nur fleißiger Stein.']],
  [/Fisch|Fähr|Teich|Räucher/, ['So groß war er! Nein, größer. Frag nicht nach Zeugen.', 'Das Netz hat ein Loch, und die Fische wissen es.', 'Am Wasser denkt es sich langsamer. Das ist gut so.']],
  [/Jäger|Falkner|Fallen|Pfeil|Bogner|Schütz/, ['Der Wald war heute so still, dass ich leiser geatmet habe.', 'Ich habe ein Reh gesehen. Es hat mich zuerst gesehen.', 'Frische Spuren am Rand. Nur ein Fuchs.']],
  [/Bäcker|Müller|Koch|Käser|Metzger|Imker/, ['Wer zu spät kommt, kriegt den Kanten. Der Kanten ist das Beste.', 'Mehl im Haar steht mir, sagt man.', 'Drei haben heute schon genascht. Ich zähle mit.']],
  [/Wirt|Schank|Brauer|Barde|Spielmann/, ['Heute Abend neues Fass. Ihr habt es nicht von mir.', 'Ich kenne ein Lied dazu. Ich kenne zu allem ein Lied.', 'Wer zuletzt geht, trägt die Bänke rein.']],
  [/Heiler|Kräuter|Bader|Alchem|Pilz/, ['Tee, Ruhe und weniger Ärger. Macht drei Eier.', 'Das ist kein Unkraut. Das ist nur noch nicht berühmt.', 'Zeig mal die Zunge. Nein, nicht allen.']],
  [/Wache|Hauptmann|Söldner|Torwä|Zeug/, ['Alles ruhig. So mag ich es.', 'Heute Nacht hat nur der Wind gerüttelt.', 'Ich habe den Busch dort im Auge. Seit Stunden.']],
  [/Web|Schneider|Gerber|Schuster|Färber|Seiler|Korb|Kürsch|Wäsch|Kerzen/, ['Diese Naht hält länger als mancher Schwur.', 'Wer hat rote Socken zu den Hemden gelegt?', 'Zieh das mal an. Steht dir. Kostet trotzdem.']],
  [/Händler|Kauf|Schreiber|Gelehr|Lehrer|Biblio/, ['Ich habe nachgerechnet. Zweimal. Es stimmt leider.', 'Tinte am Ärmel heißt: Es wurde gearbeitet.', 'Ein gutes Geschäft ist, wenn beide ein bisschen seufzen.']],
  [/Mönch|Priester|Toten|Dorfält|Seher/, ['Früher war es auch kalt. Wir haben nur mehr darüber gelacht.', 'Man muss nicht alles sagen. Aber man darf alles fragen.', 'Setz dich ruhig. Die Zeit läuft hier nicht weg.']],
];
const WESEN = [
  [/gesellig|herzlich|fröhlich|freundlich/, ['{n}, komm rüber, hier ist noch Platz!', 'Heute mag ich alle. Sogar {n}.', 'Wer hat Lust auf eine Runde Würfeln?']],
  [/mutig|kühn|furcht|tapfer/, ['Angst hab ich nur vor {n}s Kochkünsten.', 'Ich geh heute mal den langen Weg. Nur so.']],
  [/ängst|vorsicht|scheu|still/, ['Hast du das auch gehört? Nein? Gut.', 'Ich bleib lieber in der Nähe vom Licht.']],
  [/fleiß|arbeitsam/, ['{n}, hast du nichts zu tun? Ich hätte was.', 'Noch schnell das hier, dann ist Pause. Ganz sicher.']],
  [/gierig|geizig|geschäft/, ['{n} schuldet mir noch zwei Eier. Ich sag ja nur.', 'Umsonst? Was ist denn mit dir los?']],
  [/treu|verläss/, ['Wenn was ist: Du weißt, wo ich wohne.', 'Auf {n} lasse ich nichts kommen.']],
];
const NACHBAR = ['Na, {n}, wie geht es dem Rücken?', '{n}, du hast da etwas im Haar. Jetzt ist es weg. Jetzt ist es wieder da.', 'Ich sag es dir im Vertrauen, {n}. Also weißt es jetzt das halbe Dorf.', '{n}, leihst du mir dein Sieb? Das andere Sieb.', 'Weißt du noch, {n}, damals mit dem Karren?', '{n}! Genau dich habe ich gesucht. Wozu, ist mir entfallen.', 'Heute siehst du ausgeruht aus, {n}. Was hast du falsch gemacht?', '{n}, hör auf zu grinsen, sonst muss ich auch.'];
const ANTWORT = ['Sag bloß!', 'Hab ich auch gehört.', 'Na, wenn du das sagst.', 'Schön war das.', 'Ach was!', 'Darauf einen Apfelmost.', 'Das erzähl ich zu Hause.', 'Recht hast du.', 'Mal sehen, wie das weitergeht.'];

export class Gerede {
  constructor() { this.chronik = []; this.next = performance.now() + 5000; this.zuletzt = []; }
  // Einträge der Dorfchronik (neueste zuerst): nur die letzten zwei Tage zählen als Gesprächsstoff
  setChronik(log) {
    const ab = Date.now() - 48 * 3600e3, out = [];
    for (const e of log || []) { if (Date.parse(e.at) < ab) continue; for (const [m, saetze] of AUS_CHRONIK) { const t = m.exec(e.text || ''); if (!t) continue; out.push(saetze.map((s) => s.replace(/\$(\d)/g, (_, n) => t[+n] || ''))); break; } }
    this.chronik = out.slice(0, 14);
  }
  // {n} ersetzt durch den Nachbarn; ohne namentlich bekannten Nachbarn fallen diese Sätze weg
  eigen(p, nachbar) {
    const aus = [], name = nachbar && !nachbar.namenlos && !nachbar.crowd && nachbar.name ? String(nachbar.name).split(' ')[0] : null;
    for (const [m, s] of BERUF) if (m.test(p.job || '')) { aus.push(...s); break; }
    for (const [m, s] of WESEN) if (m.test(p.wesen || '')) aus.push(...s);
    if (name) aus.push(...NACHBAR, ...NACHBAR);
    const ok = aus.filter((s) => name || !s.includes('{n}')); if (!ok.length) return null;
    return wahl(ok).replace(/\{n\}s /g, name && /[sxzß]$/.test(name) ? name + '’ ' : (name || '') + 's ').replace(/\{n\}/g, name || '');
  }
  satz(mood, p, nachbar) {
    if (p && Math.random() < 0.45) { const s = this.eigen(p, nachbar); if (s && !this.zuletzt.includes(s)) { this.zuletzt.push(s); if (this.zuletzt.length > 14) this.zuletzt.shift(); return s; } }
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
    const p = wahl(da), q = da.filter((o) => o !== p && Math.hypot(o.x - p.x, o.y - p.y) < 42)[0], text = this.satz(mood, p, q); if (!text) return;
    p.sagt = { text, ab: t, bis: t + 5600 };
    if (q) this.antwort = { p: q, ab: t + 3300 };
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
