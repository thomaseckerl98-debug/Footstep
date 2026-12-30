// Wie Hauptstraße, Nebenwege und Bäche unterhalb des alten Bildrands (y = 540) weiterlaufen.
// Eine Quelle für Boden (filler.js), Gassen (scene.js) und Tore (umfassung.js), damit alles aufeinander passt.
export const GASSE_X = 480, QUER_1 = 76;            // Mitte der Vorstadt, erste Quergasse (Abstand unter dem Bildrand)
export const QUERGASSEN = [76, 148, 220, 286, 356];      // je Vorstadtreihe eine Gasse vor den Häusern
const weich = (t) => { t = Math.max(0, Math.min(1, t)); return t * t * (3 - 2 * t); };
const unteresEnde = (r, H) => { const p = r.pts || []; if (p.length < 2) return null; const u = p[0][1] > p[p.length - 1][1]; const a = u ? p[0] : p[p.length - 1], b = u ? p[1] : p[p.length - 2]; return a[1] < H - 25 ? null : { a, dx: Math.max(-1.2, Math.min(1.2, (a[0] - b[0]) / Math.max(1, Math.abs(a[1] - b[1])) * 0.6)) }; };
// Hauptstraße: vom Dorf herab in die Mitte der Vorstadt; Nebenwege enden an der ersten Quergasse
export function wegeUnten(roads, H, tief) {
  const enden = roads.map((r) => ({ r, e: unteresEnde(r, H) })).filter((q) => q.e);
  if (!enden.length) return [{ haupt: true, pts: [[GASSE_X, H], [GASSE_X, H + tief]] }];
  const haupt = enden.find((q) => q.r.id === 'haupt') || enden.slice().sort((p, q) => Math.abs(p.e.a[0] - GASSE_X) - Math.abs(q.e.a[0] - GASSE_X))[0];
  return enden.map((q) => {
    const { a, dx } = q.e, ist = q === haupt, pts = [];
    for (let y = 0; y <= (ist ? tief : QUER_1); y += 4) {
      const g = a[0] + dx * (y + H - a[1]);
      pts.push([ist ? g + (GASSE_X - g) * weich(y / 58) + Math.sin(y / 60) * 2 * weich((y - 58) / 60) : g, H + y]);
    }
    return { haupt: ist, pts };
  });
}
// Bäche schlängeln sich durch die Lücken zwischen den Bauplätzen der Vorstadt
export function baecheUnten(streams, H, tief, plaetze) {
  const reihen = []; for (const p of plaetze) { const r = reihen.find((q) => Math.abs(q.y - p.y) < 12); if (r) r.xs.push(p.x); else reihen.push({ y: p.y, xs: [p.x] }); }
  reihen.sort((a, b) => a.y - b.y);
  return streams.filter((s) => !s.toLake && s.pts[s.pts.length - 1][1] >= H - 6).map((s) => {
    let x = s.pts[s.pts.length - 1][0]; const st = [[x, H]];
    for (const r of reihen) {
      const xs = r.xs.slice().sort((a, b) => a - b); let best = null;
      for (let i = 0; i < xs.length - 1; i++) { const m = (xs[i] + xs[i + 1]) / 2; if (Math.abs(m - GASSE_X) < 45) continue; if (xs[i + 1] - xs[i] < 90) continue; if (best == null || Math.abs(m - x) < Math.abs(best - x)) best = m; }
      if (best != null) x = best; st.push([x, r.y - 8]);
    }
    st.push([x, H + tief]);
    const pts = []; for (let i = 0; i < st.length - 1; i++) { const [ax, ay] = st[i], [bx, by] = st[i + 1]; for (let y = ay; y < by; y += 2) pts.push([ax + (bx - ax) * weich((y - ay) / (by - ay)) + Math.sin(y / 11) * 2, y]); }
    return { pts, w: s.w(1) + 1 };
  });
}
