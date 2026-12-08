# Erzeugt migrations/105_gilde_unterwegs.sql
# Gildenaufträge bewegen die eigene Figur: Hinweg zum Auftragsort, dort bis kurz vor Ende, dann Heimweg (daheim zum Ende).
# spieler_lage kennt den Zustand 'gilde', die Weltkarte zeigt die Figur auf dem Weg bzw. am Ort.
# Wer als Kämpfer in einer laufenden Schlacht steht, wird nicht mehr auf Gildenaufträge geschickt.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '105_gilde_unterwegs.sql'
_p.clear()
A = _p.append

A(r'''alter table gilde_missionen add column if not exists start_ort text;

-- Steht der Spieler gerade als Kämpfer in einer Schlacht, die noch nicht vorbei ist?
create or replace function gk_kaempft(p_uid uuid) returns text language sql stable security definer set search_path = public as $$
  select ort_name(s.ort) from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
   where t.player_id = p_uid and t.typ = 'spieler' and s.status <> 'vorbei' order by s.id desc limit 1 $$;

-- Wege eines Gildenauftrags: hin (höchstens 35 % der Dauer), dort, zurück (höchstens 35 %), daheim zum Ende
create or replace function gk_lage(p_m bigint) returns json language plpgsql stable security definer set search_path = public as $$
declare ms gilde_missionen; heim text; von text; hin int; rueck int; dauer numeric; hin_bis timestamptz; rueck_ab timestamptz; ph text; titel text;
begin
  select * into ms from gilde_missionen where id = p_m; if ms.id is null then return null; end if;
  heim := heim_ort(ms.spieler); von := coalesce(ms.start_ort, heim);
  dauer := extract(epoch from (ms.ende - ms.start)) / 60;
  hin := case when von = ms.ort then 0 else least(reise_minuten(von, ms.ort), round(dauer * 0.35)::int) end;
  rueck := case when heim = ms.ort then 0 else least(heim_halb(reise_minuten(ms.ort, heim)), round(dauer * 0.35)::int) end;
  hin_bis := ms.start + make_interval(mins => hin); rueck_ab := ms.ende - make_interval(mins => rueck);
  ph := case when now() < hin_bis then 'hin' when now() < rueck_ab then 'dort' else 'zurueck' end;
  titel := coalesce(gk_vorlagen()->ms.vorlage->>'titel', 'Gildenauftrag');
  return json_build_object('zustand', 'gilde', 'mission', ms.id, 'titel', titel, 'phase', ph, 'ort', ms.ort, 'ort_name', ort_name(ms.ort), 'heim', heim,
    'von', case ph when 'hin' then von when 'dort' then ms.ort else ms.ort end,
    'nach', case ph when 'zurueck' then heim else ms.ort end,
    'nach_name', ort_name(case ph when 'zurueck' then heim else ms.ort end),
    'ab', case ph when 'hin' then ms.start when 'dort' then hin_bis else rueck_ab end,
    'bis', case ph when 'hin' then hin_bis when 'dort' then rueck_ab else ms.ende end,
    'ende', ms.ende, 'reist', ph <> 'dort', 'begleiter', '[]'::json);
end $$;

-- Figur losschicken: Startort merken; nach dem Auftrag ist man daheim
create or replace function gk_spieler_los(p_m bigint) returns void language plpgsql security definer set search_path = public as $$
declare ms gilde_missionen; p profiles;
begin
  select * into ms from gilde_missionen where id = p_m; if ms.spieler is null then return; end if;
  select * into p from profiles where id = ms.spieler;
  if ms.start_ort is null then update gilde_missionen set start_ort = coalesce(p.aufenthalt, heim_ort(ms.spieler)) where id = p_m; end if;
  update profiles set aufenthalt = null, weg_von = ms.ort, weg_ab = ms.ende - interval '1 minute', weg_bis = ms.ende - interval '1 second', weg_pos = null where id = ms.spieler;
end $$;''')

patch('spieler_lage(uuid)', [
  ("  select r.id, t.titel into f from quest_runs r",
   "  if exists (select 1 from gilde_missionen gm where gm.spieler = p_uid and gm.status = 'laeuft' and gm.ende > now()) then\n"
   "    return gk_lage((select gm.id from gilde_missionen gm where gm.spieler = p_uid and gm.status = 'laeuft' and gm.ende > now() order by gm.ende desc limit 1));\n"
   "  end if;\n"
   "  select r.id, t.titel into f from quest_runs r"),
])
patch('welt_spieler(uuid,text,boolean)', [
  ("  elsif l->>'zustand' = 'ort' then",
   "  elsif l->>'zustand' = 'gilde' then\n"
   "    select * into a from welt_orte where id = l->>'von'; select * into b from welt_orte where id = l->>'nach';\n"
   "    if (l->>'reist')::boolean and a.id is not null and b.id is not null then\n"
   "      t := least(1, greatest(0, extract(epoch from (now() - (l->>'ab')::timestamptz)) / greatest(60, extract(epoch from ((l->>'bis')::timestamptz - (l->>'ab')::timestamptz)))));\n"
   "      return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'), 'art', 'gilde', 'reist', true, 'ab', l->>'ab', 'bis', l->>'bis', 't', round(t, 3),\n"
   "        'von_pos', json_build_object('x', a.x, 'y', a.y), 'nach_pos', json_build_object('x', b.x, 'y', b.y), 'pos', json_build_object('x', round(a.x + (b.x - a.x) * t), 'y', round(a.y + (b.y - a.y) * t))));\n"
   "    end if;\n"
   "    return json_build_object('name', nm, 'ich', p_ich, 'ort', p_ort, 'unterwegs', json_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'), 'art', 'gilde', 'reist', false, 'pos', json_build_object('x', b.x + 18, 'y', b.y + 26), 'ort_id', b.id));\n"
   "  elsif l->>'zustand' = 'ort' then"),
])
patch('spieler_unterwegs(uuid)', [
  ("  elsif l->>'zustand' = 'ort' then",
   "  elsif l->>'zustand' = 'gilde' then l := l || jsonb_build_object('titel', 'Gildenauftrag: ' || (l->>'titel'));\n  elsif l->>'zustand' = 'ort' then"),
])
patch('gilde_mission_start(bigint,bigint[])', [
  ("      perform pruefe_frei();\n      l := spieler_lage(uid);",
   "      perform pruefe_frei();\n      if gk_kaempft(uid) is not null then raise exception 'Du stehst in % als Kämpfer bereit. Erst nach dem Kampf kannst du mit der Gilde losziehen.', gk_kaempft(uid); end if;\n      l := spieler_lage(uid);"),
  ("p_mitglieder, sp, uid, ch, ende);",
   "p_mitglieder, sp, uid, ch, ende);\n  if sp is not null then perform gk_spieler_los(currval(pg_get_serial_sequence('gilde_missionen', 'id'))); end if;"),
])
patch('gilde_geheim_antwort(bigint,boolean)', [
  ("  if l->>'zustand' in ('daheim', 'ort') and not gk_unterwegs(me.id)",
   "  if l->>'zustand' in ('daheim', 'ort') and gk_kaempft(uid) is null and not exists (select 1 from beschaeftigung bx where bx.player_id = uid and bx.ende_at is null) and not gk_unterwegs(me.id)"),
  ("mit, sp, uid, ch, ende);",
   "mit, sp, uid, ch, ende);\n  if sp is not null then perform gk_spieler_los(currval(pg_get_serial_sequence('gilde_missionen', 'id'))); end if;"),
])

# Laufender Auftrag von Tommi: Startort Rotklamm nachtragen und Figur auf den Weg setzen
A(r'''update gilde_missionen set start_ort = 'v4' where id = 28 and start_ort is null and status = 'laeuft';
select gk_spieler_los(m.id) from gilde_missionen m where m.status = 'laeuft' and m.spieler is not null and m.ende > now();''')
OUT.write_text('-- 105: Gildenaufträge bewegen die Figur (erzeugt von tools/m105.py)\n' + '\n'.join(_p))
