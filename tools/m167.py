# Erzeugt migrations/167_reich_aufgebot.sql
#  • Das Reich zusammentrommeln: Wer ein Reich führt, kann bei jedem Kampf, an dem ein Ort seines Reichs beteiligt ist
#    (auch ohne selbst mitzukämpfen), Brieftauben an die Orte des Reichs schicken (Schieber: wie viele, nächste zuerst).
#  • Jede Taube fliegt je nach Entfernung, der Ort berät je nach Wesen, dann entscheidet er, ob und wie stark er hilft.
#    Zusagen marschieren sichtbar auf der Karte und zählen, wenn sie vor dem Kampf ankommen.
#  • Ausgewogen: Anteil der eigenen Stärke (Lehen 18 %, Dörfer/Kloster 12 %, Städte/Burgen 8 %, kleine Orte 1–2 Leute),
#    × Dringlichkeit (Wurzel aus Gegner/eigene Stärke, 0,8–2,0) × 0,6–1,2; das ganze Aufgebot höchstens die Hälfte der Gegnerstärke.
#  • Gehört die Gegenseite zu einem KI-Reich, ruft es bis zu 4 eigene Orte (Bereitschaft × 0,7, höchstens 35 % unserer Stärke).
#  • Spielerdörfer werden nicht angefordert; ihre Spieler bekommen einen Aufruf.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '167_reich_aufgebot.sql'
_p.clear()

A("""
create table if not exists public.reich_aufgebot (
  id bigserial primary key,
  schlacht_id bigint not null references public.schlachten(id),
  reich text not null,
  seite text not null,
  von uuid,
  ort text not null references public.welt_orte(id),
  sender_ort text references public.welt_orte(id),
  taube_ab timestamptz not null default now(),
  taube_an timestamptz not null,
  entscheid_at timestamptz not null,
  status text not null default 'offen',
  mann int,
  staerke numeric,
  grund text,
  gegenruf boolean not null default false,
  unique (schlacht_id, ort)
);
create index if not exists reich_aufgebot_offen_idx on public.reich_aufgebot (entscheid_at) where status = 'offen';
alter table public.reich_aufgebot enable row level security;

-- Wie viel ein Ort beisteuern kann (ohne Dringlichkeit und Zufall)
create or replace function public.aufgebot_anteil(o public.welt_orte) returns numeric language sql stable security definer set search_path = public as $$
  select case when o.art = 'sonder' then 1.35
    else dorf_staerke(o.id) * case when o.herr is not null then 0.18 when o.art in ('dorf', 'kloster') then 0.12 else 0.08 end end;
$$;

-- Bereitschaft eines Orts, dem Ruf zu folgen (0,15–0,95)
create or replace function public.aufgebot_bereit(o public.welt_orte, p_herr_ort text) returns numeric language sql stable security definer set search_path = public as $$
  select greatest(0.15, least(0.95,
    case when o.herr is not null then 0.9
         when o.art = 'sonder' then 0.6
         else 0.55 + 0.03 * coalesce(dipl_stufe(dipl_punkte(o.id, p_herr_ort)), 0) + coalesce(o.wohlstand, 50) / 400.0 - coalesce(o.unruhe, 0) / 200.0 end
    + case o.wesen when 'fleissig' then 0.1 when 'stolz' then 0.05 when 'traege' then -0.1 when 'zerstritten' then -0.1 else 0 end));
$$;

-- Beratungszeit in Minuten je nach Wesen
create or replace function public.aufgebot_beraten(o public.welt_orte) returns int language sql volatile as $$
  select (case when o.art = 'sonder' then 10 + random() * 20
    else case o.wesen when 'fleissig' then 10 + random() * 30 when 'stolz' then 20 + random() * 40 when 'bedaechtig' then 60 + random() * 90
                      when 'traege' then 45 + random() * 75 when 'zerstritten' then 40 + random() * 70 else 20 + random() * 50 end end)::int;
$$;

create or replace function public.aufgebot_frist(s public.schlachten) returns timestamptz language sql stable as $$
  select coalesce(s.prep_bis, s.erstellt + interval '60 hours');
$$;

-- Welche Seite gehört zum Reich des Herrschers? (null = keine)
create or replace function public.aufgebot_seite(p_id bigint, p_reich text) returns text language sql stable security definer set search_path = public as $$
  select case when sch_seite_reich(p_id, 'V') = p_reich and sch_seite_reich(p_id, 'A') is distinct from p_reich then 'V'
              when sch_seite_reich(p_id, 'A') = p_reich and sch_seite_reich(p_id, 'V') is distinct from p_reich then 'A' end;
$$;

-- Orte, die gefragt werden können, nächste zuerst
create or replace function public.aufgebot_kandidaten(p_id bigint, p_reich text, p_sender text) returns table (ort text, name text, art text, lehen boolean, taube int, marsch int, rechtzeitig boolean, schwach boolean)
language sql stable security definer set search_path = public as $$
  select o.id, o.name, o.art, o.herr is not null,
    (5 + coalesce(reise_minuten(p_sender, o.id), 60) * 0.3)::int,
    coalesce(reise_minuten(o.id, s.ort), 120),
    now() + make_interval(mins => (5 + coalesce(reise_minuten(p_sender, o.id), 60) * 0.3)::int + 70 + coalesce(reise_minuten(o.id, s.ort), 120)) < aufgebot_frist(s),
    o.art = 'sonder'
  from welt_orte o, schlachten s
  where s.id = p_id and o.reich = p_reich and o.village_id is null and o.id not in (coalesce(s.ort, ''), coalesce(s.a_ort, ''), coalesce(s.v_ort, ''))
    and not exists (select 1 from reich_aufgebot x where x.schlacht_id = p_id and x.ort = o.id)
  order by coalesce(reise_minuten(o.id, s.ort), 999), o.id;
$$;

create or replace function public.reich_aufgebot_info(p_id bigint) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); s schlachten; r text := reich_von(uid); sd text; sender text; eigen numeric; gegner numeric;
begin
  select * into s from schlachten where id = p_id;
  if s.id is null or r is null or r = 'frei' or politik_rolle(uid) <> 'herrscher' then return json_build_object('darf', false); end if;
  sd := aufgebot_seite(p_id, r);
  if sd is null then return json_build_object('darf', false); end if;
  sender := coalesce((select sitz from welt_reiche where id = r), heim_ort(uid));
  eigen := sch_staerke(p_id, sd); gegner := sch_staerke(p_id, case when sd = 'A' then 'V' else 'A' end);
  return json_build_object('darf', true, 'offen', s.status in ('angekuendigt', 'vorbereitung'), 'seite', sd, 'reich_name', (select name from welt_reiche where id = r),
    'sender', ort_name(sender), 'frist', aufgebot_frist(s), 'eigen', round(eigen, 1), 'gegner', round(gegner, 1), 'obergrenze', round(gegner * 0.5, 1),
    'kandidaten', (select coalesce(json_agg(json_build_object('ort', k.ort, 'name', k.name, 'art', k.art, 'lehen', k.lehen, 'taube', k.taube, 'marsch', k.marsch, 'rechtzeitig', k.rechtzeitig, 'klein', k.schwach)), '[]') from aufgebot_kandidaten(p_id, r, sender) k),
    'gerufen', (select coalesce(json_agg(json_build_object('ort', a.ort, 'name', o.name, 'status', a.status, 'taube_an', a.taube_an, 'entscheid_at', a.entscheid_at, 'mann', a.mann, 'grund', a.grund,
        'ankunft', (select t.ankunft from schlacht_teilnehmer t where t.schlacht_id = p_id and t.herkunft = a.ort and t.typ = 'ort' limit 1)) order by a.taube_an), '[]')
      from reich_aufgebot a join welt_orte o on o.id = a.ort where a.schlacht_id = p_id and a.reich = r and not a.gegenruf),
    'gegenruf', (select count(*) from reich_aufgebot a where a.schlacht_id = p_id and a.gegenruf and a.status = 'zusage'));
end $$;

create or replace function public.reich_aufgebot_rufen(p_id bigint, p_anzahl int) returns json language plpgsql volatile security definer set search_path = public as $$
declare uid uuid := auth.uid(); s schlachten; r text := reich_von(uid); sd text; sender text; k record; n int := 0; o welt_orte; gr text; gsd text; gsender text; m int := 0; p record; wo text; erst int; neu boolean;
begin
  select * into s from schlachten where id = p_id for update;
  if s.id is null or s.status not in ('angekuendigt', 'vorbereitung') then raise exception 'Für diesen Kampf ist es zu spät.'; end if;
  if r is null or r = 'frei' or politik_rolle(uid) <> 'herrscher' then raise exception 'Das Reich zusammentrommeln kann nur, wer es führt.'; end if;
  sd := aufgebot_seite(p_id, r);
  if sd is null then raise exception 'Hier kämpft kein Ort deines Reichs – oder dein Reich steht auf beiden Seiten.'; end if;
  if p_anzahl < 1 then raise exception 'Mindestens eine Brieftaube.'; end if;
  sender := coalesce((select sitz from welt_reiche where id = r), heim_ort(uid));
  neu := not exists (select 1 from reich_aufgebot x where x.schlacht_id = p_id and x.reich = r);
  for k in select * from aufgebot_kandidaten(p_id, r, sender) limit p_anzahl loop
    select * into o from welt_orte where id = k.ort; erst := least(coalesce(erst, k.taube), k.taube);
    insert into reich_aufgebot (schlacht_id, reich, seite, von, ort, sender_ort, taube_an, entscheid_at)
      values (p_id, r, sd, uid, k.ort, sender, now() + make_interval(mins => k.taube), now() + make_interval(mins => k.taube + aufgebot_beraten(o)));
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'Alle Orte deines Reichs sind schon gefragt.'; end if;
  wo := ort_name(s.ort);
  if neu then perform welt_ereignis(s.ort, 'krieg', (select name from welt_reiche where id = r) || ' trommelt das Reich zusammen: Brieftauben fliegen in alle Richtungen.', interval '1 day'); end if;
  -- Die Spieler des Reichs hören den Ruf
  if neu then for p in select id from profiles where id <> uid and character_name is not null and reich_von(id) = r loop
    perform hinweis_neu(p.id, 'info', 'Das Reich ruft zu den Waffen', (select character_name from profiles where id = uid) || ' trommelt das Reich zusammen: Bei ' || wo || ' wird gekämpft (' || s.a_name || ' gegen ' || s.v_name || '). Wer kann, eilt zu Hilfe.', jsonb_build_object('schlacht', p_id, 'aufgebot', true));
  end loop; end if;
  -- Die Gegenseite ruft ihrerseits, wenn sie zu einem KI-Reich gehört (nur beim ersten Ruf)
  gsd := case when sd = 'A' then 'V' else 'A' end; gr := sch_seite_reich(p_id, gsd);
  if gr is not null and gr <> 'frei' and (select gruender from welt_reiche where id = gr) is null
     and not exists (select 1 from reich_aufgebot x where x.schlacht_id = p_id and x.gegenruf) then
    gsender := coalesce((select sitz from welt_reiche where id = gr), case when gsd = 'A' then s.a_ort else s.v_ort end);
    for k in select * from aufgebot_kandidaten(p_id, gr, gsender) where not schwach limit 4 loop
      select * into o from welt_orte where id = k.ort;
      insert into reich_aufgebot (schlacht_id, reich, seite, ort, sender_ort, taube_an, entscheid_at, gegenruf)
        values (p_id, gr, gsd, k.ort, gsender, now() + make_interval(mins => k.taube), now() + make_interval(mins => k.taube + aufgebot_beraten(o)), true);
      m := m + 1;
    end loop;
  end if;
  return json_build_object('ok', true, 'text', n || case when n = 1 then ' Brieftaube fliegt' else ' Brieftauben fliegen' end || ' los. Die ersten Antworten kommen in etwa '
    || (erst + 10) || ' Minuten.'
    || case when m > 0 then ' Man munkelt, auch ' || (select name from welt_reiche where id = gr) || ' schickt Boten aus.' else '' end);
end $$;

-- Alle 5 Minuten: Orte, die fertig beraten haben, entscheiden
create or replace function public.reich_aufgebot_tick() returns int language plpgsql volatile security definer set search_path = public as $$
declare a reich_aufgebot; s schlachten; o welt_orte; eigen numeric; gegner numeric; dring numeric; deckel numeric; schon numeric; v_st numeric; v_mann int; marsch int; an timestamptz;
  n int := 0; herr_ort text; txt text; c record; zus int; nein int; gesamt int;
begin
  for a in select * from reich_aufgebot where status = 'offen' and entscheid_at <= now() order by entscheid_at for update skip locked loop
    select * into s from schlachten where id = a.schlacht_id;
    select * into o from welt_orte where id = a.ort;
    if s.status not in ('angekuendigt', 'vorbereitung') then update reich_aufgebot set status = 'vorbei', grund = 'Der Kampf hatte schon begonnen.' where id = a.id; continue; end if;
    -- Wer selbst bedroht ist, behält seine Leute
    if exists (select 1 from schlachten x where x.status <> 'vorbei' and x.id <> s.id and o.id in (x.ort, x.v_ort))
       or exists (select 1 from welt_ereignisse e where e.art in ('fehde', 'ueberfall', 'brand', 'seuche') and e.bis > now() and o.id in (e.ort, e.ziel)) then
      update reich_aufgebot set status = 'absage', grund = 'Sie brauchen jeden Mann selbst.' where id = a.id; n := n + 1; continue;
    end if;
    marsch := coalesce(reise_minuten(o.id, s.ort), 120); an := now() + make_interval(mins => marsch);
    if an > aufgebot_frist(s) then update reich_aufgebot set status = 'absage', grund = 'Sie kämen zu spät.' where id = a.id; n := n + 1; continue; end if;
    herr_ort := coalesce(heim_ort(a.von), a.sender_ort);
    if random() >= aufgebot_bereit(o, herr_ort) * (case when a.gegenruf then 0.7 else 1 end) then
      update reich_aufgebot set status = 'absage', grund = (array['Der Rat ist dagegen.', 'Man will sich da nicht hineinziehen lassen.', 'Die Ernte geht vor.', 'Sie zögern zu lange.'])[1 + floor(random() * 4)::int] where id = a.id;
      n := n + 1; continue;
    end if;
    eigen := sch_staerke(s.id, a.seite); gegner := sch_staerke(s.id, case when a.seite = 'A' then 'V' else 'A' end);
    dring := greatest(0.8, least(2.0, sqrt(gegner / greatest(eigen, 5))));
    deckel := case when a.gegenruf then 0.35 * greatest(gegner, 5) else 0.5 * greatest(gegner, 5) end;
    schon := coalesce((select sum(x.staerke) from reich_aufgebot x where x.schlacht_id = s.id and x.seite = a.seite and x.status = 'zusage' and x.gegenruf = a.gegenruf), 0);
    v_st := least(aufgebot_anteil(o) * case when o.art = 'sonder' then 1 else dring end * (0.6 + random() * 0.6), greatest(0, deckel - schon));
    v_mann := case when o.art = 'sonder' then least(2, greatest(1, round(v_st / 0.9)::int)) else round(v_st / 0.9)::int end;
    if v_st <= 0.3 or v_mann < 1 then update reich_aufgebot set status = 'absage', grund = 'Es sind schon genug unterwegs.' where id = a.id; n := n + 1; continue; end if;
    insert into schlacht_teilnehmer (schlacht_id, seite, typ, herkunft, name, kaempfer, modus, ankunft, erstellt)
      values (s.id, a.seite, 'ort', o.id, case when o.art = 'sonder' then 'Leute vom ' || o.name else 'Aufgebot aus ' || o.name end, v_mann, 'offen', an, now());
    update reich_aufgebot set status = 'zusage', mann = v_mann, staerke = round(v_mann * 0.9, 1), grund = null where id = a.id;
    n := n + 1;
  end loop;
  -- Sind alle Tauben eines Rufs beantwortet, bekommt der Herrscher eine Zusammenfassung
  for c in select x.schlacht_id, x.von, x.reich from reich_aufgebot x where x.von is not null and not x.gegenruf group by 1, 2, 3
           having bool_and(x.status <> 'offen') and not exists (select 1 from hinweise h where h.player_id = x.von and h.ref = jsonb_build_object('aufgebot_fertig', x.schlacht_id)) loop
    select count(*) filter (where status = 'zusage'), count(*) filter (where status <> 'zusage'), coalesce(sum(mann) filter (where status = 'zusage'), 0) into zus, nein, gesamt
      from reich_aufgebot where schlacht_id = c.schlacht_id and reich = c.reich and not gegenruf;
    select * into s from schlachten where id = c.schlacht_id;
    perform hinweis_neu(c.von, 'info', 'Das Reich hat geantwortet', zus || ' von ' || (zus + nein) || ' Orten schicken zusammen ' || gesamt || ' Leute nach ' || ort_name(s.ort) || '.'
      || case when nein > 0 then ' Die übrigen ' || case when nein = 1 then 'hat' else 'haben' end || ' abgesagt.' else '' end, jsonb_build_object('aufgebot_fertig', c.schlacht_id, 'schlacht', c.schlacht_id));
  end loop;
  return n;
end $$;

grant execute on function public.reich_aufgebot_info(bigint) to authenticated;
grant execute on function public.reich_aufgebot_rufen(bigint, int) to authenticated;
revoke execute on function public.reich_aufgebot_tick() from public, anon, authenticated;

select cron.schedule('mossheart-aufgebot', '*/5 * * * *', 'select public.reich_aufgebot_tick()');
""")

# Brieftauben auf der Karte
patch('welt_unterwegs()', [(
    "    'marken', (select",
    """    'tauben', (select coalesce(json_agg(json_build_object('id', t.id, 'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y),
        'ab', t.taube_ab, 'bis', t.taube_an, 'ziel_name', b.name, 'farbe', r.farbe, 'ich', t.von = uid)), '[]'::json)
      from reich_aufgebot t join welt_orte a on a.id = t.sender_ort join welt_orte b on b.id = t.ort left join welt_reiche r on r.id = t.reich
      where t.taube_an > now() and t.taube_ab <= now()),
    'marken', (select""")])

OUT.write_text('\n'.join(_p))
print('167 geschrieben', OUT.stat().st_size)
