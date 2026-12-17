# Ersatz-Vorlagen für die wöchentliche Echo-Quest (wenn die KI ausfällt). Rollen kommen aus dem Logbuch:
# A = erinnerte Figur, B = jemand aus dem Dorf, O = Ort (Name), H = eigenes Dorf (Name), T/TA = Tier mit Artikel (1./4. Fall).
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from qlib import pruefe

def P(text, probe, dc, ok, nok, wenn=None):
    tag = '[' + {'flink': 'Flink', 'anpacken': 'Anpacken', 'spuren': 'Spuren lesen', 'heilkunde': 'Heilkunde', 'ueberreden': 'Überreden', 'einschuechtern': 'Einschüchtern',
                 'beruhigen': 'Beruhigen', 'feilschen': 'Feilschen', 'menschenkenntnis': 'Menschenkenntnis', 'altes_wissen': 'Altes Wissen'}[probe] + ']'
    o = dict(text=text, tag=tag, probe=dict(id=probe, dc=dc), erfolg=ok, misserfolg=nok)
    if wenn: o['wenn'] = wenn
    return o

E = []

E.append(dict(id='e_menschen_gut', bereich='menschen_gut', titel='Eine Bitte unter vier Augen',
  kurz='Ein Fuhrmann richtet dir aus, dass {A} aus {O} dich sprechen will. Es eile, und es gehe um etwas, das man nicht jedem erzählt.',
  rollen={'A': 'Bittet um Hilfe'}, start='auftrag', szenen={
  'auftrag': dict(ort='dorf', text='Der Fuhrmann kaut auf einem Halm. „{A} schickt mich. Sagte, du würdest kommen – nach allem, was war.“ Mehr weiß er nicht. Oder er sagt es nicht.', optionen=[
    dict(text='Gleich aufbrechen', weiter='weg'),
    P('„Was genau hat {A} gesagt?“', 'menschenkenntnis', 11,
      dict(text='Er zögert, dann senkt er die Stimme: „Hatte Angst. Einer will Geld, das nicht geschuldet ist.“', weiter='weg', folgen=dict(flag=['gewarnt'])),
      dict(text='Er zuckt die Schultern und treibt seine Ochsen an.', weiter='weg'))]),
  'weg': dict(ort='wald', text='Du gehst los. Der Weg ist matschig, die Hecken tropfen.', reise=dict(minuten=1, weiter='treffen')),
  'treffen': dict(ort='dorf', text='{A} wartet hinter der Scheune, nicht in der Stube. „Du hast mir einmal geholfen, ohne zu fragen, was es dir bringt. Darum frage ich dich und nicht den Rat.“ Ein Händler hat {A} Saatgut auf Pump gegeben, zu einem Zins, der jede Woche wächst. Morgen kommt er mit zwei Knechten.', optionen=[
    P('Den Schuldschein genau lesen', 'altes_wissen', 12,
      dict(text='Das Siegel ist echt, die Zahl nicht: Jemand hat aus einer Drei eine Acht gemacht. Die Tinte ist frischer.', weiter='haendler', folgen=dict(flag=['betrug'])),
      dict(text='Für dich sieht alles ordentlich aus. Das macht es nicht besser.', weiter='haendler')),
    dict(text='„Wir reden mit ihm, wenn er kommt.“', weiter='haendler')]),
  'haendler': dict(ort='dorf', gefahr=True, text='Der Händler kommt pünktlich, freundlich wie ein Messer. Seine Knechte bleiben am Tor stehen und schauen sich die Ställe an.', optionen=[
    dict(text='Ihm die geänderte Zahl zeigen', wenn=dict(flag='betrug'), weiter='ende_gut', ergebnis='Er sieht lange auf den Schein. Dann reißt er ihn in zwei Teile. „Ein Schreiberfehler. Die Drei gilt.“'),
    P('„Du nimmst, was geschuldet ist. Keinen Pfennig mehr.“', 'einschuechtern', 12,
      dict(text='Du stellst dich zwischen ihn und die Scheune. Er rechnet nach, laut und schnell, und kommt plötzlich auf eine viel kleinere Zahl.', weiter='ende_gut'),
      dict(text='Er lacht. Am Ende zahlt {A} – und du legst etwas dazu, damit er geht.', weiter='ende_teuer')),
    dict(text='Einen Teil aus deinem Dorf beisteuern', weiter='ende_teuer')]),
  'ende_gut': dict(ort='dorf', ende=True, text='{A} lehnt lange am Zaun, als der Händler fort ist. „Zweimal jetzt“, sagt {A} nur. Das reicht.',
    folgen=dict(sym={'A': 6}, merkt={'A': '{held} ist wieder für mich eingestanden, als der Händler mich ausnehmen wollte.'}, chronik=['echo_handel', 'Ich habe {A} vor einem betrügerischen Händler bewahrt.'],
                beute=dict(stufe=1, chance=0.6, text='{A} drückt dir etwas in die Hand, das lange in einer Truhe lag.'))),
  'ende_teuer': dict(ort='dorf', ende=True, text='Der Händler zieht ab, zufrieden. {A} schämt sich und dankt dir trotzdem. Dein Dorf merkt es an den Vorräten.',
    folgen=dict(sym={'A': 4}, merkt={'A': '{held} hat mir mit eigenem Gut aus der Klemme geholfen.'}, dorf={'waren': -2})),
}))

E.append(dict(id='e_menschen_schlecht', bereich='menschen_schlecht', titel='Ein Stein vor der Tür',
  kurz='Heute Morgen lag ein Stein mit einem Zettel vor deiner Tür. Im Dorf heißt es, {A} rede seit einer Weile schlecht über dich.',
  rollen={'A': 'Trägt dir etwas nach', 'B': 'Hat es gehört'}, start='auftrag', szenen={
  'auftrag': dict(ort='dorf', text='Auf dem Zettel steht nur: „Manche vergessen nicht.“ {B} tritt verlegen von einem Fuß auf den anderen. „{A} erzählt überall, du hättest damals nur an dich gedacht. Die Leute hören zu.“', optionen=[
    dict(text='Gleich zu {A} gehen', weiter='gegenueber'),
    P('Erst herumhören, was dahintersteckt', 'menschenkenntnis', 11,
      dict(text='Nach und nach kommt es heraus: Seit damals ist bei {A} einiges schiefgegangen. Nicht alles davon war deine Schuld, aber manches.', weiter='gegenueber', folgen=dict(flag=['grund'])),
      dict(text='Du hörst nur Gerede, jedes anders.', weiter='gegenueber'))]),
  'gegenueber': dict(ort='dorf', text='{A} sieht dich kommen und bleibt sitzen. „Du schon wieder.“', optionen=[
    dict(text='Ansprechen, was seitdem bei {A} schiefging', wenn=dict(flag='grund'), weiter='versoehnung', ergebnis='{A} schweigt lange. „Du weißt es also.“ Die Schultern sinken ein Stück.'),
    P('„Ich habe damals Fehler gemacht. Was kann ich tun?“', 'beruhigen', 11,
      dict(text='{A} mustert dich, als suche er die Lüge in deinem Gesicht. Er findet keine.', weiter='versoehnung'),
      dict(text='„Jetzt? Jetzt kommst du?“ {A} steht auf und geht ins Haus.', weiter='ende_kalt')),
    P('„Wenn du ein Problem mit mir hast, sag es mir ins Gesicht.“', 'einschuechtern', 12,
      dict(text='{A} wird blass und nickt knapp. Das Gerede wird aufhören. Freunde werdet ihr keine.', weiter='ende_ruhe'),
      dict(text='{A} lacht dir ins Gesicht. Ein paar Leute haben zugesehen.', weiter='ende_kalt'))]),
  'versoehnung': dict(ort='dorf', text='„Das Dach über dem Stall ist eingebrochen. Allein schaffe ich das nicht vor dem nächsten Regen.“', optionen=[
    P('Mit anpacken', 'anpacken', 10,
      dict(text='Bis zum Abend liegen neue Schindeln. Ihr redet kaum, aber es ist ein gutes Schweigen.', weiter='ende_gut'),
      dict(text='Du rutschst ab und schürfst dir den Arm auf. Ihr macht trotzdem weiter, bis es dunkel wird.', weiter='ende_gut'))]),
  'ende_gut': dict(ort='dorf', ende=True, text='Am nächsten Tag liegt kein Stein vor deiner Tür, sondern ein Laib Brot. Ohne Zettel.',
    folgen=dict(sym={'A': 6, 'B': 1}, merkt={'A': '{held} ist zu mir gekommen und hat mit angepackt, statt sich zu rechtfertigen.'}, chronik=['echo_versoehnt', 'Ich habe mich mit {A} ausgesprochen.'], dorf={'stimmung': 1})),
  'ende_ruhe': dict(ort='dorf', ende=True, text='Das Gerede verstummt. Wenn {A} dir begegnet, schaut {A} weg.',
    folgen=dict(sym={'A': -3}, merkt={'A': '{held} hat mir gedroht.'})),
  'ende_kalt': dict(ort='dorf', ende=True, text='Es bleibt, wie es war. Manche im Dorf grüßen dich eine Spur kühler.',
    folgen=dict(sym={'A': -2}, merkt={'A': '{held} kam, aber mit leeren Worten.'})),
}))

E.append(dict(id='e_tier', bereich='tiere', titel='Am Waldrand',
  kurz='Seit Tagen zeigt sich {T} am Waldrand, jeden Abend ein Stück näher an den Ställen. {B} will dem mit dem Speer ein Ende machen.',
  rollen={'B': 'Will den Speer nehmen'}, start='auftrag', szenen={
  'auftrag': dict(ort='dorf', text='{B} hält den Speer schon in der Hand. „Jeden Abend kommt {T} näher an die Ställe. Ich warte nicht, bis etwas passiert.“', optionen=[
    dict(text='„Lass mich erst nachsehen.“', weiter='rand'),
    dict(text='„Mach, was du für richtig hältst.“', weiter='ende_speer')]),
  'rand': dict(ort='wald', text='Am Waldrand findest du Spuren und schließlich {TA} selbst: mager, vorsichtig, ein Lauf zieht nach. Das ist kein Tier, das jagt. Es hat Hunger.', optionen=[
    P('Den Spuren zurück in den Wald folgen', 'spuren', 11,
      dict(text='Die Spur endet an einer Drahtschlinge voller Haare und Blut. Jemand aus dem Dorf hat sie gelegt und vergessen.', weiter='entscheidung', folgen=dict(flag=['schlinge'])),
      dict(text='Im Laub verlierst du die Spur.', weiter='entscheidung')),
    P('Langsam näher gehen', 'beruhigen', 12,
      dict(text='Du bleibst stehen, gehst in die Hocke, wartest. Das Tier flieht nicht. Für einen Atemzug seht ihr euch an.', weiter='entscheidung', folgen=dict(flag=['ruhig'])),
      dict(text='Ein Ast knackt, und das Tier ist im Unterholz verschwunden.', weiter='entscheidung'))]),
  'entscheidung': dict(ort='wald', text='Die Sonne steht schon tief. Im Dorf wartet {B} mit dem Speer.', optionen=[
    dict(text='{B} die Schlinge zeigen', wenn=dict(flag='schlinge'), weiter='ende_gut', ergebnis='{B} dreht den Draht in den Händen. „Die ist von uns. Ich hole die anderen auch raus.“'),
    dict(text='Abfälle weit weg vom Dorf auslegen, damit das Tier dort frisst', weiter='ende_gut', ergebnis='Du schleppst Knochen und Schalen bis zur alten Lichtung. Am Morgen sind sie fort, die Ställe unberührt.'),
    dict(text='{B} gewähren lassen', weiter='ende_speer')]),
  'ende_gut': dict(ort='dorf', ende=True, text='{T} kommt nicht mehr an die Ställe. Manchmal, in der Dämmerung, bewegt sich etwas am Saum und verschwindet wieder.',
    folgen=dict(sym={'B': 2}, merkt={'B': '{held} hat mich vom Speer abgehalten. Vielleicht war das gut so.'}, chronik=['echo_tier_waldrand', 'Ich habe {TA} am Waldrand vor dem Speer bewahrt.'], dorf={'stimmung': 1})),
  'ende_speer': dict(ort='dorf', ende=True, text='Am nächsten Morgen ist Ruhe am Waldrand. {B} spricht nicht darüber, und du fragst nicht.',
    folgen=dict(sym={'B': 1})),
}))

E.append(dict(id='e_ort', bereich='orte', titel='Ein Bote mit Nachricht',
  kurz='Ein Bote aus {O} fragt in {H} nach dir. In {O} gibt es Streit, und dein Name ist dabei gefallen.',
  rollen={}, start='auftrag', szenen={
  'auftrag': dict(ort='dorf', text='Der Bote ist jung und außer Atem. „In {O} streiten sie, wer das Holz aus dem Gemeindewald bekommt. Einer hat gesagt: Holt den aus {H}, der kennt uns schon.“', optionen=[
    dict(text='Nach {O} gehen', weiter='weg'),
    dict(text='„Und was habe ich davon?“', weiter='weg', ergebnis='Der Bote grinst schief. „Ein warmes Essen. Und dass man in {O} deinen Namen gut ausspricht.“')]),
  'weg': dict(ort='wald', text='Der Weg nach {O} führt durch kahlen Wald. Der Bote redet die ganze Zeit.', reise=dict(minuten=1, weiter='platz')),
  'platz': dict(ort='dorf', text='Auf dem Platz von {O} stehen sich zwei Familien gegenüber. Die einen haben viele Herde und wenig Land, die anderen das Land und das Recht auf ihrer Seite. Alle schauen auf dich.', optionen=[
    P('Eine Teilung nach Herdstellen vorschlagen', 'feilschen', 11,
      dict(text='Du rechnest es vor, Herd für Herd. Am Ende murren beide – und schlagen ein.', weiter='ende_gut'),
      dict(text='Die Zahlen verwirren mehr, als sie helfen. Man geht ohne Einigung auseinander.', weiter='ende_streit')),
    P('An das erinnern, was beide verbindet', 'ueberreden', 12,
      dict(text='Du sprichst vom letzten Winter und von den Kindern beider Familien. Es wird still auf dem Platz. Dann reicht einer die Hand.', weiter='ende_gut'),
      dict(text='Ein Zwischenruf, Gelächter, und der Moment ist vorbei.', weiter='ende_streit')),
    dict(text='Für die Ärmeren Partei ergreifen', weiter='ende_partei')]),
  'ende_gut': dict(ort='dorf', ende=True, text='Abends sitzt du mit beiden Familien am selben Tisch. Man spricht in {O} noch lange davon.',
    folgen=dict(ansehen=2, chronik=['echo_ort_einigung', 'Ich habe in {O} den Streit um den Gemeindewald geschlichtet.'], beute=dict(stufe=1, chance=0.5, text='Zum Abschied gibt man dir etwas aus der Gemeindetruhe.'))),
  'ende_streit': dict(ort='dorf', ende=True, text='Du gehst ohne Einigung. Der Bote begleitet dich ein Stück und sagt nichts mehr.', folgen=dict()),
  'ende_partei': dict(ort='dorf', ende=True, text='Die eine Hälfte von {O} liebt dich jetzt. Die andere schließt die Fensterläden, wenn du vorbeigehst.',
    folgen=dict(chronik=['echo_ort_partei', 'Ich habe in {O} für die Ärmeren Partei ergriffen.'], dorf={'stimmung': 1})),
}))

for q in E:
    pruefe(q['id'], q['start'], q['szenen'])
