#!/usr/bin/env python3
"""Fotografiert Dörfer ohne Anmeldung (dorftest.html). Beispiele:
  python3 tools/dorfbilder.py spieler            echte Spielerdörfer (tools/dorf_layouts.json)
  python3 tools/dorfbilder.py alle               alle 16 Gegenden als Stadt mit Mauer und Palisade
  python3 tools/dorfbilder.py eins hochtal --s winter --w 700 --x 100 --y 330   Ausschnitt
Ablage: /tmp/dorf/*.png. Mit --bogen zusätzlich ein Übersichtsbild (spart Token beim Ansehen)."""
import argparse, json, os, sys, threading, functools, http.server, urllib.parse
from playwright.sync_api import sync_playwright
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANDE = ['hochtal','seeufer','klamm','heide','urwald','fjord','moor','kueste','aue','weinhang','kalk','birken','alm','flussstadt','hafen','seestadt','insel']
KERN = ['langhaus','dorfbrunnen','wohnhaus','schmiede','lagerhaus','scheune','stall','schrein','wachturm','gasthaus','holzplatz','baeckerei','wohnhaus','wohnhaus','heilerhaus','markt','steinhaus','wohnhaus','saegewerk','imkerei','wohnhaus','steinmetz','holzfaeller']
VOR = {92:'feld',24:'wohnhaus',25:'wohnhaus',26:'gerberei',27:'wohnhaus',28:'zimmerei',29:'steinhaus',30:'wohnhaus',32:'weberei',34:'kaserne',36:'wohnhaus',48:'bauernhof',50:'muehle',73:'bauernhof',77:'muehle',75:'obstgarten',79:'gemuesegarten'}
def stadt(mauer='steinmauer', st=2, land=''):
    l = [[t, i + 1] for i, t in enumerate(KERN)]
    if land == 'insel':
        for e in l:
            e[0] = {'markt': 'purpurkueche', 'baeckerei': 'zitrusgarten', 'imkerei': 'wohnhaus', 'feld': 'aschereben', 'stall': 'bootswerft'}.get(e[0], e[0])
    if st: l += [[t, i] for i, t in VOR.items()]
    if mauer: l.append(['palisade', 90])
    if mauer == 'steinmauer': l.append(['steinmauer', 91])
    return l
a = argparse.ArgumentParser(); a.add_argument('was'); a.add_argument('land', nargs='?'); a.add_argument('--stil', default='', help='gemaltes Dorfbild: 1 = wie im Spiel, sonst Wildwuchs 0 bis 0.99')
a.add_argument('--s', default='sommer'); a.add_argument('--t', default='mittag'); a.add_argument('--mauer', default='steinmauer'); a.add_argument('--st', type=int, default=2)
a.add_argument('--w', type=int, default=1440); a.add_argument('--x', type=int, default=-240); a.add_argument('--y', type=int, default=300); a.add_argument('--h', type=int, default=0); a.add_argument('--px', type=int, default=1440); a.add_argument('--bogen', action='store_true'); a.add_argument('--held', action='store_true', help='echte Spielansicht mit eigener Figur (--px Breite, --h Höhe des Bildschirms)'); a.add_argument('--dorf'); a.add_argument('--wt', default='', help='Wetter: klar, wolkig, regen, nebel, schnee, gewitter, sturm, schneesturm'); a.add_argument('--warte', type=int, default=300)
o = a.parse_args()
os.makedirs('/tmp/dorf', exist_ok=True)
if o.was == 'spieler':
    J = json.load(open(ROOT + '/tools/dorf_layouts.json')); jobs = [(d['name'], d['land'], d['st'], d['layout'], d.get('stufen') or {}) for d in J if not o.dorf or d['name'] == o.dorf]
else:
    jobs = [(x, x, o.st, stadt(None if o.mauer == 'keine' else o.mauer, o.st, x), {'92': 5}) for x in ([o.land] if o.was == 'eins' else LANDE)]
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *k): pass
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Q, directory=ROOT)); threading.Thread(target=srv.serve_forever, daemon=True).start()
files = []
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
    for name, land, st, lay, sf in jobs:
        h = o.h or int((540 + [100, 172, 380, 380][st] - o.y))
        pg = b.new_page(viewport={'width': o.px, 'height': h if o.held else int(h * o.px / o.w)})
        q = urllib.parse.urlencode({'land': land, 's': o.s, 't': o.t, 'st': st, 'l': json.dumps(lay), 'sf': json.dumps(sf), 'w': o.w, 'x0': o.x, 'y0': o.y, **({'held': 1} if o.held else {}), **({'wt': o.wt} if o.wt else {}), **({'stil': o.stil} if o.stil else {})})
        pg.goto(f'http://127.0.0.1:{srv.server_port}/dorftest.html?{q}'); pg.wait_for_function('window.__done||window.__err?.length', timeout=120000); pg.wait_for_timeout(o.warte)
        f = f'/tmp/dorf/{name}_{o.s}_{o.t}{'_' + o.wt if o.wt else ''}.png'; pg.screenshot(path=f); files.append((name, f)); e = pg.evaluate('window.__err'); print(f, e or 'ok'); pg.close()
    b.close()
if o.bogen:
    from PIL import Image, ImageDraw
    ims = [Image.open(f).convert('RGB') for _, f in files]; W = 760; ims = [i.resize((W, int(i.height * W / i.width)), Image.LANCZOS) for i in ims]
    H = max(i.height for i in ims)
    for k in range(0, len(ims), 6):
        t = ims[k:k + 6]; B = Image.new('RGB', (W * 2, H * ((len(t) + 1) // 2))); d = ImageDraw.Draw(B)
        for j, i in enumerate(t): B.paste(i, (W * (j % 2), H * (j // 2))); d.text((W * (j % 2) + 6, H * (j // 2) + 4), files[k + j][0], fill='white')
        B.save(f'/tmp/dorf/bogen{k // 6}.png'); print(f'/tmp/dorf/bogen{k // 6}.png')
