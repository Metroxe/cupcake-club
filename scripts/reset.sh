#!/bin/sh
# Reset members so their next text starts the join flow again (welcome + coupon).
#   reset.sh            list members
#   reset.sh all        reset everyone
#   reset.sh <text>     reset members whose id or name contains <text> (e.g. last 4 digits of a phone)
cd "$(dirname "$0")/../airdrop"
python3 - "$@" <<'PY'
import json, os, sys, urllib.request
arg = sys.argv[1] if len(sys.argv) > 1 else None
live = True
try:
    st = json.load(urllib.request.urlopen("http://localhost:8787/api/members", timeout=3))
    members = st["members"]
except Exception:
    live = False
    st = json.load(open("members.json")) if os.path.exists("members.json") else {"members": {}, "approvals": []}
    members = list(st["members"].values())
if not arg:
    for m in members: print(m["id"], "|", m.get("name") or "", "| joined", m.get("joinedAt"))
    print(f"{len(members)} members" + ("" if live else " (server not running)")); sys.exit()
hits = [m for m in members if arg == "all" or arg in m["id"] or arg.lower() in (m.get("name") or "").lower()]
if not hits and arg != "all": print("No member matches", arg); sys.exit(1)
for m in hits:
    if live:
        urllib.request.urlopen(urllib.request.Request("http://localhost:8787/api/reset",
            data=json.dumps({"id": m["id"]}).encode(), method="POST"), timeout=5)
    else:
        st["members"].pop(m["id"], None)
        st["approvals"] = [a for a in st["approvals"] if a["member"] != m["id"]]
    print("reset", m["id"])
if not live: json.dump(st, open("members.json", "w"), indent=2)
if arg == "all":   # also forget AirDrop sightings, so nobody shows as RETURNING
    if live:
        urllib.request.urlopen(urllib.request.Request("http://localhost:8787/api/forget", data=b"{}", method="POST"), timeout=5)
    elif os.path.exists("seen.json"):
        os.remove("seen.json")
    print("forgot all AirDrop sightings")
PY
