-- 121: Kriegsbericht (erzeugt von tools/m121.py)
alter table welt_kriege add column if not exists bericht text, add column if not exists bericht_titel text;

-- Kriegsbericht: Dauer, Ausgang, alle Schlachten, Wendungen, wer mitgekämpft hat und wem die umkämpften Orte heute gehören
create or replace function krieg_bericht(p_krieg bigint) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare k welt_kriege; brenn text; brenn_n int; titel text; t text; zeilen text := ''; x record; tage int; spieler text; held text; orte text;
  dat text := 'DD.MM.';
begin
  select * into k from welt_kriege where id = p_krieg; if k.id is null then return null; end if;
  -- Brennpunkt: der Ort mit den meisten Schlachten
  select s.ort, count(*) into brenn, brenn_n from schlachten s where p_krieg in (s.krieg_id, s.krieg_beitrag) group by s.ort order by count(*) desc, max(s.erstellt) desc limit 1;
  titel := 'Der Krieg um ' || coalesce(ort_name(brenn), krieg_reich_name(k.b_reich));
  tage := greatest(1, ceil(extract(epoch from (coalesce(k.ende, now()) - k.beginn)) / 86400))::int;
  t := 'Vom ' || to_char(k.beginn at time zone 'Europe/Berlin', dat) || ' bis ' || case when k.ende is null then 'heute' else to_char(k.ende at time zone 'Europe/Berlin', dat) end
       || ' (' || tage || case when tage = 1 then ' Tag' else ' Tage' end || ') standen sich ' || krieg_reich_name(k.a_reich) || ' und ' || krieg_reich_name(k.b_reich) || ' gegenüber'
       || coalesce(' – ' || k.grund, '') || '. ' || coalesce(k.schlachten, 0) || ' Schlachten, Stand ' || coalesce(k.siege_a, 0) || ' : ' || coalesce(k.siege_b, 0) || ' für ' || krieg_reich_name(k.a_reich) || '.';
  if brenn is not null and brenn_n >= 2 then t := t || ' Dreh- und Angelpunkt war ' || ort_name(brenn) || ' – hier wurde ' || brenn_n || '-mal gekämpft.'; end if;
  t := t || E'\n\n' || case when k.status = 'aktiv' then 'Noch ist der Krieg nicht entschieden.' else coalesce(k.ergebnis, 'Der Krieg ist vorbei.') end;
  -- Die Schlachten
  for x in select s.erstellt, ort_name(s.ort) wo, s.a_name, s.v_name, s.status, s.ergebnis->>'sieger' sieger, s.ergebnis->>'fall' fall, s.krieg_beitrag is not null beitrag,
                  (select string_agg(tn.name, ', ') from schlacht_teilnehmer tn where tn.schlacht_id = s.id and tn.typ = 'spieler' and tn.kampf_mod is not null) wer
             from schlachten s where p_krieg in (s.krieg_id, s.krieg_beitrag) order by s.erstellt loop
    zeilen := zeilen || E'\n• ' || to_char(x.erstellt at time zone 'Europe/Berlin', dat) || ' ' || x.wo || ': ' || x.a_name || ' gegen ' || x.v_name || ' – '
      || case when x.status <> 'vorbei' then 'noch nicht entschieden' when x.fall = 'wunder' then 'unerwarteter Sieg für ' || coalesce(x.sieger, '?') else 'Sieg für ' || coalesce(x.sieger, '?') end
      || case when x.beitrag then ' (zählt für den Krieg)' else '' end || coalesce(' · gekämpft haben: ' || x.wer, '');
  end loop;
  if zeilen <> '' then t := t || E'\n\nDie Schlachten:' || zeilen; end if;
  -- Wendungen
  if jsonb_array_length(coalesce(k.chronik, '[]')) > 0 then
    t := t || E'\n\nWendungen: ' || (select string_agg((c->>'titel') || coalesce(' (zugunsten von ' || krieg_reich_name(c->>'fuer') || ')', ''), ', ') from jsonb_array_elements(k.chronik) c) || '.';
  end if;
  -- Wer selbst gekämpft hat
  select string_agg(n || case when c > 1 then ' (' || c || ' Kämpfe)' else '' end, ', ' order by c desc, n), (array_agg(n order by c desc, n))[1]
    into spieler, held
    from (select tn.name n, count(*) c from schlacht_teilnehmer tn join schlachten s on s.id = tn.schlacht_id
          where p_krieg in (s.krieg_id, s.krieg_beitrag) and tn.typ = 'spieler' and tn.kampf_mod is not null group by tn.name) z;
  t := t || E'\n\n' || case when spieler is null then 'Kein Abenteurer hat selbst zur Waffe gegriffen – die Heere der Reiche fochten allein.'
                            when position(',' in spieler) = 0 then 'Selbst gekämpft hat: ' || spieler || '.' else 'Selbst gekämpft haben: ' || spieler || '. Am häufigsten in der ersten Reihe stand ' || held || '.' end;
  -- Wem die umkämpften Orte heute gehören
  select string_agg(o.name || ' – ' || coalesce((select name from welt_reiche where id = o.reich), 'frei'), ', ' order by o.name) into orte
    from welt_orte o where o.id in (select s.ort from schlachten s where p_krieg in (s.krieg_id, s.krieg_beitrag));
  if orte is not null then t := t || E'\n\nDie umkämpften Orte heute: ' || orte || '.'; end if;
  if k.beute is not null then t := t || ' Als Kriegsbeute wechselte ' || ort_name(k.beute) || ' den Herrn.'; end if;
  return jsonb_build_object('titel', titel, 'text', t);
end $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_beenden(bigint)'::regprocedure);
  if position($n0$  update welt_kriege set status = 'frieden', ende = now(), ergebnis = txt where id = k.id;
  update welt_kriege set bericht = krieg_bericht(k.id)->>'text', bericht_titel = krieg_bericht(k.id)->>'titel' where id = k.id;$n0$ in d) = 0 then
    if position($o0$  update welt_kriege set status = 'frieden', ende = now(), ergebnis = txt where id = k.id;$o0$ in d) = 0 then raise exception 'Patch krieg_beenden(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  update welt_kriege set status = 'frieden', ende = now(), ergebnis = txt where id = k.id;$o0$, $n0$  update welt_kriege set status = 'frieden', ende = now(), ergebnis = txt where id = k.id;
  update welt_kriege set bericht = krieg_bericht(k.id)->>'text', bericht_titel = krieg_bericht(k.id)->>'titel' where id = k.id;$n0$);
  end if;
  if position($n1$  perform welt_tat_neu('frieden', coalesce(case when sieger = k.b_reich then k.b_ort end, k.a_ort), 'Kriegsbericht: ' || (select bericht_titel from welt_kriege where id = k.id) || coalesce(' – ' || krieg_reich_name(sieger) || ' siegt', ' – Waffenstillstand'), (select bericht from welt_kriege where id = k.id),$n1$ in d) = 0 then
    if position($o1$  perform welt_tat_neu('frieden', coalesce(case when sieger = k.b_reich then k.b_ort end, k.a_ort), coalesce('Kriegsende: ' || krieg_reich_name(sieger) || ' siegt', 'Waffenstillstand'), txt,$o1$ in d) = 0 then raise exception 'Patch krieg_beenden(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  perform welt_tat_neu('frieden', coalesce(case when sieger = k.b_reich then k.b_ort end, k.a_ort), coalesce('Kriegsende: ' || krieg_reich_name(sieger) || ' siegt', 'Waffenstillstand'), txt,$o1$, $n1$  perform welt_tat_neu('frieden', coalesce(case when sieger = k.b_reich then k.b_ort end, k.a_ort), 'Kriegsbericht: ' || (select bericht_titel from welt_kriege where id = k.id) || coalesce(' – ' || krieg_reich_name(sieger) || ' siegt', ' – Waffenstillstand'), (select bericht from welt_kriege where id = k.id),$n1$);
  end if;
  execute d;
end $p$;
