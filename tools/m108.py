# Erzeugt migrations/108_kapitel5.sql
# 1) Hauptquest Kapitel 5 „Der Sprung im Ring“ (Dorfmeister-Chronik, persönlich): Die Schreiberin Irmentrud bittet den
#    Dorfmeister heimlich um einen Rabenbrief. Er beweist, dass der Burgvogt Ragnolf siegelt, nicht Graf Wulfhard.
#    Passt zur Hauptstory „Die Krone des Mooslands“; einige Antworten hängen vom aktuellen Kapitel dort ab.
# 2) q_cond kennt story_min / story_max (Kapitel der Hauptstory).
# 3) Das Weltereignis „Die Nacht der Raben“ ist durch die Hauptstory überholt (niemand hatte es gespielt).
import json, pathlib, sys
here = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(here)); sys.path.insert(0, str(here.parent / 'quests'))
from m036 import patch, parts as _p
from qlib import O, B, P, S, R, MG, K, E, pruefe
OUT = here.parent / 'migrations' / '108_kapitel5.sql'
_p.clear()
A = _p.append

Z = {}
Z['bote'] = S('dorf', 'Kein Reiter in Grün und Gold diesmal. Am Brunnen steht ein magerer Junge mit Tinte an den Fingern und einem Brief ohne Siegel. „Von Irmentrud“, flüstert er. „Aus der Kanzlei. Sie sagt, Ihr wüsstet, was die Raben schreiben.“\n\nIm Brief steht in enger, sauberer Schrift: „Ich brauche einen Rabenbrief, der nie durch die Kanzlei gegangen ist. Bringt ihn mir selbst, bei Nacht, an die Pforte hinter dem Dom. Sagt niemandem davon – auch nicht dem Herzog.“',
  O('Im Dorf herumhören, wer so einen Brief bekommen hat', 'umfragen'),
  O('Den Jungen fragen, wer diese Irmentrud ist', 'junge'))
Z['junge'] = S('dorf', 'Der Junge sieht sich um, bevor er antwortet. „Sie schreibt die Briefe des Königs ab. Alle. Sie sieht mehr als die Kanzlerin.“ Er senkt die Stimme. „Sie sagt, die Raben schreiben mit einer Hand, die nicht dem Grafen gehört.“',
  O('„Sag ihr, ich komme.“', 'umfragen', ergebnis='Der Junge nickt und ist verschwunden, bevor {A} ihm ein Brot anbieten kann.'))
Z['umfragen'] = S('dorf', '{V} überlegt nicht lange. „Die Meisterin von Goldacker hat so einen Brief bekommen, erzählt man. Mit Silber dabei.“ Und {A} weiß noch etwas: „In der Köhlerhütte am Waldrand übernachtet manchmal ein Bote. Einer, der nie sagt, woher er kommt.“',
  O('Nach Goldacker reiten und mit der Meisterin reden', 'nach_goldacker'),
  O('Dem Boten an der Köhlerhütte auflauern', 'lauer'))

# Weg A: Goldacker
Z['nach_goldacker'] = R('wald', 'Ihr nehmt den Karrenweg über die Hügel. Goldacker liegt breit zwischen Feldern, größer und reicher als dein Dorf.', 60, 'goldacker',
  unterwegs='{A} zählt laut die Kornspeicher, an denen ihr vorbeikommt, und wird immer stiller.')
Z['goldacker'] = S('dorf', 'Meisterin Brunhild empfängt euch in ihrer Stube – dieselbe strenge Frau, die im Vorzimmer des Königs neben dir gewartet hat. Auf dem Tisch liegt ein Beutel, der verdächtig nach Münzen klingt. „Ein Brief?“, sagt sie. „Und wenn? Silber stinkt nicht.“',
  P('„Wenn das herauskommt, verliert Ihr mehr als Euer Amt.“', 'ueberreden', 13,
    B('Brunhild sieht lange auf den Beutel. Dann zieht sie einen Brief aus der Truhe und schiebt ihn dir hin. „Ich habe ihn nie gesehen.“', 'brief_da', {'flag': 'brunhild_hilft'}),
    B('„Droht mir nicht in meinem eigenen Haus.“ Sie steht auf. Das Gespräch ist vorbei.', 'abweg')),
  P('Ihr den Brief abkaufen', 'feilschen', 12,
    B('Ihr werdet euch einig: ein paar Ballen Tuch aus deinem Dorf gegen ein Stück Papier, das sie ohnehin loswerden wollte.', 'brief_da', {'dorf': {'waren': -4}}),
    B('Sie verlangt so viel, dass {A} laut lacht. Brunhild findet das nicht komisch.', 'abweg')),
  P('Sie einschüchtern', 'einschuechtern', 14,
    B('Brunhild wird blass und gibt dir den Brief. Sie wird dir das nie vergessen.', 'brief_da', {'flag': 'brunhild_feind'}),
    B('Sie lässt ihre Knechte rufen. Ihr geht, bevor es hässlich wird.', 'abweg')))
Z['abweg'] = S('dorf', 'Die Tür fällt hinter euch zu. Es dämmert. In Brunhilds Stube brennt noch Licht, die Truhe steht unter dem Fenster.',
  O('Nachts in die Stube schleichen', 'stube'),
  O('Es lassen und zur Köhlerhütte reiten', 'lauer'))
Z['stube'] = MG('dorf', 'Der Hof ist dunkel. Ein Knecht dreht mit der Laterne seine Runden, der Hund schläft – hoffentlich.', 'schleichen', 2, 'An die Truhe',
  B('Du findest den Brief zwischen Pachtrollen und bist draußen, bevor der Knecht um die Ecke biegt.', 'brief_da', {'flag': 'gestohlen'}),
  B('Der Hund wacht auf. Ihr rennt, Steine fliegen euch nach. Ohne Brief.', 'lauer', {'sym': {'A': -2}}),
  spieltext='Halte „Schleichen“ gedrückt, solange der Knecht wegsieht.')

# Weg B: Köhlerhütte
Z['lauer'] = R('wald', 'Ihr legt euch in die Farne gegenüber der Köhlerhütte. Rauch hängt zwischen den Stämmen.', 30, 'huette',
  unterwegs='Die Nacht wird kalt. {A} flucht leise über die Ameisen.')
Z['huette'] = S('wald', 'Kurz nach Mitternacht kommt ein Reiter, hinter ihm zwei Männer in grauen Mänteln. Der Reiter trägt eine Ledertasche, die er nicht aus der Hand gibt.',
  O('Angreifen', 'kampf'),
  P('Ihnen ungesehen folgen', 'spuren', 12,
    B('Am Morgen reitet der Bote weiter – aber erst schiebt er etwas in eine hohle Eiche am Bach.', 'versteck'),
    B('Im Nebel verlierst du ihre Spur. Bleibt nur Goldacker.', 'nach_goldacker')), gefahr=True)
Z['kampf'] = K('wald', 'Die Graumäntel ziehen ihre Klingen.', 'Überfall an der Köhlerhütte', 'banditen', 360,
  B('Die Graumäntel fliehen in den Wald. Der Bote bleibt zitternd zurück, die Tasche an die Brust gedrückt.', 'bote_gefasst'),
  B('Ihr müsst weichen. Bote und Graumäntel verschwinden im Dunkeln. Bleibt nur Goldacker.', 'nach_goldacker', {'sym': {'A': -1}}),
  schwer=2, kampfort='wald')
Z['versteck'] = S('wald', 'In der hohlen Eiche liegt ein Bündel Briefe, alle mit schwarzem Wachs und einem Raben. Du nimmst einen und legst die anderen zurück – sollen sie ruhig weiter denken, niemand wisse davon.',
  O('Mit dem Brief nach Moosherz', 'brief_da', folgen={'flag': 'versteck'}))
Z['bote_gefasst'] = S('wald', 'Der Bote ist kaum älter als der Junge aus der Kanzlei. „Ich bring sie nur hin“, stammelt er. „Aus Wolfsheim. Der Vogt siegelt sie selbst, das weiß jeder in der Burg – nur der Graf nicht.“',
  O('Ihn laufen lassen – er ist nur ein Junge', 'brief_da', ergebnis='Er rennt, als wäre der Teufel hinter ihm her. Den Brief lässt er da.', folgen={'ansehen': 2}),
  O('Ihn {V} übergeben, damit das Dorf über ihn richtet', 'brief_da', ergebnis='{V} sperrt ihn in den Vorratskeller. „Wir reden später.“', folgen={'sym': {'V': 2}}))

# Moosherz
Z['brief_da'] = S('wald', 'Du hältst den Brief ins Licht: schwarzes Wachs, ein Rabe, darunter nur ein „W.“. Er riecht nach Rauch und nach Silber.',
  O('Nach Moosherz – zur Pforte hinter dem Dom', 'nach_moosherz'))
Z['nach_moosherz'] = R('wald', 'Ihr meidet die Königsstraße und nehmt die Pfade am Fluss. Niemand soll sagen können, der Meister aus dem Hügelland sei schon wieder in der Stadt.', 150, 'pforte',
  unterwegs='Ihr reitet bei Nacht. {A} sieht sich öfter um, als es nötig wäre.')
Z['pforte'] = S('stadt', 'Die Pforte hinter dem Dom ist kaum mehr als eine Tür in der Mauer. Sie öffnet sich, bevor du klopfst. Irmentrud ist schmal, grau gekleidet, mit Tinte an den Fingern und Augen, die alles zweimal lesen. „Kommt. Schnell.“',
  O('Ihr in die Kanzlei folgen', 'kanzlei'))
Z['kanzlei'] = MG('burg', 'In der leeren Kanzlei brennt eine einzige Kerze. Irmentrud legt deinen Brief neben eine alte Urkunde aus Rabenfels, gesiegelt mit dem Ring des Grafen. „Seht genau hin. Irgendwo ist ein Unterschied.“', 'finden', 2, 'Der Unterschied im Wachs',
  B('Da: ein Sprung im Ring, fein wie ein Haar – in deinem Brief, nicht in der Urkunde.', 'kerbe', {'flag': 'selbst_gefunden'}),
  B('Du siehst nur zwei Raben. Irmentrud tippt mit dem Fingernagel auf eine Stelle: ein Sprung im Ring, fein wie ein Haar.', 'kerbe'),
  spieltext='Tippe nur an, was genau zum Siegel des Grafen passt.')
Z['kerbe'] = S('burg', '„Diesen Sprung hat nur ein Ring in ganz Rabenfels“, sagt Irmentrud leise. „Der des Burgvogts Ragnolf. Das W. ist gefälscht. Jemand schreibt im Namen eines alten Mannes.“',
  O('„Weiß der König davon?“', 'koenig_nicht', wenn={'story_max': 3}),
  O('„Wulfhard ist tot – und Ragnolf sitzt auf seinem Stuhl.“', 'ragnolf_herr', wenn={'story_min': 4}),
  O('„Dann hat Ragnolf die Raben geschickt, nicht der Graf.“', 'schritte'))
Z['koenig_nicht'] = S('burg', 'Sie schüttelt den Kopf. „Der König ist krank, und um ihn stehen zu viele, die auf seinen Tod warten. Ein Beweis, der in die falsche Hand gerät, ist schlimmer als keiner.“',
  O('Nicken', 'schritte'))
Z['ragnolf_herr'] = S('burg', 'Irmentrud lacht freudlos. „Dann hat er nicht gewartet, bis der Graf von selbst stirbt. Und die Briefe gingen weiter, als wäre nichts gewesen.“ Sie streicht über den Sprung im Wachs. „Das ist der erste Beweis, den niemand wegreden kann.“',
  O('Nicken', 'schritte'))
Z['schritte'] = S('burg', 'Draußen auf dem Gang Schritte. Die Tür geht auf: Meister Odo, der Sekretär des Herzogs Ansgar, mit zwei Wachen. Er lächelt, als hätte er euch erwartet. „Die Kanzlei ist nachts geschlossen. Was habt Ihr da, Meister? Der Herzog nimmt sich solcher Dinge gern selbst an.“',
  O('Odo den Brief geben – der Herzog ist der Vetter des Königs', 'odo_brief', folgen={'flag': 'brief_an_ansgar'}),
  P('„Nur eine Bestellung von Siegelwachs fürs Hügelland.“', 'ueberreden', 14,
    B('Odo mustert dich, dann Irmentrud, dann die Kerze. „Wie fleißig.“ Er geht. Seine Wachen bleiben noch einen Herzschlag zu lang stehen.', 'gasse'),
    B('„Wachs?“ Odo streckt die Hand aus. „Dann zeigt es mir.“', 'flucht')),
  O('Den Ring des Königs zeigen: „Ich bin im Auftrag des Königs hier.“', 'ring', wenn={'item': 'ring_des_koenigs'}),
  O('Die Kerze ausblasen und durch die Küche fliehen', 'flucht'))
Z['ring'] = S('burg', 'Odo sieht den Hirsch am Ring und verbeugt sich steif. „Natürlich. Verzeiht.“ Er geht. Irmentrud atmet aus. „Jetzt kennt der Herzog Euren Namen“, sagt sie. „Ob das gut ist, weiß ich noch nicht.“',
  O('Hinaus, solange es ruhig ist', 'gasse', folgen={'flag': 'ansgar_kennt_dich', 'gunst': 3}))
Z['flucht'] = MG('burg', 'Dunkelheit, Töpfe, ein Bratspieß. Irgendwo hinter euch ruft Odo nach den Wachen.', 'schleichen', 2, 'Durch die Küche',
  B('Ihr schlüpft durch die Hintertür in die Gasse. Den Brief hältst du noch fest in der Hand.', 'gasse'),
  B('Eine Wache bekommt deinen Ärmel zu fassen. Der Brief reißt – die Hälfte mit dem Siegel bleibt in deiner Hand.', 'gasse', {'sym': {'A': -1}, 'flag': 'halber_brief'}),
  spieltext='Halte „Schleichen“ gedrückt, solange niemand herübersieht.')
Z['odo_brief'] = S('burg', 'Odo nimmt den Brief und steckt ihn ein, ohne einen Blick darauf. „Der Herzog wird sich erkenntlich zeigen.“ Irmentrud ist weiß wie Kreide. Als er fort ist, sagt sie nur: „Geht. Bitte.“',
  O('Gehen', 'morgen'))
Z['morgen'] = S('stadt', 'Am Morgen steckt unter der Tür deiner Herberge ein Zettel in enger, sauberer Schrift: „Der Brief ist verbrannt. Odo dient nicht dem König. Ich fange von vorn an.“',
  O('Den Zettel verbrennen und heimreiten', 'heimweg', folgen={'gunst': -3}))
Z['gasse'] = S('stadt', 'In einer Gasse hinter dem Dom bleibt Irmentrud stehen. „Sagt niemandem etwas. Ich sammle. Wenn ich genug habe, lege ich alles der Kanzlerin vor – nicht vorher.“',
  O('„Ich bleibe deine Augen im Hügelland.“', 'heimweg', ergebnis='Zum ersten Mal lächelt sie. „Dann schreibt mir. Über den Jungen.“', folgen={'flag': 'verbuendet', 'gunst': 4, 'ansehen': 3}),
  O('„Bring es sofort zur Kanzlerin!“', 'heimweg', ergebnis='„Noch nicht“, sagt sie. „Ein Beweis ist kein Urteil.“', folgen={'flag': 'ungeduld'}),
  O('„Du hast längst mehr gefunden. Den Brief des Herzogs.“', 'heimweg', ergebnis='Sie sieht dich lange an. Dann nickt sie, kaum sichtbar. „Darum dürft Ihr mit niemandem reden.“', folgen={'flag': 'weiss_von_ansgar', 'ansehen': 2}, wenn={'story_min': 7}))
Z['heimweg'] = R('wald', 'Im ersten Licht verlasst ihr Moosherz. Hinter euch läuten die Glocken des Doms.', 150, 'heimkehr',
  unterwegs='{A} fragt dreimal, was in dem Brief stand. Du antwortest dreimal nicht.')
Z['heimkehr'] = S('dorf', '{V} wartet am Tor. „Wieder beim König?“ Dann ein Blick in dein Gesicht – und das Grinsen verschwindet.',
  O('Alles erzählen – {V} muss wissen, woher die Raben kommen', 'ende', ergebnis='{V} hört schweigend zu. „Ragnolf“, kommt es schließlich. „Dann wird es Krieg geben, früher oder später.“', folgen={'sym': {'V': 3}}),
  O('„Geschäfte des Königs.“ Mehr nicht', 'ende', ergebnis='{V} nickt langsam und fragt nicht weiter. Vergessen wird {V} es trotzdem nicht.'))
Z['ende'] = E('dorf', 'In der Nacht träumst du von schwarzem Wachs und einem Sprung im Ring, fein wie ein Haar. Irgendwo in Moosherz sitzt eine Frau bei einer einzigen Kerze und sammelt. Was als Nächstes kommt, wird die Chronik erzählen.',
  {'ansehen': 12, 'kapitel': 6, 'journal': ['chronik_5', 'Der Sprung im Ring', 'Die Rabenbriefe tragen das Siegel des Burgvogts Ragnolf, nicht das des Grafen. Die Schreiberin Irmentrud sammelt heimlich Beweise, denn am Hof von Moosherz hören zu viele mit – auch der Sekretär des Herzogs Ansgar.']})

pruefe('chronik_5', 'bote', Z)
KAP5 = dict(id='chronik_5', titel='Der Sprung im Ring', kurz='Eine Schreiberin aus der Kanzlei bittet heimlich um einen Rabenbrief. Wer ihn bringt, erfährt, wessen Hand die Raben wirklich schreibt.',
  kapitel=5, rollen={'V': 'Vorsteher', 'A': 'Wer dich begleitet'},
  **{'def': {'start': 'bote', 'szenen': Z, 'reise': True, 'ziel': 'moosherz', 'heim': ['bote', 'junge', 'umfragen', 'heimkehr', 'ende']}})
J = lambda x: json.dumps(x, ensure_ascii=False, separators=(',', ':'))

patch('q_cond(quest_runs,jsonb)', [
  ("  if w ? 'flag' and not (p_run.flags ? (w->>'flag')) then return false; end if;",
   "  if w ? 'flag' and not (p_run.flags ? (w->>'flag')) then return false; end if;\n"
   "  if w ? 'story_min' and coalesce((select kapitel from story_stand where id = 1), 0) < (w->>'story_min')::int then return false; end if;\n"
   "  if w ? 'story_max' and coalesce((select kapitel from story_stand where id = 1), 0) > (w->>'story_max')::int then return false; end if;"),
])
A(f"""insert into public.quest_templates (id, titel, beschreibung, kurz, art, schwierigkeit, rollen, def)
select e->>'id', e->>'titel', e->>'kurz', e->>'kurz', 'chronik', (e->>'kapitel')::int, e->'rollen', e->'def' from jsonb_array_elements($q${J([KAP5])}$q$::jsonb) e
on conflict (id) do update set titel = excluded.titel, beschreibung = excluded.beschreibung, kurz = excluded.kurz, art = excluded.art, schwierigkeit = excluded.schwierigkeit, rollen = excluded.rollen, def = excluded.def;""")
# Das Weltereignis „Die Nacht der Raben“ ist durch die Hauptstory überholt
A("""insert into welt_zustand (key, titel, wert, seit, player_id, tat_id)
select 'rabenfels_nacht', 'Was in Rabenfels geschieht, erzählt die Chronik „Die Krone des Mooslands“', '{"ueberholt": "hauptstory"}'::jsonb, now(), null, null
where not exists (select 1 from welt_zustand where key = 'rabenfels_nacht');""")
OUT.write_text('-- 108: Kapitel 5 „Der Sprung im Ring“ (erzeugt von tools/m108.py)\n' + '\n'.join(_p))
print('Kapitel 5:', len(Z), 'Szenen', file=sys.stderr)
