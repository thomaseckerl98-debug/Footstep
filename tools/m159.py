# Erzeugt migrations/159_familien_fern_beistand.sql
#  • Familien: Jeder Schlafplatz eines Bewohners ist ein Haushalt. Neben den ansprechbaren Bewohnern leben dort ihre Familien
#    (je belegtem Bett Dorf 2,6 Leute, Marktflecken 3,4, Stadt 4,5, Großstadt 6). Sie versorgen sich selbst (Gärten, Kleinvieh),
#    zählen in Einwohnerzahl, Karte und Kriegsstärke (wie bei KI-Dörfern 0,3 Wehrfähige je Kopf), aber nicht in Arbeit oder Essen.
#  • Vorbereitung aus der Ferne: Wer zu einer Seite gehört, kann jede Vorbereitung auch von unterwegs angehen – per Boten, 25 % länger.
#  • Beistand: Der Herrscher eines Reichs im Krieg kann einen verbündeten KI-Hof um Truppen für eine Schlacht bitten (einmal je Schlacht).
#    Zusage nach Gunst (Gunst + 10, 15–90 %), Stärke 6 % + Gunst/1000 der Hauptstadt, Anmarsch nach Reisezeit, kostet 8 Gunst
#    (Absage 2). Die Gegenseite ruft dann ebenfalls ihre Verbündeten (60 %, 5 % ihrer Hauptstadt).
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from m036 import A, patch, parts as _p
OUT = pathlib.Path(__file__).resolve().parent.parent / 'migrations' / '159_familien_fern_beistand.sql'
_p.clear()

A(r"""
create or replace function public.familie_je_bett(p_v bigint) returns numeric language sql stable security definer set search_path = public as $$
  select (array[2.6, 3.4, 4.5, 6.0])[least(3, greatest(0, siedlung_stufe(p_v))) + 1]::numeric $$;
-- Ansprechbare Bewohner plus ihre Familien (nur so viele Haushalte, wie es Schlafplätze gibt)
create or replace function public.einwohner_gesamt(p_v bigint) returns integer language sql stable security definer set search_path = public as $$
  select n + round(least(n, w) * (familie_je_bett(p_v) - 1))::int
  from (select (select count(*) from npcs where village_id = p_v and tot_at is null)::int n,
               coalesce((select (rates->>'wohnraum')::int from village_eco where village_id = p_v), 0) w) z $$;
""")
patch('welt_tick()', [(
  "einwohner = (select count(*) from npcs where village_id = o.village_id and tot_at is null), tick_at = now()",
  "einwohner = einwohner_gesamt(o.village_id), tick_at = now()")])
patch('dorf_staerke(text)', [(
  "    select stufen into st from village_eco where village_id = v.id;\n",
  "    -- Familien: wehrfähig wie in KI-Dörfern (0,3 je Kopf)\n    k := k + 0.3 * greatest(0, einwohner_gesamt(v.id) - (select count(*) from npcs where village_id = v.id and tot_at is null));\n    select stufen into st from village_eco where village_id = v.id;\n")])
patch('dorf_bilanz()', [(
  "'bewohner', cnt, 'wohnraum', (r->>'wohnraum')::int,",
  "'bewohner', cnt, 'wohnraum', (r->>'wohnraum')::int, 'einwohner', einwohner_gesamt(vid), 'je_bett', familie_je_bett(vid),")])
patch('anwerbung_info()', [(
  "'bewohner', (e.rates->>'bewohner')::int, 'wohnraum', (e.rates->>'wohnraum')::int,",
  "'bewohner', (e.rates->>'bewohner')::int, 'wohnraum', (e.rates->>'wohnraum')::int, 'einwohner', einwohner_gesamt(e.village_id), 'je_bett', familie_je_bett(e.village_id),")])
A("update public.welt_orte set einwohner = einwohner_gesamt(village_id) where village_id is not null;")

# Vorbereitung auch aus der Ferne (per Boten, 25 % länger)
patch('schlacht_aufgabe(bigint,text)', [
  ("declare uid uuid := auth.uid(); s schlachten; sd text; k jsonb; bis timestamptz;",
   "declare uid uuid := auth.uid(); s schlachten; sd text; k jsonb; bis timestamptz; fern boolean;"),
  ("  if spieler_ort_jetzt(uid) is distinct from s.ort and not (s.art = 'zweikampf') and not (sd = 'A' and s.a_spieler = uid and heim_ort(uid) = s.a_ort) then raise exception 'Vorbereiten kannst du nur vor Ort.'; end if;",
   "  -- Nicht vor Ort: per Boten organisiert, dauert ein Viertel länger\n  fern := spieler_ort_jetzt(uid) is distinct from s.ort and not (s.art = 'zweikampf') and not (sd = 'A' and s.a_spieler = uid and heim_ort(uid) = s.a_ort);"),
  ("  bis := now() + make_interval(mins => (k->>'min')::int);",
   "  bis := now() + make_interval(mins => ceil((k->>'min')::int * case when fern then 1.25 else 1 end)::int);"),
  ("  return json_build_object('ok', true, 'bis', bis);", "  return json_build_object('ok', true, 'bis', bis, 'fern', fern);")])

A(r"""
create table if not exists public.schlacht_beistand (
  schlacht_id bigint not null references public.schlachten(id), reich text not null, von uuid, ja boolean, staerke numeric, at timestamptz not null default now(),
  primary key (schlacht_id, reich));
alter table public.schlacht_beistand enable row level security;

-- Wen kann ich für diese Schlacht um Beistand bitten?
create or replace function public.krieg_beistand_info(p_id bigint) returns json language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid(); s schlachten; k welt_kriege; sd text; r text; mit text[]; v bigint; out json; sitz text;
begin
  select * into s from schlachten where id = p_id; if s.id is null or s.status not in ('angekuendigt', 'vorbereitung') then return '[]'; end if;
  select * into k from welt_kriege where id = coalesce(s.krieg_id, s.krieg_beitrag); if k.id is null then return '[]'; end if;
  sd := sch_seite(p_id, uid); if sd is null then return '[]'; end if;
  r := sch_seite_reich(p_id, sd); if r is distinct from reich_von(uid) or politik_rolle(uid) <> 'herrscher' then return '[]'; end if;
  mit := case when k.a_reich = r then k.a_mit when k.b_reich = r then k.b_mit else '{}' end;
  v := (select dorf_id from profiles where id = uid);
  select coalesce(json_agg(json_build_object('reich', w.id, 'name', w.name, 'herrscher', w.herrscher,
      'gunst', gunst_wort(herrscher_gunst_wert(v, w.id)),
      'aussicht', chance_wort(least(90, greatest(15, herrscher_gunst_wert(v, w.id) + 10))),
      'minuten', reise_minuten(coalesce(w.sitz, (select o.id from welt_orte o where o.reich = w.id order by o.einwohner desc limit 1)), s.ort),
      'zu_spaet', now() + make_interval(mins => reise_minuten(coalesce(w.sitz, (select o.id from welt_orte o where o.reich = w.id order by o.einwohner desc limit 1)), s.ort)) > coalesce(s.prep_bis, now() + interval '2 days'),
      'gefragt', b.reich is not null, 'ja', b.ja)), '[]') into out
  from welt_reiche w left join schlacht_beistand b on b.schlacht_id = p_id and b.reich = w.id
  where w.id = any(mit) and w.aufgeloest is null and not exists (select 1 from welt_reiche x where x.id = w.id and x.gruender is not null);
  return out;
end $$;

create or replace function public.krieg_beistand_bitten(p_id bigint, p_reich text) returns json language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); s schlachten; k welt_kriege; sd text; r text; mit text[]; gegen_mit text[]; v bigint; g int; ch int; w welt_reiche; sitz text;
  st numeric; mann int; an timestamptz; txt text; x record; gsd text; st2 numeric; gegner text;
begin
  select * into s from schlachten where id = p_id for update;
  if s.id is null or s.status not in ('angekuendigt', 'vorbereitung') then raise exception 'Für diese Schlacht ist es zu spät.'; end if;
  select * into k from welt_kriege where id = coalesce(s.krieg_id, s.krieg_beitrag);
  if k.id is null then raise exception 'Beistand gibt es nur in einem erklärten Krieg.'; end if;
  sd := sch_seite(p_id, uid); if sd is null then raise exception 'Du gehörst zu keiner Seite dieses Kampfes.'; end if;
  r := sch_seite_reich(p_id, sd);
  if r is distinct from reich_von(uid) or politik_rolle(uid) <> 'herrscher' then raise exception 'Nur wer das Reich führt, kann einen fremden Hof um Truppen bitten.'; end if;
  mit := case when k.a_reich = r then k.a_mit else k.b_mit end; gegen_mit := case when k.a_reich = r then k.b_mit else k.a_mit end;
  gegner := case when k.a_reich = r then k.b_reich else k.a_reich end;
  if not (p_reich = any(mit)) then raise exception 'Dieses Reich steht in diesem Krieg nicht an deiner Seite.'; end if;
  if exists (select 1 from schlacht_beistand where schlacht_id = p_id and reich = p_reich) then raise exception 'Diesen Hof hast du für diese Schlacht schon gefragt.'; end if;
  select * into w from welt_reiche where id = p_reich;
  sitz := coalesce(w.sitz, (select o.id from welt_orte o where o.reich = w.id order by o.einwohner desc limit 1));
  an := now() + make_interval(mins => reise_minuten(sitz, s.ort));
  if an > coalesce(s.prep_bis, now() + interval '2 days') then
    return json_build_object('ok', false, 'text', 'Von ' || ort_name(sitz) || ' bis ' || ort_name(s.ort) || ' sind es ' || round(reise_minuten(sitz, s.ort) / 60.0, 1) || ' Stunden – die Truppen kämen zu spät.');
  end if;
  v := (select dorf_id from profiles where id = uid); g := herrscher_gunst_wert(v, p_reich); ch := least(90, greatest(15, g + 10));
  if random() * 100 < ch then
    st := round(dorf_staerke(sitz) * (0.06 + g / 1000.0), 1); mann := greatest(5, round(st / 0.9));
    insert into schlacht_teilnehmer (schlacht_id, seite, typ, herkunft, name, kaempfer, modus, ankunft)
      values (p_id, sd, 'ort', sitz, 'Truppen aus ' || w.name, mann, 'offen', an);
    insert into schlacht_beistand (schlacht_id, reich, von, ja, staerke) values (p_id, p_reich, uid, true, st);
    perform herrscher_gunst_add(v, p_reich, -8);
    txt := w.herrscher || ' schickt ' || mann || ' Bewaffnete nach ' || ort_name(s.ort) || '. Sie treffen gegen ' || to_char(an at time zone 'Europe/Berlin', 'HH24:MI') || ' Uhr ein.';
    perform welt_ereignis(s.ort, 'krieg', w.name || ' schickt Truppen nach ' || ort_name(s.ort) || '.', interval '1 day');
    -- Die Gegenseite ruft nun ebenfalls ihre Verbündeten
    gsd := case when sd = 'A' then 'V' else 'A' end;
    for x in select ww.* from welt_reiche ww where ww.id = any(gegen_mit) and ww.aufgeloest is null and ww.gruender is null
             and not exists (select 1 from schlacht_beistand b where b.schlacht_id = p_id and b.reich = ww.id) loop
      if random() < 0.6 then
        sitz := coalesce(x.sitz, (select o.id from welt_orte o where o.reich = x.id order by o.einwohner desc limit 1));
        an := now() + make_interval(mins => reise_minuten(sitz, s.ort));
        continue when an > coalesce(s.prep_bis, now() + interval '2 days');
        st2 := round(dorf_staerke(sitz) * 0.05, 1);
        insert into schlacht_teilnehmer (schlacht_id, seite, typ, herkunft, name, kaempfer, modus, ankunft)
          values (p_id, gsd, 'ort', sitz, 'Truppen aus ' || x.name, greatest(5, round(st2 / 0.9)), 'offen', an);
        insert into schlacht_beistand (schlacht_id, reich, von, ja, staerke) values (p_id, x.id, null, true, st2);
        txt := txt || ' Darauf ruft auch ' || (select name from welt_reiche where id = gegner) || ' Hilfe: ' || x.name || ' schickt ' || greatest(5, round(st2 / 0.9)) || ' Mann.';
      end if;
    end loop;
    return json_build_object('ok', true, 'ja', true, 'text', txt);
  else
    insert into schlacht_beistand (schlacht_id, reich, von, ja) values (p_id, p_reich, uid, false);
    perform herrscher_gunst_add(v, p_reich, -2);
    return json_build_object('ok', true, 'ja', false, 'text', w.herrscher || ' lässt ausrichten: Seine Leute werden an den eigenen Grenzen gebraucht. Ein andermal.');
  end if;
end $$;
grant execute on function public.krieg_beistand_info(bigint) to authenticated;
grant execute on function public.krieg_beistand_bitten(bigint, text) to authenticated;
""")
OUT.write_text('\n'.join(_p))
print('159', len('\n'.join(_p)))
