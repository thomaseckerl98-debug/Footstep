-- 101: Welt im Wandel (erzeugt von tools/m101.py)
insert into items (id, name, art, bonus, schutz, beschreibung) values
  ('veteranenabzeichen', 'Veteranenabzeichen', 'fund', '{"einschuechtern": 1}', 0, 'Ein Abzeichen aus Bronze. Wer es trägt, war dabei, als Reiche um ihr Schicksal kämpften.'),
  ('ehrenmantel', 'Mantel der Getreuen', 'kleidung', '{"ueberreden": 1, "menschenkenntnis": 1}', 0, 'Vom Herrscher selbst verliehen. Am Hof öffnet er Türen.'),
  ('zerrissenes_banner', 'Zerrissenes Banner', 'fund', '{"beruhigen": 1}', 0, 'Das Banner einer verlorenen Sache. Man hebt es auf, damit niemand vergisst.'),
  ('beuteklinge', 'Klinge vom Schlachtfeld', 'waffe', '{"kampf": 1, "einschuechtern": 1}', 0, 'Gut geschmiedet, fremdes Wappen am Griff. Ihr früherer Besitzer braucht sie nicht mehr.')
on conflict (id) do nothing;

create or replace function welt_marke_setzen(p_art text, p_ort text, p_stunden numeric, p_text text, p_quelle text default null) returns bigint language plpgsql security definer set search_path = public as $$
declare mid bigint;
begin
  if p_art is null or p_art not in ('lager', 'rauch', 'fahnen', 'wache', 'spuren', 'fest', 'schlachtfeld', 'ruinen') or p_ort is null then return null; end if;
  delete from welt_marken where bis < now() - interval '1 day';
  insert into welt_marken (art, ort, text, bis, quelle) values (p_art, p_ort, left(p_text, 300), now() + make_interval(mins => round(greatest(1, p_stunden) * 60)::int), p_quelle) returning id into mid;
  return mid;
end $$;

-- ───────── Folgen einer Schlacht für die Karte ─────────
create or replace function schlacht_kartenfolgen(p_id bigint, p_vsieg boolean) returns void language plpgsql security definer set search_path = public as $$
declare s schlachten; o welt_orte; ar text; seat boolean;
begin
  select * into s from schlachten where id = p_id; if s.id is null then return; end if;
  select * into o from welt_orte where id = s.ort; if o.id is null then return; end if;
  if s.krieg_id is not null then
    perform welt_marke_setzen('schlachtfeld', s.ort, 24 * 14, 'Schlachtfeld: ' || s.a_name || ' gegen ' || s.v_name || ' (' || to_char(now() at time zone 'Europe/Berlin', 'DD.MM.') || '). '
      || case when p_vsieg then s.v_name || ' hielt stand.' else s.a_name || ' siegte.' end, 'schlacht:' || p_id);
    ar := (select reich from welt_orte where id = s.a_ort);
    seat := exists (select 1 from welt_reiche where sitz = o.id);
    -- Eine gewonnene Belagerung nimmt einen KI-Ort ein (nie ein Spielerdorf, nie einen Reichssitz)
    if s.art = 'belagerung' and not p_vsieg and ar is not null and o.village_id is null and o.herr is null and not seat and o.reich is distinct from ar then
      perform welt_ort_wechsel(o.id, ar);
      update welt_orte set haeuser = greatest(3, round(haeuser * 0.85)), einwohner = greatest(10, round(einwohner * 0.85)) where id = o.id;
      perform welt_marke_setzen('ruinen', o.id, 24 * 5, o.name || ' wurde eingenommen. Noch rauchen die Häuser am Ortsrand.', 'schlacht:' || p_id);
      perform welt_tat_neu('schlacht', o.id, o.name || ' fällt an ' || krieg_reich_name(ar),
        o.name || ' wurde eingenommen. Die Fahnen von ' || krieg_reich_name(ar) || ' wehen jetzt über dem Ort, und wer fliehen konnte, ist geflohen.',
        'Man sagt, in ' || o.name || ' habe jemand dem Feind die Tore geöffnet.', 3, null, jsonb_build_object('schlacht', p_id, 'eingenommen', o.id));
    end if;
  elsif not p_vsieg then
    perform welt_marke_setzen('ruinen', s.ort, 48, s.a_name || ' haben in ' || o.name || ' geplündert.', 'schlacht:' || p_id);
  else
    perform welt_marke_setzen('rauch', s.ort, 24, 'In ' || o.name || ' wurde ein Überfall abgewehrt.', 'schlacht:' || p_id);
  end if;
end $$;

-- ───────── Banden überfallen kleine KI-Dörfer (Weltgeschehen ohne Spielerbeteiligung) ─────────
create or replace function welt_ueberfall_ki() returns text language plpgsql security definer set search_path = public as $$
declare o welt_orte; bande text; erfolg boolean := random() < 0.4;
begin
  select w.* into o from welt_orte w where w.village_id is null and w.herr is null and w.art = 'dorf'
     and not exists (select 1 from welt_reiche r where r.sitz = w.id)
     and not exists (select 1 from welt_marken m where m.ort = w.id and m.bis > now() and m.art in ('ruinen', 'rauch'))
   order by random() limit 1;
  if o.id is null then return null; end if;
  bande := (array['Plünderer aus dem Nebelmoor', 'eine Räuberbande aus den Bergen', 'Wilderer mit Armbrüsten', 'versprengte Söldner'])[1 + floor(random() * 4)::int];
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

-- Für welches Reich kämpfte eine Seite? Im Krieg zählt das Reich des Angreifers bzw. sein Gegner – nicht, wem der Ort heute gehört
create or replace function sch_seite_reich(p_s bigint, p_seite text) returns text language sql stable security definer set search_path = public as $$
  select case when s.krieg_id is null then (select reich from welt_orte where id = case when p_seite = 'V' then s.v_ort else s.a_ort end)
              when p_seite = 'A' then (select reich from welt_orte where id = s.a_ort)
              else (select case when k.a_reich = (select reich from welt_orte where id = s.a_ort) then k.b_reich else k.a_reich end from welt_kriege k where k.id = s.krieg_id) end
    from schlachten s where s.id = p_s $$;
create or replace function krieg_held(p_krieg bigint, p_reich text) returns uuid language sql stable security definer set search_path = public as $$
  select t.player_id from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
   where s.krieg_id = p_krieg and t.player_id is not null and sch_seite_reich(s.id, t.seite) = p_reich order by random() limit 1 $$;

-- ───────── Lohn am Kriegsende ─────────
create or replace function krieg_lohn(p_krieg bigint, p_sieger text, p_klar boolean) returns void language plpgsql security definer set search_path = public as $$
declare k welt_kriege; x record; rn text; hn text; rsitz text; erg text; xp int; rp int; ans int; item text; wend text; story text; txt text;
begin
  select * into k from welt_kriege where id = p_krieg; if k.id is null then return; end if;
  wend := (select string_agg(e->>'titel', ', ') from jsonb_array_elements(k.chronik) e);
  for x in
    select z.uid, z.reich, count(distinct z.sid) n, string_agg(distinct z.ortname, ', ') orte from (
      select t.player_id uid, s.id sid, ort_name(s.ort) ortname,
             sch_seite_reich(s.id, t.seite) reich
        from schlachten s join schlacht_teilnehmer t on t.schlacht_id = s.id
       where s.krieg_id = k.id and t.player_id is not null and t.seite in ('A', 'V')) z
    where z.reich in (k.a_reich, k.b_reich) group by z.uid, z.reich loop
    select r.name, r.herrscher, r.sitz into rn, hn, rsitz from welt_reiche r where r.id = x.reich;
    erg := case when p_sieger is null then 'patt' when p_sieger = x.reich then 'sieg' else 'niederlage' end;
    xp := case erg when 'sieg' then 60 + 20 * least(5, x.n) when 'patt' then 45 + 15 * least(5, x.n) else 30 + 12 * least(5, x.n) end;
    if erg = 'sieg' and p_klar then xp := round(xp * 1.25); end if;
    rp := case erg when 'sieg' then 10 + 4 * least(5, x.n) when 'patt' then 7 + 3 * least(5, x.n) else 5 + 2 * least(5, x.n) end;
    ans := case erg when 'sieg' then 6 else 3 end;
    item := case when erg = 'sieg' and x.n >= 3 then 'ehrenmantel' when erg = 'sieg' then 'beuteklinge' when erg = 'patt' then 'veteranenabzeichen' else 'zerrissenes_banner' end;
    perform fert_segen_geben(x.uid, 'krieg', case erg when 'sieg' then 'Den Krieg gewonnen' when 'patt' then 'Veteran des Krieges' else 'Gezeichnet vom Krieg' end,
      array['kampf', 'flink', 'menschenkenntnis'], 8, xp, 'krieg:' || k.id,
      case erg when 'sieg' then rn || ' hat gesiegt – und du hast in ' || x.n || case when x.n > 1 then ' Schlachten' else ' Schlacht' end || ' dafür gekämpft.'
               when 'patt' then 'Keiner hat gewonnen. Aber du warst dabei, ' || x.n || case when x.n > 1 then ' Mal' else ' Mal' end || '.'
               else rn || ' hat verloren. Du hast trotzdem gekämpft – das zählt.' end);
    update profiles set ruhm = coalesce(profiles.ruhm, 0) + rp where id = x.uid;
    perform ansehen_add(x.uid, ans, 'Im Krieg für ' || rn);
    if heim_ort(x.uid) is not null and rsitz is not null then perform dipl_aendern(heim_ort(x.uid), rsitz, case erg when 'sieg' then 8 else 4 end); end if;
    insert into player_items (player_id, item_id, menge) values (x.uid, item, 1) on conflict do nothing;
    story := 'Der Krieg zwischen ' || krieg_reich_name(k.a_reich) || ' und ' || krieg_reich_name(k.b_reich) || ' ist vorbei. Du hast für ' || rn || ' gekämpft – '
      || x.n || case when x.n > 1 then ' Mal' else ' Mal' end || ', bei ' || x.orte || '. '
      || coalesce('Unvergessen: ' || wend || '. ', '')
      || case erg when 'sieg' then hn || ' hat dich zu sich rufen lassen und dir vor dem ganzen Hof gedankt.'
                  when 'patt' then 'Am Ende hat keiner gewonnen. ' || hn || ' wird sich trotzdem an deinen Namen erinnern.'
                  else 'Die Fahnen von ' || rn || ' wurden eingeholt. Doch wer an ihrer Seite stand, als es aussichtslos war, wird dort nie vergessen.' end;
    insert into player_journal (player_id, kind, key, title, text) values (x.uid, 'geruecht', 'krieg_' || k.id, left('Der Krieg um ' || krieg_reich_name(k.a_reich) || ' und ' || krieg_reich_name(k.b_reich), 80), left(story, 600))
      on conflict (player_id, key) do nothing;
    txt := story || ' Lohn: ' || xp || ' Erfahrung (Kampf, Flinkheit, Menschenkenntnis), +' || rp || ' Ruhm, +' || ans || ' Ansehen, bessere Beziehung zu ' || rn || ' und ein Erinnerungsstück: '
      || (select name from items where id = item) || '.';
    perform hinweis_neu(x.uid, 'info', case erg when 'sieg' then 'Sieg! Der Krieg ist gewonnen' when 'patt' then 'Der Krieg ist vorbei' else 'Der Krieg ist verloren – aber nicht vergebens' end, txt, jsonb_build_object('krieg_lohn', k.id));
    if x.n >= 3 then
      perform welt_tat_neu('kampf', coalesce(rsitz, k.a_ort), (select character_name from profiles where id = x.uid) || ', Streiter für ' || rn,
        (select character_name from profiles where id = x.uid) || ' hat im Krieg ' || x.n || ' Mal für ' || rn || ' gekämpft.', 'Man sagt, ' || hn || ' kenne den Namen.', 2, x.uid, jsonb_build_object('krieg', k.id));
    end if;
  end loop;
end $$;

-- ───────── Kriegsübersicht für die Diplomatie ─────────
create or replace function krieg_uebersicht() returns json language plpgsql stable security definer set search_path = public as $$
declare ich uuid := auth.uid();
begin
  return (select coalesce(json_agg(json_build_object(
      'id', k.id, 'status', k.status, 'grund', k.grund, 'beginn', k.beginn, 'ende', k.ende, 'ergebnis', k.ergebnis, 'siege_a', k.siege_a, 'siege_b', k.siege_b,
      'a', (select json_build_object('id', r.id, 'name', r.name, 'herrscher', r.herrscher, 'farbe', r.farbe, 'wappen', r.wappen, 'sitz', ort_name(r.sitz)) from welt_reiche r where r.id = k.a_reich),
      'b', (select json_build_object('id', r.id, 'name', r.name, 'herrscher', r.herrscher, 'farbe', r.farbe, 'wappen', r.wappen, 'sitz', ort_name(r.sitz)) from welt_reiche r where r.id = k.b_reich),
      'chronik', (select coalesce(json_agg(e order by e->>'at' desc), '[]'::json) from jsonb_array_elements(k.chronik) e),
      'schlacht', (select json_build_object('id', s.id, 'ort_name', ort_name(s.ort), 'status', s.status, 'prep_bis', s.prep_bis, 'a_name', s.a_name, 'v_name', s.v_name)
                     from schlachten s where s.krieg_id = k.id and s.status <> 'vorbei' order by s.id desc limit 1),
      'eingenommen', (select coalesce(json_agg(ort_name(t.ort)), '[]'::json) from welt_taten t where t.daten->>'eingenommen' is not null and (t.daten->>'schlacht')::bigint in (select id from schlachten where krieg_id = k.id)),
      'unterstuetzer', (select coalesce(json_agg(json_build_object('name', p.character_name, 'look', p.look, 'seite', u.reich, 'schlachten', u.n, 'ich', p.id = ich) order by u.n desc), '[]'::json)
        from (select z.uid, z.reich, count(distinct z.sid) n from (
                select t.player_id uid, s.id sid, sch_seite_reich(s.id, t.seite) reich
                  from schlachten s join schlacht_teilnehmer t on t.schlacht_id = s.id where s.krieg_id = k.id and t.player_id is not null and t.seite in ('A', 'V')) z
              where z.reich in (k.a_reich, k.b_reich) group by z.uid, z.reich) u join profiles p on p.id = u.uid)
    ) order by k.status = 'aktiv' desc, k.beginn desc), '[]'::json)
    from welt_kriege k where k.status = 'aktiv' or k.ende > now() - interval '5 days');
end $$;
do $kb$ declare d text; a int; b int; begin
  d := pg_get_functiondef('public.krieg_beenden(bigint)'::regprocedure);
  if position('perform krieg_lohn(' in d) = 0 then
    a := position(E'  if sieger is not null then\n    declare kx record;' in d);
    b := position('  update welt_kriege set status = ' || chr(39) || 'frieden' in d);
    if a = 0 or b = 0 or b < a then raise exception 'krieg_beenden: Lohnblock nicht gefunden'; end if;
    d := substr(d, 1, a - 1) || E'  perform krieg_lohn(k.id, sieger, klar);\n' || substr(d, b);
    execute d;
  end if;
end $kb$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.sch_aufloesen(bigint)'::regprocedure);
  if position($n0$  begin perform schlacht_dank(p_id, vsieg); exception when others then perform tick_fehler_merken('schlacht_dank ' || p_id, sqlerrm); end;
  begin perform schlacht_kartenfolgen(p_id, vsieg); exception when others then perform tick_fehler_merken('kartenfolgen ' || p_id, sqlerrm); end;$n0$ in d) = 0 then
    if position($o0$  begin perform schlacht_dank(p_id, vsieg); exception when others then perform tick_fehler_merken('schlacht_dank ' || p_id, sqlerrm); end;$o0$ in d) = 0 then raise exception 'Patch sch_aufloesen(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  begin perform schlacht_dank(p_id, vsieg); exception when others then perform tick_fehler_merken('schlacht_dank ' || p_id, sqlerrm); end;$o0$, $n0$  begin perform schlacht_dank(p_id, vsieg); exception when others then perform tick_fehler_merken('schlacht_dank ' || p_id, sqlerrm); end;
  begin perform schlacht_kartenfolgen(p_id, vsieg); exception when others then perform tick_fehler_merken('kartenfolgen ' || p_id, sqlerrm); end;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.kriege_pruefen()'::regprocedure);
  if position($n0$  -- Banden überfallen hin und wieder ein kleines KI-Dorf (im Schnitt etwa alle zwei Tage irgendwo)
  if random() < 1 / 45.0 then begin perform welt_ueberfall_ki(); exception when others then perform tick_fehler_merken('welt_ueberfall_ki', sqlerrm); end; end if;
  -- Intrigen an den Höfen: etwa alle zweieinhalb Tage$n0$ in d) = 0 then
    if position($o0$  -- Intrigen an den Höfen: etwa alle zweieinhalb Tage$o0$ in d) = 0 then raise exception 'Patch kriege_pruefen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  -- Intrigen an den Höfen: etwa alle zweieinhalb Tage$o0$, $n0$  -- Banden überfallen hin und wieder ein kleines KI-Dorf (im Schnitt etwa alle zwei Tage irgendwo)
  if random() < 1 / 45.0 then begin perform welt_ueberfall_ki(); exception when others then perform tick_fehler_merken('welt_ueberfall_ki', sqlerrm); end; end if;
  -- Intrigen an den Höfen: etwa alle zweieinhalb Tage$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.krieg_nach_schlacht(bigint)'::regprocedure);
  if position($n0$  a_sieg := sch_seite_reich(s.id, case when (s.ergebnis->>'v_sieg')::boolean then 'V' else 'A' end) = k.a_reich;$n0$ in d) = 0 then
    if position($o0$  a_sieg := ((s.ergebnis->>'v_sieg')::boolean) = ((select reich from welt_orte where id = s.v_ort) = k.a_reich);$o0$ in d) = 0 then raise exception 'Patch krieg_nach_schlacht(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  a_sieg := ((s.ergebnis->>'v_sieg')::boolean) = ((select reich from welt_orte where id = s.v_ort) = k.a_reich);$o0$, $n0$  a_sieg := sch_seite_reich(s.id, case when (s.ergebnis->>'v_sieg')::boolean then 'V' else 'A' end) = k.a_reich;$n0$);
  end if;
  execute d;
end $p$;
