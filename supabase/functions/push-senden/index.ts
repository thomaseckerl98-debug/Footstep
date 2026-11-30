// Verschickt wartende Mossheart-Nachrichten als Web Push. Wird jede Minute von pg_cron angestoßen.
// Keine eigenen Geheimnisse: Das Token aus dem Aufruf wird an die Datenbank weitergereicht,
// die es prüft und erst dann die Nachrichten samt VAPID-Schlüssel herausgibt.
import { senden } from './webpush.js';

const URL_ = Deno.env.get('SUPABASE_URL')!;
const ANON = Deno.env.get('SUPABASE_ANON_KEY')!;
const rpc = async (name: string, args: unknown) => {
  const r = await fetch(`${URL_}/rest/v1/rpc/${name}`, { method: 'POST', headers: { apikey: ANON, Authorization: `Bearer ${ANON}`, 'Content-Type': 'application/json' }, body: JSON.stringify(args) });
  if (!r.ok) throw new Error(`${name}: ${r.status} ${await r.text()}`);
  const t = await r.text();
  return t ? JSON.parse(t) : null;
};

Deno.serve(async (req) => {
  const token = req.headers.get('x-push-token');
  if (!token) return new Response('nein', { status: 403 });
  let d: { vapid: { pub: string; priv: string; sub: string }; liste: { endpoint: string; p256dh: string; auth: string; titel: string; text: string; tag: string; url: string }[] };
  try { d = await rpc('push_holen', { p_token: token }); } catch { return new Response('nein', { status: 403 }); }
  const tote: string[] = []; const fehler: string[] = []; let ok = 0;
  await Promise.all((d.liste || []).map(async (m) => {
    try {
      const r = await senden(m, { titel: m.titel, text: m.text, tag: m.tag, url: m.url }, d.vapid);
      if (r.tot) tote.push(m.endpoint); else if (r.status >= 300) fehler.push(`${r.status} ${r.text}`); else ok++;
    } catch (e) { fehler.push(String(e).slice(0, 200)); }
  }));
  if (tote.length || fehler.length) await rpc('push_ergebnis', { p_token: token, p_tote: tote, p_fehler: fehler });
  return Response.json({ gesendet: ok, tot: tote.length, fehler });
});
