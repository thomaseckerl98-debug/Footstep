#!/usr/bin/env python3
"""Die echte App ohne Anmeldung: app.js mit einer nachgebauten Datenbank (Musterantworten). python3 tools/appbild.py → /tmp/dorf/app_handy.png, app_pc.png"""
import sys, os, re, json, threading, functools, http.server
from playwright.sync_api import sync_playwright
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
schritte = [dict(id='feuer', art='feuer', text='Oda sitzt im Langhaus vor dem kalten Herd und könnte Gesellschaft brauchen.', knopf='Dazusetzen'), dict(id='reden1lichter', art='reden', ziel=1, thema='lichter', text='Oda erzählt von Lichtern, die nachts zwischen den Bäumen tanzen.', knopf='Nachfragen'), dict(id='abschied', art='menu', ziel='training', text='Du willst Schluss machen? Gib deiner Figur etwas zu tun, bis du wiederkommst.', knopf='Etwas aussuchen')]
from musterwetter import musterwetter
if 'nachhall' in sys.argv: schritte.insert(0, dict(id='nachhall5', art='nachhall', ziel=5, text='Ein Brief vom alten Winzer ist da. Es geht um „Wein und Grenzsteine“.', knopf='Lesen', brief=dict(art='brief', von='dem alten Winzer', titel='Wein und Grenzsteine', text='„Mein Enkel sagt, es gefällt ihm bei Euch. Ich habe nach unserem Abend etwas getan, das ich dreißig Jahre nicht konnte: Ich habe den Becher meines Bruders vom Brett genommen und daraus getrunken. Er hat einen Sprung, der war schon immer da. Ich hatte ihn vergessen. Danke fürs Zuhören.“')))
A = {'naechster_schritt': dict(gruss='Schön, dass du wieder da bist. Inzwischen: Eine Holzfällerhütte ist fertig.', schritte=schritte), 'get_village_state': dict(layout=[['langhaus', 1], ['wohnhaus', 3], ['feld', 13], ['holzfaeller', 5]], siedlung=0, holz=60, extras=[], auftraege=[]),
     'get_my_village': [dict(village_name='Wolfsschlucht', character_name='Probe Wanda', landschaft='tannicht')], 'get_my_character': dict(name='Probe Wanda', look=dict(w=1, top='#4a5a6a', legs='#4a3e30', hair='#6b4528', skin='#e4b48c'), startpaket=True), 'startregion_info': dict(darf=False), 'get_my_residents': dict(residents=[dict(id=1, name='Oda', job='Bäuerin', look=dict(w=1, top='#5a6a3a', legs='#4a3e30', hair='#6b4528', skin='#e4b48c'))]), 'schlacht_status': [], 'get_npc_brief': dict(wissen=['lichter', 'lichter_eiche'], gefragt=[], gehoert=[], auftrag_optionen=[], neuigkeiten=[]), 'ai_status': dict(verfuegbar=False), 'hinweise_status': []}
A['wetter_info'] = musterwetter('schneesturm' if 'schneesturm' in sys.argv else 'heiter')
if 'fund' in sys.argv:  # stiller Ort und Fundbuch
    fu = [dict(ort='Steg am Klarbach', titel='Das lose Brett', text='Das dritte Brett von links klappert, wenn man darauf tritt. Darunter hängt an einer Schnur ein Krug im kalten Wasser. Du lässt ihn hängen. Jemand freut sich darauf.'), dict(ort='Hohlweg', titel='Ein höflicher Räuber', text='In die Böschung ist ein Satz geritzt: „Verzeiht wegen gestern. Der Käse war gut.“ Darunter, in anderer Schrift: „Es war mein letzter.“')]
    schritte.insert(0, dict(id='ort', art='ort', text='Du bist angekommen: Steg am Klarbach. Sieh dich in Ruhe um.', knopf='Umsehen'))
    A['ort_besuch'] = dict(id='steg', name='Steg am Klarbach', art='sonder', text='Ein schmaler Holzsteg über den Klarbach. Manchmal steht jemand dort und verlangt Zoll.', spezial=['steg'], reich=None, bild=json.loads(os.environ.get('ORTBILD', '{}')), heim=dict(id='v1', name='Wolfsschlucht', minuten=11), bewohner=[], spieler=[], quests=[], neuigkeiten=[])
    A['ort_umsehen'] = dict(neu=True, stimmung='Feiner Reif liegt auf allem.', rest=1, gefunden=2, gesamt=40, **{k: fu[0][k] for k in ('titel', 'text')}); A['fundbuch_liste'] = dict(gesamt=40, funde=fu); A['news_postfach'] = dict(zaehler={}, items=[], kapitel=None, offen=0)
if 'werk' in sys.argv:  # gemeinsames Werk, Naturfund nach der Arbeit, Fundbuch mit Tieren
    import re as _re; NA = [l.split('|') for l in open(R + '/tools/m205.py').read().split("for l in \'\'\'")[1].split("\'\'\'")[0].split(chr(10))]; J4 = dict(f='fruehling', s='sommer', h='herbst', w='winter')
    schritte[:] = [dict(id='werk', art='werk', text='Viele Dörfer bauen zusammen: „Die Brücke der Nachbarn“. Auf der Tafel ist noch Platz für deinen Namen.', knopf='Ansehen')]
    A['werk_status'] = dict(id=os.environ.get('WERK', 'bruecke'), name='Die Brücke der Nachbarn', text='Seit Menschengedenken watet man hier durch den Fluss oder geht einen halben Tag außen herum.', status='im_bau', anteil=float(os.environ.get('ANTEIL', '0.62')), rest_heute=30, teile=[dict(res='holz', name='Holz', soll=160, ist=96, lager=120, kann=30), dict(res='stein', name='Stein', soll=90, ist=90, lager=40, kann=0)], tafel=[dict(name='Probe Wanda', spieler=True, ich=True), dict(name='Leute aus Traubenhang'), dict(name='Leute aus Kelterbach')], fertig=[])
    A['fundbuch_liste'] = dict(gesamt=50, funde=[], geschichten=[], freunde=[], natur=[dict(form=n[1], name=n[2], f1=n[3], f2=n[4], text=n[7], ort='Wolfsschlucht', anzahl=1) if k % 4 else dict(form=n[1], jz=[J4[x] for x in n[5]], wo=n[6].split(',')) for k, n in enumerate(NA)]); A['news_postfach'] = dict(zaehler={}, items=[], kapitel=None, offen=0)
if 'neu' in sys.argv: A['get_my_character'] = dict(name='Probe Wanda', look=None, startpaket=False)  # der allererste Abend: Figur erstellen
LK = dict(w=1, top='#5a6a3a', legs='#4a3e30', hair='#6b4528', skin='#e4b48c', boots='#3a2a1e', belt='#3a2618')
if 'feuer' in sys.argv:  # Geschichte am Feuer, Freundschaft, Brief mit Antwort
    schritte[:] = [dict(id='l1', art='lagerfeuer', text='Oda sitzt am Feuer und hat eine Geschichte für dich: „Das Boot, das keinem gehörte“.', knopf='Dazusetzen'), dict(id='f1', art='freund', text='Oda winkt dich heran.', knopf='Hingehen'), dict(id='n1', art='nachhall', ziel=5, text='Ein Brief ist da.', knopf='Lesen', brief=dict(art='brief', von='dem alten Winzer', titel='Wein und Grenzsteine', antwort=True, text='„Mein Enkel sagt, es gefällt ihm bei Euch. Danke fürs Zuhören.“'))]
    A['feuer_hoeren'] = dict(ok=True, titel='Das Boot, das keinem gehörte', kapitel=1, letzt=False, name='Oda', look=LK, text='Ich war noch fast ein Kind, da trieb ein Boot den Fluss herunter. Leer. Ruder ordentlich eingelegt, ein Apfel auf der Bank, halb gegessen und noch nicht braun. Wer lässt denn so etwas los? Ich bin hineingewatet und habe es festgehalten. Und dann kam flussaufwärts jemand gerannt und schrie. Aber nicht: Haltet das Boot. Sondern: Lasst es fahren!')
    A['freund_moment'] = dict(ok=True, stufe=1, name='Oda', look=LK, text='Oda bricht ein Brot in der Mitte durch und hält dir die größere Hälfte hin, ohne hinzusehen.', optionen=['Die kleinere nehmen', 'Die größere nehmen'])
STUB = 'const A=%s;window.RPC=[];const q=()=>{const o=new Proxy(function(){}, {get:(t,k)=>k==="then"?(f)=>Promise.resolve({data:null,error:null}).then(f):()=>o, apply:()=>o});return o};export const createClient=()=>({rpc:(f,a)=>{window.RPC.push([f,a]);return Promise.resolve({data:f in A?A[f]:null,error:null})},from:q,channel:q,removeChannel(){},functions:{invoke:async()=>({data:null})},auth:{onAuthStateChange:(f)=>{setTimeout(()=>f("SIGNED_IN",{user:{id:"x"}}),50);return{data:{subscription:{unsubscribe(){}}}}},getSession:async()=>({data:{session:{user:{id:"x"}}}}),getUser:async()=>({data:{user:{id:"x"}}}),signOut:async()=>({})}});' % json.dumps(A)
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *k): pass
    def do_GET(self):
        n = self.path.split('?')[0]
        if n in ('/stub.js', '/app.js'):
            t = STUB if n == '/stub.js' else re.sub(r"from '[^']*supabase[^']*'", "from '/stub.js'", open(R + '/app.js').read())
            self.send_response(200); self.send_header('Content-Type', 'text/javascript'); self.end_headers(); self.wfile.write(t.encode()); return
        super().do_GET()
s = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Q, directory=R)); threading.Thread(target=s.serve_forever, daemon=True).start()
os.makedirs('/tmp/dorf', exist_ok=True)
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
    for n, w, h in (('handy', 400, 860), ('pc', 1280, 760)):
        g = b.new_page(viewport=dict(width=w, height=h)); er = []; g.on('pageerror', lambda e: er.append(str(e)[:120] + ' ' + ' '.join((getattr(e, 'stack', '') or '').split('\n')[1:3])[:200])); g.goto(f'http://127.0.0.1:{s.server_port}/index.html'); g.wait_for_timeout(12000); g.screenshot(path=f'/tmp/dorf/app_{n}.png')
        if 'wetter' in sys.argv: g.evaluate("document.getElementById('wegweiser')?.remove()"); g.wait_for_timeout(1500); g.screenshot(path=f'/tmp/dorf/app_{n}_wetter0.png'); g.click('#mood-chip'); g.wait_for_timeout(700); g.screenshot(path=f'/tmp/dorf/app_{n}_wetter.png'); print(n, er[:5]); continue
        if 'neu' in sys.argv: print(n, [e for e in er if 'chars.js' not in e][:3]); continue
        if 'werk' in sys.argv:
            g.click('#wegweiser .px-btn'); g.wait_for_timeout(1200); g.screenshot(path=f'/tmp/dorf/app_{n}_werk.png'); g.locator('.werk-ov .row .px-btn').last.click(); g.wait_for_timeout(400)
            g.click('[data-menu=quest]'); g.wait_for_timeout(700); g.click('.post-tab:has-text("Du")'); g.wait_for_timeout(300); g.click('text=Fundbuch aufschlagen'); g.wait_for_timeout(900); g.locator('.natur-karte').nth(8).click(); g.wait_for_timeout(200); g.screenshot(path=f'/tmp/dorf/app_{n}_natur.png'); print(n, [e for e in er if 'chars.js' not in e][:5]); continue
        if 'feuer' in sys.argv:
            for k in ('feuer', 'freund', 'brief'):
                g.click('#wegweiser .px-btn'); g.wait_for_timeout(1000); g.screenshot(path=f'/tmp/dorf/app_{n}_{k}.png'); g.locator('.amt-rolle .row .px-btn, .amt-rolle .nh-antwort .px-btn').last.click(); g.wait_for_timeout(600)
                if g.locator('.amt-rolle').count(): g.locator('.amt-rolle .row .px-btn').last.click(); g.wait_for_timeout(500)
            print(n, er[:5]); continue
        if 'fund' in sys.argv:
            g.click('#wegweiser .px-btn'); g.wait_for_timeout(1500); g.screenshot(path=f'/tmp/dorf/app_{n}_fund.png'); g.click('.ort-overlay .px-btn'); g.wait_for_timeout(300)
            g.click('[data-menu=quest]'); g.wait_for_timeout(700); g.click('.post-tab:has-text("Du")'); g.wait_for_timeout(300); g.click('text=Fundbuch aufschlagen'); g.wait_for_timeout(900); g.screenshot(path=f'/tmp/dorf/app_{n}_fundbuch.png'); print(n, er[:5]); continue
        if 'nachhall' in sys.argv: g.click('#wegweiser .px-btn'); g.wait_for_timeout(1200); g.screenshot(path=f'/tmp/dorf/app_{n}_nachhall.png'); print(n, g.evaluate('RPC.filter(x=>x[0]==="news_lesen")'), er[:5]); continue
        if g.locator('.ww-anderes').count(): g.click('.ww-anderes'); print(n, g.inner_text('#wegweiser'), '|', end=' '); g.click('#wegweiser .px-btn'); g.wait_for_timeout(1200); g.screenshot(path=f'/tmp/dorf/app_{n}_reden.png'); print(g.evaluate('RPC.slice(-4).map(x=>x[0])'), g.evaluate('document.body.className'))
        g.keyboard.press('Escape'); g.wait_for_timeout(1500)
        g.evaluate("document.getElementById('dialog').hidden=true;document.body.classList.remove('im-dialog');document.querySelector('[data-menu=quests]').click()"); g.wait_for_timeout(1200); g.screenshot(path=f'/tmp/dorf/app_{n}_quests.png')
        g.evaluate("document.getElementById('panel-close').click()"); g.wait_for_timeout(300); print('Karte sichtbar:', g.evaluate("getComputedStyle(document.getElementById('wegweiser')||document.body).display"))
        g.evaluate("document.querySelector('[data-menu=karte]').click()"); g.wait_for_timeout(1500); g.screenshot(path=f'/tmp/dorf/app_{n}_karte.png')
        print(n, er[:5])
    b.close()
