---
name: start
description: Start Cupcake Club on this Mac (AirDrop panel + Keiki texting agent). Use when someone says "/start", "start it", "run the demo", "bring the agent up".
---
1. Run `sh scripts/start.sh` from the repo root.
2. If it says `.env` is missing, stop and tell the user they need the `.env` file from Christopher (KEIKI_API_KEY, KEIKI_HARNESS_AGENT_ID, VERCEL_AI_GATEWAY_API_KEY). Never print or commit its values.
3. Confirm it is up: `curl -s localhost:8787/api/members` returns JSON and `status.polling` is true. Within ~30 s `status.last_poll` should be recent.
4. Tell the user: panel at http://localhost:8787, join by texting `K-AE7UEH` to +1 (779) 625-1378, agent log in `airdrop/turns.log`.
5. Only ONE Mac should run the agent at a time: two copies race for the same Keiki turns.
6. The terminal needs Accessibility permission for AirDrop sending (System Settings > Privacy & Security > Accessibility).
