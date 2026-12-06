# Erzeugt migrations/089_einmalig_tutorial.sql
# 1) Geschichten gibt es nur einmal: erlebte verschwinden aus den Listen, ein zweiter Start wird abgelehnt.
# 2) Einführung: welche Spielteile ein Spieler schon gelernt hat (geräteübergreifend).
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '089_einmalig_tutorial.sql'
_p.clear()
A = _p.append
patch('quest_list()', [
  ("       where t.art = 'haupt' and t.fundort is null and",
   "       where t.art = 'haupt' and t.fundort is null and not exists (select 1 from quest_runs q0 where q0.player_id = uid and q0.quest_id = t.id and q0.status = 'fertig') and"),
])
patch('ort_besuch(text)', [
  ("from quest_templates t where t.art = 'haupt' and q_welt_ok(t.voraussetzung) and (t.fundort = o.id",
   "from quest_templates t where t.art = 'haupt' and q_welt_ok(t.voraussetzung) and not exists (select 1 from quest_runs q0 where q0.player_id = uid and q0.quest_id = t.id and q0.status = 'fertig') and (t.fundort = o.id"),
])
patch('quest_start(text,bigint[])', [
  ("  if exists (select 1 from quest_runs where player_id = auth.uid() and status = 'laeuft' and not q_nebenbei(quest_id)) then raise exception 'Du bist schon unterwegs'; end if;",
   "  if exists (select 1 from quest_runs where player_id = auth.uid() and status = 'laeuft' and not q_nebenbei(quest_id)) then raise exception 'Du bist schon unterwegs'; end if;\n"
   "  if exists (select 1 from quest_runs where player_id = auth.uid() and quest_id = p_quest and status = 'fertig') then raise exception 'Diese Geschichte hast du schon erlebt.'; end if;"),
])
A(r'''
alter table public.profiles add column if not exists gelernt text[] not null default '{}';
alter table public.profiles add column if not exists einfuehrung_gefragt boolean not null default false;

create or replace function public.einfuehrung_status() returns json language sql stable security definer set search_path = public as $$
  select json_build_object('gelernt', coalesce(gelernt, '{}'), 'gefragt', einfuehrung_gefragt) from profiles where id = auth.uid();
$$;
create or replace function public.einfuehrung_gelernt(p_id text, p_ja boolean default true) returns json language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Nicht angemeldet'; end if;
  if coalesce(p_id, '') !~ '^[a-z_]{2,30}$' then raise exception 'Unbekannter Teil'; end if;
  update profiles set gelernt = case when p_ja then (select array_agg(distinct x) from unnest(gelernt || p_id) x) else array_remove(gelernt, p_id) end, einfuehrung_gefragt = true where id = auth.uid();
  return einfuehrung_status();
end $$;
create or replace function public.einfuehrung_gefragt() returns void language sql security definer set search_path = public as $$
  update profiles set einfuehrung_gefragt = true where id = auth.uid();
$$;
revoke all on function public.einfuehrung_status(), public.einfuehrung_gelernt(text, boolean), public.einfuehrung_gefragt() from anon;
grant execute on function public.einfuehrung_status(), public.einfuehrung_gelernt(text, boolean), public.einfuehrung_gefragt() to authenticated;
''')
OUT.write_text('-- 089: Geschichten nur einmal, Einführung (erzeugt von tools/m089.py)\n' + '\n'.join(_p))
