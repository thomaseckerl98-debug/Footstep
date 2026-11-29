const R = '/home/claude/footstep-repo/game/';
const G = await import(R + 'welt_gelaende.js'); const D = await import(R + 'welt_daten.js');
G.felder();
const inPoly = (x, y, pts) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; };
const naechster = (liste, x, y) => { let best = null, bd = 1e9; for (const g of liste) for (const [gx, gy] of g.pts) { const d = Math.hypot(gx - x, gy - y); if (d < bd) { bd = d; best = g; } } return [best, bd]; };
const out = { berg: [], wald: [], moor: [], offen: [], wasser: [] };
const orte = [...D.ORTE, ...D.SPIELERPLAETZE];
for (let y = 120; y < 2900; y += 70) for (let x = 120; x < 3900; x += 70) {
  const p = G.punkt(x, y); if (p.wasser) continue;
  if (orte.some((o) => Math.hypot(o.x - x, o.y - y) < 90)) continue;
  const schnee = y < 430;
  if (p.h > 0.34 && p.h < 0.66) { const [g, d] = naechster(D.GEBIRGE, x, y); out.berg.push([x, y, schnee, d < 600 ? g.name : null]); continue; }
  if (p.moor > 0.3) { out.moor.push([x, y, schnee, 'Nebelmoor']); continue; }
  if (p.wald > 0.55 && p.h < 0.46) { const w = D.WAELDER.find((w) => inPoly(x, y, w.pts)); out.wald.push([x, y, schnee, w ? w.name : null]); continue; }
  if (p.rsd > 2 && p.rsd < 30 && p.coast > 120) { out.wasser.push([x, y, schnee, null]); continue; }
  if (p.wald < 0.2 && p.h < 0.3 && p.coast > 160) out.offen.push([x, y, schnee, null]);
}
let sql = 'insert into public.welt_gegend (art, x, y, schnee, name) values\n', rows = [];
for (const [art, l] of Object.entries(out)) {
  // ausdünnen: höchstens ~220 je Art, gleichmäßig
  const step = Math.max(1, Math.ceil(l.length / 220));
  l.filter((_, i) => i % step === 0).forEach(([x, y, s, n]) => rows.push(`('${art}', ${x}, ${y}, ${s}, ${n ? `'${n}'` : 'null'})`));
  console.error(art, l.length, Math.ceil(l.length / step), 'schnee', l.filter((q) => q[2]).length);
}
process.stdout.write(sql + rows.join(',\n') + ';\n');
