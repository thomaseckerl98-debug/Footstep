-- 054: Weiler, Sonderorte, Quest-Orte, Rangliste mit Wochenvergleich (erzeugt von tools/m054.py)
-- Neuer Orts-Typ „sonder“ (mit Zustimmung von Tommi, 29.11.): nur die Typ-Prüfung wird erweitert, keine Daten betroffen
alter table public.welt_orte drop constraint if exists welt_orte_art_check;
alter table public.welt_orte add constraint welt_orte_art_check check (art = any (array['dorf', 'stadt', 'grossstadt', 'burg', 'kloster', 'sonder']));
insert into public.welt_orte (id, name, art, reich, x, y, stil, spezial, haeuser, mauer, tuerme, einwohner, wohlstand, text, existenz) values
('lauterquell', 'Lauterquell', 'dorf', 'frei', 2860, 170, 'schiefer', array['weiler', 'salz']::text[], 4, 0, 0, 28, 45, 'Ein paar Steinhäuser jenseits des Weißen Passes, um eine Quelle, die nie zufriert. Hier holt man Salz und Neuigkeiten aus dem Norden.', 'Wer über den Pass kommt, rastet hier.'),
('birkenrode', 'Birkenrode', 'dorf', 'rabenfels', 900, 640, 'holz', array['weiler', 'harz', 'holz']::text[], 4, 0, 0, 26, 45, 'Eine Rodung zwischen Birken, kaum mehr als vier Höfe. Man lebt von Harz, Pilzen und Brennholz.', 'Holz und Harz für Rabenfels.'),
('reusenwinkel', 'Reusenwinkel', 'dorf', 'salzbund', 1242, 2725, 'ziegelrot', array['weiler', 'fischer']::text[], 5, 0, 0, 32, 45, 'Fischerkaten am Strand, Reusen zum Trocknen auf Pfählen. Wer ein Boot braucht, fragt hier.', 'Fisch für Moosherz, Boote für alle.'),
('wacholderhof', 'Wacholderhof', 'dorf', 'moosherz', 2800, 2420, 'stroh', array['weiler', 'schafe']::text[], 4, 0, 0, 24, 45, 'Schäfer mitten in der Ginsterheide. Ihre Wolle ist die beste im Moosland, ihre Hunde die klügsten.', 'Wolle und Lämmer.'),
('hirtenrast', 'Hirtenrast', 'dorf', 'moosherz', 1100, 2200, 'stroh', array['weiler', 'kuehe', 'weide']::text[], 4, 0, 0, 25, 45, 'Ein Weiler in den Brachhügeln, wo die Hirten im Sommer ihre Herden zusammenführen.', 'Käse und Ziegen.'),
('binsenhain', 'Binsenhain', 'dorf', 'nebelmoor', 3365, 2471, 'schilf', array['weiler', 'stelzen', 'kraeuter']::text[], 4, 0, 0, 22, 45, 'Hütten auf Stelzen am Rand des Nebelmoors. Die Leute flechten Körbe aus Binsen und reden nicht viel.', 'Körbe, Torf und Moorkräuter.'),
('einsiedelei', 'Einsiedlerklause', 'sonder', 'frei', 2850, 1000, 'holz', array['klause']::text[], 1, 0, 0, 1, 45, 'Tief im Moderwald lebt ein alter Einsiedler in einer Klause aus Stein und Moos. Man sagt, er habe einst Ritter ausgebildet.', 'Wer bescheiden fragt, lernt hier mehr als in einem Jahr.'),
('kreuzweg', 'Kreuzweg-Markt', 'sonder', 'frei', 2150, 1850, 'stroh', array['markt', 'markt']::text[], 2, 0, 0, 8, 45, 'Wo sich die Wege von Furtenau, Hollerbrück und Goldacker kreuzen, stehen jede Woche andere Händler mit ihren Karren.', 'Hier tauscht man, was man übrig hat.'),
('koehlerei', 'Köhlerei im Ostforst', 'sonder', 'ostmark', 3800, 700, 'holz', array['koehlerei', 'kohle', 'holz']::text[], 2, 0, 0, 6, 45, 'Rauchende Meiler unter alten Eichen. Die Köhler suchen immer zupackende Hände.', 'Holzkohle für die Schmieden von Brandenstein.'),
('steinbruch', 'Steinbruch am Graukamm', 'sonder', 'rabenfels', 1543, 485, 'schiefer', array['steinbruch', 'steinbruch']::text[], 1, 0, 0, 6, 45, 'Ein offener Bruch am Fuß des Graukamms. Wer mit anpackt, darf Steine mitnehmen.', 'Bausteine für Eisgrund und Rabenfels.'),
('hexenkate', 'Hexenkate', 'sonder', 'frei', 3376, 2614, 'schilf', array['hexe']::text[], 1, 0, 0, 1, 45, 'Eine schiefe Kate im Nebelmoor, über der Tür hängen Knochen und getrocknete Kräuter. Die Moorhexe braut, was man ihr bezahlt.', 'Ihre Tränke wirken – fast immer.'),
('wachtturm', 'Alter Wachtturm', 'sonder', 'frei', 3250, 2100, 'schiefer', array['turm']::text[], 0, 0, 1, 0, 45, 'Ein halb verfallener Turm aus der Zeit der alten Burgherren. Von oben sieht man bis zum Ostkamm.', 'Wer hier Ausschau hält, sieht Heere kommen.'),
('faehrhaus', 'Fährhaus', 'sonder', 'moosherz', 1535, 2830, 'ziegel', array['faehre', 'hafen']::text[], 1, 0, 0, 3, 45, 'An der Mündung des Silberlaufs wartet der Fährmann mit seinem breiten Boot.', 'Überfahrten zu allen Orten an der Küste.'),
('leuchtturm', 'Leuchtturm am Kap', 'sonder', 'salzbund', 356, 2013, 'ziegelrot', array['leuchtturm', 'leuchtturm']::text[], 1, 0, 0, 2, 45, 'Ein weiß-roter Turm auf einer Klippe. Die Leuchtturmwärterin kennt jedes Boot und nimmt Reisende mit.', 'Überfahrten entlang der Küste.'),
('huegelgrab', 'Hügelgrab', 'sonder', 'frei', 1745, 1300, 'stroh', array['grab']::text[], 0, 0, 0, 0, 45, 'Ein grasbewachsener Hügel mit einem Eingang aus Steinplatten. Die Alten sagen, hier liegt ein König aus der Zeit vor dem Moos.', 'Man geht nicht gern allein hinein.'),
('steinkreis', 'Steinkreis', 'sonder', 'frei', 2620, 1150, 'stroh', array['steinkreis']::text[], 0, 0, 0, 0, 45, 'Zwölf graue Steine auf einer Kuppe, einer davon umgestürzt. Bei Nebel summen sie.', 'Ein alter Ort. Niemand weiß, wer die Steine gesetzt hat.'),
('erlenbruch', 'Erlenbruch', 'sonder', 'frei', 2140, 1360, 'holz', array['bruch']::text[], 0, 0, 0, 0, 45, 'Ein nasser Erlenwald am Rotbach, wo die Moderlinge hausen.', 'Hier stinkt es nach Fäulnis.'),
('beerenhang', 'Beerenhang', 'sonder', 'frei', 2826, 1144, 'holz', array['beeren']::text[], 0, 0, 0, 0, 45, 'Ein sonniger Hang voller Brombeeren am Rand des Moderwalds. Im Spätsommer kommen Mensch und Bär hierher.', 'Die süßesten Beeren weit und breit.'),
('pilzlichtung', 'Pilzlichtung', 'sonder', 'frei', 1000, 1300, 'holz', array['pilze']::text[], 0, 0, 0, 0, 45, 'Eine runde Lichtung im Grünhag, auf der die Pilze in Kreisen wachsen.', 'Man sagt, hier tanzen nachts die Irrlichter.'),
('hochalm', 'Hochalm', 'sonder', 'frei', 2400, 520, 'holz', array['alm']::text[], 1, 0, 0, 0, 45, 'Eine Alm unter dem Graukamm mit einer Sennhütte. Im Sommer weiden hier Kühe, im Winter Wölfe.', 'Gute Weide – wenn das Rudel nicht da ist.'),
('felsueberhang', 'Felsüberhang', 'sonder', 'frei', 3425, 1000, 'schiefer', array['fels']::text[], 0, 0, 0, 0, 45, 'Ein mächtiger Felsüberhang am Ostkamm. An der Wand darunter sind uralte Bilder: Jäger, Hirsche, ein großes Auge.', 'Wer hat das gemalt?'),
('wrack', 'Wrack an der Biegung', 'sonder', 'frei', 1880, 1860, 'holz', array['wrack']::text[], 0, 0, 0, 0, 45, 'Ein gestrandeter Lastkahn in einer Biegung des Silberlaufs, halb im Schlamm versunken.', 'Was hatte er geladen?'),
('ruine_hang', 'Ruine am Hang', 'sonder', 'frei', 1420, 2240, 'stroh', array['ruine']::text[], 0, 0, 0, 0, 45, 'Die Mauerreste eines alten Gehöfts am Hang der Brachhügel.', 'Hier hat einmal jemand gewohnt. Was ist passiert?'),
('hohler_baum', 'Der hohle Baum', 'sonder', 'frei', 841, 1841, 'holz', array['baum']::text[], 0, 0, 0, 0, 45, 'Eine uralte Eiche im Grünhag, so hohl, dass man darin stehen kann.', 'Kinder erzählen, darin wohne ein Kobold.'),
('hohlweg', 'Hohlweg', 'sonder', 'frei', 1640, 1900, 'stroh', array['hohlweg']::text[], 0, 0, 0, 0, 45, 'Ein tief eingeschnittener Weg zwischen Butterau und Moosherz. Gut für Räuber, schlecht für Reisende.', 'Hier wurden schon viele Karren überfallen.'),
('muehle', 'Alte Mühle am Mühlbach', 'sonder', 'moosherz', 2280, 1720, 'stroh', array['muehle', 'muehle']::text[], 1, 0, 0, 4, 45, 'Die Wassermühle am Mühlbach mit ihrem Damm. Der Müller kennt jeden Klatsch im Hügelland.', 'Mehl für Hollerbrück und Seewinkel.'),
('steg', 'Steg am Klarbach', 'sonder', 'frei', 2240, 990, 'holz', array['steg']::text[], 0, 0, 0, 0, 45, 'Ein schmaler Holzsteg über den Klarbach. Manchmal steht jemand dort und verlangt Zoll.', 'Der kürzeste Weg nach Norden.'),
('grenzstein', 'Alter Grenzstein', 'sonder', 'frei', 1640, 1520, 'stroh', array['grenzstein']::text[], 0, 0, 0, 0, 45, 'Ein bemooster Stein mit zwei Wappen – Moosherz und Rabenfels. Um ihn wird seit Generationen gestritten.', 'Wer ihn versetzt, verschiebt eine Grenze.'),
('erzklamm', 'Erzklamm', 'sonder', 'frei', 2330, 1090, 'schiefer', array['klamm']::text[], 0, 0, 0, 0, 45, 'Eine enge Schlucht mit Erzadern im Fels. Wer hindurch will, muss am Zollposten vorbei.', 'Der einzige Weg zu den alten Stollen.'),
('alte_mine', 'Verlassene Mine', 'sonder', 'frei', 1060, 760, 'schiefer', array['mine', 'mine']::text[], 0, 0, 0, 0, 45, 'Ein vernagelter Stolleneingang in den Rabenhöhen. Seit dem Einsturz geht keiner mehr hinein.', 'Drinnen soll noch Silber liegen.'),
('weisser_pass', 'Weißer Pass', 'sonder', 'frei', 2871, 417, 'schiefer', array['pass']::text[], 1, 0, 0, 0, 45, 'Der höchste Übergang über den Graukamm, fast immer verschneit. Auf halber Höhe steht eine Schutzhütte.', 'Wer im Winter hinübergeht, braucht Mut und Glück.'),
('adelheidsburg', 'Adelheids Burg', 'sonder', 'frei', 3150, 540, 'schiefer', array['burgruine']::text[], 0, 0, 1, 0, 45, 'Eine Burgruine mit drei Türmen im Norden. Hier herrschte einst die Herrin Adelheid über das ganze Tal.', 'In der Gruft soll noch ihre Urkunde liegen.'),
('ostkammpass', 'Pass am Ostkamm', 'sonder', 'frei', 3361, 1227, 'schiefer', array['pass']::text[], 0, 0, 0, 0, 45, 'Ein steiniger Pass über den Ostkamm, bewacht von alten Wachtfeuern.', 'Wer ihn hält, hält den Osten.'),
('kapelle', 'Versunkene Kapelle', 'sonder', 'frei', 2687, 1401, 'ziegel', array['kapelle']::text[], 0, 0, 0, 0, 45, 'Am Ufer des Spiegelsees ragt ein Kapellendach aus dem Wasser. Bei ruhigem Wetter hört man die Glocke.', 'Das alte Dorf liegt unter dem See.')
on conflict (id) do nothing;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('huegelgrab'::text)) where id = 'e_huegelgrab' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('steinkreis'::text)) where id = 'e_steinkreis' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('erlenbruch'::text)) where id = 'e_moder' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('beerenhang'::text)) where id = 'e_beeren' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('pilzlichtung'::text)) where id = 'e_pilze' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('hochalm'::text)) where id = 'e_rudel' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('felsueberhang'::text)) where id = 'e_felsbilder' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('wrack'::text)) where id = 'e_wrack' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('ruine_hang'::text)) where id = 'e_ruine' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('hohler_baum'::text)) where id = 'e_baum' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('hohlweg'::text)) where id = 'e_wegelagerer' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('hohlweg'::text)) where id = 'b_hohlweg' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('muehle'::text)) where id = 'b_brief' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('muehle'::text)) where id = 'b_damm' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('muehle'::text)) where id = 'b_m_bach' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('steg'::text)) where id = 'b_zoll' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('grenzstein'::text)) where id = 'b_grenzstein' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('erzklamm'::text)) where id = 'g_klamm' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('alte_mine'::text)) where id = 'mine' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('alte_mine'::text)) where id = 'lene' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('alte_mine'::text)) where id = 'ki_15' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('weisser_pass'::text)) where id = 'b_s_pass' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('adelheidsburg'::text)) where id = 'b_s_burg' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('ostkammpass'::text)) where id = 'b_s_armbrust' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('ostkammpass'::text)) where id = 'g_ostkamm' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('kapelle'::text)) where id = 'b_m_glocke' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('hexenkate'::text)) where id = 'g_moor' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('furtenau'::text)) where id = 'b_m_fest' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('furtenau'::text)) where id = 'o_furtenau' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('hollerbrueck'::text)) where id = 'o_hollerbrueck' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('moosherz'::text)) where id = 'o_moosherz' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('rabenfels'::text)) where id = 'o_rabenfels' and def->>'ziel' is null;
update public.quest_templates set def = jsonb_set(def, '{zielort}', to_jsonb('rabenfels'::text)) where id = 'w_nacht_der_raben' and def->>'ziel' is null;

-- Quest-Ziel: fester Questort, sonst ein passender Landpunkt
create or replace function public.q_ziel(p_run bigint, p_ax numeric, p_ay numeric) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare v_art text := q_art(p_run); seed numeric := ((p_run * 2654435761) % 10007) / 10007.0; v_schnee boolean; n int; z record; zo text;
begin
  zo := (select t.def->>'zielort' from quest_runs r join quest_templates t on t.id = r.quest_id where r.id = p_run);
  if zo is not null then select x, y into z from welt_orte where id = zo; if z.x is not null then return jsonb_build_object('x', z.x + 14, 'y', z.y + 18); end if; end if;
  v_schnee := v_art = 'berg' and exists (select 1 from quest_runs r join quest_templates t on t.id = r.quest_id where r.id = p_run and (t.titel ~* 'wei(ß|ss)|schnee|eis' or t.def::text ~* 'schnee'));
  select count(*) into n from welt_gegend g where g.art = v_art and (not v_schnee or g.schnee) and sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) between 300 and 1900;
  if n = 0 then v_schnee := false; select count(*) into n from welt_gegend g where g.art = v_art and sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) between 300 and 1900; end if;
  if n > 0 then
    select g.x, g.y into z from welt_gegend g where g.art = v_art and (not v_schnee or g.schnee) and sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) between 300 and 1900
      order by sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) offset floor(seed * least(8, n))::int limit 1;
  else
    select g.x, g.y into z from welt_gegend g where g.art = v_art order by sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) limit 1;
  end if;
  if z.x is null then return null; end if;
  return jsonb_build_object('x', z.x, 'y', z.y);
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_spieler(uuid,text,boolean)'::regprocedure);
  if position($n0$declare q record; t numeric; d numeric; de numeric; hx jsonb; zp jsonb; tot numeric; prog numeric; st timestamptz;$n0$ in d) = 0 then
    if position($o0$declare q record; t numeric; d numeric; de numeric; hx jsonb;$o0$ in d) = 0 then raise exception 'Patch welt_spieler(uuid,text,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare q record; t numeric; d numeric; de numeric; hx jsonb;$o0$, $n0$declare q record; t numeric; d numeric; de numeric; hx jsonb; zp jsonb; tot numeric; prog numeric; st timestamptz;$n0$);
  end if;
  if position($n1$  if not (q.warte_bis is not null and q.warte_bis > now() and q.flags ? 'pos_von') and coalesce(q.ort, 'dorf') <> 'dorf' and not q.daheim then
    zp := q_pos(q.id, 100000);
    if zp is not null then
      tot := greatest(3, sqrt(power((zp->>'x')::numeric - (hx->>'x')::numeric, 2) + power((zp->>'y')::numeric - (hx->>'y')::numeric, 2)) * 240 / 4000.0);
      st := (select started_at from quest_runs where id = q.id);
      prog := least(1, greatest(de / tot, coalesce(extract(epoch from (now() - st)) / 60.0, tot) / tot));
      return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort,
        'unterwegs', json_build_object('von_pos', hx, 'nach_pos', zp, 'ab', now() - make_interval(secs => prog * tot * 60), 'bis', now() + make_interval(secs => (1 - prog) * tot * 60),
          'titel', q.titel, 'art', q.art, 'ziel_art', coalesce(q.ort, 'wald'), 'ziel_ort', q.ziel, 'daheim', false, 't', round(prog, 3),
          'pos', json_build_object('x', round((hx->>'x')::numeric + ((zp->>'x')::numeric - (hx->>'x')::numeric) * prog), 'y', round((hx->>'y')::numeric + ((zp->>'y')::numeric - (hx->>'y')::numeric) * prog)),
          'minuten_weg', round(prog * tot), 'reist', prog < 1));
    end if;
  end if;
  return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort,
    'unterwegs', json_build_object('von_pos',$n1$ in d) = 0 then
    if position($o1$  return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort,
    'unterwegs', json_build_object('von_pos',$o1$ in d) = 0 then raise exception 'Patch welt_spieler(uuid,text,boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort,
    'unterwegs', json_build_object('von_pos',$o1$, $n1$  if not (q.warte_bis is not null and q.warte_bis > now() and q.flags ? 'pos_von') and coalesce(q.ort, 'dorf') <> 'dorf' and not q.daheim then
    zp := q_pos(q.id, 100000);
    if zp is not null then
      tot := greatest(3, sqrt(power((zp->>'x')::numeric - (hx->>'x')::numeric, 2) + power((zp->>'y')::numeric - (hx->>'y')::numeric, 2)) * 240 / 4000.0);
      st := (select started_at from quest_runs where id = q.id);
      prog := least(1, greatest(de / tot, coalesce(extract(epoch from (now() - st)) / 60.0, tot) / tot));
      return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort,
        'unterwegs', json_build_object('von_pos', hx, 'nach_pos', zp, 'ab', now() - make_interval(secs => prog * tot * 60), 'bis', now() + make_interval(secs => (1 - prog) * tot * 60),
          'titel', q.titel, 'art', q.art, 'ziel_art', coalesce(q.ort, 'wald'), 'ziel_ort', q.ziel, 'daheim', false, 't', round(prog, 3),
          'pos', json_build_object('x', round((hx->>'x')::numeric + ((zp->>'x')::numeric - (hx->>'x')::numeric) * prog), 'y', round((hx->>'y')::numeric + ((zp->>'y')::numeric - (hx->>'y')::numeric) * prog)),
          'minuten_weg', round(prog * tot), 'reist', prog < 1));
    end if;
  end if;
  return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort,
    'unterwegs', json_build_object('von_pos',$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_tick()'::regprocedure);
  if position($n0$  for o in select * from welt_orte where village_id is null and art <> 'sonder' loop$n0$ in d) = 0 then
    if position($o0$  for o in select * from welt_orte where village_id is null loop$o0$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  for o in select * from welt_orte where village_id is null loop$o0$, $n0$  for o in select * from welt_orte where village_id is null and art <> 'sonder' loop$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dipl_orte()'::regprocedure);
  if position($n0$from welt_orte o where o.id <> heim and o.art <> 'sonder')$n0$ in d) = 0 then
    if position($o0$from welt_orte o where o.id <> heim)$o0$ in d) = 0 then raise exception 'Patch dipl_orte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from welt_orte o where o.id <> heim)$o0$, $n0$from welt_orte o where o.id <> heim and o.art <> 'sonder')$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.handel_anfragen(text)'::regprocedure);
  if position($n0$  if o.id is null or o.id = heim or o.art = 'sonder' then raise exception 'Mit diesem Ort geht das nicht.'; end if;$n0$ in d) = 0 then
    if position($o0$  if o.id is null or o.id = heim then raise exception 'Mit diesem Ort geht das nicht.'; end if;$o0$ in d) = 0 then raise exception 'Patch handel_anfragen(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if o.id is null or o.id = heim then raise exception 'Mit diesem Ort geht das nicht.'; end if;$o0$, $n0$  if o.id is null or o.id = heim or o.art = 'sonder' then raise exception 'Mit diesem Ort geht das nicht.'; end if;$n0$);
  end if;
  execute d;
end $p$;


-- ───────────── Rangliste: Auf- und Abstieg seit letzter Woche ─────────────
create table if not exists public.rang_verlauf (tag date not null, ort text not null references public.welt_orte(id), rang int not null, primary key (tag, ort));
alter table public.rang_verlauf enable row level security;
do $c$ begin if not exists (select 1 from pg_policies where tablename = 'rang_verlauf' and policyname = 'rang_verlauf_lesen') then create policy rang_verlauf_lesen on public.rang_verlauf for select to authenticated using (true); end if; end $c$;

create or replace function public.dorf_rangliste() returns json language sql stable security definer set search_path = public as $$
  with rs as (select id, greatest(dorf_staerke(id), 0.1) s from welt_orte where art <> 'sonder'),
       ex as (select a.id, coalesce(sum(power(a.s, 1.5) / (power(a.s, 1.5) + power(b.s, 1.5))), 0) / greatest(1, (select count(*) - 1 from rs)) e
              from rs a left join rs b on b.id <> a.id group by a.id),
       vt as (select coalesce((select max(tag) from rang_verlauf where tag <= current_date - 7), (select min(tag) from rang_verlauf where tag < current_date)) tag),
       y as (select o.id, o.name, o.art, r.name reich, r.farbe, ex.e,
                    (select string_agg(pp.character_name, ', ') from profiles pp where o.village_id is not null and pp.id in (select dorf_spieler(o.village_id))) spieler,
                    (select character_name from profiles where id = o.herr) herr,
                    row_number() over (order by ex.e desc, o.id) rang
             from ex join welt_orte o on o.id = ex.id left join welt_reiche r on r.id = o.reich)
  select coalesce(json_agg(json_build_object('rang', y.rang, 'id', y.id, 'name', y.name, 'art', y.art, 'reich', y.reich, 'farbe', y.farbe, 'ich', y.id = heim_ort(auth.uid()),
      'spieler', y.spieler, 'herr', y.herr, 'vorher', rv.rang, 'seit', vt.tag) order by y.rang), '[]'::json)
  from y cross join vt left join rang_verlauf rv on rv.ort = y.id and rv.tag = vt.tag;
$$;
create or replace function public.rang_schnappschuss() returns void language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from rang_verlauf where tag = current_date) then return; end if;
  insert into rang_verlauf (tag, ort, rang) select current_date, e->>'id', (e->>'rang')::int from json_array_elements(dorf_rangliste()) e on conflict do nothing;
end $$;
select public.rang_schnappschuss();

-- ───────────── Sonderorte: einmal pro Woche eine Aktion ─────────────
alter table public.profiles add column if not exists kampf_trank jsonb;
alter table public.profiles add column if not exists ausblick_bis timestamptz;
create table if not exists public.sonder_nutzung (id bigserial primary key, player_id uuid not null references public.profiles(id) on delete cascade, ort text not null references public.welt_orte(id), wahl text, at timestamptz not null default now());
create index if not exists sonder_nutzung_idx on public.sonder_nutzung (player_id, ort, at desc);
alter table public.sonder_nutzung enable row level security;

create or replace function public.sonder_zufall(p_s text) returns numeric language sql immutable as $$ select ((hashtext(p_s) & 2147483647) % 10000) / 10000.0; $$;
-- Wochenangebote am Markt: fair um den Warenwert, mal günstiger, mal teurer
create or replace function public.markt_angebote(p_ort text) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare w text := to_char(now() at time zone 'Europe/Berlin', 'IYYY-IW'); res text[] := array['nahrung', 'holz', 'stein', 'waren']; o jsonb := '[]'; i int; g text; b text; ga int; ba int; f numeric;
begin
  for i in 0..2 loop
    g := res[1 + floor(sonder_zufall(p_ort || w || 'g' || i) * 4)::int];
    b := res[1 + floor(sonder_zufall(p_ort || w || 'b' || i) * 4)::int];
    if b = g then b := res[1 + (array_position(res, g) % 4)]; end if;
    ga := 12 + floor(sonder_zufall(p_ort || w || 'a' || i) * 4)::int * 5;
    f := 0.85 + sonder_zufall(p_ort || w || 'f' || i) * 0.4;
    ba := greatest(1, round(ga * handel_wert(g) / handel_wert(b) * f));
    o := o || jsonb_build_object('id', i::text, 'gib', g, 'gib_menge', ga, 'bekomm', b, 'bekomm_menge', ba,
      'titel', ga || ' ' || eco_res_name(g) || ' gegen ' || ba || ' ' || eco_res_name(b), 'gut', f >= 1.05);
  end loop;
  return o;
end $$;
create or replace function public.kueste_orte() returns text[] language sql immutable as $$
  select array['moewenkap', 'v71', 'salzwacht', 'tangfurt', 'reusenwinkel', 'faehrhaus', 'leuchtturm'];
$$;

create or replace function public.sonder_info(p_ort text) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); o welt_orte; typ text; l json; hier boolean; letzt timestamptz; akt jsonb := '[]';
begin
  select * into o from welt_orte where id = p_ort; if o.id is null or o.art <> 'sonder' then return null; end if;
  typ := o.spezial[1]; l := spieler_lage(uid); hier := l->>'zustand' = 'ort' and l->>'ort' = p_ort;
  select max(at) into letzt from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - interval '7 days';
  akt := case typ
    when 'klause' then (select jsonb_agg(jsonb_build_object('id', f, 'titel', 'Lernen: ' || f)) from unnest(array['anpacken', 'flink', 'spuren', 'heilkunde', 'ueberreden', 'einschuechtern', 'beruhigen', 'feilschen', 'menschenkenntnis', 'altes_wissen', 'kampf']) f)
    when 'markt' then markt_angebote(p_ort)
    when 'koehlerei' then jsonb_build_array(jsonb_build_object('id', 'arbeit', 'titel', 'Bei den Meilern mitarbeiten', 'text', '+18 Holz und +4 Waren für dein Dorf'))
    when 'steinbruch' then jsonb_build_array(jsonb_build_object('id', 'arbeit', 'titel', 'Steine brechen', 'text', '+25 Stein für dein Dorf'))
    when 'hexe' then jsonb_build_array(
        jsonb_build_object('id', 'wut', 'titel', 'Wuttrank', 'text', 'Nächster Kampf: +20 % Schaden. Kostet 12 Vorräte.'),
        jsonb_build_object('id', 'eiche', 'titel', 'Eichentrank', 'text', 'Nächster Kampf: +40 Leben. Kostet 12 Vorräte.'),
        jsonb_build_object('id', 'wind', 'titel', 'Windtrank', 'text', 'Nächster Kampf: schneller laufen und angreifen. Kostet 12 Vorräte.'))
    when 'turm' then jsonb_build_array(jsonb_build_object('id', 'ausblick', 'titel', 'Ausschau halten', 'text', 'Du siehst Heere und Schlachten in der Umgebung. Wird dein Dorf in den nächsten 7 Tagen angegriffen, seid ihr gewarnt (+4).'))
    when 'faehre' then (select jsonb_agg(jsonb_build_object('id', k.id, 'titel', 'Überfahrt nach ' || k.name, 'text', 'etwa ' || greatest(5, reise_minuten(p_ort, k.id) / 3) || ' Min. statt ' || reise_minuten(p_ort, k.id)) order by reise_minuten(p_ort, k.id)) from welt_orte k where k.id = any(kueste_orte()) and k.id <> p_ort)
    when 'leuchtturm' then (select jsonb_agg(jsonb_build_object('id', k.id, 'titel', 'Überfahrt nach ' || k.name, 'text', 'etwa ' || greatest(5, reise_minuten(p_ort, k.id) / 3) || ' Min. statt ' || reise_minuten(p_ort, k.id)) order by reise_minuten(p_ort, k.id)) from welt_orte k where k.id = any(kueste_orte()) and k.id <> p_ort)
    else '[]'::jsonb end;
  return json_build_object('typ', typ, 'hier', hier, 'aktionen', coalesce(akt, '[]'::jsonb), 'frei_ab', case when letzt is not null then letzt + interval '7 days' end);
end $$;

create or replace function public.sonder_aktion(p_ort text, p_wahl text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); o welt_orte; typ text; l json; v bigint; e village_eco; txt text; d jsonb; tr jsonb; m int; heim text; x record; liste text := '';
begin
  select * into o from welt_orte where id = p_ort; if o.id is null or o.art <> 'sonder' then raise exception 'Hier gibt es nichts Besonderes zu tun.'; end if;
  typ := o.spezial[1]; l := spieler_lage(uid);
  if not (l->>'zustand' = 'ort' and l->>'ort' = p_ort) then raise exception 'Dafür musst du in % sein.', o.name; end if;
  if exists (select 1 from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - interval '7 days') then raise exception 'Das hast du diese Woche hier schon getan. Komm in ein paar Tagen wieder.'; end if;
  v := mein_dorf(uid);
  if typ in ('markt', 'koehlerei', 'steinbruch', 'hexe') and v is null then raise exception 'Dafür brauchst du ein Dorf.'; end if;
  if typ = 'klause' then
    if p_wahl not in ('anpacken', 'flink', 'spuren', 'heilkunde', 'ueberreden', 'einschuechtern', 'beruhigen', 'feilschen', 'menschenkenntnis', 'altes_wissen', 'kampf') then raise exception 'Das lehrt der Einsiedler nicht.'; end if;
    insert into fertigkeiten (player_id, id, xp) values (uid, p_wahl, 15) on conflict (player_id, id) do update set xp = fertigkeiten.xp + 15;
    txt := 'Der Einsiedler sieht dir lange zu, dann korrigiert er dich – ruhig, genau, unerbittlich. Bis zum Abend hast du mehr gelernt als in Wochen.';
  elsif typ = 'markt' then
    select * into d from jsonb_array_elements(markt_angebote(p_ort)) a(d) where d->>'id' = p_wahl;
    if d is null then raise exception 'Dieses Angebot gibt es nicht.'; end if;
    select * into e from village_eco where village_id = v;
    if coalesce((e.res->>(d->>'gib'))::numeric, 0) < (d->>'gib_menge')::numeric then raise exception 'In deinem Dorf ist nicht genug % übrig.', eco_res_name(d->>'gib'); end if;
    perform eco_add(v, jsonb_build_object(d->>'gib', -(d->>'gib_menge')::numeric, d->>'bekomm', (d->>'bekomm_menge')::numeric));
    perform eco_log(v, 'handel', 'Vom Kreuzweg-Markt: ' || (d->>'titel') || '.', null, now());
    txt := 'Handschlag. Die Karren rollen: ' || (d->>'titel') || '.';
  elsif typ = 'koehlerei' then
    perform eco_add(v, '{"holz": 18, "waren": 4}'); perform eco_log(v, 'handel', 'Lohn aus der Köhlerei: Holz und Kohle.', null, now());
    txt := 'Du schichtest Scheite, deckst Meiler mit Erde ab und bist bald schwarz wie ein Köhler. Zum Lohn gibt es Holz und einen Sack Kohle fürs Dorf.';
  elsif typ = 'steinbruch' then
    perform eco_add(v, '{"stein": 25}'); perform eco_log(v, 'handel', 'Lohn aus dem Steinbruch: Bausteine.', null, now());
    txt := 'Keil, Hammer, Keil. Am Abend brennen deine Hände – aber ein Ochsenkarren voller Steine geht in dein Dorf.';
  elsif typ = 'hexe' then
    if p_wahl not in ('wut', 'eiche', 'wind') then raise exception 'Das braut sie nicht.'; end if;
    select * into e from village_eco where village_id = v;
    if coalesce((e.res->>'nahrung')::numeric, 0) < 12 then raise exception 'Die Hexe will 12 Vorräte – so viel hat dein Dorf gerade nicht.'; end if;
    perform eco_add(v, '{"nahrung": -12}');
    tr := case p_wahl when 'wut' then '{"name": "Wuttrank", "dmg": 0.2}'::jsonb when 'eiche' then '{"name": "Eichentrank", "hp": 40}'::jsonb else '{"name": "Windtrank", "speed": 0.12, "cd": 0.1}'::jsonb end;
    if random() < 0.2 then tr := tr || '{"hp_minus": 25, "neben": true}'::jsonb; txt := 'Die Hexe kichert, als du trinkst. Es schmeckt nach Moor und Eisen – und dir wird kurz schwarz vor Augen. Ein Trank mit Nebenwirkung.';
    else txt := 'Die Hexe füllt eine kleine Flasche und drückt sie dir in die Hand. „Trink es, wenn es ernst wird.“'; end if;
    update profiles set kampf_trank = tr where id = uid;
  elsif typ = 'turm' then
    update profiles set ausblick_bis = now() + interval '7 days' where id = uid;
    for x in select s.a_name, s.v_name, ort_name(s.ort) wo from schlachten s join welt_orte w on w.id = s.ort where s.status <> 'vorbei' and sqrt(power(w.x - o.x, 2) + power(w.y - o.y, 2)) < 1200 loop
      liste := liste || ' ' || x.a_name || ' gegen ' || x.v_name || ' bei ' || x.wo || '.';
    end loop;
    txt := 'Du steigst die bröckelnde Treppe hinauf und schaust lange in alle Richtungen.' || case when liste = '' then ' Kein Heer, kein Rauch – es ist ruhig im Land.' else ' Du siehst:' || liste end
           || ' Wird dein Dorf in den nächsten Tagen angegriffen, seid ihr gewarnt.';
  elsif typ in ('faehre', 'leuchtturm') then
    if not (p_wahl = any(kueste_orte())) or p_wahl = p_ort then raise exception 'Dorthin fährt kein Boot.'; end if;
    perform pruefe_frei();
    heim := l->>'heim'; m := greatest(5, reise_minuten(p_ort, p_wahl) / 3);
    update profiles set aufenthalt = case when p_wahl = heim then null else p_wahl end, weg_von = p_ort, weg_ab = now(), weg_bis = now() + make_interval(mins => m), weg_pos = null where id = uid;
    txt := 'Das Boot legt ab. In etwa ' || m || ' Minuten bist du in ' || ort_name(p_wahl) || '.';
  else
    raise exception 'Hier gibt es nichts Besonderes zu tun.';
  end if;
  insert into sonder_nutzung (player_id, ort, wahl) values (uid, p_ort, p_wahl);
  return json_build_object('ok', true, 'text', txt, 'reise', typ in ('faehre', 'leuchtturm'));
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.kampf_werte()'::regprocedure);
  if position($n0$ VOLATILE SECURITY DEFINER$n0$ in d) = 0 then
    if position($o0$ STABLE SECURITY DEFINER$o0$ in d) = 0 then raise exception 'Patch kampf_werte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$ STABLE SECURITY DEFINER$o0$, $n0$ VOLATILE SECURITY DEFINER$n0$);
  end if;
  if position($n1$declare uid uuid := auth.uid(); v villages; tr jsonb;$n1$ in d) = 0 then
    if position($o1$declare uid uuid := auth.uid(); v villages;$o1$ in d) = 0 then raise exception 'Patch kampf_werte(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$declare uid uuid := auth.uid(); v villages;$o1$, $n1$declare uid uuid := auth.uid(); v villages; tr jsonb;$n1$);
  end if;
  if position($n2$  select kampf_trank into tr from profiles where id = uid;
  if tr is not null then update profiles set kampf_trank = null where id = uid; end if;
  return json_build_object(
    'trank', tr,
    'attrs',$n2$ in d) = 0 then
    if position($o2$  return json_build_object(
    'attrs',$o2$ in d) = 0 then raise exception 'Patch kampf_werte(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$  return json_build_object(
    'attrs',$o2$, $n2$  select kampf_trank into tr from profiles where id = uid;
  if tr is not null then update profiles set kampf_trank = null where id = uid; end if;
  return json_build_object(
    'trank', tr,
    'attrs',$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$  if s.art <> 'zweikampf' and exists (select 1 from sch_betroffen(p_id) x join profiles p on p.id = x where p.ausblick_bis > now()) then
    f := f || jsonb_build_object('text', 'Gewarnt vom Wachtturm – ihr saht sie kommen', 'pp', 4);
  end if;
  return f;
end$n0$ in d) = 0 then
    if position($o0$  return f;
end$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  return f;
end$o0$, $n0$  if s.art <> 'zweikampf' and exists (select 1 from sch_betroffen(p_id) x join profiles p on p.id = x where p.ausblick_bis > now()) then
    f := f || jsonb_build_object('text', 'Gewarnt vom Wachtturm – ihr saht sie kommen', 'pp', 4);
  end if;
  return f;
end$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$  perform nebendoerfer_tick();
  perform rang_schnappschuss();$n0$ in d) = 0 then
    if position($o0$  perform nebendoerfer_tick();$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  perform nebendoerfer_tick();$o0$, $n0$  perform nebendoerfer_tick();
  perform rang_schnappschuss();$n0$);
  end if;
  execute d;
end $p$;

revoke execute on function public.rang_schnappschuss(), public.sonder_zufall(text), public.markt_angebote(text), public.kueste_orte() from public, anon, authenticated;
revoke execute on function public.sonder_info(text), public.sonder_aktion(text, text) from public, anon;
grant execute on function public.sonder_info(text), public.sonder_aktion(text, text) to authenticated;