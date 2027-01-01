#!/usr/bin/env python3
"""Spielt Kämpfe im Zeitraffer mit einem einfachen Autopiloten und vergleicht die Reiche. python3 tools/kampftest.py werte [n] → Tabelle; python3 tools/kampftest.py bilder → /tmp/dorf/kampf_*.png und Bogen"""
import sys, os, re, threading, functools, http.server
from playwright.sync_api import sync_playwright
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.makedirs('/tmp/dorf', exist_ok=True)
REICHE = ['', 'falbenbund', 'deichbund', 'kapitaensrat', 'freibeuter', 'moosherz', 'rabenfels', 'salzbund', 'ostmark', 'nebelmoor']
SHIM = '''(() => { let vt = 1000, q = [], lauf = true, ms = 1000 / 30; window.ZEIT = { n: 400, halt: null, get t() { return vt; } }; performance.now = () => vt; window.requestAnimationFrame = (f) => { q.push(f); return q.length; }; window.cancelAnimationFrame = () => {};
 const ch = new MessageChannel(); ch.port1.onmessage = () => { const a = Date.now(); while (Date.now() - a < 40 && q.length) { if (ZEIT.halt && vt >= ZEIT.halt) break; vt += ms; const l = q; q = []; for (const f of l) f(vt); } setTimeout(() => ch.port2.postMessage(0), 0); }; ch.port2.postMessage(0); })();'''
AP = '''({ P, enemies, gems, t }) => { let x = 0, y = 0, n = 0; for (const e of enemies) { const dx = P.x - e.x, dy = P.y - e.y, d = Math.hypot(dx, dy) || 1; if (d < 90) { x += dx / d * (90 - d); y += dy / d * (90 - d); n++; } } if (n < 2) { let b = null, bd = 1e9; for (const g of gems) { const d = Math.hypot(g.x - P.x, g.y - P.y); if (d < bd) { bd = d; b = g; } } if (b) { x = b.x - P.x; y = b.y - P.y; } } x += Math.cos(t / 3) * 8; y += Math.sin(t / 3) * 8; const l = Math.hypot(x, y) || 1; return [x / l, y / l]; }'''
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *k): pass
    def do_GET(self):
        if self.path == '/leer': self.send_response(200); self.send_header('Content-Type', 'text/html'); self.end_headers(); self.wfile.write(b'<!doctype html><meta charset=utf-8><link rel=stylesheet href=style.css><body>'); return
        super().do_GET()
s = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Q, directory=R)); threading.Thread(target=s.serve_forever, daemon=True).start()
v = re.search(r'horde\.js\?v=\d+', open(R + '/app.js').read()).group(0); was = (sys.argv + ['werte'])[1]; core = re.search(r'core\.js\?v=\d+', open(R + '/game/chars.js').read()).group(0)
wahl = [r for r in REICHE if len(sys.argv) < 4 or r in sys.argv[3].split(',')]
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox']); err = []
    def seite(w, h): g = b.new_page(viewport=dict(width=w, height=h)); g.on('pageerror', lambda e: err.append((str(e) + ' ' + (getattr(e, 'stack', '') or ''))[:420])); g.on('console', lambda m: m.type == 'error' and '404' not in m.text and err.append(m.text[:200])); g.add_init_script(SHIM + "try{localStorage.setItem('mh_autolevel','1')}catch{}"); g.goto(f'http://127.0.0.1:{s.server_port}/leer'); return g
    if was == 'werte':
        SHIM += "for (const f of ['drawImage','fillRect','fill','stroke','fillText','strokeText']) CanvasRenderingContext2D.prototype[f] = () => {};"
        n = int((sys.argv + ['', '4'])[2] or 4)
        for r in wahl:
            g = seite(420, 300); g.set_default_timeout(100000)
            e = g.evaluate('''async ([v, r, n]) => { const C = await import('/game/CORE'); C.setMood('mittag', 'sommer'); const M = await import('/game/' + v), A = %s, out = []; for (let i = 0; i < n; i++) { const q = M.playBattle({ dauer: 300, schwer: 2, gegner: 'banditen', eigen: r, autopilot: A, schwerpunkt: '', meta: {} }); const iv = setInterval(() => { const x = [...document.querySelectorAll('.hb-modal:not([hidden]) .hb-btn')].find((q) => /Los|Weiter|Zurück/.test(q.textContent)); if (x) x.click(); }, 30); const e = await q; clearInterval(iv); out.push([Math.round(e.zeit), e.kills, e.sieg ? 1 : 0]); } return out; }'''.replace('CORE', core) % AP, [v, r, n])
            m = lambda k: sum(x[k] for x in e) / len(e); print(f"{r or 'ohne':13} Zeit {m(0):5.0f} s  besiegt {m(1):6.0f}  gewonnen {sum(x[2] for x in e)}/{len(e)}", flush=True); g.close()
    else:
        T = dict(falbenbund=18.6, deichbund=24, kapitaensrat=17, freibeuter=17, moosherz=15.5, rabenfels=14.3, salzbund=24, ostmark=14.2, nebelmoor=24)
        for r in [x for x in wahl if x]:
            g = seite(420, 420); g.evaluate('''async ([v, r, T]) => { const C = await import('/game/CORE'); C.setMood('mittag', 'sommer'); const M = await import('/game/' + v); const AP = %s; M.playBattle({ titel: 'Probe', dauer: 300, schwer: 2, gegner: 'banditen', eigen: r, autopilot: (q) => { if (q.t >= T && !ZEIT.halt) ZEIT.halt = ZEIT.t; return AP(q); }, schwerpunkt: '', meta: {} }); setInterval(() => { const x = [...document.querySelectorAll('.hb-modal:not([hidden]) .hb-btn')].find((q) => /Los|Weiter|Zurück/.test(q.textContent)); if (x) x.click(); }, 30); }'''.replace('CORE', core) % AP, [v, r, T[r]])
            g.wait_for_function('ZEIT.halt && ZEIT.t >= ZEIT.halt', timeout=30000); g.wait_for_timeout(200); g.screenshot(path=f'/tmp/dorf/kampf_{r}.png'); g.close()
        from PIL import Image, ImageDraw
        L = [x for x in wahl if x]; B = Image.new('RGB', (426 * 3, 426 * ((len(L) + 2) // 3))); d = ImageDraw.Draw(B)
        for i, r in enumerate(L): B.paste(Image.open(f'/tmp/dorf/kampf_{r}.png'), (426 * (i % 3), 426 * (i // 3))); d.text((426 * (i % 3) + 8, 426 * (i // 3) + 400), r, fill='white')
        B.save('/tmp/dorf/kampf_bogen.png')
    print('Fehler', sorted(set(err))[:6]); b.close()
