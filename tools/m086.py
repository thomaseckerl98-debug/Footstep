# Erzeugt migrations/086_erfahrung_balance.sql – faires, einheitliches Erfahrungssystem
# Skala: Stufe n braucht 20·n·(n+1) Erfahrung (40/120/240/400/600/840). Alte Werte werden ×20/3 umgerechnet, Stufen bleiben gleich.
# Erfahrung richtet sich nach Bedeutung (Lore/Auswirkung), Schwierigkeit, Erfolg, Raffinesse und investierter Zeit.
# Kleine, wiederholbare Taten unterliegen einem Tagesdeckel je Fertigkeit; Wiederholungen derselben Geschichte bringen wenig.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '086_erfahrung_balance.sql'
_p.clear()
A = _p.append

A(r'''
-- ───── Neue Skala, einmalige Umrechnung (Stufen bleiben erhalten) ─────
create table if not exists public.migrations_einmalig (name text primary key, at timestamptz not null default now());
alter table public.migrations_einmalig enable row level security;
revoke all on public.migrations_einmalig from anon, authenticated;
do $u$ begin
  if not exists (select 1 from public.migrations_einmalig where name = '086_skala') then
    update public.fertigkeiten set xp = round(xp * 20 / 3.0, 1) where xp > 0;
    update public.gilde_mitglieder set xp = (select coalesce(jsonb_object_agg(key, round(value::numeric * 20 / 3.0, 2)), '{}'::jsonb) from jsonb_each_text(xp))
      where xp is not null and xp <> '{}'::jsonb;
    insert into public.migrations_einmalig (name) values ('086_skala');
  end if;
end $u$;

create or replace function public.fert_stufe(p_xp numeric) returns integer language sql immutable set search_path = public as $$
  select least(6, floor((sqrt(1 + 4 * greatest(0, coalesce(p_xp, 0)) / 20.0) - 1) / 2 + 1e-9))::int;
$$;

-- ───── Tagesdeckel für kleine, wiederholbare Taten ─────
create table if not exists public.fert_tag (
  player_id uuid not null references public.profiles(id) on delete cascade,
  id text not null, tag date not null, xp numeric not null default 0,
  primary key (player_id, id, tag)
);
alter table public.fert_tag enable row level security;
revoke all on public.fert_tag from anon, authenticated;

-- Je Fertigkeit und Tag: die ersten 40 voll, bis 80 zur Hälfte, darüber ein Fünftel
create or replace function public.fert_deckel(x numeric) returns numeric language sql immutable as $$
  select least(x, 40) + 0.5 * greatest(0, least(x, 80) - 40) + 0.2 * greatest(0, x - 80);
$$;
create or replace function public.fert_xp_klein(p_uid uuid, p_id text, p_h numeric) returns numeric language plpgsql volatile security definer set search_path = public as $$
declare t date := (now() at time zone 'Europe/Berlin')::date; schon numeric; roh numeric; eff numeric;
begin
  if p_uid is null or coalesce(p_id, '') = '' then return 0; end if;
  roh := greatest(0, coalesce(p_h, 0)) * fert_segen_faktor(p_uid, p_id);
  select xp into schon from fert_tag where player_id = p_uid and id = p_id and tag = t;
  schon := coalesce(schon, 0);
  eff := round(fert_deckel(schon + roh) - fert_deckel(schon), 2);
  insert into fert_tag (player_id, id, tag, xp) values (p_uid, p_id, t, roh) on conflict (player_id, id, tag) do update set xp = fert_tag.xp + excluded.xp;
  delete from fert_tag where player_id = p_uid and tag < t - 3;
  perform fert_xp_roh(p_uid, p_id, eff);
  return eff;
end $$;

-- ───── Quests: Bedeutung × Schwierigkeit × Erfolg × Raffinesse ─────
-- Grundwert je Probe
create or replace function public.q_xp_basis(p_quest text) returns numeric language sql stable security definer set search_path = public as $$
  select (case t.art when 'haupt' then 4 when 'chronik' then 4 when 'welt' then 4 when 'ki' then 3 when 'brett' then 2 when 'erkundung' then 1.5 else 2 end)
         * (0.75 + 0.25 * coalesce(t.schwierigkeit, 2)) from quest_templates t where t.id = p_quest;
$$;
-- Grundwert für den Abschluss
create or replace function public.q_xp_abschluss(p_quest text) returns numeric language sql stable security definer set search_path = public as $$
  select (case t.art when 'haupt' then 30 when 'chronik' then 30 when 'welt' then 30 when 'ki' then 18 when 'brett' then 6 when 'erkundung' then 4 else 8 end)
         * (0.75 + 0.25 * coalesce(t.schwierigkeit, 2)) from quest_templates t where t.id = p_quest;
$$;
create or replace function public.q_wiederholt(r quest_runs) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from quest_runs q2 where q2.player_id = r.player_id and q2.quest_id = r.quest_id and q2.id < r.id);
$$;

create or replace function public.q_probe_xp(p_run bigint, p_skill text, p_ok boolean, p_wurf int, p_summe int, p_dc int) returns jsonb language plpgsql volatile security definer set search_path = public as $$
declare r quest_runs; art text; b numeric; xp numeric; gruende text[] := '{}'; fl jsonb; mf numeric; wdh boolean; klein boolean; eff numeric; glanz int := 0;
begin
  select * into r from quest_runs where id = p_run;
  select t.art into art from quest_templates t where t.id = r.quest_id;
  b := coalesce(q_xp_basis(r.quest_id), 2);
  xp := b * case when p_ok then 1.5 else 0.5 end;
  if p_ok and (p_wurf = 20 or p_wurf + p_summe >= p_dc + 5) then xp := xp + b * 0.5; glanz := 1; gruende := gruende || 'Glanzleistung'::text; end if;
  if p_ok and p_dc - p_summe >= 14 then xp := xp + b; glanz := 1; gruende := gruende || 'gegen schlechte Chancen'::text; end if;
  if not p_ok then gruende := gruende || 'aus Fehlern gelernt'::text; end if;
  wdh := q_wiederholt(r);
  if wdh then xp := xp * 0.25; gruende := gruende || 'bekannte Geschichte'::text; end if;
  klein := wdh or coalesce(art, '') in ('brett', 'erkundung');
  mf := fert_segen_faktor(r.player_id, p_skill);
  if klein then eff := fert_xp_klein(r.player_id, p_skill, xp);
  else eff := xp * mf; perform fert_xp_roh(r.player_id, p_skill, eff); end if;
  if mf > 1 then gruende := gruende || 'Segen ×2'::text; end if;
  if klein and eff < xp * mf - 0.05 then gruende := gruende || 'heute schon viel gelernt'::text; end if;
  eff := round(eff, 1);
  fl := coalesce(r.flags->'fert_log', '{}'::jsonb);
  fl := jsonb_set(fl, array[p_skill], to_jsonb(coalesce((fl->>p_skill)::numeric, 0) + eff));
  update quest_runs set flags = flags || jsonb_build_object('fert_log', fl,
    'fert_fehl', coalesce((flags->>'fert_fehl')::int, 0) + case when p_ok then 0 else 1 end,
    'fert_glanz', coalesce((flags->>'fert_glanz')::int, 0) + glanz) where id = p_run;
  return jsonb_build_object('xp', eff, 'gruende', to_jsonb(gruende));
end $$;

-- Abschluss: Grundwert × Schwierigkeit × (makellos 1,5) × Raffinesse (+15 % je Glanzleistung, max. +45 %), verteilt nach Einsatz
create or replace function public.q_abschluss_xp(p_run bigint) returns text language plpgsql volatile security definer set search_path = public as $$
declare r quest_runs; b numeric; fl jsonb; summe numeric; k text; v text; anteil numeric; teile text[] := '{}'; makellos boolean; t quest_templates; sg text := '';
        wdh boolean; klein boolean; glanz int; eff numeric;
begin
  select * into r from quest_runs where id = p_run;
  if r.status <> 'fertig' or r.flags ? 'fert_bonus' then return ''; end if;
  fl := coalesce(r.flags->'fert_log', '{}'::jsonb);
  update quest_runs set flags = flags || '{"fert_bonus":true}' where id = p_run;
  if fl = '{}'::jsonb then return ''; end if;
  select * into t from quest_templates where id = r.quest_id;
  wdh := q_wiederholt(r);
  klein := wdh or coalesce(t.art, '') in ('brett', 'erkundung');
  makellos := coalesce((r.flags->>'fert_fehl')::int, 0) = 0;
  glanz := least(3, coalesce((r.flags->>'fert_glanz')::int, 0));
  b := coalesce(q_xp_abschluss(r.quest_id), 8) * case when makellos then 1.5 else 1 end * (1 + 0.15 * glanz) * case when wdh then 0.25 else 1 end;
  select sum(value::numeric) into summe from jsonb_each_text(fl);
  for k, v in select * from jsonb_each_text(fl) loop
    anteil := b * v::numeric / greatest(0.1, summe);
    if klein then eff := fert_xp_klein(r.player_id, k, anteil);
    else eff := anteil * fert_segen_faktor(r.player_id, k); perform fert_xp_roh(r.player_id, k, eff); end if;
    teile := teile || (fert_name(k) || ' +' || replace(trim_scale(round(v::numeric + eff, 1))::text, '.', ','));
  end loop;
  if not wdh then
    if t.art in ('haupt', 'chronik', 'welt') then
      sg := fert_segen_geben(r.player_id, 'quest', coalesce(t.titel, 'Eine große Geschichte'), array(select jsonb_object_keys(fl)),
        case when makellos then 6 else 4 end, case when makellos then 30 else 20 end, 'quest:' || r.id, 'Für den Abschluss von „' || coalesce(t.titel, 'einer großen Geschichte') || '“.');
    elsif makellos and t.art in ('brett', 'ki') and coalesce(t.schwierigkeit, 1) >= 2 then
      sg := fert_segen_geben(r.player_id, 'quest', coalesce(t.titel, 'Ein sauberer Auftrag'), array(select jsonb_object_keys(fl)), 3, 8, 'quest:' || r.id,
        'Für „' || coalesce(t.titel, 'einen Auftrag') || '“ ohne einen einzigen Fehlschlag.');
    end if;
  end if;
  return 'Gelernt in dieser Geschichte: ' || array_to_string(teile, ', ') || ' Erfahrung'
    || case when makellos then ' (ohne einen Fehlschlag – Bonus!)' else '' end
    || case when glanz > 0 then ' Raffiniert gelöst: +' || (15 * glanz) || ' %.' else '.' end
    || case when wdh then ' (Die Geschichte kanntest du schon – dafür gibt es nur wenig.)' else '' end
    || case when sg <> '' then ' ' || sg else '' end;
end $$;

create or replace function public.q_gerettet(p_run bigint, p_rollen jsonb) returns void language plpgsql security definer set search_path = public as $$
declare r quest_runs; k text; nid bigint; namen text[] := '{}';
begin
  select * into r from quest_runs where id = p_run;
  for k in select jsonb_array_elements_text(p_rollen) loop
    nid := (r.rollen->k->>'id')::bigint;
    if nid is not null then
      insert into npc_relations (npc_id, player_id, sympathy, loyalty, lebensretter) values (nid, r.player_id, 20, 40, true)
        on conflict (npc_id, player_id) do update set lebensretter = true;
      namen := namen || coalesce((select name from npcs where id = nid), r.rollen->k->>'name');
    end if;
  end loop;
  if array_length(namen, 1) > 0 and not q_wiederholt(r) then
    perform fert_segen_geben(r.player_id, 'rettung', 'Lebensretter', array['heilkunde'] || array(select jsonb_object_keys(coalesce(r.flags->'fert_log', '{}'::jsonb))),
      5, 25, 'rettung:' || p_run, 'Du hast ' || array_to_string(namen, ' und ') || ' das Leben gerettet.');
  end if;
end $$;
''')

# ───── Alle anderen Quellen auf die neue Skala ─────
patch('beschaeftigung_abschluss(uuid,boolean)', [
  ("    perform fert_xp_roh(p_uid, f, h * case when i = 1 then 1 else 0.5 end);", "    perform fert_xp_roh(p_uid, f, h * case when i = 1 then 0.6 else 0.3 end);"),
])
patch('anwerbung_abschluss(uuid)', [("      perform fert_xp(p_uid, 'ueberreden', 3);", "      perform fert_xp(p_uid, 'ueberreden', 12);")])
patch('dorf_einladen(bigint)', [("  perform fert_xp(uid, 'ueberreden', case when ok then 3 else 1 end);", "  perform fert_xp_klein(uid, 'ueberreden', case when ok then 6 else 2 end);")])
patch('lehen_antwort(integer)', [("    perform fert_xp(uid, o->'probe'->>'fert', case when ok then 3 else 1 end);", "    perform fert_xp_klein(uid, o->'probe'->>'fert', case when ok then 12 else 4 end);")])
patch('sch_aufgaben_pruefen()', [("    perform fert_xp(a.player_id, coalesce(nullif(k->>'fert', ''), 'anpacken'), case when ok then 2 else 1 end);",
                                  "    perform fert_xp_klein(a.player_id, coalesce(nullif(k->>'fert', ''), 'anpacken'), case when ok then 8 else 3 end);")])
patch('schlacht_beitreten(bigint,text,text,bigint[],text)', [("    perform fert_xp(uid, 'flink', case when ok then 6 else 3 end);", "    perform fert_xp_klein(uid, 'flink', case when ok then 12 else 5 end);")])
patch('schlacht_kampf_ende(bigint,integer,integer,boolean)', [("  perform fert_xp(uid, 'kampf', 2 + f * 4);", "  perform fert_xp_klein(uid, 'kampf', 8 + f * 16);")])
patch('welt_kampf_ende(bigint,boolean)', [
  ("    perform fert_xp(uid, 'kampf', 4);", "    perform fert_xp(uid, 'kampf', 15);"),
  ("array['kampf'], 3, 5, 'fehde:' || e.id, null);", "array['kampf'], 3, 12, 'fehde:' || e.id, null);"),
])
patch('gilde_missionen_pruefen()', [
  ("ms.stufe * 3 * fak * (v->'w'->>k)::numeric);", "(10 + 10 * ms.stufe) * fak * (v->'w'->>k)::numeric);"),
  ("          perform fert_xp(t.player_id,", "          perform fert_xp_klein(t.player_id,"),
  ("ms.stufe * 3 * fak * (v->'w'->>k)::numeric)) where id = t.id;", "ms.stufe * 20 * fak * (v->'w'->>k)::numeric)) where id = t.id;"),
])
patch('gilde_ausfuehren(bigint)', [
  ("else k end, xpgain * (adef->'w'->>k)::numeric);", "else k end, xpgain * 6 * (adef->'w'->>k)::numeric);"),
  ("to_jsonb(coalesce((xp->>k)::numeric, 0) + xpgain * (adef->'w'->>k)::numeric)) where id = t.id;", "to_jsonb(coalesce((xp->>k)::numeric, 0) + xpgain * 20 / 3.0 * (adef->'w'->>k)::numeric)) where id = t.id;"),
])
patch('sonder_aktion(text,text)', [("values (uid, p_wahl, 15) on conflict (player_id, id) do update set xp = fertigkeiten.xp + 15;", "values (uid, p_wahl, 40) on conflict (player_id, id) do update set xp = fertigkeiten.xp + 40;")])
patch('hochzeit_pruefen()', [("array['ueberreden', 'menschenkenntnis', 'beruhigen'], 8, 15,", "array['ueberreden', 'menschenkenntnis', 'beruhigen'], 8, 40,")])
patch('hochzeit_mitfeiern(text)', [("array['ueberreden', 'menschenkenntnis'], 3, 5,", "array['ueberreden', 'menschenkenntnis'], 3, 12,")])
patch('sch_aufloesen(bigint)', [
  ("case when fall = 'wunder' then 18 when s.art = 'zweikampf' then 8 else 12 end,\n        'schlacht:' || p_id,",
   "case when s.erobern and not vsieg then 60 when fall = 'wunder' then 45 when s.art = 'zweikampf' then 20 else 30 end,\n        case when s.art = 'zweikampf' then 'zweikampf:' || to_char(now(), 'IYYY-IW') else 'schlacht:' || p_id end,"),
])
# Krieg gewonnen: richtig viel – je mehr Schlachten man dafür geschlagen hat, desto mehr
patch('krieg_beenden(bigint)', [
  ("  update welt_kriege set status = 'frieden', ende = now(), ergebnis = txt where id = k.id;",
   """  if sieger is not null then
    declare kx record; begin
      for kx in select t.player_id pid,
          count(distinct s.id) filter (where (case when sch_seite(s.id, t.player_id) = 'V' then ov.reich else oa.reich end) = sieger) nw,
          count(distinct s.id) filter (where (case when sch_seite(s.id, t.player_id) = 'V' then ov.reich else oa.reich end) is distinct from sieger) nl
        from schlachten s join schlacht_teilnehmer t on t.schlacht_id = s.id and t.typ = 'spieler'
        left join welt_orte ov on ov.id = s.v_ort left join welt_orte oa on oa.id = s.a_ort
        where s.krieg_id = k.id group by t.player_id loop
        if kx.nw > 0 then
          perform fert_segen_geben(kx.pid, 'krieg', 'Den Krieg gewonnen', array['kampf', 'flink', 'einschuechtern'], 8,
            round((60 + 20 * least(5, kx.nw)) * case when klar then 1.25 else 1 end), 'krieg:' || k.id,
            krieg_reich_name(sieger) || ' hat gesiegt – und du hast in ' || kx.nw || case when kx.nw > 1 then ' Schlachten' else ' Schlacht' end || ' dafür gekämpft.');
        elsif kx.nl > 0 then
          perform fert_xp(kx.pid, 'kampf', 10 * least(4, kx.nl));
          perform hinweis_neu(kx.pid, 'info', 'Der Krieg ist verloren', 'Auch Niederlagen lehren: +' || (10 * least(4, kx.nl)) || ' Erfahrung in Waffenübung.', jsonb_build_object('krieg_xp', k.id));
        end if;
      end loop;
    end;
  end if;
  update welt_kriege set status = 'frieden', ende = now(), ergebnis = txt where id = k.id;"""),
])
OUT.write_text('-- 086: Erfahrung fair ausbalanciert (erzeugt von tools/m086.py)\n' + '\n'.join(_p))
print(OUT.stat().st_size)
