#!/usr/bin/env node
// Santa Drop texting agent (Keiki external harness, inbox mode). No dependencies; Node 18+.
//
// Someone texts the join code -> this sends them the 3D gift itself (gift.usdz, opens in AR on iPhone)
// with the coupon link as the caption. If the line refuses the file, it sends the link instead.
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
const GIFT = join(HERE, 'site/gift.usdz');
const SITE = 'https://santa.litchamber.com';
const GIFTED = join(HERE, '.gifted.json');   // conversations that already got their gift (gitignored)

const CAPTION = `🎅 Ho ho ho! Santa dropped you a gift. Tap the box to open it in 3D.
Your coupon: one free cupcake at 322 Water St, Vancouver (code SD-7K2P) → ${SITE}`;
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
      // 1) upload the 3D gift, 2) send it as a file with the caption
      const up = await t('/attachments?filename=santa-gift.usdz', { method: 'POST', body: readFileSync(GIFT), type: 'model/vnd.usdz+zip' });
      console.log('  upload gift.usdz:', up.status, up.data.id ?? JSON.stringify(up.data).slice(0, 200));
      let sent = false;
      if (up.ok && up.data.id) {
        const s = await t('/actions', { method: 'POST', json: { action: 'send_file', attachmentId: up.data.id, caption: CAPTION, idempotencyKey: `${id}-gift` } });
        console.log('  send_file:', s.status, JSON.stringify(s.data).slice(0, 300));
        sent = s.ok;
      }
      if (!sent) {
        const r = await t('/messages', { method: 'POST', json: { text: `${CAPTION}\n${SITE}/gift.usdz`, idempotencyKey: `${id}-link` } });
        console.log('  fallback link message:', r.status, JSON.stringify(r.data).slice(0, 200));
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
