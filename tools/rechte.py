#!/usr/bin/env python3
"""Rechte der Server-Funktionen: nur was das Spiel aufruft, darf ein Spieler aufrufen. Nach jeder Migration mit neuen Funktionen ausführen.
  python3 tools/rechte.py pruefen > /tmp/r.sql   zeigt Abweichungen (Spielfunktion gesperrt = Fehler im Spiel, interne offen = Lücke)
  python3 tools/rechte.py setzen  > /tmp/r.sql   SQL, das die Rechte richtig setzt (mehrfach ausführbar)"""
import re, glob, os, sys
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
s = ''.join(open(f).read() for f in ['app.js', 'sw.js', 'index.html'] + glob.glob('game/*.js') + glob.glob('supabase/**/*.ts', recursive=True))
namen = sorted({x for x in re.findall(r"['\"`]([a-z][a-z0-9_]{2,60})['\"`]", s) if '_' in x and len(x) > 4 and not x.endswith('_') and not x.startswith(('mh_', 'mossheart'))} | {'heute', 'mein_dorf'})
rpc = sorted(set(re.findall(r"rpc\(\s*['\"`](\w+)", s)))
L = "string_to_array('" + ' '.join(namen) + "', ' ')"; R = "string_to_array('" + ' '.join(rpc) + "', ' ')"
if 'setzen' in sys.argv:
    print(f"""do $x$ declare f record; erlaubt text[] := {L};
begin
  for f in select p.proname, p.oid::regprocedure::text sig from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef and p.proowner = 'postgres'::regrole loop
    execute 'grant execute on function ' || f.sig || ' to service_role';
    if f.proname in ('character_name_available', 'push_holen', 'push_ergebnis') then execute 'grant execute on function ' || f.sig || ' to anon, authenticated'; continue; end if;
    execute 'revoke execute on function ' || f.sig || ' from public, anon, authenticated';
    if f.proname = any(erlaubt) then execute 'grant execute on function ' || f.sig || ' to authenticated'; end if;
  end loop;
end $x$;""")
else:
    print(f"""select json_build_object('im_spiel_gesperrt', (select json_agg(proname) from pg_proc where pronamespace = 'public'::regnamespace and proname = any({R}) and not has_function_privilege('authenticated', oid, 'execute')),
 'fehlt_ganz', (select json_agg(x) from unnest({R}) x where not exists (select 1 from pg_proc where pronamespace = 'public'::regnamespace and proname = x)),
 'ohne_anmeldung_offen', (select json_agg(proname) from pg_proc where pronamespace = 'public'::regnamespace and prosecdef and has_function_privilege('anon', oid, 'execute') and proname not in ('character_name_available', 'push_holen', 'push_ergebnis')),
 'intern_offen', (select json_agg(proname) from pg_proc where pronamespace = 'public'::regnamespace and prosecdef and has_function_privilege('authenticated', oid, 'execute') and not (proname = any({L}))));""")
