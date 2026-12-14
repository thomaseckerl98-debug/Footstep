# Erzeugt migrations/154_lehen_ins_reich.sql
#  • Wer einen Ort als Lehen bekommt (Eroberung, Lehenseid, Kriegsziel), nimmt ihn in sein Reich auf
#  • Nachholen: Traubenhang gehört zum Bund der welligen Geselligen
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '154_lehen_ins_reich.sql'
_p.clear()

A(r"""
create or replace function public.lehen_ins_reich(p_ort text) returns void language plpgsql security definer set search_path = public as $$
declare new welt_orte; r text; alt text; nm text;
begin
  select * into new from welt_orte where id = p_ort; alt := new.reich;
  if new.herr is null then return; end if;
  r := reich_von(new.herr);
  if r is null or r = 'frei' or r = new.reich or not exists (select 1 from welt_reiche where id = r and aufgeloest is null) then return; end if;
  update welt_orte set reich = r where id = new.id;
  nm := (select character_name from profiles where id = new.herr);
  perform welt_tat_neu('reich', new.id, new.name || ' gehört jetzt zu ' || krieg_reich_name(r),
    new.name || ' gehörte zu ' || krieg_reich_name(alt) || '. Mit ' || coalesce(nm, 'dem neuen Herrn') || ' als Lehnsherrn weht dort jetzt das Banner von ' || krieg_reich_name(r) || '.',
    'Man sagt, in ' || new.name || ' habe man über Nacht die Wappen über den Türen ausgetauscht.', 2, new.herr, jsonb_build_object('ort', new.id, 'von', alt));
  perform hinweis_neu(new.herr, 'info', new.name || ' gehört jetzt zu deinem Reich',
    new.name || ' ist dein Lehen und damit Teil von ' || krieg_reich_name(r) || '. ' || krieg_reich_name(alt) || ' hat den Ort verloren – dort wird man das nicht vergessen.', jsonb_build_object('ort', new.id));
end $$;
create or replace function public.ort_lehen_ins_reich() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.herr is not null and new.herr is distinct from old.herr then perform lehen_ins_reich(new.id); end if;
  return null;
end $$;
revoke execute on function public.lehen_ins_reich(text) from public, anon, authenticated;
create or replace trigger welt_orte_lehen_reich after update of herr on public.welt_orte for each row execute function public.ort_lehen_ins_reich();

-- Nachholen für Lehen, die noch im alten Reich stehen (Traubenhang)
select lehen_ins_reich(o.id) from welt_orte o where o.herr is not null and o.reich is distinct from reich_von(o.herr)
  and reich_von(o.herr) is not null and reich_von(o.herr) <> 'frei';
""")

OUT.write_text('\n'.join(_p))
print('154', len('\n'.join(_p)))
