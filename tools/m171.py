# Erzeugt migrations/171_faehre_winter_bauplan.sql
# Fähre Seewinkel–Rußgrund nur noch im Winter (als Weg übers Eis); Zimmerei, Pferdestall, Belagerungswerkstatt im späten Bauplan.
import pathlib
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '171_faehre_winter_bauplan.sql'
_p.clear()

A("""
alter table public.welt_wege add column if not exists nur_winter boolean not null default false;
update public.welt_wege set nur_winter = true where typ = 'faehre' and ((a = 'russgrund' and b = 'v3') or (a = 'v3' and b = 'russgrund'));
""")

patch('wege_berechnen()', [
    ("from welt_wege ww where ww.typ <> 'kandidat' and not (winter and ww.friert) loop",
     "from welt_wege ww where ww.typ <> 'kandidat' and not (winter and ww.friert) and not (not winter and ww.nur_winter) loop"),
])
patch('welt_karte()', [
    ("from welt_wege w where w.typ <> 'kandidat' or w.nutzung >= 3)",
     "from welt_wege w where (w.typ <> 'kandidat' or w.nutzung >= 3) and not (w.nur_winter and jahreszeit() <> 'winter'))"),
])

A("""
-- Später Bauplan (Phase 5): Viehstall als Voraussetzung, dann Zimmerei, Pferdestall, Belagerungswerkstatt
insert into public.eco_bauplan (nr, gebaeude, stufe, anzahl, phase, grund) values
  (61, 'stall', 1, 1, 5, 'Tiere für Milch, Wolle und Zugkraft.'),
  (62, 'zimmerei', 1, 1, 5, 'Balken und Räder für schwere Bauten.'),
  (63, 'pferdestall', 1, 1, 5, 'Pferde machen Wege und Handelszüge doppelt so schnell.'),
  (64, 'belagerungswerkstatt', 1, 1, 5, 'Rammböcke, falls das Dorf einmal selbst angreifen muss.')
on conflict do nothing;
select public.wege_berechnen();
""")

OUT.write_text('\n'.join(_p))
print('171', OUT.stat().st_size)
