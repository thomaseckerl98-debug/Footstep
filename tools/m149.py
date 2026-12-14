# Erzeugt migrations/149_politik_stimmig.sql
#  • Die Reichsebene (reich_beziehungen) ist maßgeblich: KI-Herrscher, Intrigen und Kriegsausbrüche
#    achten auf bestehende Bündnisse und ziehen Spielerreiche nicht ungefragt hinein
#  • Bündnisse und Feindschaften der KI-Herrscher gelten künftig offiziell für das ganze Reich
#  • politische_lage(): Übersicht für Diplomatie → Reiche (Reiche, Beziehungen mit Grund, Kriege, Meldungen)
#  • Aufräumen: Fehde Eisgrund–Brandenstein beigelegt, einseitiger Bund des Nebelmoors mit Kalkgrube,
#    alte Abspaltungsfeindschaft Kalkgrube–Moosherz, Bund Nebelmoor–Rabenfels offiziell
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '149_politik_stimmig.sql'
_p.clear()

# ── KI-Herrscher ──
patch('herrscher_handeln(text)', [
  ("  partner := (select r2.id from welt_reiche r2 where r2.id not in (p_reich, 'frei') and r2.aufgeloest is null and r2.sitz is not null\n",
   "  partner := (select r2.id from welt_reiche r2 where r2.id not in (p_reich, 'frei') and r2.aufgeloest is null and r2.sitz is not null\n"
   "     and coalesce(r2.herkunft, 'alt') not in ('spieler') and r2.gruender is null\n"
   "     and not exists (select 1 from reich_beziehungen rq where rq.aktiv and rq.a = least(p_reich, r2.id) and rq.b = greatest(p_reich, r2.id))\n"),
  ("     where r2.id not in (p_reich, 'frei') and r2.aufgeloest is null and reich_macht(p_reich) >= reich_macht(r2.id) * 0.9 order by random() limit 1);",
   "     where r2.id not in (p_reich, 'frei') and r2.aufgeloest is null and not reich_bez(p_reich, r2.id, 'buendnis') and r2.gruender is null and reich_macht(p_reich) >= reich_macht(r2.id) * 0.9 order by random() limit 1);"),
  (" schließen einen Bund');",
   " schließen einen Bund');\n"
   "    insert into reich_beziehungen (a, b, art, grund, aktiv, seit) select least(p_reich, partner), greatest(p_reich, partner), 'buendnis', hn || ' und ' || (select herrscher from welt_reiche where id = partner) || ' schließen einen Bund', true, now()\n"
   "      where not reich_bez(p_reich, partner, 'buendnis');"),
  ("' nicht mehr');",
   "' nicht mehr');\n"
   "    insert into reich_beziehungen (a, b, art, grund, aktiv, seit) select least(p_reich, partner), greatest(p_reich, partner), 'rivalitaet', hn || ' traut ' || krieg_reich_name(partner) || ' nicht mehr', true, now()\n"
   "      where not reich_bez(p_reich, partner, 'rivalitaet');"),
])

# ── Intrigen: keine Spielerreiche, Bündnisse halten ──
patch('politik_wendung()', [
  ("select * into ra from welt_reiche where id <> 'frei' and aufgeloest is null and sitz is not null order by random() limit 1;",
   "select * into ra from welt_reiche where id <> 'frei' and aufgeloest is null and sitz is not null and gruender is null order by random() limit 1;"),
  ("where r.id not in ('frei', ra.id) and r.aufgeloest is null and r.sitz is not null",
   "where r.id not in ('frei', ra.id) and r.aufgeloest is null and r.sitz is not null and r.gruender is null"),
  ("  if wart = 'bund' then\n",
   "  if wart = 'bund' and reich_bez(ra.id, rb.id, 'rivalitaet') then\n"
   "    ger := 'Feinde, die sich heimlich treffen? Vielleicht nur ein Waffenstillstand für den Winter.';\n"
   "  elsif wart = 'bund' then\n"),
  ("  elsif exists (select 1 from welt_beziehungen wb where wb.art = 'rivalitaet' and ((wb.a = ra.sitz",
   "  elsif reich_bez(ra.id, rb.id, 'buendnis') then\n"
   "    txt := txt || ' Doch der Bund zwischen ' || ra.name || ' und ' || rb.name || ' hält – die Gesandten reden die Sache klein.';\n"
   "  elsif exists (select 1 from welt_beziehungen wb where wb.art = 'rivalitaet' and ((wb.a = ra.sitz"),
])

# ── Kriegsausbruch aus Ortsstreit: nicht zwischen Verbündeten, nicht ungefragt mit Spielerreichen ──
patch('krieg_beginnen()', [
  ("   where w.art = 'rivalitaet' and oa.reich <> ob.reich and oa.reich <> 'frei' and ob.reich <> 'frei'\n",
   "   where w.art = 'rivalitaet' and oa.reich <> ob.reich and oa.reich <> 'frei' and ob.reich <> 'frei'\n"
   "     and not reich_bez(oa.reich, ob.reich, 'buendnis')\n"
   "     and (select gruender from welt_reiche where id = oa.reich) is null and (select gruender from welt_reiche where id = ob.reich) is null\n"),
])

# ── Übersicht ──
A(r"""
create or replace function public.politische_lage() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); meins text := reich_von(uid);
begin
  return json_build_object(
    'mein_reich', meins, 'mein_name', krieg_reich_name(meins),
    'reiche', (select coalesce(json_agg(json_build_object('id', w.id, 'name', w.name, 'herrscher', w.herrscher, 'farbe', w.farbe, 'sitz_name', ort_name(w.sitz),
        'macht', reich_macht(w.id), 'orte', (select count(*) from welt_orte o where o.reich = w.id and o.art <> 'sonder'),
        'spieler', w.gruender is not null,
        'wesen', case when w.gruender is null then herrscher_worte(herrscher_wesen(w.id)) end) order by reich_macht(w.id) desc), '[]'::json)
      from welt_reiche w where w.aufgeloest is null and w.id <> 'frei' and exists (select 1 from welt_orte where reich = w.id)),
    'beziehungen', (select coalesce(json_agg(x order by x.offiziell desc, x.art, x.seit), '[]'::json) from (
        select rb.a, rb.b, rb.art, rb.grund, rb.seit, krieg_reich_name(rb.gegen) gegen, true offiziell
          from reich_beziehungen rb join welt_reiche r1 on r1.id = rb.a and r1.aufgeloest is null join welt_reiche r2 on r2.id = rb.b and r2.aufgeloest is null
         where rb.aktiv
        union all
        select * from (select distinct on (least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), wb.art)
               least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), case wb.art when 'buendnis' then 'annaeherung' else 'spannung' end, wb.grund, wb.seit, null, false
          from welt_beziehungen wb join welt_orte oa on oa.id = wb.a join welt_orte ob on ob.id = wb.b
          join welt_reiche r1 on r1.id = oa.reich and r1.aufgeloest is null join welt_reiche r2 on r2.id = ob.reich and r2.aufgeloest is null
         where wb.art in ('buendnis', 'rivalitaet') and oa.reich <> ob.reich and 'frei' not in (oa.reich, ob.reich)
           and (oa.id in (r1.sitz, r2.sitz) or ob.id in (r1.sitz, r2.sitz))
           and not reich_bez(oa.reich, ob.reich, 'buendnis') and not reich_bez(oa.reich, ob.reich, 'rivalitaet')
         order by least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), wb.art, wb.seit desc) inf) x),
    'kriege', (select coalesce(json_agg(json_build_object('id', k.id, 'a', k.a_reich, 'b', k.b_reich,
        'a_mit', coalesce(k.a_mit, '{}'), 'b_mit', coalesce(k.b_mit, '{}'), 'grund', k.grund, 'ziel', k.ziel, 'ziel_ort', ort_name(k.ziel_ort),
        'siege_a', k.siege_a, 'siege_b', k.siege_b, 'schlachten', k.schlachten, 'beginn', k.beginn,
        'erklaert_von', (select character_name from profiles where id = k.erklaert_von),
        'seite', case when meins = k.a_reich or meins = any(coalesce(k.a_mit, '{}')) then 'a' when meins = k.b_reich or meins = any(coalesce(k.b_mit, '{}')) then 'b' end) order by k.beginn), '[]'::json)
      from welt_kriege k where k.status = 'aktiv'),
    'meldungen', (select coalesce(json_agg(json_build_object('art', t.art, 'titel', t.titel, 'text', t.text, 'geruecht', t.geruecht, 'at', t.at) order by t.at desc), '[]'::json)
      from (select * from welt_taten where art in ('krieg', 'frieden', 'buendnis', 'intrige', 'herrscher', 'reich', 'aufstand') and at > now() - interval '21 days' order by at desc limit 30) t));
end $$;
revoke execute on function public.politische_lage() from public, anon;
grant execute on function public.politische_lage() to authenticated;
""")

# ── Aufräumen der Widersprüche ──
A(r"""
-- Eisgrund–Brandenstein: Rabenfels und Ostmark sind verbündet, der Streit wird beigelegt
update welt_beziehungen set art = 'buendnis', grund = 'Versöhnt: Markgräfin Ysolde ließ Wein nach Eisgrund bringen – der Bund gegen Moosherz hält'
 where id = 142 and art = 'rivalitaet' and not exists (select 1 from welt_beziehungen x where x.a = 'eisgrund' and x.b = 'brandenstein' and x.art = 'buendnis');
update welt_ereignisse set erledigt = true where id = 11794 and not erledigt;
insert into welt_ereignisse (ort, ziel, art, text, von, bis)
  select 'eisgrund', 'brandenstein', 'frieden', 'Der Streit zwischen Eisgrund und Brandenstein ist beigelegt. Graf Wulfhard und Markgräfin Ysolde haben sich ausgesprochen – ihr Bund gegen Moosherz hält.', now(), now() + interval '1 day'
   where not exists (select 1 from welt_ereignisse where art = 'frieden' and ort = 'eisgrund' and ziel = 'brandenstein');
update herrscher_taten set text = text || ' Wenige Tage später ließ Markgräfin Ysolde Wein nach Eisgrund bringen; der Streit ist beigelegt, der Bund gegen Moosherz hält.'
 where id = 12 and text not like '%beigelegt%';
update welt_taten set text = text || ' Wenige Tage später ließ Markgräfin Ysolde Wein nach Eisgrund bringen; der Streit ist beigelegt, der Bund gegen Moosherz hält.',
       geruecht = 'Man sagt, Wulfhard habe nur sein Silber teurer verkaufen wollen.'
 where id = 153 and text not like '%beigelegt%';

-- Kalkgrube–Moosherz: die alte Abspaltungsfeindschaft passt nicht mehr, der Bund der welligen Geselligen ist mit der Krone verbündet
update welt_beziehungen set art = 'buendnis', grund = 'Kalkgrube steht wieder zur Krone – der Bund der welligen Geselligen ist mit Moosherz verbündet'
 where id = 134 and art = 'rivalitaet' and not exists (select 1 from welt_beziehungen x where x.a = 'kalkgrube' and x.b = 'moosherz' and x.art = 'buendnis');

-- Nebelmoor–Kalkgrube: ein Bund mit einem Spielerreich braucht dessen Zustimmung; es bleibt beim Handel
update welt_beziehungen set art = 'handel', grund = 'Gesandte der Alten vom Moor bringen Torf und Kräuter – einen Bund hat Kalkgrube nie besiegelt'
 where id = 154 and art = 'buendnis' and not exists (select 1 from welt_beziehungen x where x.a = 'unkenpfuhl' and x.b = 'kalkgrube' and x.art = 'handel');
update herrscher_taten set art = 'gesandte', text = 'Gesandte der Alten vom Moor kamen nach Kalkgrube und boten einen Bund an. Ohne Antwort des Bundes der welligen Geselligen blieb es beim Handel mit Torf und Kräutern.'
 where id = 16 and art = 'buendnis';
update welt_taten set titel = 'Gesandte aus dem Moor in Kalkgrube', text = 'Gesandte der Alten vom Moor kamen nach Kalkgrube und boten einen Bund an. Ohne Antwort des Bundes der welligen Geselligen blieb es beim Handel mit Torf und Kräutern.',
       geruecht = 'Was will die Alte vom Moor wirklich – Freunde gegen Moosherz?'
 where id = 166;

-- Salzbund–Kalkgrube: das Misstrauen bekommt seinen Grund (der Salzbund ist mit der Ostmark verbündet)
update welt_beziehungen set grund = 'Der Rat der Reeder misstraut dem neuen Bund in Kalkgrube – er fürchtet um den Handel mit der Ostmark'
 where id = 144 and art = 'rivalitaet';
update herrscher_taten set text = 'Der Rat der Reeder weist die Gesandten von Bund der welligen Geselligen ab. Der Salzbund handelt mit der Ostmark und fürchtet, in deren Streit mit Moosherz hineingezogen zu werden.'
 where id = 13 and text like '%alten Schulden%';
update welt_taten set text = 'Der Rat der Reeder weist die Gesandten von Bund der welligen Geselligen ab. Der Salzbund handelt mit der Ostmark und fürchtet, in deren Streit mit Moosherz hineingezogen zu werden.'
 where id = 155 and text like '%alten Schulden%';

-- Nebelmoor–Rabenfels: der verkündete Bund gilt offiziell für beide Reiche
insert into reich_beziehungen (a, b, art, grund, gegen, aktiv, seit)
  select 'nebelmoor', 'rabenfels', 'buendnis', 'Die Alte vom Moor und Graf Wulfhard der Graue schließen einen Bund', 'moosherz', true, (select seit from welt_beziehungen where id = 137)
   where not reich_bez('nebelmoor', 'rabenfels', 'buendnis');
""")

OUT.write_text('\n'.join(_p))
print('149', len('\n'.join(_p)))
