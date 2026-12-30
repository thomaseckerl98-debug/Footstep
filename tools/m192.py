# Erzeugt migrations/192_namen_im_dorf.sql: neue Dörfer haben von Anfang an Leute mit Namen; wer hilft, lernt Namen kennen
import pathlib
from m036 import A, patch, parts as _p
_p.clear()
A("""
-- Gibt Bewohnern Namen, bis die Zahl für die Dorfgröße erreicht ist (npc_namen_cap); bunte Berufe zuerst
create or replace function public.npc_benennen(p_v bigint) returns integer language plpgsql security definer set search_path to 'public' as $f$
declare n int;
begin
  with frei as (
    select x.id, row_number() over (order by x.rang, x.bitte desc, random()) nr from (
      select n.id, row_number() over (partition by n.job order by random()) + (select count(*) from npcs o where o.village_id = p_v and o.tot_at is null and not o.namenlos and o.job = n.job) rang,
             exists (select 1 from tagwerk_arten a where n.job = any(a.jobs)) bitte
        from npcs n where n.village_id = p_v and n.tot_at is null and n.namenlos) x)
  update npcs set namenlos = false where id in (select id from frei where nr <= npc_namen_cap(p_v) - (select count(*) from npcs where village_id = p_v and tot_at is null and not namenlos));
  get diagnostics n = row_count; return n;
end $f$;
revoke execute on function public.npc_benennen(bigint) from public, anon, authenticated;
""")
patch('on_village_created()', [("  perform assign_start_residents(new.id);\n", "  perform assign_start_residents(new.id);\n  perform npc_benennen(new.id);\n")])
patch('tagwerk_fertig(bigint, boolean)', [("  if p_erfolg and random() < 0.08 then\n",
"""  -- Wer geholfen bekommt, stellt sich vor (höchstens zwei über der üblichen Zahl)
  if p_erfolg and n.namenlos and n.village_id = vid and (select count(*) from npcs x where x.village_id = vid and x.tot_at is null and not x.namenlos) < npc_namen_cap(vid) + 2 then
    update npcs set namenlos = false where id = n.id;
    extra := trim(extra || ' „Ich bin übrigens ' || n.name || '.“ Ab jetzt könnt ihr miteinander reden.');
  end if;
  if p_erfolg and random() < 0.08 then
""")])
A("select npc_benennen(id) from public.villages;\n")
(pathlib.Path(__file__).resolve().parent.parent/'migrations'/'192_namen_im_dorf.sql').write_text('-- Namen im neuen Dorf\n'+'\n'.join(_p))
