// Selbstausgleichende Schwierigkeit: der Server merkt sich je Spieler und Spielart, wie es läuft (Migration 189).
// wert 0 = wie vorgesehen, negativ = leichter, positiv = schwerer. Ziel: ungefähr zwei von drei Versuchen gelingen.
let db = null, W = {}, schnitt = 0;
export async function koennenLaden(client) { db = client; try { const { data } = await db.rpc('koennen_laden'); if (data) { W = data.arten || {}; schnitt = data.schnitt || 0; } } catch { /* dann eben ohne Anpassung */ } }
export const koennenWert = (art) => (W[art] != null ? W[art] : schnitt * 0.5);
// Grundschwierigkeit (1–3) + eigener Wert → ganze Stufe für die Regeln und feines Tempo dazwischen. Nie unter „leicht“, nie über „schwer“.
export function stufeFuer(art, grund = 2) {
  const eff = Math.max(0.5, Math.min(3.5, Math.max(1, Math.min(3, grund)) + koennenWert(art))), schwer = Math.max(1, Math.min(3, Math.round(eff)));
  return { eff, schwer, tempo: 1 + 0.25 * (eff - schwer), name: eff < 1.3 ? 'gemütlich' : eff < 1.9 ? 'leicht' : eff < 2.5 ? 'ausgewogen' : eff < 3.1 ? 'knifflig' : 'meisterlich' };
}
export async function koennenMelden(art, erfolg) {
  const vor = koennenWert(art); W[art] = Math.max(-2, Math.min(2, vor + (erfolg ? 0.175 : -0.325)));
  try { const { data } = await db.rpc('koennen_melden', { p_art: art, p_erfolg: !!erfolg }); if (data && data.wert != null) { W[art] = data.wert; schnitt = data.schnitt; } } catch { /* beim nächsten Mal */ }
}
// Schlachten werden nach Niederlagen etwas milder (höchstens 22 %), nach Siegen aber nie härter: wer stark ist, soll sich stark fühlen
export const kampfMilde = () => 1 - Math.min(0.22, Math.max(0, -koennenWert('kampf')) * 0.15);
