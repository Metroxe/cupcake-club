#!/bin/sh
# Start Cupcake Club: builds the AirDrop helper if needed, starts the panel + texting agent, opens the panel.
set -e
cd "$(dirname "$0")/../airdrop"
[ -f ../.env ] || { echo "Missing .env (needs KEIKI_API_KEY, KEIKI_HARNESS_AGENT_ID, VERCEL_AI_GATEWAY_API_KEY). Get it from Christopher."; exit 1; }
[ -x helper ] && [ helper -nt helper.swift ] || swiftc -O helper.swift -o helper
lsof -ti tcp:8787 | xargs kill 2>/dev/null || true
pkill -f "helper .*store.vcf" 2>/dev/null || true
sleep 1
nohup python3 server.py > server.out 2>&1 &
for i in 1 2 3 4 5 6 7 8 9 10; do curl -s localhost:8787/api/members >/dev/null && break; sleep 1; done
curl -s localhost:8787/api/members >/dev/null || { echo "Server did not start; see airdrop/server.out"; tail -20 server.out; exit 1; }
open http://localhost:8787
echo "Running: panel http://localhost:8787 (agent polls Keiki; log airdrop/turns.log)"
