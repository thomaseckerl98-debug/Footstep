-- 181: Bevölkerungszähler pro Dorf (Schritt 1 des Umbaus „Zähler pro Dorf“)
-- Benannte NPCs bleiben Zeilen in npcs. Unbenannte Bewohner werden künftig als Masse gezählt (dorf_bevoelkerung.masse),
-- damit das Dorf in die Hunderte oder Tausende wachsen kann, ohne je eine Datenbankzeile pro Person zu brauchen.
-- In diesem Schritt ist die Masse überall 0, das Verhalten bleibt gleich. Einwohner = Zeilen + Masse + Familien.
create table if not exists public.dorf_bevoelkerung (
  village_id bigint primary key references public.villages(id) on delete cascade,
  masse numeric not null default 0 check (masse >= 0)
);
alter table public.dorf_bevoelkerung enable row level security;

insert into public.dorf_bevoelkerung (village_id)
  select id from public.villages on conflict (village_id) do nothing;

create or replace function public.einwohner_gesamt(p_v bigint) returns integer language sql stable security definer set search_path = public as $$
  select round(z.n + z.m + least(z.n + z.m, z.w) * (familie_je_bett(p_v) - 1))::int
  from (select (select count(*) from npcs where village_id = p_v and tot_at is null)::numeric n,
               coalesce((select masse from dorf_bevoelkerung where village_id = p_v), 0) m,
               coalesce((select (rates->>'wohnraum')::numeric from village_eco where village_id = p_v), 0) w) z $$;
