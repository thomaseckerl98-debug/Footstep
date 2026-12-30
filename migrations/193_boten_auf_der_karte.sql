-- Boten und Karren auf der Weltkarte

create table if not exists public.welt_boten (
  id bigserial primary key, art text not null check (art in ('taube', 'karren')), von text not null, nach text not null, von_x numeric, von_y numeric,
  ab timestamptz not null default now(), bis timestamptz not null, farbe text not null, spieler uuid references public.profiles(id) on delete set null);
alter table public.welt_boten enable row level security;
revoke all on public.welt_boten from anon, authenticated;
create index if not exists welt_boten_bis on public.welt_boten (bis);

-- Nur fürs Kartenbild. Fehler hier dürfen nie die eigentliche Aktion stören. Alte Zeilen werden wiederverwendet.
create or replace function public.bote_los(p_art text, p_von text, p_nach text, p_farbe text, p_uid uuid default null, p_bis timestamptz default null, p_ab timestamptz default now(), p_pos jsonb default null) returns void
language plpgsql security definer set search_path to 'public' as $f$
declare rid bigint; m int; v_bis timestamptz;
begin
  if p_von is null or p_nach is null or (p_von = p_nach and p_pos is null) then return; end if;
  if not exists (select 1 from welt_orte where id = p_von and x is not null) or not exists (select 1 from welt_orte where id = p_nach and x is not null) then return; end if;
  m := coalesce(reise_minuten(p_von, p_nach), 60);
  v_bis := coalesce(p_bis, p_ab + make_interval(mins => case when p_art = 'taube' then greatest(10, m / 2) else greatest(20, m) end));
  if v_bis <= now() then return; end if;
  select id into rid from welt_boten where bis < now() - interval '1 hour' order by bis limit 1 for update skip locked;
  if rid is not null then
    update welt_boten set art = p_art, von = p_von, nach = p_nach, von_x = (p_pos->>'x')::numeric, von_y = (p_pos->>'y')::numeric, ab = p_ab, bis = v_bis, farbe = p_farbe, spieler = p_uid where id = rid;
  else
    insert into welt_boten (art, von, nach, von_x, von_y, ab, bis, farbe, spieler) values (p_art, p_von, p_nach, (p_pos->>'x')::numeric, (p_pos->>'y')::numeric, p_ab, v_bis, p_farbe, p_uid);
  end if;
exception when others then perform tick_fehler_merken('bote_los', sqlerrm);
end $f$;

create or replace function public.trg_boten() returns trigger language plpgsql security definer set search_path to 'public' as $f$
declare n jsonb := to_jsonb(new); o jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else '{}'::jsonb end; h text; z text; x record; u uuid;
begin
  if tg_table_name = 'dorf_taube' then
    u := (n->>'player_id')::uuid; h := (select id from welt_orte where village_id = (n->>'village_id')::bigint limit 1); z := coalesce(n->'payload'->>'ort', h);
    if tg_op = 'INSERT' then
      if n->>'aktion' = 'baumaterial' then perform bote_los('karren', h, z, '#b5623c', u, (n->>'ankunft')::timestamptz);
      else perform bote_los('taube', coalesce(spieler_ort_jetzt(u), h), z, '#f2efe8', u, (n->>'ankunft')::timestamptz, now(), spieler_kartenpos(u)); end if;
    elsif n->>'aktion' = 'bauauftrag' and o->>'ergebnis' is null and n->>'ergebnis' is not null then perform bote_los('taube', z, h, '#f2efe8', u); end if;
  elsif tg_table_name = 'handelsabkommen' then
    if tg_op = 'INSERT' then perform bote_los('taube', n->>'a_ort', n->>'b_ort', '#e9cf94', (n->>'von')::uuid);
    elsif n->>'status' is distinct from o->>'status' then perform bote_los('taube', n->>'b_ort', n->>'a_ort', '#e9cf94', (n->>'von')::uuid); end if;
  elsif tg_table_name = 'schlacht_hilfe' then
    if tg_op = 'INSERT' then perform bote_los('taube', heim_ort((n->>'von')::uuid), heim_ort((n->>'an')::uuid), '#e0a08c', (n->>'von')::uuid);
    elsif n->>'status' is distinct from o->>'status' then perform bote_los('taube', heim_ort((n->>'an')::uuid), heim_ort((n->>'von')::uuid), '#e0a08c', (n->>'an')::uuid); end if;
  elsif tg_table_name = 'schlacht_aufgaben' then
    if n->>'aufgabe' = 'boten' then
      u := (n->>'player_id')::uuid; h := heim_ort(u);
      for x in select w.id from welt_orte w, welt_orte hh where hh.id = h and w.id <> h and w.art in ('dorf', 'stadt', 'burg') and w.reich = hh.reich order by power(w.x - hh.x, 2) + power(w.y - hh.y, 2) limit 5 loop perform bote_los('taube', h, x.id, '#e0a08c', u); end loop;
    end if;
  elsif tg_table_name = 'reich_einladung' then
    if tg_op = 'INSERT' then perform bote_los('taube', heim_ort((n->>'von')::uuid), n->>'ort', '#cdb8e6', (n->>'von')::uuid);
    elsif n->>'status' is distinct from o->>'status' then perform bote_los('taube', n->>'ort', heim_ort((n->>'von')::uuid), '#cdb8e6', (n->>'von')::uuid); end if;
  elsif tg_table_name = 'gilde_einladungen' then
    perform bote_los('taube', heim_ort((n->>'von')::uuid), heim_ort((n->>'player_id')::uuid), '#b4b8c2', (n->>'von')::uuid);
  elsif tg_table_name = 'umzug_antraege' then
    h := (select id from welt_orte where village_id = (n->>'von_dorf')::bigint limit 1); z := (select id from welt_orte where village_id = (n->>'nach_dorf')::bigint limit 1);
    if tg_op = 'INSERT' then perform bote_los('taube', h, z, '#f2efe8', (n->>'player_id')::uuid);
    elsif n->>'status' is distinct from o->>'status' then perform bote_los('taube', z, h, '#f2efe8', (n->>'player_id')::uuid); end if;
  elsif tg_table_name = 'gilde_auftraege' then
    u := (n->>'von')::uuid; h := heim_ort(u);
    for x in select distinct coalesce(heim_ort(m.player_id), (select w.id from welt_orte w where w.village_id = c.village_id limit 1)) ort from gilde_mitglieder m left join npcs c on c.id = m.npc_id where m.gilde_id = (n->>'gilde_id')::bigint limit 6 loop perform bote_los('taube', h, x.ort, '#b4b8c2', u); end loop;
  elsif tg_table_name = 'welt_orte' then
    -- Abgaben aus den Lehen kommen mit dem Karren
    perform bote_los('karren', n->>'id', heim_ort((n->>'herr')::uuid), '#d0a83c', (n->>'herr')::uuid);
  elsif tg_table_name = 'welt_ereignisse' then
    z := n->>'ziel';
    if n->>'art' in ('schlacht', 'fehde') and z is not null then perform bote_los('taube', n->>'ort', z, '#e0a08c');
    elsif n->>'art' in ('bau', 'fest', 'krise', 'brand', 'seuche', 'ueberfall', 'tat', 'duerre', 'sturm', 'krieg') then
      -- Der Ort meldet es seinem Herrscher; dessen Antwort fliegt danach zurück
      z := (select r.sitz from welt_orte w join welt_reiche r on r.id = w.reich where w.id = n->>'ort');
      perform bote_los('taube', n->>'ort', z, '#b9bfca');
      if n->>'art' in ('krise', 'brand', 'seuche', 'ueberfall', 'krieg') then perform bote_los('taube', z, n->>'ort', '#b9bfca', null, null, now() + make_interval(mins => greatest(10, coalesce(reise_minuten(n->>'ort', z), 60) / 2) + 5)); end if;
      -- Wer baut, lässt sich Material aus der nächsten Stadt bringen
      if n->>'art' = 'bau' then
        z := (select s.id from welt_orte s, welt_orte w where w.id = n->>'ort' and s.id <> w.id and s.art in ('stadt', 'grossstadt', 'burg') order by power(s.x - w.x, 2) + power(s.y - w.y, 2) limit 1);
        perform bote_los('karren', z, n->>'ort', (array['#8f6f4a', '#7d8a94', '#6f8f55'])[1 + abs(hashtext(n->>'ort')) % 3]);
      end if;
    end if;
  end if;
  return new;
exception when others then perform tick_fehler_merken('trg_boten ' || tg_table_name, sqlerrm); return new;
end $f$;

create or replace trigger boten_dorf_taube after insert or update of ergebnis on public.dorf_taube for each row execute function public.trg_boten();
create or replace trigger boten_handelsabkommen after insert or update of status on public.handelsabkommen for each row execute function public.trg_boten();
create or replace trigger boten_schlacht_hilfe after insert or update of status on public.schlacht_hilfe for each row execute function public.trg_boten();
create or replace trigger boten_schlacht_aufgaben after insert on public.schlacht_aufgaben for each row execute function public.trg_boten();
create or replace trigger boten_reich_einladung after insert or update of status on public.reich_einladung for each row execute function public.trg_boten();
create or replace trigger boten_gilde_einladungen after insert on public.gilde_einladungen for each row execute function public.trg_boten();
create or replace trigger boten_umzug_antraege after insert or update of status on public.umzug_antraege for each row execute function public.trg_boten();
create or replace trigger boten_gilde_auftraege after insert on public.gilde_auftraege for each row execute function public.trg_boten();
create or replace trigger boten_welt_ereignisse after insert on public.welt_ereignisse for each row execute function public.trg_boten();
create or replace trigger boten_welt_orte after update of abgabe_log_at on public.welt_orte for each row when (new.abgabe_log_at is distinct from old.abgabe_log_at and new.herr is not null) execute function public.trg_boten();
do $p$ declare d text; begin
  d := pg_get_functiondef('public.siedlung_spenden(text, text, numeric)'::regprocedure);
  if position($n0$  perform eco_add(von, jsonb_build_object(p_res, -m));
  if vid <> von then perform bote_los('karren', heim_ort(uid), (select id from welt_orte where village_id = vid limit 1), '#6f9a55', uid); end if;
$n0$ in d) = 0 then
    if position($o0$  perform eco_add(von, jsonb_build_object(p_res, -m));
$o0$ in d) = 0 then raise exception 'Patch siedlung_spenden(text, text, numeric): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$  perform eco_add(von, jsonb_build_object(p_res, -m));
$o0$, $n0$  perform eco_add(von, jsonb_build_object(p_res, -m));
  if vid <> von then perform bote_los('karren', heim_ort(uid), (select id from welt_orte where village_id = vid limit 1), '#6f9a55', uid); end if;
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_unterwegs()'::regprocedure);
  if position($n0$    'boten', (select coalesce(json_agg(json_build_object('id', t.id, 'art', t.art, 'von', a.id, 'von_pos', json_build_object('x', coalesce(t.von_x, a.x), 'y', coalesce(t.von_y, a.y)), 'nach_pos', json_build_object('x', b.x, 'y', b.y),
        'ab', t.ab, 'bis', t.bis, 'farbe', t.farbe, 'ich', coalesce(t.spieler = uid, false))), '[]'::json)
      from welt_boten t join welt_orte a on a.id = t.von join welt_orte b on b.id = t.nach where t.bis > now() and t.ab <= now() + interval '1 minute'),
    'marken', (select coalesce($n0$ in d) = 0 then
    if position($o0$    'marken', (select coalesce($o0$ in d) = 0 then raise exception 'Patch welt_unterwegs(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    'marken', (select coalesce($o0$, $n0$    'boten', (select coalesce(json_agg(json_build_object('id', t.id, 'art', t.art, 'von', a.id, 'von_pos', json_build_object('x', coalesce(t.von_x, a.x), 'y', coalesce(t.von_y, a.y)), 'nach_pos', json_build_object('x', b.x, 'y', b.y),
        'ab', t.ab, 'bis', t.bis, 'farbe', t.farbe, 'ich', coalesce(t.spieler = uid, false))), '[]'::json)
      from welt_boten t join welt_orte a on a.id = t.von join welt_orte b on b.id = t.nach where t.bis > now() and t.ab <= now() + interval '1 minute'),
    'marken', (select coalesce($n0$);
  end if;
  execute d;
end $p$;


revoke execute on function public.bote_los(text, text, text, text, uuid, timestamptz, timestamptz, jsonb), public.trg_boten() from public, anon, authenticated;
-- Was gerade unterwegs ist, gleich zeigen
select bote_los(case when t.aktion = 'baumaterial' then 'karren' else 'taube' end, heim_ort(t.player_id), coalesce(t.payload->>'ort', heim_ort(t.player_id)), case when t.aktion = 'baumaterial' then '#b5623c' else '#f2efe8' end, t.player_id, t.ankunft, t.at) from public.dorf_taube t where not t.erledigt;
