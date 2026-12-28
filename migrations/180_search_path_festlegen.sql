-- 180: Suchpfad festlegen (Sicherheitsberater „Function Search Path Mutable“, 77 Funktionen)
-- Setzt für alle Funktionen im Schema public ohne festen Suchpfad search_path = public.
-- Das entspricht dem Pfad, den sie heute schon nutzen. Verhalten bleibt gleich, Angriffsfläche sinkt.
do $m$
declare r record;
begin
  for r in
    select p.oid::regprocedure as sig
    from pg_proc p join pg_namespace ns on ns.oid = p.pronamespace
    where ns.nspname = 'public' and p.prokind = 'f'
      and (p.proconfig is null or not exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%'))
  loop
    execute 'alter function ' || r.sig || ' set search_path = public';
  end loop;
end $m$;
