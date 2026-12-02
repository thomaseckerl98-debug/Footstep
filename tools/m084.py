# Erzeugt migrations/084_wohnraum_ausbau.sql – Ausbauten bringen mehr Platz (+75 % je Stufe), Zahlen ohne „,0“
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '084_wohnraum_ausbau.sql'
_p.clear()
A = _p.append
patch('eco_rates(bigint,text)', [
  ("wohn := wohn + floor(b.wohnraum * (1 + 0.5 * (lv - 1)));", "wohn := wohn + floor(b.wohnraum * (1 + 0.75 * (lv - 1)));"),
])
A(r'''
create or replace function public.dv_wirkung(b eco_buildings, p_stufe int) returns text language sql stable security definer set search_path = public as $$
  select case when b.wohnraum > 0 and coalesce(p_stufe, 1) > 1 then
    replace(dv_wirkung(b), '+' || b.wohnraum || ' Wohnraum',
      '+' || (floor(b.wohnraum * (1 + 0.75 * (p_stufe - 1))) - floor(b.wohnraum * (1 + 0.75 * (p_stufe - 2))))::int || ' Wohnraum')
  else dv_wirkung(b) end;
$$;
''')
patch('fert_segen_geben(uuid,text,text,text[],numeric,numeric,text,text)', [
  ("txt := 'Sofort +' || replace(ein::text, '.', ',')", "txt := 'Sofort +' || replace(trim_scale(ein)::text, '.', ',')"),
])
OUT.write_text('-- 084: Ausbau von Wohnhäusern bringt mehr Platz (erzeugt von tools/m084.py)\n' + '\n'.join(_p))
