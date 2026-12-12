-- 135: Treue zu einem befreundeten Reich wiegt beim Abwerben nur noch −15 (statt −30); fremde Reiche bleiben −35
do $p$ declare d text; begin
  d := pg_get_functiondef('public.reich_abwaegung(text,text,uuid)'::regprocedure);
  if position($n$then -15 else -35 end$n$ in d) = 0 then
    if position($o$'pp', case when reich_bez(o.reich, p_reich, 'buendnis') then -30 else -35 end$o$ in d) = 0 then raise exception 'Patch reich_abwaegung: Ziel fehlt'; end if;
    d := replace(d, $o$'pp', case when reich_bez(o.reich, p_reich, 'buendnis') then -30 else -35 end$o$, $n$'pp', case when reich_bez(o.reich, p_reich, 'buendnis') then -15 else -35 end$n$);
  end if;
  execute d;
end $p$;
