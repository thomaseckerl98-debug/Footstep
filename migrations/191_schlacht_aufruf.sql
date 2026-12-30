-- Schlacht: Dorf rufen, eigene Teilnahme, Truppen und Vermummte auf der Karte; Bauliste rückt sofort nach

alter table public.schlacht_teilnehmer add column if not exists von_spieler uuid references public.profiles(id) on delete set null;
alter table public.schlacht_teilnehmer add column if not exists start_ort text;
alter table public.schlacht_teilnehmer add column if not exists vermummt boolean not null default false;
create index if not exists schlacht_teiln_von on public.schlacht_teilnehmer (von_spieler) where von_spieler is not null;

-- ───────── Bauliste: der nächste Auftrag beginnt sofort, sobald das Material da ist ─────────
create or replace function public.bau_nachruecken(p_v bigint) returns boolean language plpgsql security definer set search_path to 'public' as $f$
declare e village_eco; pr village_projects; k text; val text; neu jsonb;
begin
  if exists (select 1 from village_projects where village_id = p_v and status = 'im_bau') then return false; end if;
  select * into e from village_eco where village_id = p_v for update; if e.village_id is null then return false; end if;
  select * into pr from village_projects where village_id = p_v and status = 'geplant' order by reihe nulls last, id limit 1 for update;
  if pr.id is null then return false; end if;
  neu := e.res;
  for k, val in select * from jsonb_each_text(pr.kosten) loop
    if coalesce((e.res->>k)::numeric, 0) < val::numeric then return false; end if;
    neu := jsonb_set(neu, array[k], to_jsonb(round((e.res->>k)::numeric - val::numeric, 2)));
  end loop;
  update village_eco set res = neu where village_id = p_v;
  update village_projects set status = 'im_bau', started_at = now() where id = pr.id;
  return true;
end $f$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_tick(bigint)'::regprocedure);
  if position($n0$if h < 1 then perform bau_nachruecken(p_v); return; end if;$n0$ in d) = 0 then
    if position($o0$if h < 1 then return; end if;$o0$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$if h < 1 then return; end if;$o0$, $n0$if h < 1 then perform bau_nachruecken(p_v); return; end if;$n0$);
  end if;
  if position($n1$  perform siedlung_tick(p_v);
  perform bau_nachruecken(p_v);
end;$n1$ in d) = 0 then
    if position($o1$  perform siedlung_tick(p_v);
end;$o1$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  perform siedlung_tick(p_v);
end;$o1$, $n1$  perform siedlung_tick(p_v);
  perform bau_nachruecken(p_v);
end;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.bau_gutschrift(bigint, timestamp with time zone)'::regprocedure);
  if position($n0$            || case when pr.art = 'ausbau' then ' (Stufe ' || pr.stufe || ')' else '' end) where id = b.id;
          perform bau_nachruecken(vid);
$n0$ in d) = 0 then
    if position($o0$            || case when pr.art = 'ausbau' then ' (Stufe ' || pr.stufe || ')' else '' end) where id = b.id;
$o0$ in d) = 0 then raise exception 'Patch bau_gutschrift(bigint, timestamp with time zone): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$            || case when pr.art = 'ausbau' then ' (Stufe ' || pr.stufe || ')' else '' end) where id = b.id;
$o0$, $n0$            || case when pr.art = 'ausbau' then ' (Stufe ' || pr.stufe || ')' else '' end) where id = b.id;
          perform bau_nachruecken(vid);
$n0$);
  end if;
  execute d;
end $p$;


-- ───────── Aufbruch von überall ─────────
-- Wo ist der Spieler gerade auf der Karte? null = an einem Ort (dann zählt der Ort)
create or replace function public.spieler_kartenpos(p_uid uuid) returns jsonb language plpgsql stable security definer set search_path to 'public' as $f$
declare l json := spieler_lage(p_uid); z text := l->>'zustand'; a welt_orte; b welt_orte; f numeric; o text;
begin
  if z in ('daheim', 'ort') then return null; end if;
  if z = 'weg' then return reise_jetzt_pos(p_uid); end if;
  if z = 'suche' then return anwerbung_lage(anwerbung_aktiv_id(p_uid))->'pos'; end if;
  if z = 'gilde' then
    select * into a from welt_orte where id = l->>'von'; select * into b from welt_orte where id = l->>'nach';
    f := case when (l->>'reist')::boolean then least(1, greatest(0, extract(epoch from now() - (l->>'ab')::timestamptz) / greatest(1, extract(epoch from (l->>'bis')::timestamptz - (l->>'ab')::timestamptz)))) else 1 end;
    return jsonb_build_object('x', round(a.x + (b.x - a.x) * f), 'y', round(a.y + (b.y - a.y) * f));
  end if;
  o := q_endort((l->>'run')::bigint);
  if z = 'wahl' and o is not null then return (select jsonb_build_object('x', x, 'y', y) from welt_orte where id = o); end if;
  return q_jetzt_pos((l->>'run')::bigint);
end $f$;

-- Minuten zu Fuß/zu Pferd vom jetzigen Standort zum Kampfort, egal was der Spieler gerade tut
create or replace function public.sch_reise_min(p_uid uuid, p_ort text) returns integer language plpgsql stable security definer set search_path to 'public' as $f$
declare l json := spieler_lage(p_uid); von text; m numeric; best numeric; pos jsonb; a record; heim text := heim_ort(p_uid); t numeric := reise_tempo(p_uid);
begin
  if l->>'zustand' = 'weg' and l->>'nach' = p_ort then return greatest(0, ceil(extract(epoch from ((l->>'bis')::timestamptz - now())) / 60))::int; end if;
  if l->>'zustand' = 'weg' then return coalesce(reise_umleiten_min(p_uid, p_ort), 0); end if;
  pos := spieler_kartenpos(p_uid);
  if pos is null or pos->>'x' is null then
    von := coalesce(l->>'ort', heim); if von is null or von = p_ort then return 0; end if;
    m := reise_minuten(von, p_ort); if p_ort = heim then m := heim_halb(m::int); end if;
    return coalesce(rt_min(p_uid, m::int), 0);
  end if;
  for a in select w.id, sqrt(power(w.x - (pos->>'x')::numeric, 2) + power(w.y - (pos->>'y')::numeric, 2)) d from welt_orte w where w.x is not null order by (w.id = p_ort) desc, 2 limit 5 loop
    m := a.d * 0.06 / t + case when a.id = p_ort then 0 else rt_min(p_uid, reise_minuten(a.id, p_ort)) end;
    if best is null or m < best then best := m; end if;
  end loop;
  return greatest(1, ceil(coalesce(best, 0)))::int;
end $f$;

create or replace function public.sch_hauptquest(p_uid uuid) returns text language sql stable security definer set search_path to 'public' as $f$
  select t.titel from quest_runs r join quest_templates t on t.id = r.quest_id
   where r.player_id = p_uid and r.status = 'laeuft' and t.art = 'haupt' and spieler_lage(p_uid)->>'zustand' = 'quest' and (spieler_lage(p_uid)->>'run')::bigint = r.id limit 1;
$f$;

-- Lässt alles stehen und liegen und bricht auf. Nur eine Hauptquest geht vor (dann null).
create or replace function public.sch_aufbruch(p_uid uuid, p_ort text) returns integer language plpgsql security definer set search_path to 'public' as $f$
declare l json; pos jsonb; m int; heim text := heim_ort(p_uid); von text; z text; mi gilde_missionen; gm bigint;
begin
  if sch_hauptquest(p_uid) is not null then return null; end if;
  perform anwerbung_abschluss(p_uid);
  l := spieler_lage(p_uid); z := l->>'zustand';
  if sch_hier(p_uid, p_ort) then return 0; end if;
  m := sch_reise_min(p_uid, p_ort);
  if z = 'weg' and l->>'nach' = p_ort then return m; end if;
  pos := spieler_kartenpos(p_uid); von := case when z = 'weg' then l->>'von' else l->>'ort' end;
  perform beschaeftigung_abschluss(p_uid, true);   -- was beim Üben geschafft ist, zählt
  if z = 'quest' then
    update quest_runs set status = 'abgebrochen', updated_at = now(), heimweg_offen = false where id = (l->>'run')::bigint and status = 'laeuft';
    update quest_offers set status = 'offen', run_id = null where run_id = (l->>'run')::bigint and player_id = p_uid and slot <> 'individuell';
  elsif z = 'wahl' then
    update quest_runs set heimweg_offen = false where player_id = p_uid and status = 'fertig' and heimweg_offen;
  elsif z = 'suche' then
    -- Wer schon jemanden gefunden hat, schickt ihn allein heim; sonst endet die Suche
    update anwerbungen set status = 'abgebrochen', abgebrochen = true, ergebnis = 'Die Suche wurde für eine Schlacht abgebrochen.' where id = (l->>'anwerbung')::bigint and npc_id is null;
    update anwerbungen set heim_an = now() where id = (l->>'anwerbung')::bigint and npc_id is not null;
    perform anwerbung_abschluss(p_uid);
  elsif z = 'gilde' then
    -- Die übrigen Gildenleute machen weiter, der Spieler verlässt den Trupp
    select * into mi from gilde_missionen where id = (l->>'mission')::bigint for update;
    select id into gm from gilde_mitglieder where player_id = p_uid and gilde_id = mi.gilde_id;
    if array_length(array_remove(mi.mitglieder, gm), 1) is null then update gilde_missionen set spieler = null, chance = 0.05, ende = now() where id = mi.id;
    else update gilde_missionen set spieler = null, mitglieder = array_remove(mitglieder, gm), chance = greatest(0.05, chance * 0.85) where id = mi.id; end if;
  end if;
  update profiles set aufenthalt = case when p_ort = heim then null else p_ort end, weg_von = coalesce(von, heim), weg_pos = pos,
    weg_ab = now(), weg_bis = now() + make_interval(mins => m) where id = p_uid;
  return m;
end $f$;

create or replace function public.schlacht_autoreise_tick() returns integer language plpgsql security definer set search_path to 'public' as $f$
declare r record; l json; m int; n int := 0; on_ text; los timestamptz; hq text;
begin
  -- Bis zum Kampfbeginn zählt nur, wo man JETZT ist: Wer nach dem Beitreten noch einmal weggeht, bricht wieder rechtzeitig auf.
  for r in select a.player_id uid, s.id sid, s.ort, s.status, s.prep_bis, a.gemeldet, a.gestartet from schlacht_autoreise a join schlachten s on s.id = a.schlacht_id
           where a.an and s.status in ('angekuendigt', 'vorbereitung', 'kampf') and s.prep_bis is not null
             and (s.status <> 'kampf' or (a.gestartet is null and not exists (select 1 from schlacht_teilnehmer t where t.schlacht_id = s.id and t.player_id = a.player_id and (t.kampf_mod is not null or t.abgezogen is not null))))
             and s.prep_bis < now() + interval '40 hours' loop
    begin
      if sch_seite(r.sid, r.uid) is null then continue; end if;
      on_ := ort_name(r.ort); l := spieler_lage(r.uid);
      if sch_hier(r.uid, r.ort) or (l->>'zustand' = 'weg' and l->>'nach' = r.ort) then continue; end if;
      m := sch_reise_min(r.uid, r.ort); los := r.prep_bis - make_interval(mins => m + 10); hq := sch_hauptquest(r.uid);
      if now() < los then
        if r.gemeldet is null and now() > los - interval '45 minutes' and l->>'zustand' in ('quest', 'suche', 'gilde') then
          perform hinweis_neu(r.uid, 'info', 'Bald geht es nach ' || on_, case when hq is not null then 'Du steckst mitten in „' || hq || '“. Das geht vor. Danach brichst du sofort zur Schlacht auf.'
            else 'Gegen ' || to_char(los at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr brichst du zur Schlacht auf. Was du gerade tust, wird dann abgebrochen.' end, jsonb_build_object('schlacht', r.sid, 'autoreise', true));
          update schlacht_autoreise set gemeldet = now() where schlacht_id = r.sid and player_id = r.uid;
        end if;
        continue;
      end if;
      if hq is not null then
        if r.gemeldet is null then
          perform hinweis_neu(r.uid, 'info', 'Aufbruch nach ' || on_ || ' verschoben', 'Deine Hauptgeschichte „' || hq || '“ geht vor. Sobald du damit fertig bist, brichst du auf.', jsonb_build_object('schlacht', r.sid, 'autoreise', true));
          update schlacht_autoreise set gemeldet = now() where schlacht_id = r.sid and player_id = r.uid;
        end if;
        continue;
      end if;
      m := sch_aufbruch(r.uid, r.ort); if m is null then continue; end if;
      update schlacht_autoreise set gestartet = now() where schlacht_id = r.sid and player_id = r.uid;
      perform hinweis_neu(r.uid, 'info', 'Aufbruch zur Schlacht um ' || on_,
        'Du bist losgegangen. Ankunft in ' || on_ || ' gegen ' || to_char((now() + make_interval(mins => m)) at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr.', jsonb_build_object('schlacht', r.sid, 'autoreise', true, 'los', now()));
      n := n + 1;
    exception when others then perform tick_fehler_merken('autoreise ' || r.sid, sqlerrm); end;
  end loop;
  for r in select id from schlachten where status = 'kampf' and now() >= sch_entscheid_bis(id) loop
    begin perform sch_aufloesen_wenn(r.id); exception when others then perform tick_fehler_merken('sch_aufloesen ' || r.id, sqlerrm); end;
  end loop;
  return n;
end $f$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_abzug(bigint)'::regprocedure);
  if position($n0$    continue when sch_vor_ort(t.player_id, s.ort);
    continue when sch_hauptquest(t.player_id) is not null and exists (select 1 from schlacht_autoreise a where a.schlacht_id = p_id and a.player_id = t.player_id and a.an);
$n0$ in d) = 0 then
    if position($o0$    continue when sch_vor_ort(t.player_id, s.ort);
$o0$ in d) = 0 then raise exception 'Patch sch_abzug(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    continue when sch_vor_ort(t.player_id, s.ort);
$o0$, $n0$    continue when sch_vor_ort(t.player_id, s.ort);
    continue when sch_hauptquest(t.player_id) is not null and exists (select 1 from schlacht_autoreise a where a.schlacht_id = p_id and a.player_id = t.player_id and a.an);
$n0$);
  end if;
  execute d;
end $p$;


create or replace function public.sch_seite(p_id bigint, p_uid uuid) returns text language sql stable security definer set search_path to 'public' as $f$
  select coalesce(
    (select seite from schlacht_teilnehmer where schlacht_id = p_id and player_id = p_uid and abgezogen is null),
    (select case when s.a_spieler = p_uid then 'A' when s.v_spieler = p_uid then 'V'
                 when s.art = 'belagerung' and s.v_ort is not null and heim_ort(p_uid) = s.v_ort then 'V'
                 when s.art = 'belagerung' and s.a_ort is not null and s.a_spieler is not null and heim_ort(p_uid) = s.a_ort then 'A' end from schlachten s where s.id = p_id),
    (select seite from schlacht_teilnehmer where schlacht_id = p_id and von_spieler = p_uid and abgezogen is null order by id limit 1));
$f$;

-- ───────── Das ganze Dorf rufen ─────────
create or replace function public.sch_dorfleute(p_uid uuid, p_id bigint) returns table(npc bigint, name text, wille numeric, wurf numeric, will boolean) language sql stable security definer set search_path to 'public' as $f$
  select q.id, q.name, q.w, q.r, q.r < q.w from (
    select n.id, n.name,
      least(0.95, greatest(0.05, 0.30 + 0.05 * dipl_stufe(coalesce(r.sympathy, 0)) + (coalesce((n.traits->>'mut')::numeric, 50) - 50) * 0.003 + (coalesce((n.traits->>'treue')::numeric, 50) - 50) * 0.002)) w,
      -- fester Wurf je Kampf und Kopf: Nochmal fragen ändert die Antwort nicht
      (abs(hashtext('aufruf' || p_id || ':' || n.id)) % 1000) / 1000.0 r
    from npcs n left join npc_relations r on r.npc_id = n.id and r.player_id = p_uid
    where n.village_id = mein_dorf(p_uid) and n.tot_at is null and coalesce(n.zustand, 'gesund') = 'gesund' and n.travel_to is null and not n.reserviert
      and not exists (select 1 from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id where t.npc_id = n.id and s.status <> 'vorbei' and t.abgezogen is null)
      and not exists (select 1 from gilde_mitglieder gm where gm.npc_id = n.id and gk_unterwegs(gm.id))) q;
$f$;

create or replace function public.schlacht_dorf_info(p_id bigint) returns json language plpgsql stable security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); s schlachten; heim text := heim_ort(uid); m int; n int; w int;
begin
  select * into s from schlachten where id = p_id; if s.id is null or heim is null or mein_dorf(uid) is null then return null; end if;
  select count(*), round(sum(wille)) into n, w from sch_dorfleute(uid, p_id);
  m := case when heim = s.ort then 0 else rt_min(uid, reise_minuten(heim, s.ort)) end;
  return json_build_object('dorf', ort_name(heim), 'leute', n, 'erwartet', coalesce(w, 0), 'marsch', m, 'rechtzeitig', now() + make_interval(mins => m) <= coalesce(s.prep_bis, now() + interval '12 hours'),
    'vorrat', 2, 'nahrung', round((select (res->>'nahrung')::numeric from village_eco where village_id = mein_dorf(uid))), 'darf_alle', hilfe_darf_lager(uid),
    'stimmung', case when n > 0 then round(2 + 8 * (1 - coalesce(w, 0)::numeric / n)) else 0 end,
    'hauptquest', sch_hauptquest(uid), 'eigen', uid in (select sch_betroffen(p_id)) or heim in (coalesce(s.a_ort, ''), coalesce(s.v_ort, '')),
    'gerufen', (select count(*) from schlacht_teilnehmer t where t.schlacht_id = p_id and t.von_spieler = uid and t.typ = 'npc'));
end $f$;

create or replace function public.schlacht_aufruf(p_id bigint, p_seite text, p_modus text, p_wer text, p_npcs bigint[], p_ich text, p_geheim text) returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); s schlachten; heim text := heim_ort(uid); hv bigint := mein_dorf(uid); sd text; frist timestamptz; m int := 0; md int; v_an timestamptz; nm text; n record; gid bigint; gr gilden; ch numeric; ok boolean;
  gpp numeric := 0; gtxt text; feind text; verm boolean; dabei boolean; kom int := 0; nein int := 0; unwillig int := 0; spaet int := 0; ges int := 0; vor numeric; txt text := ''; st int := 0; mv int; vort text;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into s from schlachten where id = p_id for update;
  if s.id is null or s.status in ('kampf', 'vorbei') then raise exception 'Der Kampf ist schon entschieden oder in vollem Gange.'; end if;
  if s.art = 'zweikampf' then raise exception 'In einen Zweikampf mischt man sich nicht ein.'; end if;
  if p_seite not in ('A', 'V') or p_modus not in ('offen', 'hinterhalt', 'geheim') or p_wer not in ('allein', 'auswahl', 'fragen', 'alle') or p_ich not in ('hier', 'nach', 'direkt') then raise exception 'Ungültige Wahl.'; end if;
  if uid in (select sch_betroffen(p_id)) or heim in (coalesce(s.a_ort, ''), coalesce(s.v_ort, '')) then raise exception 'Dein Dorf kämpft hier ohnehin mit.'; end if;
  sd := sch_seite(p_id, uid);
  if sd is not null and sd <> p_seite then raise exception 'Du stehst schon auf der anderen Seite.'; end if;
  dabei := exists (select 1 from schlacht_teilnehmer where schlacht_id = p_id and player_id = uid and abgezogen is null);
  if p_ich = 'hier' and p_wer = 'allein' then raise exception 'Wenn du hierbleibst, muss jemand anderes gehen.'; end if;
  if p_ich = 'hier' and p_modus = 'geheim' then raise exception 'Einen geheimen Auftrag musst du selbst anführen.'; end if;
  if p_wer = 'alle' and not hilfe_darf_lager(uid) then raise exception 'Alle verpflichten kann nur der Dorfmeister.'; end if;
  if p_wer in ('fragen', 'alle') and hv is null then raise exception 'Ohne Dorf kannst du niemanden rufen.'; end if;
  frist := coalesce(s.prep_bis, now() + interval '12 hours'); verm := p_modus <> 'offen';
  select character_name into nm from profiles where id = uid;
  -- 1. ich selbst
  if p_ich <> 'hier' and not dabei then
    m := sch_reise_min(uid, s.ort); v_an := now() + make_interval(mins => m);
    if v_an > frist then raise exception 'Du kämest zu spät – bis % braucht man ca. % Min.', ort_name(s.ort), m; end if;
    if p_ich = 'direkt' and sch_hauptquest(uid) is not null then raise exception 'Deine Hauptgeschichte „%“ geht vor. Wähle „Ich komme nach“, dann brichst du danach auf.', sch_hauptquest(uid); end if;
  end if;
  if p_modus = 'geheim' and not dabei then
    gid := gilde_von(uid);
    if gid is null then raise exception 'Im Geheimen zu handeln braucht eine Gilde.'; end if;
    select * into gr from gilden where id = gid;
    if coalesce(p_geheim, '') not in ('vergiften', 'waffen', 'lager', 'meucheln') then raise exception 'Was genau wollt ihr tun?'; end if;
    if p_geheim = 'meucheln' and gr.ruf < 80 then raise exception 'Einen Heerführer zu meucheln traut sich nur eine gefürchtete Gilde zu.'; end if;
    ch := gilde_chance('sabotage', coalesce(case when p_seite = 'V' then s.a_ort else s.v_ort end, s.ort),
            array(select id from gilde_mitglieder where gilde_id = gid and (player_id = uid or npc_id = any(coalesce(p_npcs, '{}')))))
          - case p_geheim when 'meucheln' then 0.25 when 'lager' then 0.05 else 0 end;
    ok := random() < ch;
    gpp := case when ok then case p_geheim when 'vergiften' then 8 when 'waffen' then 6 when 'lager' then 7 else 25 end else -3 end;
    feind := case when p_seite = 'V' then s.a_name else s.v_name end;
    gtxt := case p_geheim
      when 'vergiften' then case when ok then 'Die Wasserfässer von ' || feind || ' riechen seit der Nacht seltsam.' else 'Der Giftanschlag auf ' || feind || ' flog auf.' end
      when 'waffen' then case when ok then 'Bei ' || feind || ' fehlen über Nacht Waffen.' else 'Der Waffendiebstahl bei ' || feind || ' misslang.' end
      when 'lager' then case when ok then 'Im Lager von ' || feind || ' brennen die Vorräte.' else 'Das Feuer im Lager von ' || feind || ' wurde gelöscht, bevor es griff.' end
      else case when ok then 'Der Heerführer von ' || feind || ' wurde tot in seinem Zelt gefunden. Neben ihm: ' || gilde_zeichen_name(gr.zeichen) || '.' else 'Der Anschlag auf den Heerführer von ' || feind || ' scheiterte.' end end;
    update gilden set ruf = ruf + case when ok then case p_geheim when 'meucheln' then 20 else 8 end else 1 end where id = gid;
    perform fert_xp_klein(uid, 'flink', case when ok then 12 else 5 end);
    if not ok and random() < 0.4 then perform dipl_aendern(heim, coalesce(case when p_seite = 'V' then s.a_ort else s.v_ort end, s.ort), -6); gtxt := gtxt || ' Man hat jemanden erkannt.'; end if;
  end if;
  -- 2. das Dorf
  if p_wer in ('fragen', 'alle') then
    md := case when heim = s.ort then 0 else rt_min(uid, reise_minuten(heim, s.ort)) end;
    if now() + make_interval(mins => md) > frist then raise exception 'Aus % kämen sie zu spät: Der Marsch dauert ca. % Min.', ort_name(heim), md; end if;
    select count(*), count(*) filter (where d.will) into ges, kom from sch_dorfleute(uid, p_id) d;
    if ges = 0 then raise exception 'Im Dorf ist gerade niemand frei.'; end if;
    unwillig := ges - kom; if p_wer = 'alle' then kom := ges; else nein := unwillig; end if;
    select coalesce((res->>'nahrung')::numeric, 0) into vor from village_eco where village_id = hv for update;
    if vor < kom * 2 then raise exception 'Für den Marsch brauchen % Leute % Vorräte, im Lager sind nur %.', kom, kom * 2, floor(vor); end if;
    -- Wer gezwungen mitgeht, kämpft nur mit halber Kraft
    insert into schlacht_teilnehmer (schlacht_id, seite, typ, npc_id, name, herkunft, kaempfer, modus, ankunft, von_spieler, start_ort, vermummt)
      select p_id, p_seite, 'npc', d.npc, d.name, ort_name(heim), case when d.will then 1 else (row_number() over (partition by d.will order by d.npc) % 2)::int end, p_modus, now() + make_interval(mins => md), uid, heim, verm
      from sch_dorfleute(uid, p_id) d where p_wer = 'alle' or d.will on conflict do nothing;
    if kom > 0 then perform eco_add(hv, jsonb_build_object('nahrung', -2 * kom)); end if;
    if p_wer = 'alle' then
      st := round(2 + 8.0 * unwillig / ges); perform eco_add(hv, jsonb_build_object('stimmung', -st));
      update npc_relations r set sympathy = greatest(-100, r.sympathy - 3), updated_at = now() from sch_dorfleute_alt(uid, p_id) d where r.player_id = uid and r.npc_id = d.npc and not d.will;
      txt := 'Alle ' || ges || ' ziehen los. ' || case when unwillig = 0 then 'Keiner murrt.' else unwillig || ' davon nur, weil sie müssen – sie kämpfen mit halber Kraft, und die Stimmung sinkt um ' || st || '.' end;
    else txt := case when kom = 0 then 'Niemand will mitkommen.' else kom || ' von ' || ges || ' Leuten kommen freiwillig mit.' end; end if;
    if kom > 0 then perform eco_log(hv, 'kampf', case when p_wer = 'alle' then nm || ' ruft das ganze Dorf zu den Waffen. ' || kom || ' Leute ziehen' else kom || ' Freiwillige ziehen' end || case when verm then ' bei Nacht los.' else ' nach ' || ort_name(s.ort) || '.' end, null, now()); end if;
  end if;
  -- 3. ausgewählte Vertraute (auch aus anderen Dörfern, jeder startet bei sich zu Hause)
  if p_wer = 'auswahl' then
    for n in select x.id, x.name, coalesce(v.name, 'der Fremde') vn, (select w.id from welt_orte w where w.village_id = x.village_id limit 1) ort from npcs x join npc_relations r on r.npc_id = x.id and r.player_id = uid left join villages v on v.id = x.village_id
             where x.id = any(coalesce(p_npcs, '{}')) and x.tot_at is null and coalesce(x.zustand, '') <> 'verletzt' and (dipl_stufe(r.sympathy) >= 7 or r.lebensretter)
               and not exists (select 1 from schlacht_teilnehmer t join schlachten sx on sx.id = t.schlacht_id where t.npc_id = x.id and sx.status <> 'vorbei' and t.abgezogen is null) loop
      vort := coalesce(n.ort, heim); mv := case when vort = s.ort then 0 else rt_min(uid, reise_minuten(vort, s.ort)) end;
      if now() + make_interval(mins => mv) > frist then spaet := spaet + 1; continue; end if;
      insert into schlacht_teilnehmer (schlacht_id, seite, typ, npc_id, name, herkunft, kaempfer, modus, ankunft, von_spieler, start_ort, vermummt)
        values (p_id, p_seite, 'npc', n.id, n.name, n.vn, 1, p_modus, now() + make_interval(mins => mv), uid, vort, verm) on conflict do nothing;
      kom := kom + 1;
    end loop;
    txt := kom || case when kom = 1 then ' Vertrauter kommt' else ' Vertraute kommen' end || ' mit.' || case when spaet > 0 then ' ' || spaet || ' wohnen zu weit weg.' else '' end;
  end if;
  if p_ich = 'hier' and kom = 0 then
    if p_wer = 'fragen' then return json_build_object('ok', false, 'text', txt, 'kommen', 0, 'nein', nein); end if;
    raise exception 'So geht niemand los.';
  end if;
  -- 4. der Spieler: dabei, wenn er mitkommt
  if p_ich <> 'hier' then
    if not dabei then
      insert into schlacht_teilnehmer (schlacht_id, seite, typ, player_id, name, herkunft, kaempfer, modus, ankunft, geheim_pp, geheim_text, start_ort, vermummt)
        values (p_id, p_seite, 'spieler', uid, nm, ort_name(heim), 1, p_modus, case when p_ich = 'direkt' then v_an end, gpp, gtxt, heim, verm)
        on conflict (schlacht_id, player_id) where player_id is not null do update set seite = excluded.seite, modus = excluded.modus, ankunft = excluded.ankunft, abgezogen = null, vermummt = excluded.vermummt,
          geheim_pp = schlacht_teilnehmer.geheim_pp + excluded.geheim_pp, geheim_text = coalesce(excluded.geheim_text, schlacht_teilnehmer.geheim_text), erstellt = now();
    end if;
    insert into schlacht_autoreise (schlacht_id, player_id, an) values (p_id, uid, true) on conflict (schlacht_id, player_id) do update set an = true, gestartet = null, gemeldet = null;
    if p_ich = 'direkt' and not dabei then m := sch_aufbruch(uid, s.ort); txt := trim(txt || ' Du gehst von Anfang an mit.'); end if;
    if p_ich = 'nach' then txt := trim(txt || ' Du kommst rechtzeitig nach.'); perform schlacht_autoreise_tick(); end if;
  else txt := trim(txt || ' Du bleibst hier.'); end if;
  if p_modus = 'offen' and sd is null then perform dipl_aendern(heim, case when p_seite = 'V' then s.a_ort else s.v_ort end, -3); end if;
  update schlacht_hilfe set status = 'zugesagt' where schlacht_id = p_id and an = uid;
  return json_build_object('ok', true, 'text', txt, 'minuten', m, 'ankunft', case when p_ich = 'direkt' then v_an end, 'geheim', gtxt, 'kommen', kom, 'nein', nein, 'unwillig', unwillig, 'stimmung', st);
end $f$;

-- Meinung der Leute, die gerade mitziehen (für die Zuneigung nach einer Verpflichtung)
create or replace function public.sch_dorfleute_alt(p_uid uuid, p_id bigint) returns table(npc bigint, will boolean) language sql stable security definer set search_path to 'public' as $f$
  select n.id, (abs(hashtext('aufruf' || p_id || ':' || n.id)) % 1000) / 1000.0
      < least(0.95, greatest(0.05, 0.30 + 0.05 * dipl_stufe(coalesce(r.sympathy, 0)) + (coalesce((n.traits->>'mut')::numeric, 50) - 50) * 0.003 + (coalesce((n.traits->>'treue')::numeric, 50) - 50) * 0.002))
    from schlacht_teilnehmer t join npcs n on n.id = t.npc_id left join npc_relations r on r.npc_id = n.id and r.player_id = p_uid
   where t.schlacht_id = p_id and t.von_spieler = p_uid and n.village_id = mein_dorf(p_uid) and t.abgezogen is null;
$f$;

-- Alte Fassungen der Seite benutzen weiter diesen Aufruf
create or replace function public.schlacht_beitreten(p_id bigint, p_seite text, p_modus text, p_npcs bigint[], p_geheim text) returns json language sql security definer set search_path to 'public' as $f$
  select schlacht_aufruf(p_id, p_seite, p_modus, case when coalesce(array_length(p_npcs, 1), 0) = 0 then 'allein' else 'auswahl' end, p_npcs, 'direkt', p_geheim);
$f$;

-- Eigene Teilnahme jederzeit ändern: hier bleiben, nachkommen, gleich los
create or replace function public.schlacht_teilnahme(p_id bigint, p_wahl text) returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); s schlachten; m int; hq text;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into s from schlachten where id = p_id for update;
  if s.id is null or s.status = 'vorbei' then raise exception 'Dieser Kampf ist schon vorbei.'; end if;
  if p_wahl not in ('hier', 'nach', 'direkt') then raise exception 'Ungültige Wahl.'; end if;
  if sch_seite(p_id, uid) is null then raise exception 'Du gehörst zu keiner Seite.'; end if;
  if p_wahl = 'hier' then
    update schlacht_autoreise set an = false where schlacht_id = p_id and player_id = uid;
    if s.status <> 'kampf' then update schlacht_teilnehmer set abgezogen = now() where schlacht_id = p_id and player_id = uid and modus in ('offen', 'hinterhalt') and abgezogen is null; end if;
    return json_build_object('ok', true, 'text', 'Du bleibst, wo du bist. Die anderen machen das.');
  end if;
  m := sch_reise_min(uid, s.ort); hq := sch_hauptquest(uid);
  if s.status <> 'kampf' and s.prep_bis is not null and now() + make_interval(mins => m) > s.prep_bis then raise exception 'Das schaffst du nicht mehr rechtzeitig: Bis % sind es ca. % Min.', ort_name(s.ort), m; end if;
  if p_wahl = 'direkt' and hq is not null then raise exception 'Deine Hauptgeschichte „%“ geht vor. Danach brichst du von selbst auf, wenn du „Ich komme nach“ wählst.', hq; end if;
  insert into schlacht_teilnehmer (schlacht_id, seite, typ, player_id, name, herkunft, kaempfer, modus, start_ort)
    select p_id, sch_seite(p_id, uid), 'spieler', uid, p.character_name, ort_name(heim_ort(uid)), 1, 'offen', heim_ort(uid) from profiles p
     where p.id = uid and s.status <> 'kampf' and not (uid in (select sch_betroffen(p_id)) or heim_ort(uid) in (coalesce(s.a_ort, ''), coalesce(s.v_ort, '')))
    on conflict (schlacht_id, player_id) where player_id is not null do update set abgezogen = null;
  if p_wahl = 'direkt' then m := sch_aufbruch(uid, s.ort); end if;
  update schlacht_teilnehmer set ankunft = case when p_wahl = 'direkt' then now() + make_interval(mins => m) end where schlacht_id = p_id and player_id = uid and modus <> 'dorf';
  insert into schlacht_autoreise (schlacht_id, player_id, an) values (p_id, uid, true) on conflict (schlacht_id, player_id) do update set an = true, gestartet = null, gemeldet = null;
  if p_wahl = 'nach' then perform schlacht_autoreise_tick(); end if;
  return json_build_object('ok', true, 'minuten', m, 'text', case when p_wahl = 'direkt' then 'Du brichst auf. Ankunft in etwa ' || m || ' Min.' else 'Du kommst rechtzeitig nach. Bis dahin kannst du alles andere tun.' end);
end $f$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_autoreise(bigint, boolean)'::regprocedure);
  if position($n0$then null else schlacht_autoreise.gestartet end, gemeldet = null; -- 191$n0$ in d) = 0 then
    if position($o0$then null else schlacht_autoreise.gestartet end, gemeldet = null;$o0$ in d) = 0 then raise exception 'Patch schlacht_autoreise(bigint, boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$then null else schlacht_autoreise.gestartet end, gemeldet = null;$o0$, $n0$then null else schlacht_autoreise.gestartet end, gemeldet = null; -- 191$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_status()'::regprocedure);
  if position($n0$'dabei', exists (select 1 from schlacht_teilnehmer where schlacht_id = s.id and player_id = uid and abgezogen is null), 'gesandt', (select count(*) from schlacht_teilnehmer where schlacht_id = s.id and von_spieler = uid),
      'hauptquest', sch_hauptquest(uid), 'mein_kampf', (select kampf_mod$n0$ in d) = 0 then
    if position($o0$'mein_kampf', (select kampf_mod$o0$ in d) = 0 then raise exception 'Patch schlacht_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'mein_kampf', (select kampf_mod$o0$, $n0$'dabei', exists (select 1 from schlacht_teilnehmer where schlacht_id = s.id and player_id = uid and abgezogen is null), 'gesandt', (select count(*) from schlacht_teilnehmer where schlacht_id = s.id and von_spieler = uid),
      'hauptquest', sch_hauptquest(uid), 'mein_kampf', (select kampf_mod$n0$);
  end if;
  if position($n1$((t.modus not in ('geheim', 'hinterhalt') and not t.vermummt) or sch_seite(s.id, uid) = 'V'$n1$ in d) = 0 then
    if position($o1$(t.modus not in ('geheim', 'hinterhalt') or sch_seite(s.id, uid) = 'V'$o1$ in d) = 0 then raise exception 'Patch schlacht_status(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$(t.modus not in ('geheim', 'hinterhalt') or sch_seite(s.id, uid) = 'V'$o1$, $n1$((t.modus not in ('geheim', 'hinterhalt') and not t.vermummt) or sch_seite(s.id, uid) = 'V'$n1$);
  end if;
  if position($n2$((t.modus not in ('geheim', 'hinterhalt') and not t.vermummt) or sch_seite(s.id, uid) = 'A'$n2$ in d) = 0 then
    if position($o2$(t.modus not in ('geheim', 'hinterhalt') or sch_seite(s.id, uid) = 'A'$o2$ in d) = 0 then raise exception 'Patch schlacht_status(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$(t.modus not in ('geheim', 'hinterhalt') or sch_seite(s.id, uid) = 'A'$o2$, $n2$((t.modus not in ('geheim', 'hinterhalt') and not t.vermummt) or sch_seite(s.id, uid) = 'A'$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$t.geheim_pp <> 0 loop$n0$ in d) = 0 then
    if position($o0$(t.modus = 'hinterhalt' or t.geheim_pp <> 0) loop
    if x.modus = 'hinterhalt' then f := f || jsonb_build_object('text', 'Hinterhalt: ' || x.name, 'pp', case when x.seite = 'V' then 4 else -4 end, 'verdeckt', true, 'seite', x.seite); end if;$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$(t.modus = 'hinterhalt' or t.geheim_pp <> 0) loop
    if x.modus = 'hinterhalt' then f := f || jsonb_build_object('text', 'Hinterhalt: ' || x.name, 'pp', case when x.seite = 'V' then 4 else -4 end, 'verdeckt', true, 'seite', x.seite); end if;$o0$, $n0$t.geheim_pp <> 0 loop$n0$);
  end if;
  if position($n1$  for x in select t.seite, count(*) n, min(t.name) nm from schlacht_teilnehmer t where t.schlacht_id = p_id and t.modus = 'hinterhalt' and t.abgezogen is null group by t.seite loop
    f := f || jsonb_build_object('text', 'Hinterhalt: ' || case when x.n = 1 then x.nm else x.n || ' Leute' end, 'pp', case when x.seite = 'V' then 1 else -1 end * least(10, 4 + x.n / 4), 'verdeckt', true, 'seite', x.seite);
  end loop;
  if s.art = 'belagerung' and s.v_ort is not null then
    vid :=$n1$ in d) = 0 then
    if position($o1$  if s.art = 'belagerung' and s.v_ort is not null then
    vid :=$o1$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  if s.art = 'belagerung' and s.v_ort is not null then
    vid :=$o1$, $n1$  for x in select t.seite, count(*) n, min(t.name) nm from schlacht_teilnehmer t where t.schlacht_id = p_id and t.modus = 'hinterhalt' and t.abgezogen is null group by t.seite loop
    f := f || jsonb_build_object('text', 'Hinterhalt: ' || case when x.n = 1 then x.nm else x.n || ' Leute' end, 'pp', case when x.seite = 'V' then 1 else -1 end * least(10, 4 + x.n / 4), 'verdeckt', true, 'seite', x.seite);
  end loop;
  if s.art = 'belagerung' and s.v_ort is not null then
    vid :=$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.schlacht_dank(bigint, boolean)'::regprocedure);
  if position($n0$select distinct on (coalesce(t.player_id, t.von_spieler)) coalesce(t.player_id, t.von_spieler) uid,$n0$ in d) = 0 then
    if position($o0$select distinct on (t.player_id) t.player_id uid,$o0$ in d) = 0 then raise exception 'Patch schlacht_dank(bigint, boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$select distinct on (t.player_id) t.player_id uid,$o0$, $n0$select distinct on (coalesce(t.player_id, t.von_spieler)) coalesce(t.player_id, t.von_spieler) uid,$n0$);
  end if;
  if position($n1$coalesce(t.player_id, t.von_spieler) is not null and t.abgezogen is null and t.seite in ('A', 'V') order by coalesce(t.player_id, t.von_spieler),$n1$ in d) = 0 then
    if position($o1$t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V') order by t.player_id,$o1$ in d) = 0 then raise exception 'Patch schlacht_dank(bigint, boolean): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V') order by t.player_id,$o1$, $n1$coalesce(t.player_id, t.von_spieler) is not null and t.abgezogen is null and t.seite in ('A', 'V') order by coalesce(t.player_id, t.von_spieler),$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.hilfe_kaempfer(bigint, uuid, integer)'::regprocedure);
  if position($n0$herkunft, kaempfer, modus, ankunft, von_spieler, start_ort)
    values (p_schlacht, sd, 'ort', 'Bewaffnete aus ' || hn, hn, p_anzahl, 'offen', v_an, uid, heim);$n0$ in d) = 0 then
    if position($o0$herkunft, kaempfer, modus, ankunft)
    values (p_schlacht, sd, 'ort', 'Bewaffnete aus ' || hn, hn, p_anzahl, 'offen', v_an);$o0$ in d) = 0 then raise exception 'Patch hilfe_kaempfer(bigint, uuid, integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$herkunft, kaempfer, modus, ankunft)
    values (p_schlacht, sd, 'ort', 'Bewaffnete aus ' || hn, hn, p_anzahl, 'offen', v_an);$o0$, $n0$herkunft, kaempfer, modus, ankunft, von_spieler, start_ort)
    values (p_schlacht, sd, 'ort', 'Bewaffnete aus ' || hn, hn, p_anzahl, 'offen', v_an, uid, heim);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_schlacht_rufen(bigint)'::regprocedure);
  if position($n0$m record; txt text; nm text; hm text := heim_ort(auth.uid()); mm int;
$n0$ in d) = 0 then
    if position($o0$m record; txt text; nm text;
$o0$ in d) = 0 then raise exception 'Patch gilde_schlacht_rufen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$m record; txt text; nm text;
$o0$, $n0$m record; txt text; nm text; hm text := heim_ort(auth.uid()); mm int;
$n0$);
  end if;
  if position($n1$  select * into g from gilden where id = gid;
  mm := case when hm is null or hm = s.ort then 0 else rt_min(uid, reise_minuten(hm, s.ort)) end;
  if now() + make_interval(mins => mm) > coalesce(s.prep_bis, now() + interval '12 hours') then raise exception 'Deine Leute kämen zu spät: Der Weg dauert ca. % Min.', mm; end if;
$n1$ in d) = 0 then
    if position($o1$  select * into g from gilden where id = gid;
$o1$ in d) = 0 then raise exception 'Patch gilde_schlacht_rufen(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  select * into g from gilden where id = gid;
$o1$, $n1$  select * into g from gilden where id = gid;
  mm := case when hm is null or hm = s.ort then 0 else rt_min(uid, reise_minuten(hm, s.ort)) end;
  if now() + make_interval(mins => mm) > coalesce(s.prep_bis, now() + interval '12 hours') then raise exception 'Deine Leute kämen zu spät: Der Weg dauert ca. % Min.', mm; end if;
$n1$);
  end if;
  if position($n2$kaempfer, modus, ankunft, start_ort, vermummt) values (p_id, sd, 'ort', nm, 'gilde#' || gid, kf, 'offen', now() + make_interval(mins => mm), hm, g.geheim);$n2$ in d) = 0 then
    if position($o2$kaempfer, modus, ankunft) values (p_id, sd, 'ort', nm, 'gilde#' || gid, kf, 'offen', now());$o2$ in d) = 0 then raise exception 'Patch gilde_schlacht_rufen(bigint): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$kaempfer, modus, ankunft) values (p_id, sd, 'ort', nm, 'gilde#' || gid, kf, 'offen', now());$o2$, $n2$kaempfer, modus, ankunft, start_ort, vermummt) values (p_id, sd, 'ort', nm, 'gilde#' || gid, kf, 'offen', now() + make_interval(mins => mm), hm, g.geheim);$n2$);
  end if;
  if position($n3$case when mm > 0 then ' Leute sind unterwegs und in etwa ' || mm || ' Min. da.' else ' Leute stehen jetzt an deiner Seite.' end$n3$ in d) = 0 then
    if position($o3$' Leute stehen jetzt an deiner Seite.'$o3$ in d) = 0 then raise exception 'Patch gilde_schlacht_rufen(bigint): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$' Leute stehen jetzt an deiner Seite.'$o3$, $n3$case when mm > 0 then ' Leute sind unterwegs und in etwa ' || mm || ' Min. da.' else ' Leute stehen jetzt an deiner Seite.' end$n3$);
  end if;
  execute d;
end $p$;


-- ───────── Weltkarte: Truppen und Vermummte ─────────
-- Vermummte warten abseits des Kampfortes, auf der Seite, von der sie kommen
create or replace function public.vermummt_platz(p_von text, p_ort text, p_samen text) returns jsonb language sql stable security definer set search_path to 'public' as $f$
  select jsonb_build_object('x', round(b.x + cos(w) * r), 'y', round(b.y + sin(w) * r * 0.8)) from (
    select b.x, b.y, atan2((a.y - b.y)::float8, (a.x - b.x)::float8) + ((abs(hashtext(p_samen || 'w')) % 100) - 50) / 70.0 w, 165 + abs(hashtext(p_samen || 'r')) % 50 r from welt_orte a, welt_orte b where a.id = p_von and b.id = p_ort) b;
$f$;
-- Für Außenstehende: nur ein kurzes Wegstück (jetzt bis in drei Minuten), abseits der Straßen, ohne Ziel und Namen
create or replace function public.vermummt_spur(p_a jsonb, p_b jsonb, p_ab timestamptz, p_bis timestamptz, p_samen text, p_t timestamptz) returns jsonb language sql immutable set search_path to 'public' as $f$
  select jsonb_build_object('x', round(ax + dx * f - dy * bogen, 1), 'y', round(ay + dy * f + dx * bogen, 1)) from (
    select ax, ay, dx, dy, f, (sin(pi() * f))::numeric * ((abs(hashtext(p_samen)) % 200) - 100) / 100.0 * 0.14 bogen from (
      select (p_a->>'x')::numeric ax, (p_a->>'y')::numeric ay, (p_b->>'x')::numeric - (p_a->>'x')::numeric dx, (p_b->>'y')::numeric - (p_a->>'y')::numeric dy,
        least(1, greatest(0, extract(epoch from p_t - p_ab) / greatest(1, extract(epoch from p_bis - p_ab)))) f) q) z;
$f$;

create or replace function public.welt_vermummte(p_uid uuid) returns json language sql stable security definer set search_path to 'public' as $f$
  with tr as (
    select 's' || t.schlacht_id || t.seite || coalesce(t.start_ort, '') || extract(epoch from date_trunc('minute', t.erstellt))::bigint k, min(t.erstellt) ab, max(t.ankunft) bis, sum(case when t.typ = 'ort' then t.kaempfer else 1 end)::int n,
           t.start_ort von, s.ort nach, t.schlacht_id sid, t.seite, bool_or(t.herkunft = 'gilde#' || gilde_von(p_uid)) gilde
      from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
     where t.vermummt and s.status in ('angekuendigt', 'vorbereitung') and t.abgezogen is null and t.ankunft is not null and t.start_ort is not null and t.start_ort <> s.ort
     group by t.schlacht_id, t.seite, t.start_ort, date_trunc('minute', t.erstellt), s.ort),
  a as (select tr.*, jsonb_build_object('x', o.x, 'y', o.y) pa, vermummt_platz(tr.von, tr.nach, tr.k) pb, (sch_seite(tr.sid, p_uid) = tr.seite or coalesce(tr.gilde, false)) innen, z.name ziel from tr join welt_orte o on o.id = tr.von join welt_orte z on z.id = tr.nach),
  mi as (
    select 'g' || m.id k, m.start, m.ende, array_length(m.mitglieder, 1) n, least(extract(epoch from (m.ende - m.start)) / 60 * 0.35, greatest(10, reise_minuten(h.id, o.id)))::numeric rm,
           jsonb_build_object('x', h.x, 'y', h.y) pa, vermummt_platz(h.id, o.id, 'g' || m.id) pb
      from gilde_missionen m join gilden g on g.id = m.gilde_id join welt_orte o on o.id = m.ort join welt_orte h on h.id = coalesce(heim_ort(m.von), m.ort)
     where m.status = 'laeuft' and (g.geheim or m.vorlage = 'geheimauftrag') and m.gilde_id is distinct from gilde_von(p_uid) and h.id <> o.id),
  alle as (
    select substr(md5(k), 1, 10) id, n, pa, pb, ab, bis, k, innen, ziel from a
    union all select substr(md5(k), 1, 10), n, case when now() < ende - make_interval(mins => rm::int) then pa else pb end, case when now() < ende - make_interval(mins => rm::int) then pb else pa end,
      case when now() < ende - make_interval(mins => rm::int) then start else ende - make_interval(mins => rm::int) end, case when now() < ende - make_interval(mins => rm::int) then start + make_interval(mins => rm::int) else ende end, k, false, null from mi)
  select coalesce(json_agg(json_build_object('id', id, 'gr', case when n <= 5 then 1 when n <= 15 then 2 else 3 end, 'p0', vermummt_spur(pa, pb, ab, bis, k, now()), 'p1', vermummt_spur(pa, pb, ab, bis, k, now() + interval '3 minutes'),
     'ab', now(), 'bis', now() + interval '3 minutes', 'geht', bis > now(),
     'eigen', case when innen then json_build_object('anzahl', n, 'ziel', ziel, 'bis', bis, 'von_pos', pa, 'nach_pos', pb, 'los', ab) end)), '[]'::json) from alle;
$f$;

-- Ein Anführer im Hinterhalt ist für Außenstehende nicht auf der Karte zu sehen
create or replace function public.spieler_vermummt(p_uid uuid) returns boolean language sql stable security definer set search_path to 'public' as $f$
  select coalesce(auth.uid() <> p_uid, false) and exists (select 1 from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id where t.player_id = p_uid and t.vermummt and t.abgezogen is null and s.status in ('angekuendigt', 'vorbereitung')
    and sch_seite(s.id, auth.uid()) is distinct from t.seite and sch_vor_ort(p_uid, s.ort));
$f$;
update public.schlacht_teilnehmer t set vermummt = true from public.schlachten s where s.id = t.schlacht_id and s.status <> 'vorbei' and t.modus in ('hinterhalt', 'geheim') and not t.vermummt;
update public.schlacht_teilnehmer t set start_ort = coalesce(heim_ort(t.player_id), (select w.id from public.welt_orte w where w.id = t.herkunft or w.name = t.herkunft order by (w.id = t.herkunft) desc limit 1)) from public.schlachten s where s.id = t.schlacht_id and s.status <> 'vorbei' and t.start_ort is null;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_spieler(uuid, text, boolean)'::regprocedure);
  if position($n0$  nm := (select character_name from profiles where id = p_uid);
  if not coalesce(p_ich, false) and spieler_vermummt(p_uid) then return json_build_object('name', nm, 'ich', false, 'ort', p_ort, 'unterwegs', null); end if;
$n0$ in d) = 0 then
    if position($o0$  nm := (select character_name from profiles where id = p_uid);
$o0$ in d) = 0 then raise exception 'Patch welt_spieler(uuid, text, boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  nm := (select character_name from profiles where id = p_uid);
$o0$, $n0$  nm := (select character_name from profiles where id = p_uid);
  if not coalesce(p_ich, false) and spieler_vermummt(p_uid) then return json_build_object('name', nm, 'ich', false, 'ort', p_ort, 'unterwegs', null); end if;
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$'anzahl', z.anzahl, 'gr', case when z.anzahl <= 5 then 1 when z.anzahl <= 15 then 2 else 3 end, 'name', z.name,$n0$ in d) = 0 then
    if position($o0$'anzahl', z.anzahl, 'name', z.name,$o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'anzahl', z.anzahl, 'name', z.name,$o0$, $n0$'anzahl', z.anzahl, 'gr', case when z.anzahl <= 5 then 1 when z.anzahl <= 15 then 2 else 3 end, 'name', z.name,$n0$);
  end if;
  if position($n1$      -- eine Truppe je Herkunft und Aufbruch; ein Spieler allein ist als eigene Figur zu sehen, Vermummte stehen unter „vermummte“
      from (select min(t.id)::text id, 'tn' typ, t.von, t.nach, min(t.erstellt) ab, max(t.ankunft) bis, sum(t.anz)::int anzahl,
                   case when count(*) = 1 then min(t.name) when count(*) filter (where t.typ = 'spieler') > 0 then string_agg(t.name, ' und ') filter (where t.typ = 'spieler') || ' mit Leuten aus ' || ort_name(t.von) else 'Truppe aus ' || ort_name(t.von) end name,
                   t.seite, null::text farbe, bool_or(coalesce(t.player_id = uid or t.von_spieler = uid, false)) ich
              from (select tt.*, s.ort nach, case when tt.typ = 'ort' then tt.kaempfer else 1 end anz,
                           coalesce(tt.start_ort, (select w.id from welt_orte w where w.id = tt.herkunft or w.name = tt.herkunft order by (w.id = tt.herkunft) desc limit 1), heim_ort(tt.player_id)) von
                      from schlacht_teilnehmer tt join schlachten s on s.id = tt.schlacht_id
                     where s.status <> 'vorbei' and tt.ankunft > now() - interval '1 minute' and tt.erstellt is not null and not tt.vermummt and tt.abgezogen is null) t
             group by t.schlacht_id, t.seite, t.von, t.nach, date_trunc('minute', t.erstellt), date_trunc('minute', t.ankunft) having count(*) filter (where t.typ <> 'spieler') > 0
            union all$n1$ in d) = 0 then
    if position($o1$      from (select t.id::text id, 'tn' typ, coalesce((select w.id from welt_orte w where w.id = t.herkunft or w.name = t.herkunft order by (w.id = t.herkunft) desc limit 1), heim_ort(t.player_id)) von, s.ort nach,
                   t.erstellt ab, t.ankunft bis, t.kaempfer anzahl, t.name, t.seite, null::text farbe, coalesce(t.player_id = uid, false) ich
              from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
             where s.status <> 'vorbei' and t.ankunft is not null and t.ankunft > now() - interval '1 minute' and t.erstellt is not null
            union all$o1$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$      from (select t.id::text id, 'tn' typ, coalesce((select w.id from welt_orte w where w.id = t.herkunft or w.name = t.herkunft order by (w.id = t.herkunft) desc limit 1), heim_ort(t.player_id)) von, s.ort nach,
                   t.erstellt ab, t.ankunft bis, t.kaempfer anzahl, t.name, t.seite, null::text farbe, coalesce(t.player_id = uid, false) ich
              from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
             where s.status <> 'vorbei' and t.ankunft is not null and t.ankunft > now() - interval '1 minute' and t.erstellt is not null
            union all$o1$, $n1$      -- eine Truppe je Herkunft und Aufbruch; ein Spieler allein ist als eigene Figur zu sehen, Vermummte stehen unter „vermummte“
      from (select min(t.id)::text id, 'tn' typ, t.von, t.nach, min(t.erstellt) ab, max(t.ankunft) bis, sum(t.anz)::int anzahl,
                   case when count(*) = 1 then min(t.name) when count(*) filter (where t.typ = 'spieler') > 0 then string_agg(t.name, ' und ') filter (where t.typ = 'spieler') || ' mit Leuten aus ' || ort_name(t.von) else 'Truppe aus ' || ort_name(t.von) end name,
                   t.seite, null::text farbe, bool_or(coalesce(t.player_id = uid or t.von_spieler = uid, false)) ich
              from (select tt.*, s.ort nach, case when tt.typ = 'ort' then tt.kaempfer else 1 end anz,
                           coalesce(tt.start_ort, (select w.id from welt_orte w where w.id = tt.herkunft or w.name = tt.herkunft order by (w.id = tt.herkunft) desc limit 1), heim_ort(tt.player_id)) von
                      from schlacht_teilnehmer tt join schlachten s on s.id = tt.schlacht_id
                     where s.status <> 'vorbei' and tt.ankunft > now() - interval '1 minute' and tt.erstellt is not null and not tt.vermummt and tt.abgezogen is null) t
             group by t.schlacht_id, t.seite, t.von, t.nach, date_trunc('minute', t.erstellt), date_trunc('minute', t.ankunft) having count(*) filter (where t.typ <> 'spieler') > 0
            union all$n1$);
  end if;
  if position($n2$s.a_ort is not null and s.a_ort <> s.ort and not sch_echt(s)) z$n2$ in d) = 0 then
    if position($o2$s.a_ort is not null and s.a_ort <> s.ort) z$o2$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$s.a_ort is not null and s.a_ort <> s.ort) z$o2$, $n2$s.a_ort is not null and s.a_ort <> s.ort and not sch_echt(s)) z$n2$);
  end if;
  if position($n3$    'vermummte', welt_vermummte(uid),
    -- Heerlager: vor bevorstehenden$n3$ in d) = 0 then
    if position($o3$    -- Heerlager: vor bevorstehenden$o3$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$    -- Heerlager: vor bevorstehenden$o3$, $n3$    'vermummte', welt_vermummte(uid),
    -- Heerlager: vor bevorstehenden$n3$);
  end if;
  execute d;
end $p$;


revoke execute on function public.bau_nachruecken(bigint), public.spieler_kartenpos(uuid), public.sch_reise_min(uuid, text), public.sch_hauptquest(uuid), public.sch_aufbruch(uuid, text), public.schlacht_autoreise_tick(), public.sch_seite(bigint, uuid),
  public.sch_dorfleute(uuid, bigint), public.sch_dorfleute_alt(uuid, bigint), public.vermummt_platz(text, text, text), public.vermummt_spur(jsonb, jsonb, timestamptz, timestamptz, text, timestamptz), public.welt_vermummte(uuid), public.spieler_vermummt(uuid) from public, anon, authenticated;
revoke execute on function public.schlacht_dorf_info(bigint), public.schlacht_aufruf(bigint, text, text, text, bigint[], text, text), public.schlacht_beitreten(bigint, text, text, bigint[], text), public.schlacht_teilnahme(bigint, text) from public, anon;
grant execute on function public.schlacht_dorf_info(bigint), public.schlacht_aufruf(bigint, text, text, text, bigint[], text, text), public.schlacht_beitreten(bigint, text, text, bigint[], text), public.schlacht_teilnahme(bigint, text) to authenticated;
