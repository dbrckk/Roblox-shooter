#!/usr/bin/env python3
"""Local-only HTTP telemetry collector. Put HTTPS reverse proxy with IP/rate limits in front.

Environment:
 IY_TELEMETRY_SECRET: dedicated long random shared secret (not Roblox API key).
 IY_TELEMETRY_DB: JSONL path (default /var/lib/iron-yard/blender-telemetry.jsonl)
 Never expose this HTTP listener directly to the internet.
"""
import hmac
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import time

SECRET = os.environ.get("IY_TELEMETRY_SECRET", "")
DB = Path(os.environ.get("IY_TELEMETRY_DB", "/var/lib/iron-yard/blender-telemetry.jsonl"))
if len(SECRET) < 32:
    raise SystemExit("Set IY_TELEMETRY_SECRET to a dedicated random string >= 32 characters")
DB.parent.mkdir(parents=True, exist_ok=True)

class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        return  # Do not log request headers or secrets.

    def reply(self, status, payload):
        data = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/health":
            self.reply(200, {"ok": True})
        else:
            self.reply(404, {"error": "not_found"})

    def do_POST(self):
        if self.path != "/v1/blender-cover":
            return self.reply(404, {"error": "not_found"})
        auth = self.headers.get("Authorization", "")
        if not hmac.compare_digest(auth, "Bearer " + SECRET):
            return self.reply(401, {"error": "unauthorized"})
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            return self.reply(400, {"error": "invalid_length"})
        if not 0 < length <= 4096:
            return self.reply(413, {"error": "invalid_size"})
        try:
            payload = json.loads(self.rfile.read(length))
        except (ValueError, UnicodeDecodeError):
            return self.reply(400, {"error": "invalid_json"})
        if not isinstance(payload, dict) or payload.get("assetId") != 83859410103335:
            return self.reply(422, {"error": "invalid_asset"})
        allowed = ("assetId", "loaded", "attempted", "partCount", "placements", "lastScale", "lastCollider", "lastPlacementAt", "error", "placeId", "jobId")
        clean = {k: payload[k] for k in allowed if k in payload and isinstance(payload[k], (str, bool, int, float, type(None)))}
        clean["receivedAt"] = int(time.time())
        fd = os.open(DB, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
        with os.fdopen(fd, "a") as out:
            out.write(json.dumps(clean, separators=(",", ":")) + "\n")
        self.reply(202, {"accepted": True})

if __name__ == "__main__":
    print("IRON YARD telemetry receiver listening on 127.0.0.1:8765; HTTPS reverse proxy required")
    ThreadingHTTPServer(("127.0.0.1", 8765), Handler).serve_forever()
