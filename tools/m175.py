# Erzeugt migrations/175_layout_speichern_fix.sql
# Fix: Mauer (Platz 90) blockierte jedes Speichern. Ausserdem ziehen Ausbauten, Wohnplaetze, Auftraege und Extras mit um.
import pathlib
from m036 import A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '175_layout_speichern_fix.sql'
_p.clear()

A("""
create or replace function public.dorf_layout_speichern(p_layout jsonb) returns json
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); vid bigint := dv_dorf(uid); cur jsonb; n int; x jsonb; m jsonb; belegt text;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  if vid is null then raise exception 'Du hast kein Dorf.'; end if;
  if not (amt_ist_meister(uid, vid) or exists (select 1 from welt_orte o where o.village_id = vid and o.herr = uid)) then
    raise exception 'Die Plätze bestimmt nur der Dorfmeister oder der Herr des Ortes.';
  end if;
  select layout into cur from villages where id = vid for update;
  if cur is null or jsonb_typeof(p_layout) is distinct from 'array' then raise exception 'Ungültige Anordnung.'; end if;
  if (select jsonb_agg(e->>0 order by e->>0) from jsonb_array_elements(cur) e) is distinct from
     (select jsonb_agg(e->>0 order by e->>0) from jsonb_array_elements(p_layout) e) then
    raise exception 'Gebäude lassen sich hier nur umstellen, nicht hinzufügen oder entfernen.';
  end if;
  for x in select * from jsonb_array_elements(p_layout) loop
    if jsonb_array_length(x) <> 2 or jsonb_typeof(x->1) <> 'number' or (x->>1)::numeric <> trunc((x->>1)::numeric) then
      raise exception 'Ungültiger Platz in der Anordnung.';
    end if;
    -- Mauern haben Sonderplätze ab 90 und bleiben, wo sie sind
    if x->>0 in ('palisade', 'steinmauer') then
      if not cur @> jsonb_build_array(x) then raise exception 'Die Mauer lässt sich nicht umstellen.'; end if;
    elsif (x->>1)::int < 1 or (x->>1)::int > 89 then
      raise exception 'Ungültiger Platz in der Anordnung.';
    end if;
  end loop;
  select count(distinct e->>1) into n from jsonb_array_elements(p_layout) e;
  if n <> jsonb_array_length(p_layout) then raise exception 'Ein Platz ist doppelt belegt.'; end if;

  -- Wer zieht wohin? (je Gebäudeart: verlassene Plätze der Reihe nach auf neue Plätze)
  with alt as (select e->>0 t, (e->>1)::int p from jsonb_array_elements(cur) e),
       neu as (select e->>0 t, (e->>1)::int p from jsonb_array_elements(p_layout) e),
       weg as (select t, p, row_number() over (partition by t order by p) r from (select * from alt except select * from neu) a),
       hin as (select t, p, row_number() over (partition by t order by p) r from (select * from neu except select * from alt) b)
  select coalesce(jsonb_object_agg(weg.p::text, hin.p), '{}'::jsonb) into m from weg join hin using (t, r);
  if m = '{}'::jsonb then return json_build_object('ok', true, 'text', 'Es hat sich nichts geändert.'); end if;

  -- Plätze, auf denen ein Neubau geplant ist oder läuft, bleiben frei
  select b.name into belegt from village_projects pr join eco_buildings b on b.id = pr.gebaeude
   where pr.village_id = vid and pr.art = 'neu' and pr.status in ('geplant', 'im_bau')
     and pr.plot in (select value::int from jsonb_each_text(m)) limit 1;
  if belegt is not null then raise exception 'Dieser Platz ist für einen Neubau vorgemerkt (%).', belegt; end if;

  update village_projects set plot = (m->>plot::text)::int
   where village_id = vid and status in ('geplant', 'im_bau') and art = 'ausbau' and m ? plot::text;
  update npcs set home_plot = (m->>home_plot::text)::int where village_id = vid and m ? home_plot::text;
  update npc_deals set plot_id = (m->>plot_id::text)::int
   where village_id = vid and status in ('wartet_holz', 'in_arbeit') and m ? plot_id::text;
  -- zwei Schritte, damit sich beim Tauschen der Schlüssel nicht kurz doppelt
  update village_extras set plot_id = plot_id + 1000 where village_id = vid and m ? plot_id::text;
  update village_extras set plot_id = (m->>(plot_id - 1000)::text)::int where village_id = vid and plot_id >= 1000;
  update villages set layout = p_layout where id = vid;
  return json_build_object('ok', true, 'text', 'Die Anordnung ist gespeichert.');
end $$;
revoke execute on function public.dorf_layout_speichern(jsonb) from public, anon;
grant execute on function public.dorf_layout_speichern(jsonb) to authenticated;
""")

OUT.write_text('\n'.join(_p))
print('175', OUT.stat().st_size)
