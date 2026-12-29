-- Gästeliste: nur Leute, die man wirklich einladen kann (nicht namenlos, nicht reserviert)
-- und die einziehen wollen (Aussicht mindestens 50 %). Schwelle in der Zeile „chance“ anpassbar.
do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_gaeste()'::regprocedure);
  if position('order by (a.job is not null and n.job = a.job) desc' in d) = 0 then raise exception 'dorf_gaeste: Muster nicht gefunden'; end if;
  d := replace(d, 'and not n.reserviert', 'and not n.reserviert and not n.namenlos');
  d := replace(d, 'order by (a.job is not null and n.job = a.job) desc', 'and coalesce((dorf_einladen_chance(uid, vid, n.id)->>''chance'')::numeric, 0) >= 50 order by (a.job is not null and n.job = a.job) desc');
  execute d;
end $p$;
