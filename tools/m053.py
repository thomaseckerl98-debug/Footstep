# Erzeugt migrations/053_zielorte_rangliste.sql
# 1) Quest-Ziele ohne festen Ort liegen jetzt auf passendem Land: Berge, Wald, Moor, offenes Land oder am Wasser
#    (Punkte aus dem Gelände der Karte vorberechnet, tools/../gen/gegend.mjs). Schnee-Quests gehen ins verschneite Gebirge im Norden.
# 2) Rangliste mit allen Orten – Dörfer, Burgen, Klöster, Städte.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '053_zielorte_rangliste.sql'
_p.clear(); A = _p.append
A(r"""
create table if not exists public.welt_gegend (id serial primary key, art text not null, x int not null, y int not null, schnee boolean not null default false, name text);
alter table public.welt_gegend enable row level security;
do $c$ begin if not exists (select 1 from pg_policies where tablename = 'welt_gegend' and policyname = 'welt_gegend_lesen') then create policy welt_gegend_lesen on public.welt_gegend for select to authenticated using (true); end if; end $c$;
""")
_g = (pathlib.Path(__file__).resolve().parent.parent / 'tools' / 'gegend_punkte.sql').read_text().strip().rstrip(';')
_g = _g.replace('insert into public.welt_gegend (art, x, y, schnee, name) values', 'insert into public.welt_gegend (art, x, y, schnee, name) select * from (values', 1)
A(_g + ') v(art, x, y, schnee, name) where not exists (select 1 from public.welt_gegend);')
A(r"""
-- Welche Gegend sucht eine Quest? Festgelegt (def.gegend) oder die häufigste Gegend ihrer Szenen.
create or replace function public.q_art(p_run bigint) returns text language sql stable security definer set search_path = public as $$
  select coalesce(t.def->>'gegend', (
    select o from (select case s->>'ort' when 'wald' then 'wald' when 'feuer' then 'wald' when 'feld' then 'offen' when 'ruine' then 'offen'
                     when 'berg' then 'berg' when 'hoehle' then 'berg' when 'stollen' then 'berg' when 'mine' then 'berg' when 'pass' then 'berg'
                     when 'fluss' then 'wasser' when 'see' then 'wasser' when 'moor' then 'moor' end o
                   from jsonb_each(coalesce(t.def->'szenen', '{}'::jsonb)) e(k, s)) q
    where o is not null group by o order by count(*) desc, o limit 1), 'wald')
  from quest_runs r join quest_templates t on t.id = r.quest_id where r.id = p_run;
$$;
-- Zielpunkt einer Quest ohne festen Ort: ein passender Landpunkt in sinnvoller Entfernung, fest je Lauf
create or replace function public.q_ziel(p_run bigint, p_ax numeric, p_ay numeric) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare art text := q_art(p_run); seed numeric := ((p_run * 2654435761) % 10007) / 10007.0; schnee boolean; n int; z record;
begin
  schnee := art = 'berg' and exists (select 1 from quest_runs r join quest_templates t on t.id = r.quest_id where r.id = p_run and (t.titel ~* 'wei(ß|ss)|schnee|eis' or t.def::text ~* 'schnee'));
  select count(*) into n from welt_gegend g where g.art = q_ziel.art and (not schnee or g.schnee) and sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) between 300 and 1900;
  if n = 0 then schnee := false; select count(*) into n from welt_gegend g where g.art = q_ziel.art and sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) between 300 and 1900; end if;
  if n > 0 then
    select g.x, g.y into z from welt_gegend g where g.art = q_ziel.art and (not schnee or g.schnee) and sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) between 300 and 1900
      order by sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) offset floor(seed * least(8, n))::int limit 1;
  else
    select g.x, g.y into z from welt_gegend g where g.art = q_ziel.art order by sqrt(power(g.x - p_ax, 2) + power(g.y - p_ay, 2)) limit 1;
  end if;
  if z.x is null then return null; end if;
  return jsonb_build_object('x', z.x, 'y', z.y);
end $$;
-- Position nach d Gehminuten: geradewegs auf das Ziel zu, dort bleibt man
create or replace function public.q_pos(p_run bigint, p_d numeric) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare r quest_runs; a welt_orte; b welt_orte; u numeric; zz text; t jsonb; dist numeric;
begin
  select * into r from quest_runs where id = p_run;
  select * into a from welt_orte where id = coalesce(r.flags->>'start_ort', heim_ort(r.player_id));
  if a.id is null then return null; end if;
  zz := (select tp.def->>'ziel' from quest_templates tp where tp.id = r.quest_id);
  select * into b from welt_orte where id = zz;
  if b.id is not null then
    u := least(1, p_d / greatest(1, reise_minuten(a.id, b.id)));
    return jsonb_build_object('x', round(a.x + (b.x - a.x) * u), 'y', round(a.y + (b.y - a.y) * u));
  end if;
  t := q_ziel(p_run, a.x, a.y);
  if t is null then return jsonb_build_object('x', a.x, 'y', a.y); end if;
  dist := greatest(1, sqrt(power((t->>'x')::numeric - a.x, 2) + power((t->>'y')::numeric - a.y, 2)));
  u := least(1, p_d / (dist * 240 / 4000.0));
  return jsonb_build_object('x', round(a.x + ((t->>'x')::numeric - a.x) * u), 'y', round(a.y + ((t->>'y')::numeric - a.y) * u));
end $$;

-- Rangliste: alle Orte
create or replace function public.dorf_rangliste() returns json language sql stable security definer set search_path = public as $$
  with rs as (select id, greatest(dorf_staerke(id), 0.1) s from welt_orte),
       ex as (select a.id, coalesce(sum(power(a.s, 1.5) / (power(a.s, 1.5) + power(b.s, 1.5))), 0) / greatest(1, (select count(*) - 1 from rs)) e
              from rs a left join rs b on b.id <> a.id group by a.id),
       y as (select o.id, o.name, o.art, r.name reich, r.farbe, ex.e,
                    (select string_agg(pp.character_name, ', ') from profiles pp where o.village_id is not null and pp.id in (select dorf_spieler(o.village_id))) spieler,
                    (select character_name from profiles where id = o.herr) herr,
                    row_number() over (order by ex.e desc, o.id) rang,
                    case when ex.e >= 0.85 then 6 when ex.e >= 0.68 then 5 when ex.e >= 0.5 then 4 when ex.e >= 0.33 then 3 when ex.e >= 0.16 then 2 else 1 end stufe
             from ex join welt_orte o on o.id = ex.id left join welt_reiche r on r.id = o.reich)
  select coalesce(json_agg(json_build_object('rang', rang, 'id', id, 'name', name, 'art', art, 'reich', reich, 'farbe', farbe, 'ich', id = heim_ort(auth.uid()),
      'spieler', spieler, 'herr', herr, 'stufe', stufe, 'staerke', case stufe when 6 then 'Gefürchtet' when 5 then 'Mächtig' when 4 then 'Stark' when 3 then 'Wehrhaft' when 2 then 'Verwundbar' else 'Schwach' end)
      order by rang), '[]'::json) from y;
$$;
revoke execute on function public.q_art(bigint), public.q_ziel(bigint, numeric, numeric) from public, anon, authenticated;
""")
OUT.write_text('-- 053: sinnvolle Quest-Ziele auf Land, Rangliste mit allen Orten (erzeugt von tools/m053.py)\n' + '\n'.join(_p))
print(OUT, OUT.stat().st_size)
