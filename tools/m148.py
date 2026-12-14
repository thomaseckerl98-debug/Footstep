# Erzeugt migrations/148_gefolgschaft.sql
#  • Lehen gehören ihrem Herrn: sie handeln nicht eigenständig (keine Fehden) und stellen Truppen für seine Kämpfe
#  • Orte im Reich eines Spielers zetteln keine Fehden an; niemand befehdet einen Ort im selben oder einem verbündeten Reich
#  • Im Krieg helfen die KI-Orte des eigenen Reichs auch beim Angriff des Spielers
#  • Aufräumen nach dem versehentlichen Angriff auf Weißwacht (Schlacht 30)
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import patch, A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '148_gefolgschaft.sql'
_p.clear()
patch('sch_faktoren(bigint)', [
  ("declare s schlachten; f jsonb := '[]'; x record; vid bigint;", "declare s schlachten; f jsonb := '[]'; x record; vid bigint; n_l int; nm_l text;"),
  ("  -- Militärgebäude beider Seiten\n",
   "  -- Gefolgschaft: Die Lehen eines Spielers stellen Truppen für seine Kämpfe (nicht der umkämpfte Ort selbst)\n"
   "  if s.art <> 'zweikampf' then\n"
   "    for x in select q.seite, q.uid from (select 'A' seite, s.a_spieler uid union select 'V', s.v_spieler union select 'V', (select herr from welt_orte where id = s.v_ort)) q where q.uid is not null loop\n"
   "      select count(*), string_agg(o.name, ', ' order by o.name) into n_l, nm_l from welt_orte o, welt_orte z\n"
   "        where z.id = s.ort and o.herr = x.uid and o.id <> coalesce(s.v_ort, '') and o.id <> coalesce(s.a_ort, '') and sqrt(power(o.x - z.x, 2) + power(o.y - z.y, 2)) <= 1800;\n"
   "      if n_l > 0 then f := f || jsonb_build_object('text', 'Gefolgschaft aus deinen Lehen (' || nm_l || ')', 'pp', case when x.seite = 'V' then 1 else -1 end * least(9, 3 * n_l)); end if;\n"
   "    end loop;\n"
   "    -- Im Krieg ziehen die KI-Orte des eigenen Reichs mit, wenn der Spieler angreift\n"
   "    if s.a_spieler is not null and coalesce(s.krieg_id, s.krieg_beitrag) is not null then\n"
   "      select count(*) into n_l from welt_orte o, welt_orte z where z.id = s.ort and o.reich = reich_von(s.a_spieler) and o.village_id is null and o.herr is null\n"
   "        and o.art in ('dorf', 'kloster', 'burg', 'stadt', 'grossstadt') and sqrt(power(o.x - z.x, 2) + power(o.y - z.y, 2)) <= 1800;\n"
   "      if n_l > 0 then f := f || jsonb_build_object('text', 'Waffenhilfe aus deinem Reich (' || n_l || case when n_l = 1 then ' Ort' else ' Orte' end || ')', 'pp', -least(6, 2 * n_l)); end if;\n"
   "    end if;\n"
   "  end if;\n"
   "  -- Militärgebäude beider Seiten\n"),
])
patch('welt_tick()', [
  ("and not ('gilde' = any(x.spezial)) and not ('gilde' = any(y.spezial)) and x.village_id is null and y.village_id is null order by random() limit 1;",
   "and not ('gilde' = any(x.spezial)) and not ('gilde' = any(y.spezial)) and x.village_id is null and y.village_id is null\n"
   "        -- Lehen folgen ihrem Herrn, Orte im Reich eines Spielers seiner Politik: sie zetteln selbst nichts an\n"
   "        and x.herr is null and (select gruender from welt_reiche where id = x.reich) is null\n"
   "        and x.reich is distinct from y.reich and not reich_bez(x.reich, y.reich, 'buendnis') and krieg_zwischen(x.reich, y.reich) is null\n"
   "      order by random() limit 1;"),
])
patch('krieg_schlacht(bigint)', [
  ("    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90;",
   "    from profiles p where heim_ort(p.id) is not null and reise_minuten(heim_ort(p.id), ziel.id) <= 90 and p.id is distinct from k.erklaert_von;"),
  ("    perform hinweis_neu(k.erklaert_von, 'entscheide', 'Dein Krieg: Kampf um ' || ziel.name, an || ' gegen ' || vn || ' bei ' || ziel.name || '. Kämpfe mit, um den Krieg zu entscheiden. ' || stand || '.', jsonb_build_object('schlacht', sid))",
   "    perform hinweis_neu(k.erklaert_von, 'entscheide',\n"
   "      case when krieg_seite(k, vr) = 'a' then 'Angriff auf ' || ziel.name else 'Dein Krieg: ' || an || ' greift ' || ziel.name || ' an' end,\n"
   "      case when krieg_seite(k, vr) = 'a' then an || ' greift ' || ziel.name || ' an, einen Ort deiner Seite (' || vn || '). Eure Leute verteidigen sich – kämpfe mit, damit der Ort hält. '\n"
   "           else 'Euer Verbündeter ' || an || ' zieht gegen ' || ziel.name || ' (' || vn || '). Schließ dich an, um den Krieg zu entscheiden. ' end || 'Kriegsstand: ' || stand || '.', jsonb_build_object('schlacht', sid))"),
])
A(r"""
-- Aufräumen: der Angriff auf Weißwacht war nicht befohlen
update welt_ereignisse set erledigt = true, bis = now(), text = 'Abgeblasen: Der Bund der welligen Geselligen hatte den Zug gegen Weißwacht nie befohlen. Die Leute aus Kalkgrube sind umgekehrt.'
  where ref = 'schlacht:30' and not erledigt;
update welt_taten set titel = 'Missverständnis vor Weißwacht', gross = 0,
  text = 'Ein Haufen aus Kalkgrube zog vor Weißwacht – ohne Befehl. Noch vor dem ersten Pfeil kam der Rückruf aus dem Bund der welligen Geselligen. Man hat sich bei der Grafschaft Rabenfels entschuldigt.',
  geruecht = 'Man sagt, vor Weißwacht habe es ein Missverständnis gegeben – geschossen wurde nicht.'
  where id = 181 and daten->>'schlacht' = '30';
""")
OUT.write_text('-- 148: Gefolgschaft und überlegte Politik (erzeugt von tools/m148.py)\n' + '\n'.join(_p))
print(len(OUT.read_text()))
