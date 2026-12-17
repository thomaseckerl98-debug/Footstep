
create or replace function public.fehde_friede_pruefen(p_ereignis bigint) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); e welt_ereignisse; hier text; gegen text; mr text := reich_von(uid); gr text; f friedensbitten;
begin
  select * into e from welt_ereignisse where id = p_ereignis and art = 'fehde';
  if e.id is null or mr is null then return json_build_object('bricht', false); end if;
  hier := spieler_ort_jetzt(uid);
  gegen := case when hier = e.ort then e.ziel when hier = e.ziel then e.ort end;
  if gegen is null then return json_build_object('bricht', false); end if;
  gr := (select reich from welt_orte where id = gegen);
  select * into f from friedensbitten where status = 'aktiv' and ((an_reich = mr and von_reich = gr) or (an_reich = gr and von_reich = mr)) limit 1;
  if f.id is null then return json_build_object('bricht', false); end if;
  return json_build_object('bricht', true, 'reich', krieg_reich_name(gr), 'gegen', ort_name(gegen),
    'text', ort_name(gegen) || ' gehört zu ' || krieg_reich_name(gr) || ', und dein Reich hat mit ' || krieg_reich_name(gr) || ' Frieden geschlossen.'
      || case when f.an_reich = mr then ' Kämpfst du hier gegen ' || ort_name(gegen) || ', ist der Friede gebrochen: Der tägliche Tribut (' || tribut_text(f.tribut) || ') endet, und es kostet 10 Ansehen.'
              else ' Kämpfst du hier gegen ' || ort_name(gegen) || ', ist der Friede gebrochen, und dein Reich zahlt keinen Tribut mehr – aber euer Wort gilt dann nichts mehr.' end);
end $$;
grant execute on function public.fehde_friede_pruefen(bigint) to authenticated;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_kampf_ende(bigint,boolean)'::regprocedure);
  if position($n0$jsonb_build_object(uid::text, seite) where id = e.id;
    -- Kampf gegen einen Ort eines Reichs, mit dem Frieden herrscht, bricht ihn
    perform frieden_brechen(reich_von(uid), (select reich from welt_orte where id = gegen), 'kämpft in der Fehde gegen ' || ort_name(gegen));$n0$ in d) = 0 then
    if position($o0$jsonb_build_object(uid::text, seite) where id = e.id;$o0$ in d) = 0 then raise exception 'Patch welt_kampf_ende(bigint,boolean): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$jsonb_build_object(uid::text, seite) where id = e.id;$o0$, $n0$jsonb_build_object(uid::text, seite) where id = e.id;
    -- Kampf gegen einen Ort eines Reichs, mit dem Frieden herrscht, bricht ihn
    perform frieden_brechen(reich_von(uid), (select reich from welt_orte where id = gegen), 'kämpft in der Fehde gegen ' || ort_name(gegen));$n0$);
  end if;
  execute d;
end $p$;
