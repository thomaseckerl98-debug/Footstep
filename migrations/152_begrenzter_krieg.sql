do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_schlacht(bigint)'::regprocedure);
  if position($n0$  -- Begrenzter Krieg (erklärt, mit Kriegsziel): nur die Kriegsführer kämpfen gegeneinander; Verbündete schicken nur Hilfstruppen
  if k.ziel is not null then
    ar_l := array[case when seite_a then k.a_reich else k.b_reich end]; vr_l := array[case when seite_a then k.b_reich else k.a_reich end];
  end if;
  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an
$n0$ in d) = 0 then
    if position($o0$  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an
$o0$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an
$o0$, $n0$  -- Begrenzter Krieg (erklärt, mit Kriegsziel): nur die Kriegsführer kämpfen gegeneinander; Verbündete schicken nur Hilfstruppen
  if k.ziel is not null then
    ar_l := array[case when seite_a then k.a_reich else k.b_reich end]; vr_l := array[case when seite_a then k.b_reich else k.a_reich end];
  end if;
  -- Angriffe der KI nur aus KI-Reichen; hat diese Seite keins, greift die andere an
$n0$);
  end if;
  if position($n1$  grund := case when k.ziel = 'erobern' and k.ziel_ort is not null and (select reich from welt_orte where id = k.ziel_ort) = ar then
      an || ' will ' || ziel.name || ' als Faustpfand nehmen – wer ' || ort_name(k.ziel_ort) || ' will, soll dafür bezahlen.'
    when k.ziel is not null then
      an || ' schlägt zurück und zieht gegen ' || ziel.name || '.'
    else (array[
$n1$ in d) = 0 then
    if position($o1$  grund := (array[
$o1$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$  grund := (array[
$o1$, $n1$  grund := case when k.ziel = 'erobern' and k.ziel_ort is not null and (select reich from welt_orte where id = k.ziel_ort) = ar then
      an || ' will ' || ziel.name || ' als Faustpfand nehmen – wer ' || ort_name(k.ziel_ort) || ' will, soll dafür bezahlen.'
    when k.ziel is not null then
      an || ' schlägt zurück und zieht gegen ' || ziel.name || '.'
    else (array[
$n1$);
  end if;
  if position($n2$'Späher melden Banner von ' || an || ' vor ' || ziel.name || '. Die Leute dort verrammeln die Tore.'])[1 + floor(random() * 3)::int] end
$n2$ in d) = 0 then
    if position($o2$'Späher melden Banner von ' || an || ' vor ' || ziel.name || '. Die Leute dort verrammeln die Tore.'])[1 + floor(random() * 3)::int]
$o2$ in d) = 0 then raise exception 'Patch krieg_schlacht(bigint): Ziel 2 fehlt'; end if;
    d := replace(d, $o2$'Späher melden Banner von ' || an || ' vor ' || ziel.name || '. Die Leute dort verrammeln die Tore.'])[1 + floor(random() * 3)::int]
$o2$, $n2$'Späher melden Banner von ' || an || ' vor ' || ziel.name || '. Die Leute dort verrammeln die Tore.'])[1 + floor(random() * 3)::int] end
$n2$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_faktoren(bigint)'::regprocedure);
  if position($n0$  -- Hilfstruppen: Verbündete eines Kriegsführers ziehen nicht selbst los, schicken aber Leute in die Schlachten ihrer Seite
  if s.art <> 'zweikampf' and coalesce(s.krieg_id, s.krieg_beitrag) is not null then
    for x in select q.seite, q.r from (select 'A' seite, coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) r
                                         union all select 'V', (select reich from welt_orte where id = s.v_ort)) q where q.r is not null loop
      select count(*), string_agg(w.name, ', ') into n_l, nm_l from welt_kriege k, welt_reiche w
       where k.id = coalesce(s.krieg_id, s.krieg_beitrag) and w.gruender is null and w.aufgeloest is null
         and w.id = any(case when x.r = k.a_reich then coalesce(k.a_mit, '{}') when x.r = k.b_reich then coalesce(k.b_mit, '{}') else '{}'::text[] end);
      if n_l > 0 then f := f || jsonb_build_object('text', 'Hilfstruppen aus ' || nm_l, 'pp', case when x.seite = 'V' then 1 else -1 end * least(4, 2 * n_l)); end if;
    end loop;
  end if;
  -- Militärgebäude beider Seiten
$n0$ in d) = 0 then
    if position($o0$  -- Militärgebäude beider Seiten
$o0$ in d) = 0 then raise exception 'Patch sch_faktoren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Militärgebäude beider Seiten
$o0$, $n0$  -- Hilfstruppen: Verbündete eines Kriegsführers ziehen nicht selbst los, schicken aber Leute in die Schlachten ihrer Seite
  if s.art <> 'zweikampf' and coalesce(s.krieg_id, s.krieg_beitrag) is not null then
    for x in select q.seite, q.r from (select 'A' seite, coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) r
                                         union all select 'V', (select reich from welt_orte where id = s.v_ort)) q where q.r is not null loop
      select count(*), string_agg(w.name, ', ') into n_l, nm_l from welt_kriege k, welt_reiche w
       where k.id = coalesce(s.krieg_id, s.krieg_beitrag) and w.gruender is null and w.aufgeloest is null
         and w.id = any(case when x.r = k.a_reich then coalesce(k.a_mit, '{}') when x.r = k.b_reich then coalesce(k.b_mit, '{}') else '{}'::text[] end);
      if n_l > 0 then f := f || jsonb_build_object('text', 'Hilfstruppen aus ' || nm_l, 'pp', case when x.seite = 'V' then 1 else -1 end * least(4, 2 * n_l)); end if;
    end loop;
  end if;
  -- Militärgebäude beider Seiten
$n0$);
  end if;
  execute d;
end $p$;


-- Schlacht 46: Rabenfels zieht nicht wegen Traubenhang allein in den Krieg
update schlachten set status = 'vorbei', krieg_id = null,
  ergebnis = jsonb_build_object('abgesagt', true, 'text', 'Graf Wulfhard ruft seine Leute vor Kalkgrube zurück. Für ein einzelnes Dorf der Ostmark riskiert Rabenfels keinen eigenen Feldzug – er schickt Markgräfin Ysolde nur Hilfstruppen.')
 where id = 46 and status <> 'vorbei';
update welt_kriege set schlachten = greatest(0, schlachten - 1), letzte_schlacht = null where id = 6 and status = 'aktiv';
update welt_ereignisse set erledigt = true, text = 'Abgeblasen: Graf Wulfhard ruft seine Leute vor Kalkgrube zurück. Rabenfels schickt der Ostmark nur Hilfstruppen.' where id = 18486;
update hinweise set erledigt = true where ref->>'schlacht' = '46' and not erledigt;
update welt_taten set titel = 'Rabenfels zögert', text = 'Kurz sah es aus, als zöge Graf Wulfhard gegen Kalkgrube. Dann kehrten seine Leute um: Für ein einzelnes Dorf der Ostmark riskiert Rabenfels keinen eigenen Feldzug. Er schickt Markgräfin Ysolde nur Hilfstruppen.',
  geruecht = 'Man sagt, Wulfhard lasse sich seine Treue gut bezahlen.', gross = 1 where id = 210;
