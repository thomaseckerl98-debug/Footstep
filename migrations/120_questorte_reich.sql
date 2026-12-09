-- 120: Questorte im Reich, Kurznamen (erzeugt von tools/m120.py)
create or replace function reich_kurz(p_name text) returns text language sql immutable set search_path = public as $$
  select coalesce(nullif(array_to_string((regexp_split_to_array(regexp_replace(regexp_replace(btrim(p_name),
    '^(Königreich|Reich|Grafschaft|Mark|Bund|Herzogtum|Fürstentum|Freistaat|Stämme|Stamm|Rat|Orden)\s+', '', 'i'),
    '^((der|die|das|des|den|dem|von|vom|zu|zur|zum|am|im)\s+)+', '', 'i'), '\s+'))[1:2], ' '), ''), p_name); $$;
update welt_reiche set kurz = 'Wellige Geselligen' where id = 'r_f2c706b2';

-- Wie viele Aufträge ein Spieler in einem Ort schon erledigt hat
-- Abenteuer, die zu einem Ort gehören (Fundort, Startort oder Quest-ID endet auf _<ort>, z. B. e_wrack), plus Taten dort (Wochen-Aktionen)
create or replace function ort_auftraege_erledigt(p_uid uuid, p_ort text) returns integer language sql stable security definer set search_path = public as $$
  select ((select count(*) from quest_runs q join quest_templates t on t.id = q.quest_id
            where q.player_id = p_uid and q.status = 'fertig' and (t.fundort = p_ort or q.flags->>'start_ort' = p_ort or t.id ~ ('_' || p_ort || '$')))
        + (select count(*) from sonder_nutzung n where n.player_id = p_uid and n.ort = p_ort))::int; $$;

-- Macht eines Reichs: Orte mit Bewohnern wie bisher, jeder Questort +15
create or replace function reich_macht(p_reich text) returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(sum(case when art = 'sonder' then 15 else einwohner + 30 end), 0) from welt_orte where reich = p_reich; $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_uebernehmen(text,text,text,boolean)'::regprocedure);
  if position($n0$reich_kurz(p_name)$n0$ in d) = 0 then
    if position($o0$split_part(regexp_replace(p_name, '^(Königreich|Reich|Grafschaft|Mark|Bund|Herzogtum|Fürstentum)\s+', '', 'i'), ' ', 1)$o0$ in d) = 0 then raise exception 'Patch reich_uebernehmen(text,text,text,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$split_part(regexp_replace(p_name, '^(Königreich|Reich|Grafschaft|Mark|Bund|Herzogtum|Fürstentum)\s+', '', 'i'), ' ', 1)$o0$, $n0$reich_kurz(p_name)$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladung_info(text)'::regprocedure);
  if position($n0$  elsif o.art not in ('dorf', 'kloster', 'sonder') then grund := 'Städte und Burgen lassen sich nicht einladen – höchstens erobern.';$n0$ in d) = 0 then
    if position($o0$  elsif o.art not in ('dorf', 'kloster') then grund := 'Städte und Burgen lassen sich nicht einladen – höchstens erobern.';$o0$ in d) = 0 then raise exception 'Patch reich_einladung_info(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  elsif o.art not in ('dorf', 'kloster') then grund := 'Städte und Burgen lassen sich nicht einladen – höchstens erobern.';$o0$, $n0$  elsif o.art not in ('dorf', 'kloster', 'sonder') then grund := 'Städte und Burgen lassen sich nicht einladen – höchstens erobern.';$n0$);
  end if;
  if position($n1$    'abwaegung', ab, 'hier', spieler_ort_jetzt(uid) = p_ort, 'questort', o.art = 'sonder', 'erledigt', ort_auftraege_erledigt(uid, p_ort), 'vertraut', o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3,$n1$ in d) = 0 then
    if position($o1$    'abwaegung', ab, 'hier', spieler_ort_jetzt(uid) = p_ort,$o1$ in d) = 0 then raise exception 'Patch reich_einladung_info(text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    'abwaegung', ab, 'hier', spieler_ort_jetzt(uid) = p_ort,$o1$, $n1$    'abwaegung', ab, 'hier', spieler_ort_jetzt(uid) = p_ort, 'questort', o.art = 'sonder', 'erledigt', ort_auftraege_erledigt(uid, p_ort), 'vertraut', o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3,$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_abwaegung(text,text,uuid)'::regprocedure);
  if position($n0$  -- Was man hier schon für die Leute getan hat
  n := ort_auftraege_erledigt(p_uid, p_ort);
  if n > 0 then f := f || jsonb_build_object('text', n || case when n = 1 then ' Auftrag' else ' Aufträge' end || ' hier schon erledigt', 'pp', least(24, n * 6)); end if;
  -- Überzeugung durch Gesandte, Besuche und Aufträge
$n0$ in d) = 0 then
    if position($o0$  -- Überzeugung durch Gesandte, Besuche und Aufträge
$o0$ in d) = 0 then raise exception 'Patch reich_abwaegung(text,text,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Überzeugung durch Gesandte, Besuche und Aufträge
$o0$, $n0$  -- Was man hier schon für die Leute getan hat
  n := ort_auftraege_erledigt(p_uid, p_ort);
  if n > 0 then f := f || jsonb_build_object('text', n || case when n = 1 then ' Auftrag' else ' Aufträge' end || ' hier schon erledigt', 'pp', least(24, n * 6)); end if;
  -- Überzeugung durch Gesandte, Besuche und Aufträge
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladen_kandidaten()'::regprocedure);
  if position($n0$where o.reich <> mr and o.art in ('dorf', 'kloster', 'sonder') order by 4 limit 16) k);$n0$ in d) = 0 then
    if position($o0$where o.reich <> mr and o.art in ('dorf', 'kloster') order by 4 limit 12) k);$o0$ in d) = 0 then raise exception 'Patch reich_einladen_kandidaten(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$where o.reich <> mr and o.art in ('dorf', 'kloster') order by 4 limit 12) k);$o0$, $n0$where o.reich <> mr and o.art in ('dorf', 'kloster', 'sonder') order by 4 limit 16) k);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_werben(text,text)'::regprocedure);
  if position($n0$    update reich_einladung set status = 'bedenkzeit', antwort_ab = now() + case when meister is not null then interval '3 days' when o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3 then interval '0 minutes' else interval '3 hours' end where id = e.id;
    if meister is null and o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3 then
      perform reich_einladung_tick();
      return json_build_object('ok', true, 'text', case when (select status from reich_einladung where id = e.id) = 'beigetreten' then 'Man kennt dich in ' || o.name || '. Ohne langes Zögern schließen sie sich deinem Reich an.' else 'Man kennt dich in ' || o.name || ' – aber diesmal winken sie ab. Frag in zwei Tagen wieder.' end);
    end if;$n0$ in d) = 0 then
    if position($o0$    update reich_einladung set status = 'bedenkzeit', antwort_ab = now() + case when meister is not null then interval '3 days' else interval '3 hours' end where id = e.id;$o0$ in d) = 0 then raise exception 'Patch reich_werben(text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    update reich_einladung set status = 'bedenkzeit', antwort_ab = now() + case when meister is not null then interval '3 days' else interval '3 hours' end where id = e.id;$o0$, $n0$    update reich_einladung set status = 'bedenkzeit', antwort_ab = now() + case when meister is not null then interval '3 days' when o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3 then interval '0 minutes' else interval '3 hours' end where id = e.id;
    if meister is null and o.art = 'sonder' and ort_auftraege_erledigt(uid, p_ort) >= 3 then
      perform reich_einladung_tick();
      return json_build_object('ok', true, 'text', case when (select status from reich_einladung where id = e.id) = 'beigetreten' then 'Man kennt dich in ' || o.name || '. Ohne langes Zögern schließen sie sich deinem Reich an.' else 'Man kennt dich in ' || o.name || ' – aber diesmal winken sie ab. Frag in zwei Tagen wieder.' end);
    end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.trg_quest_ansehen()'::regprocedure);
  if position($n0$      where von = new.player_id and status = 'werben' and (ort in (t.fundort, new.flags->>'start_ort') or t.id ~ ('_' || ort || '$'));$n0$ in d) = 0 then
    if position($o0$      where von = new.player_id and status = 'werben' and ort in (t.fundort, new.flags->>'start_ort');$o0$ in d) = 0 then raise exception 'Patch trg_quest_ansehen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      where von = new.player_id and status = 'werben' and ort in (t.fundort, new.flags->>'start_ort');$o0$, $n0$      where von = new.player_id and status = 'werben' and (ort in (t.fundort, new.flags->>'start_ort') or t.id ~ ('_' || ort || '$'));$n0$);
  end if;
  if position($n1$    if reich_von(new.player_id) <> 'frei' and exists (select 1 from welt_orte w where w.reich = reich_von(new.player_id) and (w.id = t.fundort or (w.art = 'sonder' and t.id ~ ('_' || w.id || '$')))) then update profiles set ruhm = coalesce(ruhm, 0) + 1 where id = new.player_id; end if;
    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter
$n1$ in d) = 0 then
    if position($o1$    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter
$o1$ in d) = 0 then raise exception 'Patch trg_quest_ansehen(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter
$o1$, $n1$    if reich_von(new.player_id) <> 'frei' and exists (select 1 from welt_orte w where w.reich = reich_von(new.player_id) and (w.id = t.fundort or (w.art = 'sonder' and t.id ~ ('_' || w.id || '$')))) then update profiles set ruhm = coalesce(ruhm, 0) + 1 where id = new.player_id; end if;
    -- Wer in einem fremden Ort hilft, macht sein Dorf dort bekannter
$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sonder_aktion(text,text)'::regprocedure);
  if position($n0$  if exists (select 1 from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - case when o.reich <> 'frei' and o.reich = reich_von(uid) then interval '3 days' else interval '7 days' end) then
    raise exception '%', case when o.reich <> 'frei' and o.reich = reich_von(uid) then 'Das hast du hier vor Kurzem schon getan. Im eigenen Reich geht es alle drei Tage wieder.' else 'Das hast du diese Woche hier schon getan. Komm in ein paar Tagen wieder.' end; end if;$n0$ in d) = 0 then
    if position($o0$  if exists (select 1 from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - interval '7 days') then raise exception 'Das hast du diese Woche hier schon getan. Komm in ein paar Tagen wieder.'; end if;$o0$ in d) = 0 then raise exception 'Patch sonder_aktion(text,text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if exists (select 1 from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - interval '7 days') then raise exception 'Das hast du diese Woche hier schon getan. Komm in ein paar Tagen wieder.'; end if;$o0$, $n0$  if exists (select 1 from sonder_nutzung where player_id = uid and ort = p_ort and at > now() - case when o.reich <> 'frei' and o.reich = reich_von(uid) then interval '3 days' else interval '7 days' end) then
    raise exception '%', case when o.reich <> 'frei' and o.reich = reich_von(uid) then 'Das hast du hier vor Kurzem schon getan. Im eigenen Reich geht es alle drei Tage wieder.' else 'Das hast du diese Woche hier schon getan. Komm in ein paar Tagen wieder.' end; end if;$n0$);
  end if;
  if position($n1$  insert into sonder_nutzung (player_id, ort, wahl) values (uid, p_ort, p_wahl);
  update reich_einladung set ueberzeugung = least(60, ueberzeugung + 6), log = log || jsonb_build_array(jsonb_build_object('at', now(), 'text', 'Du hast in ' || o.name || ' mit angepackt (+6 Überzeugung).')) where von = uid and ort = p_ort and status = 'werben';$n1$ in d) = 0 then
    if position($o1$  insert into sonder_nutzung (player_id, ort, wahl) values (uid, p_ort, p_wahl);$o1$ in d) = 0 then raise exception 'Patch sonder_aktion(text,text): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  insert into sonder_nutzung (player_id, ort, wahl) values (uid, p_ort, p_wahl);$o1$, $n1$  insert into sonder_nutzung (player_id, ort, wahl) values (uid, p_ort, p_wahl);
  update reich_einladung set ueberzeugung = least(60, ueberzeugung + 6), log = log || jsonb_build_array(jsonb_build_object('at', now(), 'text', 'Du hast in ' || o.name || ' mit angepackt (+6 Überzeugung).')) where von = uid and ort = p_ort and status = 'werben';$n1$);
  end if;
  execute d;
end $p$;
