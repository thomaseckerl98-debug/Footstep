# Erzeugt migrations/113_schlacht_reise.sql – Entscheidung 08.12.2026: Vorbereitung blockiert nichts mehr; Aufbruchszeit anzeigen; „Rechtzeitig automatisch zur Schlacht reisen“
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '113_schlacht_reise.sql'
_p.clear()
_p.append(r'''create table if not exists schlacht_autoreise (
  schlacht_id bigint not null references schlachten(id) on delete cascade,
  player_id uuid not null references profiles(id) on delete cascade,
  an boolean not null default true, gestartet timestamptz, gemeldet timestamptz, erstellt timestamptz not null default now(),
  primary key (schlacht_id, player_id));
alter table schlacht_autoreise enable row level security;

-- Ist der Spieler wirklich am Ort (angekommen, nicht nur auf dem Weg)?
create or replace function sch_hier(p_uid uuid, p_ort text) returns boolean language plpgsql stable security definer set search_path = public as $$
declare l json := spieler_lage(p_uid);
begin
  return (l->>'zustand' = 'ort' and l->>'ort' = p_ort) or (l->>'zustand' = 'daheim' and l->>'heim' = p_ort);
end $$;

-- Fußweg von dort, wo der Spieler gerade ist (oder hinläuft), bis zum Kampfort – heimwärts halb so lang wie beim Reisen
create or replace function sch_reise_min(p_uid uuid, p_ort text) returns integer language plpgsql stable security definer set search_path = public as $$
declare l json := spieler_lage(p_uid); von text; m int;
begin
  von := case when l->>'zustand' = 'weg' then coalesce(l->>'nach', l->>'ort') when l->>'zustand' = 'daheim' then l->>'heim' else l->>'ort' end;
  von := coalesce(von, heim_ort(p_uid));
  if von is null or von = p_ort then return 0; end if;
  m := reise_minuten(von, p_ort); if p_ort = heim_ort(p_uid) then m := heim_halb(m); end if;
  return coalesce(m, 0);
end $$;

create or replace function schlacht_autoreise(p_id bigint, p_an boolean) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); s schlachten;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into s from schlachten where id = p_id;
  if s.id is null or s.status not in ('angekuendigt', 'vorbereitung', 'kampf') then raise exception 'Dieser Kampf ist schon vorbei.'; end if;
  if sch_seite(p_id, uid) is null then raise exception 'Du gehörst zu keiner Seite.'; end if;
  insert into schlacht_autoreise (schlacht_id, player_id, an) values (p_id, uid, p_an)
    on conflict (schlacht_id, player_id) do update set an = excluded.an, gestartet = case when excluded.an then null else schlacht_autoreise.gestartet end, gemeldet = null;
  perform schlacht_autoreise_tick();
  return json_build_object('ok', true, 'an', p_an, 'text', case when p_an then 'Du brichst rechtzeitig von selbst auf. Bis dahin kannst du alles andere tun.' else 'Automatische Reise abgeschaltet.' end);
end $$;

-- Läuft alle 5 Minuten: schickt Spieler mit Haken so los, dass sie vor Kampfbeginn ankommen (10 Min. Puffer)
create or replace function schlacht_autoreise_tick() returns integer language plpgsql security definer set search_path = public as $$
declare r record; l json; m int; von text; heim text; n int := 0; on_ text;
begin
  for r in select a.player_id uid, s.id sid, s.ort, s.status, s.prep_bis, a.gemeldet from schlacht_autoreise a join schlachten s on s.id = a.schlacht_id
           where a.an and a.gestartet is null and s.status in ('angekuendigt', 'vorbereitung', 'kampf') loop
    on_ := ort_name(r.ort); l := spieler_lage(r.uid);
    if sch_hier(r.uid, r.ort) or (l->>'zustand' = 'weg' and l->>'nach' = r.ort) then
      update schlacht_autoreise set gestartet = now() where schlacht_id = r.sid and player_id = r.uid; continue;
    end if;
    if l->>'zustand' not in ('daheim', 'ort') then continue; end if; -- gerade woanders hin unterwegs: nach der Ankunft weiter
    m := sch_reise_min(r.uid, r.ort);
    if r.status <> 'kampf' and (r.prep_bis is null or now() < r.prep_bis - make_interval(mins => m + 10)) then continue; end if;
    -- Was den Aufbruch wirklich verhindert: Anwerbereise oder Gildenmission
    if anwerbung_aktiv_id(r.uid) is not null or exists (select 1 from gilde_missionen g where g.spieler = r.uid and g.status = 'laeuft' and g.ende > now()) then
      if r.gemeldet is null then
        perform hinweis_neu(r.uid, 'info', 'Aufbruch nach ' || on_ || ' verzögert', 'Du solltest jetzt zur Schlacht um ' || on_ || ' aufbrechen, bist aber noch mit der Gilde oder auf Anwerbereise unterwegs. Sobald du frei bist, gehst du los.', jsonb_build_object('schlacht', r.sid, 'autoreise', true));
        update schlacht_autoreise set gemeldet = now() where schlacht_id = r.sid and player_id = r.uid;
      end if;
      continue;
    end if;
    if exists (select 1 from schlacht_aufgaben where player_id = r.uid and not fertig and bis > now()) then continue; end if;
    perform beschaeftigung_abschluss(r.uid, true); -- laufende Beschäftigung (Üben usw.) endet mit dem, was schon geschafft ist
    heim := heim_ort(r.uid); von := case when l->>'zustand' = 'daheim' then heim else l->>'ort' end;
    update profiles set aufenthalt = case when r.ort = heim then null else r.ort end, weg_von = von, weg_ab = now(), weg_bis = now() + make_interval(mins => m) where id = r.uid;
    update schlacht_autoreise set gestartet = now() where schlacht_id = r.sid and player_id = r.uid;
    perform hinweis_neu(r.uid, 'info', 'Aufbruch zur Schlacht um ' || on_,
      'Du bist rechtzeitig losgegangen – Ankunft in ' || on_ || ' gegen ' || to_char((now() + make_interval(mins => m)) at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr.', jsonb_build_object('schlacht', r.sid, 'autoreise', true, 'los', now()));
    n := n + 1;
  end loop;
  return n;
end $$;

do $c$ begin
  if not exists (select 1 from cron.job where jobname = 'mossheart-schlacht-reise') then
    perform cron.schedule('mossheart-schlacht-reise', '*/5 * * * *', 'select public.schlacht_autoreise_tick()');
  end if;
end $c$;''')
# Vorbereitung blockiert keine anderen Abenteuer mehr (nur eine gerade laufende Vorbereitungsaufgabe)
patch('pruefe_frei()', [("""  if exists (select 1 from schlachten s where s.status = 'vorbereitung' and auth.uid() in (select sch_betroffen(s.id))) then
    raise exception 'Dein Dorf bereitet sich auf einen Kampf vor. Andere Abenteuer müssen warten – nutze die Zeit für die Vorbereitung.';
  end if;
""", "  -- (seit 113: eine Schlacht in Vorbereitung hält niemanden mehr von anderen Abenteuern ab)\n")])
# Kämpfen nur, wer am Kampfort angekommen ist
patch('schlacht_kampf_ende(bigint,integer,integer,boolean)', [("  sd := sch_seite(p_id, uid); if sd is null then raise exception 'Du gehörst zu keiner Seite.'; end if;\n",
  "  sd := sch_seite(p_id, uid); if sd is null then raise exception 'Du gehörst zu keiner Seite.'; end if;\n  if not sch_hier(uid, s.ort) then raise exception 'Gekämpft wird in %. Reise erst dorthin.', ort_name(s.ort); end if;\n")])
# Status: wo man sein muss, wann man losgehen muss, ob der Haken gesetzt ist
patch('schlacht_status()', [("      'minuten', reise_minuten(coalesce(spieler_ort_jetzt(uid), heim_ort(uid)), s.ort),",
  "      'minuten', sch_reise_min(uid, s.ort), 'hier', sch_hier(uid, s.ort), 'unterwegs_hin', (spieler_lage(uid)->>'zustand' = 'weg' and spieler_lage(uid)->>'nach' = s.ort),\n"
  "      'ankunft_bei', case when spieler_lage(uid)->>'zustand' = 'weg' then (spieler_lage(uid)->>'bis') end,\n"
  "      'los_um', case when s.prep_bis is not null then s.prep_bis - make_interval(mins => sch_reise_min(uid, s.ort) + 10) end,\n"
  "      'auto', coalesce((select an from schlacht_autoreise where schlacht_id = s.id and player_id = uid), false),\n"
  "      'auto_los', (select gestartet from schlacht_autoreise where schlacht_id = s.id and player_id = uid and an),")])
OUT.write_text('-- 113: Reise zur Schlacht (erzeugt von tools/m113.py)\n' + '\n'.join(_p))
