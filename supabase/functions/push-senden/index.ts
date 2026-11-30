// Verschickt wartende Mossheart-Nachrichten als Web Push. Wird jede Minute von pg_cron angestoßen.
// Geheimnisse (nur als Edge-Function-Secrets, nie im Repo): VAPID_PUBLIC, VAPID_PRIVATE, VAPID_SUB, PUSH_TOKEN
import { senden } from './webpush.js';

const URL_ = Deno.env.get('SUPABASE_URL')!;
const ANON = Deno.env.get('SUPABASE_ANON_KEY')!;
const rpc = async (name: string, args: unknown) => {
  const r = await fetch(`${URL_}/rest/v1/rpc/${name}`, { method: 'POST', headers: { apikey: ANON, Authorization: `Bearer ${ANON}`, 'Content-Type': 'application/json' }, body: JSON.stringify(args) });
  if (!r.ok) throw new Error(`${name}: ${r.status} ${await r.text()}`);
  return r.json();
};

Deno.serve(async (req) => {
  const token = Deno.env.get('PUSH_TOKEN');
  if (!token || req.headers.get('x-push-token') !== token) return new Response('nein', { status: 403 });
  const vapid = { pub: Deno.env.get('VAPID_PUBLIC')!, priv: Deno.env.get('VAPID_PRIVATE')!, sub: Deno.env.get('VAPID_SUB') || 'https://mossheart.onrender.com' };
  const liste = (await rpc('push_holen', { p_token: token })) as { endpoint: string; p256dh: string; auth: string; titel: string; text: string; tag: string; url: string }[];
  const tote: string[] = []; const fehler: string[] = []; let ok = 0;
  await Promise.all((liste || []).map(async (m) => {
    try {
      const r = await senden(m, { titel: m.titel, text: m.text, tag: m.tag, url: m.url }, vapid);
      if (r.tot) tote.push(m.endpoint); else if (r.status >= 300) fehler.push(`${r.status} ${r.text}`); else ok++;
    } catch (e) { fehler.push(String(e).slice(0, 200)); }
  }));
  if (tote.length || fehler.length) await rpc('push_ergebnis', { p_token: token, p_tote: tote, p_fehler: fehler });
  return Response.json({ gesendet: ok, tot: tote.length, fehler });
});
