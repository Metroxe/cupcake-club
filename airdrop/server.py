#!/usr/bin/env python3
"""Cupcake Club AirDrop control panel. Run: python3 server.py  -> http://localhost:8787"""
import json, os, subprocess, threading
import harness
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
CARD = os.path.join(HERE, "store.vcf")
lock = threading.Lock()
helper = None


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
            return self.send_json(ask("list"))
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
            return self.send_json(ask("send " + json.dumps(body.get("ids", []))))
        if self.path == "/api/promo":
            return self.send_json(harness.send_promo(body.get("ids", []), body.get("text", "")))
        if self.path == "/api/reset":
            harness.reset(body.get("id", "")); return self.send_json({"ok": True})
        if self.path == "/api/decide":
            return self.send_json(harness.decide(body.get("id", ""), bool(body.get("approve"))))
        if self.path == "/api/open":
            return self.send_json(ask("open"))
        self.send_json({"error": "not found"}, 404)


if __name__ == "__main__":
    start_helper()
    harness.start()
    print("Cupcake Club control panel: http://localhost:8787")
    ThreadingHTTPServer(("127.0.0.1", 8787), H).serve_forever()
