// Rechnet Geländebilder und Straßen der Weltkarte im Hintergrund, damit das Spiel flüssig bleibt.
import { zeichneAusschnitt, felder, kosten, punkt, hash2 } from './welt_gelaende.js?v=12';

import { strassenNetz } from './strassen.js?v=10';

self.onmessage = (e) => {
  const m = e.data;
  try {
    if (m.typ === 'raster') { felder(); const buf = zeichneAusschnitt(m.x0, m.y0, m.w, m.h, m.u, m.orte, m.jz || 'sommer'); postMessage({ id: m.id, buf }, [buf.buffer]); }
    else if (m.typ === 'wege') postMessage({ id: m.id, wege: strassenNetz(m.orte, m.paare, m.w, m.h) });
  } catch (err) { postMessage({ id: m.id, fehler: String(err && err.message || err) }); }
};
