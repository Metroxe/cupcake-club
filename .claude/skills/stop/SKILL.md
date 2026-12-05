---
name: stop
description: Stop Cupcake Club on this Mac (panel server, texting agent, AirDrop helper, any tunnel). Use when someone says "/stop", "stop it", "shut it down".
---
1. Run `sh scripts/stop.sh` from the repo root.
2. It should print `Stopped.` If it says port 8787 is still busy, run `lsof -ti tcp:8787` and kill that pid.
3. While stopped, texts to the Keiki number queue up in Keiki and are answered when `/start` runs again.
