# Erzeugt migrations/210_fluesse_im_winter.sql: Die breiten Ströme bleiben im Winter offen (Boote das ganze Jahr), nur Bäche frieren zu
import json, pathlib
from m036 import A, patch, parts as _p
_p.clear()
R = pathlib.Path(__file__).resolve().parent.parent
D = json.load(open(R / 'tools/seewege_winter.json'))
A("alter table public.welt_flusswege add column if not exists offen boolean not null default false; -- auch im Winter befahrbar: nur breite Ströme\nupdate public.welt_flusswege f set offen = true from (values\n" + ',\n'.join(f"('{a}', '{b}')" for a, b in D['offen']) + ") o(a, b) where f.a = o.a and f.b = o.b;")
A("-- Seereisen im Winter neu: Man steigt am nächsten offenen Strom oder an der Küste ins Boot\ninsert into public.welt_seewege (a, b, kab, kba, winter) select split_part(z, ' ', 1), split_part(z, ' ', 2), split_part(z, ' ', 3)::int, split_part(z, ' ', 4)::int, true from regexp_split_to_table($see$" + '\n'.join(f'{a} {b} {x} {y}' for a, b, x, y in D['see']) + "$see$, E'\\n') z\non conflict (a, b, winter) do update set kab = excluded.kab, kba = excluded.kba;")
patch('wege_berechnen()', [
    ("das ganze Jahr (im Winter nur ab der Küste)", "das ganze Jahr (im Winter nur breite Ströme und Küste)"),
    ("im Winter liegen die Flüsse unter Eis\n  if not winter then\n    for w in select f.a, f.b, f.kab, f.kba from welt_flusswege f loop", "im Winter liegen die Bäche unter Eis, die breiten Ströme bleiben offen\n  if true then\n    for w in select f.a, f.b, f.kab, f.kba from welt_flusswege f where f.offen or not winter loop"),
])
patch('welt_karte()', [
    ("where f.winter and not (oa.x < 0 and ob.x < 0) and (jahreszeit() = 'winter' or (oa.x > 0 and ob.x > 0))", "where f.winter = (jahreszeit() = 'winter') and oa.x > 0 and ob.x > 0"),
    ("from welt_flusswege f where jahreszeit() <> 'winter')", "from welt_flusswege f where f.offen or jahreszeit() <> 'winter')"),
])
A("do $w$ begin perform wege_berechnen(); end $w$;")
open(R / 'migrations/210_fluesse_im_winter.sql', 'w').write('\n\n'.join(_p) + '\n')
