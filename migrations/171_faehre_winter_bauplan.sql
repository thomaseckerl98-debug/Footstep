
alter table public.welt_wege add column if not exists nur_winter boolean not null default false;
update public.welt_wege set nur_winter = true where typ = 'faehre' and ((a = 'russgrund' and b = 'v3') or (a = 'v3' and b = 'russgrund'));

do $p$ declare d text; begin
  d := pg_get_functiondef('public.wege_berechnen()'::regprocedure);
  if position($n0$from welt_wege ww where ww.typ <> 'kandidat' and not (winter and ww.friert) and not (not winter and ww.nur_winter) loop$n0$ in d) = 0 then
    if position($o0$from welt_wege ww where ww.typ <> 'kandidat' and not (winter and ww.friert) loop$o0$ in d) = 0 then raise exception 'Patch wege_berechnen(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from welt_wege ww where ww.typ <> 'kandidat' and not (winter and ww.friert) loop$o0$, $n0$from welt_wege ww where ww.typ <> 'kandidat' and not (winter and ww.friert) and not (not winter and ww.nur_winter) loop$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.welt_karte()'::regprocedure);
  if position($n0$from welt_wege w where (w.typ <> 'kandidat' or w.nutzung >= 3) and not (w.nur_winter and jahreszeit() <> 'winter'))$n0$ in d) = 0 then
    if position($o0$from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3)$o0$ in d) = 0 then raise exception 'Patch welt_karte(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3)$o0$, $n0$from welt_wege w where (w.typ <> 'kandidat' or w.nutzung >= 3) and not (w.nur_winter and jahreszeit() <> 'winter'))$n0$);
  end if;
  execute d;
end $p$;


-- Später Bauplan (Phase 5): Viehstall als Voraussetzung, dann Zimmerei, Pferdestall, Belagerungswerkstatt
insert into public.eco_bauplan (nr, gebaeude, stufe, anzahl, phase, grund) values
  (61, 'stall', 1, 1, 5, 'Tiere für Milch, Wolle und Zugkraft.'),
  (62, 'zimmerei', 1, 1, 5, 'Balken und Räder für schwere Bauten.'),
  (63, 'pferdestall', 1, 1, 5, 'Pferde machen Wege und Handelszüge doppelt so schnell.'),
  (64, 'belagerungswerkstatt', 1, 1, 5, 'Rammböcke, falls das Dorf einmal selbst angreifen muss.')
on conflict do nothing;
select public.wege_berechnen();
