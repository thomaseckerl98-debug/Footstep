#!/usr/bin/env python3
"""Zählt ?v= für alle geänderten Dateien hoch, auch bei allen, die sie einbinden (bis index.html). Vor jedem Commit ausführen, genau einmal.
So lädt kein Browser alte und neue Module gemischt."""
import re, subprocess, glob, os
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
quellen = ['index.html', 'app.js', 'sw.js'] + glob.glob('game/*.js') + [f for f in ('dorftest.html',) if os.path.exists(f)]
st = subprocess.run(['git', 'status', '--porcelain'], capture_output=True, text=True).stdout.split('\n')
offen = [l[3:] for l in st if l[3:].startswith('game/') or l[3:] in ('app.js', 'style.css', 'config.js')]
fertig = set()
while offen:
    f = offen.pop(0)
    if f in fertig: continue
    fertig.add(f); n = os.path.basename(f); pat = re.compile(r'(?<![\w-])' + re.escape(n) + r'\?v=(\d+)')
    alle = {q: open(q).read() for q in quellen}; v = [int(x) for t in alle.values() for x in pat.findall(t)]
    if not v: continue
    neu = max(v) + 1
    for q, t in alle.items():
        t2 = pat.sub(f'{n}?v={neu}', t)
        if t2 != t:
            open(q, 'w').write(t2)
            if q not in fertig and q != 'index.html' and q.endswith('.js'): offen.append(q)
    print(f'{n} -> v={neu}')
