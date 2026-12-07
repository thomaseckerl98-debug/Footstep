# Erzeugt migrations/096_takt_reparatur.sql
# Der stündliche Takt (amt_tick_all) brach seit 01.12. 21:17 UTC bei jedem Lauf ab: in sch_faktoren war „x“ mehrdeutig
# (Variable x und Spaltenalias). Dadurch standen Schlachten, Kriege, Handel, Gilde, Wahlen und Amtsaufgaben still.
# Außerdem: Teile des Takts einzeln absichern (ein Fehler reißt nicht alles mit) und Fehler protokollieren.
# Dazu: Weltkarte zeigte bei „geführt von“ den ersten Spieler im Ort statt des Dorfmeisters.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '096_takt_reparatur.sql'
_p.clear()
A = _p.append
A('''create table if not exists tick_fehler (id bigserial primary key, at timestamptz not null default now(), wo text not null, text text);
alter table tick_fehler enable row level security;
create or replace function tick_fehler_merken(p_wo text, p_text text) returns void language plpgsql security definer set search_path = public as $$
begin
  insert into tick_fehler (wo, text) values (p_wo, left(p_text, 500));
  delete from tick_fehler where at < now() - interval '30 days';
end $$;
create or replace function amt_tick_all() returns void language plpgsql security definer set search_path = public as $$
declare v record;
begin
  begin perform schlachten_pruefen(true); exception when others then perform tick_fehler_merken('schlachten_pruefen', sqlerrm); end;
  begin perform gilde_pruefen(); exception when others then perform tick_fehler_merken('gilde_pruefen', sqlerrm); end;
  begin perform amt_wahlen_pruefen(); exception when others then perform tick_fehler_merken('amt_wahlen_pruefen', sqlerrm); end;
  for v in select id from villages loop
    begin perform amt_tick(v.id); exception when others then perform tick_fehler_merken('amt_tick ' || v.id, sqlerrm); end;
  end loop;
end $$;''')
patch('sch_faktoren(bigint)', [
  ("exists (select 1 from sch_betroffen(p_id) x join profiles p on p.id = x where p.ausblick_bis > now())",
   "exists (select 1 from sch_betroffen(p_id) bt(uid) join profiles p on p.id = bt.uid where p.ausblick_bis > now())"),
])
patch('schlachten_pruefen(boolean)', [
  ("  for s in select id from schlachten where status = 'angekuendigt' and erstellt < now() - interval '48 hours' loop perform sch_start(s.id); end loop;",
   "  for s in select id from schlachten where status = 'angekuendigt' and erstellt < now() - interval '48 hours' loop begin perform sch_start(s.id); exception when others then perform tick_fehler_merken('sch_start ' || s.id, sqlerrm); end; end loop;"),
  ("  for s in select id from schlachten where status = 'kampf' loop perform sch_aufloesen_wenn(s.id); end loop;",
   "  for s in select id from schlachten where status = 'kampf' loop begin perform sch_aufloesen_wenn(s.id); exception when others then perform tick_fehler_merken('sch_aufloesen ' || s.id, sqlerrm); end; end loop;"),
  ("  perform kriege_pruefen();\n  perform reiche_tick();\n  perform handel_tick();\n  perform nebendoerfer_tick();\n  perform rang_schnappschuss();",
   "  begin perform kriege_pruefen(); exception when others then perform tick_fehler_merken('kriege_pruefen', sqlerrm); end;\n  begin perform reiche_tick(); exception when others then perform tick_fehler_merken('reiche_tick', sqlerrm); end;\n  begin perform handel_tick(); exception when others then perform tick_fehler_merken('handel_tick', sqlerrm); end;\n  begin perform nebendoerfer_tick(); exception when others then perform tick_fehler_merken('nebendoerfer_tick', sqlerrm); end;\n  begin perform rang_schnappschuss(); exception when others then perform tick_fehler_merken('rang_schnappschuss', sqlerrm); end;"),
])
patch('welt_karte()', [
  ("'fuehrung', (select case when a.meister_typ = 'spieler' then p.character_name || ' (Dorfmeister)'",
   "'fuehrung', (select case when a.meister_typ = 'spieler' then coalesce((select pm.character_name from profiles pm where pm.id = a.meister_player), 'ein Spieler') || ' (Dorfmeister)'"),
])
OUT.write_text('-- 096: Takt-Reparatur (erzeugt von tools/m096.py)\n' + '\n'.join(_p))
