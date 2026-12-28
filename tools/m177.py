# Erzeugt migrations/177_lehen_statthalter_zuzug.sql
# Statthalter-Zuzug: In Lehen mit Statthalter (nicht in Tannhöhe) zieht stündlich höchstens eine Person nach,
# wenn der Ort unter der Mindestzahl seiner Stadtstufe liegt, Wohnraum frei ist, niemand hungert und die Stimmung >= 45.
# Abstand: 12 Std. zwischen zwei Zuzügen. Stadtstufe 2 braucht 40 × 0,6 = 24 Leute.
import pathlib
from m036 import A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '177_lehen_statthalter_zuzug.sql'
_p.clear()

A("""
create or replace function public.lehen_statthalter_zuzug() returns int
language plpgsql security definer set search_path = public as $$
declare o record; s siedlung; e village_eco; bew int; ziel int; req int; wr numeric; n int := 0; zog bigint;
begin
  for o in
    select w.id, w.village_id, w.herr from welt_orte w
    where w.village_id is not null and w.herr is not null
      and (w.statthalter_npc is not null or w.statthalter_spieler is not null)
      -- Tannhöhe (eigenes Heimatdorf des Herrn) bleibt in Handarbeit
      and w.village_id is distinct from (select p.dorf_id from profiles p where p.id = w.herr)
  loop
    select * into s from siedlung where village_id = o.village_id;
    if s.village_id is null or s.stufe < 1 then continue; end if;
    req := (array[20, 40, 80])[s.stufe];
    ziel := ceil(req * 0.6);
    select count(*) into bew from npcs where village_id = o.village_id and tot_at is null;
    if bew >= ziel then continue; end if;
    select * into e from village_eco where village_id = o.village_id for update;
    if e.village_id is null then continue; end if;
    if e.zuzug_at is not null and e.zuzug_at > now() - interval '12 hours' then continue; end if;
    wr := coalesce((e.rates->>'wohnraum')::numeric, 0);
    if wr - bew < 1 then continue; end if;
    if coalesce(e.hunger_h, 0) > 0 or coalesce(e.stimmung, 0) < 45 then continue; end if;
    zog := eco_zuzug(o.village_id, now());
    if zog is not null then n := n + 1; end if;
  end loop;
  return n;
end $$;

do $c$ begin perform cron.unschedule('mossheart-statthalter'); exception when others then null; end $c$;
select cron.schedule('mossheart-statthalter', '23 * * * *', 'select public.lehen_statthalter_zuzug()');
""")
OUT.write_text('\n'.join(_p) + '\n')
