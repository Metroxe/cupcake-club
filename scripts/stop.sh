#!/bin/sh
# Stop Cupcake Club: the panel server, the agent loop inside it, the AirDrop helper and any quick tunnel.
lsof -ti tcp:8787 | xargs kill 2>/dev/null
pkill -f "helper .*store.vcf" 2>/dev/null
pkill -f "cloudflared tunnel .*localhost:8787" 2>/dev/null
sleep 1
lsof -ti tcp:8787 >/dev/null && echo "Port 8787 still busy" || echo "Stopped."
