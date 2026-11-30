-- 071: Schatten der Gilde (erzeugt von tools/m071.py)

alter table public.gilden add column if not exists schatten_at timestamptz;
alter table public.gilde_angebote add column if not exists npc_id bigint references public.npcs(id) on delete set null;

-- Wie schwer der Schatten der Gilde wiegt, den dieser Spieler werfen kann (0 = gar nicht … 4 = legendär).
-- Ruf der Gilde gibt die Stufe vor; wer in der Gilde nur Klinge ist, hat eine Stufe weniger, Anwärter keine.
create or replace function public.gilde_druck(p_uid uuid) returns int language sql stable security definer set search_path = public as $$
  select coalesce((select greatest(0, case when g.ruf >= 140 then 4 when g.ruf >= 80 then 3 when g.ruf >= 40 then 2 when g.ruf >= 15 then 1 else 0 end
                         - case m.rang when 'klinge' then 1 when 'anwaerter' then 9 else 0 end)
                   from gilde_mitglieder m join gilden g on g.id = m.gilde_id where m.player_id = p_uid), 0);
$$;

create or replace function public.gilde_druck_info(p_uid uuid) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare d int := gilde_druck(p_uid); g gilden; m gilde_mitglieder;
begin
  select * into m from gilde_mitglieder where player_id = p_uid; if m.id is null then return null; end if;
  select * into g from gilden where id = m.gilde_id;
  return jsonb_build_object('stufe', d, 'gilde', g.name, 'geheim', g.geheim, 'zeichen', gilde_zeichen_name(g.zeichen), 'rang', m.rang, 'ruf_wort', gilde_ruf_wort(g.ruf),
    'wort', (array['ohne Gewicht', 'ein Flüstern', 'ein Name, den man kennt', 'gefürchtet', 'legendär'])[d + 1],
    'kann', (select coalesce(jsonb_agg(x), '[]'::jsonb) from unnest(array[
       case when d >= 1 then 'In Abenteuern: einmal pro Abenteuer beim Überreden, Einschüchtern oder Feilschen die Gilde ins Spiel bringen (+' || (array[2, 4, 7, 99])[d] || case when d >= 4 then ', gelingt sicher' else '' end || ').' end,
       case when d >= 1 then 'Am Aushang: Streitfälle und Händler unter der Hand regeln lassen' || case when d >= 2 then ', Forderungen des Königs ins Leere laufen lassen' else '' end || '.' end,
       case when d >= 1 then 'Im Lehenseid: bis zu zweimal die Gilde in der Audienz erwähnen.' end,
       case when d >= 1 then 'In Kämpfen: die Gilde rufen – ihre Leute kämpfen mit' || case when d >= 2 then ', und beim Gegner verlieren manche den Mut' else '' end || '.' end,
       case when d >= 2 then 'Fremde suchen euren Schutz, andere werden misstrauisch.' end,
       case when d >= 3 then 'Räuberbanden machen einen Bogen um euer Dorf. Der König duldet einen Lehenseid auch ohne seine Gunst.' end,
       case when d >= 4 then 'Selbst der König sucht eure Freundschaft.' end]) x where x is not null),
    'naechste', case when d >= 4 then null when m.rang = 'anwaerter' then 'Als Anwärter wirfst du noch keinen Schatten – erst ab Klinge.' else
      'Nächste Stufe ab Ruf ' || (array[15, 40, 80, 140])[least(4, d + 1 + case m.rang when 'klinge' then 1 else 0 end)] || case m.rang when 'klinge' then ' (als Klinge zählt eine Stufe weniger)' else '' end || '.' end);
end $$;

-- ───────── Karte: Karren und Gildentrupps unterwegs ─────────
create or replace function public.welt_unterwegs() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); meine bigint := gilde_von(uid);
begin
  return json_build_object(
    'karren', (select coalesce(json_agg(json_build_object('id', l.id, 'von', l.von_ort, 'nach', l.an_ort, 'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y),
        'ab', l.erstellt, 'bis', l.ankunft, 'von_name', pv.character_name, 'an_name', pa.character_name, 'ich', l.von = uid or l.an = uid)), '[]'::json)
      from hilfe_lieferungen l join welt_orte a on a.id = l.von_ort join welt_orte b on b.id = l.an_ort left join profiles pv on pv.id = l.von left join profiles pa on pa.id = l.an
      where not l.angekommen and l.ankunft > now() - interval '1 minute'),
    'trupps', (select coalesce(json_agg(json_build_object('id', m.id, 'heim', h.id, 'heim_pos', json_build_object('x', h.x, 'y', h.y), 'ort', o.id, 'ort_name', o.name, 'ort_pos', json_build_object('x', o.x, 'y', o.y),
        'start', m.start, 'ende', m.ende, 'reise_min', least(extract(epoch from (m.ende - m.start)) / 60 * 0.35, greatest(10, reise_minuten(h.id, o.id))),
        'gilde', g.name, 'farbe', g.farbe, 'zeichen', gilde_zeichen_name(g.zeichen), 'geheim', g.geheim, 'eigene', m.gilde_id = meine, 'anzahl', array_length(m.mitglieder, 1),
        'titel', gk_vorlagen()->m.vorlage->>'titel',
        'namen', (select string_agg(coalesce(p.character_name, x.name), ', ') from gilde_mitglieder gm left join profiles p on p.id = gm.player_id left join npcs x on x.id = gm.npc_id where gm.id = any(m.mitglieder)))), '[]'::json)
      from gilde_missionen m join gilden g on g.id = m.gilde_id join welt_orte o on o.id = m.ort join welt_orte h on h.id = coalesce(heim_ort(m.von), m.ort)
      where m.status = 'laeuft' and (not g.geheim or m.gilde_id = meine)));
end $$;

-- ───────── Abenteuer: die Gilde ins Spiel bringen ─────────
create or replace function public.gilde_quest_optionen(p_run quest_runs, p_sz jsonb) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare d int := gilde_druck(p_run.player_id); info jsonb; o jsonb; i int := 0; acc jsonb := '[]'::jsonb; ctx jsonb; txt text; m jsonb;
begin
  if d < 1 or p_run.flags ? 'gilde_genutzt' then return acc; end if;
  info := gilde_druck_info(p_run.player_id);
  for o in select * from jsonb_array_elements(coalesce(p_sz->'optionen', '[]'::jsonb)) loop
    i := i + 1;
    continue when not (o ? 'probe') or o->'probe'->>'id' not in ('einschuechtern', 'ueberreden', 'feilschen') or not q_cond(p_run, o->'wenn');
    ctx := q_ctx(p_run, o->'wenn'); m := q_mods(p_run, o->'probe');
    txt := case o->'probe'->>'id'
      when 'einschuechtern' then case when (info->>'geheim')::boolean then 'Wie zufällig das Zeichen des ' || (info->>'zeichen') || ' zeigen – wer es kennt, wird blass.' else '„Ich spreche für „' || (info->>'gilde') || '“. Überleg dir gut, was du jetzt sagst.“' end
      when 'feilschen' then case when (info->>'geheim')::boolean then 'Beiläufig erwähnen, dass du Freunde hast, die sich Preise merken.' else '„Die Gilde „' || (info->>'gilde') || '“ kauft gern wieder bei dir – wenn der Preis stimmt.“' end
      else case when (info->>'geheim')::boolean then 'Durchblicken lassen, wer hinter dir steht – ohne den Namen auszusprechen.' else '„Wer der Gilde „' || (info->>'gilde') || '“ einen Gefallen tut, vergisst man nicht.“' end end;
    acc := acc || jsonb_build_object('nr', 100 + i, 'text', txt, 'tag', case when (info->>'geheim')::boolean then '[Bruderschaft]' else '[Gilde]' end, 'probe', o->'probe'->>'id', 'gilde', true,
      'hint', case when d >= 4 then 'gelingt sicher' else q_odds((m->>'dc')::int - (m->>'summe')::int - (array[2, 4, 7])[d]) end || ' · statt „' || left(q_fill(o->>'text', ctx), 40) || case when length(q_fill(o->>'text', ctx)) > 40 then '…' else '' end || '“');
  end loop;
  return acc;
end $$;

create or replace function public.gilde_quest_bonus(p_run quest_runs, p_opt jsonb) returns int language plpgsql security definer set search_path = public as $$
declare d int := gilde_druck(p_run.player_id);
begin
  if d < 1 or p_opt is null or p_run.flags ? 'gilde_genutzt' or not (p_opt ? 'probe') or p_opt->'probe'->>'id' not in ('einschuechtern', 'ueberreden', 'feilschen') then raise exception 'Diese Wahl gibt es nicht'; end if;
  update quest_runs set flags = flags || '{"gilde_genutzt": true}'::jsonb where id = p_run.id;
  update gilden set ruf = ruf + 1 where id = gilde_von(p_run.player_id);
  return (array[2, 4, 7, 99])[d];
end $$;

-- ───────── Aushang: unter der Hand regeln ─────────
create or replace function public.gilde_aushang_option(p_ev bigint, p_uid uuid) returns json language plpgsql stable security definer set search_path = public as $$
declare e dorf_ereignisse; t dorf_vorlagen; d int := gilde_druck(p_uid); info jsonb; geheim boolean;
begin
  if d < 1 then return null; end if;
  select * into e from dorf_ereignisse where id = p_ev; select * into t from dorf_vorlagen where id = e.vorlage;
  if not amt_ist_meister(p_uid, e.village_id) then return null; end if;
  info := gilde_druck_info(p_uid); geheim := (info->>'geheim')::boolean;
  if t.art = 'rechtsfall' then return json_build_object('text', case when geheim then 'Die Sache unter der Hand regeln lassen' else 'Die Gilde schlichtet' end, 'hint', 'Ruhe im Dorf, aber man fürchtet dich ein wenig mehr');
  elsif t.art = 'handel' then return json_build_object('text', case when geheim then 'Den Händler wissen lassen, mit wem er verhandelt' else 'Im Namen der Gilde verhandeln' end, 'hint', 'bessere Bedingungen');
  elsif t.art = 'koenig' and t.id <> 'antritt' and d >= 2 then return json_build_object('text', case when geheim then 'Dem Boten des Königs ein Zeichen mitgeben' else 'Den König daran erinnern, wen er vor sich hat' end,
      'hint', case d when 2 then 'kostet nichts, verstimmt aber den Hof' when 3 then 'der Hof schweigt lieber' else 'der König lenkt ein' end);
  elsif t.id in ('raeuber_nacht', 'woelfe', 'fuchs_huehner') then return json_build_object('text', 'Die Gilde kümmert sich darum', 'hint', 'ohne Kosten fürs Dorf');
  end if;
  return null;
end $$;

create or replace function public.gilde_aushang(p_ev bigint) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); e dorf_ereignisse; t dorf_vorlagen; d int := gilde_druck(uid); info jsonb; geheim boolean; txt text; k text; nid bigint; nm text; z text;
begin
  perform pruefe_im_dorf();
  select * into e from dorf_ereignisse where id = p_ev and village_id = mein_dorf(uid) for update;
  if e.id is null or e.status <> 'offen' then return json_build_object('ok', false, 'grund', 'Darüber ist schon entschieden.'); end if;
  if gilde_aushang_option(e.id, uid) is null then return json_build_object('ok', false, 'grund', 'Dafür reicht der Schatten deiner Gilde nicht.'); end if;
  select * into t from dorf_vorlagen where id = e.vorlage;
  info := gilde_druck_info(uid); geheim := (info->>'geheim')::boolean; nm := info->>'gilde'; z := info->>'zeichen';
  if t.art = 'rechtsfall' then
    for k in select jsonb_object_keys(coalesce(e.rollen, '{}'::jsonb)) loop
      nid := (e.rollen->k->>'id')::bigint; continue when nid is null;
      insert into npc_relations (npc_id, player_id, sympathy, loyalty) values (nid, uid, -2, 0)
        on conflict (npc_id, player_id) do update set sympathy = greatest(-100, npc_relations.sympathy - 2), updated_at = now();
    end loop;
    perform eco_add(e.village_id, '{"stimmung": 1}'::jsonb);
    txt := case when geheim then 'Am nächsten Morgen ist der Streit beigelegt. Keiner will mehr darüber reden – und an zwei Türen hängt ein kleines Zeichen: ein ' || z || '.'
                else 'Zwei Leute von „' || nm || '“ reden mit den Streithähnen. Danach ist Ruhe im Dorf. Eine sehr stille Ruhe.' end;
  elsif t.art = 'handel' then
    perform eco_add(e.village_id, jsonb_build_object('waren', 2 * d));
    txt := case when geheim then 'Der Händler sieht das Zeichen am Gürtel deines Boten, wird blass und legt noch etwas drauf. Gute Geschäfte – für euch.'
                else 'Als der Name „' || nm || '“ fällt, wird der Händler auf einmal sehr großzügig.' end;
  elsif t.art = 'koenig' then
    update dorf_amt set koenig_gunst = greatest(0, least(100, koenig_gunst + (array[0, -5, 0, 3])[d])) where village_id = e.village_id;
    txt := case d when 2 then 'Der Bote reitet ohne das Verlangte zurück. Am Hof ist man verstimmt – aber man schweigt vorerst.'
                  when 3 then 'Der Bote kehrt mit leeren Händen heim und richtet nichts aus. Man hört, der König habe lange geschwiegen und dann das Thema gewechselt.'
                  else 'Wenige Tage später kommt ein zweiter Bote: Es sei ein Missverständnis gewesen. Der König sende Grüße – und hoffe auf gute Nachbarschaft.' end;
  else
    perform eco_add(e.village_id, '{"stimmung": 1}'::jsonb);
    txt := case when geheim then 'In der Nacht verschwinden Schatten im Wald. Am Morgen ist das Problem gelöst – niemand fragt, wie.'
                else 'Leute von „' || nm || '“ ziehen los. Am Abend ist Ruhe, und das Dorf spricht von nichts anderem.' end;
  end if;
  update gilden set ruf = ruf + 1 where id = gilde_von(uid);
  update dorf_ereignisse set status = 'entschieden', wahl = 99, ergebnis = txt, von = 'spieler', entschieden_at = now() where id = e.id;
  perform eco_log(e.village_id, 'amt', t.titel || ': ' || txt, null, now());
  return json_build_object('ok', true, 'text', txt);
end $$;

-- ───────── Lehenseid: die Gilde in der Audienz ─────────
create or replace function public.lehen_gilde_option(p_w lehen_werbung) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare d int := gilde_druck(p_w.player_id); info jsonb;
begin
  if d < 1 or (select count(*) from jsonb_array_elements_text(p_w.flags) f where f in ('gilde1', 'gilde2')) >= 2 then return '[]'::jsonb; end if;
  info := gilde_druck_info(p_w.player_id);
  return jsonb_build_array(jsonb_build_object('tag', case when (info->>'geheim')::boolean then 'Bruderschaft' else 'Gilde' end, 'gilde', true,
    'text', case when (info->>'geheim')::boolean then 'Das Zeichen des ' || (info->>'zeichen') || ' auf den Tisch legen – ohne ein Wort.' else '„Hinter mir steht „' || (info->>'gilde') || '“. Wer zu uns gehört, dem tut keiner etwas.“' end));
end $$;

create or replace function public.lehen_gilde_antwort(p_w lehen_werbung) returns json language plpgsql security definer set search_path = public as $$
declare d int := gilde_druck(p_w.player_id); e jsonb; txt text; n int;
begin
  if d < 1 then raise exception 'Unbekannte Antwort.'; end if;
  n := (select count(*) from jsonb_array_elements_text(p_w.flags) f where f in ('gilde1', 'gilde2'));
  if n >= 2 then raise exception 'Zweimal hast du die Gilde schon erwähnt. Ein drittes Mal wäre eine Drohung.'; end if;
  e := (array['{"schutz": 1, "recht": -1}', '{"schutz": 2, "recht": -1}', '{"schutz": 2, "handel": 1}', '{"schutz": 3, "handel": 1, "recht": 1}'])[d]::jsonb;
  perform lehen_zuspruch(p_w.id, e);
  update lehen_werbung set flags = flags || to_jsonb('gilde' || (n + 1)), frage_offen = null where id = p_w.id;
  txt := lehen_text(p_w, case d
    when 1 then '{S} nickt langsam, {R} verschränkt die Arme. Man hat von euch gehört – nicht alles davon gefällt.'
    when 2 then 'Es wird still. {S} wirkt erleichtert, so mächtige Freunde zu haben. {R} sieht dich an, als hätte sie es geahnt.'
    when 3 then 'Niemand sagt etwas. Dann räuspert sich {H}: „Unter solchem Schutz … lässt sich gut Handel treiben.“ {R} schweigt – lieber nichts Falsches sagen.'
    else 'Selbst {R} senkt den Blick. „Wer sich gegen euch stellt, stellt sich gegen das ganze Land“, murmelt {S}. Danach wird es eine sehr kurze Audienz.' end);
  perform lehen_log(p_w.id, 'Audienz: Du hast die Gilde erwähnt. – ' || txt);
  update gilden set ruf = ruf + 1 where id = gilde_von(p_w.player_id);
  return json_build_object('ok', true, 'erfolg', true, 'probe', false, 'text', txt);
end $$;

-- ───────── Kampf: die Gilde rufen ─────────
create or replace function public.gilde_schlacht_rufen(p_id bigint) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); gid bigint := gilde_von(uid); d int := gilde_druck(uid); s schlachten; sd text; g gilden; n int; kf int; ab numeric; m record; txt text; nm text;
begin
  if gid is null or d < 1 then raise exception 'Deine Gilde wirft noch keinen Schatten, mit dem man drohen könnte.'; end if;
  select * into s from schlachten where id = p_id for update;
  if s.id is null or s.status not in ('angekuendigt', 'vorbereitung') then raise exception 'Jetzt kann niemand mehr gerufen werden.'; end if;
  if s.art = 'zweikampf' then raise exception 'In einen Zweikampf mischt sich keine Gilde ein.'; end if;
  sd := sch_seite(p_id, uid); if sd is null then raise exception 'Erst musst du selbst auf einer Seite stehen.'; end if;
  if exists (select 1 from schlacht_teilnehmer where schlacht_id = p_id and typ = 'ort' and herkunft = 'gilde#' || gid) then raise exception 'Deine Gilde ist schon gerufen.'; end if;
  select * into g from gilden where id = gid;
  select count(*) into n from gilde_mitglieder gm left join npcs x on x.id = gm.npc_id
    where gm.gilde_id = gid and gm.npc_id is not null and not gk_unterwegs(gm.id) and coalesce(gm.verletzt_bis, now() - interval '1 second') < now() and x.tot_at is null;
  kf := n + 2 * d;
  nm := case when g.geheim then 'Vermummte mit dem Zeichen des ' || gilde_zeichen_name(g.zeichen) else 'Die Gilde „' || g.name || '“' end;
  insert into schlacht_teilnehmer (schlacht_id, seite, typ, name, herkunft, kaempfer, modus, ankunft) values (p_id, sd, 'ort', nm, 'gilde#' || gid, kf, 'offen', now());
  ab := case d when 1 then 0 when 2 then 0.08 when 3 then 0.16 else 0.28 end;
  if ab > 0 then
    if sd = 'V' then update schlachten set a_basis = round(a_basis * (1 - ab), 1) where id = p_id; else update schlachten set v_basis = round(v_basis * (1 - ab), 1) where id = p_id; end if;
  end if;
  for m in select id from gilde_mitglieder where gilde_id = gid and npc_id is not null and not gk_unterwegs(id) loop update gilde_mitglieder set gxp = coalesce(gxp, 0) + 1.5 where id = m.id; end loop;
  update gilden set ruf = ruf + 2 where id = gid;
  txt := nm || ' ' || case when kf = 1 then 'kommt' else 'kommen' end || ' – ' || kf || ' Leute stehen jetzt an deiner Seite.'
    || case d when 1 then '' when 2 then ' Beim Gegner wird getuschelt; ein paar verschwinden in der Nacht.'
                when 3 then ' Als sich herumspricht, wer auf deiner Seite steht, desertiert jeder sechste Gegner.'
                else ' Beim Gegner bricht Unruhe aus: Mehr als ein Viertel wirft die Waffen weg und flieht – niemand will gegen euch stehen.' end;
  return json_build_object('ok', true, 'text', txt);
end $$;

-- ───────── Schatten auf das Land: Räuber meiden euch, Fremde suchen Schutz, andere werden misstrauisch ─────────
create or replace function public.gilde_schatten_schreckt(p_ort text) returns boolean language plpgsql security definer set search_path = public as $$
declare d int; v bigint;
begin
  select max(gilde_druck(p.id)) into d from profiles p where heim_ort(p.id) = p_ort and gilde_von(p.id) is not null;
  if coalesce(d, 0) < 2 or random() >= (array[0, 0.2, 0.5, 0.85])[d] then return false; end if;
  select village_id into v from welt_orte where id = p_ort;
  if v is not null and random() < 0.4 then perform eco_log(v, 'amt', 'Späher berichten: Eine Bande zog am Waldrand vorbei – und machte einen weiten Bogen um das Dorf. Man weiß, wer hier wohnt.', null, now()); end if;
  return true;
end $$;

create or replace function public.gilde_schatten_tick() returns void language plpgsql security definer set search_path = public as $$
declare g record; d int; heim text; hv bigint; o record; n record; r numeric; geheim boolean; z text; txt text;
begin
  for g in select gi.*, gm.player_id gm_uid from gilden gi join gilde_mitglieder gm on gm.gilde_id = gi.id and gm.rang = 'gildenmeister' and gm.player_id is not null
           where gi.schatten_at is null or gi.schatten_at < now() - interval '6 hours' loop
    update gilden set schatten_at = now() where id = g.id;
    d := gilde_druck(g.gm_uid); continue when d < 1;
    continue when random() >= 0.04 + 0.03 * d;
    heim := heim_ort(g.gm_uid); hv := mein_dorf(g.gm_uid); geheim := g.geheim; z := gilde_zeichen_name(g.zeichen);
    r := random();
    if d >= 3 and r < 0.2 then
      -- Selbst der König sucht eure Freundschaft
      if hv is not null then update dorf_amt set koenig_gunst = least(100, koenig_gunst + 5) where village_id = hv; perform eco_add(hv, '{"waren": 4}'::jsonb); end if;
      perform hinweis_neu(g.gm_uid, 'info', 'Ein Bote des Königs', 'Ein Bote in den Farben des Königs bringt ein Fass Wein und Grüße. Man wolle sich gut mit euch stellen – sicher ist sicher.', jsonb_build_object('gilde', g.id));
    elsif d >= 2 and r < 0.45 then
      -- Ein Dorf sucht Schutz
      select w.id, w.name into o from welt_orte w, welt_orte h where h.id = heim and w.id <> heim and w.art = 'dorf' and w.village_id is null and w.herr is null
        and sqrt(power(w.x - h.x, 2) + power(w.y - h.y, 2)) <= 900 and not exists (select 1 from ort_effekte e where e.ort = w.id and e.art = 'gilde_schutz' and e.bis > now())
        order by random() limit 1;
      if o.id is not null and not exists (select 1 from gilde_angebote where gilde_id = g.id and status = 'offen' and art = 'schutz') then
        insert into gilde_angebote (gilde_id, ort, art, text, status) values (g.id, o.id, 'schutz',
          'Der Schultheiß von ' || o.name || ' schickt heimlich einen Boten: Man habe von ' || case when geheim then 'euch und eurem Zeichen' else '„' || g.name || '“' end || ' gehört. ' || o.name || ' wolle unter euren Schutz – und biete dafür einen Anteil an Waren und Vorräten.', 'offen');
        perform hinweis_neu(g.gm_uid, 'info', o.name || ' sucht Schutz', 'Ein Bote aus ' || o.name || ' bittet die Gilde um Schutz. Entscheide im Gildenreiter.', jsonb_build_object('gilde', g.id));
      end if;
    elsif d >= 2 and r < 0.7 then
      -- Andere werden misstrauisch
      select w.id, w.name into o from welt_orte w, welt_orte h where h.id = heim and w.id <> heim and w.art in ('stadt', 'grossstadt', 'burg')
        order by sqrt(power(w.x - h.x, 2) + power(w.y - h.y, 2)) limit 1;
      if o.id is not null then
        perform dipl_aendern(heim, o.id, -3);
        txt := case when geheim then 'In ' || o.name || ' reden die Ratsherren über eine Bruderschaft mit dem Zeichen des ' || z || '. Man stellt mehr Wachen auf und ist Fremden gegenüber vorsichtiger.'
                    else 'Der Rat von ' || o.name || ' sieht „' || g.name || '“ mit Sorge: Neben den Herren der Städte wächst eine Macht, die niemand gewählt hat. Man ist vorsichtiger geworden – auch euch gegenüber.' end;
        perform hinweis_neu(g.gm_uid, 'info', 'Misstrauen in ' || o.name, txt, jsonb_build_object('gilde', g.id));
        perform welt_tat_neu('gilde', o.id, case when geheim then 'Gerede über das Zeichen des ' || z else 'Sorge über „' || g.name || '“' end, txt,
          case when geheim then 'Man sagt, eine Bruderschaft mit dem Zeichen des ' || z || ' habe mehr Einfluss als mancher Fürst.' else 'Man sagt, „' || g.name || '“ sei mächtiger, als den Städten lieb ist.' end, 1, null, jsonb_build_object('gilde', g.id));
      end if;
    else
      -- Jemand will dazugehören
      continue when (select count(*) from gilde_mitglieder where gilde_id = g.id) >= gilde_max(g.ruf);
      continue when exists (select 1 from gilde_angebote where gilde_id = g.id and status = 'offen' and art = 'anwaerter');
      select x.id, x.name, x.job into n from npcs x where x.village_id is null and x.travel_to is null and x.tot_at is null and not x.namenlos and not x.reserviert
        and not exists (select 1 from gilde_mitglieder m where m.npc_id = x.id) order by random() limit 1;
      continue when n.id is null;
      insert into gilde_angebote (gilde_id, art, text, status, npc_id) values (g.id, 'anwaerter',
        n.name || ' (' || n.job || ') sucht euch auf. „Ich habe gehört, wer zu euch gehört, steht unter Schutz. Ich will dazugehören. Ich habe meine eigenen Gründe – und ich werde euch nützlich sein.“', 'offen', n.id);
      perform hinweis_neu(g.gm_uid, 'info', n.name || ' will in die Gilde', n.name || ' sieht in der Gilde einen sicheren Hafen und bittet um Aufnahme. Entscheide im Gildenreiter.', jsonb_build_object('gilde', g.id));
    end if;
  end loop;
end $$;

create or replace function public.gilde_schatten_antwort(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); an gilde_angebote; g gilden; d int := gilde_druck(uid); hv bigint := mein_dorf(uid); n npcs; txt text;
begin
  select * into an from gilde_angebote where id = p_id and gilde_id = gilde_von(uid) and status = 'offen' for update;
  if an.id is null then raise exception 'Dieses Angebot gilt nicht mehr.'; end if;
  if (select rang from gilde_mitglieder where player_id = uid) <> 'gildenmeister' then raise exception 'Das entscheidet der Gildenmeister.'; end if;
  select * into g from gilden where id = an.gilde_id;
  update gilde_angebote set status = case when p_ja then 'angenommen' else 'abgelehnt' end where id = an.id;
  if an.art = 'schutz' then
    if p_ja then
      if hv is not null then perform eco_add(hv, jsonb_build_object('waren', 3 * greatest(1, d), 'nahrung', 20 * greatest(1, d))); end if;
      perform dipl_aendern(heim_ort(uid), an.ort, 6);
      insert into ort_effekte (ort, art, wert, bis) values (an.ort, 'gilde_schutz', greatest(1, d), now() + interval '14 days');
      update gilden set ruf = ruf + 3 where id = g.id;
      txt := ort_name(an.ort) || ' steht jetzt unter eurem Schutz. Der erste Anteil ist schon unterwegs – und in ' || ort_name(an.ort) || ' schläft man ruhiger.';
    else perform dipl_aendern(heim_ort(uid), an.ort, -2); txt := 'Der Bote geht enttäuscht. In ' || ort_name(an.ort) || ' wird man sich andere Freunde suchen.'; end if;
  elsif an.art = 'anwaerter' then
    select * into n from npcs where id = an.npc_id;
    if p_ja then
      if n.id is null or n.tot_at is not null then raise exception 'Diese Person ist nicht mehr da.'; end if;
      if (select count(*) from gilde_mitglieder where gilde_id = g.id) >= gilde_max(g.ruf) then raise exception 'Die Gilde ist voll.'; end if;
      if exists (select 1 from gilde_mitglieder where npc_id = n.id) then raise exception '% gehört schon einer Gilde an.', n.name; end if;
      insert into gilde_mitglieder (gilde_id, npc_id, rang) values (g.id, n.id, 'anwaerter');
      insert into npc_relations (npc_id, player_id, sympathy, loyalty) values (n.id, uid, 10, 20)
        on conflict (npc_id, player_id) do update set sympathy = greatest(npc_relations.sympathy, 10), loyalty = greatest(npc_relations.loyalty, 20), updated_at = now();
      txt := n.name || ' ist jetzt Anwärter. „Ihr werdet es nicht bereuen.“';
    else txt := coalesce(n.name, 'Der Fremde') || ' nickt stumm und geht. Man sieht sich vielleicht wieder.'; end if;
  else raise exception 'Unbekanntes Angebot.'; end if;
  return json_build_object('ok', true, 'text', txt);
end $$;

-- Was die Leute im Gespräch über deine Gilde wissen (geheim: nur Mitglieder derselben Gilde)
create or replace function public.gilde_ruf_fuer_npc(p_uid uuid, p_npc bigint) returns text language plpgsql stable security definer set search_path = public as $$
declare d int := gilde_druck(p_uid); info jsonb; mg bigint;
begin
  info := gilde_druck_info(p_uid); if info is null then return null; end if;
  select gilde_id into mg from gilde_mitglieder where npc_id = p_npc;
  if mg = gilde_von(p_uid) then
    return 'Der Held gehört wie du zur Gilde „' || (info->>'gilde') || '“ (dort ' || case info->>'rang' when 'gildenmeister' then 'der Gildenmeister – du schuldest ihm Gehorsam' when 'meister' then 'ein Meister' when 'klinge' then 'eine Klinge' else 'ein Anwärter' end || '). Ihr sprecht darüber nur unter vier Augen.';
  end if;
  if (info->>'geheim')::boolean then
    if d >= 3 then return 'Man erzählt sich von einer Bruderschaft mit dem Zeichen des ' || (info->>'zeichen') || ', vor der selbst Fürsten Angst haben. Dass der Held dazugehört, weißt du nicht.'; end if;
    return null;
  end if;
  if d < 1 then return null; end if;
  return 'Der Held gehört zur Gilde „' || (info->>'gilde') || '“, die im Land als ' || lower(info->>'ruf_wort') || ' gilt. ' ||
    case when d >= 3 then 'Man begegnet ihm mit Respekt und Vorsicht – manche bewundern die Gilde als sicheren Hafen, andere sehen in ihr eine gefährliche Macht neben den Städten. Wer ihn bedroht, überlegt es sich zweimal.'
         when d = 2 then 'Man begegnet ihm mit Respekt, manche mit leiser Sorge.' else 'Man hat von der Gilde gehört, mehr nicht.' end;
end $$;

revoke execute on function public.gilde_quest_bonus(quest_runs, jsonb), public.gilde_schatten_schreckt(text), public.gilde_schatten_tick(), public.lehen_gilde_antwort(lehen_werbung) from public, anon, authenticated;
grant execute on function public.welt_unterwegs(), public.gilde_schlacht_rufen(bigint), public.gilde_druck_info(uuid) to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_view(bigint)'::regprocedure);
  if position($n0$    end loop;
    opts := opts || gilde_quest_optionen(r, sz);
    ctx := q_ctx(r);
  end if;$n0$ in d) = 0 then
    if position($o0$    end loop;
    ctx := q_ctx(r);
  end if;$o0$ in d) = 0 then raise exception 'Patch quest_view(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    end loop;
    ctx := q_ctx(r);
  end if;$o0$, $n0$    end loop;
    opts := opts || gilde_quest_optionen(r, sz);
    ctx := q_ctx(r);
  end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_choose(bigint,integer)'::regprocedure);
  if position($n0$glueck text; sicher text; hilfe text := null; gb int := 0;$n0$ in d) = 0 then
    if position($o0$glueck text; sicher text; hilfe text := null;$o0$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$glueck text; sicher text; hilfe text := null;$o0$, $n0$glueck text; sicher text; hilfe text := null; gb int := 0;$n0$);
  end if;
  if position($n1$  if p_nr > 100 then gb := gilde_quest_bonus(r, sz->'optionen'->(p_nr - 101)); p_nr := p_nr - 100; end if;
  o := sz->'optionen'->(p_nr - 1);$n1$ in d) = 0 then
    if position($o1$  o := sz->'optionen'->(p_nr - 1);$o1$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  o := sz->'optionen'->(p_nr - 1);$o1$, $n1$  if p_nr > 100 then gb := gilde_quest_bonus(r, sz->'optionen'->(p_nr - 101)); p_nr := p_nr - 100; end if;
  o := sz->'optionen'->(p_nr - 1);$n1$);
  end if;
  if position($n2$m := q_mods(r, o->'probe'); if gb > 0 then m := jsonb_set(m, '{summe}', to_jsonb((m->>'summe')::int + least(gb, 30))) || jsonb_build_object('gilde', gb); end if; roll := 1 + floor(random() * 20)::int;$n2$ in d) = 0 then
    if position($o2$m := q_mods(r, o->'probe'); roll := 1 + floor(random() * 20)::int;$o2$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$m := q_mods(r, o->'probe'); roll := 1 + floor(random() * 20)::int;$o2$, $n2$m := q_mods(r, o->'probe'); if gb > 0 then m := jsonb_set(m, '{summe}', to_jsonb((m->>'summe')::int + least(gb, 30))) || jsonb_build_object('gilde', gb); end if; roll := 1 + floor(random() * 20)::int;$n2$);
  end if;
  if position($n3$ok := gb >= 99 or roll = 20 or (roll <> 1 and roll + (m->>'summe')::int >= (m->>'dc')::int);$n3$ in d) = 0 then
    if position($o3$ok := roll = 20 or (roll <> 1 and roll + (m->>'summe')::int >= (m->>'dc')::int);$o3$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$ok := roll = 20 or (roll <> 1 and roll + (m->>'summe')::int >= (m->>'dc')::int);$o3$, $n3$ok := gb >= 99 or roll = 20 or (roll <> 1 and roll + (m->>'summe')::int >= (m->>'dc')::int);$n3$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.amt_status()'::regprocedure);
  if position($n0$from jsonb_array_elements(t.optionen) o), 'gilde', gilde_aushang_option(e.id, auth.uid())) order by e.created_at)$n0$ in d) = 0 then
    if position($o0$from jsonb_array_elements(t.optionen) o)) order by e.created_at)$o0$ in d) = 0 then raise exception 'Patch amt_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from jsonb_array_elements(t.optionen) o)) order by e.created_at)$o0$, $n0$from jsonb_array_elements(t.optionen) o), 'gilde', gilde_aushang_option(e.id, auth.uid())) order by e.created_at)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.amt_entscheiden(bigint,integer)'::regprocedure);
  if position($j$if p_wahl = 99 then return gilde_aushang(p_ereignis); end if;$j$ in d) = 0 then d := regexp_replace(d, '\mbegin\M', 'begin ' || $j$if p_wahl = 99 then return gilde_aushang(p_ereignis); end if;$j$); end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_status()'::regprocedure);
  if position($n0$from jsonb_array_elements(fr->'opts') with ordinality t(o, n))); fr := jsonb_set(fr, '{opts}', (fr->'opts') || lehen_gilde_option(w));$n0$ in d) = 0 then
    if position($o0$from jsonb_array_elements(fr->'opts') with ordinality t(o, n)));$o0$ in d) = 0 then raise exception 'Patch lehen_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from jsonb_array_elements(fr->'opts') with ordinality t(o, n)));$o0$, $n0$from jsonb_array_elements(fr->'opts') with ordinality t(o, n))); fr := jsonb_set(fr, '{opts}', (fr->'opts') || lehen_gilde_option(w));$n0$);
  end if;
  if position($n1$jsonb_build_object('text', case when kg < 40 and gilde_druck(uid) >= 3 then 'Der König duldet es (er wagt nicht, sich mit eurer Gilde anzulegen)' else 'Der König duldet es' end, 'ok', kg >= 40 or gilde_druck(uid) >= 3)$n1$ in d) = 0 then
    if position($o1$jsonb_build_object('text', 'Der König duldet es', 'ok', kg >= 40)$o1$ in d) = 0 then raise exception 'Patch lehen_status(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$jsonb_build_object('text', 'Der König duldet es', 'ok', kg >= 40)$o1$, $n1$jsonb_build_object('text', case when kg < 40 and gilde_druck(uid) >= 3 then 'Der König duldet es (er wagt nicht, sich mit eurer Gilde anzulegen)' else 'Der König duldet es' end, 'ok', kg >= 40 or gilde_druck(uid) >= 3)$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_antwort(integer)'::regprocedure);
  if position($n0$if p_option = jsonb_array_length(lehen_fragen()->w.frage_offen->'opts') then return lehen_gilde_antwort(w); end if;
  o := lehen_fragen()->w.frage_offen->'opts'->p_option;$n0$ in d) = 0 then
    if position($o0$o := lehen_fragen()->w.frage_offen->'opts'->p_option;$o0$ in d) = 0 then raise exception 'Patch lehen_antwort(integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$o := lehen_fragen()->w.frage_offen->'opts'->p_option;$o0$, $n0$if p_option = jsonb_array_length(lehen_fragen()->w.frage_offen->'opts') then return lehen_gilde_antwort(w); end if;
  o := lehen_fragen()->w.frage_offen->'opts'->p_option;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlachten_pruefen(boolean)'::regprocedure);
  if position($n0$if random() < 0.015 and not gilde_schatten_schreckt(o.id) then$n0$ in d) = 0 then
    if position($o0$if random() < 0.015 then$o0$ in d) = 0 then raise exception 'Patch schlachten_pruefen(boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if random() < 0.015 then$o0$, $n0$if random() < 0.015 and not gilde_schatten_schreckt(o.id) then$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_angebot_antwort(bigint,boolean)'::regprocedure);
  if position($j$if (select art from gilde_angebote where id = p_id) in ('schutz', 'anwaerter') then return gilde_schatten_antwort(p_id, p_ja); end if;$j$ in d) = 0 then d := regexp_replace(d, '\mbegin\M', 'begin ' || $j$if (select art from gilde_angebote where id = p_id) in ('schutz', 'anwaerter') then return gilde_schatten_antwort(p_id, p_ja); end if;$j$); end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_missionen_pruefen()'::regprocedure);
  if position($j$perform gilde_schatten_tick();$j$ in d) = 0 then d := regexp_replace(d, '\mbegin\M', 'begin ' || $j$perform gilde_schatten_tick();$j$); end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_npc_context(bigint)'::regprocedure);
  if position($n0$'eigenschaften', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')), 'gilde', gilde_ruf_fuer_npc(v_uid, p_npc)) from profiles p where p.id = v_uid)$n0$ in d) = 0 then
    if position($o0$'eigenschaften', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer'))) from profiles p where p.id = v_uid)$o0$ in d) = 0 then raise exception 'Patch get_npc_context(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'eigenschaften', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer'))) from profiles p where p.id = v_uid)$o0$, $n0$'eigenschaften', char_attrs(p.race, coalesce(p.herkunft, 'waldlaeufer')), 'gilde', gilde_ruf_fuer_npc(v_uid, p_npc)) from profiles p where p.id = v_uid)$n0$);
  end if;
  execute d;
end $p$;
