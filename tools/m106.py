# Erzeugt migrations/106_schlacht_abzug.sql
# Regel „Frei, mit Abzug“: Wer einer Schlacht beitritt, darf jederzeit weiterziehen. Es zählt nur, wer bei
# Kampfbeginn vor Ort ist (oder gerade dorthin unterwegs). Wer fehlt, wird als „abgezogen“ geführt: zählt nicht
# zur Stärke, bekommt keinen Lohn und verliert etwas Ansehen. Nach Kampfbeginn darf man gehen, ohne Folgen.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '106_schlacht_abzug.sql'
_p.clear()
A = _p.append
TOMMI = '8adc8132-d453-4265-b29b-1598cc4cd295'

A(r'''alter table schlacht_teilnehmer add column if not exists abgezogen timestamptz;

create or replace function sch_vor_ort(p_uid uuid, p_ort text) returns boolean language plpgsql stable security definer set search_path = public as $$
declare l json := spieler_lage(p_uid);
begin
  return (l->>'zustand' = 'ort' and l->>'ort' = p_ort) or (l->>'zustand' = 'daheim' and l->>'heim' = p_ort) or (l->>'zustand' = 'weg' and l->>'nach' = p_ort);
end $$;

-- Nur Kämpfe, die noch nicht begonnen haben: dort hält einen die Liste (zählt nur, wer zum Beginn da ist)
create or replace function gk_kaempft(p_uid uuid) returns text language sql stable security definer set search_path = public as $$
  select ort_name(s.ort) from schlacht_teilnehmer t join schlachten s on s.id = t.schlacht_id
   where t.player_id = p_uid and t.typ = 'spieler' and t.modus in ('offen', 'hinterhalt') and t.abgezogen is null and s.status in ('angekuendigt', 'vorbereitung') order by s.id desc limit 1 $$;

-- Zum Kampfbeginn: wer nicht vor Ort ist, ist abgezogen
create or replace function sch_abzug(p_id bigint) returns int language plpgsql security definer set search_path = public as $$
declare s schlachten; t record; n int := 0; on_ text;
begin
  select * into s from schlachten where id = p_id; if s.id is null then return 0; end if;
  on_ := ort_name(s.ort);
  for t in select x.id, x.player_id from schlacht_teilnehmer x where x.schlacht_id = p_id and x.typ = 'spieler' and x.player_id is not null and x.modus in ('offen', 'hinterhalt') and x.abgezogen is null loop
    continue when sch_vor_ort(t.player_id, s.ort);
    update schlacht_teilnehmer set abgezogen = now() where id = t.id;
    perform ansehen_add(t.player_id, -2, 'Vor der Schlacht um ' || on_ || ' abgezogen');
    perform hinweis_neu(t.player_id, 'info', 'Nicht dabei in ' || on_,
      'Als der Kampf um ' || on_ || ' begann, warst du nicht dort. Du zählst nicht mit – und wer auf dich gezählt hatte, redet darüber.', jsonb_build_object('schlacht', p_id, 'abzug', true));
    n := n + 1;
  end loop;
  return n;
end $$;''')

patch('schlachten_pruefen(boolean)', [
  ("  update schlachten set status = 'kampf' where status = 'vorbereitung' and prep_bis <= now();",
   "  perform sch_abzug(sx.id) from schlachten sx where sx.status = 'vorbereitung' and sx.prep_bis <= now();\n"
   "  update schlachten set status = 'kampf' where status = 'vorbereitung' and prep_bis <= now();"),
])
patch('sch_staerke(bigint,text)', [("t.modus <> 'geheim' and t.modus <> 'dorf'", "t.modus <> 'geheim' and t.modus <> 'dorf' and t.abgezogen is null")])
patch('sch_seite(bigint,uuid)', [("where schlacht_id = p_id and player_id = p_uid)", "where schlacht_id = p_id and player_id = p_uid and abgezogen is null)")])
patch('sch_aufloesen(bigint)', [("t.typ = 'spieler' and (t.ankunft is null", "t.typ = 'spieler' and t.abgezogen is null and (t.ankunft is null")])
patch('sch_aufloesen_wenn(bigint)', [("typ = 'spieler' and modus <> 'geheim' and (ankunft", "typ = 'spieler' and modus <> 'geheim' and abgezogen is null and (ankunft")])
patch('schlacht_dank(bigint,boolean)', [("t.player_id is not null and t.seite in ('A', 'V') order by", "t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V') order by")])
patch('krieg_held(bigint,text)', [("t.player_id is not null and sch_seite_reich", "t.player_id is not null and t.abgezogen is null and sch_seite_reich")])
patch('krieg_lohn(bigint,text,boolean)', [("t.player_id is not null and t.seite in ('A', 'V')) z", "t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V')) z")])
patch('krieg_uebersicht()', [("t.player_id is not null and t.seite in ('A', 'V')) z", "t.player_id is not null and t.abgezogen is null and t.seite in ('A', 'V')) z")])
patch('schlacht_status()', [
  ("'modus', t.modus, 'unterwegs', t.ankunft > now())",
   "'modus', t.modus, 'unterwegs', t.ankunft > now(), 'abgezogen', t.abgezogen is not null, 'vor_ort', case when t.typ = 'spieler' and t.player_id is not null and s.status in ('angekuendigt', 'vorbereitung') then sch_vor_ort(t.player_id, s.ort) end)"),
])
# Gildenauftrag annehmen ist erlaubt – mit Hinweis, dass man den Platz in der Kampfliste aufgibt
patch('gilde_mission_start(bigint,bigint[])', [
  ("      if gk_kaempft(uid) is not null then raise exception 'Du stehst in % als Kämpfer bereit. Erst nach dem Kampf kannst du mit der Gilde losziehen.', gk_kaempft(uid); end if;\n",
   "      -- Wer in einer Kampfliste steht, darf gehen; zum Kampfbeginn zählt nur, wer vor Ort ist\n"),
  ("'text', nm || ' ' || case when array_length(p_mitglieder, 1) = 1",
   "'text', coalesce('Deinen Platz in der Kampfliste von ' || gk_kaempft(sp) || ' gibst du damit auf – zum Kampfbeginn zählt nur, wer vor Ort ist. ', '') || nm || ' ' || case when array_length(p_mitglieder, 1) = 1"),
])
patch('reise_start(text)', [
  ("'daheim', ziel = heim);",
   "'daheim', ziel = heim, 'warnung', case when gk_kaempft(uid) is not null and gk_kaempft(uid) <> ort_name(ziel) then 'Du stehst in der Kampfliste von ' || gk_kaempft(uid) || '. Bist du zum Kampfbeginn nicht dort, zählst du nicht mit.' end);"),
])
# Tommi war beim Kampfbeginn in Rotklamm (08.12., 04:46) schon in Weißwacht – nach der neuen Regel abgezogen, ohne Abzug von Ansehen
A(f"update schlacht_teilnehmer set abgezogen = now() where schlacht_id = 15 and player_id = '{TOMMI}' and typ = 'spieler' and abgezogen is null;")
OUT.write_text('-- 106: Schlacht frei verlassen, es zählt wer zum Beginn da ist (erzeugt von tools/m106.py)\n' + '\n'.join(_p))
