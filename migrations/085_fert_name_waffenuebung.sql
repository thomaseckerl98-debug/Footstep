-- 085: Fertigkeit „kampf“ heißt überall „Waffenübung“ (wie im Spiel angezeigt)
create or replace function public.fert_name(p text) returns text language sql immutable as $$
  select case p when 'anpacken' then 'Anpacken' when 'flink' then 'Flink' when 'heilkunde' then 'Heilkunde' when 'beruhigen' then 'Beruhigen' when 'einschuechtern' then 'Einschüchtern'
    when 'spuren' then 'Spuren lesen' when 'kampf' then 'Waffenübung' when 'ueberreden' then 'Überreden' when 'menschenkenntnis' then 'Menschenkenntnis' when 'altes_wissen' then 'Altes Wissen'
    when 'feilschen' then 'Feilschen' else initcap(replace(p, '_', ' ')) end;
$$;
