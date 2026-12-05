# Cupcake Club: YouTube demo script (~3 min)

Filmed on an iPhone. Two screens on camera: the **panel** (Mac, http://localhost:8787) and the
**customer's iPhone** (Shan's). Lines in quotes are the voiceover. Each scene maps to a judging point.

## Before you press record

1. Start the panel with a short "returning" gap: `CC_VISIT_GAP=30 sh scripts/start.sh`
2. Reset Shan if she already joined: `sh scripts/reset.sh` (find her number), then `sh scripts/reset.sh <last 4 digits>`
3. Shan's iPhone: Control Center, AirDrop, **Everyone for 10 Minutes**. (Your own iPhone auto-accepts silently, so don't use it as the customer.)
4. Drag the macOS AirDrop window off the panel.
5. Dry-run the discount ask once off camera ("Can I get 50% off a dozen?") and check the approval card appears.

## Scenes

| # | Time | On screen | Voiceover | Judging point |
|---|---|---|---|---|
| 1 | 0:00 | Shop window or street, Mac on the counter | "Local shops pay for flyers and loyalty apps nobody downloads. What if the shop could just AirDrop you?" | Real-world impact |
| 2 | 0:10 | Panel: nearby devices grid | "This is Cupcake Club. A Mac in the window sees everyone walking by with AirDrop on, and sends them the shop's card." | Innovation |
| 3 | 0:20 | Select Shan's iPhone, tap **Send to selected** | "One tap, or send to everyone nearby." | Works end to end |
| 4 | 0:30 | Shan's phone: AirDrop prompt, Accept, contact with the cupcake logo named "Text K-AE7UEH to join Cupcake Club" | "She gets a contact card that tells her exactly what to do." | |
| 5 | 0:40 | Shan taps the **Join** link, Messages opens with the code, she sends it | "One text. No app, no form, no email." | |
| 6 | 0:50 | Agent replies: "Santa dropped you a gift" with the gift link (previews as a wrapped box) and the 3D box file. She opens the link: tap the present, Jingle Bells, the lid flies off, the coupon appears (plus Directions and "See the gift in your room" in AR). Cut to panel: she appears under Members | "The agent welcomes her and hands over this season's promotion, the Santa Drop: a 3D gift with a free-cupcake coupon inside. She's now a member the owner can reach." | Keiki integration |
| 7 | 1:05 | Shan texts: "Can I pre-order 6 red velvet for pickup at 5?" Agent confirms flavor, quantity, time | "It's a real agent, not an auto-reply. It takes pre-orders, answers hours and flavors, and tracks loyalty stamps." | Agentic capabilities |
| 8 | 1:25 | Shan texts: "Can I get 50% off a dozen for my office party?" Agent: "Let me check with the owner" | "Anything that costs the owner money, it never promises on its own." | Human approval |
| 9 | 1:35 | Panel: yellow **Needs your OK** card. Tap **Approve**. Phone: "Good news! The owner approved it" | "The owner gets the request, taps approve, and the agent texts her back." | Human approval |
| 10 | 1:55 | Panel: type a promo, select Shan in Members, **Send promo to selected**. Phone gets it | "Later that week the owner sends members a promo by text, from one box." | Business value |
| 11 | 2:10 | Shan turns AirDrop off, then on (30 s gap, cut the wait). Panel: her tile shows **RETURNING** and Visit #2. Tap **Promo to returning**. Phone gets the Welcome Back image | "It also remembers who walks by. When she comes back, the shop can AirDrop her a welcome-back deal. The QR opens Messages to join." | Innovation |
| 12 | 2:30 | Panel or terminal log | "If the coupon image can't send, she still gets the code by text. Dropped connections retry on their own. If the AI is down, it asks her to text again instead of going silent." | Failure handling |
| 13 | 2:45 | Logo, repo link github.com/Metroxe/cupcake-club | "Walk by, get AirDropped, text once, and you're in. Cupcake Club, built on Keiki." | Close |

## If something goes wrong on camera

- Card didn't arrive: Shan's AirDrop is probably back on Contacts Only. Turn on Everyone again and press **Rescan**.
- Agent slow: Keiki's connection on this network drops sometimes. It retries; wait 10 seconds before re-sending.
- Need a clean redo: tap **Reset** on her member row, then she texts the code again.

## Upload

YouTube, **Public**. Title idea: "Cupcake Club: join a shop's texting agent by AirDrop (Keiki)". Put the repo link in the description.
