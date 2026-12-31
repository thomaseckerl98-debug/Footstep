# Erzeugt migrations/195_gespraech_mit_grund.sql: Der Wegweiser schlägt ein Gespräch nur vor, wenn jemand etwas Neues zu erzählen hat
import pathlib, re
from m036 import A, patch, parts as _p
_p.clear()
alt = (pathlib.Path(__file__).resolve().parent.parent/'migrations'/'194_wegweiser.sql').read_text()
s = alt[alt.index('create or replace function public.naechster_schritt()'):]; s = s[:s.index('end $f$;')+len('end $f$;')]
i = s.index("    select count(distinct npc_id) into n from npc_memories"); j = s.index('    -- 6. helfen')
s = s[:i] + """    -- 5. reden: nur mit einem echten Anlass (ein Gerücht oder eine Spur, die noch nicht im Tagebuch steht), höchstens eines am Tag
    if not exists (select 1 from npc_memories where player_id = uid and conv is not null and created_at > now() - interval '12 hours') then
      for x in select q.id, q.name, g.k, g.neu ntext, g.mehr, not exists (select 1 from player_journal j where j.player_id = uid and j.key = g.j) erstmals
                 from npcs q join npc_profiles pr on pr.npc_id = q.id
                 join (values ('mine', 'mine', 'kennt eine verlassene Mine in den Bergen', 'die verlassene Mine', array['mine_silber', 'mine_chronik', 'mine_pfad']),
                              ('hirsch', 'hirsch', 'erzählt von einem Hirsch mit silbernem Geweih', 'den Silberhirsch', array['hirsch_faehrte', 'hirsch_bote']),
                              ('lichter', 'lichter', 'erzählt von Lichtern, die nachts zwischen den Bäumen tanzen', 'die Lichter im Wald', array['lichter_eiche', 'lichter_zeit']),
                              ('feuer', 'feuer', 'hat gehört, dass jenseits der Berge Dörfer brennen', 'die brennenden Dörfer', array['feuer_echt']),
                              ('wache', 'nachbar_wache', 'fragt sich, warum das Nachbardorf Wachen aufstellt', 'die Wachen im Nachbardorf', array['nachbar_kontakt']),
                              ('eisen', 'eisen', 'hat gehört, dass im Tal das Eisen knapp wird', 'das knappe Eisen', array['eisen_haendler'])) g(k, j, neu, mehr, tief) on g.k = any(pr.wissen)
                where q.village_id = vid and q.tot_at is null and not q.namenlos
                  and (not exists (select 1 from player_journal j where j.player_id = uid and j.key = g.j)
                       or exists (select 1 from unnest(g.tief) d where d = any(pr.wissen) and not exists (select 1 from player_journal j where j.player_id = uid and j.key = d)))
                  and not exists (select 1 from npc_memories m where m.npc_id = q.id and m.player_id = uid and m.conv is not null and m.created_at > now() - interval '3 days')
                order by md5(q.id || g.k || berlin_day()::text) limit 1 loop
        s := s || jsonb_build_object('p', 7.5, 'id', 'reden' || x.id || x.k, 'art', 'reden', 'ziel', x.id, 'thema', x.k,
          'text', x.name || case when x.erstmals then ' ' || x.ntext else ' weiß mehr über ' || x.mehr end || '.', 'knopf', 'Nachfragen');
      end loop;
    end if;
""" + s[j:]
s = s.replace("neu := qn < 3 or not geredet;", "neu := qn < 3;").replace("  geredet := exists (select 1 from npc_memories where player_id = uid and conv is not null); geholfen", "  geholfen").replace("geredet boolean; ", "")
assert 'geredet' not in s and 'winkt' not in s and 'Plausch' not in s
A(s)
(pathlib.Path(__file__).resolve().parent.parent/'migrations'/'195_gespraech_mit_grund.sql').write_text('-- Gespräche nur mit Anlass\n'+'\n'.join(_p))
