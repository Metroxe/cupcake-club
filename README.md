# Santa Drop: a gift from the store, dropped by AirDrop

Built at the Agent Building Competition (Dec 5, 2026). Walk past the shop, get its contact card by AirDrop,
text the code, and Santa texts you back a wrapped 3D gift (it opens in AR on iPhone) with a QR coupon for a free cupcake,
loyalty stamps and pre-orders. The texting agent runs on [Keiki](https://onkeiki.com).

## Run the AirDrop control panel (macOS)

```sh
cd airdrop
swiftc -O helper.swift -o helper
python3 server.py        # open http://localhost:8787
```

The panel lists everyone in AirDrop range. Pick people (or "Send to all") and it sends `store.vcf`.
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
- `gift/make_gift.swift`: builds `gift.usdz` + `preview.png` with SceneKit. `swift make_gift.swift site "Santa Drop"`. It repairs SceneKit's export so it passes Apple's `usdchecker --arkit`, and adds a looping lid hop.
- `gift/make_gif.mjs`: renders the 3D unwrap into `site/gift.gif`, which plays by itself inside an iMessage bubble (no tap). Serve `site/` locally, then `node make_gif.mjs`.
- `gift/santa-agent.mjs`: Keiki external agent (inbox mode). Texts `gift.gif` with the coupon as caption (plus `gift.usdz` with `SEND_USDZ=1`);
  falls back to the GIF link, which Keiki shows as a photo. `node santa-agent.mjs --check`, then `node santa-agent.mjs`.
  Key goes in `~/Projects/experiments/santa-drop/.env.keiki` as `KEIKI_API_KEY=...` (outside the repo).
- Santa Drop agent on Keiki (built-in model; its first reply includes the GIF link, shown as a photo): text `K-KS2LS8` to +1 (779) 625-1378 (free sandbox: 5 in / 5 out messages total).
