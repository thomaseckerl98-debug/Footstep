# Erzeugt migrations/153_faeden_perspektive.sql
#  • Handlungsfäden: mehrstufige politische Geschichten aus der echten Lage, mit Wendungen.
#    Herrscher bekommen geheime Berichte und entscheiden (Missionen mit Aussicht in Worten),
#    Dorfmeister/Lehnsherren hören es aus ihrem Amt, alle anderen in der Schenke und auf der Straße.
#    Wer einer Spur nachgeht, findet Hinweise – das verbessert die Aussichten seines Herrschers und wird belohnt.
#  • Lage je Rolle: Herrscher / Vorsteher / Bürger sehen unterschiedlich viel (Gründe, Berichte, Gerede)
#  • Zahlen zum Rang bleiben verborgen (nur Name des Rangs)
import json, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
from faeden_inhalt import FAESSER, MOOR
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '153_faeden_perspektive.sql'
_p.clear()

A(r"""
create table if not exists public.faden_vorlagen (id text primary key, titel text not null, stufen jsonb not null);
create table if not exists public.politik_faeden (
  id bigserial primary key, vorlage text not null references public.faden_vorlagen(id), reich text not null references public.welt_reiche(id),
  uid uuid references public.profiles(id) on delete set null, krieg bigint, ph jsonb not null default '{}', stufe int not null default 1,
  status text not null default 'laeuft' check (status in ('laeuft', 'fertig', 'abgebrochen')),
  start timestamptz not null default now(), stufe_seit timestamptz not null default now(), weiter_at timestamptz, ende timestamptz,
  spaeter jsonb, verlauf jsonb not null default '[]');
create table if not exists public.faden_wissen (faden_id bigint not null references public.politik_faeden(id) on delete cascade, player_id uuid not null references public.profiles(id) on delete cascade,
  stufe int not null, ebene text not null, at timestamptz not null default now(), primary key (faden_id, player_id, stufe));
create table if not exists public.faden_missionen (id bigserial primary key, faden_id bigint not null references public.politik_faeden(id) on delete cascade,
  player_id uuid not null references public.profiles(id) on delete cascade, stufe int not null, art text not null, wahl text, chance int not null,
  start timestamptz not null default now(), bis timestamptz not null, status text not null default 'laeuft', ergebnis jsonb);
create table if not exists public.faden_effekte (id bigserial primary key, faden_id bigint, reich text not null, pp int not null, text text not null, bis timestamptz not null);
alter table public.faden_vorlagen enable row level security; alter table public.politik_faeden enable row level security;
alter table public.faden_wissen enable row level security; alter table public.faden_missionen enable row level security; alter table public.faden_effekte enable row level security;
revoke all on public.faden_vorlagen, public.politik_faeden, public.faden_wissen, public.faden_missionen, public.faden_effekte from anon, authenticated;
""")

A("insert into public.faden_vorlagen (id, titel, stufen) values ('faesser', 'Das Silber der Krone', $j$" + json.dumps(FAESSER, ensure_ascii=False) + "$j$::jsonb), "
  "('moor', 'Die Krone des Moorkönigs', $j$" + json.dumps(MOOR, ensure_ascii=False) + "$j$::jsonb) on conflict (id) do update set titel = excluded.titel, stufen = excluded.stufen;")

A(r"""
-- Rang ohne Zahlen (für alle sichtbar)
create or replace function public.einfluss_oeffentlich(p_reich text) returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object('stufe', einfluss_stufe(p_reich), 'name', einfluss_name(einfluss_stufe(p_reich))) $$;

-- Rolle eines Spielers für die Politik: herrscher (gründete ein Reich), vorsteher (Dorfmeister oder Lehnsherr), buerger
create or replace function public.politik_rolle(p_uid uuid) returns text language sql stable security definer set search_path = public as $$
  select case when exists (select 1 from welt_reiche where gruender = p_uid and aufgeloest is null) then 'herrscher'
              when exists (select 1 from dorf_amt where meister_player = p_uid) or exists (select 1 from welt_orte where herr = p_uid) then 'vorsteher'
              else 'buerger' end $$;

create or replace function public.faden_text(f public.politik_faeden, t text) returns text language plpgsql stable set search_path = public as $$
declare k text; v text;
begin
  if t is null then return null; end if;
  for k, v in select key, value from jsonb_each_text(f.ph) loop t := replace(t, '{' || k || '}', coalesce(v, '')); end loop;
  return t;
end $$;
create or replace function public.faden_stufe(f public.politik_faeden) returns jsonb language sql stable security definer set search_path = public as $$
  select stufen->(f.stufe::text) from faden_vorlagen where id = f.vorlage $$;
create or replace function public.chance_wort(c int) returns text language sql immutable as $$
  select case when c >= 75 then 'sehr gute Aussichten' when c >= 58 then 'gute Aussichten' when c >= 42 then 'offen' when c >= 28 then 'schwierig' else 'kaum zu schaffen' end $$;

-- Aussicht einer Mission: Grundwert + 6 je Stufe der besten passenden Fertigkeit + 8 je gefundener Spur (höchstens 3)
create or replace function public.faden_chance(p_faden bigint, p_uid uuid, o jsonb) returns int language sql stable security definer set search_path = public as $$
  select greatest(10, least(90, coalesce((o->>'basis')::int, 50)
    + 6 * coalesce((select max(fert_stufe(coalesce((select xp from fertigkeiten where player_id = p_uid and id = x), 0))) from jsonb_array_elements_text(coalesce(o->'fert', '[]')) x), 0)
    + 8 * least(3, (select count(*) from faden_missionen m where m.faden_id = p_faden and m.art = 'nachgehen' and m.status = 'erfolg')::int)))::int $$;

-- Berichte verteilen: Herrscher entscheidet, Vorsteher hören es aus dem Amt
create or replace function public.faden_melden(p_faden bigint) returns void language plpgsql security definer set search_path = public as $$
declare f politik_faeden; st jsonb; o jsonb; opt jsonb := '[]'; c int; v record; txt text;
begin
  select * into f from politik_faeden where id = p_faden; if f.id is null or f.status <> 'laeuft' then return; end if;
  st := faden_stufe(f); if st is null then return; end if;
  if f.uid is not null then
    for o in select * from jsonb_array_elements(coalesce(st->'optionen', '[]')) loop
      c := faden_chance(f.id, f.uid, o);
      opt := opt || jsonb_build_array(jsonb_build_array(o->>'id', faden_text(f, o->>'text') || case when o ? 'mission_h' then ' (' || chance_wort(c) || ')' else '' end));
    end loop;
    perform hinweis_neu(f.uid, 'entscheide', 'Geheimer Bericht: ' || faden_text(f, st->>'titel'), faden_text(f, st->>'bericht'),
      jsonb_build_object('faden', f.id, 'stufe', f.stufe, 'optionen', opt));
    insert into faden_wissen (faden_id, player_id, stufe, ebene) values (f.id, f.uid, f.stufe, 'bericht') on conflict do nothing;
  end if;
  for v in select distinct p.id from profiles p where p.id is distinct from f.uid and politik_rolle(p.id) = 'vorsteher' and coalesce(reich_von(p.id), 'frei') = f.reich loop
    insert into faden_wissen (faden_id, player_id, stufe, ebene) values (f.id, v.id, f.stufe, 'amt') on conflict do nothing;
    perform hinweis_neu(v.id, 'info', 'Aus deinem Amt: ' || faden_text(f, st->>'titel'), faden_text(f, st->>'vorsteher') || case when st ? 'nachgehen' then ' Du könntest der Sache nachgehen.' else '' end,
      jsonb_build_object('faden_spur', f.id, 'stufe', f.stufe));
  end loop;
end $$;

-- Wirkungen eines Ausgangs
create or replace function public.faden_anwenden(p_faden bigint, e jsonb) returns text language plpgsql security definer set search_path = public as $$
declare f politik_faeden; v bigint; k text; x jsonb; r text; txt text; lohn text := ''; v_ziel text;
begin
  select * into f from politik_faeden where id = p_faden for update;
  txt := faden_text(f, e->>'text');
  v := mein_dorf(f.uid);
  if e ? 'lohn' then
    for k in select jsonb_object_keys(e->'lohn') loop
      if k in ('holz', 'stein', 'waren', 'nahrung') and v is not null then perform eco_add(v, jsonb_build_object(k, (e->'lohn'->>k)::numeric));
      elsif k = 'ruhm' then update profiles set ruhm = greatest(0, coalesce(ruhm, 0) + (e->'lohn'->>k)::int) where id = f.uid;
      elsif k = 'ansehen' then perform ansehen_add(f.uid, (e->'lohn'->>k)::int, faden_text(f, (faden_stufe(f))->>'titel'));
      elsif k = 'gunst' and v is not null then update dorf_amt set koenig_gunst = greatest(0, least(100, coalesce(koenig_gunst, 50) + (e->'lohn'->>k)::int)) where village_id = v; end if;
      lohn := lohn || case when lohn = '' then '' else ', ' end || case when (e->'lohn'->>k)::numeric > 0 then '+' else '' end || (e->'lohn'->>k)
        || ' ' || case k when 'ruhm' then 'Ruhm' when 'ansehen' then 'Ansehen' when 'gunst' then 'Gunst des Königs' else eco_res_name(k) end;
    end loop;
  end if;
  for x in select * from jsonb_array_elements(coalesce(e->'bonus', '[]')) loop
    v_ziel := case x->>'wer' when 'feind' then f.ph->>'feind_id' when 'verb' then f.ph->>'verb_id' else f.reich end;
    if v_ziel is not null then insert into faden_effekte (faden_id, reich, pp, text, bis) values (f.id, v_ziel, (x->>'pp')::int, faden_text(f, x->>'text'), now() + make_interval(days => coalesce((x->>'tage')::int, 2))); end if;
  end loop;
  if e ? 'verlaesst' and f.krieg is not null then
    v_ziel := f.ph->>(e->>'verlaesst' || '_id');
    update welt_kriege set a_mit = array_remove(a_mit, v_ziel), b_mit = array_remove(b_mit, v_ziel) where id = f.krieg and status = 'aktiv';
  end if;
  if e ? 'beziehung' then
    v_ziel := f.ph->>((e->'beziehung'->>'mit') || '_id');
    if v_ziel is not null then
      update reich_beziehungen set aktiv = false, ende = now() where aktiv and a = least(v_ziel, f.reich) and b = greatest(v_ziel, f.reich) and art <> (e->'beziehung'->>'art');
      insert into reich_beziehungen (a, b, art, grund, aktiv, seit) select least(v_ziel, f.reich), greatest(v_ziel, f.reich), e->'beziehung'->>'art', faden_text(f, e->'beziehung'->>'grund'), true, now()
        where not reich_bez(v_ziel, f.reich, e->'beziehung'->>'art');
    end if;
  end if;
  if e ? 'tat' then
    perform welt_tat_neu(e->'tat'->>'art', coalesce(f.ph->>((e->'tat'->>'ort') || '_id'), (select sitz from welt_reiche where id = f.reich)), faden_text(f, e->'tat'->>'titel'),
      faden_text(f, e->'tat'->>'text'), faden_text(f, e->'tat'->>'geruecht'), 2, f.uid, jsonb_build_object('faden', f.id));
  end if;
  if e ? 'spaeter' and random() * 100 < (e->'spaeter'->>'chance')::numeric then
    update politik_faeden set spaeter = jsonb_build_object('stufe', (e->'spaeter'->>'stufe')::int, 'at', now() + make_interval(hours => (e->'spaeter'->>'nach_h')::int)) where id = f.id;
  end if;
  update politik_faeden set verlauf = verlauf || jsonb_build_array(jsonb_build_object('stufe', f.stufe, 'text', txt, 'at', now())) where id = f.id;
  if f.uid is not null then
    perform hinweis_neu(f.uid, 'info', 'Ausgang: ' || faden_text(f, (faden_stufe(f))->>'titel'), txt || case when lohn <> '' then ' (' || lohn || ')' else '' end, jsonb_build_object('faden_ausgang', f.id));
  end if;
  -- weiter
  if (e->>'weiter') = 'ende' or e->>'weiter' is null then
    if (select spaeter from politik_faeden where id = f.id) is not null then
      update politik_faeden set weiter_at = ((select spaeter from politik_faeden where id = f.id)->>'at')::timestamptz where id = f.id;
    else update politik_faeden set status = 'fertig', ende = now(), weiter_at = null where id = f.id; end if;
  else
    update politik_faeden set stufe = (e->>'weiter')::int, stufe_seit = now(),
      weiter_at = now() + make_interval(hours => coalesce(((select stufen->(e->>'weiter') from faden_vorlagen where id = f.vorlage)->>'dauer_h')::int, 12)) where id = f.id;
    perform faden_melden(f.id);
  end if;
  return txt;
end $$;

create or replace function public.faden_waehlen(p_faden bigint, p_wahl text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); f politik_faeden; st jsonb; o jsonb; k text; v bigint; c int; txt text;
begin
  select * into f from politik_faeden where id = p_faden for update;
  if f.id is null or f.uid is distinct from uid then raise exception 'Dieser Bericht ist nicht für dich bestimmt.'; end if;
  if f.status <> 'laeuft' or f.spaeter is not null then raise exception 'Diese Geschichte ist schon entschieden.'; end if;
  if exists (select 1 from faden_missionen where faden_id = f.id and art = 'entscheidung' and status = 'laeuft') then raise exception 'Deine Leute sind schon unterwegs.'; end if;
  st := faden_stufe(f);
  select x into o from jsonb_array_elements(coalesce(st->'optionen', '[]')) x where x->>'id' = p_wahl;
  if o is null then raise exception 'Diese Wahl gibt es nicht.'; end if;
  v := mein_dorf(uid);
  if o ? 'kosten' then
    for k in select jsonb_object_keys(o->'kosten') loop
      if coalesce((select (res->>k)::numeric from village_eco where village_id = v), 0) < (o->'kosten'->>k)::numeric then
        raise exception 'Dafür fehlt euch % %.', (o->'kosten'->>k), eco_res_name(k); end if;
    end loop;
    perform eco_add(v, (select jsonb_object_agg(key, -value::numeric) from jsonb_each_text(o->'kosten')));
  end if;
  update hinweise set erledigt = true where player_id = uid and ref->>'faden' = f.id::text and not erledigt;
  if o ? 'mission_h' then
    c := faden_chance(f.id, uid, o);
    insert into faden_missionen (faden_id, player_id, stufe, art, wahl, chance, bis) values (f.id, uid, f.stufe, 'entscheidung', p_wahl, c, now() + make_interval(hours => (o->>'mission_h')::int));
    update politik_faeden set weiter_at = greatest(weiter_at, now() + make_interval(hours => (o->>'mission_h')::int + 1)) where id = f.id;
    return json_build_object('text', 'Entschieden: ' || faden_text(f, o->>'text') || '. Deine Leute brechen auf – in etwa ' || (o->>'mission_h') || ' Std. weißt du mehr. Aussicht: ' || chance_wort(c) || '.');
  end if;
  txt := faden_anwenden(f.id, o->'erfolg');
  return json_build_object('text', txt);
end $$;

create or replace function public.faden_nachgehen(p_faden bigint) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); f politik_faeden; st jsonb; c int;
begin
  select * into f from politik_faeden where id = p_faden;
  if f.id is null or f.status <> 'laeuft' then raise exception 'Die Spur ist kalt geworden.'; end if;
  st := faden_stufe(f);
  if not (st ? 'nachgehen') then raise exception 'Hier gibt es gerade nichts nachzugehen.'; end if;
  if not exists (select 1 from faden_wissen where faden_id = f.id and player_id = uid and stufe = f.stufe) then raise exception 'Davon hast du noch nichts gehört – frag in der Schenke herum.'; end if;
  if exists (select 1 from faden_missionen where faden_id = f.id and player_id = uid and stufe = f.stufe and art = 'nachgehen' and (status in ('laeuft', 'erfolg') or start > now() - interval '6 hours')) then
    raise exception 'Dieser Spur bist du schon nachgegangen.'; end if;
  c := faden_chance(f.id, uid, st->'nachgehen');
  insert into faden_missionen (faden_id, player_id, stufe, art, chance, bis) values (f.id, uid, f.stufe, 'nachgehen', c, now() + interval '1 hour');
  update hinweise set erledigt = true where player_id = uid and ref->>'faden_spur' = f.id::text and not erledigt;
  return json_build_object('text', 'Du hörst dich um und fragst die richtigen Leute. In etwa einer Stunde weißt du mehr. Aussicht: ' || chance_wort(c) || '.');
end $$;

-- In der Schenke schnappt man auf, was gerade im Land vor sich geht
create or replace function public.faden_schenke(p_uid uuid) returns text language plpgsql security definer set search_path = public as $$
declare f politik_faeden; st jsonb;
begin
  select pf.* into f from politik_faeden pf where pf.status = 'laeuft' and (faden_stufe(pf)) ? 'nachgehen'
     and not exists (select 1 from faden_wissen w where w.faden_id = pf.id and w.player_id = p_uid and w.stufe = pf.stufe) order by random() limit 1;
  if f.id is null then return null; end if;
  st := faden_stufe(f);
  insert into faden_wissen (faden_id, player_id, stufe, ebene) values (f.id, p_uid, f.stufe, 'geruecht') on conflict do nothing;
  insert into player_journal (player_id, kind, key, title, text) values (p_uid, 'geruecht', 'faden:' || f.id || ':' || f.stufe, 'Aufgeschnappt: ' || faden_text(f, st->>'titel'), faden_text(f, st->>'geruecht')) on conflict do nothing;
  perform hinweis_neu(p_uid, 'info', 'In der Schenke aufgeschnappt', faden_text(f, st->>'geruecht') || ' Wer der Sache nachgeht, erfährt vielleicht mehr.', jsonb_build_object('faden_spur', f.id, 'stufe', f.stufe));
  return 'In der Schenke schnappst du etwas auf: ' || faden_text(f, st->>'geruecht');
end $$;

-- Neue Fäden aus der echten Lage
create or replace function public.faeden_starten() returns int language plpgsql security definer set search_path = public as $$
declare k welt_kriege; pr text; ai text; verb text; freund text; n int := 0; ph jsonb; fid bigint; m welt_reiche; grab text;
begin
  for k in select * from welt_kriege where status = 'aktiv' and ziel is not null loop
    if (select gruender from welt_reiche where id = k.a_reich) is not null and (select gruender from welt_reiche where id = k.b_reich) is null then
      pr := k.a_reich; ai := k.b_reich; verb := (select x from unnest(coalesce(k.b_mit, '{}')) x where (select gruender from welt_reiche where id = x) is null limit 1);
      freund := (select x from unnest(coalesce(k.a_mit, '{}')) x where (select gruender from welt_reiche where id = x) is null limit 1);
    elsif (select gruender from welt_reiche where id = k.b_reich) is not null and (select gruender from welt_reiche where id = k.a_reich) is null then
      pr := k.b_reich; ai := k.a_reich; verb := (select x from unnest(coalesce(k.a_mit, '{}')) x where (select gruender from welt_reiche where id = x) is null limit 1);
      freund := (select x from unnest(coalesce(k.b_mit, '{}')) x where (select gruender from welt_reiche where id = x) is null limit 1);
    else continue; end if;
    continue when verb is null or freund is null;
    ph := jsonb_build_object('mein', krieg_reich_name(pr), 'feind', krieg_reich_name(ai), 'feind_id', ai, 'fh', (select herrscher from welt_reiche where id = ai),
      'fsitz', ort_name((select sitz from welt_reiche where id = ai)), 'fsitz_id', (select sitz from welt_reiche where id = ai),
      'verb', krieg_reich_name(verb), 'verb_id', verb, 'vh', (select herrscher from welt_reiche where id = verb),
      'vsitz', ort_name((select sitz from welt_reiche where id = verb)), 'vsitz_id', (select sitz from welt_reiche where id = verb),
      'freund', krieg_reich_name(freund), 'freund_id', freund, 'kh', (select herrscher from welt_reiche where id = freund),
      'ksitz', ort_name((select sitz from welt_reiche where id = freund)), 'ksitz_id', (select sitz from welt_reiche where id = freund),
      'ziel', coalesce(ort_name(k.ziel_ort), ''), 'meinsitz_id', (select sitz from welt_reiche where id = pr));
    if not exists (select 1 from politik_faeden where vorlage = 'faesser' and krieg = k.id) then
      insert into politik_faeden (vorlage, reich, uid, krieg, ph, weiter_at) values ('faesser', pr, (select gruender from welt_reiche where id = pr), k.id, ph,
        now() + make_interval(hours => ((select stufen->'1'->>'dauer_h' from faden_vorlagen where id = 'faesser')::int))) returning id into fid;
      perform faden_melden(fid); n := n + 1;
    end if;
    -- Ein Reich im Moor, das mit der Gegenseite verbündet ist, aber selbst nicht kämpft
    select w.* into m from welt_reiche w where w.gruender is null and w.aufgeloest is null and w.id not in (pr, ai, verb, freund, 'frei') and (w.name ilike '%moor%' or w.herrscher ilike '%moor%')
      and (reich_bez(w.id, verb, 'buendnis') or reich_bez(w.id, ai, 'buendnis')) and not coalesce(krieg_reich_im_krieg(w.id), false) limit 1;
    grab := (select o.id from welt_orte o where o.reich = pr and o.art = 'sonder' order by (o.name ilike '%grab%') desc, random() limit 1);
    if m.id is not null and grab is not null and not exists (select 1 from politik_faeden where vorlage = 'moor' and reich = pr and start > now() - interval '14 days')
       and exists (select 1 from politik_faeden where vorlage = 'faesser' and krieg = k.id and (start < now() - interval '12 hours' or status <> 'laeuft')) then
      ph := ph || jsonb_build_object('moor', m.name, 'moor_id', m.id, 'mh', m.herrscher, 'msitz', ort_name(m.sitz), 'msitz_id', m.sitz, 'grab', ort_name(grab), 'grab_id', grab);
      insert into politik_faeden (vorlage, reich, uid, krieg, ph, weiter_at) values ('moor', pr, (select gruender from welt_reiche where id = pr), k.id, ph,
        now() + make_interval(hours => ((select stufen->'1'->>'dauer_h' from faden_vorlagen where id = 'moor')::int))) returning id into fid;
      perform faden_melden(fid); n := n + 1;
    end if;
  end loop;
  return n;
end $$;

-- Takt: Missionen auswerten, Fristen ablaufen lassen, neue Fäden
create or replace function public.faeden_tick() returns int language plpgsql security definer set search_path = public as $$
declare mi faden_missionen; f politik_faeden; st jsonb; o jsonb; ok boolean; n int := 0; txt text;
begin
  for mi in select * from faden_missionen where status = 'laeuft' and bis <= now() for update skip locked loop
    select * into f from politik_faeden where id = mi.faden_id; st := (select stufen->(mi.stufe::text) from faden_vorlagen where id = f.vorlage);
    ok := random() * 100 < mi.chance;
    if mi.art = 'nachgehen' then
      update faden_missionen set status = case when ok then 'erfolg' else 'misserfolg' end where id = mi.id;
      if ok then
        txt := faden_text(f, st->'nachgehen'->>'hinweis');
        if mein_dorf(mi.player_id) is not null then perform eco_add(mein_dorf(mi.player_id), '{"waren": 3}'); end if;
        perform ansehen_add(mi.player_id, 2, 'Einer Spur nachgegangen');
        perform fert_xp_roh(mi.player_id, st->'nachgehen'->'fert'->>0, 1);
        insert into player_journal (player_id, kind, key, title, text) values (mi.player_id, 'geruecht', 'spur:' || f.id || ':' || mi.stufe, 'Spur gefunden: ' || faden_text(f, st->>'titel'), txt) on conflict do nothing;
        perform hinweis_neu(mi.player_id, 'info', 'Spur gefunden', txt || ' (+3 Waren, +2 Ansehen, Übung in ' || fert_name(st->'nachgehen'->'fert'->>0) || ')'
          || case when f.uid is not null and f.uid <> mi.player_id and coalesce(reich_von(mi.player_id), '') = f.reich then ' Dein Herrscher erfährt davon – das hilft bei seiner Entscheidung.' else '' end, jsonb_build_object('faden_ausgang', f.id));
        if f.uid is not null and f.uid <> mi.player_id then
          perform hinweis_neu(f.uid, 'info', 'Neue Spur', (select character_name from profiles where id = mi.player_id) || ' hat etwas herausgefunden: ' || txt || ' Deine Aussichten werden besser.', jsonb_build_object('faden_ausgang', f.id));
        end if;
      else
        perform hinweis_neu(mi.player_id, 'info', 'Die Spur verläuft im Sand', 'Niemand wollte reden. Vielleicht später noch einmal versuchen.', jsonb_build_object('faden_ausgang', f.id));
      end if;
    else
      update faden_missionen set status = case when ok then 'erfolg' else 'misserfolg' end where id = mi.id;
      select x into o from jsonb_array_elements(coalesce(st->'optionen', '[]')) x where x->>'id' = mi.wahl;
      if f.status = 'laeuft' and f.stufe = mi.stufe and o is not null then perform faden_anwenden(f.id, case when ok then o->'erfolg' else coalesce(o->'misserfolg', o->'erfolg') end); end if;
    end if;
    n := n + 1;
  end loop;
  -- Fristen: wer nicht entscheidet, dem geschieht der Standard; spätere Wendungen treten ein
  for f in select * from politik_faeden where status = 'laeuft' and weiter_at <= now()
           and not exists (select 1 from faden_missionen m where m.faden_id = politik_faeden.id and m.art = 'entscheidung' and m.status = 'laeuft') for update skip locked loop
    if f.spaeter is not null and (f.spaeter->>'at')::timestamptz <= now() then
      update politik_faeden set stufe = (f.spaeter->>'stufe')::int, spaeter = null, stufe_seit = now(),
        weiter_at = now() + make_interval(hours => coalesce(((select stufen->(f.spaeter->>'stufe') from faden_vorlagen where id = f.vorlage)->>'dauer_h')::int, 12)) where id = f.id;
      perform faden_melden(f.id);
    elsif f.spaeter is null then
      update hinweise set erledigt = true where ref->>'faden' = f.id::text and not erledigt;
      perform faden_anwenden(f.id, coalesce((faden_stufe(f))->'standard', '{"weiter": "ende"}'));
    end if;
    n := n + 1;
  end loop;
  update faden_effekte set bis = now() where bis > now() and reich not in (select id from welt_reiche where aufgeloest is null);
  n := n + faeden_starten();
  return n;
end $$;
grant execute on function public.faden_waehlen(bigint, text), public.faden_nachgehen(bigint) to authenticated;
revoke execute on function public.faden_waehlen(bigint, text), public.faden_nachgehen(bigint) from public, anon;
revoke execute on function public.faeden_tick(), public.faeden_starten(), public.faden_anwenden(bigint, jsonb), public.faden_melden(bigint), public.faden_schenke(uuid) from public, anon, authenticated;
""")

# Takt
patch('reich_einladung_tick()', [
  ("  begin perform einfluss_tick();", "  begin perform faeden_tick(); exception when others then perform tick_fehler_merken('faeden_tick', sqlerrm); end;\n  begin perform einfluss_tick();"),
])
# Schenke: Gerüchte aufschnappen
patch('beschaeftigung_abschluss(uuid,boolean)', [
  ("    if h >= 3 then perform ansehen_add(p_uid, least(4, floor(h / 3)::int), a.name); end if;",
   "    if a.id = 'schenke' and h >= 0.5 then eff := trim(eff || ' ' || coalesce(faden_schenke(p_uid), 'In der Schenke wird heute nur über das Wetter geredet.')); end if;\n"
   "    if h >= 3 then perform ansehen_add(p_uid, least(4, floor(h / 3)::int), a.name); end if;"),
])
# Wirkungen der Fäden in Schlachten
patch('sch_faktoren(bigint)', [
  ("  -- Militärgebäude beider Seiten\n",
   "  -- Folgen politischer Geschichten (Söldner laufen davon, Hinterhalt im Moor …)\n"
   "  if s.art <> 'zweikampf' then\n"
   "    for x in select q.seite, fe.text, fe.pp from (select 'A' seite, coalesce((select reich from welt_orte where id = s.a_ort), reich_von(s.a_spieler)) r\n"
   "                                                   union all select 'V', (select reich from welt_orte where id = s.v_ort)) q join faden_effekte fe on fe.reich = q.r and fe.bis > now() loop\n"
   "      f := f || jsonb_build_object('text', x.text, 'pp', case when x.seite = 'V' then x.pp else -x.pp end);\n"
   "    end loop;\n"
   "  end if;\n"
   "  -- Militärgebäude beider Seiten\n"),
])
# Rang ohne Zahlen
patch('reiche_status()', [
  ("'einfluss', reich_einfluss(w.id),", "'einfluss', einfluss_oeffentlich(w.id),"),
])
patch('einfluss_tick()', [
  ("'. Das bringt: Abgaben der Reichsorte +' || 25 * s || ' %, Gewicht in Schlachten +' || 2 * s\n          || ', Orte treten leichter bei (+' || 3 * s || '), und unterlegene Gegner bitten eher um Frieden.'",
   "'. Das spürt man: Die Orte deines Reichs liefern mehr ab, deine Heere wiegen schwerer, freie Orte schauen auf dich, und wer gegen dich verliert, bittet eher um Frieden.'"),
  ("'. Abgaben und Gewicht in Schlachten sinken entsprechend.'", "'. Die Orte liefern weniger ab, und deine Heere wiegen leichter.'"),
])

A(r"""
-- Die Lage – je nachdem, wer fragt
create or replace function public.politische_lage() returns json language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); meins text := reich_von(v_uid); rolle text := politik_rolle(v_uid);
begin
  return json_build_object(
    'mein_reich', meins, 'mein_name', krieg_reich_name(meins), 'rolle', rolle,
    'reiche', (select coalesce(json_agg(json_build_object('id', w.id, 'name', w.name, 'herrscher', w.herrscher, 'farbe', w.farbe, 'sitz_name', ort_name(w.sitz),
        'spieler', w.gruender is not null, 'einfluss', einfluss_oeffentlich(w.id),
        'wesen', case when rolle = 'herrscher' and w.gruender is null then herrscher_worte(herrscher_wesen(w.id)) end) order by einfluss_punkte(w.id) desc, reich_macht(w.id) desc), '[]'::json)
      from welt_reiche w where w.aufgeloest is null and w.id <> 'frei' and exists (select 1 from welt_orte where reich = w.id)),
    'beziehungen', (select coalesce(json_agg(x order by x.offiziell desc, x.art, x.seit), '[]'::json) from (
        select rb.a, rb.b, rb.art, case when rolle = 'herrscher' or (rolle = 'vorsteher' and meins in (rb.a, rb.b)) then rb.grund end grund, rb.seit, krieg_reich_name(rb.gegen) gegen, true offiziell
          from reich_beziehungen rb join welt_reiche r1 on r1.id = rb.a and r1.aufgeloest is null join welt_reiche r2 on r2.id = rb.b and r2.aufgeloest is null
         where rb.aktiv
        union all
        select * from (select distinct on (least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), wb.art)
               least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), case wb.art when 'buendnis' then 'annaeherung' else 'spannung' end, wb.grund, wb.seit, null, false
          from welt_beziehungen wb join welt_orte oa on oa.id = wb.a join welt_orte ob on ob.id = wb.b
          join welt_reiche r1 on r1.id = oa.reich and r1.aufgeloest is null join welt_reiche r2 on r2.id = ob.reich and r2.aufgeloest is null
         where wb.art in ('buendnis', 'rivalitaet') and oa.reich <> ob.reich and 'frei' not in (oa.reich, ob.reich)
           and (oa.id in (r1.sitz, r2.sitz) or ob.id in (r1.sitz, r2.sitz))
           and not reich_bez(oa.reich, ob.reich, 'buendnis') and not reich_bez(oa.reich, ob.reich, 'rivalitaet')
           and (rolle = 'herrscher' or (rolle = 'vorsteher' and meins in (oa.reich, ob.reich)))
         order by least(oa.reich, ob.reich), greatest(oa.reich, ob.reich), wb.art, wb.seit desc) inf) x),
    'kriege', (select coalesce(json_agg(json_build_object('id', k.id, 'a', k.a_reich, 'b', k.b_reich,
        'a_mit', coalesce(k.a_mit, '{}'), 'b_mit', coalesce(k.b_mit, '{}'), 'grund', k.grund, 'ziel', k.ziel, 'ziel_ort', ort_name(k.ziel_ort),
        'siege_a', k.siege_a, 'siege_b', k.siege_b, 'schlachten', k.schlachten, 'beginn', k.beginn,
        'erklaert_von', (select character_name from profiles where id = k.erklaert_von),
        'seite', case when meins = k.a_reich or meins = any(coalesce(k.a_mit, '{}')) then 'a' when meins = k.b_reich or meins = any(coalesce(k.b_mit, '{}')) then 'b' end) order by k.beginn), '[]'::json)
      from welt_kriege k where k.status = 'aktiv'),
    'tribute', (select coalesce(json_agg(json_build_object('von', f.von_reich, 'an', f.an_reich, 'text', case when rolle <> 'buerger' and meins in (f.von_reich, f.an_reich) then tribut_text(f.tribut) end, 'seit', f.seit) order by f.seit), '[]'::json)
      from friedensbitten f where f.status = 'aktiv'),
    -- Meldungen: Bekanntmachungen für alle, Berichte für die, die es angeht, sonst nur das Gerede
    'meldungen', (select coalesce(json_agg(m order by m.at desc), '[]'::json) from (
        select t.art, t.at,
          case when t.art in ('krieg', 'frieden', 'buendnis', 'reich', 'aufstand') then 'bekanntmachung'
               when rolle = 'herrscher' or (rolle = 'vorsteher' and (select reich from welt_orte where id = t.ort) = meins) or t.player_id = v_uid then 'bericht' else 'gerede' end quelle,
          t.titel, t.text, t.geruecht
        from (select * from welt_taten where art in ('krieg', 'frieden', 'buendnis', 'intrige', 'herrscher', 'reich', 'aufstand') and at > now() - interval '21 days' order by at desc limit 40) t) m
      where m.quelle <> 'gerede' or m.geruecht is not null),
    -- Geschichten, die gerade laufen – aus der Sicht des Fragenden
    'faeden', (select coalesce(json_agg(x order by x.at desc), '[]'::json) from (
        select pf.id, pf.status, faden_text(pf, fs->>'titel') titel, pf.stufe_seit at,
          case when pf.uid = v_uid then 'bericht' when w.ebene = 'amt' then 'amt' when w.ebene is not null then 'geruecht' else 'strasse' end ebene,
          case when pf.uid = v_uid then faden_text(pf, fs->>'bericht') when w.ebene = 'amt' then faden_text(pf, fs->>'vorsteher') else faden_text(pf, fs->>'geruecht') end text,
          case when pf.uid = v_uid and pf.spaeter is null then (select coalesce(json_agg(json_build_object('id', o->>'id', 'text', faden_text(pf, o->>'text'), 'mission', o ? 'mission_h',
               'aussicht', case when o ? 'mission_h' then chance_wort(faden_chance(pf.id, v_uid, o)) end, 'kosten', o->'kosten')), '[]'::json) from jsonb_array_elements(coalesce(fs->'optionen', '[]')) o) end optionen,
          pf.uid = v_uid and exists (select 1 from faden_missionen m where m.faden_id = pf.id and m.art = 'entscheidung' and m.status = 'laeuft') unterwegs,
          w.ebene is not null and pf.uid is distinct from v_uid and fs ? 'nachgehen'
            and not exists (select 1 from faden_missionen m where m.faden_id = pf.id and m.player_id = v_uid and m.stufe = pf.stufe and m.art = 'nachgehen' and (m.status in ('laeuft', 'erfolg') or m.start > now() - interval '6 hours')) kann_nachgehen,
          (select count(*) from faden_missionen m where m.faden_id = pf.id and m.art = 'nachgehen' and m.status = 'erfolg') spuren,
          case when pf.uid = v_uid then pf.verlauf end verlauf
        from politik_faeden pf cross join lateral (select faden_stufe(pf) fs) s
        left join faden_wissen w on w.faden_id = pf.id and w.player_id = v_uid and w.stufe = pf.stufe
       where pf.status = 'laeuft' or (pf.ende > now() - interval '3 days' and pf.uid = v_uid)) x));
end $$;
""")

OUT.write_text('\n'.join(_p))
print('153', len('\n'.join(_p)))
