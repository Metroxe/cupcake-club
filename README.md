# Cupcake Club: join a store's texting agent by AirDrop

Built at the Agent Building Competition (Dec 5, 2026). Walk past the shop, get its contact card by AirDrop,
text the code, and you have a texting agent for that store: membership, a QR coupon for a free cupcake,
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
