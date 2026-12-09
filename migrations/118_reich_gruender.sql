-- 118: Gründer-Helfer (erzeugt von tools/m118.py)
create or replace function mein_gegruendetes_reich() returns text language sql stable security definer set search_path = public as $$ select reich_meins_gegruendet(auth.uid()); $$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reiche_status()'::regprocedure);
  if position($n0$        'macht', reich_macht(w.id), 'mein', w.id = meins, 'ich_gruender', w.gruender is not null and w.gruender = uid,$n0$ in d) = 0 then
    if position($o0$        'macht', reich_macht(w.id), 'mein', w.id = meins,$o0$ in d) = 0 then raise exception 'Patch reiche_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$        'macht', reich_macht(w.id), 'mein', w.id = meins,$o0$, $n0$        'macht', reich_macht(w.id), 'mein', w.id = meins, 'ich_gruender', w.gruender is not null and w.gruender = uid,$n0$);
  end if;
  execute d;
end $p$;
