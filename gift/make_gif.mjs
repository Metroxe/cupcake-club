#!/usr/bin/env node
// Renders the 3D unwrap (box wobbles, lid flies off, cupcake pops, confetti) into site/gift.gif:
// an animated image that plays by itself inside an iMessage bubble, no tap needed.
//
//   python3 -m http.server 8790 --directory site &   # or any static server for site/
//   node make_gif.mjs [http://localhost:8790/]
//
// Needs Playwright (PLAYWRIGHT=/path/to/node_modules/playwright if it isn't resolvable) and gifski (brew install gifski).
import { mkdirSync, rmSync, readdirSync, statSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT || 'playwright');

const URL = (process.argv[2] || 'http://localhost:8790/') + '?capture=1';
const SIZE = 480, FPS = 15, SECONDS = 4.6;          // 1.2 s idle wobble, open, cupcake hovers, then loops
const OUT = join(HERE, 'site/gift.gif'), FRAMES = join(HERE, '.frames');

rmSync(FRAMES, { recursive: true, force: true }); mkdirSync(FRAMES);
const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage({ viewport: { width: SIZE, height: SIZE }, deviceScaleFactor: 1 });
await page.goto(URL);
await page.waitForFunction(() => window.__ready === true, null, { timeout: 20000 });
const n = Math.round(SECONDS * FPS);
for (let i = 0; i < n; i++) {
  await page.evaluate(t => window.__frame(t), i / FPS);
  await page.screenshot({ path: join(FRAMES, `f${String(i).padStart(4, '0')}.png`) });
}
await browser.close();

const frames = readdirSync(FRAMES).filter(f => f.endsWith('.png')).sort().map(f => join(FRAMES, f));
execFileSync('gifski', ['--fps', String(FPS), '--width', String(SIZE), '--quality', '88', '--quiet', '-o', OUT, ...frames]);
rmSync(FRAMES, { recursive: true, force: true });
console.log(`wrote ${OUT} (${n} frames, ${(statSync(OUT).size / 1024).toFixed(0)} KB)`);
