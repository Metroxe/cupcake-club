"""Cupcake Club texting agent: answers Keiki inbox turns from this Mac.

Keiki runs the iMessage line; this loop claims each turn, decides what to send, and replies.
- New member (first text, or after a reset): welcome + directions, then the QR coupon as a real photo.
- Existing member: an LLM reply (Vercel AI Gateway) in the shop's voice.
- Anything needing the owner (big discounts, refunds, extra freebies): the agent says it is checking,
  and the request shows up in the control panel for Approve / Deny.
- Notices from the panel (follow-up promos, approval results) arrive as silent turns and are sent as-is.
"""
import json, os, threading, time, traceback, urllib.request, urllib.error, uuid

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
STATE = os.path.join(HERE, "members.json")
LOG = os.path.join(HERE, "turns.log")
BASE = "https://onkeiki.com"
UA = "cupcake-club/1.0"
MAPS = "https://www.google.com/maps/dir/?api=1&destination=322+Water+St,+Vancouver,+BC+V6B+1B6"
COUPON = os.path.join(ROOT, "assets", "coupon.png")
GIFT = os.path.join(ROOT, "gift", "site", "gift.usdz")   # Shan's 3D present (opens in AR on iPhone)
GIFT_PAGE = "https://santa.litchamber.com"
MODEL = os.environ.get("CC_MODEL", "anthropic/claude-haiku-4.5")


def load_env(path):
    if os.path.exists(path):
        for line in open(path):
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                os.environ.setdefault(k, v)


load_env(os.path.join(ROOT, ".env"))
KEY = os.environ.get("KEIKI_API_KEY", "")
AGENT = os.environ.get("KEIKI_HARNESS_AGENT_ID", "")

lock = threading.Lock()
state = {"members": {}, "approvals": []}
if os.path.exists(STATE):
    try:
        state = json.load(open(STATE))
    except Exception:
        pass
state.setdefault("members", {}); state.setdefault("approvals", [])
status = {"polling": False, "last_poll": 0, "last_error": ""}


def save():
    with lock:
        json.dump(state, open(STATE, "w"), indent=2)


def log(obj):
    with open(LOG, "a") as f:
        f.write(time.strftime("%H:%M:%S ") + json.dumps(obj)[:4000] + "\n")


def http(method, url, token=None, body=None, raw=None, ctype="application/json", timeout=40):
    """HTTPS via curl: Keiki's edge resets Python's TLS handshakes, curl gets through."""
    import subprocess, tempfile
    data = raw if raw is not None else (json.dumps(body).encode() if body is not None else None)
    cmd = ["curl", "-sS", "-X", method, url, "-A", "Mozilla/5.0 (Macintosh) cupcake-club/1.0",
           "--max-time", str(timeout), "-w", "\n%{http_code}"]
    if token:
        cmd += ["-H", "Authorization: Bearer " + token]
    tmp = None
    if data is not None:
        tmp = tempfile.NamedTemporaryFile(delete=False); tmp.write(data); tmp.close()
        cmd += ["-H", "Content-Type: " + ctype, "--data-binary", "@" + tmp.name]
    try:
        for attempt in range(8):
            pr = subprocess.run(cmd, capture_output=True, timeout=timeout + 5)
            out = pr.stdout.decode(errors="replace")
            if not out.endswith("\n000") and out.strip():
                break
            log({"curl_retry": attempt, "url": url[-60:], "stderr": pr.stderr.decode(errors="replace")[:300], "out": out[-200:]})
            time.sleep(0.7)
    finally:
        if tmp: os.unlink(tmp.name)
    txt, _, code = out.rpartition("\n")
    try:
        code = int(code)
    except ValueError:
        return 0, {"error": out[:300]}
    try:
        return code, json.loads(txt) if txt.strip() else {}
    except Exception:
        return code, {"text": txt[:300]}


# ---------- LLM ----------
SYSTEM = """You are Cupcake Club, the texting agent for a cupcake shop at 322 Water St, Vancouver (Gastown).
The person texting is already a member and already got their Santa Drop gift and free-cupcake QR coupon (code {coupon}).
Help with: flavors (vanilla bean, double chocolate, red velvet, salted caramel, lemon, seasonal peppermint),
hours (8am to 8pm daily), pre-orders for pickup (get flavor, quantity, pickup time, then confirm back),
loyalty (every purchase = 1 stamp, 6 stamps = free half-dozen; this member has {stamps} stamps),
directions (always give this link: {maps}), and the Santa Drop holiday promotion: members got a free cupcake
(gift page {gift}) and today's members-only deal is 2-for-1 red velvet after 5pm.
Keep replies to 1-3 short, warm sentences, answer first. Plain text, no markdown.
If they ask for anything only the owner can grant (a discount over 20%, a refund, a free item beyond the
welcome cupcake, a custom large order), do NOT promise it. Reply that you're checking with the owner, and
end your reply with a final line exactly like: [[APPROVAL: <one-line summary of what they want>]]
If they say they bought something, add a final line [[STAMP]] so the stamp is counted."""


def llm(member, history, text):
    msgs = [{"role": "system", "content": SYSTEM.format(coupon=member.get("coupon", "SD-7K2P"),
                                                        stamps=member.get("stamps", 0), maps=MAPS, gift=GIFT_PAGE)}]
    for h in history[-12:]:
        role = "assistant" if (h.get("role") in ("assistant", "agent") or h.get("direction") == "outbound") else "user"
        c = h.get("text") or h.get("content") or ""
        if c:
            msgs.append({"role": role, "content": c})
    msgs.append({"role": "user", "content": text})
    code, r = http("POST", "https://ai-gateway.vercel.sh/v1/chat/completions",
                   token=os.environ.get("VERCEL_AI_GATEWAY_API_KEY"),
                   body={"model": MODEL, "messages": msgs, "max_tokens": 300}, timeout=60)
    if code != 200:
        log({"llm_error": code, "r": r})
        return "Sorry, give me one sec and text that again? 🧁"
    return r["choices"][0]["message"]["content"].strip()


# ---------- turn handling ----------
def conv_id(turn):
    for k in ("conversationId", "conversation_id"):
        if turn.get(k):
            return str(turn[k])
    c = turn.get("conversation") or {}
    return str(c.get("id") or c.get("phone") or (turn.get("channel") or {}).get("conversationId") or "unknown")


def contact_name(turn):
    for path in (("contact", "name"), ("conversation", "contactName"), ("context", "contact", "name")):
        cur = turn
        for p in path:
            cur = cur.get(p) if isinstance(cur, dict) else None
        if cur:
            return str(cur)
    return ""


def send_text(turn, text, key):
    url = turn["keiki"]["turnUrl"]
    c, r = http("POST", url + "/messages", token=turn["turnToken"], body={"text": text, "idempotencyKey": key})
    log({"send_text": c, "key": key, "r": r})
    return c, r


def send_image(turn, path, key, ctype="image/png", filename=None):
    url = turn["keiki"]["turnUrl"]
    code, up = http("POST", url + "/attachments?filename=" + (filename or os.path.basename(path)), token=turn["turnToken"],
                    raw=open(path, "rb").read(), ctype=ctype)
    if code not in (200, 201):
        log({"upload_error": code, "r": up})
        return code, up
    log({"upload": code, "r": up})
    c, r = http("POST", url + "/actions", token=turn["turnToken"],
                body={"action": "send_file", "attachmentId": up.get("id") or (up.get("attachment") or {}).get("id"), "idempotencyKey": key})
    log({"send_file": c, "r": r})
    return c, r


def handle(turn):
    cid = conv_id(turn)
    tid = turn.get("turnId") or turn.get("id") or uuid.uuid4().hex
    msgs = turn.get("messages") or []
    notice = turn.get("notice") or {}
    notice_text = (notice.get("text") or "").strip()
    if not notice_text:
        for m in msgs:
            if m.get("silent") and (m.get("notice") or {}).get("text"):
                notice_text = m["notice"]["text"].strip()
    contact_texts = [m.get("text") or "" for m in msgs if not m.get("silent")]
    text = "\n".join(t for t in contact_texts if t).strip()

    with lock:
        member = state["members"].get(cid)

    # 1. Owner-side notices: promos and approval results, sent verbatim.
    if notice_text and not text:
        if notice_text.startswith("SEND:"):
            send_text(turn, notice_text[5:].strip(), f"{tid}-notice")
        return

    # 2. New member (or reset): welcome + coupon photo.
    if member is None:
        member = {"id": cid, "name": contact_name(turn), "joinedAt": time.strftime("%Y-%m-%d %H:%M:%S"),
                  "coupon": "SD-7K2P", "stamps": 0, "promos": [], "last": text}
        with lock:
            state["members"][cid] = member
        save()
        # Shan's design: the coupon is the surprise inside the gift. The link previews as the wrapped box,
        # the page plays Jingle Bells and reveals the coupon; the .usdz opens the box in AR.
        send_text(turn, "Ho ho ho! 🎅 You're in Cupcake Club, and Santa dropped you a gift. "
                        f"Unwrap it here (sound on): {GIFT_PAGE}", f"{tid}-welcome")
        g, _ = send_image(turn, GIFT, f"{tid}-gift", ctype="model/vnd.usdz+zip", filename="santa-gift.usdz")
        if g not in (200, 201):
            # No 3D box on this line: hand over the coupon itself so nobody leaves empty-handed.
            c, r = send_image(turn, COUPON, f"{tid}-coupon")
            if c not in (200, 201):
                send_text(turn, "Your free-cupcake code is SD-7K2P 🎟️ (show it at the counter)", f"{tid}-coupon-fallback")
        return

    # 3. Existing member: LLM reply, with approval + stamp markers.
    reply = llm(member, turn.get("history") or [], text or "(sent a message)")
    lines = reply.splitlines()
    approval = None
    out = []
    for ln in lines:
        s = ln.strip()
        if s.startswith("[[APPROVAL:"):
            approval = s[len("[[APPROVAL:"):].rstrip("]").strip()
        elif s == "[[STAMP]]":
            member["stamps"] = member.get("stamps", 0) + 1
        else:
            out.append(ln)
    member["last"] = text
    if approval:
        with lock:
            state["approvals"].append({"id": uuid.uuid4().hex[:8], "member": cid, "name": member.get("name", ""),
                                       "ask": approval, "text": text, "status": "pending",
                                       "at": time.strftime("%H:%M:%S")})
    save()
    send_text(turn, "\n".join(out).strip() or "On it! 🧁", f"{tid}-reply")


def complete(turn, ok=True, err=""):
    body = {"status": "completed"} if ok else {"status": "failed", "error": err[:300]}
    http("POST", turn["keiki"]["turnUrl"] + "/complete", token=turn["turnToken"], body=body)


def loop():
    while True:
        try:
            status["polling"] = True
            code, r = http("GET", BASE + "/api/v1/harness/inbox/next?wait=25", token=KEY, timeout=40)
            status["last_poll"] = time.time()
            if code != 200:
                status["last_error"] = f"{code} {r}"[:200]
                log({"poll_error": code, "r": r})
                time.sleep(5)
                continue
            turn = r.get("turn")
            if not turn:
                continue
            log({"turn": turn})
            try:
                handle(turn)
                complete(turn)
            except Exception as e:
                log({"handle_error": traceback.format_exc()})
                complete(turn, False, str(e))
        except Exception:
            status["last_error"] = traceback.format_exc()[-200:]
            log({"loop_error": traceback.format_exc()})
            time.sleep(3)


# ---------- panel actions ----------
def notice(conversation, text):
    return http("POST", f"{BASE}/api/v1/developer/agents/{AGENT}/notice", token=KEY,
                body={"text": "SEND:" + text, "phone": conversation})


def send_promo(ids, text):
    results = {}
    for cid in ids:
        c, r = notice(cid, text)
        results[cid] = {"code": c, "r": r}
        if c in (200, 201, 202):
            with lock:
                m = state["members"].get(cid)
                if m is not None:
                    m.setdefault("promos", []).append({"text": text, "at": time.strftime("%H:%M:%S")})
    save()
    return results


def reset(cid):
    with lock:
        state["members"].pop(cid, None)
        state["approvals"] = [a for a in state["approvals"] if a["member"] != cid]
    save()


def decide(aid, approve):
    with lock:
        a = next((x for x in state["approvals"] if x["id"] == aid), None)
    if not a:
        return {"error": "not found"}
    a["status"] = "approved" if approve else "denied"
    save()
    msg = (f"Good news! The owner approved it: {a['ask']} 🎉 Just show this text at the counter."
           if approve else f"Sorry, the owner couldn't do that one ({a['ask']}). Your free cupcake is still waiting though! 🧁")
    c, r = notice(a["member"], msg)
    return {"code": c, "r": r}


def start():
    if not KEY or not AGENT:
        print("harness: missing KEIKI_API_KEY or KEIKI_HARNESS_AGENT_ID; not polling")
        return
    t = threading.Thread(target=loop, daemon=True)
    t.start()
