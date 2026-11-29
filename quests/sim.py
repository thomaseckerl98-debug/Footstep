# Durchspielen aller Wege: erreichbare Enden, Szenen ohne sichtbare Wahl
import sys
def cond(w, flags, pk, chronik=None):
    if not w: return True
    if 'flag' in w and w['flag'] not in flags: return False
    if 'nicht_flag' in w and w['nicht_flag'] in flags: return False
    if 'flag_eines' in w and not any(f in flags for f in w['flag_eines']): return False
    for k, v in w.get('punkte_min', {}).items():
        if pk.get(k, 0) < v: return False
    for k, v in w.get('punkte_max', {}).items():
        if pk.get(k, 0) > v: return False
    if 'chronik' in w and chronik is not None and w['chronik'] not in chronik: return False
    if 'nicht_chronik' in w and chronik is not None and w['nicht_chronik'] in chronik: return False
    return True
def apply(f, flags, pk):
    if not f: return flags, pk
    flags = flags | set(f.get('flag', [])); pk = dict(pk)
    for k, v in f.get('punkte', {}).items(): pk[k] = pk.get(k, 0) + v
    return flags, pk
def sim(q, chronik=None, limit=200000):
    sz = q['szenen']; enden = {}; tot = set(); seen = set(); st = [(q['start'], frozenset(), ())]; n = 0
    while st and n < limit:
        k, fl, pkt = st.pop(); pk = dict(pkt); key = (k, fl, pkt)
        if key in seen: continue
        seen.add(key); n += 1; s = sz[k]
        if any(abs(v) > 12 for v in pk.values()): enden.setdefault('PUNKTE-SCHLEIFE bei ' + k, set()); continue
        fl2, pk2 = apply(s.get('folgen') if not s.get('ende') else None, set(fl), pk)
        if s.get('ende'): enden.setdefault(k, set()).add(pk.get('weg', 0)); continue
        nxt = []
        if 'reise' in s: nxt.append((s['reise']['weiter'], None)); nxt += [(b, None) for b in s['reise'].get('begegnung', {}).get('szenen', [])]
        for kk in ('minispiel', 'raetsel'):
            if kk in s: nxt += [(s[kk]['erfolg']['weiter'], s[kk]['erfolg'].get('folgen')), (s[kk]['misserfolg']['weiter'], s[kk]['misserfolg'].get('folgen'))]
        sicht = 0
        for o in s.get('optionen', []):
            if not cond(o.get('wenn'), fl2, pk2, chronik): continue
            sicht += 1
            if 'probe' in o: nxt += [(o['erfolg']['weiter'], o['erfolg'].get('folgen')), (o['misserfolg']['weiter'], o['misserfolg'].get('folgen'))]
            else: nxt.append((o['weiter'], o.get('folgen')))
        if not sicht and not ('reise' in s or 'minispiel' in s or 'raetsel' in s): tot.add(k)
        for t, f in nxt:
            a, b = apply(f, fl2, pk2); st.append((t, frozenset(a), tuple(sorted(b.items()))))
    return enden, tot, n
if __name__ == '__main__':
    import importlib
    for mod in sys.argv[1:]:
        m = importlib.import_module(mod)
        for q in m.Q:
            chr_ = q.get('_test_chronik')
            enden, tot, n = sim(q, chr_)
            alle = [k for k, s in q['szenen'].items() if s.get('ende')]
            fehlt = [k for k in alle if k not in enden]
            print(f"{q['id']:16} Zustände {n:6}  Enden {sorted(enden)}  {'FEHLT ' + str(fehlt) if fehlt else ''} {'TOT ' + str(sorted(tot)) if tot else ''}")
