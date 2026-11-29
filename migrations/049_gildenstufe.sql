-- 049: Gildenstufe (erzeugt von tools/m049.py)

alter table public.gilde_mitglieder add column if not exists stufe_start int;
alter table public.gilde_mitglieder add column if not exists gxp numeric not null default 0;

-- Einstiegsstufe aus den Fertigkeiten (Durchschnitt, 1–10)
create or replace function public.gilde_einstieg(p_m bigint) returns int language sql stable security definer set search_path = public as $$
  select greatest(1, least(10, round(avg(v::numeric))))::int from jsonb_each_text(gilde_fert(p_m)) e(k, v);
$$;
-- Stufe und Fortschritt: je Stufe braucht es Stufe × 3 Missionspunkte (Erfolg 3, Teilerfolg 2, Fehlschlag 1)
create or replace function public.gilde_stufe(p_m bigint) returns jsonb language plpgsql stable security definer set search_path = public as $$
declare m gilde_mitglieder; st int; rest numeric;
begin
  select * into m from gilde_mitglieder where id = p_m; if m.id is null then return null; end if;
  st := coalesce(m.stufe_start, gilde_einstieg(p_m)); rest := coalesce(m.gxp, 0);
  while st < 10 and rest >= st * 3 loop rest := rest - st * 3; st := st + 1; end loop;
  return jsonb_build_object('stufe', st, 'anteil', case when st >= 10 then 1 else round(rest / (st * 3), 2) end);
end $$;
create or replace function public.trg_gilde_einstieg() returns trigger language plpgsql security definer set search_path = public as $$
begin
  update gilde_mitglieder set stufe_start = gilde_einstieg(new.id) where id = new.id and stufe_start is null;
  return null;
end $$;
drop trigger if exists gilde_einstieg on public.gilde_mitglieder;
create trigger gilde_einstieg after insert on public.gilde_mitglieder for each row execute function public.trg_gilde_einstieg();
update public.gilde_mitglieder set stufe_start = public.gilde_einstieg(id) where stufe_start is null;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_ausfuehren(bigint)'::regprocedure);
  if position($n0$    xpgain := case ausg when 'erfolg' then 6 when 'teil' then 4 else 2 end;  -- wie Übungsstunden
    update gilde_mitglieder set gxp = coalesce(gxp, 0) + xpgain / 2.0 where id = t.id;$n0$ in d) = 0 then
    if position($o0$    xpgain := case ausg when 'erfolg' then 6 when 'teil' then 4 else 2 end;  -- wie Übungsstunden$o0$ in d) = 0 then raise exception 'Patch gilde_ausfuehren(bigint): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$    xpgain := case ausg when 'erfolg' then 6 when 'teil' then 4 else 2 end;  -- wie Übungsstunden$o0$, $n0$    xpgain := case ausg when 'erfolg' then 6 when 'teil' then 4 else 2 end;  -- wie Übungsstunden
    update gilde_mitglieder set gxp = coalesce(gxp, 0) + xpgain / 2.0 where id = t.id;$n0$);
  end if;
  execute d;
end $p$;

do $p$ declare d text; begin
  d := pg_get_functiondef('public.gilde_status()'::regprocedure);
  if position($n0$'fert', gilde_fert(m.id), 'stufe', gilde_stufe(m.id),$n0$ in d) = 0 then
    if position($o0$'fert', gilde_fert(m.id),$o0$ in d) = 0 then raise exception 'Patch gilde_status(): Ziel 0 fehlt'; end if;
    d := replace(d, $o0$'fert', gilde_fert(m.id),$o0$, $n0$'fert', gilde_fert(m.id), 'stufe', gilde_stufe(m.id),$n0$);
  end if;
  execute d;
end $p$;

revoke execute on function public.gilde_einstieg(bigint), public.gilde_stufe(bigint), public.trg_gilde_einstieg() from public, anon, authenticated;