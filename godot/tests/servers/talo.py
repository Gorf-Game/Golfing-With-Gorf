"""A stand-in for Talo (docs.trytalo.com), as far as scripts/online.gd uses it: python3 tests/servers/talo.py <port>.
With "real" after the port it passes everything on to the real Talo with curl instead, for a machine whose proxy adds the key.
Another leaderboard than "rounds" can follow that."""
import json, secrets, subprocess, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs
REAL = "real" in sys.argv
LIST = sys.argv[3] if len(sys.argv) > 3 else "rounds"
players, entries = {}, {}  # lower-case name: player; (player id, course): entry
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def say(self, code, body=None):
        b = b"" if body is None else body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def go(self):
        raw = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        if REAL:
            c = ["curl", "-sS", "-m", "20", "-X", self.command, "-w", "\n%{http_code}", "https://api.trytalo.com/v1" + self.path.replace("/rounds/", "/" + LIST + "/")]
            for k in ["x-talo-player", "x-talo-alias", "x-talo-session"]:
                if self.headers.get(k): c += ["-H", f"{k}: {self.headers[k]}"]
            if raw: c += ["-H", "Content-Type: application/json", "--data-binary", raw.decode()]
            o = subprocess.run(c, capture_output=True).stdout; body, _, code = o.rpartition(b"\n")
            print(self.command, self.path, code.decode(), "" if code.startswith(b"2") else body.decode()[:200], flush=True)
            return self.say(int(code) or 502, body)
        u = urlparse(self.path); b = json.loads(raw) if raw else {}; q = {k: v[0] for k, v in parse_qs(u.query).items()}
        if self.headers.get("Authorization") != "Bearer test": return self.say(401, {"message": "key"})
        p = next((p for p in players.values() if p["id"] == self.headers.get("x-talo-player")), None)
        mine = p and p["session"] == self.headers.get("x-talo-session")
        def inside(p):
            p["session"] = secrets.token_hex(8)
            return self.say(200, {"alias": self.alias(p), "sessionToken": p["session"]})
        if u.path == "/players/auth/register":
            n = b["identifier"]
            if n.lower() in players: return self.say(400, {"errorCode": "IDENTIFIER_TAKEN"})
            players[n.lower()] = p = {"id": secrets.token_hex(8), "alias": len(players) + 1, "name": n, "pw": b["password"]}
            return inside(p)
        if u.path == "/players/auth/login":
            p = players.get(b["identifier"].lower())
            return inside(p) if p and p["pw"] == b["password"] else self.say(401, {"errorCode": "INVALID_CREDENTIALS"})
        if u.path == "/players/auth" and self.command == "DELETE":
            if not mine: return self.say(401, {"errorCode": "INVALID_SESSION"})
            if b["currentPassword"] != p["pw"]: return self.say(403, {})
            del players[p["name"].lower()]
            for k in [k for k in entries if k[0] == p["id"]]: del entries[k]
            return self.say(204)
        if u.path == "/leaderboards/rounds/entries" and self.command == "POST":
            if not mine: return self.say(401, {"errorCode": "INVALID_SESSION"})
            k = (p["id"], json.dumps(b["props"])); was = entries.get(k)
            if not was or b["score"] < was["score"]: entries[k] = {"score": b["score"], "props": b["props"], "playerAlias": self.alias(p)}
            return self.say(200, {"entry": entries[k], "updated": bool(was)})
        if u.path == "/leaderboards/rounds/entries":
            l = sorted((e for e in entries.values() if {"key": q["propKey"], "value": q["propValue"]} in e["props"]), key=lambda e: e["score"]); at = int(q["page"]) * 50
            return self.say(200, {"entries": l[at:at + 50], "count": len(l), "isLastPage": at + 50 >= len(l)})
        self.say(404, {})
    def alias(self, p): return {"id": p["alias"], "identifier": p["name"], "player": {"id": p["id"]}}
    do_GET = do_POST = do_DELETE = go
ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
