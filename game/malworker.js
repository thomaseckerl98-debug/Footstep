// Malt das Dorf im Hintergrund, damit die Seite nicht ruckelt.
import { rechneDorf } from './malerisch.js?v=2';
self.onmessage = (e) => { const { id, E } = e.data; try { const r = rechneDorf(E); self.postMessage({ id, ok: true, r }, [r.boden.buffer, r.geh.buffer]); } catch (err) { self.postMessage({ id, ok: false, error: String(err && err.stack || err) }); } };
