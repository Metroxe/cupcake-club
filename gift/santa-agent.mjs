#!/usr/bin/env node
// Santa Drop texting agent (Keiki external harness, inbox mode). No dependencies; Node 18+.
//
// Someone texts the join code -> this sends them the gift as an animated 3D unwrap (gift.gif plays by itself
// inside the iMessage bubble) with the coupon link as the caption. With SEND_USDZ=1 it also sends gift.usdz
// (tap it to spin the box or place it in AR). If the line refuses files, it sends the GIF link, which Keiki
// shows as a photo.
//
//   node santa-agent.mjs --check   # verify the key works, sends nothing
//   node santa-agent.mjs           # run the agent (Ctrl-C to stop)
//
// Key: KEIKI_API_KEY in the environment, or in ~/Projects/experiments/santa-drop/.env.keiki
// (kept outside the git repo on purpose; never commit it).
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { homedir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const ENV_FILE = process.env.KEIKI_ENV || join(homedir(), 'Projects/experiments/santa-drop/.env.keiki');
const API = 'https://onkeiki.com/api/v1';
const GIF = join(HERE, 'site/gift.gif');
const GIFT = join(HERE, 'site/gift.usdz');
const SEND_USDZ = process.env.SEND_USDZ === '1';   // off by default: the free shared line allows 5 sends in total
const SITE = 'https://santa.litchamber.com';
const GIFTED = join(HERE, '.gifted.json');   // conversations that already got their gift (gitignored)

const CAPTION = `🎅 Ho ho ho! Santa dropped you a gift.
Your coupon: one free cupcake at 322 Water St, Vancouver (code SD-7K2P). Unwrap it with music → ${SITE}`;
const AGAIN = `🎁 Your gift is just above. Unwrap it (with music) at ${SITE}`;

function loadKey() {
  if (process.env.KEIKI_API_KEY) return process.env.KEIKI_API_KEY.trim();
  if (existsSync(ENV_FILE)) {
    const m = readFileSync(ENV_FILE, 'utf8').match(/^\s*KEIKI_API_KEY\s*=\s*["']?([^"'\s]+)/m);
    if (m) return m[1];
  }
  console.error(`No KEIKI_API_KEY. Put it in ${ENV_FILE} as KEIKI_API_KEY=...`);
  process.exit(1);
}
const KEY = loadKey();
const gifted = new Set(existsSync(GIFTED) ? JSON.parse(readFileSync(GIFTED, 'utf8')) : []);

async function call(url, { token = KEY, method = 'GET', json, body, type } = {}) {
  const headers = { Authorization: `Bearer ${token}` };
  if (json !== undefined) { headers['Content-Type'] = 'application/json'; body = JSON.stringify(json); }
  if (type) headers['Content-Type'] = type;
  const r = await fetch(url, { method, headers, body });
  const text = await r.text();
  let data; try { data = JSON.parse(text); } catch { data = { raw: text.slice(0, 300) }; }
  return { ok: r.ok, status: r.status, data };
}

async function handle(turn) {
  const token = turn.turnToken ?? turn.keiki?.turnToken;
  const turnUrl = turn.keiki?.turnUrl ?? turn.turnUrl;
  const id = turn.turnId ?? turn.id ?? Date.now();
  const convo = turn.conversationId ?? turn.conversation?.id ?? 'unknown';
  const said = (turn.messages ?? []).map(m => m.text).filter(Boolean).join(' / ');
  console.log(`\n[turn ${id}] ${convo}: ${said || '(no text)'}`);
  const t = (path, opts) => call(`${turnUrl}${path}`, { token, ...opts });

  try {
    await t('/typing', { method: 'POST', json: {} });
    if (gifted.has(convo)) {
      const r = await t('/messages', { method: 'POST', json: { text: AGAIN, idempotencyKey: `${id}-again` } });
      console.log('  repeat visitor, short reply:', r.status);
    } else {
      // 1) the animated unwrap (plays inside the bubble), captioned with the coupon
      const sendFile = async (path, filename, type, caption, key) => {
        const up = await t(`/attachments?filename=${filename}`, { method: 'POST', body: readFileSync(path), type });
        console.log(`  upload ${filename}:`, up.status, up.data.id ?? JSON.stringify(up.data).slice(0, 200));
        if (!up.ok || !up.data.id) return false;
        const json = { action: 'send_file', attachmentId: up.data.id, idempotencyKey: `${id}-${key}` };
        if (caption) json.caption = caption;
        const s = await t('/actions', { method: 'POST', json });
        console.log(`  send_file ${filename}:`, s.status, JSON.stringify(s.data).slice(0, 300));
        return s.ok;
      };
      const sent = await sendFile(GIF, 'santa-gift.gif', 'image/gif', CAPTION, 'gif');
      if (!sent) {
        // Keiki shows a direct image link in a reply as a photo
        const r = await t('/messages', { method: 'POST', json: { text: `${CAPTION}\n${SITE}/gift.gif`, idempotencyKey: `${id}-link` } });
        console.log('  fallback GIF link message:', r.status, JSON.stringify(r.data).slice(0, 200));
      } else if (SEND_USDZ) {
        // 2) optional: the real 3D model (tap to spin / place in AR)
        await sendFile(GIFT, 'santa-gift.usdz', 'model/vnd.usdz+zip', null, 'usdz');
      }
      gifted.add(convo); writeFileSync(GIFTED, JSON.stringify([...gifted]));
    }
    const c = await t('/complete', { method: 'POST', json: { status: 'completed' } });
    console.log('  complete:', c.status);
  } catch (e) {
    console.error('  error:', e.message);
    await t('/complete', { method: 'POST', json: { status: 'failed', error: String(e.message).slice(0, 200) } }).catch(() => {});
  }
}

if (process.argv.includes('--check')) {
  const r = await call(`${API}/harness/inbox/next?wait=0`);
  console.log('inbox check:', r.status, JSON.stringify(r.data).slice(0, 300));
  if (r.status === 403 && JSON.stringify(r.data).includes('key_not_bound')) console.log('-> this key is not tied to an agent yet.');
  if (r.data?.turn) console.log('-> a message is waiting; run without --check to answer it.');
  process.exit(r.ok ? 0 : 1);
}

console.log(`Santa Drop agent listening (gift: ${GIFT}). Ctrl-C to stop.`);
for (;;) {
  const r = await call(`${API}/harness/inbox/next?wait=25`).catch(e => ({ ok: false, status: 0, data: { error: e.message } }));
  if (r.status === 401 || r.status === 403) { console.error('Keiki refused the key:', r.status, JSON.stringify(r.data)); process.exit(1); }
  if (!r.ok) { console.error('poll error', r.status, JSON.stringify(r.data).slice(0, 200)); await new Promise(s => setTimeout(s, 3000)); continue; }
  if (r.data?.turn) await handle(r.data.turn);
}
