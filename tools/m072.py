# Erzeugt migrations/072_schatten_ui.sql – Schatten der Gilde für die Oberfläche
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '072_schatten_ui.sql'
_p.clear()
A = _p.append
A(r'''
create or replace function public.gilde_schatten() returns jsonb language sql stable security definer set search_path = public as $$ select gilde_druck_info(auth.uid()); $$;
grant execute on function public.gilde_schatten() to authenticated;
''')
patch('gilde_brett()', [("'darf', me.rang in ('meister', 'gildenmeister'),", "'darf', me.rang in ('meister', 'gildenmeister'), 'schatten', gilde_druck_info(uid),")])
patch('gilde_status()', [("'angebote', (select coalesce(json_agg(json_build_object('id', an.id, 'text', an.text))", "'angebote', (select coalesce(json_agg(json_build_object('id', an.id, 'text', an.text, 'art', an.art))")])
OUT.write_text('-- 072: Schatten der Gilde, Oberfläche (erzeugt von tools/m072.py)\n' + '\n'.join(_p))
print(OUT)
