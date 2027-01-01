#!/usr/bin/env python3
"""Alle Gebäudetypen auf einem Bild (bautest.html): /tmp/dorf/bau.png. Aufruf: python3 tools/baubogen.py [jahreszeit] [tageszeit]"""
import sys, os, threading, functools, http.server
from playwright.sync_api import sync_playwright
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *k): pass
s = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Q, directory=R)); threading.Thread(target=s.serve_forever, daemon=True).start()
os.makedirs('/tmp/dorf', exist_ok=True)
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox']); g = b.new_page(viewport={'width': 2000, 'height': 1500})
    g.goto(f"http://127.0.0.1:{s.server_port}/bautest.html?s={(sys.argv + ['sommer'])[1]}&t={(sys.argv + ['', 'mittag'])[2] or 'mittag'}{("&" + sys.argv[3]) if len(sys.argv) > 3 else "&cols=12&cw=166&ch=165&sc=1"}"); g.wait_for_function('window.__done', timeout=60000)
    g.screenshot(path='/tmp/dorf/bau.png'); print(g.evaluate('window.__err')); b.close()
