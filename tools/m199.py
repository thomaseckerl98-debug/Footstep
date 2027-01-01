# Erzeugt migrations/199_sonneninseln.sql: warme Inseln im Westen, Kapitänsrat und Freibeuter, Seereisen ohne feste Seewege, Inselgebäude
import pathlib, json
from m036 import A, patch, parts as _p
_p.clear()
R = pathlib.Path(__file__).resolve().parent.parent
D = json.load(open(R / 'tools' / 'orte_inseln.json'))
q = lambda s: 'null' if s is None else "'" + str(s).replace("'", "''") + "'"
arr = lambda l: 'array[' + ','.join(q(x) for x in l) + ']::text[]'
def rows(tab, spalten, zeilen, ende): A(f'insert into public.{tab} ({spalten}) values\n' + ',\n'.join('(' + ', '.join(z) + ')' for z in zeilen) + f'\n{ende};')
A("""insert into public.welt_reiche (id, name, kurz, herrscher, farbe, wappen, herkunft) values
('kapitaensrat', 'Kapitänsrat der Sonneninseln', 'Kapitänsrat', 'Kapitänin Ilaria Windfang', '#9a5ab0', 'Goldene Sonne über zwei Wellen', 'alt'),
('freibeuter', 'Freibeuter vom Zackeneiland', 'Freibeuter', 'Käpten Jorna Dreifinger', '#5a4650', 'Drei weiße Finger auf Schwarz', 'alt')
on conflict (id) do nothing;
insert into public.herrscher_personas (name, ehrgeiz, ehre, gier, vorsicht, misstrauen, wesen) values
('Kapitänin Ilaria Windfang', 0.45, 0.75, 0.5, 0.6, 0.4, 'Lacht viel und vergisst nichts. Jede Entscheidung fällt nach dem Mittagsschlaf, und meistens ist es die richtige.'),
('Käpten Jorna Dreifinger', 0.75, 0.35, 0.8, 0.35, 0.65, 'Hat zwei Finger beim Kartenspiel verloren und erzählt jedes Mal eine andere Geschichte dazu. Ihr Wort gilt, solange sie es ausspricht.')
on conflict (name) do nothing;""")
rows('welt_orte', 'id, name, art, reich, x, y, stil, spezial, haeuser, mauer, tuerme, einwohner, wohlstand, wesen, landschaft, text, existenz',
  [[q(o['id']), q(o['name']), q(o['art']), q(o['reich']), str(o['x']), str(o['y']), q(o['stil']), arr(o['spezial']), str(o['haeuser']), str(o['mauer']), str(o['tuerme']), str(o['einwohner']), str(o['wohlstand']), q(o['wesen']), q(o['landschaft']), q(o['text']), q(o['existenz'])] for o in D['orte']], 'on conflict (id) do nothing')
A("update public.welt_reiche set sitz = case id when 'kapitaensrat' then 'sonnhafen' else 'klippennest' end where id in ('kapitaensrat', 'freibeuter') and sitz is null;")
rows('welt_wege', 'a, b, typ, herkunft, laenge, umweg, halte', [[q(w['a']), q(w['b']), q(w['typ']), "'grund'", f"{w['laenge']:.3f}", f"{w['umweg']:.3f}", q(json.dumps(w.get('halte') or [])) + '::jsonb'] for w in D['wege']], 'on conflict (a, b) do nothing')
rows('welt_querfeld', 'a, b, gewaesser', [[q(w['a']), q(w['b']), "'meer'"] for w in D['sperren']], 'on conflict (a, b) do nothing')
A("""-- Seereisen: Kosten je Paar (zu Fuß zur nächsten Fluss- oder Küstenstelle, Boot, über See). winter = ohne zugefrorene Flüsse
create table if not exists public.welt_seewege (a text not null references public.welt_orte(id), b text not null references public.welt_orte(id), kab int not null, kba int not null, winter boolean not null, primary key (a, b, winter), check (a < b));
alter table public.welt_seewege enable row level security;
revoke all on public.welt_seewege from anon, authenticated;""")
# dicht gepackt: je Zeile a|b|kab|kba|w
A("insert into public.welt_seewege (a, b, kab, kba, winter) select split_part(z, ' ', 1), split_part(z, ' ', 2), split_part(z, ' ', 3)::int, split_part(z, ' ', 4)::int, split_part(z, ' ', 5) = '1' from regexp_split_to_table($see$" + '\n'.join(' '.join(map(str, s)) for s in D['see']) + "$see$, E'\\n') z on conflict do nothing;")
A('insert into public.welt_gegend (art, x, y, schnee, name) select * from (values\n' + ',\n'.join(f"({q(k)}, {x}, {y}, {str(s).lower()}, {q(n)})" for k, l in D['gegend'].items() for x, y, s, n in l) + "\n) v(art, x, y, schnee, name) where not exists (select 1 from public.welt_gegend g where g.x < 0);")
patch('wege_berechnen()', [("  -- Boote: flussab schneller als flussauf", "  -- Über See: von der nächsten Stelle mit Anschluss ans Meer, das ganze Jahr (im Winter nur ab der Küste)\n  for w in select f.a, f.b, f.kab, f.kba from welt_seewege f where f.winter = jahreszeit_ist_winter(jz) loop\n    ii := (idx->>w.a)::int; jj := (idx->>w.b)::int; continue when ii is null or jj is null;\n    if w.kab < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := w.kab; nx[(ii - 1) * n + jj] := jj; end if;\n    if w.kba < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.kba; nx[(jj - 1) * n + ii] := ii; end if;\n  end loop;\n  -- Boote: flussab schneller als flussauf")])
_p.insert(len(_p) - 1, "create or replace function public.jahreszeit_ist_winter(p text) returns boolean language sql immutable as $$ select p = 'winter' $$;")
patch('welt_karte()', [("    'jz', jahreszeit(),\n", """    'jz', jahreszeit(),
    -- Seereisen ab Küstenorten des Festlands (zwischen den Inseln und im Sommer rechnet die Karte den Kurs selbst)
    'see', (select coalesce(json_agg(json_build_array(f.a, f.b, f.kab, f.kba)), '[]'::json) from welt_seewege f join welt_orte oa on oa.id = f.a join welt_orte ob on ob.id = f.b
              where f.winter and not (oa.x < 0 and ob.x < 0) and (jahreszeit() = 'winter' or (oa.x > 0 and ob.x > 0))),
""")])
A("""insert into public.welt_beziehungen (a, b, art, grund) values
('sonnhafen', 'klippennest', 'rivalitaet', 'Jedes dritte Schiff kommt leer an'),
('sonnhafen', 'salzwacht', 'buendnis', 'Süßwein gegen Bauholz und Salz'),
('klippennest', 'salzwacht', 'rivalitaet', 'Der Rat der Reeder hat ein Kopfgeld ausgesetzt'),
('nebelterrassen', 'sonnhafen', 'handel', 'Obst und Gemüse'), ('aschreben', 'sonnhafen', 'handel', 'Süßwein'), ('purpurstrand', 'sonnhafen', 'handel', 'Roter Farbstoff'),
('purpurstrand', 'moosherz', 'handel', 'Purpur für den Hof'), ('zitronenbucht', 'salzwacht', 'handel', 'Zitronen für die Schiffe'), ('mandelgrund', 'sonnhafen', 'handel', 'Mandeln und Ziegenkäse'),
('lorbeerhain', 'sonnhafen', 'handel', 'Bauholz'), ('salzauge', 'sonnhafen', 'handel', 'Feines Salz'), ('schlupfloch', 'klippennest', 'handel', 'Ware ohne Papiere'), ('teerfass', 'hakenbucht', 'handel', 'Teer für die Werft')
on conflict (a, b, art) do nothing;
insert into public.reich_beziehungen (a, b, art, grund) select v.* from (values
('freibeuter', 'kapitaensrat', 'rivalitaet', 'Jedes dritte Schiff kommt leer an'), ('kapitaensrat', 'salzbund', 'buendnis', 'Süßwein gegen Bauholz und Salz'), ('freibeuter', 'salzbund', 'rivalitaet', 'Kopfgeld der Reeder')) v(a, b, art, grund)
where not exists (select 1 from public.reich_beziehungen r where r.a = v.a and r.b = v.b and r.art = v.art);
insert into public.reich_eigenheit (reich, taktik, taktik_text, brauch, brauch_text, brauch_at) values
('kapitaensrat', 'Landung im Morgengrauen', 'Sie kommen mit der Flut und sind an der Küste gefährlich (+6), im Landesinneren fehlen ihnen die Schiffe (−4). Wer ihre Inseln belagert, muss erst landen (+5). Gegenmittel: Kundschafter sehen die Segel rechtzeitig, ein Spion kennt eine stille Bucht.',
 'Nacht der Laternen', 'Alle zwei Wochen setzen sie Laternen aufs Wasser, eine für jeden, der gerade nicht da ist. Fremde Dörfer dürfen eine mitschicken, und jede bekommt eine Kiste Südfrüchte zurück.', now() - interval '12 days'),
('freibeuter', 'Falsche Flagge', 'Sie kommen als Händler und gehen als Sieger: Beim Angriff überraschen sie (+5). In ihren versteckten Buchten sind sie schwer zu fassen (+4). In offener Feldschlacht läuft jeder in eine andere Richtung (−5). Gegenmittel: Kundschafter oder ein Spion erkennen sie.',
 'Ehrliche Beute', 'Alle zwei Wochen verkaufen sie Schatzkarten. Etwa jede zweite stimmt, und darauf sind sie stolz. Der Kapitänsrat sieht solche Geschäfte nicht gern.', now() - interval '5 days')
on conflict (reich) do nothing;""")
patch('sch_eigenheit(bigint)', [("q.r in ('falbenbund', 'deichbund')", "q.r in ('falbenbund', 'deichbund', 'kapitaensrat', 'freibeuter')"),
 ("    pp := 0;\n    if x.r = 'falbenbund' then", """    pp := 0;
    if x.r = 'kapitaensrat' then
      if x.seite = 'A' then
        if exists (select 1 from welt_orte z where z.id = coalesce(s.v_ort, s.ort) and z.landschaft in ('insel', 'hafen', 'kueste', 'fjord')) then pp := case when gegen then 1 else 6 end; txt := 'Kapitänsrat: Landung im Morgengrauen' || case when gegen then ' – die Segel wurden früh gesehen' else ' (Kundschafter helfen dagegen)' end;
        else pp := -4; txt := 'Kapitänsrat: Weit weg von den Schiffen'; end if;
      elsif s.art = 'belagerung' then pp := case when spion then 2 else 5 end; txt := 'Kapitänsrat: Die Angreifer müssen erst landen' || case when spion then ' – in einer stillen Bucht' else ' (ein Spion könnte eine Bucht kennen)' end; end if;
    elsif x.r = 'freibeuter' then
      if s.art = 'feldschlacht' then pp := -5; txt := 'Freibeuter: Auf freiem Feld läuft jeder in eine andere Richtung';
      elsif x.seite = 'A' then pp := case when gegen then -1 else 5 end; txt := 'Freibeuter: Falsche Flagge' || case when gegen then ' – durchschaut' else ' (Kundschafter helfen dagegen)' end;
      else pp := case when gegen then 1 else 4 end; txt := 'Freibeuter: Versteckte Buchten' || case when gegen then ' – gefunden' else ' (Kundschafter helfen dagegen)' end; end if;
    elsif x.r = 'falbenbund' then""")])
patch('herrscher_bote(text)', [("    when 'deichbund' then", "    when 'kapitaensrat' then 'Ein braun gebrannter Matrose bringt einen Brief, der nach Zitronen riecht.'\n    when 'freibeuter' then 'Jemand mit Ohrring und sehr gutem Gewissen lehnt am Tor.'\n    when 'deichbund' then")])
patch('brauch_tick()', [("      if e.reich = 'falbenbund' then\n", """      if e.reich = 'kapitaensrat' then
        titel := 'Die Nacht der Laternen';
        txt := 'Ein braun gebrannter Matrose stellt eine kleine Laterne auf den Brunnenrand. Auf den Sonneninseln schicken sie heute Nacht ein Licht aufs Meer für jeden, der nicht da ist. ' || e.herrscher || ' fragt, ob ' || v.name || ' eine mitschicken möchte.';
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Eine Laterne bauen und mitgeben (3 Waren)', jsonb_build_object('res', jsonb_build_object('waren', -3, 'nahrung', 12, 'stimmung', 2), 'gunst', 10, 'ansehen', 3, 'text', 'Eure Laterne ist die schiefste und schwimmt am weitesten. Zurück kommt eine Kiste voller Zitronen und Mandeln (+12 Vorräte), und im Dorf riecht es einen Tag lang nach Süden.')),
          jsonb_build_array('halb', 'Einen Namen nennen, für den sie ein Licht anzünden', jsonb_build_object('gunst', 3, 'text', 'Der Matrose schreibt den Namen auf und fragt nicht nach. In der Nacht brennt ein Licht mehr.')),
          jsonb_build_array('nein', 'Diesmal nicht', jsonb_build_object('gunst', 0, 'text', 'Er lässt die kleine Laterne trotzdem da. „Für das nächste Mal.“')));
      elsif e.reich = 'freibeuter' then
        titel := 'Eine ehrliche Schatzkarte';
        txt := 'Jemand mit Ohrring und sehr gutem Gewissen lehnt am Tor und hat eine Karte im Ärmel. „Von ' || e.herrscher || ' persönlich. Jede zweite stimmt, Ehrenwort. Nur welche, das weiß ich auch nicht.“';
        opt := jsonb_build_array(
          jsonb_build_array('ja', 'Die Karte kaufen (5 Waren, etwa jede zweite stimmt)', jsonb_build_object('res', jsonb_build_object('waren', -5), 'gunst', 5, 'neben', jsonb_build_object('reich', 'kapitaensrat', 'gunst', -2), 'chance', 0.5,
            'sieg', jsonb_build_object('res', jsonb_build_object('waren', 14), 'gunst', 5, 'ansehen', 3, 'text', 'Unter der dritten Palme von links liegt wirklich eine Kiste! Messingknöpfe, Tuch, ein silberner Löffel (+14 Waren). Die Karte hängt jetzt gerahmt im Langhaus.'),
            'text', 'Unter der dritten Palme von links liegt ein Zettel: „Zu langsam. Gruß, J.“ Immerhin ist die Karte hübsch gezeichnet.')),
          jsonb_build_array('halb', 'Nur einen Becher mit ihm trinken', jsonb_build_object('gunst', 2, 'text', 'Er erzählt drei Geschichten über den fehlenden Finger. Alle drei sind gelogen, und alle drei sind gut.')),
          jsonb_build_array('nein', 'Danke, nein', jsonb_build_object('gunst', 0, 'text', 'Er zuckt mit den Schultern und verkauft die Karte an einen Hirten, der nicht lesen kann.')));
      elsif e.reich = 'falbenbund' then
"""), ("    if e.reich = 'falbenbund' then perform welt_ereignis('zielstein'", "    if e.reich = 'kapitaensrat' then perform welt_ereignis(e.sitz, 'fest', 'Nacht der Laternen: Rund um die Sonneninseln schwimmen tausend kleine Lichter aufs Meer hinaus.', interval '1 day');\n    elsif e.reich = 'freibeuter' then perform welt_ereignis(e.sitz, 'alltag', 'Im Klippennest werden wieder Schatzkarten gezeichnet. Die Tinte ist noch nass, das Papier schon alt.', interval '1 day');\n    elsif e.reich = 'falbenbund' then perform welt_ereignis('zielstein'")])
patch('brauch_anwenden(bigint, text, uuid, boolean)', [("  if p_wer is not null and", "  if f ? 'neben' and not p_verfallen then perform herrscher_gunst_add(a.village_id, f->'neben'->>'reich', (f->'neben'->>'gunst')::int); end if;\n  if p_wer is not null and")])
A("""-- Überfälle auf See: etwa alle fünf Tage ein Küstenort der KI, nie ein Spielerdorf und nie ein Lehen
create or replace function public.kaper_tick() returns text language plpgsql security definer set search_path to 'public' as $f$
declare z text;
begin
  if (select aufgeloest from welt_reiche where id = 'freibeuter') is not null or random() > 0.03 then return null; end if;
  if exists (select 1 from welt_ereignisse where art = 'ueberfall' and text like '%Freibeuter%' and von > now() - interval '3 days') then return null; end if;
  select o.id into z from welt_orte o where o.art = 'dorf' and o.village_id is null and o.herr is null and o.landschaft in ('insel', 'kueste', 'hafen') and o.reich not in ('freibeuter') and not exists (select 1 from welt_reiche r where r.sitz = o.id) order by random() limit 1;
  return case when z is not null then welt_ueberfall_auf(z, 'Freibeuter unter falscher Flagge') end;
end $f$;
revoke all on function public.kaper_tick() from public, anon, authenticated;""")
patch('herrscher_tick()', [("  begin n := n + brauch_tick();", "  begin perform kaper_tick(); exception when others then perform tick_fehler_merken('kaper_tick', sqlerrm); end;\n  begin n := n + brauch_tick();")])
# Lieferungen übers Meer
patch('handel_ankunft()', [("    if vid is not null then\n      perform eco_add(vid, jsonb_build_object(t.res, t.menge));", """    if vid is not null then
      -- Wer bei den Freibeutern nicht beliebt ist, zahlt auf See manchmal „Zoll“
      if (select oa.x < 0 from welt_orte oa where oa.id = t.von_ort) is distinct from (select ob.x < 0 from welt_orte ob where ob.id = t.an_ort) and random() < 0.12 and herrscher_gunst_wert(vid, 'freibeuter') < 60 and t.menge >= 8 then
        t.menge := t.menge - greatest(1, round(t.menge * 0.2)); perform eco_log(vid, 'handel', 'Freibeuter haben das Schiff aus ' || ort_name(t.von_ort) || ' angehalten und ein Fünftel der Ladung als „Zoll“ behalten. Sie haben sich bedankt.', null, now());
      end if;
      perform eco_add(vid, jsonb_build_object(t.res, t.menge));""")])
A("""create or replace function public.reich_abgabe_von(o welt_orte) returns jsonb language sql stable set search_path to 'public' as $f$
  select case
    when o.spezial && array['steinbruch'] then jsonb_build_object('stein', 4)
    when o.spezial && array['purpur', 'suesswein'] then jsonb_build_object('waren', 3)
    when o.spezial && array['suedfruechte'] then jsonb_build_object('nahrung', 7, 'waren', 1)
    when o.spezial && array['holz', 'harz', 'kohle', 'torf'] then jsonb_build_object('holz', 5)
    when o.spezial && array['salz', 'salzgarten', 'silber', 'wolle', 'pelz', 'markt', 'heiler'] then jsonb_build_object('waren', 2)
    else jsonb_build_object('nahrung', 6) end $f$;
create or replace function public.kueste_orte() returns text[] language sql immutable set search_path to 'public' as $f$
  select array['moewenkap', 'v71', 'salzwacht', 'tangfurt', 'reusenwinkel', 'faehrhaus', 'leuchtturm', 'wehrhaven', 'sonnhafen', 'zitronenbucht', 'purpurstrand', 'duenenruh']; $f$;""")
patch('ort_bild(welt_orte)', [("  select case when o.art in ('grossstadt', 'stadt') then 'stadt'", "  select case when o.x < 0 and o.art <> 'burg' then case when o.spezial && array['lavahoehle'] then 'mine' when o.spezial && array['krater'] then 'berg' else 'insel' end when o.art in ('grossstadt', 'stadt') then 'stadt'")])
# ── Besondere Orte: Urlaub und Tausch ──
INFO = """    when 'quelle' then jsonb_build_array(jsonb_build_object('id', 'baden', 'titel', 'Einen Tag baden', 'text', 'Du kommst ausgeruht heim: nächster Kampf +35 Leben, und die gute Laune steckt dein Dorf an (Stimmung +4).'))
    when 'strand' then jsonb_build_array(jsonb_build_object('id', 'faulenzen', 'titel', 'Nichts tun', 'text', 'Muscheln sammeln, schwimmen, schlafen. Du bringst Mitbringsel für alle mit (Stimmung +6, +6 Vorräte).'))
    when 'inselmarkt' then insel_angebote(p_ort)
    else '[]'::jsonb end;"""
A("""-- Auf den Inseln fehlt Holz: Dafür gibt es dort Purpur, Süßwein und Südfrüchte zu guten Kursen (Kurs wechselt wöchentlich, 1,10 bis 1,35)
create or replace function public.insel_angebote(p_ort text) returns jsonb language plpgsql stable security definer set search_path to 'public' as $f$
declare w text := to_char(now() at time zone 'Europe/Berlin', 'IYYY-IW'); f numeric; o jsonb := '[]'; x record; ba int;
begin
  for x in select * from (values ('purpur', 30, 'holz', 'waren', 'Purpurtuch', 0), ('fruechte', 25, 'holz', 'nahrung', 'Zitronen, Mandeln und Feigen', 0), ('wein', 30, 'stein', 'waren', 'Süßwein aus der Asche', 4)) v(id, ga, gib, bek, nm, st) loop
    f := 1.10 + sonder_zufall(p_ort || w || x.id) * 0.25; ba := greatest(1, round(x.ga * handel_wert(x.gib) / handel_wert(x.bek) * f * case when x.st > 0 then 0.75 else 1 end));
    o := o || jsonb_build_object('id', x.id, 'gib', x.gib, 'gib_menge', x.ga, 'bekomm', x.bek, 'bekomm_menge', ba, 'stimmung', x.st, 'titel', x.nm || ': ' || x.ga || ' ' || eco_res_name(x.gib) || ' gegen ' || ba || ' ' || eco_res_name(x.bek),
      'text', case when x.st > 0 then 'Beim ersten Fass wird im Dorf gesungen (Stimmung +' || x.st || ').' end, 'gut', f >= 1.25);
  end loop;
  return o;
end $f$;
revoke all on function public.insel_angebote(text) from public, anon;""")
patch('sonder_info(text)', [("    else '[]'::jsonb end;", INFO)])
patch('sonder_aktion(text, text)', [("'steinbruch', 'hexe') and v is null", "'steinbruch', 'hexe', 'quelle', 'strand', 'inselmarkt') and v is null"), ("  else\n    raise exception 'Hier gibt es nichts Besonderes zu tun.';", """  elsif typ = 'quelle' then
    update profiles set kampf_trank = '{"name": "Ausgeruht", "hp": 35}'::jsonb where id = uid; perform eco_add(v, '{"stimmung": 4}');
    perform eco_log(v, 'gut', (select character_name from profiles where id = uid) || ' schreibt aus den Heißen Quellen. Der Brief ist gewellt und riecht nach Zitrone.', null, now());
    txt := 'Du steigst vom kühlen ins warme ins heiße Becken und wieder zurück. Irgendwann weißt du nicht mehr, worüber du dir Sorgen gemacht hast. Du bist ausgeruht wie lange nicht.';
  elsif typ = 'strand' then
    perform eco_add(v, '{"stimmung": 6, "nahrung": 6}');
    perform eco_log(v, 'gut', (select character_name from profiles where id = uid) || ' schickt Muscheln und Feigen vom Goldstrand. Die Kinder halten die Muscheln ans Ohr und hören das Meer.', null, now());
    txt := 'Du tust nichts, und zwar gründlich. Gegen Abend sammelst du Muscheln für die Kinder und einen Korb Feigen für alle anderen.';
  elsif typ = 'inselmarkt' then
    select a.x into d from jsonb_array_elements(insel_angebote(p_ort)) a(x) where a.x->>'id' = p_wahl;
    if d is null then raise exception 'Dieses Angebot gibt es nicht.'; end if;
    select * into e from village_eco where village_id = v;
    if coalesce((e.res->>(d->>'gib'))::numeric, 0) < (d->>'gib_menge')::numeric then raise exception 'In deinem Dorf ist nicht genug % übrig.', eco_res_name(d->>'gib'); end if;
    perform eco_add(v, jsonb_build_object(d->>'gib', -(d->>'gib_menge')::numeric, d->>'bekomm', (d->>'bekomm_menge')::numeric, 'stimmung', coalesce((d->>'stimmung')::numeric, 0)));
    perform eco_log(v, 'handel', 'Vom Bunten Markt auf den Sonneninseln: ' || (d->>'titel') || '.', null, now());
    txt := 'Die Händlerin schlägt ein und kostet zur Sicherheit noch einmal den Wein. ' || (d->>'titel') || '.';
  else
    raise exception 'Hier gibt es nichts Besonderes zu tun.';""")])
# ── Lehen und KI-Dörfer der Inseln: eigene Bauten ──
patch('bauauftrag_ki(welt_orte)', [("o.haeuser >= 11 and not 'markt' = any(o.spezial))\n", """o.haeuser >= 11 and not 'markt' = any(o.spezial)),
    (8, 'zitrusgarten', 'Zitrusgarten', 'einen Zitrusgarten', 1.6, '{"holz":60,"stein":40}'::jsonb, false, 'Südfrüchte das ganze Jahr: mehr Vorräte und Waren als Abgabe.', o.landschaft = 'insel' and not 'suedfruechte' = any(o.spezial)),
    (9, 'purpurkueche', 'Purpurküche', 'eine Purpurküche', 2.0, '{"holz":70,"stein":50}'::jsonb, false, 'Roter Farbstoff, so teuer wie Silber: mehr Waren als Abgabe.', o.landschaft = 'insel' and not 'purpur' = any(o.spezial)),
    (10, 'aschereben', 'Aschereben', 'Weinmulden in der Asche', 1.8, '{"holz":20,"stein":90}'::jsonb, false, 'Süßer Wein: mehr Waren als Abgabe.', o.landschaft = 'insel' and not 'suesswein' = any(o.spezial)),
    (11, 'bootswerft', 'Bootswerft', 'eine Bootswerft', 2.2, '{"holz":150,"stein":30}'::jsonb, false, 'Hebt den Wohlstand deutlich.', o.landschaft = 'insel' and not 'werft' = any(o.spezial))
""")])
patch('ki_vorhaben_waehlen(welt_orte)', [("  -- Ausbau der eigenen Spezialität", "  if o.landschaft = 'insel' then\n    k := k || coalesce((select jsonb_agg(jsonb_build_object('art', e->>'gebaeude', 'name', e->>'was', 'aufwand', (e->>'aufwand')::numeric, 'w', 0.6)) from jsonb_array_elements(bauauftrag_ki(o)) e where e->>'gebaeude' in ('zitrusgarten', 'purpurkueche', 'aschereben', 'bootswerft')), '[]'::jsonb);\n  end if;\n  -- Ausbau der eigenen Spezialität")])
patch('ki_doerfer_leben()', [("          elsif v->>'art' = 'palisade' then", """          elsif v->>'art' in ('zitrusgarten', 'purpurkueche', 'aschereben', 'bootswerft') then wl := wl + case v->>'art' when 'bootswerft' then 7 else 4 end;
            update welt_orte set spezial = array_append(spezial, case v->>'art' when 'zitrusgarten' then 'suedfruechte' when 'purpurkueche' then 'purpur' when 'aschereben' then 'suesswein' else 'werft' end) where id = o.id;
            txt := o.name || ' hat ' || (v->>'name') || ' fertig' || case v->>'art' when 'zitrusgarten' then '. Die Kinder zählen schon die Blüten.' when 'purpurkueche' then '. Ab heute haben dort alle rote Hände.' when 'aschereben' then '. In ein paar Jahren wird man den Wein kennen.' else '. Der erste Kahn schwimmt, wenn auch etwas schief.' end;
          elsif v->>'art' = 'palisade' then""")])
A("""insert into public.ort_funde (ort, nr, titel, text) values
('lavaroehre', 1, 'Der stille Teich', 'Du beugst dich über das Loch am Ende des Tunnels und siehst in eine zweite Höhle hinunter. Dann fällt dir ein Steinchen aus der Hand, und die zweite Höhle schlägt Wellen.'),
('lavaroehre', 2, 'Die blinden Krebse', 'Im Wasser sitzen winzige weiße Krebse, kaum größer als ein Reiskorn. Sie haben keine Augen. Sie weichen deinem Schatten trotzdem aus.'),
('kraterrand', 1, 'Das gekochte Ei', 'Neben einer dampfenden Ritze liegt eine Eierschale auf einem flachen Stein, dazu eine Prise Salz in einem Blatt. Jemand hat hier oben sehr zufrieden gefrühstückt.'),
('kraterrand', 2, 'Der Schatten des Berges', 'Die Sonne geht auf, und der Schatten des Feuerhaupts legt sich über das Meer, ein Dreieck bis zum Horizont. Ganz an der Spitze winkst du. Man weiß ja nie.'),
('schwarzer_strand', 1, 'Die Flaschenpost', 'In der Flasche steckt ein Zettel: „Falls du das liest: Mir geht es gut. Falls du Ilvi bist: Ich habe den Topf kaputt gemacht.“'),
('schwarzer_strand', 2, 'Die grünen Steine', 'Zwischen dem schwarzen Sand funkeln grüne Körner. Du füllst eine Hand voll in die Tasche, und am Abend sind es nur noch drei. Der Strand gibt ungern etwas her.'),
('alter_lorbeer', 1, 'Die elf Stämme', 'In jeden Stamm ist ein Paar Anfangsbuchstaben geschnitten, nur in den elften nicht. An dem hängt ein Schild: „Frei.“'),
('alter_lorbeer', 2, 'Der Pfiff', 'Von drüben pfeift jemand, lang, kurz, kurz. Von hier antwortet einer. Später erfährst du, was es hieß: „Suppe ist fertig.“ – „Komme.“'),
('gallionsfigur', 1, 'Der frische Anstrich', 'Die Lippen der hölzernen Dame sind heute erst gemalt, die Farbe klebt noch. Am Boden liegt ein Pinsel und daneben ein sehr kleiner Handabdruck.'),
('gallionsfigur', 2, 'Was sie ansieht', 'Du stellst dich neben sie und schaust, wohin sie schaut. Genau zwischen zwei Felsen hindurch, aufs offene Meer. Sie wurde nicht angespült. Man hat sie so hingestellt.')
on conflict do nothing;
-- ── Gebäude, die es nur in Inseldörfern gibt ──
alter table public.eco_buildings add column if not exists nur_land text;
insert into public.eco_buildings (id, name, dat, size, kosten, arbeit, max_stufe, wohnraum, stimmung, schutz, lager, benoetigt, laut, zuzug, rolle, mehrfach, bonus, nur_land) values
('zitrusgarten', 'Zitrusgarten', 'einen Zitrusgarten', 'M', '{"holz": 40, "stein": 50}', 160, 5, 0, 1, 0, '{}', '{}', false, 0, 'nahrung', false, '{"nahrung": 10}', 'insel'),
('purpurkueche', 'Purpurküche', 'eine Purpurküche', 'M', '{"holz": 60, "stein": 60}', 210, 5, 0, 0, 0, '{}', '{}', true, 0, 'waren', false, '{"waren": 14}', 'insel'),
('aschereben', 'Aschereben', 'Aschereben', 'M', '{"holz": 15, "stein": 90}', 190, 5, 0, 3, 0, '{}', '{}', false, 0.5, 'gemeinschaft', false, '{"waren": 5}', 'insel'),
('bootswerft', 'Bootswerft', 'eine Bootswerft', 'L', '{"holz": 150, "stein": 30}', 260, 4, 0, 0, 0, '{"nahrung": 60}', '{}', true, 0.5, 'nahrung', false, '{"nahrung": 5}', 'insel')
on conflict (id) do nothing;
create or replace function public.reise_tempo_dorf(p_v bigint) returns numeric language sql stable security definer set search_path to 'public' as $f$
  select case when p_v is null then 1.0
              when layout_plot((select layout from villages where id = p_v), 'pferdestall') is null then case when layout_plot((select layout from villages where id = p_v), 'bootswerft') is not null then 1.8 else 1.0 end
              when exists (select 1 from npcs n where n.village_id = p_v and n.tot_at is null and n.job = 'Pferdeknecht') then 2.5
              else 2.0 end $f$;""")
patch('eco_candidates(bigint, jsonb, jsonb, numeric, integer, integer)', [("  for b in select * from eco_buildings loop\n", "  for b in select * from eco_buildings loop\n    continue when b.nur_land is not null and b.nur_land is distinct from v.gegend;\n")])
patch('dorf_bauliste()', [("from eco_buildings b where (b.mehrfach or not b.id = any(types))", "from eco_buildings b where (b.nur_land is null or b.nur_land = v.gegend) and (b.mehrfach or not b.id = any(types))")])
patch('dorf_anlegen(text)', [("when o.landschaft in ('kueste', 'hafen') then 'fjord'", "when o.landschaft in ('kueste', 'hafen', 'insel') then 'fjord'")])
# Inselklima: immer Sommer, kein Heizen; dafür wächst wenig Bauholz
patch('eco_rates(bigint, text)', [("  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;\n", "  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;\n  if v.gegend = 'insel' then p_season := 'sommer'; end if;\n"), ("  bau := bau * (1 + (bon->>'bau')::numeric);\n", "  if v.gegend = 'insel' then ph := ph * 0.65; bh := bh * 0.65; end if;  -- Bauholz ist auf den Inseln knapp\n  bau := bau * (1 + (bon->>'bau')::numeric);\n")])
patch('eco_tick(bigint)', [("      + case season when 'winter' then -5", "      + case r->>'season' when 'winter' then -5")])
patch('reich_beugen(text)', [("('Falbenbund der Weite', ", "('Kapitänsrat der Sonneninseln', 'dem Kapitänsrat der Sonneninseln', 'den Kapitänsrat der Sonneninseln'), ('Freibeuter vom Zackeneiland', 'den Freibeutern vom Zackeneiland', 'die Freibeuter vom Zackeneiland'), ('Falbenbund der Weite', "), ('(Salzbund|Falbenbund|', '(Salzbund|Kapitänsrat|Falbenbund|')])
A("""update public.welt_lore set text = text || ' Im Westen, vor der Küste von Salzwacht, liegen die Sonneninseln: warm zu jeder Jahreszeit, mit dem Vulkan Feuerhaupt. Der Kapitänsrat (Sitz Sonnhafen, Kapitänin Ilaria Windfang; Südfrüchte, Purpur, Süßwein, Nacht der Laternen) streitet dort mit den Freibeutern vom Zackeneiland (Sitz Klippennest, Käpten Jorna Dreifinger; falsche Flaggen, Schatzkarten). Auf dem Meer gibt es keine Straßen: Man geht zum nächsten Fluss oder zur Küste und segelt.'
  where id = 'kurz' and position('Sonneninseln' in text) = 0;
do $n$ begin
  if not exists (select 1 from welt_taten where daten->>'migration' = '199') then
    perform welt_tat_neu('reich', 'sonnhafen', 'Segel aus dem Westen', 'Ein Schiff mit gelben Segeln hat in Salzwacht angelegt, voll mit Zitronen, und das mitten im Winter. Draußen im Westen liegen Inseln, auf denen es nie schneit, sagt die Mannschaft. Sie sagt auch, man solle sich vor freundlichen Händlern mit Ohrring hüten.',
      'Man sagt, auf den Sonneninseln schlafen sie mittags, und keiner schämt sich dafür.', 3, null, '{"migration": "199"}'::jsonb);
  end if;
  perform wege_berechnen();
end $n$;""")
(R / 'migrations' / '199_sonneninseln.sql').write_text('-- Die Sonneninseln: Kapitänsrat, Freibeuter, Seereisen, Inselgebäude\n' + '\n'.join(_p))
