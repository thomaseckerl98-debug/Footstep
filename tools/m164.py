# Erzeugt migrations/164_mehr_bauplaetze.sql
#  • Mehr Platz im Dorf: Die Dorfwelt reicht links und rechts je 240 Pixel weiter (Umland, weiter herauszoomen).
#  • Neue Bauplätze 48–72 für Marktflecken, Stadt und Großstadt: je Vorstadtreihe zwei links und zwei rechts
#    im Umland (außen groß, innen mittel) und eine fünfte Vorstadtreihe 64–68 für die Großstadt.
#  • Umland 73–80 neben dem Dorf (Lage je Gegend aus dem Gelände): Dorf 23 → 27, Marktflecken 29 → 41, Stadt 37 → 53, Großstadt 47 → 80 Bauplätze (dazu Mauer 90/91).
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '164_mehr_bauplaetze.sql'
_p.clear()
rows = []
for base, ab in [(48, 1), (52, 2), (56, 3), (60, 3), (69, 3)]:
    for k, size in enumerate(['L', 'M', 'L', 'M']):
        rows.append((base + k, size, ab))
for i, size in enumerate(['M', 'S', 'L', 'M', 'S']):
    rows.append((64 + i, size, 3))
# Umland neben dem Dorf (Lage je Gegend im Client): 73/74 und 77/78 mittel schon im Dorf, 75/76 und 79/80 klein ab Marktflecken
for i, size, ab in [(73, 'M', 0), (74, 'M', 0), (75, 'S', 1), (76, 'S', 1), (77, 'M', 0), (78, 'M', 0), (79, 'S', 1), (80, 'S', 1)]:
    rows.append((i, size, ab))
rows.sort()
assert [r[0] for r in rows] == list(range(48, 81)), rows
A("insert into public.eco_plots (id, size, ab_stufe) values\n  " + ",\n  ".join(f"({i}, '{s}', {a})" for i, s, a in rows) + "\non conflict (id) do nothing;")
OUT.write_text('\n'.join(_p))
print('164', len(rows))
