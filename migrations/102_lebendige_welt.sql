-- 102: Lebendige Welt (erzeugt von tools/m102.py)
create table if not exists quest_gefaehrten (id bigserial primary key, run_id bigint not null, von uuid not null, an uuid not null,
  status text not null default 'angefragt', erstellt timestamptz not null default now(), antwort_at timestamptz);
alter table quest_gefaehrten enable row level security;
create index if not exists quest_gefaehrten_run on quest_gefaehrten (run_id);

create or replace function gefaehrte_unterwegs(p_uid uuid) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from quest_gefaehrten g join quest_runs r on r.id = g.run_id where g.an = p_uid and g.status = 'dabei' and r.status = 'laeuft') $$;

create or replace function quest_einladen(p_an uuid) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); r quest_runs; titel text; nm text; an_nm text; gid bigint;
begin
  if p_an is null or p_an = uid then raise exception 'Wen möchtest du mitnehmen?'; end if;
  an_nm := (select character_name from profiles where id = p_an); if an_nm is null then raise exception 'Diesen Spieler gibt es nicht.'; end if;
  select * into r from quest_runs where player_id = uid and status = 'laeuft' order by id desc limit 1;
  if r.id is null then raise exception 'Du bist gerade auf keiner Quest. Starte eine – dann kannst du Mitspieler als Gefährten mitnehmen.'; end if;
  if exists (select 1 from quest_gefaehrten where run_id = r.id and an = p_an and status in ('angefragt', 'dabei')) then raise exception '% ist schon eingeladen.', an_nm; end if;
  if (select count(*) from quest_gefaehrten where run_id = r.id and status = 'dabei') >= 2 then raise exception 'Mehr als zwei Gefährten passen nicht auf eine Quest.'; end if;
  if (spieler_lage(p_an)->>'zustand') = 'quest' or gefaehrte_unterwegs(p_an) then raise exception '% ist gerade selbst unterwegs.', an_nm; end if;
  titel := (select t.titel from quest_templates t where t.id = r.quest_id); nm := (select character_name from profiles where id = uid);
  insert into quest_gefaehrten (run_id, von, an) values (r.id, uid, p_an) returning id into gid;
  perform hinweis_neu(p_an, 'entscheide', nm || ' braucht einen Gefährten', nm || ' bittet dich, auf „' || titel || '“ mitzukommen. Als Gefährte bist du mit unterwegs (dein Charakter ist dann nicht im Dorf), hilfst bei jeder Probe und bekommst am Ende Erfahrung und eine Geschichte für dein Tagebuch.',
    jsonb_build_object('quest_gefaehrte', gid));
  return json_build_object('ok', true, 'text', 'Eine Nachricht an ' || an_nm || ' ist unterwegs. Sagt ' || an_nm || ' zu, hilft er oder sie dir bei jeder Probe.');
end $$;

create or replace function quest_gefaehrte_antwort(p_id bigint, p_ja boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); g quest_gefaehrten; r quest_runs; nm text; titel text;
begin
  select * into g from quest_gefaehrten where id = p_id and an = uid and status = 'angefragt' for update;
  if g.id is null then raise exception 'Diese Einladung gilt nicht mehr.'; end if;
  update hinweise set erledigt = true where ref = jsonb_build_object('quest_gefaehrte', p_id);
  select * into r from quest_runs where id = g.run_id;
  nm := (select character_name from profiles where id = uid); titel := (select t.titel from quest_templates t where t.id = r.quest_id);
  if not p_ja then
    update quest_gefaehrten set status = 'abgelehnt', antwort_at = now() where id = g.id;
    perform hinweis_neu(g.von, 'info', nm || ' kommt nicht mit', nm || ' kann dich diesmal nicht begleiten.', jsonb_build_object('gefaehrte_nein', g.id));
    return json_build_object('ok', true, 'text', 'Du bleibst diesmal zu Hause.');
  end if;
  if r.status <> 'laeuft' then update quest_gefaehrten set status = 'verpasst' where id = g.id; raise exception 'Die Quest ist schon vorbei.'; end if;
  if (spieler_lage(uid)->>'zustand') = 'quest' or gefaehrte_unterwegs(uid) then raise exception 'Du bist gerade selbst unterwegs.'; end if;
  if (select count(*) from quest_gefaehrten where run_id = r.id and status = 'dabei') >= 2 then raise exception 'Es sind schon zwei Gefährten dabei.'; end if;
  update quest_gefaehrten set status = 'dabei', antwort_at = now() where id = g.id;
  perform hinweis_neu(g.von, 'info', nm || ' ist dabei!', nm || ' begleitet dich auf „' || titel || '“. Ab jetzt +2 auf jede Probe.', jsonb_build_object('gefaehrte_ja', g.id));
  return json_build_object('ok', true, 'text', 'Du schließt dich an. Solange die Quest läuft, bist du mit ' || (select character_name from profiles where id = g.von) || ' unterwegs.');
end $$;

create or replace function quest_gefaehrten_lohn(p_run bigint) returns void language plpgsql security definer set search_path = public as $$
declare g quest_gefaehrten; r quest_runs; titel text; vn text; an text;
begin
  select * into r from quest_runs where id = p_run; titel := (select t.titel from quest_templates t where t.id = r.quest_id);
  vn := (select character_name from profiles where id = r.player_id);
  for g in select * from quest_gefaehrten where run_id = p_run and status = 'dabei' loop
    an := (select character_name from profiles where id = g.an);
    perform fert_segen_geben(g.an, 'quest', 'Treuer Gefährte', array['menschenkenntnis', 'anpacken', 'flink'], 3, 40, 'gefaehrte:' || g.id, 'Du hast ' || vn || ' auf „' || titel || '“ begleitet.');
    insert into player_journal (player_id, kind, key, title, text) values (g.an, 'geruecht', 'gef_' || g.id, left('Mit ' || vn || ' unterwegs', 80),
      left('Du hast ' || vn || ' auf „' || titel || '“ begleitet. Was ihr erlebt habt, erzählt man sich jetzt in beiden Dörfern – und ' || vn || ' weiß, dass man sich auf dich verlassen kann.', 600))
      on conflict (player_id, key) do nothing;
    perform ansehen_add(g.an, 2, 'Gefährte von ' || vn);
    perform hinweis_neu(g.an, 'info', 'Zurück von „' || titel || '“', 'Die Quest mit ' || vn || ' ist vorbei. Lohn: 40 Erfahrung (Menschenkenntnis, Anpacken, Flinkheit), drei Tage Segen „Treuer Gefährte“, +2 Ansehen und ein Eintrag im Tagebuch.', jsonb_build_object('gefaehrte_lohn', g.id));
    update quest_gefaehrten set status = 'fertig' where id = g.id;
  end loop;
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.quest_choose(bigint,integer)'::regprocedure);
  if position($n0$m := q_mods(r, o->'probe'); if gb > 0 then m := jsonb_set(m, '{summe}', to_jsonb((m->>'summe')::int + least(gb, 30))) || jsonb_build_object('gilde', gb); end if;
    if exists (select 1 from quest_gefaehrten qg where qg.run_id = r.id and qg.status = 'dabei') then
      m := jsonb_set(m, '{summe}', to_jsonb((m->>'summe')::int + 2 * (select count(*) from quest_gefaehrten qg where qg.run_id = r.id and qg.status = 'dabei')::int))
           || jsonb_build_object('gefaehrten', 2 * (select count(*) from quest_gefaehrten qg where qg.run_id = r.id and qg.status = 'dabei'));
    end if;$n0$ in d) = 0 then
    if position($o0$m := q_mods(r, o->'probe'); if gb > 0 then m := jsonb_set(m, '{summe}', to_jsonb((m->>'summe')::int + least(gb, 30))) || jsonb_build_object('gilde', gb); end if;$o0$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$m := q_mods(r, o->'probe'); if gb > 0 then m := jsonb_set(m, '{summe}', to_jsonb((m->>'summe')::int + least(gb, 30))) || jsonb_build_object('gilde', gb); end if;$o0$, $n0$m := q_mods(r, o->'probe'); if gb > 0 then m := jsonb_set(m, '{summe}', to_jsonb((m->>'summe')::int + least(gb, 30))) || jsonb_build_object('gilde', gb); end if;
    if exists (select 1 from quest_gefaehrten qg where qg.run_id = r.id and qg.status = 'dabei') then
      m := jsonb_set(m, '{summe}', to_jsonb((m->>'summe')::int + 2 * (select count(*) from quest_gefaehrten qg where qg.run_id = r.id and qg.status = 'dabei')::int))
           || jsonb_build_object('gefaehrten', 2 * (select count(*) from quest_gefaehrten qg where qg.run_id = r.id and qg.status = 'dabei'));
    end if;$n0$);
  end if;
  if position($n1$  axp := q_abschluss_xp(r.id); if axp <> '' then extra := trim(coalesce(extra, '') || ' ' || axp); perform quest_gefaehrten_lohn(r.id); end if;$n1$ in d) = 0 then
    if position($o1$  axp := q_abschluss_xp(r.id); if axp <> '' then extra := trim(coalesce(extra, '') || ' ' || axp); end if;$o1$ in d) = 0 then raise exception 'Patch quest_choose(bigint,integer): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  axp := q_abschluss_xp(r.id); if axp <> '' then extra := trim(coalesce(extra, '') || ' ' || axp); end if;$o1$, $n1$  axp := q_abschluss_xp(r.id); if axp <> '' then extra := trim(coalesce(extra, '') || ' ' || axp); perform quest_gefaehrten_lohn(r.id); end if;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_my_residents()'::regprocedure);
  if position($n0$'spieler', coalesce((select json_agg(json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause', heim_ort(p.id) = heim_ort(auth.uid()),
        'taetig', (select b.art from beschaeftigung b where b.player_id = p.id and b.ende_at is null and b.bis > now() order by b.id desc limit 1),
        'taetigkeit', (select ba.taetigkeit from beschaeftigung b join beschaeftigung_arten ba on ba.id = b.art where b.player_id = p.id and b.ende_at is null and b.bis > now() order by b.id desc limit 1),
        'jobs', (select ba.jobs from beschaeftigung b join beschaeftigung_arten ba on ba.id = b.art where b.player_id = p.id and b.ende_at is null and b.bis > now() order by b.id desc limit 1),
        'bis', (select b.bis from beschaeftigung b where b.player_id = p.id and b.ende_at is null and b.bis > now() order by b.id desc limit 1)))$n0$ in d) = 0 then
    if position($o0$'spieler', coalesce((select json_agg(json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause', heim_ort(p.id) = heim_ort(auth.uid())))$o0$ in d) = 0 then raise exception 'Patch get_my_residents(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'spieler', coalesce((select json_agg(json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause', heim_ort(p.id) = heim_ort(auth.uid())))$o0$, $n0$'spieler', coalesce((select json_agg(json_build_object('id', p.id, 'name', p.character_name, 'look', p.look, 'zuhause', heim_ort(p.id) = heim_ort(auth.uid()),
        'taetig', (select b.art from beschaeftigung b where b.player_id = p.id and b.ende_at is null and b.bis > now() order by b.id desc limit 1),
        'taetigkeit', (select ba.taetigkeit from beschaeftigung b join beschaeftigung_arten ba on ba.id = b.art where b.player_id = p.id and b.ende_at is null and b.bis > now() order by b.id desc limit 1),
        'jobs', (select ba.jobs from beschaeftigung b join beschaeftigung_arten ba on ba.id = b.art where b.player_id = p.id and b.ende_at is null and b.bis > now() order by b.id desc limit 1),
        'bis', (select b.bis from beschaeftigung b where b.player_id = p.id and b.ende_at is null and b.bis > now() order by b.id desc limit 1)))$n0$);
  end if;
  if position($n1$      from profiles p where p.id <> auth.uid() and p.look is not null and p.character_name is not null and not gefaehrte_unterwegs(p.id)
$n1$ in d) = 0 then
    if position($o1$      from profiles p where p.id <> auth.uid() and p.look is not null and p.character_name is not null
$o1$ in d) = 0 then raise exception 'Patch get_my_residents(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$      from profiles p where p.id <> auth.uid() and p.look is not null and p.character_name is not null
$o1$, $n1$      from profiles p where p.id <> auth.uid() and p.look is not null and p.character_name is not null and not gefaehrte_unterwegs(p.id)
$n1$);
  end if;
  execute d;
end $p$;

create table if not exists welt_reisende (id bigserial primary key, art text not null, name text not null, text text, von text not null, nach text not null,
  ab timestamptz not null default now(), bis timestamptz not null, anzahl int not null default 1, farbe text, npc_id bigint, reich text, fertig boolean not null default false);
alter table welt_reisende enable row level security;
create index if not exists welt_reisende_offen on welt_reisende (bis) where not fertig;

-- Überfall auf einen bestimmten Ort (oder einen zufälligen, wenn keiner angegeben ist)
create or replace function welt_ueberfall_auf(p_ort text, p_bande text default null) returns text language plpgsql security definer set search_path = public as $$
declare o welt_orte; bande text; erfolg boolean := random() < 0.4;
begin
  select w.* into o from welt_orte w where w.id = p_ort and w.village_id is null and w.herr is null and not exists (select 1 from welt_reiche r where r.sitz = w.id);
  if o.id is null then return null; end if;
  bande := coalesce(p_bande, (array['Plünderer aus dem Nebelmoor', 'eine Räuberbande aus den Bergen', 'Wilderer mit Armbrüsten', 'versprengte Söldner'])[1 + floor(random() * 4)::int]);
  insert into welt_ereignisse (ort, art, text, von, bis) values (o.id, 'ueberfall', 'Überfall auf ' || o.name || ': ' || bande || '.', now(), now() + interval '1 day');
  if erfolg then
    update welt_orte set haeuser = greatest(3, round(haeuser * 0.92)), einwohner = greatest(10, round(einwohner * 0.92)) where id = o.id;
    perform welt_marke_setzen('ruinen', o.id, 72, bande || ' haben ' || o.name || ' überrannt. Scheunen brennen, das Vieh ist fort.', 'ueberfall');
    perform welt_tat_neu('schlacht', o.id, o.name || ' überrannt', bande || ' fielen über ' || o.name || ' her. Die Leute retteten sich in die Wälder, die Scheunen brannten.',
      'Man sagt, die Bande ziehe weiter – und keiner wisse, wohin.', 2, null, jsonb_build_object('ueberfall', o.id));
  else
    perform welt_marke_setzen('rauch', o.id, 24, 'In ' || o.name || ' wurde ' || bande || ' vertrieben.', 'ueberfall');
    perform welt_tat_neu('schlacht', o.id, o.name || ' wehrt sich', 'Die Leute von ' || o.name || ' haben ' || bande || ' mit Mistgabeln und Pfeilen vertrieben.',
      'Man erzählt sich, eine junge Frau habe den Anführer mit einem Dreschflegel niedergestreckt.', 1, null, jsonb_build_object('ueberfall', o.id));
  end if;
  return o.id;
end $$;

-- Eine Bande macht sich auf den Weg – man sieht sie kommen
create or replace function welt_bande_losschicken() returns bigint language plpgsql security definer set search_path = public as $$
declare z welt_orte; v welt_orte; nm text; rid bigint;
begin
  select w.* into z from welt_orte w where w.village_id is null and w.herr is null and w.art = 'dorf'
     and not exists (select 1 from welt_reiche r where r.sitz = w.id)
     and not exists (select 1 from welt_marken m where m.ort = w.id and m.bis > now() and m.art in ('ruinen', 'rauch'))
     and not exists (select 1 from welt_reisende wr where wr.nach = w.id and wr.art = 'bande' and not wr.fertig)
   order by random() limit 1;
  if z.id is null then return null; end if;
  select w.* into v from welt_orte w where w.id <> z.id and w.art <> 'sonder' and sqrt(power(w.x - z.x, 2) + power(w.y - z.y, 2)) between 150 and 700 order by random() limit 1;
  if v.id is null then return null; end if;
  nm := (array['Plünderer aus dem Nebelmoor', 'eine Räuberbande aus den Bergen', 'Wilderer mit Armbrüsten', 'versprengte Söldner'])[1 + floor(random() * 4)::int];
  insert into welt_reisende (art, name, text, von, nach, ab, bis, anzahl, farbe)
    values ('bande', initcap(left(nm, 1)) || substr(nm, 2), initcap(left(nm, 1)) || substr(nm, 2) || ' ziehen durch das Land. Späher vermuten, sie wollen nach ' || z.name || '.', v.id, z.id, now(),
            now() + make_interval(mins => round(greatest(240, coalesce(reise_minuten(v.id, z.id), 180) * 2.2))::int), 3 + floor(random() * 4)::int, '#2a2420') returning id into rid;
  return rid;
end $$;

create or replace function welt_reisende_tick() returns int language plpgsql security definer set search_path = public as $$
declare r welt_reisende; n int; neu int := 0; rart text; w numeric; v welt_orte; z welt_orte; npc record; rk record; dauer numeric; nm text; txt text; anz int; rfarbe text; k welt_kriege; npcid bigint;
begin
  -- Ankunft
  for r in select * from welt_reisende where not fertig and bis <= now() order by bis for update skip locked loop
    update welt_reisende set fertig = true where id = r.id;
    if r.art = 'bande' then perform welt_ueberfall_auf(r.nach, lower(left(r.name, 1)) || substr(r.name, 2));
    elsif r.art = 'npc' and r.npc_id is not null then update npcs set welt_ort = r.nach where id = r.npc_id and village_id is null and tot_at is null;
    end if;
  end loop;
  delete from welt_reisende where fertig and bis < now() - interval '2 days';
  -- Verstärkung im Krieg: etwa alle zwölf Stunden je Krieg ein Zug ins Heerlager
  for k in select * from welt_kriege where status = 'aktiv' loop
    continue when random() > 1 / 12.0;
    for rk in select x.reich, x.sitz from (values (k.a_reich, k.a_ort), (k.b_reich, k.b_ort)) x(reich, sitz) order by random() limit 1 loop
      select o.* into v from welt_orte o where o.reich = rk.reich and o.id <> rk.sitz and o.village_id is null and o.art in ('dorf', 'burg', 'stadt') order by random() limit 1;
      if v.id is not null then
        rfarbe := (select wr2.farbe from welt_reiche wr2 where wr2.id = rk.reich);
        insert into welt_reisende (art, name, text, von, nach, bis, anzahl, farbe, reich)
          values ('heer', 'Verstärkung für ' || krieg_reich_name(rk.reich), 'Bewaffnete aus ' || v.name || ' marschieren ins Heerlager vor ' || ort_name(rk.sitz) || '.', v.id, rk.sitz,
                  now() + make_interval(mins => round(greatest(360, coalesce(reise_minuten(v.id, rk.sitz), 240) * 2.5))::int), 8 + floor(random() * 15)::int, rfarbe, rk.reich);
      end if;
    end loop;
  end loop;
  -- Nachschub: es sind immer etwa neun bis zwölf Gruppen unterwegs
  n := (select count(*) from welt_reisende where not fertig and art not in ('bande', 'heer'));
  while n < 10 and neu < 3 loop
    neu := neu + 1; n := n + 1;
    w := random();
    rart := case when w < 0.28 then 'haendler' when w < 0.40 then 'pilger' when w < 0.50 then 'jaeger' when w < 0.58 then 'gaukler' when w < 0.70 then 'bote' when w < 0.76 then 'ritter' else 'npc' end;
    select o.* into v from welt_orte o where o.art <> 'sonder' order by random() limit 1;
    select o.* into z from welt_orte o where o.id <> v.id and (o.art <> 'sonder' or rart in ('pilger', 'jaeger'))
      and sqrt(power(o.x - v.x, 2) + power(o.y - v.y, 2)) between 200 and 1100 order by random() limit 1;
    continue when z.id is null;
    dauer := greatest(90, coalesce(reise_minuten(v.id, z.id), 150));
    rfarbe := (select wr2.farbe from welt_reiche wr2 where wr2.id = v.reich);
    anz := 1; npcid := null;
    if rart = 'haendler' then nm := 'Händlerzug'; txt := 'Händler mit ' || (array['Tuch und Salz', 'Eisen und Werkzeug', 'Wein aus dem Süden', 'Pelzen und Bernstein', 'Gewürzen'])[1 + floor(random() * 5)::int] || ' auf dem Weg nach ' || z.name || '.'; anz := 2; dauer := dauer * 3.5;
    elsif rart = 'pilger' then nm := 'Pilger'; txt := 'Pilger auf dem Weg nach ' || z.name || '. Sie singen leise, wenn sie durch Wälder gehen.'; anz := 3 + floor(random() * 3)::int; dauer := dauer * 4.0;
    elsif rart = 'jaeger' then nm := 'Jagdgesellschaft'; txt := 'Eine Jagdgesellschaft aus ' || v.name || ' folgt einer Fährte Richtung ' || z.name || '.'; anz := 3; dauer := dauer * 2.5;
    elsif rart = 'gaukler' then nm := 'Gaukler'; txt := 'Gaukler und Spielleute ziehen nach ' || z.name || ' – dort wird es bald ein Fest geben.'; anz := 3; dauer := dauer * 3.0;
    elsif rart = 'bote' then nm := 'Bote von ' || coalesce(krieg_reich_name(v.reich), v.name); txt := 'Ein Bote in den Farben von ' || coalesce(krieg_reich_name(v.reich), v.name) || ' reitet nach ' || z.name || '. Was er bei sich trägt, verrät er nicht.'; dauer := dauer * 1.0;
    elsif rart = 'ritter' then nm := 'Ritter von ' || coalesce(krieg_reich_name(v.reich), v.name); txt := 'Eine Rotte Ritter aus ' || v.name || ' reitet nach ' || z.name || '.'; anz := 3; dauer := dauer * 1.8;
    else
      select n2.id, n2.name, n2.job into npc from npcs n2 where n2.village_id is null and n2.tot_at is null and not n2.namenlos and not n2.reserviert
        and not exists (select 1 from welt_reisende wr where wr.npc_id = n2.id and not wr.fertig)
        and not exists (select 1 from quest_runs q where q.status = 'laeuft' and n2.id = any(q.begleiter)) order by random() limit 1;
      if npc.id is null then continue; end if;
      npcid := npc.id;
      if (select welt_ort from npcs where id = npc.id) is not null then select o.* into v from welt_orte o where o.id = (select welt_ort from npcs where id = npc.id); end if;
      nm := npc.name; txt := npc.name || ' (' || coalesce(npc.job, 'Wanderer') || ') ist unterwegs nach ' || z.name || '.'; dauer := greatest(90, coalesce(reise_minuten(v.id, z.id), 150)) * 2.5;
    end if;
    insert into welt_reisende (art, name, text, von, nach, ab, bis, anzahl, farbe, npc_id, reich)
      values (rart, nm, txt, v.id, z.id, now(), now() + make_interval(mins => round(dauer)::int), anz, rfarbe, npcid, v.reich);
  end loop;
  return neu;
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$    'reisende', (select coalesce(json_agg(json_build_object('id', r.id, 'art', r.art, 'name', r.name, 'text', r.text, 'von', a.id, 'nach', b.id,
        'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y), 'ab', r.ab, 'bis', r.bis, 'anzahl', r.anzahl, 'farbe', r.farbe,
        'ziel_name', b.name, 'look', case when r.npc_id is not null then (select n.look from npcs n where n.id = r.npc_id) end)), '[]'::json)
      from welt_reisende r join welt_orte a on a.id = r.von join welt_orte b on b.id = r.nach where not r.fertig),
    'marken', (select coalesce(json_agg(json_build_object('id', m.id, 'art', m.art,$n0$ in d) = 0 then
    if position($o0$    'marken', (select coalesce(json_agg(json_build_object('id', m.id, 'art', m.art,$o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    'marken', (select coalesce(json_agg(json_build_object('id', m.id, 'art', m.art,$o0$, $n0$    'reisende', (select coalesce(json_agg(json_build_object('id', r.id, 'art', r.art, 'name', r.name, 'text', r.text, 'von', a.id, 'nach', b.id,
        'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y), 'ab', r.ab, 'bis', r.bis, 'anzahl', r.anzahl, 'farbe', r.farbe,
        'ziel_name', b.name, 'look', case when r.npc_id is not null then (select n.look from npcs n where n.id = r.npc_id) end)), '[]'::json)
      from welt_reisende r join welt_orte a on a.id = r.von join welt_orte b on b.id = r.nach where not r.fertig),
    'marken', (select coalesce(json_agg(json_build_object('id', m.id, 'art', m.art,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.kriege_pruefen()'::regprocedure);
  if position($n0$  if random() < 1 / 45.0 then begin perform welt_bande_losschicken(); exception when others then perform tick_fehler_merken('welt_bande_losschicken', sqlerrm); end; end if;
  begin perform welt_reisende_tick(); exception when others then perform tick_fehler_merken('welt_reisende_tick', sqlerrm); end;$n0$ in d) = 0 then
    if position($o0$  if random() < 1 / 45.0 then begin perform welt_ueberfall_ki(); exception when others then perform tick_fehler_merken('welt_ueberfall_ki', sqlerrm); end; end if;$o0$ in d) = 0 then raise exception 'Patch kriege_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  if random() < 1 / 45.0 then begin perform welt_ueberfall_ki(); exception when others then perform tick_fehler_merken('welt_ueberfall_ki', sqlerrm); end; end if;$o0$, $n0$  if random() < 1 / 45.0 then begin perform welt_bande_losschicken(); exception when others then perform tick_fehler_merken('welt_bande_losschicken', sqlerrm); end; end if;
  begin perform welt_reisende_tick(); exception when others then perform tick_fehler_merken('welt_reisende_tick', sqlerrm); end;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_my_residents()'::regprocedure);
  if position($n0$where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.namenlos and not n.reserviert and not exists (select 1 from welt_reisende wr where wr.npc_id = n.id and not wr.fertig)$n0$ in d) = 0 then
    if position($o0$where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.namenlos and not n.reserviert$o0$ in d) = 0 then raise exception 'Patch get_my_residents(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.namenlos and not n.reserviert$o0$, $n0$where n.village_id is null and n.travel_to is null and n.tot_at is null and not n.namenlos and not n.reserviert and not exists (select 1 from welt_reisende wr where wr.npc_id = n.id and not wr.fertig)$n0$);
  end if;
  execute d;
end $p$;
