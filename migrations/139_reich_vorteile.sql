-- 139: Echte Vorteile für Orte im eigenen Reich
--  1. Kleine Abgaben: KI-Orte eines von Spielern gegründeten Reichs schicken dem Gründer täglich etwas aus ihrer Spezialität.
--  2. Hilfe im Kampf: Wird ein Spielerdorf belagert, schicken Reichsorte in der Nähe Bewaffnete (Vorteil im Schlachtfenster).
--  3. Handel & Reisen: Handelsabkommen im Reich werden eher angenommen, ohne Wartezeit nach Ablehnung und über weitere Wege;
--     Rastrecht: Reisen zwischen zwei Orten des eigenen Reichs sind 20 % schneller.
--  4. Ansehen & Gunst: Beziehungen der Spielerdörfer zu den Orten ihres Reichs erholen sich täglich ein wenig;
--     Gäste aus Orten des eigenen Reichs ziehen eher zu.
alter table public.welt_reiche add column if not exists vorteil_tag date;

-- Ware und Menge, die ein Ort als Abgabe schickt
create or replace function public.reich_abgabe_von(o public.welt_orte) returns jsonb language sql stable set search_path = public as $$
  select case
    when o.spezial && array['steinbruch'] then jsonb_build_object('stein', 4)
    when o.spezial && array['holz', 'harz', 'kohle', 'torf'] then jsonb_build_object('holz', 5)
    when o.spezial && array['salz', 'salzgarten', 'silber', 'wolle', 'pelz', 'markt', 'heiler'] then jsonb_build_object('waren', 2)
    else jsonb_build_object('nahrung', 6) end $$;

-- Rastrecht: zwischen zwei Orten des eigenen Reichs 20 % schneller
create or replace function public.reise_rast(p_uid uuid, p_von text, p_nach text, p_m integer) returns integer language sql stable security definer set search_path = public as $$
  select case when p_m is null or p_m <= 0 then p_m
              when coalesce(reich_von(p_uid), 'frei') <> 'frei'
                   and (select reich from welt_orte where id = p_von) = reich_von(p_uid)
                   and (select reich from welt_orte where id = p_nach) = reich_von(p_uid)
              then greatest(1, ceil(p_m * 0.8))::int else p_m end $$;

-- Täglich: Abgaben und Gunst
create or replace function public.reich_vorteile_tick() returns integer language plpgsql volatile security definer set search_path = public as $$
declare r welt_reiche; o welt_orte; pv record; summe jsonb; k text; fv bigint; n int := 0; liste text[];
begin
  for r in select * from welt_reiche where id <> 'frei' and sitz is not null and coalesce(vorteil_tag, '2000-01-01') < berlin_day() for update skip locked loop
    update welt_reiche set vorteil_tag = berlin_day() where id = r.id;
    -- Abgaben an den Reichsgründer (nur KI-Orte ohne Lehnsherrn; Lehen zahlen ihrem Herrn ohnehin)
    fv := case when r.gruender is not null then mein_dorf(r.gruender) end;
    if fv is not null then
      summe := '{}'; liste := '{}';
      for o in select * from welt_orte where reich = r.id and village_id is null and herr is null and art in ('dorf', 'kloster') loop
        for k in select jsonb_object_keys(reich_abgabe_von(o)) loop
          summe := summe || jsonb_build_object(k, coalesce((summe->>k)::numeric, 0) + round((reich_abgabe_von(o)->>k)::numeric * (0.5 + o.wohlstand / 100.0)));
        end loop;
        liste := liste || o.name;
      end loop;
      if summe <> '{}' then
        perform eco_add(fv, summe);
        perform eco_log(fv, 'handel', 'Abgaben aus dem Reich (' || array_to_string(liste, ', ') || '): ' ||
          (select string_agg(value || ' ' || eco_res_name(key), ', ') from jsonb_each_text(summe)) || '.', null, now());
        n := n + 1;
      end if;
    end if;
    -- Gunst: Beziehungen der Spielerdörfer zu den Orten des Reichs erholen sich
    for pv in select w.id from welt_orte w where w.reich = r.id and w.village_id is not null and not dorf_verlassen(w.village_id) loop
      perform dipl_aendern(pv.id, x.id, 1) from welt_orte x where x.reich = r.id and x.id <> pv.id and x.art <> 'sonder' and dipl_punkte(pv.id, x.id) < 20;
    end loop;
  end loop;
  return n;
end $$;

-- Takt: mit der Reichs-Einladung alle 15 Minuten (einmal am Tag wirksam)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladung_tick()'::regprocedure);
  if position('reich_vorteile_tick' in d) = 0 then
    if position($o$  begin perform reich_missionen_tick();$o$ in d) = 0 then raise exception 'Patch reich_einladung_tick: Ziel fehlt'; end if;
    d := replace(d, $o$  begin perform reich_missionen_tick();$o$, $n$  begin perform reich_vorteile_tick(); exception when others then perform tick_fehler_merken('reich_vorteile_tick', sqlerrm); end;
  begin perform reich_missionen_tick();$n$);
  end if;
  execute d;
end $p$;

-- Hilfe im Kampf: Waffenhilfe aus dem Reich bei Belagerung eines Spielerdorfs
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position('Waffenhilfe aus dem Reich' in d) = 0 then
    if position($o$  -- Militärgebäude beider Seiten$o$ in d) = 0 then raise exception 'Patch sch_faktoren: Ziel fehlt'; end if;
    d := replace(d, $o$  -- Militärgebäude beider Seiten$o$, $n$  -- Waffenhilfe aus dem Reich: Reichsorte in der Nähe eines belagerten Spielerdorfs schicken Bewaffnete
  if s.art = 'belagerung' and s.v_ort is not null and (select village_id from welt_orte where id = s.v_ort) is not null and coalesce((select reich from welt_orte where id = s.v_ort), 'frei') <> 'frei' then
    select count(*) into vid from welt_orte ro, welt_orte vo where vo.id = s.v_ort and ro.reich = vo.reich and ro.id <> vo.id and ro.art <> 'sonder'
       and ro.id is distinct from s.a_ort and sqrt(power(ro.x - vo.x, 2) + power(ro.y - vo.y, 2)) <= 1500;
    if vid > 0 then f := f || jsonb_build_object('text', 'Waffenhilfe aus dem Reich (' || vid || case when vid = 1 then ' Ort' else ' Orte' end || ')', 'pp', least(8, 2 * vid)); end if;
  end if;
  -- Militärgebäude beider Seiten$n$);
  end if;
  execute d;
end $p$;

-- Rastrecht beim Reisen
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reise_start(text)'::regprocedure);
  if position('reise_rast(' in d) = 0 then
    if position($o$m := rt_min(uid, m);$o$ in d) = 0 then raise exception 'Patch reise_start: Ziel fehlt'; end if;
    d := replace(d, $o$m := rt_min(uid, m);$o$, $n$m := rt_min(uid, m); m := reise_rast(uid, von, ziel, m);$n$);
  end if;
  execute d;
  d := pg_get_functiondef('public.reise_ziele()'::regprocedure);
  if position('reise_rast(' in d) = 0 then
    if position($o$when o.id = heim then rt_min(auth.uid(), heim_halb(reise_minuten(von, o.id))) else rt_min(auth.uid(), reise_minuten(von, o.id)) end)$o$ in d) = 0 then raise exception 'Patch reise_ziele: Ziel fehlt'; end if;
    d := replace(d, $o$when o.id = heim then rt_min(auth.uid(), heim_halb(reise_minuten(von, o.id))) else rt_min(auth.uid(), reise_minuten(von, o.id)) end)$o$,
      $n$when o.id = heim then reise_rast(auth.uid(), von, o.id, rt_min(auth.uid(), heim_halb(reise_minuten(von, o.id)))) else reise_rast(auth.uid(), von, o.id, rt_min(auth.uid(), reise_minuten(von, o.id))) end)$n$);
  end if;
  execute d;
end $p$;

-- Handel im Reich: eher angenommen, weiterer Weg, keine Wartezeit nach Ablehnung
do $p$ declare d text; begin
  d := pg_get_functiondef('public.handel_anfragen(text)'::regprocedure);
  if position('gleiches Reich' in d) = 0 then
    if position($o$  if m > 240 then raise exception$o$ in d) = 0 or position($o$  if exists (select 1 from handelsabkommen where status = 'abgelehnt' and a_ort = heim and b_ort = p_ziel and ende > now() - interval '2 days') then$o$ in d) = 0
       or position($o$score := st * 8 + 30 + match * 14 - m / 12.0 + random() * 25;$o$ in d) = 0 then raise exception 'Patch handel_anfragen: Ziel fehlt'; end if;
    d := replace(d, $o$  if m > 240 then raise exception$o$, $n$  -- gleiches Reich: weitere Handelswege, keine Wartezeit, mehr Vertrauen
  if m > greatest(240, (coalesce(o.reich, 'frei') <> 'frei' and o.reich = reich_von(uid))::int * 360) then raise exception$n$);
    d := replace(d, $o$  if exists (select 1 from handelsabkommen where status = 'abgelehnt' and a_ort = heim and b_ort = p_ziel and ende > now() - interval '2 days') then$o$,
                    $n$  if not (o.reich <> 'frei' and o.reich = reich_von(uid)) and exists (select 1 from handelsabkommen where status = 'abgelehnt' and a_ort = heim and b_ort = p_ziel and ende > now() - interval '2 days') then$n$);
    d := replace(d, $o$score := st * 8 + 30 + match * 14 - m / 12.0 + random() * 25;$o$, $n$score := st * 8 + 30 + match * 14 - m / 12.0 + random() * 25 + case when o.reich <> 'frei' and o.reich = reich_von(uid) then 25 else 0 end;$n$);
  end if;
  execute d;
end $p$;

-- Gäste aus dem eigenen Reich ziehen eher zu
do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_einladen_chance(uuid,bigint,bigint)'::regprocedure);
  if position('kommt aus deinem Reich' in d) = 0 then
    if position($o$  if meister then g := g || jsonb_build_object('text', 'du bist Dorfmeister', 'pp', 5); end if;$o$ in d) = 0 then raise exception 'Patch dorf_einladen_chance: Ziel fehlt'; end if;
    d := replace(d, $o$  if meister then g := g || jsonb_build_object('text', 'du bist Dorfmeister', 'pp', 5); end if;$o$, $n$  if meister then g := g || jsonb_build_object('text', 'du bist Dorfmeister', 'pp', 5); end if;
  if coalesce((select reich from welt_orte where village_id = p_v limit 1), 'frei') <> 'frei'
     and (select reich from welt_orte where village_id = p_v limit 1) = (select w.reich from welt_orte w where w.id = coalesce(n.welt_ort, (select w2.id from welt_orte w2 where w2.village_id = n.village_id limit 1))) then
    g := g || jsonb_build_object('text', 'kommt aus deinem Reich', 'pp', 10);
  end if;$n$);
  end if;
  execute d;
end $p$;

-- Die Beitrittsnachricht nennt die echten Vorteile
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_einladung_beitritt(bigint)'::regprocedure);
  d := replace(d, $o$Streit verfliegt schneller, und bei Angriffen hilft man sich.$o$,
    $n$Ab jetzt: Abgaben aus dem Ort (bei KI-Dörfern), Waffenhilfe bei Belagerungen eurer Dörfer, 20 % schnellere Reisen und leichterer Handel zwischen Reichsorten, und eure Beziehung erholt sich von selbst.$n$);
  execute d;
end $p$;
