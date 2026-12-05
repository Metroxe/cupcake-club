---
name: reset
description: Reset a Cupcake Club member (or everyone) so their next text starts the join flow again. Use when someone says "/reset", "/reset shan", "/reset all", "reset her so she can redo it".
---
1. With no argument, run `sh scripts/reset.sh` to list members (id, name, joined time) and ask which one to reset.
2. With an argument, run `sh scripts/reset.sh <arg>`: `all`, or any text in the member's id or name (a phone number's last 4 digits works).
3. Resetting `all` wipes every member's stamps and promos: confirm with the user first unless they said "all" themselves.
4. Report which ids were reset. Their next text to +1 (779) 625-1378 gets the welcome, directions and coupon again.
5. The panel's Reset button does the same thing for one member.
