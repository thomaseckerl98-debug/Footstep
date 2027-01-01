# Erzeugt migrations/198_osten.sql: Karte nach Osten erweitert, 34 neue Orte, zwei neue Reiche mit eigener Kampfweise und eigenem Brauch
import pathlib, json
from m036 import A, patch, parts as _p
_p.clear()
R = pathlib.Path(__file__).resolve().parent.parent
D = json.load(open(R / 'tools' / 'orte_osten.json'))
q = lambda s: 'null' if s is None else "'" + str(s).replace("'", "''") + "'"
arr = lambda l: 'array[' + ','.join(q(x) for x in l) + ']::text[]'
A("""insert into public.welt_reiche (id, name, kurz, herrscher, farbe, wappen, herkunft) values
('falbenbund', 'Falbenbund der Weite', 'Falbenbund', 'Hedda Langzügel', '#c9903f', 'Laufendes Pferd auf Sandgelb', 'alt'),
('deichbund', 'Deichbund am Morgensee', 'Deichbund', 'Deichgräfin Imke Bohlen', '#4a6fb0', 'Weißer Kiebitz auf drei Wellen', 'alt')
on conflict (id) do nothing;
insert into public.herrscher_personas (name, ehrgeiz, ehre, gier, vorsicht, misstrauen, wesen) values
('Hedda Langzügel', 0.65, 0.8, 0.3, 0.3, 0.4, 'Laut, großzügig und schnell beleidigt. Sie achtet, wer sie beim Reiten schlägt, und verachtet, wer sich hinter Mauern versteckt.'),
('Deichgräfin Imke Bohlen', 0.35, 0.7, 0.45, 0.85, 0.5, 'Redet wenig und rechnet viel. Wer einmal mit ihr am Deich gestanden hat, den vergisst sie nicht.')
on conflict (name) do nothing;""")
A('insert into public.welt_orte (id, name, art, reich, x, y, stil, spezial, haeuser, mauer, tuerme, einwohner, wohlstand, wesen, landschaft, text, existenz) values\n' + ',\n'.join(
  f"({q(o['id'])}, {q(o['name'])}, {q(o['art'])}, {q(o['reich'])}, {o['x']}, {o['y']}, {q(o['stil'])}, {arr(o['spezial'])}, {o['haeuser']}, {o['mauer']}, {o['tuerme']}, {o['einwohner']}, {o['wohlstand']}, {q(o['wesen'])}, {q(o['landschaft'])}, {q(o['text'])}, {q(o['existenz'])})" for o in D['orte']) + '\non conflict (id) do nothing;')
A("""update public.welt_reiche set sitz = case id when 'falbenbund' then 'falbenstatt' else 'wehrhaven' end where id in ('falbenbund', 'deichbund') and sitz is null;""")
A('insert into public.welt_wege (a, b, typ, herkunft, laenge, umweg, halte) values\n' + ',\n'.join(
  f"({q(w['a'])}, {q(w['b'])}, {q(w['typ'])}, {q('faehre' if w['typ']=='faehre' else 'grund')}, {w['laenge']:.3f}, {('%.3f' % w['umweg']) if w.get('umweg') else 'null'}, {q(json.dumps(w.get('halte') or [])) + '::jsonb' if w['typ']!='kandidat' else 'null'})" for w in D['wege']) + '\non conflict (a, b) do nothing;')
A('insert into public.welt_flusswege (a, b, kab, kba, laenge) values\n' + ',\n'.join(f"({q(w['a'])}, {q(w['b'])}, {w['kab']}, {w['kba']}, {w['laenge']})" for w in D['flusswege']) + '\non conflict (a, b) do nothing;')
A('insert into public.welt_querfeld (a, b, gewaesser) values\n' + ',\n'.join(f"({q(w['a'])}, {q(w['b'])}, {q(w['gewaesser'])})" for w in D['sperren']) + '\non conflict (a, b) do nothing;')
A('insert into public.welt_gegend (art, x, y, schnee, name) select * from (values\n' + ',\n'.join(f"({q(k)}, {x}, {y}, {str(s).lower()}, {q(n)})" for k, l in D['gegend'].items() for x, y, s, n in l) + "\n) v(art, x, y, schnee, name) where not exists (select 1 from public.welt_gegend g where g.x > 3920);")
A("""insert into public.welt_beziehungen (a, b, art, grund) values
('falbenstatt', 'brandenstein', 'rivalitaet', 'Die Ostmark baut eine Burg auf altes Weideland'),
('wehrhaven', 'salzwacht', 'rivalitaet', 'Zwei Häfen, ein Salzpreis'),
('falbenstatt', 'wehrhaven', 'buendnis', 'Heu gegen Räucherfisch, seit drei Generationen'),
('salzwiesen', 'wehrhaven', 'handel', 'Salz'), ('kiebitzkoog', 'wehrhaven', 'handel', 'Butter und Käse'), ('torfhude', 'wehrhaven', 'handel', 'Torf für die Ziegelöfen'),
('reetwarf', 'brandenstein', 'handel', 'Reet für die Dächer'), ('striegelhof', 'falbenstatt', 'handel', 'Junge Pferde'), ('sattelgrund', 'falbenstatt', 'handel', 'Sättel und Zaumzeug'),
('holzwende', 'schleusenau', 'handel', 'Bauholz für die Schleusen'), ('apfelried', 'moosherz', 'handel', 'Most und Dörrobst'), ('haselgrund', 'rabenfels', 'handel', 'Wild und Brennholz'),
('teerhafen', 'salzwacht', 'handel', 'Pech und Bootsarbeit'), ('sandwerder', 'salzwacht', 'handel', 'Räucherfisch'), ('kelterbach', 'brandenstein', 'handel', 'Wein')
on conflict (a, b, art) do nothing;
insert into public.reich_beziehungen (a, b, art, grund) select v.* from (values
('falbenbund', 'ostmark', 'rivalitaet', 'Streit um altes Weideland'), ('deichbund', 'salzbund', 'rivalitaet', 'Zwei Häfen, ein Salzpreis'), ('deichbund', 'falbenbund', 'buendnis', 'Heu gegen Räucherfisch')) v(a, b, art, grund)
where not exists (select 1 from public.reich_beziehungen r where r.a = v.a and r.b = v.b and r.art = v.art);

-- ── Eigenheiten: wie ein Reich kämpft und was ihm heilig ist ──
create table if not exists public.reich_eigenheit (
  reich text primary key references public.welt_reiche(id), taktik text not null, taktik_text text not null, brauch text not null, brauch_text text not null, brauch_at timestamptz);
alter table public.reich_eigenheit enable row level security;
revoke all on public.reich_eigenheit from anon, authenticated;
insert into public.reich_eigenheit (reich, taktik, taktik_text, brauch, brauch_text, brauch_at) values
('falbenbund', 'Scheinflucht', 'Sie reiten davon, locken den Gegner aus der Ordnung und kehren um. Auf offenem Feld sind sie gefährlich (+6), beim Verteidigen fallen sie dem Angreifer in den Rücken (+5). Vor fremden Mauern taugen ihre Pferde wenig (−5). Gegenmittel: Kundschafter oder ein Spion durchschauen die List.',
 'Der Große Ritt', 'Alle zwei Wochen reiten sie um die Wette bis zum Zielstein. Eingeladen ist jeder, auch der Feind. Wer mitreitet, gewinnt Achtung, selbst als Letzter.', now() - interval '13 days'),
('deichbund', 'Die Flutung', 'Werden sie belagert, öffnen sie die Schleusen und setzen die Wiesen unter Wasser (+8). Im Winter müssen sie erst das Eis aufhacken (+3). Fern vom Deich kämpfen sie ungern (−3). Gegenmittel: Ein Spion, der die Schleuse blockiert, halbiert die Flut.',
 'Deichpflicht', 'Wer am Deich mitschaufelt, gehört dazu. Alle zwei Wochen geht der Ruf auch an fremde Dörfer, und Helfer vergisst man hier nie.', now() - interval '7 days')
on conflict (reich) do nothing;

create or replace function public.sch_eigenheit(p_id bigint) returns jsonb language plpgsql stable security definer set search_path to 'public' as $f$
declare s schlachten; f jsonb := '[]'; x record; gegen boolean; spion boolean; pp int; txt text;
begin
  select * into s from schlachten where id = p_id;
  if s.id is null or s.art = 'zweikampf' then return f; end if;
  for x in select q.seite, q.r from (select 'A' seite, coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) r
                                       union all select 'V', (select reich from welt_orte where id = s.v_ort)) q where q.r in ('falbenbund', 'deichbund') loop
    spion := exists (select 1 from schlacht_aufgaben a where a.schlacht_id = p_id and a.seite <> x.seite and a.aufgabe = 'spion' and a.fertig and a.erfolg);
    gegen := spion or exists (select 1 from schlacht_aufgaben a where a.schlacht_id = p_id and a.seite <> x.seite and a.aufgabe = 'kundschaft' and a.fertig and a.erfolg);
    pp := 0;
    if x.r = 'falbenbund' then
      if s.art = 'belagerung' and x.seite = 'A' then pp := -5; txt := 'Falbenbund: Pferde klettern nicht über Mauern';
      elsif gegen then pp := -1; txt := 'Falbenbund: Scheinflucht durchschaut';
      elsif s.art = 'belagerung' then pp := 5; txt := 'Falbenbund: Reiter im Rücken der Belagerer (Kundschafter helfen dagegen)';
      else pp := 6; txt := 'Falbenbund: Scheinflucht (Kundschafter helfen dagegen)'; end if;
    elsif s.art = 'belagerung' and x.seite = 'V' then
      if jahreszeit() = 'winter' then pp := case when spion then 1 else 3 end; txt := 'Deichbund: Aufgehacktes Eis in den Gräben';
      else pp := case when spion then 4 else 8 end; txt := 'Deichbund: Die Wiesen stehen unter Wasser' || case when spion then ' – aber die Schleuse klemmt' else ' (ein Spion könnte die Schleuse blockieren)' end; end if;
    elsif x.seite = 'A' then pp := -3; txt := 'Deichbund: Fern vom Deich kämpfen sie ungern'; end if;
    if pp <> 0 then f := f || jsonb_build_object('text', txt, 'pp', case when x.seite = 'V' then pp else -pp end); end if;
  end loop;
  return f;
end $f$;
revoke all on function public.sch_eigenheit(bigint) from public, anon, authenticated;

-- ── Bräuche: eine Einladung je Reich alle 14 Tage, nur an Dörfer mit Spielern, die da sind; Schweigen kostet nichts ──
create or replace function public.brauch_tick() returns integer language plpgsql security definer set search_path to 'public' as $f$
declare e record; v record; n int := 0; m int; aid bigint; u uuid; titel text; txt text; opt jsonb; stall boolean; sz text := jahreszeit();
begin
  for e in select x.*, r.herrscher, r.name rname, r.sitz from reich_eigenheit x join welt_reiche r on r.id = x.reich where r.aufgeloest is null and r.sitz is not null and coalesce(x.brauch_at, '-infinity') < now() - interval '14 days' for update of x skip locked loop
    update reich_eigenheit set brauch_at = now() where reich = e.reich; m := 0;
    for v in select w.id, w.name, w.layout, (select id from welt_orte where village_id = w.id) ort from villages w
              where exists (select 1 from dorf_spieler(w.id) ds join profiles p on p.id = ds where p.zuletzt_da > now() - interval '7 days') and exists (select 1 from welt_orte where village_id = w.id)
                and not exists (select 1 from herrscher_anliegen h where h.village_id = w.id and h.status = 'offen') loop
      if e.reich = 'falbenbund' then
        stall := layout_plot(v.layout, 'pferdestall') is not null; titel := 'Einladung zum Großen Ritt';
        txt := 'Eine Reiterin in Sandgelb hält am Brunnen, ohne abzusitzen. ' || e.herrscher || ' lädt ' || v.name || ' zum Großen Ritt ein, '
          || case sz when 'winter' then 'über hart gefrorenes Gras' when 'fruehling' then 'durch das erste hohe Gras' when 'sommer' then 'im Staub der Weite' else 'gegen den Herbstwind' end || ' bis zum Zielstein. '
          || case when stall then 'Aus eurem Stall hättet ihr ein gutes Pferd.' else 'Einen eigenen Pferdestall habt ihr nicht, aber man leiht euch ein Pony.' end;
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Jemanden mitreiten lassen (4 Vorräte)', jsonb_build_object('res', jsonb_build_object('nahrung', -4), 'gunst', 6, 'ansehen', 2, 'chance', case when stall then 0.55 else 0.25 end,
            'sieg', jsonb_build_object('res', jsonb_build_object('waren', 8), 'gunst', 8, 'ansehen', 6, 'text', 'Eure Reiterin legt als Erste die Hand auf den Zielstein! Die Falben heben sie vom Pferd und hören nicht auf zu singen. Ein neuer Sattel und gutes Tuch kommen mit nach Hause.'),
            'text', 'Nicht gewonnen, aber durchgehalten, und am Feuer fragt niemand nach dem Platz. ' || e.herrscher || ' trinkt auf ' || v.name || '.')),
          jsonb_build_array('halb', 'Nur Grüße und ein Hufeisen schicken', jsonb_build_object('gunst', 2, 'text', 'Das Hufeisen hängt jetzt über einer Stalltür in Falbenstatt.')),
          jsonb_build_array('nein', 'Diesmal nicht', jsonb_build_object('gunst', 0, 'text', 'Die Reiterin zuckt mit den Schultern. „Dann beim nächsten Mal“, ruft sie und ist schon fort.')));
      else
        titel := 'Der Deich ruft';
        txt := 'Ein Junge in zu großen Stiefeln bringt einen nassen Brief. ' || e.herrscher || ' schreibt: '
          || case sz when 'winter' then '„Das Eis drückt gegen den Deich.' when 'fruehling' then '„Nach der Schneeschmelze ist der Deich weich wie Brot.' when 'sommer' then '„Jetzt ist er trocken, jetzt wird geflickt.' else '„Die Herbststürme kommen.' end || ' Wer Holz oder Stein übrig hat, hilft uns mehr als mit schönen Worten.“';
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Holz und Stein schicken (14 Holz, 8 Stein)', jsonb_build_object('res', jsonb_build_object('holz', -14, 'stein', -8, 'nahrung', 10), 'gunst', 12, 'ansehen', 3, 'text', 'Der Deich hält. Euer Karren kommt nicht leer zurück: Räucherfisch und Käse (+10 Vorräte). In Wehrhaven steht ' || v.name || ' jetzt auf der Tafel der Helfer.')),
          jsonb_build_array('halb', 'Ein paar Bretter schicken (6 Holz)', jsonb_build_object('res', jsonb_build_object('holz', -6), 'gunst', 5, 'text', 'Die Bretter werden noch am selben Abend verbaut. Man lässt danken.')),
          jsonb_build_array('nein', 'Diesmal nicht', jsonb_build_object('gunst', 0, 'text', 'Der Junge nickt, isst eine Schale Suppe und macht sich auf den langen Heimweg.')));
      end if;
      insert into herrscher_anliegen (reich, herrscher, village_id, art, titel, text, optionen, bis) values (e.reich, e.herrscher, v.id, 'brauch', titel, txt, opt, now() + interval '3 days') returning id into aid;
      for u in select herrscher_empfaenger(v.id) loop
        perform hinweis_neu(u, 'entscheide', titel, txt || ' (Antwort bis ' || to_char((now() + interval '3 days') at time zone 'Europe/Berlin', 'DD.MM.') || '. Wer nicht antwortet, verliert nichts.)',
          jsonb_build_object('herrscher', aid, 'optionen', (select jsonb_agg(jsonb_build_array(o->>0, o->>1)) from jsonb_array_elements(opt) o)));
      end loop;
      n := n + 1; m := m + 1;
    end loop;
    if e.reich = 'falbenbund' then perform welt_ereignis('zielstein', 'fest', 'Der Große Ritt: Von Falbenstatt bis zum Zielstein stehen die Leute im Gras und schreien sich heiser.', interval '1 day');
    else perform welt_ereignis(e.sitz, 'alltag', 'Der Deich ruft: In allen Dörfern am Morgensee wird geschaufelt, und abends gibt es Fischsuppe für alle.', interval '1 day'); end if;
  end loop;
  return n;
end $f$;
revoke all on function public.brauch_tick() from public, anon, authenticated;

create or replace function public.brauch_anwenden(p_id bigint, p_wahl text, p_wer uuid, p_verfallen boolean) returns text language plpgsql security definer set search_path to 'public' as $f$
declare a herrscher_anliegen; o jsonb; f jsonb; g jsonb; txt text;
begin
  select * into a from herrscher_anliegen where id = p_id for update;
  if a.id is null or a.status <> 'offen' then return null; end if;
  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1); if o is null then raise exception 'Diese Antwort gibt es nicht.'; end if;
  f := o->2; g := f;
  if f ? 'res' and not p_verfallen then
    if exists (select 1 from jsonb_each_text(f->'res') r where r.value::numeric < 0 and coalesce((select (ve.res->>r.key)::numeric from village_eco ve where ve.village_id = a.village_id), 0) < -r.value::numeric) then raise exception 'Dafür reichen die Vorräte im Dorf gerade nicht.'; end if;
    perform eco_add(a.village_id, f->'res');
  end if;
  if f ? 'sieg' and random() < (f->>'chance')::numeric then g := f->'sieg'; perform eco_add(a.village_id, g->'res'); end if;
  perform herrscher_gunst_add(a.village_id, a.reich, coalesce((g->>'gunst')::int, 0));
  if p_wer is not null and coalesce((g->>'ansehen')::int, 0) > 0 then perform ansehen_add(p_wer, (g->>'ansehen')::int, a.titel); end if;
  txt := case when p_verfallen then 'Die Einladung ist verstrichen. Man nimmt es euch nicht übel.' else g->>'text' end;
  update herrscher_anliegen set status = case when p_verfallen then 'verfallen' else 'beantwortet' end, wahl = p_wahl, wer = p_wer, ergebnis = txt where id = p_id;
  update hinweise set erledigt = true where ref->>'herrscher' = p_id::text;
  if not p_verfallen then perform eco_log(a.village_id, 'amt', a.titel || ': ' || txt); end if;
  return txt;
end $f$;
revoke all on function public.brauch_anwenden(bigint, text, uuid, boolean) from public, anon, authenticated;
""")
patch('herrscher_anwenden(bigint, text, uuid, boolean)', [("  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1);", "  if a.art = 'brauch' then return brauch_anwenden(p_id, p_wahl, p_wer, p_verfallen); end if;\n  o := (select x from jsonb_array_elements(a.optionen) x where x->>0 = p_wahl limit 1);")])
patch('herrscher_tick()', [("    n := n + 1;\n  end loop;\n  return n;", "    n := n + 1;\n  end loop;\n  begin n := n + brauch_tick(); exception when others then perform tick_fehler_merken('brauch_tick', sqlerrm); end;\n  return n;")])
patch('sch_faktoren(bigint)', [("  -- Militärgebäude beider Seiten\n", "  f := f || sch_eigenheit(p_id);\n  -- Militärgebäude beider Seiten\n")])
patch('krieg_schlacht(bigint)', [("  art := case when ziel.art in ('dorf', 'burg') or random() < 0.4 then", "  -- Der Falbenbund belagert nicht, er stellt den Gegner auf dem Feld\n  art := case when ar = 'falbenbund' then 'feldschlacht' when ziel.art in ('dorf', 'burg') or random() < 0.4 then")])
patch('herrscher_info()', [("'worte', herrscher_worte(herrscher_wesen(r.id)),", "'worte', herrscher_worte(herrscher_wesen(r.id)), 'eigenheit', (select json_build_object('taktik', e.taktik, 'taktik_text', e.taktik_text, 'brauch', e.brauch, 'brauch_text', e.brauch_text) from reich_eigenheit e where e.reich = r.id),")])
patch('welt_karte()', [("'stufe', einfluss_stufe(id), 'sitz', sitz))", "'stufe', einfluss_stufe(id), 'sitz', sitz, 'taktik', (select e.taktik from reich_eigenheit e where e.reich = welt_reiche.id), 'brauch', (select e.brauch from reich_eigenheit e where e.reich = welt_reiche.id)))")])
patch('herrscher_bote(text)', [("    else 'Ein Bote von '", "    when 'falbenbund' then 'Eine Reiterin in Sandgelb hält am Brunnen, ohne abzusitzen.'\n    when 'deichbund' then 'Ein Junge in zu großen Stiefeln bringt einen nassen Brief mit dem Kiebitz im Siegel.'\n    else 'Ein Bote von '")])
patch('reich_beugen(text)', [("('Wellige Gesellen', 'den Welligen Gesellen', 'die Welligen Gesellen'))", "('Wellige Gesellen', 'den Welligen Gesellen', 'die Welligen Gesellen'),\n      ('Falbenbund der Weite', 'dem Falbenbund der Weite', 'den Falbenbund der Weite'), ('Deichbund am Morgensee', 'dem Deichbund am Morgensee', 'den Deichbund am Morgensee'))"), ('(Salzbund|Königreich|Bund von)', '(Salzbund|Falbenbund|Deichbund|Königreich|Bund von)')])
A("""insert into public.ort_funde (ort, nr, titel, text) values
('zielstein', 1, 'Die blanke Stelle', 'Oben ist der Stein so glatt wie ein Löffel. Darunter, auf Kinderhöhe, ist eine zweite glatte Stelle. Hier wurde schon gewonnen, als noch keiner zusah.'),
('zielstein', 2, 'Das Hufeisen', 'Im Gras liegt ein Hufeisen, klein wie deine Handfläche. Ein Fohlen hat es verloren und ist ohne weitergelaufen.'),
('strandgut', 1, 'Der Name im Rumpf', 'Innen, wo ihn keiner sah, hat der Schiffsbauer seinen Namen ins Holz geschnitten und dahinter: „Sie schwimmt.“ Es klingt, als hätte er gewettet.'),
('strandgut', 2, 'Die Schwalben', 'Unter dem Deck kleben elf Schwalbennester. Das Schiff fährt nirgends mehr hin, aber seine Gäste kommen jedes Jahr von weit her.'),
('windlinde', 1, 'Die Bank', 'Ein Ast liegt so tief, dass man darauf sitzen kann. Er ist blank gescheuert und gerade breit genug für drei, die zusammenrücken.'),
('windlinde', 2, 'Die Bänder', 'An den Zweigen hängen ausgeblichene Bänder. An einem ist ein Zettel: „Wir haben hier den Regen abgewartet. Er hätte länger dauern dürfen.“')
on conflict do nothing;
update public.welt_lore set text = text || ' Im Osten, jenseits der Ostmark, liegen zwei junge Nachbarn: der Falbenbund (Reiter im Grasland der Falbenweite, Sitz Falbenstatt, Anführerin Hedda Langzügel; kämpft mit Scheinflucht, feiert den Großen Ritt) und der Deichbund (eingedeichtes Land am Morgensee, Sitz Wehrhaven, Deichgräfin Imke Bohlen; flutet bei Belagerung die Wiesen, lebt nach der Deichpflicht). Beide sind miteinander verbündet; der Falbenbund streitet mit der Ostmark um Weideland, der Deichbund mit dem Salzbund um den Salzpreis.'
  where id = 'kurz' and position('Falbenbund' in text) = 0;
do $n$ begin
  if not exists (select 1 from welt_taten where daten->>'migration' = '198') then
    perform welt_tat_neu('reich', 'falbenstatt', 'Neue Karten vom Osten', 'Händler bringen neue Karten: Hinter der Ostmark geht das Land weiter. In der Falbenweite reiten Leute, die keine Mauern kennen, und am Morgensee leben andere, die dem Meer ihre Felder abgerungen haben. Auch im alten Land sind Höfe zu Dörfern geworden.',
      'Man sagt, im Osten sei das Gras so hoch, dass man die Häuser erst beim Absitzen findet.', 3, null, '{"migration": "198"}'::jsonb);
  end if;
  perform wege_berechnen();
end $n$;""")
(R / 'migrations' / '198_osten.sql').write_text('-- Der Osten: neue Orte, Falbenbund und Deichbund\n' + '\n'.join(_p))
print(len(D['orte']))
