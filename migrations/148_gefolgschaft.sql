-- 148: Gefolgschaft und überlegte Politik (erzeugt von tools/m148.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$declare s schlachten; f jsonb := '[]'; x record; vid bigint; n_l int; nm_l text;$n0$ in d) = 0 then
    if position($o0$declare s schlachten; f jsonb := '[]'; x record; vid bigint;$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$declare s schlachten; f jsonb := '[]'; x record; vid bigint;$o0$, $n0$declare s schlachten; f jsonb := '[]'; x record; vid bigint; n_l int; nm_l text;$n0$);
  end if;
  if position($n1$  -- Gefolgschaft: Die Lehen eines Spielers stellen Truppen für seine Kämpfe (nicht der umkämpfte Ort selbst)
  if s.art <> 'zweikampf' then
    for x in select q.seite, q.uid from (select 'A' seite, s.a_spieler uid union select 'V', s.v_spieler union select 'V', (select herr from welt_orte where id = s.v_ort)) q where q.uid is not null loop
      select count(*), string_agg(o.name, ', ' order by o.name) into n_l, nm_l from welt_orte o, welt_orte z
        where z.id = s.ort and o.herr = x.uid and o.id <> coalesce(s.v_ort, '') and o.id <> coalesce(s.a_ort, '') and sqrt(power(o.x - z.x, 2) + power(o.y - z.y, 2)) <= 1800;
      if n_l > 0 then f := f || jsonb_build_object('text', 'Gefolgschaft aus deinen Lehen (' || nm_l || ')', 'pp', case when x.seite = 'V' then 1 else -1 end * least(9, 3 * n_l)); end if;
    end loop;
    -- Im Krieg ziehen die KI-Orte des eigenen Reichs mit, wenn der Spieler angreift
    if s.a_spieler is not null and coalesce(s.krieg_id, s.krieg_beitrag) is not null then
      select count(*) into n_l from welt_orte o, welt_orte z where z.id = s.ort and o.reich = reich_von(s.a_spieler) and o.village_id is null and o.herr is null
        and o.art in ('dorf', 'kloster', 'burg', 'stadt', 'grossstadt') and sqrt(power(o.x - z.x, 2) + power(o.y - z.y, 2)) <= 1800;
      if n_l > 0 then f := f || jsonb_build_object('text', 'Waffenhilfe aus deinem Reich (' || n_l || case when n_l = 1 then ' Ort' else ' Orte' end || ')', 'pp', -least(6, 2 * n_l)); end if;
    end if;
  end if;
  -- Militärgebäude beider Seiten
$n1$ in d) = 0 then
    if position($o1$  -- Militärgebäude beider Seiten
$o1$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  -- Militärgebäude beider Seiten
$o1$, $n1$  -- Gefolgschaft: Die Lehen eines Spielers stellen Truppen für seine Kämpfe (nicht der umkämpfte Ort selbst)
  if s.art <> 'zweikampf' then
    for x in select q.seite, q.uid from (select 'A' seite, s.a_spieler uid union select 'V', s.v_spieler union select 'V', (select herr from welt_orte where id = s.v_ort)) q where q.uid is not null loop
      select count(*), string_agg(o.name, ', ' order by o.name) into n_l, nm_l from welt_orte o, welt_orte z
        where z.id = s.ort and o.herr = x.uid and o.id <> coalesce(s.v_ort, '') and o.id <> coalesce(s.a_ort, '') and sqrt(power(o.x - z.x, 2) + power(o.y - z.y, 2)) <= 1800;
      if n_l > 0 then f := f || jsonb_build_object('text', 'Gefolgschaft aus deinen Lehen (' || nm_l || ')', 'pp', case when x.seite = 'V' then 1 else -1 end * least(9, 3 * n_l)); end if;
    end loop;
    -- Im Krieg ziehen die KI-Orte des eigenen Reichs mit, wenn der Spieler angreift
    if s.a_spieler is not null and coalesce(s.krieg_id, s.krieg_beitrag) is not null then
      select count(*) into n_l from welt_orte o, welt_orte z where z.id = s.ort and o.reich = reich_von(s.a_spieler) and o.village_id is null and o.herr is null
        and o.art in ('dorf', 'kloster', 'burg', 'stadt', 'grossstadt') and sqrt(power(o.x - z.x, 2) + power(o.y - z.y, 2)) <= 1800;
      if n_l > 0 then f := f || jsonb_build_object('text', 'Waffenhilfe aus deinem Reich (' || n_l || case when n_l = 1 then ' Ort' else ' Orte' end || ')', 'pp', -least(6, 2 * n_l)); end if;
    end if;
  end if;
  -- Militärgebäude beider Seiten
$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_tick()'::regprocedure);
  if position($n0$and not ('gilde' = any(x.spezial)) and not ('gilde' = any(y.spezial)) and x.village_id is null and y.village_id is null
        -- Lehen folgen ihrem Herrn, Orte im Reich eines Spielers seiner Politik: sie zetteln selbst nichts an
        and x.herr is null and (select gruender from welt_reiche where id = x.reich) is null
        and x.reich is distinct from y.reich and not reich_bez(x.reich, y.reich, 'buendnis') and krieg_zwischen(x.reich, y.reich) is null
      order by random() limit 1;$n0$ in d) = 0 then
    if position($o0$and not ('gilde' = any(x.spezial)) and not ('gilde' = any(y.spezial)) and x.village_id is null and y.village_id is null order by random() limit 1;$o0$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$and not ('gilde' = any(x.spezial)) and not ('gilde' = any(y.spezial)) and x.village_id is null and y.village_id is null order by random() limit 1;$o0$, $n0$and not ('gilde' = any(x.spezial)) and not ('gilde' = any(y.spezial)) and x.village_id is null and y.village_id is null
        -- Lehen folgen ihrem Herrn, Orte im Reich eines Spielers seiner Politik: sie zetteln selbst nichts an
        and x.herr is null and (select gruender from welt_reiche where id = x.reich) is null
        and x.reich is distinct from y.reich and not reich_bez(x.reich, y.reich, 'buendnis') and krieg_zwischen(x.reich, y.reich) is null
      order by random() limit 1;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_schlacht(bigint)'::regprocedure);
  if position($n0$    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90 and p.id is distinct from k.erklaert_von;$n0$ in d) = 0 then
    if position($o0$    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90;$o0$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90;$o0$, $n0$    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90 and p.id is distinct from k.erklaert_von;$n0$);
  end if;
  if position($n1$    perform hinweis_neu(k.erklaert_von, 'entscheide',
      case when krieg_seite(k, vr) = 'a' then 'Angriff auf ' || ziel.name else 'Dein Krieg: ' || an || ' greift ' || ziel.name || ' an' end,
      case when krieg_seite(k, vr) = 'a' then an || ' greift ' || ziel.name || ' an, einen Ort deiner Seite (' || vn || '). Eure Leute verteidigen sich – kämpfe mit, damit der Ort hält. '
           else 'Euer Verbündeter ' || an || ' zieht gegen ' || ziel.name || ' (' || vn || '). Schließ dich an, um den Krieg zu entscheiden. ' end || 'Kriegsstand: ' || stand || '.', jsonb_build_object('schlacht', sid))$n1$ in d) = 0 then
    if position($o1$    perform hinweis_neu(k.erklaert_von, 'entscheide', 'Dein Krieg: Kampf um ' || ziel.name, an || ' gegen ' || vn || ' bei ' || ziel.name || '. Kämpfe mit, um den Krieg zu entscheiden. ' || stand || '.', jsonb_build_object('schlacht', sid))$o1$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    perform hinweis_neu(k.erklaert_von, 'entscheide', 'Dein Krieg: Kampf um ' || ziel.name, an || ' gegen ' || vn || ' bei ' || ziel.name || '. Kämpfe mit, um den Krieg zu entscheiden. ' || stand || '.', jsonb_build_object('schlacht', sid))$o1$, $n1$    perform hinweis_neu(k.erklaert_von, 'entscheide',
      case when krieg_seite(k, vr) = 'a' then 'Angriff auf ' || ziel.name else 'Dein Krieg: ' || an || ' greift ' || ziel.name || ' an' end,
      case when krieg_seite(k, vr) = 'a' then an || ' greift ' || ziel.name || ' an, einen Ort deiner Seite (' || vn || '). Eure Leute verteidigen sich – kämpfe mit, damit der Ort hält. '
           else 'Euer Verbündeter ' || an || ' zieht gegen ' || ziel.name || ' (' || vn || '). Schließ dich an, um den Krieg zu entscheiden. ' end || 'Kriegsstand: ' || stand || '.', jsonb_build_object('schlacht', sid))$n1$);
  end if;
  execute d;
end $p$;


-- Aufräumen: der Angriff auf Weißwacht war nicht befohlen
update welt_ereignisse set erledigt = true, bis = now(), text = 'Abgeblasen: Der Bund der welligen Geselligen hatte den Zug gegen Weißwacht nie befohlen. Die Leute aus Kalkgrube sind umgekehrt.'
  where ref = 'schlacht:30' and not erledigt;
update welt_taten set titel = 'Missverständnis vor Weißwacht', gross = 0,
  text = 'Ein Haufen aus Kalkgrube zog vor Weißwacht – ohne Befehl. Noch vor dem ersten Pfeil kam der Rückruf aus dem Bund der welligen Geselligen. Man hat sich bei der Grafschaft Rabenfels entschuldigt.',
  geruecht = 'Man sagt, vor Weißwacht habe es ein Missverständnis gegeben – geschossen wurde nicht.'
  where id = 181 and daten->>'schlacht' = '30';
