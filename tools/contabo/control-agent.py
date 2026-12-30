#!/usr/bin/env python3
"""Read-only, owner-authorized GitHub issue command agent for IRON YARD."""
import json, os, re, sys, time, urllib.request, urllib.error, subprocess, datetime, shutil, pathlib
REPO = "dbrckk/Roblox-shooter"
API = "https://api.github.com"
TOKEN = os.environ.get("IRON_YARD_GITHUB_TOKEN", "")
OWNER = os.environ.get("IRON_YARD_CONTROL_OWNER", "dbrckk")
POLL = max(30, int(os.environ.get("IRON_YARD_POLL_SECONDS", "90")))
STATE = pathlib.Path(os.environ.get("IRON_YARD_STATE_DIR", os.path.expanduser("~/.local/state/iron-yard-control")))
ALLOWED = {"health", "blender-version", "service-status", "disk-memory"}
SERVICES = {"iron-yard-worker.service", "hermes.service", "blender-mcp.service"}
def request(method, path, payload=None):
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request(API + path, data=data, method=method, headers={
        "Authorization": "Bearer " + TOKEN, "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28", "User-Agent": "iron-yard-control/1",
        "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=15) as res:
            return json.load(res)
    except urllib.error.HTTPError as exc:
        # Keep credentials and full response bodies out of the journal.
        try:
            msg = json.loads(exc.read(4096)).get("message", "")
        except (ValueError, AttributeError):
            msg = ""
        msg = str(msg).replace(TOKEN, "[REDACTED]") if TOKEN else str(msg)
        msg = " ".join(msg.split())[:300]
        required = exc.headers.get("X-Accepted-GitHub-Permissions", "")
        remaining = exc.headers.get("X-RateLimit-Remaining", "?")
        print(f"github_http_error method={method} status={exc.code} "
              f"message={msg!r} required_permissions={required!r} "
              f"rate_remaining={remaining}", file=sys.stderr, flush=True)
        raise
def run(argv):
    try:
        p = subprocess.run(argv, capture_output=True, text=True, timeout=12, check=False,
                           env={"PATH": "/usr/local/bin:/usr/bin:/bin", "LC_ALL": "C"})
        return {"exit_code": p.returncode, "output": (p.stdout + p.stderr)[:1200]}
    except (OSError, subprocess.TimeoutExpired) as exc:
        return {"exit_code": -1, "output": type(exc).__name__}
def execute(action):
    if action == "health":
        return {"status": "ok", "utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
                "python": sys.version.split()[0], "blender_available": bool(shutil.which("blender"))}
    if action == "blender-version":
        return run(["blender", "-b", "--factory-startup", "--version"])
    if action == "service-status":
        return {s: run(["systemctl", "is-active", s]) for s in sorted(SERVICES)}
    if action == "disk-memory":
        return {"disk": run(["df", "-h", "/"]), "memory": run(["free", "-m"])}
    raise ValueError("unapproved action")
def handle(issue, seen):
    number = issue["number"]
    # Issues, not pull requests. Owner must author the original issue.
    if "pull_request" in issue or issue.get("user", {}).get("login", "").lower() != OWNER.lower():
        return
    labels = {x["name"] for x in issue.get("labels", [])}
    if "iron-yard-control" not in labels:
        return
    body = issue.get("body") or ""
    matches = re.findall(r"(?m)^CONTROL_ACTION=(health|blender-version|service-status|disk-memory)$", body)
    if len(matches) != 1:
        return
    action = matches[0]
    key = str(number) + ":" + action
    if key in seen:
        return
    result = execute(action)
    # No shell commands, paths, credentials or arbitrary issue text echoed back.
    output = {"control_plane": 1, "issue": number, "action": action,
              "result": result, "completed_at": datetime.datetime.now(datetime.timezone.utc).isoformat()}
    # Persist before posting to prevent duplicate execution on restart. Failed posts are retried.
    pending = STATE / ("pending-" + str(number) + ".json")
    atomic_write(pending, output)
    post_pending(pending, seen)
def atomic_write(path, data):
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(data))
    tmp.replace(path)
def post_pending(path, seen):
    data = json.loads(path.read_text())
    key = str(data["issue"]) + ":" + data["action"]
    if key not in seen:
        body = "IRON_YARD_CONTROL_RESULT\n" + "```json\n" + json.dumps(data, indent=2) + "\n```"
        request("POST", "/repos/" + REPO + "/issues/" + str(data["issue"]) + "/comments", {"body": body})
        seen.add(key)
        atomic_write(STATE / "seen.json", sorted(seen))
        print(f"control_result_posted issue={data['issue']} action={data['action']}", flush=True)
    path.unlink()
def main():
    if not TOKEN:
        sys.exit("IRON_YARD_GITHUB_TOKEN must be provided via systemd environment file")
    STATE.mkdir(parents=True, exist_ok=True, mode=0o700)
    os.chmod(STATE, 0o700)
    while True:
        try:
            seen_path = STATE / "seen.json"
            seen = set(json.loads(seen_path.read_text())) if seen_path.exists() else set()
            for pending in sorted(STATE.glob("pending-*.json")):
                post_pending(pending, seen)
            issues = request("GET", "/repos/" + REPO + "/issues?state=open&labels=iron-yard-control&per_page=50")
            for issue in issues:
                handle(issue, seen)
        except (urllib.error.URLError, OSError, ValueError, KeyError) as exc:
            print("poll_error=" + type(exc).__name__, file=sys.stderr, flush=True)
        time.sleep(POLL)
if __name__ == "__main__":
    main()
