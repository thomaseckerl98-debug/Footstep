
alter table public.beschaeftigung add column if not exists bau_verrechnet_h numeric not null default 0;
alter table public.beschaeftigung add column if not exists bau_log jsonb not null default '[]'::jsonb;

-- Bauarbeit pro Stunde, die eine laufende Baustellen-Beschäftigung bringt (wie bisher beim Abschluss gerechnet)
create or replace function public.bau_helfer_rate(p_bid bigint) returns numeric language plpgsql stable security definer set search_path = public as $$
declare b beschaeftigung; a beschaeftigung_arten; vid bigint; bf numeric := 1;
begin
  select * into b from beschaeftigung where id = p_bid;
  select * into a from beschaeftigung_arten where id = b.art;
  if b.id is null or not (a.ertrag ? 'bau') then return 0; end if;
  vid := mein_dorf(b.player_id);
  if vid is null then return 0; end if;
  if a.id = any(beruf_uebungen((select beruf from profiles where id = b.player_id))) then bf := 2; end if;
  return bau_hilfe_stunde(vid) * (1 + 0.15 * fert_bonus(b.player_id, a.fert[1])) * bf;
end $$;

-- Schreibt die seit der letzten Gutschrift geleistete Bauarbeit gut (bis p_bis). Gibt die Menge zurück.
create or replace function public.bau_gutschrift(p_bid bigint, p_bis timestamptz) returns numeric language plpgsql security definer set search_path = public as $$
declare b beschaeftigung; a beschaeftigung_arten; vid bigint; hg numeric; dh numeric; amt numeric; pr village_projects;
begin
  select * into b from beschaeftigung where id = p_bid for update;
  select * into a from beschaeftigung_arten where id = b.art;
  if b.id is null or not (a.ertrag ? 'bau') then return 0; end if;
  hg := extract(epoch from (least(p_bis, b.bis) - b.start)) / 3600.0;
  dh := hg - b.bau_verrechnet_h;
  if dh <= 0.001 then return 0; end if;
  vid := mein_dorf(b.player_id);
  amt := bau_helfer_rate(b.id) * dh;
  if vid is not null and amt > 0 then
    if siedlung_baustelle(vid) then
      perform siedlung_arbeit(vid, amt, b.player_id);
    else
      select * into pr from village_projects where village_id = vid and status = 'im_bau' order by id limit 1 for update;
      if pr.id is not null then
        update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + amt) where id = pr.id returning * into pr;
        if pr.arbeit_ist >= pr.arbeit_soll then
          perform eco_finish(pr.id, now());
          update beschaeftigung set bau_log = bau_log || to_jsonb(coalesce((select name from eco_buildings where id = pr.gebaeude), 'Bau')
            || case when pr.art = 'ausbau' then ' (Stufe ' || pr.stufe || ')' else '' end) where id = b.id;
        end if;
      end if;
    end if;
  end if;
  update beschaeftigung set bau_verrechnet_h = hg where id = b.id;
  return round(amt, 2);
end $$;

-- Takt: alle laufenden Baustellen-Beschäftigungen mit mindestens 30 offenen Minuten gutschreiben
create or replace function public.baustelle_tick() returns int language plpgsql security definer set search_path = public as $$
declare r record; n int := 0;
begin
  for r in select b.id from beschaeftigung b join beschaeftigung_arten a on a.id = b.art
           where b.ende_at is null and a.ertrag ? 'bau'
             and extract(epoch from (least(now(), b.bis) - b.start)) / 3600.0 - b.bau_verrechnet_h >= 0.5 loop
    begin
      perform bau_gutschrift(r.id, now()); n := n + 1;
    exception when others then
      insert into tick_fehler (wo, text) values ('baustelle_tick', sqlerrm);
    end;
  end loop;
  return n;
end $$;

-- Fertigstellung mit aktueller Arbeitslast: Dorf-Bautempo + alle Mithelfenden bis zu ihrem Feierabend
create or replace function public.bau_eta(p_v bigint, p_soll numeric, p_ist numeric, p_dorf numeric) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare rest numeric := greatest(0, p_soll - p_ist); dorf numeric := greatest(0.3, coalesce(p_dorf, 0.3));
  t timestamptz := now(); rate numeric; h record; helfer jsonb := '[]'::jsonb; offen numeric := 0;
  ende timestamptz[] := '{}'; rr numeric[] := '{}'; i int; seg numeric;
begin
  if not siedlung_baustelle(p_v) then
    for h in select b.id, b.player_id, b.start, b.bis, b.bau_verrechnet_h, p.character_name, bau_helfer_rate(b.id) r
             from beschaeftigung b join beschaeftigung_arten a on a.id = b.art join profiles p on p.id = b.player_id
             where b.ende_at is null and a.ertrag ? 'bau' and b.bis > now() and mein_dorf(b.player_id) = p_v order by b.bis loop
      offen := offen + h.r * greatest(0, extract(epoch from (now() - h.start)) / 3600.0 - h.bau_verrechnet_h);
      ende := ende || h.bis; rr := rr || h.r;
      helfer := helfer || jsonb_build_object('name', h.character_name, 'bis', h.bis, 'pro_h', round(h.r, 1), 'ich', h.player_id = auth.uid());
    end loop;
  end if;
  rest := greatest(0, rest - offen);
  rate := dorf + coalesce((select sum(x) from unnest(rr) x), 0);
  for i in 1 .. coalesce(array_length(ende, 1), 0) loop
    seg := extract(epoch from (ende[i] - t)) / 3600.0;
    exit when rate * seg >= rest;
    rest := rest - rate * seg; t := ende[i]; rate := rate - rr[i];
  end loop;
  return jsonb_build_object('fertig_etwa', t + make_interval(secs => rest / greatest(0.3, rate) * 3600),
    'ohne_hilfe', now() + make_interval(secs => greatest(0, p_soll - p_ist - offen) / dorf * 3600),
    'helfer', helfer, 'dorf_pro_h', round(dorf, 1));
end $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.beschaeftigung_abschluss(uuid,boolean)'::regprocedure);
  if position($n0$      perform bau_gutschrift(b.id, least(now(), b.bis));
      if siedlung_baustelle(vid) then eff := trim(eff || ' Deine Arbeit ging laufend an den großen Ausbau.');
      elsif jsonb_array_length(coalesce((select bau_log from beschaeftigung where id = b.id), '[]')) > 0 then
        eff := trim(eff || ' Fertig geworden, während du mitgearbeitet hast: ' || (select string_agg(x, ', ') from jsonb_array_elements_text((select bau_log from beschaeftigung where id = b.id)) x) || '!');
      elsif exists (select 1 from village_projects where village_id = vid and status = 'im_bau') then eff := trim(eff || ' Die Baustelle ist ein gutes Stück vorangekommen – deine Arbeit wurde laufend alle 30 Minuten gutgeschrieben.');
      else eff := trim(eff || ' Gerade wird nichts gebaut – du hast beim Ausbessern geholfen.'); end if;$n0$ in d) = 0 then
    if position($o0$      select * into pr from village_projects where village_id = vid and status = 'im_bau' order by id limit 1 for update;
      if siedlung_baustelle(vid) then perform siedlung_arbeit(vid, bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])) * bf, p_uid); eff := trim(eff || ' Deine Arbeit ging an den großen Ausbau.'); pr := null; end if;
      if pr.id is not null then
        update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])) * bf) where id = pr.id returning * into pr;
        if pr.arbeit_ist >= pr.arbeit_soll then perform eco_finish(pr.id, now()); eff := trim(eff || ' Der Bau ist fertig geworden!'); else eff := trim(eff || ' Die Baustelle ist ein gutes Stück vorangekommen.'); end if;
      else eff := trim(eff || ' Gerade wird nichts gebaut – du hast beim Ausbessern geholfen.'); end if;$o0$ in d) = 0 then raise exception 'Patch beschaeftigung_abschluss(uuid,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      select * into pr from village_projects where village_id = vid and status = 'im_bau' order by id limit 1 for update;
      if siedlung_baustelle(vid) then perform siedlung_arbeit(vid, bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])) * bf, p_uid); eff := trim(eff || ' Deine Arbeit ging an den großen Ausbau.'); pr := null; end if;
      if pr.id is not null then
        update village_projects set arbeit_ist = least(arbeit_soll, arbeit_ist + bau_hilfe_stunde(vid) * h * (1 + 0.15 * fert_bonus(p_uid, a.fert[1])) * bf) where id = pr.id returning * into pr;
        if pr.arbeit_ist >= pr.arbeit_soll then perform eco_finish(pr.id, now()); eff := trim(eff || ' Der Bau ist fertig geworden!'); else eff := trim(eff || ' Die Baustelle ist ein gutes Stück vorangekommen.'); end if;
      else eff := trim(eff || ' Gerade wird nichts gebaut – du hast beim Ausbessern geholfen.'); end if;$o0$, $n0$      perform bau_gutschrift(b.id, least(now(), b.bis));
      if siedlung_baustelle(vid) then eff := trim(eff || ' Deine Arbeit ging laufend an den großen Ausbau.');
      elsif jsonb_array_length(coalesce((select bau_log from beschaeftigung where id = b.id), '[]')) > 0 then
        eff := trim(eff || ' Fertig geworden, während du mitgearbeitet hast: ' || (select string_agg(x, ', ') from jsonb_array_elements_text((select bau_log from beschaeftigung where id = b.id)) x) || '!');
      elsif exists (select 1 from village_projects where village_id = vid and status = 'im_bau') then eff := trim(eff || ' Die Baustelle ist ein gutes Stück vorangekommen – deine Arbeit wurde laufend alle 30 Minuten gutgeschrieben.');
      else eff := trim(eff || ' Gerade wird nichts gebaut – du hast beim Ausbessern geholfen.'); end if;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_view(bigint,uuid)'::regprocedure);
  if position($n0$'fertig_etwa', (bau_eta(p_v, pr.arbeit_soll, pr.arbeit_ist, (r->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100))->>'fertig_etwa')::timestamptz,$n0$ in d) = 0 then
    if position($o0$'fertig_etwa', now() + make_interval(secs => greatest(0, pr.arbeit_soll - pr.arbeit_ist) / greatest(0.3, (r->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100)) * 3600),$o0$ in d) = 0 then raise exception 'Patch eco_view(bigint,uuid): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'fertig_etwa', now() + make_interval(secs => greatest(0, pr.arbeit_soll - pr.arbeit_ist) / greatest(0.3, (r->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100)) * 3600),$o0$, $n0$'fertig_etwa', (bau_eta(p_v, pr.arbeit_soll, pr.arbeit_ist, (r->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100))->>'fertig_etwa')::timestamptz,$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$'eta', bau_eta(vid, pr.arbeit_soll, pr.arbeit_ist, (e.rates->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100)),
        'fertig_etwa', (bau_eta(vid, pr.arbeit_soll, pr.arbeit_ist, (e.rates->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100))->>'fertig_etwa')::timestamptz) end,$n0$ in d) = 0 then
    if position($o0$'fertig_etwa', now() + make_interval(secs => greatest(0, pr.arbeit_soll - pr.arbeit_ist) / greatest(0.3, (e.rates->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100)) * 3600)) end,$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'fertig_etwa', now() + make_interval(secs => greatest(0, pr.arbeit_soll - pr.arbeit_ist) / greatest(0.3, (e.rates->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100)) * 3600)) end,$o0$, $n0$'eta', bau_eta(vid, pr.arbeit_soll, pr.arbeit_ist, (e.rates->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100)),
        'fertig_etwa', (bau_eta(vid, pr.arbeit_soll, pr.arbeit_ist, (e.rates->>'bau')::numeric * (0.7 + 0.6 * e.stimmung / 100))->>'fertig_etwa')::timestamptz) end,$n0$);
  end if;
  execute d;
end $p$;


update public.beschaeftigung_arten set text = 'Balken tragen, Lehm stampfen, Steine setzen. Jede Stunde, die du mitarbeitest, spart dem Bau etwa drei Stunden – gutgeschrieben wird laufend alle 30 Minuten.' where id = 'bau';
revoke execute on function public.bau_eta(bigint, numeric, numeric, numeric) from public, anon, authenticated;
revoke execute on function public.bau_helfer_rate(bigint) from public, anon, authenticated;
revoke execute on function public.bau_gutschrift(bigint, timestamptz) from public, anon, authenticated;
revoke execute on function public.baustelle_tick() from public, anon, authenticated;
do $c$ begin
  if not exists (select 1 from cron.job where jobname = 'mossheart-baustelle') then
    perform cron.schedule('mossheart-baustelle', '*/10 * * * *', 'select public.baustelle_tick()');
  end if;
end $c$;
