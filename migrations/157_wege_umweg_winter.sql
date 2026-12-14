
alter table public.welt_wege add column if not exists umweg numeric;

create or replace function public.weg_kosten(w welt_wege)
 returns double precision language sql stable security definer set search_path to 'public' as $function$
  select case w.typ when 'faehre' then w.laenge * 0.55 * coalesce(least(w.umweg, 6) / 1.37, 1) + 400
    else w.laenge * 1.05
      * case w.typ when 'stein' then 0.72 when 'haupt' then 0.80 + 0.08 * (1 - g) when 'land' then 0.86 + 0.06 * (1 - g) when 'pfad' then 0.9 else 1.0 end
      * coalesce(least(w.umweg, 6) / case w.typ when 'stein' then 1.07 when 'haupt' then 1.05 when 'land' then 1.25 when 'pfad' then 1.4 else 1.3 end, 1)
      * case when jahreszeit() = 'winter' then case w.typ when 'pfad' then 1.15 when 'land' then 1.05 when 'kandidat' then 1.15 else 1 end else 1 end
    end
  from (select weg_guete(w.a, w.b) g) z $function$;

create or replace function public.wege_umweg_melden(p jsonb) returns integer language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null or jsonb_typeof(p) <> 'array' or jsonb_array_length(p) > 400 then return 0; end if;
  update welt_wege w set umweg = round(least(6, greatest(1, (x->>'umweg')::numeric)), 3)
    from jsonb_array_elements(p) x
    where w.a = least(x->>'a', x->>'b') and w.b = greatest(x->>'a', x->>'b') and w.typ = x->>'typ'
      and (x->>'umweg') ~ '^[0-9.]+$' and (w.umweg is null or abs(w.umweg - (x->>'umweg')::numeric) > 0.02);
  get diagnostics n = row_count;
  if n > 0 then perform wege_berechnen(); end if;
  return n;
end $$;
grant execute on function public.wege_umweg_melden(jsonb) to authenticated;

update public.welt_wege w set umweg = v.u from (values
('brandenstein', 'v183', 'stein', 1.023),
('goldacker', 'moosherz', 'stein', 1.002),
('eisgrund', 'weisswacht', 'stein', 1.11),
('brandenstein', 'kammwacht', 'stein', 1.006),
('moosherz', 'morgenstern', 'stein', 1.029),
('furtenau', 'hollerbrueck', 'stein', 1.015),
('eisgrund', 'rabenfels', 'stein', 1.231),
('butterau', 'moosherz', 'stein', 1.174),
('moosherz', 'reusenwinkel', 'stein', 1.013),
('furtenau', 'wolfsheim', 'stein', 1.003),
('furtenau', 'moosherz', 'stein', 1.042),
('hirtenrast', 'salzwacht', 'stein', 1.14),
('eisgrund', 'furtenau', 'stein', 1.175),
('rabenfels', 'salzwacht', 'stein', 1.026),
('furtenau', 'kammwacht', 'haupt', 1.028),
('ginsterhof', 'v10', 'land', 1.01),
('kalkgrube', 'v2', 'land', 1.006),
('unkenpfuhl', 'wacholderhof', 'land', 1.081),
('binsenhain', 'kraehenstieg', 'land', 2.179),
('ginsterhof', 'wacholderhof', 'land', 1.037),
('moorhain', 'unkenpfuhl', 'land', 1.01),
('kraehenstieg', 'unkenpfuhl', 'land', 1.01),
('butterau', 'hirtenrast', 'land', 1.024),
('hollerbrueck', 'v3', 'land', 1.496),
('morgenstern', 'v10', 'land', 1.042),
('birkenrode', 'foehrenbach', 'land', 1.031),
('rabenfels', 'wolfsheim', 'land', 1.315),
('foehrenbach', 'v71', 'land', 1.026),
('v2', 'v4', 'land', 1.099),
('kammwacht', 'traubenhang', 'land', 1.149),
('birkenrode', 'rabenfels', 'land', 1.65),
('goldacker', 'hollerbrueck', 'land', 1.03),
('hirtenrast', 'tangfurt', 'land', 1.066),
('russgrund', 'v44', 'land', 1.553),
('ginsterhof', 'hollerbrueck', 'land', 1.029),
('v3', 'v4', 'land', 1.095),
('kammwacht', 'russgrund', 'land', 1.044),
('kalkgrube', 'v44', 'land', 1.325),
('kalkgrube', 'lauterquell', 'land', 2.851),
('v2', 'weisswacht', 'land', 1.075),
('binsenhain', 'traubenhang', 'land', 1.223),
('hexenkate', 'kraehenstieg', 'pfad', 1.119),
('erlenbruch', 'v4', 'pfad', 1.106),
('erzklamm', 'v4', 'pfad', 1.115),
('hollerbrueck', 'kreuzweg', 'pfad', 1.164),
('muehle', 'v3', 'pfad', 1.216),
('alte_mine', 'birkenrode', 'pfad', 2.592),
('steg', 'v2', 'pfad', 1.194),
('eisgrund', 'steinbruch', 'pfad', 1.171),
('butterau', 'ruine_hang', 'pfad', 2.255),
('furtenau', 'wrack', 'pfad', 1.035),
('lauterquell', 'weisser_pass', 'pfad', 1.014),
('beerenhang', 'v44', 'pfad', 1.431),
('ostkammpass', 'v44', 'pfad', 1.016),
('einsiedelei', 'v44', 'pfad', 1.059),
('butterau', 'hohlweg', 'pfad', 1.263),
('steinkreis', 'v2', 'pfad', 1.23),
('kapelle', 'russgrund', 'pfad', 1.42),
('huegelgrab', 'wolfsheim', 'pfad', 1.076),
('foehrenbach', 'pilzlichtung', 'pfad', 1.096),
('hochalm', 'kalkgrube', 'pfad', 1.121),
('felsueberhang', 'v183', 'pfad', 1.061),
('hohler_baum', 'salzwacht', 'pfad', 1.042),
('furtenau', 'grenzstein', 'pfad', 1.169),
('binsenhain', 'wachtturm', 'pfad', 1.196),
('adelheidsburg', 'lauterquell', 'pfad', 5.338),
('koehlerei', 'v183', 'pfad', 1.028),
('moewenkap', 'v71', 'faehre', 1.912),
('faehrhaus', 'reusenwinkel', 'faehre', 1.225),
('reusenwinkel', 'tangfurt', 'faehre', 1.275),
('moewenkap', 'salzwacht', 'faehre', 1.52),
('leuchtturm', 'salzwacht', 'faehre', 1.449),
('faehrhaus', 'moosherz', 'faehre', 1.2),
('russgrund', 'v3', 'faehre', 1.067),
('leuchtturm', 'tangfurt', 'faehre', 1.342)
) v(a, b, typ, u) where w.a = v.a and w.b = v.b and w.typ = v.typ;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.wege_berechnen()'::regprocedure);
  if position($n0$jz text := jahreszeit(); winter boolean := jahreszeit() = 'winter'; sperr jsonb; qf float8 := case when jahreszeit() = 'winter' then 1.725 else 1.5 end;$n0$ in d) = 0 then
    if position($o0$jz text := jahreszeit(); winter boolean := jahreszeit() = 'winter'; sperr jsonb;$o0$ in d) = 0 then raise exception 'Patch wege_berechnen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$jz text := jahreszeit(); winter boolean := jahreszeit() = 'winter'; sperr jsonb;$o0$, $n0$jz text := jahreszeit(); winter boolean := jahreszeit() = 'winter'; sperr jsonb; qf float8 := case when jahreszeit() = 'winter' then 1.725 else 1.5 end;$n0$);
  end if;
  if position($n1$d[(i - 1) * n + j] := v * qf;$n1$ in d) = 0 then
    if position($o1$d[(i - 1) * n + j] := v * 1.5;$o1$ in d) = 0 then raise exception 'Patch wege_berechnen(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$d[(i - 1) * n + j] := v * 1.5;$o1$, $n1$d[(i - 1) * n + j] := v * qf;$n1$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$'neu', w.herkunft = 'nutzung', 'friert', w.friert, 'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg)),$n0$ in d) = 0 then
    if position($o0$'neu', w.herkunft = 'nutzung', 'friert', w.friert)),$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'neu', w.herkunft = 'nutzung', 'friert', w.friert)),$o0$, $n0$'neu', w.herkunft = 'nutzung', 'friert', w.friert, 'k', round(weg_kosten(w)::numeric, 1), 'umweg', w.umweg)),$n0$);
  end if;
  execute d;
end $p$;

select wege_berechnen();