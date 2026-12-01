# Die 50 neuen Gebäude (Migration 077). Quelle für SQL (tools/m077.py) und den Spielkatalog (game/gebaeude_neu.js).
# Felder: id, name, akk (mit Artikel im Akkusativ), genus (m/f/n), kat (Kategorie im Spiel), rolle (Dorfrat), size,
# kosten, arbeit (Bauarbeit), max, wohn, stim, schutz, lager, ben (benötigt), laut, zuzug, mehrfach,
# bonus (Prozent je Stufe 1; +25 % je weitere Stufe), jobs [(Beruf, Rohstoff, Rate/Std., Saison, Holzverbrauch, Bauhilfe)],
# folgen (Texte im Spiel).
G = []
def g(**k):
    k.setdefault('wohn', 0); k.setdefault('stim', 0); k.setdefault('schutz', 0); k.setdefault('lager', {}); k.setdefault('ben', [])
    k.setdefault('laut', False); k.setdefault('zuzug', 0); k.setdefault('mehrfach', False); k.setdefault('bonus', {}); k.setdefault('jobs', [])
    G.append(k)

# ── Wohnen ──
g(id='grubenhaus', name='Grubenhaus', akk='ein Grubenhaus', genus='n', kat='wohnen', rolle='wohnen', size='S', kosten={'holz': 25}, arbeit=30, max=2, wohn=1, stim=-0.5, mehrfach=True,
  folgen=['Halb in die Erde gegraben, mit Grassoden gedeckt – schnell gebaut, aber eng und klamm.', 'Ein Notbehelf für den Anfang; die Leute ziehen lieber in richtige Häuser.'])
g(id='steinhaus', name='Steinhaus', akk='ein Steinhaus', genus='n', kat='wohnen', rolle='wohnen', size='M', kosten={'holz': 60, 'stein': 90}, arbeit=180, max=6, wohn=5, stim=1, schutz=0.5, ben=['steinmetz'], mehrfach=True,
  folgen=['Dicke Mauern, warm im Winter und sicher vor Feuer.', 'Teurer als Holz, hält dafür Generationen.'])
g(id='gesindehaus', name='Gesindehaus', akk='ein Gesindehaus', genus='n', kat='wohnen', rolle='wohnen', size='M', kosten={'holz': 110, 'stein': 20}, arbeit=160, max=5, wohn=4, ben=['scheune'], mehrfach=True,
  folgen=['Schlafkammern für Knechte und Mägde, gleich neben der Arbeit.', 'Viel Platz für wenig Stein.'])
g(id='bauernhof', name='Bauernhof', akk='einen Bauernhof', genus='m', kat='wohnen', rolle='wohnen', size='L', kosten={'holz': 160, 'stein': 30}, arbeit=240, max=5, wohn=5, lager={'nahrung': 40}, ben=['feld'], mehrfach=True,
  jobs=[('Großbauer', 'nahrung', 0.6, 'feld', 0, 0.3)],
  folgen=['Wohnhaus, Stall und Vorratskammer unter einem Dach.', 'Eine Familie wohnt hier und bestellt das Land drumherum.'])
g(id='herrenhaus', name='Herrenhaus', akk='ein Herrenhaus', genus='n', kat='wohnen', rolle='wohnen', size='L', kosten={'holz': 200, 'stein': 160, 'waren': 20}, arbeit=450, max=5, wohn=6, stim=4, zuzug=1, ben=['langhaus', 'steinmetz'],
  folgen=['Zeigt jedem Reisenden: Dieses Dorf ist mehr als ein Weiler.', 'Angesehene Leute ziehen eher her.'])

# ── Nahrung ──
g(id='fischerhuette', name='Fischerhütte', akk='eine Fischerhütte', genus='f', kat='nahrung', rolle='nahrung', size='S', kosten={'holz': 45}, arbeit=90, max=5,
  jobs=[('Fischerin', 'nahrung', 0.6, 'jagd', 0, 0.15)], folgen=['Netze, Reusen und ein Boot am Ufer.', 'Fisch gibt es auch, wenn die Felder ruhen – im Winter etwas weniger.'])
g(id='gemuesegarten', name='Gemüsegarten', akk='einen Gemüsegarten', genus='m', kat='nahrung', rolle='nahrung', size='M', kosten={'holz': 30}, arbeit=50, max=5, mehrfach=True,
  jobs=[('Gärtnerin', 'nahrung', 0.55, 'feld', 0, 0.15)], folgen=['Rüben, Kohl und Bohnen in ordentlichen Beeten.', 'Billig und schnell angelegt, aber im Winter kaum Ertrag.'])
g(id='obstgarten', name='Obstgarten', akk='einen Obstgarten', genus='m', kat='nahrung', rolle='nahrung', size='M', kosten={'holz': 50}, arbeit=90, max=5, stim=1,
  jobs=[('Obstbauer', 'nahrung', 0.5, 'feld', 0, 0.15)], folgen=['Äpfel, Birnen und Pflaumen – im Herbst die reichste Ernte.', 'Blühende Bäume im Frühling machen das Dorf freundlicher.'])
g(id='huehnerhof', name='Hühnerhof', akk='einen Hühnerhof', genus='m', kat='nahrung', rolle='nahrung', size='S', kosten={'holz': 35}, arbeit=60, max=4, laut=True,
  jobs=[('Geflügelmagd', 'nahrung', 0.45, None, 0, 0.15)], folgen=['Eier jeden Tag, Sommer wie Winter.', 'Der Hahn weckt das halbe Dorf.'])
g(id='schweinekoben', name='Schweinekoben', akk='einen Schweinekoben', genus='m', kat='nahrung', rolle='nahrung', size='M', kosten={'holz': 70}, arbeit=120, max=5, laut=True, ben=['feld'],
  jobs=[('Schweinehirt', 'nahrung', 0.55, None, 0, 0.2)], folgen=['Schweine fressen fast alles und werden fett.', 'Riecht man bis zum Dorfplatz.'])
g(id='kaeserei', name='Käserei', akk='eine Käserei', genus='f', kat='nahrung', rolle='nahrung', size='S', kosten={'holz': 60, 'stein': 20}, arbeit=110, max=4, ben=['stall'],
  jobs=[('Käserin', 'nahrung', 0.5, None, 0, 0.15)], folgen=['Aus Milch wird Käse, der Monate hält.', 'Ein guter Laib ist auch ein gutes Geschenk.'])
g(id='raeucherkammer', name='Räucherkammer', akk='eine Räucherkammer', genus='f', kat='nahrung', rolle='nahrung', size='S', kosten={'holz': 50, 'stein': 20}, arbeit=90, max=4, ben=['jagdhuette'], bonus={'essen': 5},
  jobs=[('Räucherer', 'nahrung', 0.3, None, 0.05, 0.15)], folgen=['Geräuchertes Fleisch und Fisch verderben nicht.', 'Das Dorf braucht weniger Vorräte, weil weniger schlecht wird.'])
g(id='pilzkeller', name='Pilzkeller', akk='einen Pilzkeller', genus='m', kat='nahrung', rolle='nahrung', size='S', kosten={'holz': 40, 'stein': 15}, arbeit=80, max=4,
  jobs=[('Pilzsammlerin', 'nahrung', 0.4, None, 0, 0.15)], folgen=['Im Dunkeln wachsen Pilze das ganze Jahr.', 'Hilft durch den Winter, wenn Felder und Gärten ruhen.'])
g(id='fischteich', name='Fischteich', akk='einen Fischteich', genus='m', kat='nahrung', rolle='nahrung', size='M', kosten={'holz': 60, 'stein': 30}, arbeit=140, max=5,
  jobs=[('Teichwirt', 'nahrung', 0.5, None, 0, 0.15)], folgen=['Karpfen im eigenen Teich, unabhängig von Fluss und Jahreszeit.', 'Abends quaken die Frösche.'])
g(id='bewaesserung', name='Bewässerungsgraben', akk='einen Bewässerungsgraben', genus='m', kat='nahrung', rolle='nahrung', size='M', kosten={'holz': 40, 'stein': 40}, arbeit=120, max=4, ben=['feld'], bonus={'nahrung': 10},
  folgen=['Gräben und Schleusen führen Wasser auf die Felder.', 'Alle Nahrung im Dorf wächst etwas besser.'])
g(id='kornspeicher', name='Kornspeicher', akk='einen Kornspeicher', genus='m', kat='lager', rolle='lager', size='M', kosten={'holz': 80, 'stein': 40}, arbeit=150, max=5, lager={'nahrung': 200}, ben=['feld'], bonus={'essen': 5},
  folgen=['Auf Steinfüßen, damit keine Mäuse hineinkommen.', 'Mehr Platz für Vorräte, und weniger verdirbt.'])

# ── Holz und Stein ──
g(id='foersterei', name='Försterei', akk='eine Försterei', genus='f', kat='handwerk', rolle='holz', size='S', kosten={'holz': 50}, arbeit=90, max=5, ben=['holzfaeller'], bonus={'holz': 10},
  jobs=[('Förster', 'holz', 0.4, None, 0, 0.4)], folgen=['Der Förster pflanzt nach, was gefällt wird.', 'Alles Holz im Dorf kommt etwas reichlicher.'])
g(id='holzplatz', name='Holzplatz', akk='einen Holzplatz', genus='m', kat='lager', rolle='lager', size='M', kosten={'holz': 60}, arbeit=80, max=5, lager={'holz': 200},
  folgen=['Überdachte Stapel, damit das Holz trocken bleibt.', 'Viel mehr Platz für Holz.'])
g(id='steinbruch', name='Steinbruch', akk='einen Steinbruch', genus='m', kat='handwerk', rolle='stein', size='L', kosten={'holz': 90}, arbeit=180, max=5, ben=['steinmetz'], laut=True,
  jobs=[('Steinbrecher', 'stein', 0.6, None, 0, 0.4)], folgen=['Keile, Hämmer und Staub: hier kommt der Stein her.', 'Laut – nicht neben die Wohnhäuser bauen.'])
g(id='lehmgrube', name='Lehmgrube', akk='eine Lehmgrube', genus='f', kat='handwerk', rolle='stein', size='M', kosten={'holz': 40}, arbeit=70, max=4,
  jobs=[('Lehmstecher', 'stein', 0.35, None, 0, 0.3)], folgen=['Lehm für Wände und Öfen – ein billiger Ersatz für Stein.', 'Geht auch ohne Steinmetz.'])
g(id='ziegelei', name='Ziegelei', akk='eine Ziegelei', genus='f', kat='handwerk', rolle='stein', size='M', kosten={'holz': 80, 'stein': 30}, arbeit=160, max=4, ben=['lehmgrube'], bonus={'bau': 5},
  jobs=[('Ziegler', 'stein', 0.45, None, 0.1, 0.3)], folgen=['Gebrannte Ziegel aus Lehm.', 'Mit Ziegeln wird überall etwas schneller gebaut.'])
g(id='erzgrube', name='Erzgrube', akk='eine Erzgrube', genus='f', kat='handwerk', rolle='waren', size='L', kosten={'holz': 120, 'stein': 40}, arbeit=260, max=5, ben=['steinmetz'], laut=True,
  jobs=[('Erzhauer', 'waren', 0.3, None, 0, 0.3)], folgen=['Ein Stollen in den Hang, Eisenerz in Körben.', 'Erz ist der Anfang von Werkzeug und Waffen.'])
g(id='zimmerei', name='Zimmerei', akk='eine Zimmerei', genus='f', kat='handwerk', rolle='holz', size='M', kosten={'holz': 90, 'waren': 5}, arbeit=170, max=4, ben=['saegewerk'], laut=True, bonus={'bau': 10},
  jobs=[('Dachdecker', 'holz', 0.25, None, 0, 0.8)], folgen=['Balken, Dachstühle und Gerüste werden hier vorbereitet.', 'Alles wird deutlich schneller gebaut.'])
g(id='pechsiederei', name='Pechsiederei', akk='eine Pechsiederei', genus='f', kat='handwerk', rolle='waren', size='S', kosten={'holz': 40}, arbeit=80, max=4, ben=['holzfaeller'],
  jobs=[('Pechsieder', 'waren', 0.2, None, 0.1, 0.15)], folgen=['Aus Harz wird Pech – für Fässer, Boote und Fackeln.', 'Der Rauch beißt in den Augen.'])

# ── Handwerk und Waren ──
g(id='seilerei', name='Seilerei', akk='eine Seilerei', genus='f', kat='handwerk', rolle='waren', size='M', kosten={'holz': 60}, arbeit=110, max=4, bonus={'bau': 5},
  jobs=[('Seiler', 'waren', 0.22, None, 0, 0.2)], folgen=['Eine lange Bahn, auf der Hanf zu Seilen gedreht wird.', 'Seile und Flaschenzüge helfen beim Bauen.'])
g(id='korbflechterei', name='Korbflechterei', akk='eine Korbflechterei', genus='f', kat='handwerk', rolle='waren', size='S', kosten={'holz': 30}, arbeit=60, max=4,
  jobs=[('Korbflechterin', 'waren', 0.18, None, 0, 0.15)], folgen=['Körbe aus Weidenruten, gebraucht in jedem Haus.', 'Billige Waren schon am Anfang.'])
g(id='tischlerei', name='Tischlerei', akk='eine Tischlerei', genus='f', kat='handwerk', rolle='waren', size='S', kosten={'holz': 60}, arbeit=120, max=4, stim=1, ben=['saegewerk'],
  jobs=[('Tischler', 'waren', 0.24, None, 0, 0.3)], folgen=['Tische, Truhen und Betten.', 'Gute Möbel machen die Häuser wohnlicher.'])
g(id='faerberei', name='Färberei', akk='eine Färberei', genus='f', kat='handwerk', rolle='waren', size='S', kosten={'holz': 50, 'stein': 10}, arbeit=100, max=4, stim=1, ben=['weberei'],
  jobs=[('Färberin', 'waren', 0.2, None, 0, 0.15)], folgen=['Bunte Bahnen trocknen im Wind.', 'Farbige Kleider – das Dorf wirkt lebendiger.'])
g(id='kuerschnerei', name='Kürschnerei', akk='eine Kürschnerei', genus='f', kat='handwerk', rolle='waren', size='S', kosten={'holz': 55}, arbeit=100, max=4, ben=['gerberei'],
  jobs=[('Kürschner', 'waren', 0.24, None, 0, 0.15)], folgen=['Pelzmäntel und Mützen für den Winter.', 'Begehrt bei Händlern aus dem Süden.'])
g(id='glashuette', name='Glashütte', akk='eine Glashütte', genus='f', kat='handwerk', rolle='waren', size='M', kosten={'holz': 90, 'stein': 60}, arbeit=220, max=4, stim=1, ben=['koehlerei'],
  jobs=[('Glasbläser', 'waren', 0.3, None, 0.2, 0.15)], folgen=['Grünes Waldglas für Becher und Fenster.', 'Braucht viel Holz für die Glut.'])
g(id='werkzeugmacherei', name='Werkzeugmacherei', akk='eine Werkzeugmacherei', genus='f', kat='handwerk', rolle='waren', size='S', kosten={'holz': 50, 'stein': 30}, arbeit=130, max=4, ben=['schmiede'], bonus={'holz': 5, 'stein': 5},
  jobs=[('Werkzeugmacher', 'waren', 0.18, None, 0.1, 0.3)], folgen=['Äxte, Sägen und Meißel nach Maß.', 'Mit gutem Werkzeug kommt mehr Holz und Stein zusammen.'])
g(id='bognerei', name='Bognerei', akk='eine Bognerei', genus='f', kat='handwerk', rolle='waren', size='S', kosten={'holz': 50}, arbeit=100, max=4, schutz=1, ben=['jagdhuette'],
  jobs=[('Bogner', 'waren', 0.2, None, 0, 0.15)], folgen=['Langbögen aus Eibe, Sehnen aus Hanf.', 'Ein Dorf mit Bögen ist schwerer zu überfallen.'])
g(id='salzsiede', name='Salzsiede', akk='eine Salzsiede', genus='f', kat='handwerk', rolle='waren', size='M', kosten={'holz': 70, 'stein': 30}, arbeit=150, max=4, bonus={'essen': 5},
  jobs=[('Salzsieder', 'waren', 0.22, None, 0.15, 0.15)], folgen=['In großen Pfannen wird Sole zu Salz gesotten.', 'Gesalzenes hält länger: weniger Vorräte verderben.'])
g(id='ruestkammer', name='Rüstkammer', akk='eine Rüstkammer', genus='f', kat='schutz', rolle='waren', size='M', kosten={'holz': 70, 'stein': 70, 'waren': 10}, arbeit=230, max=4, schutz=2, ben=['schmiede'],
  jobs=[('Plattner', 'waren', 0.22, None, 0.1, 0.3)], folgen=['Helme, Kettenhemden und Schilde in Reih und Glied.', 'Wer gerüstet ist, verteidigt besser.'])

# ── Gemeinschaft ──
g(id='badehaus', name='Badehaus', akk='ein Badehaus', genus='n', kat='gemeinschaft', rolle='gemeinschaft', size='M', kosten={'holz': 90, 'stein': 50}, arbeit=200, max=5, stim=3,
  jobs=[('Bader', 'stimmung', 0.8, None, 0.1, 0.15)], folgen=['Heißes Wasser, Dampf und Gerede.', 'Saubere Leute sind fröhlichere Leute – kostet aber Holz.'])
g(id='festwiese', name='Festwiese', akk='eine Festwiese', genus='f', kat='gemeinschaft', rolle='gemeinschaft', size='L', kosten={'holz': 60}, arbeit=90, max=4, stim=3, zuzug=1,
  folgen=['Maibaum, Tanzboden und Feuerstelle.', 'Feste ziehen Leute aus der Umgebung an.'])
g(id='dorfbrunnen', name='Dorfbrunnen', akk='einen Dorfbrunnen', genus='m', kat='gemeinschaft', rolle='gemeinschaft', size='S', kosten={'stein': 50}, arbeit=90, max=4, stim=2, zuzug=0.5,
  folgen=['Sauberes Wasser mitten im Dorf.', 'Hier trifft man sich und erfährt alles Neue.'])
g(id='kraeutergarten', name='Kräutergarten', akk='einen Kräutergarten', genus='m', kat='gemeinschaft', rolle='gemeinschaft', size='S', kosten={'holz': 30}, arbeit=60, max=4, stim=1,
  jobs=[('Kräutersammlerin', 'stimmung', 0.6, None, 0, 0.15)], folgen=['Salbei, Kamille und Arnika.', 'Hausmittel gegen kleine Wehwehchen heben die Laune.'])
g(id='dorfschule', name='Dorfschule', akk='eine Dorfschule', genus='f', kat='gemeinschaft', rolle='gemeinschaft', size='M', kosten={'holz': 90, 'stein': 40}, arbeit=190, max=4, zuzug=1, ben=['schreibstube'], bonus={'waren': 5, 'bau': 5},
  jobs=[('Lehrerin', 'stimmung', 0.6, None, 0, 0.1)], folgen=['Die Kinder lernen Lesen, Rechnen und die Namen der Sterne.', 'Wer etwas gelernt hat, arbeitet geschickter.'])
g(id='bibliothek', name='Bibliothek', akk='eine Bibliothek', genus='f', kat='gemeinschaft', rolle='gemeinschaft', size='M', kosten={'holz': 80, 'stein': 90}, arbeit=260, max=4, stim=2, ben=['schreibstube'], bonus={'bau': 5},
  jobs=[('Bibliothekarin', 'stimmung', 0.6, None, 0, 0.1)], folgen=['Chroniken, Baupläne und alte Karten.', 'Baumeister finden hier bessere Lösungen.'])
g(id='spielmannsbuehne', name='Spielmannsbühne', akk='eine Spielmannsbühne', genus='f', kat='gemeinschaft', rolle='gemeinschaft', size='S', kosten={'holz': 45}, arbeit=80, max=4, stim=1, laut=True,
  jobs=[('Spielmann', 'stimmung', 1, None, 0, 0.1)], folgen=['Fiedel, Flöte und Geschichten am Abend.', 'Laut – aber die Leute lieben es.'])
g(id='gerichtslinde', name='Gerichtslinde', akk='eine Gerichtslinde', genus='f', kat='gemeinschaft', rolle='gemeinschaft', size='S', kosten={'holz': 10, 'stein': 30}, arbeit=60, max=3, stim=2, schutz=1,
  folgen=['Unter der alten Linde wird Recht gesprochen.', 'Streit wird geschlichtet, bevor er gefährlich wird.'])
g(id='turnierplatz', name='Turnierplatz', akk='einen Turnierplatz', genus='m', kat='schutz', rolle='gemeinschaft', size='L', kosten={'holz': 120, 'stein': 20}, arbeit=220, max=4, stim=3, schutz=1, zuzug=1, ben=['kaserne'], laut=True,
  folgen=['Zweikämpfe, Bogenschießen und Ringen vor Publikum.', 'Kämpfer aus der Umgebung kommen und manche bleiben.'])

# ── Schutz ──
g(id='torhaus', name='Torhaus', akk='ein Torhaus', genus='n', kat='schutz', rolle='schutz', size='M', kosten={'holz': 80, 'stein': 90}, arbeit=260, max=4, schutz=4, ben=['palisade'],
  jobs=[('Torwächter', 'schutz', 0.5, None, 0, 0.3)], folgen=['Ein Tor mit Fallgitter und Wachstube darüber.', 'Wer hinein will, muss hier vorbei.'])
g(id='steinturm', name='Steinturm', akk='einen Steinturm', genus='m', kat='schutz', rolle='schutz', size='S', kosten={'holz': 30, 'stein': 110}, arbeit=240, max=5, schutz=5, ben=['steinmetz', 'wachturm'], mehrfach=True,
  folgen=['Ein runder Turm aus Bruchstein mit Zinnen.', 'Bogenschützen oben sehen alles kommen.'])
g(id='schiessplatz', name='Schießplatz', akk='einen Schießplatz', genus='m', kat='schutz', rolle='schutz', size='M', kosten={'holz': 60}, arbeit=110, max=4, schutz=2, ben=['jagdhuette'],
  jobs=[('Schützin', 'schutz', 0.6, None, 0, 0.3)], folgen=['Strohscheiben in langen Reihen.', 'Hier üben die Leute für den Ernstfall.'])
g(id='wassergraben', name='Wassergraben', akk='einen Wassergraben', genus='m', kat='schutz', rolle='schutz', size='L', kosten={'holz': 40, 'stein': 60}, arbeit=220, max=3, schutz=5, ben=['palisade'],
  folgen=['Ein Graben voll Wasser vor der Palisade.', 'Angreifer kommen nur schwer an die Mauern.'])
g(id='pferdestall', name='Pferdestall', akk='einen Pferdestall', genus='m', kat='schutz', rolle='schutz', size='L', kosten={'holz': 140, 'stein': 20}, arbeit=220, max=4, ben=['stall'], laut=True, bonus={'bau': 5},
  jobs=[('Pferdeknecht', 'schutz', 0.4, None, 0, 0.4)], folgen=['Pferde ziehen Wagen mit Baumaterial und tragen Reiter.', 'Schneller unterwegs, schneller gebaut.'])

# ── Handel ──
g(id='kontor', name='Handelskontor', akk='ein Handelskontor', genus='n', kat='lager', rolle='waren', size='M', kosten={'holz': 90, 'stein': 60, 'waren': 10}, arbeit=230, max=4, zuzug=0.5, ben=['markt'],
  jobs=[('Kaufmann', 'waren', 0.35, None, 0, 0.1)], folgen=['Hier werden Verträge geschlossen und Waren verbucht.', 'Bringt regelmäßig Waren ins Dorf.'])
g(id='gildenhaus', name='Gildenhaus', akk='ein Gildenhaus', genus='n', kat='gemeinschaft', rolle='gemeinschaft', size='L', kosten={'holz': 160, 'stein': 100, 'waren': 15}, arbeit=380, max=4, stim=2, zuzug=1, ben=['markt', 'schreibstube'], bonus={'waren': 10},
  folgen=['Die Handwerker des Dorfs haben ein eigenes Haus.', 'Alle Waren im Dorf entstehen etwas schneller.'])

assert len(G) == 50, len(G)
assert len({x['id'] for x in G}) == 50
