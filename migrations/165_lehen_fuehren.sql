
alter table public.welt_orte add column if not exists leitlinie text not null default 'ausgewogen';
alter table public.welt_orte add column if not exists abgaben_pause timestamptz;
do $c$ begin
  if not exists (select 1 from pg_constraint where conname = 'welt_orte_leitlinie_chk') then
    alter table public.welt_orte add constraint welt_orte_leitlinie_chk check (leitlinie in ('ausgewogen', 'wachstum', 'wohlstand', 'wehr', 'abgaben', 'spezial'));
  end if;
end $c$;

create table if not exists public.lehen_anliegen (
  id bigserial primary key,
  herr uuid not null references public.profiles(id) on delete cascade,
  art text not null,
  orte text[] not null,
  titel text not null,
  text text not null,
  optionen jsonb not null,
  frist timestamptz not null,
  wahl int,
  durch text,
  ergebnis text,
  erstellt timestamptz not null default now(),
  entschieden timestamptz
);
create index if not exists lehen_anliegen_herr_idx on public.lehen_anliegen (herr, erstellt desc);
alter table public.lehen_anliegen enable row level security;


create or replace function public.lehen_fuehrung(o public.welt_orte) returns numeric language sql stable security definer set search_path = public as $$
  select case
    when o.statthalter_spieler is not null then 1.0
    when o.statthalter_npc is not null and exists (select 1 from npcs n where n.id = o.statthalter_npc and n.tot_at is null)
      then 0.85 + 0.05 * (least(10, greatest(7, dipl_stufe(coalesce((select r.sympathy from npc_relations r where r.npc_id = o.statthalter_npc and r.player_id = o.herr), 0)))) - 7)
    else 0.6 end;
$$;
create or replace function public.lehen_statthalter_name(o public.welt_orte) returns text language sql stable security definer set search_path = public as $$
  select coalesce((select name from npcs where id = o.statthalter_npc and tot_at is null), (select character_name from profiles where id = o.statthalter_spieler), 'Der Dorfrat');
$$;
create or replace function public.lehen_ll_gewicht(p_ll text, p_art text) returns numeric language sql immutable as $$
  select case coalesce(p_ll, 'ausgewogen')
    when 'wachstum' then case p_art when 'haus' then 3 else 1 end
    when 'wohlstand' then case when p_art in ('brunnen', 'scheune', 'muehle', 'markt', 'kapelle') then 2.5 else 1 end
    when 'wehr' then case when p_art in ('palisade', 'wachturm') then 4 else 1 end
    when 'spezial' then case p_art when 'spezial' then 3.5 else 1 end
    when 'abgaben' then case p_art when 'scheune' then 1.5 when 'haus' then 1.2 else 1 end
    else 1 end::numeric;
$$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ki_vorhaben_waehlen(welt_orte)'::regprocedure);
  if position($n0$  if o.herr is not null and o.leitlinie = 'wehr' and not weiler then
    if o.mauer = 0 and not drohung and o.haeuser < 12 then k := k || jsonb_build_array(jsonb_build_object('art', 'palisade', 'name', 'eine Palisade', 'aufwand', 2.0, 'w', 1)); end if;
    if o.mauer >= 1 and coalesce(o.tuerme, 0) < 2 then k := k || jsonb_build_array(jsonb_build_object('art', 'wachturm', 'name', 'einen Wachturm', 'aufwand', 1.8, 'w', 1)); end if;
  end if;
  return (select e from jsonb_array_elements(k) e order by -ln(random()) / ((e->>'w')::numeric * case when o.herr is not null then lehen_ll_gewicht(o.leitlinie, e->>'art') else 1 end) limit 1);$n0$ in d) = 0 then
    if position($o0$  return (select e from jsonb_array_elements(k) e order by -ln(random()) / (e->>'w')::numeric limit 1);$o0$ in d) = 0 then raise exception 'Patch ki_vorhaben_waehlen(welt_orte): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  return (select e from jsonb_array_elements(k) e order by -ln(random()) / (e->>'w')::numeric limit 1);$o0$, $n0$  if o.herr is not null and o.leitlinie = 'wehr' and not weiler then
    if o.mauer = 0 and not drohung and o.haeuser < 12 then k := k || jsonb_build_array(jsonb_build_object('art', 'palisade', 'name', 'eine Palisade', 'aufwand', 2.0, 'w', 1)); end if;
    if o.mauer >= 1 and coalesce(o.tuerme, 0) < 2 then k := k || jsonb_build_array(jsonb_build_object('art', 'wachturm', 'name', 'einen Wachturm', 'aufwand', 1.8, 'w', 1)); end if;
  end if;
  return (select e from jsonb_array_elements(k) e order by -ln(random()) / ((e->>'w')::numeric * case when o.herr is not null then lehen_ll_gewicht(o.leitlinie, e->>'art') else 1 end) limit 1);$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.ki_doerfer_leben()'::regprocedure);
  if position($n0$for o in select * from welt_orte where village_id is null and art in ('dorf', 'kloster') loop$n0$ in d) = 0 then
    if position($o0$for o in select * from welt_orte where village_id is null and art in ('dorf', 'kloster') and herr is null loop$o0$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$for o in select * from welt_orte where village_id is null and art in ('dorf', 'kloster') and herr is null loop$o0$, $n0$for o in select * from welt_orte where village_id is null and art in ('dorf', 'kloster') loop$n0$);
  end if;
  if position($n1$    start_p := case o.wesen when 'fleissig' then 0.12 when 'stolz' then 0.08 when 'bedaechtig' then 0.05 when 'traege' then 0.025 when 'zerstritten' then 0.04 else 0.05 end;
    -- Lehen: der Statthalter führt (ohne ihn nur der Rat); wer Abgaben eintreibt, baut weniger
    if o.herr is not null then
      rate := rate * lehen_fuehrung(o) * case o.leitlinie when 'abgaben' then 0.7 else 1 end;
      start_p := start_p * (0.6 + lehen_fuehrung(o) * 0.6);
    end if;$n1$ in d) = 0 then
    if position($o1$    start_p := case o.wesen when 'fleissig' then 0.12 when 'stolz' then 0.08 when 'bedaechtig' then 0.05 when 'traege' then 0.025 when 'zerstritten' then 0.04 else 0.05 end;$o1$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    start_p := case o.wesen when 'fleissig' then 0.12 when 'stolz' then 0.08 when 'bedaechtig' then 0.05 when 'traege' then 0.025 when 'zerstritten' then 0.04 else 0.05 end;$o1$, $n1$    start_p := case o.wesen when 'fleissig' then 0.12 when 'stolz' then 0.08 when 'bedaechtig' then 0.05 when 'traege' then 0.025 when 'zerstritten' then 0.04 else 0.05 end;
    -- Lehen: der Statthalter führt (ohne ihn nur der Rat); wer Abgaben eintreibt, baut weniger
    if o.herr is not null then
      rate := rate * lehen_fuehrung(o) * case o.leitlinie when 'abgaben' then 0.7 else 1 end;
      start_p := start_p * (0.6 + lehen_fuehrung(o) * 0.6);
    end if;$n1$);
  end if;
  if position($n2$      if o.wesen = 'zerstritten' and random() < 0.25 * dt * (case when o.herr is not null then 1.6 - lehen_fuehrung(o) else 1 end) then$n2$ in d) = 0 then
    if position($o2$      if o.wesen = 'zerstritten' and random() < 0.25 * dt then$o2$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$      if o.wesen = 'zerstritten' and random() < 0.25 * dt then$o2$, $n2$      if o.wesen = 'zerstritten' and random() < 0.25 * dt * (case when o.herr is not null then 1.6 - lehen_fuehrung(o) else 1 end) then$n2$);
  end if;
  if position($n3$          elsif v->>'art' = 'palisade' then update welt_orte set mauer = greatest(mauer, 1) where id = o.id; txt := o.name || ' hat sich mit einer Palisade umgeben.';
          elsif v->>'art' = 'wachturm' then update welt_orte set tuerme = least(2, coalesce(tuerme, 0) + 1) where id = o.id; txt := 'Über ' || o.name || ' wacht ein neuer Turm.';$n3$ in d) = 0 then
    if position($o3$          elsif v->>'art' = 'palisade' then update welt_orte set mauer = greatest(mauer, 1) where id = o.id; txt := o.name || ' hat sich mit einer Palisade umgeben.';$o3$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 3 fehlt'; end if;
    d := replace(d, $o3$          elsif v->>'art' = 'palisade' then update welt_orte set mauer = greatest(mauer, 1) where id = o.id; txt := o.name || ' hat sich mit einer Palisade umgeben.';$o3$, $n3$          elsif v->>'art' = 'palisade' then update welt_orte set mauer = greatest(mauer, 1) where id = o.id; txt := o.name || ' hat sich mit einer Palisade umgeben.';
          elsif v->>'art' = 'wachturm' then update welt_orte set tuerme = least(2, coalesce(tuerme, 0) + 1) where id = o.id; txt := 'Über ' || o.name || ' wacht ein neuer Turm.';$n3$);
  end if;
  if position($n4$    if o.herr is not null and o.leitlinie = 'wohlstand' and wl < 75 then wl := wl + 0.15 * dt; end if;
    update welt_orte set vorhaben = v, haeuser = hs,$n4$ in d) = 0 then
    if position($o4$    update welt_orte set vorhaben = v, haeuser = hs,$o4$ in d) = 0 then raise exception 'Patch ki_doerfer_leben(): Ziel 4 fehlt'; end if;
    d := replace(d, $o4$    update welt_orte set vorhaben = v, haeuser = hs,$o4$, $n4$    if o.herr is not null and o.leitlinie = 'wohlstand' and wl < 75 then wl := wl + 0.15 * dt; end if;
    update welt_orte set vorhaben = v, haeuser = hs,$n4$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_abgabe(welt_orte)'::regprocedure);
  if position($n0$  if o.abgaben is null or o.abgaben <= 0 or o.abgaben_pause > now() then return d; end if;$n0$ in d) = 0 then
    if position($o0$  if o.abgaben is null or o.abgaben <= 0 then return d; end if;$o0$ in d) = 0 then raise exception 'Patch lehen_abgabe(welt_orte): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if o.abgaben is null or o.abgaben <= 0 then return d; end if;$o0$, $n0$  if o.abgaben is null or o.abgaben <= 0 or o.abgaben_pause > now() then return d; end if;$n0$);
  end if;
  if position($n1$* case o.haltung when 'angriffslustig' then 1.3 when 'wehrhaft' then 0.8 else 1 end * case when o.leitlinie = 'abgaben' then 1.25 else 1 end;$n1$ in d) = 0 then
    if position($o1$* case o.haltung when 'angriffslustig' then 1.3 when 'wehrhaft' then 0.8 else 1 end;$o1$ in d) = 0 then raise exception 'Patch lehen_abgabe(welt_orte): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$* case o.haltung when 'angriffslustig' then 1.3 when 'wehrhaft' then 0.8 else 1 end;$o1$, $n1$* case o.haltung when 'angriffslustig' then 1.3 when 'wehrhaft' then 0.8 else 1 end * case when o.leitlinie = 'abgaben' then 1.25 else 1 end;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.nebendoerfer_tick()'::regprocedure);
  if position($n0$           + case when o.geadelt is not null then -0.6 else 0 end
           -- Leitlinie: strenges Eintreiben ärgert, Sorge um Wohlstand beruhigt; ausgesetzte Abgaben ebenso
           + case o.leitlinie when 'abgaben' then 0.15 when 'wohlstand' then -0.1 else 0 end
           - case when o.abgaben_pause > now() then 0.3 else 0 end$n0$ in d) = 0 then
    if position($o0$           + case when o.geadelt is not null then -0.6 else 0 end$o0$ in d) = 0 then raise exception 'Patch nebendoerfer_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$           + case when o.geadelt is not null then -0.6 else 0 end$o0$, $n0$           + case when o.geadelt is not null then -0.6 else 0 end
           -- Leitlinie: strenges Eintreiben ärgert, Sorge um Wohlstand beruhigt; ausgesetzte Abgaben ebenso
           + case o.leitlinie when 'abgaben' then 0.15 when 'wohlstand' then -0.1 else 0 end
           - case when o.abgaben_pause > now() then 0.3 else 0 end$n0$);
  end if;
  if position($n1$  end loop;
  begin perform lehen_anliegen_tick(); exception when others then perform tick_fehler_merken('lehen_anliegen_tick', sqlerrm); end;
end $n1$ in d) = 0 then
    if position($o1$  end loop;
end $o1$ in d) = 0 then raise exception 'Patch nebendoerfer_tick(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  end loop;
end $o1$, $n1$  end loop;
  begin perform lehen_anliegen_tick(); exception when others then perform tick_fehler_merken('lehen_anliegen_tick', sqlerrm); end;
end $n1$);
  end if;
  execute d;
end $p$;


create or replace function public.lehen_bezahlbar(p_res jsonb, p_k jsonb) returns boolean language sql immutable as $$
  select not exists (select 1 from jsonb_each_text(coalesce(p_k, '{}'::jsonb)) e where coalesce((p_res->>e.key)::numeric, 0) < e.value::numeric);
$$;

create or replace function public.lehen_kosten_text(p_k jsonb) returns text language sql immutable as $$
  select coalesce(' (' || string_agg(e.value || ' ' || case e.key when 'holz' then '🌲' when 'stein' then '🪨' when 'waren' then '🛠️' else '🌾' end, ', ') || ')', '')
  from jsonb_each_text(coalesce(p_k, '{}'::jsonb)) e;
$$;

-- Ein neues Anliegen für einen Herrn (null, wenn er keine KI-Lehen hat)
create or replace function public.lehen_anliegen_neu(p_herr uuid) returns bigint language plpgsql volatile security definer set search_path = public as $$
declare L public.welt_orte[]; a public.welt_orte; b public.welt_orte; n int; jz text := eco_season(now()); art text; letzte text;
  titel text; txt text; opts jsonb; orte text[]; sa text; sb text; nid bigint; kand text[] := array['missernte', 'bande']; fest text; i int; ws jsonb; us jsonb;
  o1 jsonb; o2 jsonb; o3 jsonb;
begin
  select array_agg(o order by o.unruhe desc, random()) into L from welt_orte o where o.herr = p_herr and o.village_id is null and o.art in ('dorf', 'kloster');
  n := coalesce(array_length(L, 1), 0);
  if n = 0 then return null; end if;
  a := case when random() < 0.5 then L[1] else L[1 + floor(random() * n)::int] end;
  if n >= 2 then
    loop b := L[1 + floor(random() * n)::int]; exit when b.id <> a.id; end loop;
  end if;
  if a.haeuser < 22 then kand := array_append(kand, 'fluechtlinge'); end if;
  if a.wohlstand >= 40 and a.haeuser >= 6 and not ('markt' = any(a.spezial)) then kand := array_append(kand, 'kaufmann'); end if;
  if a.statthalter_npc is not null or a.statthalter_spieler is not null then kand := array_append(kand, 'bittet'); end if;
  if n >= 2 then kand := kand || array['weide', 'fest', 'weg', 'weide', 'fest', 'weg']; end if;
  letzte := (select x.art from lehen_anliegen x where x.herr = p_herr order by x.erstellt desc limit 1);
  for i in 1..3 loop
    art := kand[1 + floor(random() * array_length(kand, 1))::int];
    exit when art is distinct from letzte;
  end loop;
  sa := lehen_statthalter_name(a); if n >= 2 then sb := lehen_statthalter_name(b); end if;
  orte := array[a.id];

  if art = 'missernte' then
    titel := case when jz = 'winter' then 'Hunger in ' || a.name else 'Missernte in ' || a.name end;
    txt := case when jz = 'winter' then 'Der Winter ist lang, und in ' || a.name || ' gehen die Vorräte zur Neige.' when jz = 'fruehling' then 'Spätfrost hat in ' || a.name || ' die junge Saat erfroren.' else 'Hagel hat in ' || a.name || ' die Ernte zerschlagen.' end
      || ' ' || sa || ' fragt, was geschehen soll.';
    opts := jsonb_build_array(
      jsonb_build_object('t', 'Nahrung schicken', 'k', '{"nahrung": 40}'::jsonb, 'w', '[4]'::jsonb, 'u', '[-10]'::jsonb, 'll', '["wohlstand", "wachstum", "ausgewogen"]'::jsonb,
        'f', 'Die Karren aus deinem Dorf werden in ' || a.name || ' mit Jubel empfangen. Man wird es dir nicht vergessen.'),
      jsonb_build_object('t', 'Abgaben drei Tage aussetzen', 'p', '[72]'::jsonb, 'u', '[-8]'::jsonb, 'll', '["wehr", "spezial"]'::jsonb, 'std', true,
        'f', 'In ' || a.name || ' muss drei Tage niemand etwas abgeben. Das hilft über das Schlimmste.'),
      jsonb_build_object('t', 'Sie sollen den Gürtel enger schnallen', 'u', '[12]'::jsonb, 'w', '[-3]'::jsonb, 'll', '["abgaben"]'::jsonb,
        'f', 'In ' || a.name || ' murrt man. Manche Familie isst jetzt nur noch einmal am Tag.'));
  elsif art = 'bande' then
    titel := 'Fremde im Wald bei ' || a.name;
    txt := 'Jäger aus ' || a.name || ' haben im Wald Lagerfeuer gesehen. Viele, und gut versteckt. ' || sa || ' möchte wissen, wie man sich schützen soll.';
    opts := jsonb_build_array(
      jsonb_build_object('t', case when a.mauer = 0 then 'Eine Palisade beginnen' else 'Wachen aufstellen und die Mauer ausbessern' end, 'k', '{"holz": 20}'::jsonb, 'u', '[-3]'::jsonb,
        'bau', jsonb_build_object('i', 0, 'art', case when a.mauer = 0 then 'palisade' else 'neu' end, 'f', 0.3), 'll', '["wehr", "ausgewogen"]'::jsonb,
        'f', 'In ' || a.name || ' werden Stämme gespitzt. Die Leute schlafen ruhiger.'),
      jsonb_build_object('t', 'Bewaffnete aus deinem Dorf hinschicken', 'k', '{"nahrung": 12}'::jsonb, 'u', '[-6]'::jsonb, 'll', '["wachstum", "wohlstand"]'::jsonb,
        'f', 'Deine Leute durchkämmen den Wald bei ' || a.name || '. Die Feuer sind kalt, die Fremden fort.'),
      jsonb_build_object('t', 'Die Leute sollen wachsam sein', 'u', '[3]'::jsonb, 'll', '["abgaben", "spezial"]'::jsonb, 'std', true,
        'f', 'In ' || a.name || ' verriegelt man nachts die Türen und hofft.'));
  elsif art = 'fluechtlinge' then
    titel := 'Familien bitten in ' || a.name || ' um Aufnahme';
    txt := 'Drei Familien mit Karren und Kindern stehen vor ' || a.name || '. Sie kommen aus dem ' || case when jz = 'winter' then 'verschneiten Bergland' else 'Grenzland, wo gekämpft wird' end || '. ' || sa || ' wartet auf dein Wort.';
    opts := jsonb_build_array(
      jsonb_build_object('t', 'Aufnehmen und Holz für ein Haus schicken', 'k', '{"holz": 25}'::jsonb, 'h', '[1]'::jsonb, 'u', '[-2]'::jsonb, 'll', '["wachstum", "wohlstand", "ausgewogen"]'::jsonb,
        'f', 'In ' || a.name || ' steht bald ein neues Haus. Die Neuen packen gleich mit an.'),
      jsonb_build_object('t', 'Aufnehmen', 'h', '[1]'::jsonb, 'w', '[-3]'::jsonb, 'u', '[3]'::jsonb, 'll', '["spezial"]'::jsonb,
        'f', 'Die Familien bleiben in ' || a.name || '. Es wird eng, aber es geht.'),
      jsonb_build_object('t', 'Abweisen', 'u', '[1]'::jsonb, 'll', '["wehr", "abgaben"]'::jsonb, 'std', true,
        'f', 'Die Familien ziehen weiter. In ' || a.name || ' schaut man ihnen lange nach.'));
  elsif art = 'kaufmann' then
    titel := 'Ein Kaufmann will nach ' || a.name;
    txt := 'Ein Kaufmann aus dem Süden möchte in ' || a.name || ' ein Lager eröffnen. Er bietet Waren als Gebühr. ' || sa || ' traut ihm nicht ganz.';
    opts := jsonb_build_array(
      jsonb_build_object('t', 'Erlauben, gegen Gebühr', 'g', '{"waren": 6}'::jsonb, 'w', '[4]'::jsonb, 'u', '[2]'::jsonb, 'll', '["wohlstand", "abgaben", "spezial"]'::jsonb,
        'f', 'Der Kaufmann zieht in ' || a.name || ' ein. Fremde Stoffe, fremde Sitten, volle Taschen.'),
      jsonb_build_object('t', 'Lieber einen eigenen Markt anlegen', 'k', '{"holz": 30}'::jsonb, 'bau', '{"i": 0, "art": "markt", "f": 0.3}'::jsonb, 'w', '[2]'::jsonb, 'll', '["wachstum", "ausgewogen"]'::jsonb,
        'f', 'Der Kaufmann zieht weiter, aber ' || a.name || ' beginnt einen eigenen Marktplatz.'),
      jsonb_build_object('t', 'Ablehnen', 'u', '[-1]'::jsonb, 'll', '["wehr"]'::jsonb, 'std', true,
        'f', 'Der Kaufmann zieht weiter. In ' || a.name || ' bleibt alles beim Alten.'));
  elsif art = 'bittet' then
    titel := sa || ' bittet um Material';
    txt := sa || ' schreibt aus ' || a.name || ': ' || case when a.vorhaben is not null then '„Wir bauen ' || (a.vorhaben->>'name') || ', aber uns fehlt Holz und Stein.“' else '„Wir würden gern etwas Neues beginnen, wenn wir nur das Material hätten.“' end;
    opts := jsonb_build_array(
      jsonb_build_object('t', 'Holz und Stein schicken', 'k', '{"holz": 30, "stein": 15}'::jsonb, 'bau', '{"i": 0, "art": "neu", "f": 0.4}'::jsonb, 'u', '[-3]'::jsonb,
        'll', '["wachstum", "wohlstand", "wehr", "spezial", "ausgewogen"]'::jsonb, 'f', 'Das Material kommt in ' || a.name || ' an. Die Baustelle brummt.'),
      jsonb_build_object('t', 'Sie sollen es selbst stemmen', 'u', '[3]'::jsonb, 'll', '["abgaben"]'::jsonb, 'std', true,
        'f', sa || ' liest deine Antwort vor. Begeistert ist niemand.'));
  elsif art = 'weide' then
    orte := array[a.id, b.id];
    titel := 'Weidestreit: ' || a.name || ' gegen ' || b.name;
    txt := 'Hirten aus ' || a.name || ' und ' || b.name || ' streiten um die Weiden am Grenzbach. Es gab schon blutige Nasen. ' || sa || ' und ' || sb || ' wollen beide Recht bekommen.';
    opts := jsonb_build_array(
      jsonb_build_object('t', 'Grenzsteine setzen und teilen', 'k', '{"stein": 15}'::jsonb, 'u', '[-3, -3]'::jsonb, 'll', '["ausgewogen", "wohlstand", "wachstum", "spezial"]'::jsonb,
        'f', 'Neue Grenzsteine stehen am Bach. Beide Dörfer murren ein wenig, aber der Streit ist vorbei.'),
      jsonb_build_object('t', 'Recht für ' || a.name, 'w', '[3, 0]'::jsonb, 'u', '[-4, 10]'::jsonb, 'll', '[]'::jsonb, 'std', a.unruhe >= b.unruhe,
        'f', a.name || ' bekommt die Weiden. In ' || b.name || ' wird dein Name nicht mehr gern gehört.'),
      jsonb_build_object('t', 'Recht für ' || b.name, 'w', '[0, 3]'::jsonb, 'u', '[10, -4]'::jsonb, 'll', '[]'::jsonb, 'std', a.unruhe < b.unruhe,
        'f', b.name || ' bekommt die Weiden. In ' || a.name || ' wird dein Name nicht mehr gern gehört.'));
  elsif art = 'weg' then
    orte := array[a.id, b.id];
    titel := 'Ein Weg zwischen ' || a.name || ' und ' || b.name;
    txt := a.name || ' und ' || b.name || ' handeln viel miteinander, aber der Weg ist ' || case when jz in ('herbst', 'fruehling') then 'ein einziger Morast' when jz = 'winter' then 'zugeschneit und voller Löcher' else 'voller Wurzeln und Steine' end || '. Die Statthalter bitten um Hilfe.';
    opts := jsonb_build_array(
      jsonb_build_object('t', 'Den Weg befestigen lassen', 'k', '{"stein": 30}'::jsonb, 'w', '[3, 3]'::jsonb, 'u', '[-2, -2]'::jsonb, 'll', '["wohlstand", "spezial", "ausgewogen"]'::jsonb,
        'f', 'Zwischen ' || a.name || ' und ' || b.name || ' rollen die Karren jetzt auf festem Grund.'),
      jsonb_build_object('t', 'Die Dörfer sollen ihn selbst ausbessern', 'w', '[1, 1]'::jsonb, 'u', '[2, 2]'::jsonb, 'll', '["abgaben", "wachstum", "wehr"]'::jsonb, 'std', true,
        'f', 'Die Bauern schaufeln am Sonntag. Der Weg wird besser, die Laune nicht.'));
  else -- fest: alle Lehen
    select array_agg(o.id order by o.name) into orte from unnest(L) o;
    fest := case jz when 'winter' then 'Mittwinter' when 'fruehling' then 'das Frühlingsfest' when 'sommer' then 'Sonnwend' else 'Erntedank' end;
    titel := 'Die Lehen wollen ' || fest || ' feiern';
    txt := 'Aus ' || array_to_string((select array_agg(o.name order by o.name) from unnest(L) o), ', ') || ' kommt dieselbe Bitte: ' || fest || ' gemeinsam feiern, mit dir als Gastgeber.';
    select jsonb_agg(-8), jsonb_agg(2) into us, ws from generate_series(1, n);
    o1 := jsonb_build_object('t', 'Du richtest das Fest aus', 'k', jsonb_build_object('nahrung', 15 + 10 * n, 'waren', 3 + 3 * n), 'u', us, 'w', ws, 'll', '["wohlstand", "wachstum", "ausgewogen"]'::jsonb,
      'f', 'Es wird ein Fest, von dem man noch lange spricht. Deine Lehen stehen zu dir.');
    select jsonb_agg(-2) into us from generate_series(1, n);
    o2 := jsonb_build_object('t', 'Jedes Dorf feiert für sich', 'u', us, 'll', '["spezial", "wehr"]'::jsonb, 'std', true, 'f', 'Jedes Dorf feiert für sich. Schön, aber nicht dasselbe.');
    select jsonb_agg(5), jsonb_agg(1) into us, ws from generate_series(1, n);
    o3 := jsonb_build_object('t', 'Absagen, es wird gearbeitet', 'u', us, 'w', ws, 'll', '["abgaben"]'::jsonb, 'f', 'Kein Fest dieses Jahr. Die Arbeit geht voran, das Murren auch.');
    opts := jsonb_build_array(o1, o2, o3);
  end if;
  -- Kosten in die Beschriftung
  select jsonb_agg(e || jsonb_build_object('t', (e->>'t') || lehen_kosten_text(e->'k')) order by nr) into opts from jsonb_array_elements(opts) with ordinality x(e, nr);
  insert into lehen_anliegen (herr, art, orte, titel, text, optionen, frist) values (p_herr, art, orte, titel, txt, opts, now() + interval '24 hours') returning id into nid;
  perform hinweis_neu(p_herr, 'entscheide', titel, txt || ' (Ohne Antwort entscheidet in 24 Std. der Statthalter.)',
    jsonb_build_object('lehen_anliegen', nid, 'optionen', (select jsonb_agg(jsonb_build_array(nr - 1, e->>'t') order by nr) from jsonb_array_elements(opts) with ordinality x(e, nr))));
  return nid;
end $$;

-- Welche Antwort der Statthalter wählt: kostenlos und passend zur Leitlinie, sonst die vorsichtige, sonst die erste kostenlose
create or replace function public.lehen_anliegen_auto(p_id bigint) returns int language plpgsql stable security definer set search_path = public as $$
declare a lehen_anliegen; ll text; res jsonb; i int; e jsonb;
begin
  select * into a from lehen_anliegen where id = p_id;
  ll := (select leitlinie from welt_orte where id = a.orte[1]);
  res := coalesce((select v.res from village_eco v where v.village_id = mein_dorf(a.herr)), '{}');
  -- Der Statthalter greift nicht in dein Lager: er wählt nur, was nichts kostet
  for i in 0 .. jsonb_array_length(a.optionen) - 1 loop e := a.optionen->i; if (e->'ll') ? ll and coalesce(e->'k', '{}') = '{}' then return i; end if; end loop;
  for i in 0 .. jsonb_array_length(a.optionen) - 1 loop e := a.optionen->i; if coalesce((e->>'std')::boolean, false) and coalesce(e->'k', '{}') = '{}' then return i; end if; end loop;
  for i in 0 .. jsonb_array_length(a.optionen) - 1 loop e := a.optionen->i; if coalesce(e->'k', '{}') = '{}' then return i; end if; end loop;
  return 0;
end $$;

-- Eine Antwort umsetzen
create or replace function public.lehen_anliegen_aufloesen(p_id bigint, p_wahl int, p_durch text) returns text language plpgsql volatile security definer set search_path = public as $$
declare a lehen_anliegen; e jsonb; hv bigint; res jsonb; i int; o public.welt_orte; v jsonb; bau jsonb; t text; wer text;
begin
  select * into a from lehen_anliegen where id = p_id for update;
  if a.id is null then raise exception 'Dieses Anliegen gibt es nicht.'; end if;
  if a.wahl is not null then raise exception 'Darüber ist schon entschieden.'; end if;
  e := a.optionen->p_wahl;
  if e is null then raise exception 'Diese Antwort gibt es nicht.'; end if;
  hv := mein_dorf(a.herr);
  res := coalesce((select v2.res from village_eco v2 where v2.village_id = hv), '{}');
  if not lehen_bezahlbar(res, e->'k') then raise exception 'Dafür reicht dein Lager nicht%.', lehen_kosten_text(e->'k'); end if;
  if hv is not null and coalesce(e->'k', '{}') <> '{}' then perform eco_add(hv, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(e->'k'))); end if;
  if hv is not null and coalesce(e->'g', '{}') <> '{}' then perform eco_add(hv, e->'g'); end if;
  for i in 1 .. array_length(a.orte, 1) loop
    select * into o from welt_orte where id = a.orte[i] for update;
    continue when o.id is null or o.herr is distinct from a.herr;
    update welt_orte set
      wohlstand = round(greatest(5, least(98, wohlstand + coalesce((e->'w'->>(i - 1))::numeric, 0))), 1),
      unruhe = greatest(0, least(100, unruhe + coalesce((e->'u'->>(i - 1))::numeric, 0))),
      haeuser = least(22, haeuser + coalesce((e->'h'->>(i - 1))::int, 0)),
      abgaben_pause = case when coalesce((e->'p'->>(i - 1))::int, 0) > 0 then now() + make_interval(hours => (e->'p'->>(i - 1))::int) else abgaben_pause end
     where id = o.id;
    bau := e->'bau';
    if bau is not null and (bau->>'i')::int = i - 1 then
      select * into o from welt_orte where id = a.orte[i];
      if o.vorhaben is null then
        v := case bau->>'art' when 'markt' then '{"art": "markt", "name": "einen Marktplatz", "aufwand": 2.5}'::jsonb
                              when 'palisade' then '{"art": "palisade", "name": "eine Palisade", "aufwand": 2.0}'::jsonb
                              else ki_vorhaben_waehlen(o) end
             || jsonb_build_object('fortschritt', (bau->>'f')::numeric, 'start', now(), 'nr', floor(random() * 1e6)::int);
        perform welt_ereignis(o.id, 'bau', 'In ' || o.name || ' legen sie los: Sie bauen ' || (v->>'name') || '.', interval '2 days', null, 'vh:' || o.id || ':' || (v->>'nr'));
      else
        v := o.vorhaben || jsonb_build_object('fortschritt', least(0.95, (o.vorhaben->>'fortschritt')::numeric + (bau->>'f')::numeric), 'stockt', false);
      end if;
      update welt_orte set vorhaben = v where id = o.id;
    end if;
  end loop;
  t := e->>'f';
  update lehen_anliegen set wahl = p_wahl, durch = p_durch, ergebnis = t, entschieden = now() where id = p_id;
  update hinweise set erledigt = true where player_id = a.herr and ref->>'lehen_anliegen' = p_id::text and not erledigt;
  if p_durch = 'statthalter' then
    select * into o from welt_orte where id = a.orte[1];
    wer := lehen_statthalter_name(o);
    perform hinweis_neu(a.herr, 'info', 'Entschieden: ' || a.titel, wer || ' hat an deiner Stelle entschieden: „' || (e->>'t') || '“. ' || t, jsonb_build_object('lehen_ergebnis', p_id));
  end if;
  return t;
end $$;

create or replace function public.lehen_anliegen_antwort(p_id bigint, p_wahl int) returns json language plpgsql volatile security definer set search_path = public as $$
declare a lehen_anliegen;
begin
  select * into a from lehen_anliegen where id = p_id;
  if a.id is null or a.herr is distinct from auth.uid() then raise exception 'Das ist nicht dein Anliegen.'; end if;
  return json_build_object('ok', true, 'text', lehen_anliegen_aufloesen(p_id, p_wahl, 'herr'));
end $$;

-- Stündlich (aus nebendoerfer_tick): überfällige entscheidet der Statthalter, neue im Schnitt alle 2–3 Tage
create or replace function public.lehen_anliegen_tick() returns void language plpgsql volatile security definer set search_path = public as $$
declare a record; h record; letzt timestamptz;
begin
  for a in select id from lehen_anliegen where wahl is null and frist < now() order by id loop
    begin perform lehen_anliegen_aufloesen(a.id, lehen_anliegen_auto(a.id), 'statthalter');
    exception when others then perform tick_fehler_merken('lehen_anliegen ' || a.id, sqlerrm); end;
  end loop;
  for h in select distinct o.herr from welt_orte o where o.herr is not null and o.village_id is null and o.art in ('dorf', 'kloster') loop
    continue when exists (select 1 from lehen_anliegen x where x.herr = h.herr and x.wahl is null);
    letzt := (select max(erstellt) from lehen_anliegen x where x.herr = h.herr);
    -- frühestens 48 Std. nach dem letzten, dann je Stunde 1/12 (im Schnitt nach etwa 60 Std.); das erste kommt bald
    if (letzt is null and random() < 0.25) or (letzt < now() - interval '48 hours' and random() < 1.0 / 12) then
      perform lehen_anliegen_neu(h.herr);
    end if;
  end loop;
end $$;

create or replace function public.lehen_leitlinie_setzen(p_ort text, p_leitlinie text) returns json language plpgsql volatile security definer set search_path = public as $$
declare o public.welt_orte;
begin
  select * into o from welt_orte where id = p_ort;
  if o.id is null or o.herr is distinct from auth.uid() then raise exception 'Das ist nicht dein Lehen.'; end if;
  if p_leitlinie not in ('ausgewogen', 'wachstum', 'wohlstand', 'wehr', 'abgaben', 'spezial') then raise exception 'Unbekannte Leitlinie.'; end if;
  update welt_orte set leitlinie = p_leitlinie where id = p_ort;
  return json_build_object('ok', true);
end $$;

-- Alles für den Reiter „Lehen“
create or replace function public.lehen_uebersicht() returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  return json_build_object(
    'jahreszeit', eco_season(now()),
    'lehen', (select coalesce(json_agg(json_build_object(
        'id', o.id, 'name', o.name, 'art', o.art, 'spielerdorf', o.village_id is not null, 'stil', o.stil, 'landschaft', o.landschaft,
        'haeuser', o.haeuser, 'einwohner', o.einwohner, 'wohlstand', round(o.wohlstand), 'unruhe', round(o.unruhe), 'mauer', o.mauer, 'tuerme', o.tuerme,
        'spezial', o.spezial, 'wesen', o.wesen, 'wesen_wort', ki_wesen_wort(o.wesen), 'leitlinie', o.leitlinie, 'haltung', o.haltung, 'abgaben', o.abgaben,
        'abgaben_pause', case when o.abgaben_pause > now() then o.abgaben_pause end,
        'statthalter', lehen_statthalter_name(o), 'statthalter_npc', o.statthalter_npc, 'statthalter_spieler', o.statthalter_spieler,
        'fuehrung', lehen_fuehrung(o), 'geadelt', o.geadelt is not null, 'erobert', o.erobert,
        'vorhaben', o.vorhaben, 'farbe', (select r.farbe from welt_reiche r where r.id = o.reich),
        'tag', (select coalesce(jsonb_object_agg(key, round(value::numeric * 24, 1)), '{}') from jsonb_each_text(lehen_abgabe(o))),
        'ertrag', o.abgabe_summe,
        'ereignisse', (select coalesce(json_agg(json_build_object('art', x.art, 'text', x.text, 'von', x.von) order by x.von desc), '[]') from (
            select * from welt_ereignisse e where e.ort = o.id and e.von > now() - interval '10 days' order by e.von desc limit 6) x)
      ) order by o.erobert nulls first, o.name), '[]') from welt_orte o where o.herr = uid),
    'offen', (select coalesce(json_agg(json_build_object('id', a.id, 'art', a.art, 'orte', a.orte, 'titel', a.titel, 'text', a.text, 'frist', a.frist,
        'optionen', a.optionen, 'auto', lehen_anliegen_auto(a.id)) order by a.erstellt), '[]') from lehen_anliegen a where a.herr = uid and a.wahl is null),
    'entschieden', (select coalesce(json_agg(json_build_object('id', x.id, 'titel', x.titel, 'wahl', x.optionen->x.wahl->>'t', 'durch', x.durch, 'ergebnis', x.ergebnis, 'wann', x.entschieden) order by x.entschieden desc), '[]')
       from (select * from lehen_anliegen a where a.herr = uid and a.wahl is not null order by a.entschieden desc limit 6) x));
end $$;

grant execute on function public.lehen_uebersicht() to authenticated;
grant execute on function public.lehen_anliegen_antwort(bigint, int) to authenticated;
grant execute on function public.lehen_leitlinie_setzen(text, text) to authenticated;
revoke execute on function public.lehen_anliegen_neu(uuid) from public, anon, authenticated;
revoke execute on function public.lehen_anliegen_aufloesen(bigint, int, text) from public, anon, authenticated;
revoke execute on function public.lehen_anliegen_tick() from public, anon, authenticated;
