# Erzeugt migrations/188_aussenring.sql – Palisade weiter außen: nur 48, 50 … 62, 69, 71 liegen noch davor
from m036 import A, patch, parts as _p; _p.clear()
import pathlib
A("""-- Wo ein Gebäude hingehört: Landwirtschaft, Gruben und Rauch vor die Palisade, Verwaltung und Schutz in den Kern, Wohnen und Handwerk in Kern oder Vorstadt.
-- 0 = passt, 1 = geht, 2 = nur wenn sonst nichts frei ist. Erst ab Stadtstufe 1 (vorher gibt es keine Vorstadt).
create or replace function public.bauplatz_lage(p_geb text, p_plot int, p_stufe int) returns int
language sql immutable set search_path to 'public' as $f$
  select case when p_stufe < 1 then 0
    when p_geb in ('feld','bauernhof','muehle','obstgarten','gemuesegarten','huehnerhof','schweinekoben','stall','imkerei','bewaesserung','fischteich','pferdestall','festwiese','turnierplatz','schiessplatz','steinbruch','lehmgrube','erzgrube','koehlerei','pechsiederei','holzfaeller','foersterei','jagdhuette','gerberei','ziegelei')
      then case l.lage when 'aussen' then 0 when 'vorstadt' then 1 else 2 end
    when p_geb in ('langhaus','markt','gasthaus','schrein','herrenhaus','gildenhaus','kontor','bibliothek','heilerhaus','schreibstube','kaserne','ruestkammer','wachturm','steinturm','alchemistenturm','dorfbrunnen','gerichtslinde','dorfschule')
      then case l.lage when 'kern' then 0 when 'vorstadt' then 1 else 2 end
    else case l.lage when 'aussen' then 1 else 0 end end
  from (select case when p_plot <= 23 then 'kern' when p_plot in (48,50,52,54,56,58,60,62,69,71) then 'aussen' else 'vorstadt' end lage) l;
$f$;
""")
o = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '188_aussenring.sql'
o.write_text('\n'.join(_p)); print(o, len(o.read_text()))
