# Erzeugt migrations/048_live_positionen.sql
# Weltkarte: Für jede Bewegung Start- und Zielpunkt samt Zeiten liefern, damit die Karte jede Figur live aus der Uhrzeit berechnen kann.
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '048_live_positionen.sql'
_p.clear(); A = _p.append
patch('welt_spieler(uuid,text,boolean)', [
    ("declare q record; t numeric; d numeric;", "declare q record; t numeric; d numeric; de numeric; hx jsonb;"),
    # Reise zwischen Orten
    ("'art', 'weg', 'reist', true, 'bis', l->>'bis', 't', round(t, 3),",
     "'art', 'weg', 'reist', true, 'bis', l->>'bis', 'ab', l->>'ab', 't', round(t, 3),\n      'von_pos', json_build_object('x', coalesce((pos->>'x')::numeric, a.x), 'y', coalesce((pos->>'y')::numeric, a.y)), 'nach_pos', json_build_object('x', b.x, 'y', b.y),"),
    # Quest-Weg
    ("  d := q_draussen(q.id); t := 1;",
     "  d := q_draussen(q.id); de := d; t := 1;\n  hx := (select jsonb_build_object('x', x, 'y', y) from welt_orte where id = p_ort);"),
    ("'unterwegs', json_build_object('titel', q.titel, 'art', q.art, 'ziel_art'",
     "'unterwegs', json_build_object('von_pos', case when q.warte_bis is not null and q.warte_bis > now() and q.flags ? 'pos_von' then (case when (q.flags->>'pos_von')::numeric >= 1 then q_pos(q.id, (q.flags->>'pos_von')::numeric) else hx end) end,\n      'nach_pos', case when q.warte_bis is not null and q.warte_bis > now() and q.flags ? 'pos_von' then (case when de >= 1 then q_pos(q.id, de) else hx end) end, 'ab', q.updated_at,\n      'titel', q.titel, 'art', q.art, 'ziel_art'"),
])
OUT.write_text('-- 048: Live-Positionen auf der Weltkarte (erzeugt von tools/m048.py)\n' + '\n'.join(_p))
print(OUT, OUT.stat().st_size)
