
-- Wen eine Fehde angeht und warum (null = niemanden besonders)
create or replace function public.fehde_bezug(p_uid uuid, p_a text, p_b text) returns text language plpgsql stable security definer set search_path = public as $$
declare mr text := reich_von(p_uid); ra text := (select reich from welt_orte where id = p_a); rb text := (select reich from welt_orte where id = p_b); h text := heim_ort(p_uid);
begin
  if h in (p_a, p_b) then return 'Dein eigener Ort ist beteiligt.'; end if;
  if exists (select 1 from welt_orte where id in (p_a, p_b) and herr = p_uid) then return 'Eines deiner Lehen ist beteiligt.'; end if;
  if mr is not null and mr <> 'frei' then
    if mr in (ra, rb) then return 'Ein Ort deines Reichs ist beteiligt.'; end if;
    if reich_bez(mr, ra, 'buendnis') then return ort_name(p_a) || ' gehört zu einem verbündeten Reich.'; end if;
    if reich_bez(mr, rb, 'buendnis') then return ort_name(p_b) || ' gehört zu einem verbündeten Reich.'; end if;
  end if;
  return null;
end $$;

create or replace function public.fehde_melden(p_ereignis bigint) returns int language plpgsql volatile security definer set search_path = public as $$
declare e welt_ereignisse; p record; b text; n int := 0;
begin
  select * into e from welt_ereignisse where id = p_ereignis and art = 'fehde';
  if e.id is null then return 0; end if;
  for p in select id from profiles where character_name is not null loop
    b := fehde_bezug(p.id, e.ort, e.ziel);
    continue when b is null;
    perform hinweis_neu(p.id, 'info', 'Fehde: ' || ort_name(e.ort) || ' gegen ' || ort_name(e.ziel),
      e.text || ' ' || b || ' Eine Fehde ist kein Krieg: ein paar Tage Kämpfe, erobert wird nichts. Auf der Karte kannst du dich einer Seite anschließen. Sie endet spätestens am '
        || to_char(e.bis at time zone 'Europe/Berlin', 'FMDD.FMMM.'), jsonb_build_object('fehde_start', e.id));
    n := n + 1;
  end loop;
  return n;
end $$;

-- Laufende Fehden für die Diplomatie
create or replace function public.fehden_aktiv() returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', e.id, 'a', e.ort, 'a_name', x.name, 'a_reich', x.reich, 'b', e.ziel, 'b_name', y.name, 'b_reich', y.reich,
      'text', e.text, 'bis', e.bis, 'bezug', fehde_bezug(auth.uid(), e.ort, e.ziel)) order by e.von desc), '[]'::json)
  from welt_ereignisse e join welt_orte x on x.id = e.ort join welt_orte y on y.id = e.ziel
  where e.art = 'fehde' and e.bis > now() and not e.erledigt;
$$;
grant execute on function public.fehden_aktiv() to authenticated;
revoke execute on function public.fehde_melden(bigint) from public, anon, authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_tick()'::regprocedure);
  if position($n0$perform welt_ereignis(r.a, 'fehde', 'Fehde zwischen ' || ln || ' und ' || sn || ': ' || coalesce(r.grund, 'alter Groll') || '.', make_interval(days => 2 + floor(random() * 4)::int), r.b);
        perform fehde_melden((select max(id) from welt_ereignisse where art = 'fehde' and ort = r.a and ziel = r.b));$n0$ in d) = 0 then
    if position($o0$perform welt_ereignis(r.a, 'fehde', 'Fehde zwischen ' || ln || ' und ' || sn || ': ' || coalesce(r.grund, 'alter Groll') || '.', make_interval(days => 2 + floor(random() * 4)::int), r.b);$o0$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$perform welt_ereignis(r.a, 'fehde', 'Fehde zwischen ' || ln || ' und ' || sn || ': ' || coalesce(r.grund, 'alter Groll') || '.', make_interval(days => 2 + floor(random() * 4)::int), r.b);$o0$, $n0$perform welt_ereignis(r.a, 'fehde', 'Fehde zwischen ' || ln || ' und ' || sn || ': ' || coalesce(r.grund, 'alter Groll') || '.', make_interval(days => 2 + floor(random() * 4)::int), r.b);
        perform fehde_melden((select max(id) from welt_ereignisse where art = 'fehde' and ort = r.a and ziel = r.b));$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.hinweis_neu(uuid,text,text,text,jsonb)'::regprocedure);
  if position($n0$insert into hinweise (player_id, typ, titel, text, ref, erledigt) values (p_uid, p_typ, p_titel, p_text, p_ref, p_typ = 'info' and p_ref ? 'gilde_mission');$n0$ in d) = 0 then
    if position($o0$insert into hinweise (player_id, typ, titel, text, ref) values (p_uid, p_typ, p_titel, p_text, p_ref);$o0$ in d) = 0 then raise exception 'Patch hinweis_neu(uuid,text,text,text,jsonb): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$insert into hinweise (player_id, typ, titel, text, ref) values (p_uid, p_typ, p_titel, p_text, p_ref);$o0$, $n0$insert into hinweise (player_id, typ, titel, text, ref, erledigt) values (p_uid, p_typ, p_titel, p_text, p_ref, p_typ = 'info' and p_ref ? 'gilde_mission');$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.news_postfach()'::regprocedure);
  if position($n0$        from hinweise h where h.player_id = uid and h.erstellt > now() - interval '21 days' and h.erledigt and not (h.ref ? 'gilde_mission')$n0$ in d) = 0 then
    if position($o0$        from hinweise h where h.player_id = uid and h.erstellt > now() - interval '21 days'$o0$ in d) = 0 then raise exception 'Patch news_postfach(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$        from hinweise h where h.player_id = uid and h.erstellt > now() - interval '21 days'$o0$, $n0$        from hinweise h where h.player_id = uid and h.erstellt > now() - interval '21 days' and h.erledigt and not (h.ref ? 'gilde_mission')$n0$);
  end if;
  if position($n1$        from welt_taten t where t.at > now() - interval '21 days' and t.art <> 'story' and (t.gross >= 2 or t.player_id = uid or t.art in ('intrige', 'krieg', 'frieden'))
          and not (t.player_id = uid and exists (select 1 from hinweise h2 where h2.player_id = uid and h2.erstellt between t.at - interval '3 minutes' and t.at + interval '3 minutes'))$n1$ in d) = 0 then
    if position($o1$        from welt_taten t where t.at > now() - interval '21 days' and t.art <> 'story' and (t.gross >= 2 or t.player_id = uid or t.art in ('intrige', 'krieg', 'frieden'))$o1$ in d) = 0 then raise exception 'Patch news_postfach(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$        from welt_taten t where t.at > now() - interval '21 days' and t.art <> 'story' and (t.gross >= 2 or t.player_id = uid or t.art in ('intrige', 'krieg', 'frieden'))$o1$, $n1$        from welt_taten t where t.at > now() - interval '21 days' and t.art <> 'story' and (t.gross >= 2 or t.player_id = uid or t.art in ('intrige', 'krieg', 'frieden'))
          and not (t.player_id = uid and exists (select 1 from hinweise h2 where h2.player_id = uid and h2.erstellt between t.at - interval '3 minutes' and t.at + interval '3 minutes'))$n1$);
  end if;
  if position($n2$      select i.*, i.kat = 'charakter' or (i.at < start and i.kat <> 'chronik') or exists$n2$ in d) = 0 then
    if position($o2$      select i.*, (i.at < start and i.kat <> 'chronik') or exists$o2$ in d) = 0 then raise exception 'Patch news_postfach(): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$      select i.*, (i.at < start and i.kat <> 'chronik') or exists$o2$, $n2$      select i.*, i.kat = 'charakter' or (i.at < start and i.kat <> 'chronik') or exists$n2$);
  end if;
  execute d;
end $p$;


-- Alte Gilden-Hinweise aus „Zu tun“ nehmen (stehen unter „Gilde“)
update public.hinweise set erledigt = true where ref ? 'gilde_mission' and typ = 'info' and not erledigt;
-- Laufende Fehden nachmelden
do $f$ declare e record; begin
  for e in select id from public.welt_ereignisse where art = 'fehde' and bis > now() and not erledigt loop perform public.fehde_melden(e.id); end loop;
end $f$;
