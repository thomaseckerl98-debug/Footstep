-- 115: Ende der Bedenkzeit anzeigen (erzeugt von tools/m115.py)
-- Zeitpunkt lesbar: „heute 10:30“, „morgen 10:30“ oder „Do., 10:30“ (deutsche Zeit)
create or replace function zeit_lesbar(p_t timestamptz) returns text language sql stable set search_path = public as $$
  select case when (p_t at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date then 'heute '
              when (p_t at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date + 1 then 'morgen '
              else (array['So.', 'Mo.', 'Di.', 'Mi.', 'Do.', 'Fr.', 'Sa.'])[extract(dow from p_t at time zone 'Europe/Berlin')::int + 1] || ', ' end
         || to_char(p_t at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr'; $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_status()'::regprocedure);
  if position($n0$jsonb_build_object('text', case when w.huldigung_ab is not null and w.huldigung_ab > now() then 'Bedenkzeit des Rats – wieder fragen ab ' || zeit_lesbar(w.huldigung_ab) else 'Keine Bedenkzeit offen' end, 'ok', w.huldigung_ab is null or w.huldigung_ab <= now())$n0$ in d) = 0 then
    if position($o0$jsonb_build_object('text', 'Nach einer Bedenkzeit wieder fragen', 'ok', w.huldigung_ab is null or w.huldigung_ab <= now())$o0$ in d) = 0 then raise exception 'Patch lehen_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$jsonb_build_object('text', 'Nach einer Bedenkzeit wieder fragen', 'ok', w.huldigung_ab is null or w.huldigung_ab <= now())$o0$, $n0$jsonb_build_object('text', case when w.huldigung_ab is not null and w.huldigung_ab > now() then 'Bedenkzeit des Rats – wieder fragen ab ' || zeit_lesbar(w.huldigung_ab) else 'Keine Bedenkzeit offen' end, 'ok', w.huldigung_ab is null or w.huldigung_ab <= now())$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_huldigung(text)'::regprocedure);
  if position($n0$In zwei Tagen (ab ' || zeit_lesbar(now() + interval '2 days') || ') kannst du wieder fragen – aber man ist etwas abgekühlt.';$n0$ in d) = 0 then
    if position($o0$In zwei Tagen kannst du wieder fragen – aber man ist etwas abgekühlt.';$o0$ in d) = 0 then raise exception 'Patch lehen_huldigung(text): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$In zwei Tagen kannst du wieder fragen – aber man ist etwas abgekühlt.';$o0$, $n0$In zwei Tagen (ab ' || zeit_lesbar(now() + interval '2 days') || ') kannst du wieder fragen – aber man ist etwas abgekühlt.';$n0$);
  end if;
  execute d;
end $p$;
