-- 155: Der Bund der welligen Geselligen heißt jetzt „Wellige Gesellen“ (Name und Kurzname).
--  Bestehende Texte (Chronik, Hinweise, Schlachten, Handlungsfäden) werden mit umbenannt,
--  damit im Spiel nirgends mehr der alte Name steht. Versendete Push-Nachrichten,
--  Messungen und Einladungs-Protokolle bleiben, wie sie sind.

create or replace function wg_umbenennen(t text) returns text language sql immutable as $f$
  select replace(replace(replace(replace(replace(replace(replace(t,
    'Ohne Antwort des Bundes der welligen Geselligen', 'Ohne Antwort der Welligen Gesellen'),
    'aus dem Bund der welligen Geselligen', 'von den Welligen Gesellen'),
    'Der Bund der welligen Geselligen hatte', 'Die Welligen Gesellen hatten'),
    'der Bund der welligen Geselligen ist', 'die Welligen Gesellen sind'),
    'Bund der welligen Geselligen', 'Wellige Gesellen'),
    'Wellige Geselligen', 'Wellige Gesellen'),
    'welligen Geselligen', 'Welligen Gesellen')
$f$;

update welt_reiche set name = 'Wellige Gesellen', kurz = 'Wellige Gesellen' where id = 'r_f2c706b2';

update welt_taten set titel = wg_umbenennen(titel), text = wg_umbenennen(text)
  where titel ilike '%Geselligen%' or text ilike '%Geselligen%';
update herrscher_taten set text = wg_umbenennen(text) where text ilike '%Geselligen%';
update welt_beziehungen set grund = wg_umbenennen(grund) where grund ilike '%Geselligen%';
update welt_ereignisse set text = wg_umbenennen(text) where text ilike '%Geselligen%';
update welt_marken set text = wg_umbenennen(text) where text ilike '%Geselligen%';
update welt_herrscher_hist set grund = wg_umbenennen(grund) where grund ilike '%Geselligen%';
update ansehen_log set grund = wg_umbenennen(grund) where grund ilike '%Geselligen%';
update hinweise set titel = wg_umbenennen(titel), text = wg_umbenennen(text)
  where titel ilike '%Geselligen%' or text ilike '%Geselligen%';
update schlachten set a_name = wg_umbenennen(a_name), v_name = wg_umbenennen(v_name),
  grund = wg_umbenennen(grund), ergebnis = wg_umbenennen(ergebnis::text)::jsonb
  where a_name ilike '%Geselligen%' or v_name ilike '%Geselligen%' or grund ilike '%Geselligen%' or ergebnis::text ilike '%Geselligen%';
update politik_faeden set ph = wg_umbenennen(ph::text)::jsonb where ph::text ilike '%Geselligen%';
