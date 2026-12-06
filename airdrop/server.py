#!/usr/bin/env python3
"""Cupcake Club AirDrop control panel. Run: python3 server.py  -> http://localhost:8787"""
import json, os, subprocess, threading, time
import harness
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
CARD = os.path.join(HERE, "store.vcf")
PROMO = os.path.join(os.path.dirname(HERE), "assets", "promo.png")
FILES = {"card": CARD, "promo": PROMO}
SEEN = os.path.join(HERE, "seen.json")
VISIT_GAP = int(os.environ.get("CC_VISIT_GAP", "120"))   # seconds away before a sighting counts as a new visit
lock = threading.Lock()
helper = None
current = "card"          # which file the AirDrop sheet is sharing
seen = json.load(open(SEEN)) if os.path.exists(SEEN) else {}
seen_lock = threading.Lock()


def save_seen():
    with seen_lock:
        json.dump(seen, open(SEEN, "w"), indent=2)


def record(devices):
    """Remember every device the sheet shows: first/last seen and how many separate visits."""
    now = time.time(); changed = False
    with seen_lock:
        for d in devices:
            s = seen.get(d["id"])
            if s is None:
                seen[d["id"]] = {"name": d["name"], "first": now, "last": now, "visits": 1, "sent": []}; changed = True
            else:
                if now - s["last"] > VISIT_GAP:
                    s["visits"] += 1; changed = True
                s["last"] = now
    if changed:
        save_seen()


def enrich(r):
    with seen_lock:
        for d in r.get("devices", []):
            s = seen.get(d["id"], {})
            d["visits"] = s.get("visits", 1); d["first"] = s.get("first"); d["last"] = s.get("last")
            d["sent"] = s.get("sent", [])
    r["mode"] = current
    return r


def watch():
    while True:
        try:
            record(ask("list").get("devices", []))
        except Exception:
            pass
        time.sleep(3)


def send(ids, kind):
    """AirDrop `kind` (card or promo) to device ids, switching the sheet's file first if needed."""
    global current
    if kind not in FILES:
        return {"error": "unknown kind"}
    if kind != current:
        ask("open " + FILES[kind]); current = kind
        for _ in range(30):                       # wait for the new sheet to list the targets again
            have = {d["id"] for d in ask("list").get("devices", [])}
            if all(i in have for i in ids):
                break
            time.sleep(0.5)
    r = ask("send " + json.dumps(ids))
    with seen_lock:
        for i in r.get("sent", []):
            seen.setdefault(i, {"name": i.rsplit("#", 1)[0], "first": time.time(), "last": time.time(), "visits": 1, "sent": []})
            seen[i]["sent"].append({"kind": kind, "at": time.time()})
    save_seen()
    return r


def start_helper():
    global helper
    helper = subprocess.Popen([os.path.join(HERE, "helper"), CARD], stdin=subprocess.PIPE,
                              stdout=subprocess.PIPE, text=True, bufsize=1)


def ask(cmd):
    with lock:
        if helper is None or helper.poll() is not None:
            start_helper()
        helper.stdin.write(cmd + "\n"); helper.stdin.flush()
        return json.loads(helper.stdout.readline())


class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def send_json(self, obj, code=200):
        body = json.dumps(obj).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)

    def do_GET(self):
        if self.path == "/api/devices":
            return self.send_json(enrich(ask("list")))
        if self.path == "/api/members":
            with harness.lock:
                return self.send_json({"members": list(harness.state["members"].values()),
                                       "approvals": harness.state["approvals"], "status": harness.status})
        if self.path == "/logo.jpg":
            data = open(os.path.join(HERE, "logo.jpg"), "rb").read()
            self.send_response(200); self.send_header("Content-Type", "image/jpeg"); self.end_headers()
            return self.wfile.write(data)
        data = open(os.path.join(HERE, "index.html"), "rb").read()
        self.send_response(200); self.send_header("Content-Type", "text/html; charset=utf-8"); self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        n = int(self.headers.get("Content-Length") or 0)
        body = json.loads(self.rfile.read(n) or b"{}")
        if self.path == "/api/send":
            return self.send_json(send(body.get("ids", []), body.get("kind", "card")))
        if self.path == "/api/promo":
            return self.send_json(harness.send_promo(body.get("ids", []), body.get("text", "")))
        if self.path == "/api/reset":
            harness.reset(body.get("id", "")); return self.send_json({"ok": True})
        if self.path == "/api/decide":
            return self.send_json(harness.decide(body.get("id", ""), bool(body.get("approve"))))
        if self.path == "/api/forget":   # {"id": "Name#0"} forgets one device; {} forgets every device
            with seen_lock:
                if body.get("id"): seen.pop(body["id"], None)
                else: seen.clear()
            save_seen(); return self.send_json({"ok": True})
        if self.path == "/api/open":
            return self.send_json(ask("open"))
        self.send_json({"error": "not found"}, 404)


if __name__ == "__main__":
    start_helper()
    harness.start()
    threading.Thread(target=watch, daemon=True).start()
    print("Cupcake Club control panel: http://localhost:8787")
    ThreadingHTTPServer(("127.0.0.1", 8787), H).serve_forever()
