# Erzeugt migrations/124_reise_umplanen.sql – Entscheidung 09.12.2026: Unterwegs ein neues Ziel wählen; Reisezeit ab der aktuellen Position
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '124_reise_umplanen.sql'
_p.clear()
_p.append(r'''-- Minuten von der aktuellen Wegposition zu einem neuen Ziel. Gehtempo aus dem laufenden Wegstück (Minuten je Kartenschritt);
-- von der Position aus geht es zum bisherigen Ziel oder zurück zum Startort, von dort auf der Straße weiter – das Kürzere zählt.
create or replace function reise_umleiten_min(p_uid uuid, p_ziel text) returns integer language plpgsql stable security definer set search_path = public as $$
declare p profiles; heim text := heim_ort(p_uid); nach welt_orte; vo welt_orte; pos jsonb; sx numeric; sy numeric; px numeric; py numeric; tc numeric; k numeric; best numeric; m numeric; a welt_orte;
begin
  select * into p from profiles where id = p_uid;
  if p.weg_bis is null or p.weg_bis <= now() then return null; end if;
  select * into nach from welt_orte where id = coalesce(p.aufenthalt, heim); select * into vo from welt_orte where id = p.weg_von;
  sx := coalesce((p.weg_pos->>'x')::numeric, vo.x); sy := coalesce((p.weg_pos->>'y')::numeric, vo.y);
  pos := reise_jetzt_pos(p_uid); px := (pos->>'x')::numeric; py := (pos->>'y')::numeric;
  tc := greatest(1, extract(epoch from (p.weg_bis - p.weg_ab)) / 60);
  k := case when sx is null or sqrt(power(nach.x - sx, 2) + power(nach.y - sy, 2)) < 1 then 0.08 else tc / sqrt(power(nach.x - sx, 2) + power(nach.y - sy, 2)) end;
  for a in select * from welt_orte w where w.id in (nach.id, vo.id, p_ziel)
           or w.id in (select w2.id from welt_orte w2 where w2.x is not null order by power(w2.x - px, 2) + power(w2.y - py, 2) limit 4) loop
    m := sqrt(power(a.x - px, 2) + power(a.y - py, 2)) * k
         + case when p_ziel = a.id then 0 when p_ziel = heim then heim_halb(reise_minuten(a.id, p_ziel)) else reise_minuten(a.id, p_ziel) end;
    if best is null or m < best then best := m; end if;
  end loop;
  return greatest(1, round(coalesce(best, tc)))::int;
end $$;

-- Aktuelle Position auf dem Weg (wie die Karte sie zeigt: gerade Linie vom Start zum Ziel)
create or replace function reise_jetzt_pos(p_uid uuid) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare p profiles; a welt_orte; b welt_orte; f numeric; sx numeric; sy numeric;
begin
  select * into p from profiles where id = p_uid;
  if p.weg_bis is null or p.weg_bis <= now() then return null; end if;
  select * into a from welt_orte where id = p.weg_von; select * into b from welt_orte where id = coalesce(p.aufenthalt, heim_ort(p_uid));
  sx := coalesce((p.weg_pos->>'x')::numeric, a.x); sy := coalesce((p.weg_pos->>'y')::numeric, a.y);
  if sx is null or b.id is null then return p.weg_pos; end if;
  f := least(1, greatest(0, extract(epoch from (now() - p.weg_ab)) / greatest(1, extract(epoch from (p.weg_bis - p.weg_ab)))));
  return jsonb_build_object('x', round(sx + (b.x - sx) * f), 'y', round(sy + (b.y - sy) * f));
end $$;

create or replace function reise_start(p_ziel text) returns json language plpgsql security definer set search_path = public as $$
declare l json; von text; heim text; ziel text; m int; uid uuid := auth.uid(); um boolean := false; pos jsonb;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  perform pruefe_frei();
  l := spieler_lage(uid); heim := l->>'heim';
  if l->>'zustand' = 'weg' then um := true;
  elsif l->>'zustand' not in ('daheim', 'ort') then raise exception 'Du bist gerade unterwegs.'; end if;
  ziel := case when p_ziel = 'heim' then heim else p_ziel end;
  if ziel is distinct from heim and not besuchbar(ziel) then raise exception 'Dorthin kannst du noch nicht reisen.'; end if;
  if um then
    -- Unterwegs umplanen: Reisezeit ab der aktuellen Position
    if ziel = l->>'nach' then return json_build_object('ok', true, 'ziel', ziel, 'ziel_name', ort_name(ziel), 'minuten', round(extract(epoch from ((l->>'bis')::timestamptz - now())) / 60), 'ankunft', l->>'bis', 'daheim', ziel = heim, 'umgeplant', false); end if;
    m := reise_umleiten_min(uid, ziel); pos := reise_jetzt_pos(uid); von := l->>'von';
    update profiles set aufenthalt = case when ziel = heim then null else ziel end, weg_von = von, weg_pos = pos, weg_ab = now(), weg_bis = now() + make_interval(mins => m) where id = uid;
  else
    von := l->>'ort';
    if ziel = von then raise exception 'Da bist du schon.'; end if;
    m := reise_minuten(von, ziel); if ziel = heim then m := heim_halb(m); end if;
    update profiles set aufenthalt = case when ziel = heim then null else ziel end, weg_von = von, weg_pos = null, weg_ab = now(), weg_bis = now() + make_interval(mins => m) where id = uid;
  end if;
  return json_build_object('ok', true, 'ziel', ziel, 'ziel_name', ort_name(ziel), 'minuten', m, 'ankunft', now() + make_interval(mins => m), 'daheim', ziel = heim, 'umgeplant', um,
    'warnung', case when gk_kaempft(uid) is not null and gk_kaempft(uid) <> ort_name(ziel) then 'Du stehst in der Kampfliste von ' || gk_kaempft(uid) || '. Bist du zum Kampfbeginn nicht dort, zählst du nicht mit.' end);
end $$;

-- Reiseziele: unterwegs ab der aktuellen Position gerechnet
create or replace function reise_ziele() returns json language plpgsql stable security definer set search_path = public as $$
declare l json; von text; heim text; weg boolean;
begin
  if auth.uid() is null then raise exception 'Nicht angemeldet'; end if;
  l := spieler_lage(auth.uid()); heim := l->>'heim'; weg := l->>'zustand' = 'weg';
  von := case when l->>'zustand' in ('daheim', 'ort') then l->>'ort' when l->>'zustand' = 'wahl' then coalesce(l->>'ort', heim) end;
  return json_build_object('zustand', l->>'zustand', 'von', von, 'von_name', ort_name(von), 'heim', heim, 'unterwegs_nach', case when weg then l->>'nach' end,
    'ziele', (select coalesce(json_agg(json_build_object('id', o.id, 'name', o.name, 'art', o.art, 'heim', o.id = heim, 'hier', o.id = von, 'aktuelles_ziel', weg and o.id = l->>'nach',
        'minuten', case when weg then reise_umleiten_min(auth.uid(), o.id) when von is null or o.id = von then null when o.id = heim then heim_halb(reise_minuten(von, o.id)) else reise_minuten(von, o.id) end)
        order by o.id = heim desc, case when weg then reise_umleiten_min(auth.uid(), o.id) when von is null then 0 else reise_minuten(von, o.id) end), '[]'::json)
      from welt_orte o where o.id = heim or besuchbar(o.id)));
end $$;''')
OUT.write_text('-- 124: Reise unterwegs umplanen (erzeugt von tools/m124.py)\n' + '\n'.join(_p))
