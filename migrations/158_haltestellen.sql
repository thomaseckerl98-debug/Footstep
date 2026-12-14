alter table public.welt_wege add column if not exists halte jsonb;
update public.welt_wege w set halte = v.h::jsonb from (values
('brandenstein', 'v183', 'stein', '[]'),
('goldacker', 'moosherz', 'stein', '[]'),
('eisgrund', 'weisswacht', 'stein', '[]'),
('brandenstein', 'kammwacht', 'stein', '[]'),
('moosherz', 'morgenstern', 'stein', '[]'),
('furtenau', 'hollerbrueck', 'stein', '[]'),
('eisgrund', 'rabenfels', 'stein', '[]'),
('butterau', 'moosherz', 'stein', '[]'),
('moosherz', 'reusenwinkel', 'stein', '[]'),
('furtenau', 'wolfsheim', 'stein', '[]'),
('furtenau', 'moosherz', 'stein', '[{"ort": "wrack", "t": 0.286}]'),
('hirtenrast', 'salzwacht', 'stein', '[]'),
('eisgrund', 'furtenau', 'stein', '[{"ort": "wolfsheim", "t": 0.396}]'),
('rabenfels', 'salzwacht', 'stein', '[]'),
('furtenau', 'kammwacht', 'haupt', '[{"ort": "v3", "t": 0.321}, {"ort": "russgrund", "t": 0.648}]'),
('ginsterhof', 'v10', 'land', '[]'),
('kalkgrube', 'v2', 'land', '[]'),
('unkenpfuhl', 'wacholderhof', 'land', '[]'),
('binsenhain', 'kraehenstieg', 'land', '[]'),
('ginsterhof', 'wacholderhof', 'land', '[]'),
('moorhain', 'unkenpfuhl', 'land', '[]'),
('kraehenstieg', 'unkenpfuhl', 'land', '[]'),
('butterau', 'hirtenrast', 'land', '[]'),
('hollerbrueck', 'v3', 'land', '[{"ort": "muehle", "t": 0.579}]'),
('morgenstern', 'v10', 'land', '[]'),
('birkenrode', 'foehrenbach', 'land', '[]'),
('rabenfels', 'wolfsheim', 'land', '[]'),
('foehrenbach', 'v71', 'land', '[]'),
('v2', 'v4', 'land', '[]'),
('kammwacht', 'traubenhang', 'land', '[]'),
('birkenrode', 'rabenfels', 'land', '[]'),
('goldacker', 'hollerbrueck', 'land', '[]'),
('hirtenrast', 'tangfurt', 'land', '[]'),
('russgrund', 'v44', 'land', '[]'),
('ginsterhof', 'hollerbrueck', 'land', '[]'),
('v3', 'v4', 'land', '[]'),
('kammwacht', 'russgrund', 'land', '[]'),
('kalkgrube', 'v44', 'land', '[]'),
('kalkgrube', 'lauterquell', 'land', '[]'),
('v2', 'weisswacht', 'land', '[]'),
('binsenhain', 'traubenhang', 'land', '[]'),
('hexenkate', 'kraehenstieg', 'pfad', '[]'),
('erlenbruch', 'v4', 'pfad', '[]'),
('erzklamm', 'v4', 'pfad', '[]'),
('hollerbrueck', 'kreuzweg', 'pfad', '[]'),
('muehle', 'v3', 'pfad', '[]'),
('alte_mine', 'birkenrode', 'pfad', '[]'),
('steg', 'v2', 'pfad', '[]'),
('eisgrund', 'steinbruch', 'pfad', '[]'),
('butterau', 'ruine_hang', 'pfad', '[]'),
('furtenau', 'wrack', 'pfad', '[]'),
('lauterquell', 'weisser_pass', 'pfad', '[]'),
('beerenhang', 'v44', 'pfad', '[]'),
('ostkammpass', 'v44', 'pfad', '[]'),
('einsiedelei', 'v44', 'pfad', '[]'),
('butterau', 'hohlweg', 'pfad', '[]'),
('steinkreis', 'v2', 'pfad', '[]'),
('kapelle', 'russgrund', 'pfad', '[]'),
('huegelgrab', 'wolfsheim', 'pfad', '[]'),
('foehrenbach', 'pilzlichtung', 'pfad', '[]'),
('hochalm', 'kalkgrube', 'pfad', '[]'),
('felsueberhang', 'v183', 'pfad', '[]'),
('hohler_baum', 'salzwacht', 'pfad', '[]'),
('furtenau', 'grenzstein', 'pfad', '[]'),
('binsenhain', 'wachtturm', 'pfad', '[]'),
('adelheidsburg', 'lauterquell', 'pfad', '[{"ort": "kalkgrube", "t": 0.278}]'),
('koehlerei', 'v183', 'pfad', '[]'),
('moewenkap', 'v71', 'faehre', '[]'),
('faehrhaus', 'reusenwinkel', 'faehre', '[]'),
('reusenwinkel', 'tangfurt', 'faehre', '[]'),
('moewenkap', 'salzwacht', 'faehre', '[]'),
('leuchtturm', 'salzwacht', 'faehre', '[]'),
('faehrhaus', 'moosherz', 'faehre', '[]'),
('russgrund', 'v3', 'faehre', '[]'),
('leuchtturm', 'tangfurt', 'faehre', '[]')
) v(a, b, typ, h) where w.a = v.a and w.b = v.b and w.typ = v.typ;

create or replace function public.wege_umweg_melden(p jsonb) returns integer language plpgsql security definer set search_path = public as $$
declare n int; x jsonb; h jsonb; dreh boolean;
begin
  if auth.uid() is null or jsonb_typeof(p) <> 'array' or jsonb_array_length(p) > 400 then return 0; end if;
  n := 0;
  for x in select * from jsonb_array_elements(p) loop
    continue when (x->>'umweg') !~ '^[0-9.]+$';
    dreh := (x->>'a') > (x->>'b');
    h := coalesce((select jsonb_agg(jsonb_build_object('ort', e->>'ort', 't', round(case when dreh then 1 - (e->>'t')::numeric else (e->>'t')::numeric end, 3)) order by case when dreh then 1 - (e->>'t')::numeric else (e->>'t')::numeric end)
      from jsonb_array_elements(case when jsonb_typeof(x->'halte') = 'array' then x->'halte' else '[]' end) e
      where (e->>'t') ~ '^[0-9.]+$' and exists (select 1 from welt_orte o where o.id = e->>'ort')), '[]');
    update welt_wege w set umweg = round(least(6, greatest(1, (x->>'umweg')::numeric)), 3), halte = h
      where w.a = least(x->>'a', x->>'b') and w.b = greatest(x->>'a', x->>'b') and w.typ = x->>'typ'
        and (w.umweg is null or abs(w.umweg - (x->>'umweg')::numeric) > 0.02
             or coalesce((select jsonb_agg(e->>'ort') from jsonb_array_elements(w.halte) e), '[]') <> coalesce((select jsonb_agg(e->>'ort') from jsonb_array_elements(h) e), '[]'));
    if found then n := n + 1; end if;
  end loop;
  if n > 0 then perform wege_berechnen(); end if;
  return n;
end $$;
grant execute on function public.wege_umweg_melden(jsonb) to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.wege_berechnen()'::regprocedure);
  if position($n0$    if w.c < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.c; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;
  -- Haltestellen: Teilstrecken zwischen den Orten, durch die eine Straße führt (anteilig)
  for w in select ww.a, ww.b, weg_kosten(ww) c, ww.halte from welt_wege ww where ww.typ <> 'kandidat' and jsonb_typeof(ww.halte) = 'array' and jsonb_array_length(ww.halte) > 0 and not (winter and ww.friert) loop
    declare st record; vort text := w.a; vt float8 := 0;
    begin
      for st in select e->>'ort' ort, (e->>'t')::float8 t from jsonb_array_elements(w.halte) e union all select w.b, 1.0 order by 2 loop
        ii := (idx->>vort)::int; jj := (idx->>st.ort)::int;
        if ii is not null and jj is not null and ii <> jj then
          v := w.c * greatest(0, st.t - vt);
          if v < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := v; nx[(ii - 1) * n + jj] := jj; end if;
          if v < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := v; nx[(jj - 1) * n + ii] := ii; end if;
        end if;
        vort := st.ort; vt := st.t;
      end loop;
    end;
  end loop;$n0$ in d) = 0 then
    if position($o0$    if w.c < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.c; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;$o0$ in d) = 0 then raise exception 'Patch wege_berechnen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if w.c < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.c; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;$o0$, $n0$    if w.c < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := w.c; nx[(jj - 1) * n + ii] := ii; end if;
  end loop;
  -- Haltestellen: Teilstrecken zwischen den Orten, durch die eine Straße führt (anteilig)
  for w in select ww.a, ww.b, weg_kosten(ww) c, ww.halte from welt_wege ww where ww.typ <> 'kandidat' and jsonb_typeof(ww.halte) = 'array' and jsonb_array_length(ww.halte) > 0 and not (winter and ww.friert) loop
    declare st record; vort text := w.a; vt float8 := 0;
    begin
      for st in select e->>'ort' ort, (e->>'t')::float8 t from jsonb_array_elements(w.halte) e union all select w.b, 1.0 order by 2 loop
        ii := (idx->>vort)::int; jj := (idx->>st.ort)::int;
        if ii is not null and jj is not null and ii <> jj then
          v := w.c * greatest(0, st.t - vt);
          if v < d[(ii - 1) * n + jj] then d[(ii - 1) * n + jj] := v; nx[(ii - 1) * n + jj] := jj; end if;
          if v < d[(jj - 1) * n + ii] then d[(jj - 1) * n + ii] := v; nx[(jj - 1) * n + ii] := ii; end if;
        end if;
        vort := st.ort; vt := st.t;
      end loop;
    end;
  end loop;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg, 'halte', w.halte)),$n0$ in d) = 0 then
    if position($o0$'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg)),$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg)),$o0$, $n0$'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg, 'halte', w.halte)),$n0$);
  end if;
  execute d;
end $p$;

select wege_berechnen();