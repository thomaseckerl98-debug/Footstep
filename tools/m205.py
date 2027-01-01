# Erzeugt migrations/205_natur_werk.sql: Pflanzen und Tiere im Fundbuch, gemeinsames Werk aller Spieler
import pathlib
from m036 import A, patch, parts as _p
_p.clear()
q = lambda s: 'null' if s is None else "'" + s.replace("'", "''") + "'"
# id|Form|Name|Farbe1|Farbe2|Jahreszeiten (f s h w)|wo (wald wiese hang dorf wasser)|Satz
N = [l.split('|') for l in '''buntspecht|vogel|Buntspecht|#2a2626|#c03a30|fshw|wald|Er klopft, hört zu und klopft noch einmal. Als würde er auf Antwort warten.
rotkehlchen|vogel|Rotkehlchen|#7a6448|#d8702e|fshw|wald,dorf|Es setzt sich auf den Spatenstiel, sobald du kurz weggehst.
zaunkoenig|vogel|Zaunkönig|#7a5a3a|#5a4028|fshw|dorf,wald|Kleiner als ein Ei und lauter als der Schmied.
eisvogel|vogel|Eisvogel|#2a7a9a|#d8802e|fsh|wasser|Ein blauer Strich über dem Bach. Du hast ihn mehr geahnt als gesehen.
kranich|vogel|Kranich|#a8acb4|#3a3a40|fh|wiese|Zwei standen im Nebel und verbeugten sich voreinander.
schneeammer|vogel|Schneeammer|#e8ecf0|#8a6a4a|w|hang,wiese|Im Flug sieht ein ganzer Schwarm aus wie Schnee, der es sich anders überlegt.
eule|vogel|Waldkauz|#8a7458|#5a4630|fshw|dorf,wald|Er saß im Scheunentor und hat dich länger angesehen als du ihn.
storch|vogel|Weißstorch|#eef0ee|#c8502e|fs|wiese,dorf|Er klappert vom Dach des Langhauses, als hätte er es gebaut.
fuchs|tier|Fuchs|#c8682e|#f0e8dc|fshw|wald,wiese|Er blieb stehen, sah dich an und ging dann weiter. Ganz ohne Eile.
hase|tier|Feldhase|#a08460|#e8dcc4|fshw|wiese|Erst als er sprang, hast du gemerkt, dass der Erdklumpen Ohren hat.
igel|tier|Igel|#7a6450|#4a3a2c|fsh|dorf,wald|Er schmatzt beim Essen. Sehr.
reh|tier|Reh|#a8703e|#e8dcc4|fshw|wald,wiese|Ihr habt beide die Luft angehalten.
eichhorn|tier|Eichhörnchen|#a8502a|#f0dcc4|fshw|wald|Es hat eine Nuss vergraben und dann dreimal nachgesehen, ob du geschaut hast.
dachs|tier|Dachs|#5a5a5e|#eeeeea|fsh|wald,hang|Er fegt tatsächlich vor seiner Höhle.
steinbock|tier|Steinbock|#8a7862|#4a3e32|fshw|hang|Er stand auf einem Stein, auf dem eigentlich kein Platz war.
hermelin|tier|Hermelin|#eef0f2|#2a2626|w|hang,wiese|Nur die schwarze Schwanzspitze hat es verraten.
biber|tier|Biber|#6a4a30|#4a3422|fshw|wasser|Sein Damm hält besser als eurer. Das sollte man dem Zimmermann nicht sagen.
forelle|fisch|Bachforelle|#8a8a5a|#c05a3a|fshw|wasser|Sie steht ganz still gegen die Strömung, als hätte sie es sich überlegt.
hecht|fisch|Hecht|#5a7a4a|#c8c090|fshw|wasser|Er sah aus wie ein Ast, bis der Ast sich umdrehte.
aal|fisch|Flussaal|#4a4a3a|#a8a070|sh|wasser|Er soll den ganzen Weg vom Meer gekommen sein. Er wirkte auch müde.
saibling|fisch|Saibling|#4a6a7a|#d8603a|hw|wasser,hang|Im kältesten Wasser trägt er die wärmsten Farben.
zitronenfalter|falter|Zitronenfalter|#e0d050|#c8b030|fs|wiese,wald|Der Erste im Jahr. Alle im Dorf tun so, als hätten sie ihn zuerst gesehen.
pfauenauge|falter|Tagpfauenauge|#b0482e|#3a5a9a|fsh|wiese,dorf|Es saß mit offenen Flügeln auf der Wäsche und sah sehr zufrieden aus.
blaeuling|falter|Bläuling|#6a90c8|#e0e4ec|s|wiese,hang|Ein Dutzend von ihnen trank aus einer Pfütze, wie Gäste an einem Tisch.
libelle|falter|Prachtlibelle|#2e6a8a|#8ac0c8|s|wasser|Sie landete auf deiner Hand und hielt dich offenbar für einen Halm.
leberbluemchen|blume|Leberblümchen|#6a78c8|#eef0e0|f|wald|Blau, bevor sonst überhaupt etwas eine Farbe hat.
schluesselblume|blume|Schlüsselblume|#e8d048|#d08a2e|f|wiese|Die Kinder probieren sie an jeder Tür aus.
klatschmohn|blume|Klatschmohn|#c83a2e|#2a2026|s|wiese|Ein Windstoß, und er ist verblüht. Morgen steht ein neuer da.
arnika|blume|Arnika|#e0a030|#a8702a|s|hang,wiese|Hilft gegen Beulen. Wächst passenderweise dort, wo man stolpert.
silberdistel|blume|Silberdistel|#e0dcc8|#a89868|sh|hang|Schließt sie sich, kommt Regen. Der Hirte schwört darauf.
herbstzeitlose|blume|Herbstzeitlose|#b888c0|#e8c048|h|wiese|Schön und giftig. Man sieht sie an und lässt sie stehen.
christrose|blume|Christrose|#eef0ea|#c8c048|w|wald,hang|Sie blüht im Schnee und macht kein Aufheben darum.
huflattich|blume|Huflattich|#e8c838|#b8902a|fw|hang,dorf|Gelb auf nacktem Schotter. Gut gegen Husten und gegen Trübsinn.
efeu|blume|Blühender Efeu|#a8b050|#4a6a3a|h|dorf,wald|Wenn sonst nichts mehr blüht, summt es hier noch.
steinpilz|pilz|Steinpilz|#8a5a34|#e8dcc0|sh|wald|Du hast dir die Stelle gemerkt und niemandem gesagt, dass es eine gibt.
fliegenpilz|pilz|Fliegenpilz|#c0302a|#f4f0e8|sh|wald|Nicht zum Essen. Nur zum Freuen.
austernpilz|pilz|Austernseitling|#8a8a94|#d8d4cc|hw|wald|Er wächst, wenn es friert, an einem Stamm, den alle für tot hielten.
frosch|frosch|Laubfrosch|#6aa03e|#e8ecd0|fs|wasser,wiese|So groß wie dein Daumen, mit einer Stimme wie ein Fuhrwerk.
salamander|frosch|Feuersalamander|#26242a|#e8b82e|fsh|wald,wasser|Er ging langsam über den Weg, und du hast gewartet, bis er drüben war.
marienkaefer|kaefer|Marienkäfer|#c8342a|#26242a|fsh|wiese,dorf|Sieben Punkte. Du hast nachgezählt, zweimal.
hirschkaefer|kaefer|Hirschkäfer|#4a2a1e|#2a1a14|s|wald|Er trägt ein Geweih und weiß offenbar nicht recht, wohin damit.'''.split('\n')]
assert all(len(n)==8 for n in N)
jz = dict(f='fruehling', s='sommer', h='herbst', w='winter'); arr = lambda l: "array[" + ', '.join(q(x) for x in l) + "]"
A("""create table if not exists public.natur_arten (id text primary key, form text not null, name text not null, f1 text not null, f2 text not null, jz text[] not null, wo text[] not null, text text not null, sort int not null default 0);
create table if not exists public.natur_funde (player_id uuid not null references public.profiles(id) on delete cascade, art text not null references public.natur_arten(id), anzahl int not null default 1, ort text, jz text, at timestamptz not null default now(), primary key (player_id, art));
alter table public.natur_arten enable row level security; alter table public.natur_funde enable row level security; revoke all on public.natur_arten, public.natur_funde from anon, authenticated;
""")
A('insert into public.natur_arten values\n' + ',\n'.join('(' + ', '.join([q(a),q(b),q(c),q(d),q(e),arr([jz[x] for x in f]),arr(g.split(',')),q(h),str(i)]) + ')' for i,(a,b,c,d,e,f,g,h) in enumerate(N)) + '\non conflict (id) do nothing;\n')
A("""-- Nach jeder Arbeit von mindestens einer Stunde fällt einem etwas auf: zuerst Unbekanntes, das zu Jahreszeit und Tätigkeit passt
create or replace function public.natur_entdecken(p_uid uuid, p_art text, p_h numeric) returns jsonb language plpgsql security definer set search_path to 'public' as $f$
declare orte text[] := case when p_art in ('holz', 'jagd') then array['wald', 'wasser'] when p_art in ('kraeuter', 'feld') then array['wiese', 'wasser'] when p_art in ('klettern', 'stein') then array['hang', 'wasser'] else array['dorf'] end;
  a natur_arten; neu boolean;
begin
  if p_h < 1 then return '{}'; end if;
  select x.* into a from natur_arten x where jahreszeit(now()) = any(x.jz) and x.wo && orte order by exists (select 1 from natur_funde f where f.player_id = p_uid and f.art = x.id), random() limit 1;
  if a.id is null then return '{}'; end if;
  neu := not exists (select 1 from natur_funde f where f.player_id = p_uid and f.art = a.id);
  insert into natur_funde (player_id, art, ort, jz) values (p_uid, a.id, ort_name(heim_ort(p_uid)), jahreszeit(now())) on conflict (player_id, art) do update set anzahl = natur_funde.anzahl + 1;
  return jsonb_build_object('natur', jsonb_build_object('id', a.id, 'form', a.form, 'name', a.name, 'f1', a.f1, 'f2', a.f2, 'text', a.text, 'neu', neu, 'gesehen', (select count(*) from natur_funde where player_id = p_uid), 'gesamt', (select count(*) from natur_arten)));
exception when others then perform tick_fehler_merken('natur_entdecken', sqlerrm); return '{}';
end $f$;
revoke all on function public.natur_entdecken(uuid, text, numeric) from public, anon, authenticated;
""")
patch('beschaeftigung_abschluss(uuid,boolean)', [("'mit', nm, 'beruf_x2', bf = 2);", "'mit', nm, 'beruf_x2', bf = 2) || natur_entdecken(p_uid, a.id, h);")])
patch('fundbuch_liste()', [("    'geschichten', (select", """    'natur', (select json_agg(case when f.art is null then json_build_object('form', a.form, 'jz', a.jz, 'wo', a.wo) else json_build_object('form', a.form, 'name', a.name, 'f1', a.f1, 'f2', a.f2, 'text', a.text, 'ort', f.ort, 'anzahl', f.anzahl) end order by a.sort) from natur_arten a left join natur_funde f on f.art = a.id and f.player_id = auth.uid()),
    'geschichten', (select""")])
W = [
('bruecke','Die Brücke der Nachbarn','Seit Menschengedenken watet man hier durch den Fluss oder geht einen halben Tag außen herum. Jetzt liegen die ersten Pfähle am Ufer, und aus allen Himmelsrichtungen kommen Leute mit etwas unter dem Arm.',dict(holz=160,stein=90),'Die Brücke steht. Der Erste, der hinüberging, war ein Hund. Danach stritten sich drei Dörfer, wer Zweiter war.'),
('rasthaus','Das Rasthaus am Kreuzweg','Ein Dach, ein Herd und eine Tür, die nie abgeschlossen wird. So steht es auf dem Brett, das jemand in den leeren Acker gerammt hat. Darunter haben schon viele ihren Namen geschrieben.',dict(holz=190,stein=70,nahrung=120),'Im Rasthaus brennt Licht. Wer kommt, legt ein Scheit nach, und wer geht, lässt etwas im Topf.'),
('turm','Der Turm mit der Glocke','Von diesem Hügel sieht man drei Täler. Wenn einmal etwas geschieht, soll man es überall hören können, und wenn nichts geschieht, läutet man eben zum Feierabend.',dict(holz=120,stein=220,waren=40),'Am ersten Abend läutete die Glocke dreimal. In jedem Dorf ringsum kamen die Leute vor die Tür und winkten, obwohl man sich gar nicht sehen konnte.'),
('tisch','Der lange Tisch','Jemand hat gefragt, wie lang ein Tisch sein müsste, damit alle daran Platz haben. Danach ist es sehr still geworden, und dann hat der Erste angefangen zu sägen.',dict(holz=260,nahrung=260,waren=60),'Der Tisch ist siebenundfünfzig Schritte lang und an einer Stelle etwas schief. Genau dort will jetzt jeder sitzen.'),
('garten','Der Garten für alle','Ein Stück Land, das keinem gehört. Jeder bringt etwas mit, das bei ihm zu Hause wächst, und dann schaut man, was sich miteinander verträgt.',dict(holz=120,stein=110,nahrung=300),'Im Garten wächst jetzt alles durcheinander, und niemand weiß mehr, was von wem ist. Das war wohl der Sinn.'),
]
import json
A("""create table if not exists public.werke (id text primary key, nr int not null unique, name text not null, text text not null, ende text not null, soll jsonb not null, ist jsonb not null default '{}', status text not null default 'wartet' check (status in ('wartet', 'im_bau', 'fertig')), start_at timestamptz, fertig_at timestamptz);
create table if not exists public.werk_beitraege (id bigint generated always as identity primary key, werk text not null references public.werke(id), player_id uuid references public.profiles(id) on delete set null, name text not null, res text not null, menge numeric not null, at timestamptz not null default now());
create index if not exists werk_beitraege_idx on public.werk_beitraege (werk, player_id, at);
alter table public.werke enable row level security; alter table public.werk_beitraege enable row level security; revoke all on public.werke, public.werk_beitraege from anon, authenticated;
""")
A('insert into public.werke (id, nr, name, text, ende, soll, status, start_at) values\n' + ',\n'.join(f"({q(i)}, {n+1}, {q(a)}, {q(t)}, {q(e)}, {q(json.dumps(s))}, {q('im_bau' if n==0 else 'wartet')}, {'now()' if n==0 else 'null'})" for n,(i,a,t,s,e) in enumerate(W)) + '\non conflict (id) do nothing;\n')
A("""create or replace function public.werk_anteil(w public.werke) returns numeric language sql immutable set search_path to 'public' as $f$
  select round(sum(least(coalesce((w.ist->>s.key)::numeric, 0), s.value::numeric)) / sum(s.value::numeric), 3) from jsonb_each_text(w.soll) s $f$;
create or replace function public.werk_pruefen(p_id text) returns boolean language plpgsql security definer set search_path to 'public' as $f$
declare w werke; n werke; r record;
begin
  select * into w from werke where id = p_id for update; if w.status <> 'im_bau' or werk_anteil(w) < 1 then return false; end if;
  update werke set status = 'fertig', fertig_at = now() where id = w.id;
  perform welt_tat_neu('kanon', null, w.name || ' ist fertig', w.ende, null, 3, null, jsonb_build_object('werk', w.id));
  for r in select distinct b.player_id pid, mein_dorf(b.player_id) vid from werk_beitraege b where b.werk = w.id and b.player_id is not null loop
    perform hinweis_neu(r.pid, 'info', w.name || ' ist fertig', w.ende || ' Dein Name steht auf der Tafel.', jsonb_build_object('werk', w.id));
  end loop;
  update village_eco set stimmung = least(100, stimmung + 3) where village_id in (select distinct mein_dorf(b.player_id) from werk_beitraege b where b.werk = w.id and b.player_id is not null);
  select * into n from werke where status = 'wartet' order by nr limit 1;
  if n.id is not null then update werke set status = 'im_bau', start_at = now() where id = n.id; end if;
  return true;
end $f$;
revoke all on function public.werk_pruefen(text) from public, anon, authenticated;
create or replace function public.werk_status() returns json language plpgsql stable security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); w werke; e village_eco; heute numeric;
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if;
  select * into w from werke where status = 'im_bau' order by nr limit 1; if w.id is null then select * into w from werke where status = 'fertig' order by nr desc limit 1; end if;
  select * into e from village_eco where village_id = mein_dorf(uid);
  select coalesce(sum(menge), 0) into heute from werk_beitraege where player_id = uid and (at at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date;
  return json_build_object('id', w.id, 'name', w.name, 'text', case when w.status = 'fertig' then w.ende else w.text end, 'status', w.status, 'anteil', werk_anteil(w), 'rest_heute', greatest(0, 30 - heute),
    'teile', (select json_agg(json_build_object('res', s.key, 'name', eco_res_name(s.key), 'soll', s.value::numeric, 'ist', round(least(coalesce((w.ist->>s.key)::numeric, 0), s.value::numeric)), 'lager', floor(coalesce((e.res->>s.key)::numeric, 0)),
        'kann', greatest(0, least(30 - heute, ceil(s.value::numeric - coalesce((w.ist->>s.key)::numeric, 0)), floor(coalesce((e.res->>s.key)::numeric, 0) * 0.3)))) order by s.key) from jsonb_each_text(w.soll) s),
    'tafel', (select coalesce(json_agg(json_build_object('name', t.name, 'menge', t.m, 'spieler', t.sp, 'ich', t.ich) order by t.sp desc, t.m desc), '[]'::json) from (select b.name, round(sum(b.menge)) m, bool_or(b.player_id is not null) sp, bool_or(b.player_id = uid) ich from werk_beitraege b where b.werk = w.id group by b.name order by 3 desc, 2 desc limit 24) t),
    'fertig', (select coalesce(json_agg(json_build_object('id', x.id, 'name', x.name, 'ende', x.ende, 'at', x.fertig_at, 'namen', (select json_agg(distinct b.name) from werk_beitraege b where b.werk = x.id and b.player_id is not null)) order by x.nr desc), '[]'::json) from werke x where x.status = 'fertig' and x.id <> w.id));
end $f$;
revoke all on function public.werk_status() from public, anon; grant execute on function public.werk_status() to authenticated;
-- Beitragen: höchstens 30 am Tag und nie mehr als ein knappes Drittel des Lagers, damit kein Dorf darunter leidet
create or replace function public.werk_beitragen(p_res text, p_menge int) returns json language plpgsql security definer set search_path to 'public' as $f$
declare uid uuid := auth.uid(); w werke; k numeric; m numeric; nm text; vid bigint := mein_dorf(uid);
begin
  if uid is null then raise exception 'Nicht angemeldet'; end if; if vid is null then raise exception 'Dafür brauchst du ein Dorf.'; end if;
  select * into w from werke where status = 'im_bau' order by nr limit 1 for update; if w.id is null then raise exception 'Gerade wird an nichts Gemeinsamem gebaut.'; end if;
  perform eco_tick(vid);
  select (t->>'kann')::numeric into k from json_array_elements(werk_status()->'teile') t where t->>'res' = p_res;
  m := least(coalesce(k, 0), greatest(0, coalesce(p_menge, 0))); if m < 1 then raise exception 'Davon kannst du heute nichts entbehren oder es reicht schon.'; end if;
  select character_name into nm from profiles where id = uid;
  perform eco_add(vid, jsonb_build_object(p_res, -m)); perform eco_log(vid, 'hilfe', nm || ' schickt ' || m || ' ' || eco_res_name(p_res) || ' zum gemeinsamen Werk: ' || w.name || '.', null, now());
  insert into werk_beitraege (werk, player_id, name, res, menge) values (w.id, uid, nm, p_res, m);
  update werke set ist = ist || jsonb_build_object(p_res, coalesce((ist->>p_res)::numeric, 0) + m) where id = w.id;
  return json_build_object('ok', true, 'fertig', werk_pruefen(w.id), 'text', 'Der Karren rollt los: ' || m || ' ' || eco_res_name(p_res) || '. Dein Name steht auf der Tafel.');
end $f$;
revoke all on function public.werk_beitragen(text, int) from public, anon; grant execute on function public.werk_beitragen(text, int) to authenticated;
-- Auch die Nachbarn helfen: jeden Tag bringt ein Ort der Welt 3 bis 5 Prozent, so geht es weiter, wenn gerade niemand spielt
create or replace function public.werk_tick() returns void language plpgsql security definer set search_path to 'public' as $f$
declare w werke; o record; s record; m numeric;
begin
  select * into w from werke where status = 'im_bau' order by nr limit 1 for update; if w.id is null then return; end if;
  select name into o from welt_orte where art <> 'sonder' and village_id is null order by random() limit 1;
  select x.key, x.value::numeric soll, coalesce((w.ist->>x.key)::numeric, 0) ist into s from jsonb_each_text(w.soll) x where coalesce((w.ist->>x.key)::numeric, 0) < x.value::numeric order by random() limit 1; if s.key is null then perform werk_pruefen(w.id); return; end if;
  m := least(s.soll - s.ist, round((select sum(v.value::numeric) from jsonb_each_text(w.soll) v) * (0.03 + random() * 0.02)));
  insert into werk_beitraege (werk, name, res, menge) values (w.id, 'Leute aus ' || o.name, s.key, m);
  update werke set ist = ist || jsonb_build_object(s.key, s.ist + m) where id = w.id; perform werk_pruefen(w.id);
exception when others then perform tick_fehler_merken('werk_tick', sqlerrm);
end $f$;
revoke all on function public.werk_tick() from public, anon, authenticated;
select cron.schedule('mossheart-werk', '19 11 * * *', 'select public.werk_tick()');
select public.werk_tick();
""")
patch('naechster_schritt()', [("    -- 8. gut aufhören können\n", """    -- 7c. das gemeinsame Werk, wenn man heute noch nichts beigetragen hat und etwas übrig ist
    select w.name into x from werke w where w.status = 'im_bau' and qn >= 1 and not exists (select 1 from werk_beitraege b where b.player_id = uid and b.at > now() - interval '3 days')
      and exists (select 1 from village_eco e, jsonb_object_keys(w.soll) k where e.village_id = vid and (e.res->>k)::numeric >= 50) order by w.nr limit 1;
    if x.name is not null then s := s || jsonb_build_object('p', 8.4, 'id', 'werk', 'art', 'werk', 'text', 'Viele Dörfer bauen zusammen: „' || x.name || '“. Auf der Tafel ist noch Platz für deinen Namen.', 'knopf', 'Ansehen'); end if;
    -- 8. gut aufhören können
""")])
(pathlib.Path(__file__).resolve().parent.parent/'migrations'/'205_natur_werk.sql').write_text('-- Pflanzen und Tiere im Fundbuch, gemeinsames Werk\n'+'\n'.join(_p))
print(len(N), len(W))
