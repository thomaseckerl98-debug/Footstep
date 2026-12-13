-- 142: Balance-Messung – Zählerstände der Welt für spätere Vergleiche (Grundlinie 13.12.2026)
create table if not exists public.balance_messung (id bigserial primary key, at timestamptz not null default now(), anlass text, daten jsonb not null);
alter table public.balance_messung enable row level security;
-- balance_messen(anlass): KI-Dörfer (Häuser, Einwohner, Wohlstand, Vorhaben, Mauern), Städte, Ereignisse der letzten 7 Tage,
-- Orte je Reich, Reich-Einladungen, Handelsabkommen, Lehen, Pferdeställe, Belagerungswerkstätten, Kämpfe, Kriege, Lager der Spielerdörfer.
-- (Vollständige Funktion wie per MCP eingespielt; Quelltext: select pg_get_functiondef('public.balance_messen(text)'::regprocedure))
