-- 095: Siedlungsstufe im Dorfbild (erzeugt von tools/m095.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.get_village_state()'::regprocedure);
  if position($n0$    'layout', v.layout, 'siedlung', siedlung_stufe(v.id), 'holz', village_wood(v), 'dorf', eco_view(v.id, auth.uid()),$n0$ in d) = 0 then
    if position($o0$    'layout', v.layout, 'holz', village_wood(v), 'dorf', eco_view(v.id, auth.uid()),$o0$ in d) = 0 then raise exception 'Patch get_village_state(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    'layout', v.layout, 'holz', village_wood(v), 'dorf', eco_view(v.id, auth.uid()),$o0$, $n0$    'layout', v.layout, 'siedlung', siedlung_stufe(v.id), 'holz', village_wood(v), 'dorf', eco_view(v.id, auth.uid()),$n0$);
  end if;
  execute d;
end $p$;
