-- 075 (erzeugt von tools/m075.py)
do $p$ declare d text; begin
  d := pg_get_functiondef('public.dorf_bauliste()'::regprocedure);
  if position($n0$(select json_build_object('name', ba.name, 'bis', bz.bis, 'ertrag', (select jsonb_object_agg(ek, round(ev::numeric * extract(epoch from (bz.bis - bz.start)) / 3600 * (1 + 0.15 * fert_bonus(uid, ba.fert[1])))) from jsonb_each_text(ba.ertrag) ex(ek, ev) where ek in ('holz', 'stein', 'nahrung', 'waren')))
               from beschaeftigung bz join beschaeftigung_arten ba on ba.id = bz.art where bz.player_id = uid and bz.ende_at is null order by bz.id desc limit 1)$n0$ in d) = 0 then
    if position($o0$(select json_build_object('name', a.name, 'bis', b.bis, 'ertrag', (select jsonb_object_agg(k, round(v::numeric * extract(epoch from (b.bis - b.start)) / 3600 * (1 + 0.15 * fert_bonus(uid, a.fert[1])))) from jsonb_each_text(a.ertrag) x(k, v) where k in ('holz', 'stein', 'nahrung', 'waren')))
               from beschaeftigung b join beschaeftigung_arten a on a.id = b.art where b.player_id = uid and b.ende_at is null)$o0$ in d) = 0 then raise exception 'Patch dorf_bauliste(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$(select json_build_object('name', a.name, 'bis', b.bis, 'ertrag', (select jsonb_object_agg(k, round(v::numeric * extract(epoch from (b.bis - b.start)) / 3600 * (1 + 0.15 * fert_bonus(uid, a.fert[1])))) from jsonb_each_text(a.ertrag) x(k, v) where k in ('holz', 'stein', 'nahrung', 'waren')))
               from beschaeftigung b join beschaeftigung_arten a on a.id = b.art where b.player_id = uid and b.ende_at is null)$o0$, $n0$(select json_build_object('name', ba.name, 'bis', bz.bis, 'ertrag', (select jsonb_object_agg(ek, round(ev::numeric * extract(epoch from (bz.bis - bz.start)) / 3600 * (1 + 0.15 * fert_bonus(uid, ba.fert[1])))) from jsonb_each_text(ba.ertrag) ex(ek, ev) where ek in ('holz', 'stein', 'nahrung', 'waren')))
               from beschaeftigung bz join beschaeftigung_arten ba on ba.id = bz.art where bz.player_id = uid and bz.ende_at is null order by bz.id desc limit 1)$n0$);
  end if;
  execute d;
end $p$;
