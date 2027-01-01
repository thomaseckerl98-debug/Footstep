#!/usr/bin/env python3
"""Weltkarte mit Musterdaten (ohne Anmeldung): Truppen in drei Größen und Vermummte. python3 tools/kartenbild.py [sommer|herbst|winter|fruehling] → /tmp/dorf/karte*.png"""
import sys, os, json, threading, functools, http.server, datetime as D
from playwright.sync_api import sync_playwright
from musterwetter import musterwetter
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); jz = (sys.argv + ['winter'])[1]
orte = [dict(o, mauer=0, tuerme=0, spezial=[], wohlstand=50, haeuser=o.get('haeuser') or 6) for o in json.load(open(R + '/tools/orte_neu.json')) if o.get('x')]
orte += [dict(o) for o in json.load(open(R + '/tools/orte_osten.json'))['orte']]
ins = json.load(open(R + '/tools/orte_inseln.json')); orte += [dict(o) for o in ins['orte']]
orte += [dict(id=i, name=n, art='dorf', x=x, y=y, reich='frei', haeuser=10, stil='holz', mauer=0, tuerme=0, spezial=[], einwohner=40, wohlstand=50) for i, n, x, y in [('v2', 'Tannhöhe', 2445, 905), ('v4', 'Rotklamm', 2245, 1235), ('v3', 'Nebelfjord', 2440, 1640)]]
j = D.datetime.now(D.timezone.utc); t = lambda m: (j + D.timedelta(minutes=m)).isoformat()
def heer(i, von, nach, n, gr, ab, bis, seite='V', farbe='#3a6ab0'):
    o = {x['id']: x for x in orte}; a, b = o[von], o[nach]
    return dict(id=i, von=von, nach=nach, von_pos=dict(x=a['x'], y=a['y']), nach_pos=dict(x=b['x'], y=b['y']), ab=t(ab), bis=t(bis), anzahl=n, gr=gr, name='Truppe aus ' + a['name'], seite=seite, ziel_name=b['name'], von_name=a['name'], farbe=farbe, ich=False)
U = dict(karren=[], trupps=[], lager=[], esel=[], reisende=[], tauben=[], marken=[], boten=[dict(id=i, art=a, von='v2', von_pos=dict(x=x, y=y), nach_pos=dict(x=x2, y=y2), ab=t(-10), bis=t(10), farbe=f, ich=i == 1) for i, a, x, y, x2, y2, f in [(1, 'karren', 2445, 905, 2245, 1235, '#b5623c'), (2, 'taube', 2445, 905, 2245, 1235, '#f2efe8'), (3, 'taube', 2440, 1640, 2300, 1100, '#e0a08c'), (4, 'karren', 2440, 1640, 2245, 1235, '#d0a83c'), (5, 'taube', 2700, 1200, 2440, 1000, '#cdb8e6'), (6, 'karren', 2620, 1000, 2700, 1250, '#6f9a55')]],
  heere=[heer('4', 'v2', 'sonnhafen', 9, 2, -70, 90), heer('1', 'v2', 'v4', 4, 1, -8, 16), heer('2', 'v2', 'v3', 12, 2, -12, 33, 'A', '#b04030'), heer('3', 'v4', 'v3', 34, 3, -10, 20)],
  vermummte=[dict(id='a', gr=2, p0=dict(x=2560, y=1130), p1=dict(x=2566, y=1150), ab=t(-1), bis=t(2), geht=True, eigen=None), dict(id='b', gr=1, p0=dict(x=2330, y=1420), p1=dict(x=2330, y=1420), ab=t(0), bis=t(3), geht=False, eigen=None), dict(id='c', gr=3, p0=dict(x=2620, y=1450), p1=dict(x=2610, y=1465), ab=t(-1), bis=t(2), geht=True, eigen=dict(anzahl=24, ziel='Rotklamm', bis=t(20)))])
K = dict(jetzt={'fruehling': '2027-04-10T12:00:00Z', 'sommer': '2027-07-10T12:00:00Z', 'herbst': '2026-10-10T12:00:00Z'}.get(jz, j.isoformat()), orte=orte, reiche={'frei': dict(name='frei', farbe='#8a8a8a'), 'falbenbund': dict(name='Falbenbund der Weite', kurz='Falbenbund', herrscher='Hedda Langzügel', farbe='#c9903f', stufe=2, taktik='Scheinflucht', brauch='Der Große Ritt'), 'kapitaensrat': dict(name='Kapitänsrat der Sonneninseln', kurz='Kapitänsrat', herrscher='Kapitänin Ilaria Windfang', farbe='#9a5ab0', stufe=2), 'freibeuter': dict(name='Freibeuter vom Zackeneiland', kurz='Freibeuter', herrscher='Käpten Jorna Dreifinger', farbe='#5a4650', stufe=2), 'deichbund': dict(name='Deichbund am Morgensee', kurz='Deichbund', herrscher='Deichgräfin Imke Bohlen', farbe='#4a6fb0', stufe=2, taktik='Die Flutung', brauch='Deichpflicht'), **{k: dict(name=n, kurz=n, farbe=f, stufe=2) for k, n, f in [('moosherz', 'Moosherz', '#d9a531'), ('rabenfels', 'Rabenfels', '#5b7fa8'), ('salzbund', 'Salzbund', '#3a9a96'), ('ostmark', 'Ostmark', '#b0453b'), ('nebelmoor', 'Moorstämme', '#7a8a3a')]}}, spieler=[], beziehungen=[], ereignisse=[], wege=[dict(w, n=1, neu=False, friert=False, k=w['laenge']) for w in json.load(open(R + '/tools/orte_osten.json'))['wege'] + ins['wege'] if w['typ'] != 'kandidat' and {w['a'], w['b']} <= {o['id'] for o in orte}], chronik=[], see=[z[:4] for z in ins['see'] if z[4]])
html = '<!doctype html><meta charset=utf-8><link rel=stylesheet href=/style.css><body><script type=module>import{Weltkarte}from"/game/weltkarte.js";const K=%s,U=%s,WT=%s;const db={rpc:async(f)=>({data:f=="welt_karte"?K:f=="welt_unterwegs"?U:f=="wetter_info"?WT:null})};const w=new Weltkarte({db});await w.oeffnen();window.w=w;</script>' % (json.dumps(K), json.dumps(U), json.dumps(musterwetter('schneesturm', 'sturm' if 'seesturm' in sys.argv else 'wolkig')))
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *k): pass
    def do_GET(self):
        if self.path.startswith('/karte?'): self.send_response(200); self.send_header('Content-Type', 'text/html'); self.end_headers(); self.wfile.write(html.encode()); return
        super().do_GET()
s = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Q, directory=R)); threading.Thread(target=s.serve_forever, daemon=True).start()
os.makedirs('/tmp/dorf', exist_ok=True)
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox']); g = b.new_page(viewport=dict(width=1200, height=900)); er = []; g.on('pageerror', lambda e: er.append(str(e))); g.on('console', lambda m: m.type in ('error', 'warning') and er.append(m.text))
    g.goto(f'http://127.0.0.1:{s.server_port}/karte?jahreszeit={jz}'); g.wait_for_function('window.w&&w.unterwegs', timeout=60000)
    for n, sc in (('nah', 1.6), ('mittel', .8), ('fern', .22), ('weite', .75), ('deich', .75), ('warf', 1.9), ('inseln', .55), ('sonnhafen', 1.6), ('zacken', 1.3), ('ganz', .16)):
        if len(sys.argv) > 2 and n not in sys.argv[2].split(','): continue
        g.evaluate(f'w.s={sc};w.cx={dict(inseln=-560,sonnhafen=next(o['x'] for o in orte if o['id'] == 'sonnhafen'),zacken=next(o['x'] for o in orte if o['id'] == 'klippennest'),ganz=2030,weite=4760,deich=4760,warf=4760,fern=2800).get(n, 2420)};w.cy={dict(inseln=1500,sonnhafen=next(o['y'] for o in orte if o['id'] == 'sonnhafen'),zacken=next(o['y'] for o in orte if o['id'] == 'klippennest'),ganz=1500,weite=960,deich=2360,warf=2540,fern=1500).get(n, 1270)}'); g.wait_for_timeout(9000 if n in ('nah', 'weite', 'deich') else 5000); g.screenshot(path=f'/tmp/dorf/karte_{n}.png')
    print(er[:6], g.evaluate('[w.jz,(w.uwTreffer||[]).map(x=>x.html)]')); b.close()
