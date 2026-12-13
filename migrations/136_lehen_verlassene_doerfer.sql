-- 136: Verlassene Spielerdörfer (kein Spieler lebt dort, kein Dorfmeister) lassen sich wie KI-Dörfer als Lehen gewinnen
create or replace function public.dorf_verlassen(p_v bigint) returns boolean language sql stable security definer set search_path = public as $$
  select p_v is not null and not exists (select 1 from dorf_spieler(p_v))
     and not exists (select 1 from dorf_amt where village_id = p_v and meister_player is not null) $$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.lehen_info(text)'::regprocedure);
  if position('dorf_verlassen(o.village_id)' in d) = 0 then
    if position($o$if o.art not in ('dorf') or o.village_id is not null or o.herr is not null then$o$ in d) = 0 then raise exception 'Patch lehen_info: Ziel fehlt'; end if;
    d := replace(d, $o$if o.art not in ('dorf') or o.village_id is not null or o.herr is not null then$o$,
                    $n$if o.art not in ('dorf') or (o.village_id is not null and not dorf_verlassen(o.village_id)) or o.herr is not null then$n$);
  end if;
  execute d;
end $p$;
