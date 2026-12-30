-- Wo ein Gebäude hingehört: Landwirtschaft, Gruben und Rauch vor die Palisade, Verwaltung und Schutz in den Kern, Wohnen und Handwerk in Kern oder Vorstadt.
-- 0 = passt, 1 = geht, 2 = nur wenn sonst nichts frei ist. Erst ab Stadtstufe 1 (vorher gibt es keine Vorstadt).
create or replace function public.bauplatz_lage(p_geb text, p_plot int, p_stufe int) returns int
language sql immutable set search_path to 'public' as $f$
  select case when p_stufe < 1 then 0
    when p_geb in ('feld','bauernhof','muehle','obstgarten','gemuesegarten','huehnerhof','schweinekoben','stall','imkerei','bewaesserung','fischteich','pferdestall','festwiese','turnierplatz','schiessplatz','steinbruch','lehmgrube','erzgrube','koehlerei','pechsiederei','holzfaeller','foersterei','jagdhuette','gerberei','ziegelei')
      then case l.lage when 'aussen' then 0 when 'vorstadt' then 1 else 2 end
    when p_geb in ('langhaus','markt','gasthaus','schrein','herrenhaus','gildenhaus','kontor','bibliothek','heilerhaus','schreibstube','kaserne','ruestkammer','wachturm','steinturm','alchemistenturm','dorfbrunnen','gerichtslinde','dorfschule')
      then case l.lage when 'kern' then 0 when 'vorstadt' then 1 else 2 end
    else case l.lage when 'aussen' then 1 else 0 end end
  from (select case when p_plot <= 23 then 'kern' when p_plot between 24 and 47 or p_plot between 64 and 68 then 'vorstadt' else 'aussen' end lage) l;
$f$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer)'::regprocedure);
  if position($n0$      order by bauplatz_lage(b.id, p.id, siedlung_stufe(p_v)), eco_size(p.size), case when b.laut then -p.id else p.id end limit 1;$n0$ in d) = 0 then
    if position($o0$      order by eco_size(p.size), case when b.laut then -p.id else p.id end limit 1;$o0$ in d) = 0 then raise exception 'Patch eco_candidates(bigint,jsonb,jsonb,numeric,integer,integer): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$      order by eco_size(p.size), case when b.laut then -p.id else p.id end limit 1;$o0$, $n0$      order by bauplatz_lage(b.id, p.id, siedlung_stufe(p_v)), eco_size(p.size), case when b.laut then -p.id else p.id end limit 1;$n0$);
  end if;
  execute d;
end $p$;
