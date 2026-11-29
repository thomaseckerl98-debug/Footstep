-- 058: Fehden mit Seiten (erzeugt von tools/m058.py)

alter table public.welt_ereignisse add column if not exists seiten jsonb not null default '{}'::jsonb;

-- Wie viele haben für eine Seite erfolgreich gekämpft?
create or replace function public.fehde_hilfe(p_ereignis bigint, p_seite text) returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from welt_ereignisse e, jsonb_each_text(e.seiten) s(uid, seite)
   where e.id = p_ereignis and s.seite = p_seite and coalesce((e.helfer->>s.uid)::boolean, false);
$$;

-- Kämpfe auf der Karte: Überfälle am Ort; Fehden an BEIDEN beteiligten Orten – man kämpft für den Ort, an dem man steht
create or replace function public.welt_kampf_info(p_ort text) returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', e.id, 'text', e.text, 'art', e.art,
      'gegner', case when e.text ~* '(wölf|wolf|bär|keiler|wild)' then 'tiere' else 'banditen' end,
      'hier', spieler_ort_jetzt(auth.uid()) = p_ort, 'geholfen', e.helfer ? auth.uid()::text, 'ort_name', ort_name(p_ort),
      'fehde', e.art = 'fehde', 'seite', case when e.ort = p_ort then 'a' else 'b' end,
      'fuer', ort_name(p_ort), 'gegen', ort_name(case when e.ort = p_ort then e.ziel else e.ort end),
      'a_name', ort_name(e.ort), 'b_name', ort_name(e.ziel), 'bis', e.bis,
      'meine_seite', e.seiten->>auth.uid()::text,
      'helfer_a', fehde_hilfe(e.id, 'a'), 'helfer_b', fehde_hilfe(e.id, 'b')) order by e.von desc), '[]'::json)
  from welt_ereignisse e
  where (e.ort = p_ort or (e.art = 'fehde' and e.ziel = p_ort)) and e.art in ('ueberfall', 'fehde') and not e.erledigt and (e.bis is null or e.bis > now());
$$;

create or replace function public.welt_kampf_ende(p_ereignis bigint, p_erfolg boolean) returns json language plpgsql security definer set search_path = public as $$
declare e welt_ereignisse; uid uuid := auth.uid(); nm text; vid bigint; heim text; hier text; seite text; fuer text; gegen text;
begin
  select * into e from welt_ereignisse where id = p_ereignis for update;
  if e.id is null or e.erledigt or e.art not in ('ueberfall', 'fehde') then raise exception 'Dieser Kampf ist schon vorbei.'; end if;
  hier := spieler_ort_jetzt(uid);
  if e.art = 'fehde' then
    if hier is distinct from e.ort and hier is distinct from e.ziel then raise exception 'Du musst in einem der beiden Orte sein, um mitzukämpfen.'; end if;
  elsif hier is distinct from e.ort then raise exception 'Du musst vor Ort sein, um mitzukämpfen.'; end if;
  if e.helfer ? uid::text then raise exception 'Du hast hier schon gekämpft.'; end if;
  perform pruefe_frei();
  select character_name into nm from profiles where id = uid; heim := heim_ort(uid);
  select id into vid from villages where owner_id = uid;
  -- Fehde: man kämpft für den Ort, an dem man steht. Der Kampf zählt erst, wenn die Fehde ausgetragen wird.
  if e.art = 'fehde' then
    seite := case when hier = e.ort then 'a' else 'b' end; fuer := hier; gegen := case when hier = e.ort then e.ziel else e.ort end;
    update welt_ereignisse set helfer = helfer || jsonb_build_object(uid::text, p_erfolg), seiten = seiten || jsonb_build_object(uid::text, seite) where id = e.id;
    if not p_erfolg then
      update profiles set zustand = 'verletzt', zustand_bis = now() + interval '4 hours' where id = uid;
      perform dipl_aendern(heim, fuer, 1);
      return json_build_object('ok', true, 'erfolg', false, 'text', 'Du musst dich verletzt zurückziehen. ' || ort_name(fuer) || ' rechnet dir den Mut trotzdem an.');
    end if;
    perform ansehen_add(uid, 6, 'Für ' || ort_name(fuer) || ' gekämpft');
    perform dipl_aendern(heim, fuer, 4); perform dipl_aendern(heim, gegen, -3);
    perform fert_xp(uid, 'kampf', 4);
    perform welt_tat_neu('kampf', fuer, nm || ' kämpft für ' || ort_name(fuer), nm || ' hat sich in der Fehde gegen ' || ort_name(gegen) || ' auf die Seite von ' || ort_name(fuer) || ' gestellt.', null, 1, uid, jsonb_build_object('ereignis', e.id));
    return json_build_object('ok', true, 'erfolg', true, 'text', ort_name(fuer) || ' wird dir das nicht vergessen – ' || ort_name(gegen) || ' schon gar nicht. Dein Sieg zählt, wenn die Fehde ausgetragen wird (in etwa '
      || greatest(1, round(extract(epoch from (e.bis - now())) / 3600))::int || ' Std.).');
  end if;
  update welt_ereignisse set helfer = helfer || jsonb_build_object(uid::text, p_erfolg) where id = e.id;
  if not p_erfolg then
    update profiles set zustand = 'verletzt', zustand_bis = now() + interval '4 hours' where id = uid;
    return json_build_object('ok', true, 'erfolg', false, 'text', 'Du musst dich zurückziehen, verletzt. Andere werden es versuchen.');
  end if;
  update welt_ereignisse set erledigt = true, bis = now() where id = e.id;
  perform ansehen_add(uid, 6, 'Gekämpft: ' || e.text);
  if e.ort = heim and vid is not null then insert into dorf_taten (player_id, village_id, art, titel) values (uid, vid, 'krise', e.text); end if;
  perform welt_tat_neu('kampf', e.ort, nm || ' kämpft bei ' || coalesce(ort_name(e.ort), 'einem Ort'), nm || ' hat bei ' || coalesce(ort_name(e.ort), 'einem Ort') || ' gekämpft: ' || e.text || ' Die Gefahr ist gebannt.', null, 1, uid, jsonb_build_object('ereignis', e.id));
  return json_build_object('ok', true, 'erfolg', true, 'text', 'Geschafft. Die Gefahr ist gebannt, und man wird davon erzählen.');
end $$;

-- Nach der Fehde: Helfer erfahren, wie es ausging; die Sieger bekommen etwas Ansehen dazu (gibt den Satz für die Chronik zurück)
create or replace function public.fehde_helfer_melden(p_ereignis bigint, p_a_siegt boolean) returns text language plpgsql security definer set search_path = public as $$
declare e welt_ereignisse; s record; namen text; n int; gewonnen boolean; fuer text;
begin
  select * into e from welt_ereignisse where id = p_ereignis;
  for s in select x.uid::uuid uid, x.seite, coalesce((e.helfer->>x.uid)::boolean, false) ok from jsonb_each_text(e.seiten) x(uid, seite) loop
    gewonnen := (s.seite = 'a') = p_a_siegt; fuer := case when s.seite = 'a' then e.ort else e.ziel end;
    if gewonnen then perform ansehen_add(s.uid, 4, 'Fehde gewonnen mit ' || ort_name(fuer)); perform dipl_aendern(heim_ort(s.uid), fuer, 2); end if;
    perform hinweis_neu(s.uid, 'info', case when gewonnen then 'Die Fehde ist gewonnen' else 'Die Fehde ist verloren' end,
      'Die Fehde zwischen ' || ort_name(e.ort) || ' und ' || ort_name(e.ziel) || ' ist ausgetragen. ' ||
      case when gewonnen then ort_name(fuer) || ' hat sich durchgesetzt – auch dank dir. Man spricht gut von dir.' else ort_name(fuer) || ' musste nachgeben. Dein Einsatz ist trotzdem nicht vergessen.' end,
      jsonb_build_object('fehde', e.id));
  end loop;
  select string_agg(p.character_name, ', '), count(*) into namen, n from jsonb_each_text(e.seiten) x(uid, seite) join profiles p on p.id = x.uid::uuid
   where coalesce((e.helfer->>x.uid)::boolean, false) and (x.seite = 'a') = p_a_siegt;
  if n = 0 then return null; end if;
  return ' An der Seite von ' || ort_name(case when p_a_siegt then e.ort else e.ziel end) || case when n = 1 then ' kämpfte ' else ' kämpften ' end || namen || '.';
end $$;

revoke execute on function public.fehde_hilfe(bigint, text), public.fehde_helfer_melden(bigint, boolean) from public, anon, authenticated;
grant execute on function public.welt_kampf_info(text), public.welt_kampf_ende(bigint, boolean) to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_tick()'::regprocedure);
  if position($n0$    sa := r.xs * (0.7 + random() * 0.6); sb := r.ys * (0.7 + random() * 0.6);
    -- Wer mitgekämpft hat, gibt den Ausschlag: je erfolgreichem Helfer +25 % (höchstens doppelt so stark)
    sa := sa * least(2, 1 + 0.25 * fehde_hilfe(r.id, 'a')); sb := sb * least(2, 1 + 0.25 * fehde_hilfe(r.id, 'b'));
$n0$ in d) = 0 then
    if position($o0$    sa := r.xs * (0.7 + random() * 0.6); sb := r.ys * (0.7 + random() * 0.6);
$o0$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    sa := r.xs * (0.7 + random() * 0.6); sb := r.ys * (0.7 + random() * 0.6);
$o0$, $n0$    sa := r.xs * (0.7 + random() * 0.6); sb := r.ys * (0.7 + random() * 0.6);
    -- Wer mitgekämpft hat, gibt den Ausschlag: je erfolgreichem Helfer +25 % (höchstens doppelt so stark)
    sa := sa * least(2, 1 + 0.25 * fehde_hilfe(r.id, 'a')); sb := sb * least(2, 1 + 0.25 * fehde_hilfe(r.id, 'b'));
$n0$);
  end if;
  if position($n1$    update welt_ereignisse set erledigt = true where id = r.id;
    perform welt_ereignis(sieg, 'frieden', 'Die Fehde ist beigelegt. ' || ln || ' musste ' || sn || ' Vieh und Silber zahlen – erobert wurde niemand.' || coalesce(fehde_helfer_melden(r.id, sieg = r.ort), ''), interval '1 day', los);$n1$ in d) = 0 then
    if position($o1$    update welt_ereignisse set erledigt = true where id = r.id;
    perform welt_ereignis(sieg, 'frieden', 'Die Fehde ist beigelegt. ' || ln || ' musste ' || sn || ' Vieh und Silber zahlen – erobert wurde niemand.', interval '1 day', los);$o1$ in d) = 0 then raise exception 'Patch welt_tick(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$    update welt_ereignisse set erledigt = true where id = r.id;
    perform welt_ereignis(sieg, 'frieden', 'Die Fehde ist beigelegt. ' || ln || ' musste ' || sn || ' Vieh und Silber zahlen – erobert wurde niemand.', interval '1 day', los);$o1$, $n1$    update welt_ereignisse set erledigt = true where id = r.id;
    perform welt_ereignis(sieg, 'frieden', 'Die Fehde ist beigelegt. ' || ln || ' musste ' || sn || ' Vieh und Silber zahlen – erobert wurde niemand.' || coalesce(fehde_helfer_melden(r.id, sieg = r.ort), ''), interval '1 day', los);$n1$);
  end if;
  execute d;
end $p$;
