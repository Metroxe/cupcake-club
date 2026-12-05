# Cupcake Club: join a store's texting agent by AirDrop (holiday promo: the Santa Drop)

Built at the Agent Building Competition (Dec 5, 2026). Walk past the shop, get its contact card by AirDrop,
text the code, and the shop's agent sends you this season's promotion, the Santa Drop: a wrapped 3D gift (it opens in AR on iPhone) with a QR coupon for a free cupcake,
loyalty stamps and pre-orders. The texting agent runs on [Keiki](https://onkeiki.com).

## Run the AirDrop control panel (macOS)

```sh
sh scripts/start.sh     # or /start in Claude Code; /stop and /reset too
```

The panel lists everyone in AirDrop range. Pick people (or "Send to all") and it sends `store.vcf`.
It also remembers every device it sees (`airdrop/seen.json`). A device that leaves for 2+ minutes and comes back
counts as a new visit and is marked RETURNING; "AirDrop promo" sends `assets/promo.png` (offer + a QR that opens
Messages with the join code). Set `CC_VISIT_GAP=30` for a shorter gap while filming.
The terminal running it needs Accessibility permission (System Settings > Privacy & Security > Accessibility).

- `airdrop/store.vcf`: the contact card (name, logo photo, Keiki number, join link)
- `airdrop/helper.swift`: keeps the AirDrop sheet open and presses device tiles via Accessibility
- `airdrop/airdrop.swift`: one-shot CLI, `./airdrop store.vcf "Device Name"`
- `docs/hackathon/`: rules, rubric and slides

## The gift (https://santa.litchamber.com)

`gift/` is what people get after they text the code.

- `gift/site/`: the gift page. Tap the present: bells, Jingle Bells (synthesized in the browser, public-domain tune),
  the lid flies off and a 3D cupcake pops out, then the coupon. On iPhone, "See the gift in your room" opens `gift.usdz` in AR.
  Deploy: `cd gift && npx wrangler deploy` (Cloudflare Worker `santa-drop`, custom domain santa.litchamber.com).
- `gift/make_gift.swift`: builds `gift.usdz` + `preview.png` with SceneKit. `swift make_gift.swift site "Santa Drop"`.
- `gift/santa-agent.mjs`: Shan's first standalone gift agent, now superseded: `airdrop/harness.py` sends the same gift as part of the
  join flow (one agent, one code). Kept for reference. Keiki external agent (inbox mode). Texts the `.usdz` file itself, with the coupon link as caption;
  falls back to the link if the line refuses the file. `node santa-agent.mjs --check`, then `node santa-agent.mjs`.
  Key goes in `~/Projects/experiments/santa-drop/.env.keiki` as `KEIKI_API_KEY=...` (outside the repo).
- (Old) standalone Santa Drop agent on Keiki: text `K-KS2LS8` to +1 (779) 625-1378 (free sandbox: 5 in / 5 out messages total).
