-- 092: Bauplan (erzeugt von tools/m092.py)
create table if not exists eco_bauplan (
  nr int primary key, gebaeude text not null references eco_buildings(id), stufe int not null default 1,
  anzahl int not null default 1, phase int not null, grund text not null);
alter table eco_bauplan enable row level security;
insert into eco_bauplan (nr, gebaeude, stufe, anzahl, phase, grund) values
  (1, 'feld', 1, 1, 1, 'Ohne Feld kein Brot – Essen kommt zuerst.'),
  (2, 'holzfaeller', 1, 1, 1, 'Holz braucht man für fast jeden Bau.'),
  (3, 'wohnhaus', 1, 1, 1, 'Ein festes Haus gibt Platz für neue Leute.'),
  (4, 'steinmetz', 1, 1, 1, 'Stein wird später für jeden größeren Ausbau gebraucht.'),
  (5, 'holzplatz', 1, 1, 1, 'Mehr Lagerplatz für Holz – sonst verfällt, was zu viel ist.'),
  (6, 'scheune', 1, 1, 1, 'Vorräte für den Winter brauchen einen Speicher.'),
  (7, 'wachturm', 1, 1, 1, 'Ein Wachturm warnt früh vor Wölfen und Räubern.'),
  (8, 'holzfaeller', 2, 1, 1, 'Mehr Holz am Tag beschleunigt alles Weitere.'),
  (9, 'wohnhaus', 1, 2, 1, 'Ein zweites Wohnhaus – Platz zum Wachsen.'),
  (10, 'feld', 2, 1, 1, 'Ein größeres Feld ernährt mehr Leute.'),
  (11, 'schmiede', 1, 1, 2, 'Die Schmiede liefert Waren – ab Stufe 3 braucht jeder Ausbau welche.'),
  (12, 'steinmetz', 2, 1, 2, 'Mehr Stein für die ersten Steinbauten.'),
  (13, 'foersterei', 1, 1, 2, 'Der Förster pflanzt nach: dauerhaft mehr Holz.'),
  (14, 'saegewerk', 1, 1, 2, 'Das Sägewerk beschleunigt jeden Bau.'),
  (15, 'steinbruch', 1, 1, 2, 'Ein Steinbruch bringt viel mehr Stein als der Steinmetz allein.'),
  (16, 'lagerhaus', 1, 1, 2, 'Das Lagerhaus fasst von allem mehr – auch Waren.'),
  (17, 'wohnhaus', 2, 1, 2, 'Ausbauen bringt mehr Platz als ein neues Haus und spart Bauplätze.'),
  (18, 'holzplatz', 2, 1, 2, 'Für die großen Bauten muss mehr Holz ins Lager passen.'),
  (19, 'palisade', 1, 1, 2, 'Ein Ring aus Pfählen hält Wölfe und Gesindel fern.'),
  (20, 'markt', 1, 1, 3, 'Der Markt lockt Händler und neue Leute an.'),
  (21, 'langhaus', 2, 1, 3, 'Das Herz des Dorfes – mehr Platz und bessere Stimmung.'),
  (22, 'wohnhaus', 1, 3, 3, 'Ein drittes Wohnhaus für die wachsende Gemeinde.'),
  (23, 'scheune', 2, 1, 3, 'Größere Vorräte für lange Winter.'),
  (24, 'holzfaeller', 3, 1, 3, 'Noch mehr Holz für die Steinbauten.'),
  (25, 'feld', 3, 1, 3, 'Mehr Ernte für mehr Leute.'),
  (26, 'gasthaus', 1, 1, 3, 'Das Gasthaus hebt die Stimmung und zieht Leute an.'),
  (27, 'steinbruch', 2, 1, 3, 'Mehr Stein für Mauern und Steinhäuser.'),
  (28, 'schmiede', 2, 1, 3, 'Mehr Waren für die höheren Ausbaustufen.'),
  (29, 'wohnhaus', 2, 2, 3, 'Auch das zweite Wohnhaus ausbauen.'),
  (30, 'lagerhaus', 2, 1, 3, 'Mehr Lagerplatz für die großen Vorhaben.'),
  (31, 'steinhaus', 1, 1, 3, 'Ein Steinhaus bietet viel Platz auf einem Bauplatz.'),
  (32, 'saegewerk', 2, 1, 4, 'Schneller bauen.'),
  (33, 'foersterei', 2, 1, 4, 'Dauerhaft mehr Holz.'),
  (34, 'wachturm', 2, 1, 4, 'Bessere Wache, mehr Schutz.'),
  (35, 'steinmetz', 3, 1, 4, 'Mehr Stein für die Festigung.'),
  (36, 'holzplatz', 3, 1, 4, 'Holz für die großen Ausbauten.'),
  (37, 'langhaus', 3, 1, 4, 'Mehr Platz und Ansehen für das Dorf.'),
  (38, 'kaserne', 1, 1, 4, 'Eine Kaserne macht das Dorf wehrhaft.'),
  (39, 'wohnhaus', 3, 1, 4, 'Wohnhäuser wachsen am günstigsten.'),
  (40, 'markt', 2, 1, 4, 'Mehr Handel, mehr Zuzug.'),
  (41, 'gasthaus', 2, 1, 4, 'Mehr Stimmung im Dorf.'),
  (42, 'steinmauer', 1, 1, 4, 'Eine Mauer aus Stein – erst damit ist ein Ort wirklich sicher.'),
  (43, 'wohnhaus', 2, 3, 4, 'Auch das dritte Wohnhaus ausbauen.'),
  (44, 'wohnhaus', 3, 2, 4, 'Mehr Platz, ohne neue Bauplätze zu verbrauchen.'),
  (45, 'steinhaus', 2, 1, 4, 'Mehr Platz im Steinhaus.'),
  (46, 'lagerhaus', 3, 1, 4, 'Platz für die Stufe-4-Ausbauten.'),
  (47, 'feld', 4, 1, 5, 'Volle Speicher für ein großes Dorf.'),
  (48, 'holzfaeller', 4, 1, 5, 'Holz für die letzten großen Bauten.'),
  (49, 'steinbruch', 3, 1, 5, 'Stein für die Steinmauern der Gebäude.'),
  (50, 'schmiede', 3, 1, 5, 'Waren für die höchsten Stufen.'),
  (51, 'scheune', 3, 1, 5, 'Vorräte für ein großes Dorf.'),
  (52, 'langhaus', 4, 1, 5, 'Das Langhaus wird zur Halle.'),
  (53, 'wohnhaus', 4, 1, 5, 'Mehr Platz für alle.'),
  (54, 'wohnhaus', 3, 3, 5, 'Mehr Platz für alle.'),
  (55, 'steinhaus', 3, 1, 5, 'Mehr Platz für alle.'),
  (56, 'kaserne', 2, 1, 5, 'Mehr Schutz.'),
  (57, 'wachturm', 3, 1, 5, 'Mehr Schutz.'),
  (58, 'markt', 3, 1, 5, 'Mehr Handel.'),
  (59, 'gasthaus', 3, 1, 5, 'Mehr Stimmung.'),
  (60, 'holzplatz', 4, 1, 5, 'Lagerplatz für die letzten Stufen.')
on conflict (nr) do update set gebaeude = excluded.gebaeude, stufe = excluded.stufe, anzahl = excluded.anzahl, phase = excluded.phase, grund = excluded.grund;
create or replace function eco_plan_offen(p_v bigint)
returns table(nr int, gebaeude text, stufe int, anzahl int, phase int, grund text, rang int)
language sql stable security definer set search_path = public as $$
  -- Stand eines Dorfes: jedes Gebäude mit seiner Stufe; was schon auf der Bauliste steht, zählt mit
  with lv as (
    select el->>0 as typ, greatest(eco_lvl(e.stufen, (el->>1)::int),
           coalesce((select max(q.stufe) from village_projects q where q.village_id = p_v and q.status in ('geplant','im_bau') and q.art = 'ausbau' and q.plot = (el->>1)::int), 0)) as lv
      from villages v join village_eco e on e.village_id = v.id, jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) el where v.id = p_v
    union all
    select q.gebaeude, 1 from village_projects q where q.village_id = p_v and q.status in ('geplant','im_bau') and q.art = 'neu')
  select bp.nr, bp.gebaeude, bp.stufe, bp.anzahl, bp.phase, bp.grund, (row_number() over (order by bp.nr) - 1)::int
    from eco_bauplan bp
   where (select count(*) from lv where lv.typ = bp.gebaeude and lv.lv >= bp.stufe) < bp.anzahl
   order by bp.nr;
$$;
revoke all on function eco_plan_offen(bigint) from public, anon, authenticated;
CREATE OR REPLACE FUNCTION public.eco_candidates(p_v bigint, r jsonb, res jsonb, stim numeric, hunger integer, p_limit integer DEFAULT 6)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v villages; e village_eco; b eco_buildings; lay record; acc jsonb := '[]'; s numeric; fs numeric; grund text; plot int; ids bigint[]; nm text;
  essen numeric := (r->>'essen')::numeric; netto_n numeric := (r->'p'->>'nahrung')::numeric + (r->'b'->>'nahrung')::numeric - essen - coalesce((r->'aushilfe'->>'nahrung')::numeric, 0);
  tage numeric := (res->>'nahrung')::numeric / greatest(0.1, essen * 24); frei numeric := (r->>'wohnraum')::numeric - (r->>'bewohner')::numeric;
  voll boolean; vs text; kost jsonb; lv int; cnt int; types text[];
  offen jsonb; st jsonb; rest_neu int; frei_plots int; not_essen boolean; dr boolean; plan_geb text[];
begin
  select * into v from villages where id = p_v; select * into e from village_eco where village_id = p_v;
  select coalesce(array_agg(x->>0), '{}') into types from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) x;
  voll := exists (select 1 from jsonb_each_text(res) x(k, val) where (r->'cap'->>k) is not null and val::numeric > 0.85 * (r->'cap'->>k)::numeric
    and (k in ('holz','stein') or (k = 'nahrung' and r->>'season' in ('sommer','herbst'))));
  vs := case when e.vorschlag is not null and (e.vorschlag->>'bis')::timestamptz > now() then e.vorschlag->>'gebaeude' end;
  -- Bauplan: offene Schritte in Reihenfolge; wie viele neue Gebäude der Plan noch braucht und wie viele Bauplätze frei sind
  select coalesce(jsonb_agg(to_jsonb(o) order by o.nr), '[]'::jsonb) into offen from eco_plan_offen(p_v) o;
  select coalesce(array_agg(distinct bp.gebaeude), '{}') into plan_geb from eco_bauplan bp;
  select count(*) into rest_neu from jsonb_array_elements(offen) o where (o->>'stufe')::int = 1 and o->>'gebaeude' not in ('palisade', 'steinmauer');
  select count(*) into frei_plots from eco_plots p where p.id < 90
    and not exists (select 1 from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) x where (x->>1)::int = p.id)
    and not exists (select 1 from village_projects q where q.village_id = p_v and q.status in ('geplant','im_bau') and q.plot = p.id);
  not_essen := hunger > 0 or (netto_n < 0 and tage < 3);
  for b in select * from eco_buildings loop
    continue when not b.mehrfach and b.id = any(types);
    continue when not (b.benoetigt <@ types);
    continue when exists (select 1 from village_projects p where p.village_id = p_v and p.status in ('geplant','im_bau') and p.gebaeude = b.id and p.art = 'neu');
    if b.id in ('palisade', 'steinmauer') then
      plot := case b.id when 'palisade' then 90 else 91 end;
      continue when exists (select 1 from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) x where (x->>1)::int = (case b.id when 'palisade' then 90 else 91 end))
        or exists (select 1 from village_projects q where q.village_id = p_v and q.status in ('geplant','im_bau') and q.plot = (case b.id when 'palisade' then 90 else 91 end));
    else
    select p.id into plot from eco_plots p
      where p.id < 90 and not exists (select 1 from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) x where (x->>1)::int = p.id)
        and not exists (select 1 from village_projects q where q.village_id = p_v and q.status in ('geplant','im_bau') and q.plot = p.id)
        and eco_size(p.size) >= eco_size(b.size)
      order by eco_size(p.size), case when b.laut then -p.id else p.id end limit 1;
    end if;
    continue when plot is null;
    select array_agg(n.id) into ids from npcs n join eco_jobs j on j.job = n.job where n.village_id = p_v and j.gebaeude = b.id;
    cnt := coalesce(array_length(ids, 1), 0); s := 0; grund := null; nm := null;
    if cnt > 0 and not (b.id = any(types)) then s := s + 25 * cnt; nm := eco_names(ids);
      grund := nm || case when cnt = 1 then ' hat' else ' haben' end || ' dafür bisher keinen richtigen Arbeitsplatz.'; end if;
    if b.rolle = 'nahrung' and (netto_n < 0 or tage < 3 or hunger > 0) and (cnt > 0 or b.id = 'feld') then s := s + 30 + case when hunger > 0 then 20 else 0 end; grund := coalesce(grund, 'Es wird mehr gegessen, als hereinkommt.'); end if;
    if b.rolle = 'wohnen' then
      if frei <= 1 then s := s + 45 + case when b.id = 'wohnhaus' and (res->>'stein')::numeric >= 10 then 8 else 0 end; grund := 'In den Häusern wird es eng.';
      elsif frei <= 3 then s := s + 8; grund := 'Damit Platz ist, wenn jemand herziehen will.'; else s := s - 30; end if;
    end if;
    if b.rolle = 'lager' and voll then s := s + 25; grund := coalesce(grund, 'Die Lager sind fast voll – was mehr kommt, verdirbt.'); end if;
    if b.rolle = 'lager' and not voll then s := s - 5; end if;
    if b.rolle = 'gemeinschaft' then s := s + case when stim < 55 then 20 else 3 end + b.zuzug * 3; if stim < 55 then grund := coalesce(grund, 'Die Stimmung im Dorf ist gedrückt.'); end if; end if;
    if b.rolle = 'schutz' then s := s + 4 + case when (r->>'bewohner')::int >= 10 then 8 else 0 end; grund := coalesce(grund, 'Ein sicheres Gefühl schadet nie.'); end if;
    if b.id = 'palisade' then s := s + case when (r->>'bewohner')::int >= 8 then 8 else -12 end
      + case when exists (select 1 from dorf_ereignisse de where de.village_id = p_v and de.vorlage in ('woelfe', 'fluechtlinge', 'raeuber_nacht', 'banditen_weg') and de.created_at > now() - interval '30 days') then 18 else 0 end;
      grund := 'Ein Ring aus Pfählen hält Wölfe und Gesindel fern.'; end if;
    if b.id = 'steinmauer' then s := s + case when cardinality(types) >= 12 then 6 else -25 end; grund := 'Eine Mauer aus Stein – erst damit ist ein Ort wirklich sicher.'; end if;
    if cnt = 0 and b.rolle not in ('wohnen','lager','schutz') and b.id <> 'feld' then
      if frei >= 2 then s := s + 3; grund := coalesce(grund, 'Vielleicht zieht so jemand her, der dort arbeiten will.'); else s := s - 15; end if;
    end if;
    if b.id = 'feld' and cnt = 0 then s := s - 10; end if;
    if b.id = 'feld' and b.id = any(types) then s := s - 15; end if;
    kost := eco_kosten(b, 1);
    continue when exists (select 1 from jsonb_each_text(kost) x(k, val) where val::numeric > coalesce((r->'cap'->>k)::numeric, 9999));
    s := s - (coalesce((kost->>'holz')::numeric, 0) + coalesce((kost->>'stein')::numeric, 0) * 1.5 + coalesce((kost->>'waren')::numeric, 0) * 3) / 15;
    -- Reihenfolge: Dringendes > Bauplan > Werkstatt für Leute ohne Arbeitsplatz (wenn Platz bleibt) > Rest
    select o into st from jsonb_array_elements(offen) o where o->>'gebaeude' = b.id and (o->>'stufe')::int = 1 order by (o->>'rang')::int limit 1;
    dr := false;
    if not_essen and b.rolle = 'nahrung' and (cnt > 0 or b.id = 'feld') then
      fs := 400 + s; dr := true; grund := case when hunger > 0 then 'Dringend: Im Dorf wird gehungert.' else 'Dringend: Es wird mehr gegessen, als hereinkommt.' end;
    elsif frei < 0 and b.rolle = 'wohnen' then
      fs := 380 + s / 10; dr := true; grund := 'Dringend: Es leben mehr Leute im Dorf, als Betten da sind.';
    elsif st is not null then
      fs := 300 - 3 * (st->>'rang')::int;
      grund := (st->>'grund') || case when nm is not null then ' ' || nm || case when cnt = 1 then ' bekommt' else ' bekommen' end || ' dort Arbeit.' else '' end;
    elsif nm is not null and frei_plots - 1 >= rest_neu then
      fs := 298.5 + s / 1000; grund := grund || ' Dafür bleibt genug Platz für den Bauplan.';
    else
      fs := least(s, 110) + random() * 6; st := null;
    end if;
    if vs = b.id then fs := fs + 40; grund := 'Ein Vorschlag aus dem Dorf.'; end if;
    acc := acc || jsonb_build_object('art', 'neu', 'gebaeude', b.id, 'name', b.name, 'plot', plot, 'stufe', 1, 'kosten', kost, 'arbeit', b.arbeit, 'score', round(fs, 1),
      'grund', coalesce(grund, 'Das Dorf wächst.'), 'plan', (st->>'nr')::int, 'phase', (st->>'phase')::int, 'dringend', dr);
  end loop;
  for lay in select x->>0 as typ, (x->>1)::int as plot from jsonb_array_elements(coalesce(v.layout, '[]'::jsonb)) x loop
    select * into b from eco_buildings where id = lay.typ; continue when b.id is null;
    lv := eco_lvl(e.stufen, lay.plot); continue when lv >= b.max_stufe;
    continue when exists (select 1 from village_projects p where p.village_id = p_v and p.status in ('geplant','im_bau') and p.plot = lay.plot);
    select array_agg(n.id) into ids from npcs n join eco_jobs j on j.job = n.job where n.village_id = p_v and j.gebaeude = b.id;
    cnt := coalesce(array_length(ids, 1), 0); s := -6 * lv; grund := null;
    if cnt > 0 and b.rolle not in ('wohnen','lager') then s := s + 8 + 6 * cnt; grund := eco_names(ids) || case when cnt = 1 then ' könnte' else ' könnten' end || ' dort mehr schaffen.'; end if;
    if b.rolle = 'nahrung' and cnt > 0 and (netto_n < 0 or tage < 3) then s := s + 20; grund := 'Es wird mehr gegessen, als hereinkommt.'; end if;
    if b.wohnraum > 0 and frei <= 1 then s := s + 30; grund := 'In den Häusern wird es eng.'; end if;
    if b.rolle = 'lager' and voll then s := s + 22; grund := 'Die Lager sind fast voll.'; end if;
    if b.stimmung > 0 and stim < 55 then s := s + 10; grund := coalesce(grund, 'Die Stimmung im Dorf ist gedrückt.'); end if;
    kost := eco_kosten(b, lv + 1);
    continue when exists (select 1 from jsonb_each_text(kost) x(k, val) where val::numeric > coalesce((r->'cap'->>k)::numeric, 9999));
    s := s - (coalesce((kost->>'holz')::numeric, 0) + coalesce((kost->>'stein')::numeric, 0) * 1.5 + coalesce((kost->>'waren')::numeric, 0) * 3) / 15;
    select o into st from jsonb_array_elements(offen) o where o->>'gebaeude' = b.id and (o->>'stufe')::int = lv + 1 order by (o->>'rang')::int limit 1;
    dr := false;
    if not_essen and b.rolle = 'nahrung' and cnt > 0 then
      fs := 400 + s; dr := true; grund := 'Dringend: Es wird mehr gegessen, als hereinkommt.';
    elsif frei < 0 and b.wohnraum > 0 then
      fs := 380 + s / 10; dr := true; grund := 'Dringend: Es leben mehr Leute im Dorf, als Betten da sind.';
    elsif st is not null then
      fs := 300 - 3 * (st->>'rang')::int; grund := st->>'grund';
    elsif b.id = any(plan_geb) and not exists (select 1 from jsonb_array_elements(offen) o where o->>'gebaeude' = b.id) then
      -- Plan für dieses Gebäude erfüllt: danach reihum weiter ausbauen, niedrige Stufen zuerst
      fs := 120 - 12 * lv; st := null;
    else
      fs := least(s, 110) + random() * 6; st := null;
    end if;
    if vs = b.id then fs := fs + 35; grund := 'Ein Vorschlag aus dem Dorf.'; end if;
    acc := acc || jsonb_build_object('art', 'ausbau', 'gebaeude', b.id, 'name', b.name, 'plot', lay.plot, 'stufe', lv + 1, 'kosten', kost, 'arbeit', ceil(b.arbeit * power(1.5, lv)), 'score', round(fs, 1),
      'grund', coalesce(grund, 'Ausbau auf Stufe ' || (lv + 1) || ' – macht das Gebäude stärker.'), 'plan', (st->>'nr')::int, 'phase', (st->>'phase')::int, 'dringend', dr);
  end loop;
  return (select coalesce(jsonb_agg(x order by (x->>'score')::numeric desc), '[]'::jsonb) from (select x from jsonb_array_elements(acc) x order by (x->>'score')::numeric desc limit p_limit) y);
end;
$function$;
do $p$ declare d text; begin
  d := pg_get_functiondef('public.eco_tick(bigint)'::regprocedure);
  if position($n0$    -- Ohne Spieler als Dorfmeister plant der Rat nur ab und zu etwas Neues (frühestens zwei Tage nach dem letzten Bau,
    -- dann im Schnitt alle paar Tage; jedes Dorf hat dabei seinen eigenen Tatendrang)
    if pr.id is null and (meister or (random() < 0.02 * (0.4 + (abs(hashtext('tatendrang' || p_v::text)) % 100) / 100.0)
        and not exists (select 1 from village_projects vp where vp.village_id = p_v and vp.status = 'fertig' and vp.done_at > t - interval '2 days'))) then
      c := eco_candidates(p_v, r, jsonb_build_object('holz', holz, 'stein', stein, 'nahrung', nahrung, 'waren', waren), stim, hunger, 4);
      select coalesce(jsonb_agg(z.y order by z.o), '[]'::jsonb) into c from (select y, o from jsonb_array_elements(c) with ordinality q(y, o)
        where not exists (select 1 from village_projects vp where vp.village_id = p_v and vp.status = 'verworfen' and vp.gebaeude = y->>'gebaeude'
          and vp.stufe = (y->>'stufe')::int and vp.created_at > t - interval '8 days') order by o limit 1) z;
$n0$ in d) = 0 then
    if position($o0$    if pr.id is null then
      c := eco_candidates(p_v, r, jsonb_build_object('holz', holz, 'stein', stein, 'nahrung', nahrung, 'waren', waren), stim, hunger, 1);
$o0$ in d) = 0 then raise exception 'Patch eco_tick(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    if pr.id is null then
      c := eco_candidates(p_v, r, jsonb_build_object('holz', holz, 'stein', stein, 'nahrung', nahrung, 'waren', waren), stim, hunger, 1);
$o0$, $n0$    -- Ohne Spieler als Dorfmeister plant der Rat nur ab und zu etwas Neues (frühestens zwei Tage nach dem letzten Bau,
    -- dann im Schnitt alle paar Tage; jedes Dorf hat dabei seinen eigenen Tatendrang)
    if pr.id is null and (meister or (random() < 0.02 * (0.4 + (abs(hashtext('tatendrang' || p_v::text)) % 100) / 100.0)
        and not exists (select 1 from village_projects vp where vp.village_id = p_v and vp.status = 'fertig' and vp.done_at > t - interval '2 days'))) then
      c := eco_candidates(p_v, r, jsonb_build_object('holz', holz, 'stein', stein, 'nahrung', nahrung, 'waren', waren), stim, hunger, 4);
      select coalesce(jsonb_agg(z.y order by z.o), '[]'::jsonb) into c from (select y, o from jsonb_array_elements(c) with ordinality q(y, o)
        where not exists (select 1 from village_projects vp where vp.village_id = p_v and vp.status = 'verworfen' and vp.gebaeude = y->>'gebaeude'
          and vp.stufe = (y->>'stufe')::int and vp.created_at > t - interval '8 days') order by o limit 1) z;
$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$    'optionen', (select coalesce(json_agg(json_build_object('gebaeude', x->>'gebaeude', 'name', x->>'name', 'art', x->>'art', 'stufe', (x->>'stufe')::int, 'plot', (x->>'plot')::int,
                'plan', (x->>'plan')::int, 'phase', (x->>'phase')::int, 'dringend', coalesce((x->>'dringend')::boolean, false),
$n0$ in d) = 0 then
    if position($o0$    'optionen', (select coalesce(json_agg(json_build_object('gebaeude', x->>'gebaeude', 'name', x->>'name', 'art', x->>'art', 'stufe', (x->>'stufe')::int, 'plot', (x->>'plot')::int,
$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    'optionen', (select coalesce(json_agg(json_build_object('gebaeude', x->>'gebaeude', 'name', x->>'name', 'art', x->>'art', 'stufe', (x->>'stufe')::int, 'plot', (x->>'plot')::int,
$o0$, $n0$    'optionen', (select coalesce(json_agg(json_build_object('gebaeude', x->>'gebaeude', 'name', x->>'name', 'art', x->>'art', 'stufe', (x->>'stufe')::int, 'plot', (x->>'plot')::int,
                'plan', (x->>'plan')::int, 'phase', (x->>'phase')::int, 'dringend', coalesce((x->>'dringend')::boolean, false),
$n0$);
  end if;
  if position($n1$                'empfohlen', o <= 3) order by o), '[]'::json)
              from jsonb_array_elements(c) with ordinality t(x, o) join eco_buildings b on b.id = x->>'gebaeude'),
    -- der ganze Bauplan mit Haken
    'bauplan', (with offn as (select nr from eco_plan_offen(vid))
                select json_agg(json_build_object('nr', bp.nr, 'name', bb.name, 'stufe', bp.stufe, 'anzahl', bp.anzahl, 'phase', bp.phase, 'grund', bp.grund,
                  'erledigt', not exists (select 1 from offn where offn.nr = bp.nr)) order by bp.nr) from eco_bauplan bp join eco_buildings bb on bb.id = bp.gebaeude),$n1$ in d) = 0 then
    if position($o1$                'empfohlen', (x->>'score')::numeric >= 15) order by (x->>'score')::numeric desc), '[]'::json)
              from jsonb_array_elements(c) x join eco_buildings b on b.id = x->>'gebaeude'),$o1$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 1 fehlt'; end if;
    d := replace(d, $o1$                'empfohlen', (x->>'score')::numeric >= 15) order by (x->>'score')::numeric desc), '[]'::json)
              from jsonb_array_elements(c) x join eco_buildings b on b.id = x->>'gebaeude'),$o1$, $n1$                'empfohlen', o <= 3) order by o), '[]'::json)
              from jsonb_array_elements(c) with ordinality t(x, o) join eco_buildings b on b.id = x->>'gebaeude'),
    -- der ganze Bauplan mit Haken
    'bauplan', (with offn as (select nr from eco_plan_offen(vid))
                select json_agg(json_build_object('nr', bp.nr, 'name', bb.name, 'stufe', bp.stufe, 'anzahl', bp.anzahl, 'phase', bp.phase, 'grund', bp.grund,
                  'erledigt', not exists (select 1 from offn where offn.nr = bp.nr)) order by bp.nr) from eco_bauplan bp join eco_buildings bb on bb.id = bp.gebaeude),$n1$);
  end if;
  execute d;
end $p$;
