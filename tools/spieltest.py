#!/usr/bin/env python3
"""Startet jedes Minispiel auf fünf Schwierigkeiten im Browser und meldet JavaScript-Fehler. Bild: /tmp/dorf/mini.png"""
import os, threading, functools, http.server, re
from playwright.sync_api import sync_playwright
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.makedirs('/tmp/dorf', exist_ok=True)
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *k): pass
    def do_GET(self):
        if self.path == '/leer': self.send_response(200); self.send_header('Content-Type', 'text/html'); self.end_headers(); self.wfile.write(b'<!doctype html><link rel=stylesheet href=style.css><body>'); return
        super().do_GET()
s = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Q, directory=R)); threading.Thread(target=s.serve_forever, daemon=True).start()
v = re.search(r'minigames\.js\?v=\d+', open(R + '/app.js').read()).group(0); k = re.search(r'koennen\.js\?v=\d+', open(R + '/app.js').read()).group(0)
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox']); g = b.new_page(viewport={'width': 420, 'height': 760}); err = []
    g.on('pageerror', lambda e: err.append(str(e))); g.goto(f'http://127.0.0.1:{s.server_port}/leer')
    n = g.evaluate('''async ([v, k]) => { const M = await import('/game/' + v), K = await import('/game/' + k); let wert = 0;
      await K.koennenLaden({ rpc: async (f) => ({ data: f === 'koennen_laden' ? { arten: Object.fromEntries(M.MINISPIELE.map((a) => [a, wert])), schnitt: 0 } : null }) });
      localStorage.setItem('mh_mg_erklaert', JSON.stringify(M.MINISPIELE)); window.log = []; let n = 0;
      for (wert of [-1.5, -0.7, 0, 0.7, 1.5]) { await K.koennenLaden({ rpc: async (f) => ({ data: f === 'koennen_laden' ? { arten: Object.fromEntries(M.MINISPIELE.map((a) => [a, wert])), schnitt: 0 } : null }) });
        for (const a of M.MINISPIELE) { try { const q = M.playMinigame(a, { schwer: 2 }); await new Promise((r) => setTimeout(r, 260)); const o = document.querySelector('.mg-overlay'); for (const x of [...o.querySelectorAll('.mg-main')].slice(0, 2)) { x.click(); x.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true })); } await new Promise((r) => setTimeout(r, 120)); if (!o.querySelector('.mg-stage').childElementCount) log.push(a + ' leer'); [...o.querySelectorAll('.mg-giveup')].forEach((x) => x.click()); await new Promise((r) => setTimeout(r, 20)); [...o.querySelectorAll('.mg-btns button')].pop()?.click(); if (document.querySelector('.mg-overlay')) { log.push(a + ' schließt nicht'); o.remove(); } n++; } catch (e) { log.push(a + ' ' + wert + ': ' + e.message); document.querySelector('.mg-overlay')?.remove(); } } }
      await K.koennenLaden({ rpc: async () => ({ data: { arten: { angeln: 1 }, schnitt: 0 } }) }); M.playMinigame('angeln', { schwer: 1, titel: 'Forelle kitzeln', text: 'Der Bach ist klar.' }); return n; }''', [v, k])
    g.wait_for_timeout(400); g.screenshot(path='/tmp/dorf/mini.png'); print('gestartet', n, '| Auffälligkeiten', sorted(set(g.evaluate('log'))), '| Fehler', sorted(set(err))[:8]); b.close()
