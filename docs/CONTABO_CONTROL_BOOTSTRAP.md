# Contabo control-plane bootstrap — IRON YARD

This is a **read-only** first-stage diagnostic. It does not expose a shell service, install packages, change systemd units, or publish to Roblox.

## One-time VPS command

From a trusted SSH session on the existing Contabo VPS, after reviewing the script in this PR:

```bash
curl -fsSLo /tmp/iron-yard-bootstrap.sh https://raw.githubusercontent.com/dbrckk/Roblox-shooter/feat/contabo-control-bootstrap/tools/contabo/diagnose-control-plane.sh
bash /tmp/iron-yard-bootstrap.sh
```

Avoid piping remote content directly into bash. Do not paste credentials, private SSH keys, full environment variables, or raw Hermes logs into GitHub.

## Expected output

The script prints system capacity, Blender version, service names/status, process name counts, known repo states and report file **metadata** for missions #321/#322. It does not read or print report contents. The service and report locations are discovery heuristics, not guaranteed paths.

## Next step

Once the existing worker location and service are identified, implement a narrowly scoped, authenticated command channel. Authenticate the GitHub actor and enforce a strict allowlist, job timeouts, path restrictions, bounded outputs and secrets redaction. Post structured results to the originating GitHub issue. Keep Roblox publishing behind separate approval.

Related: #321 #322 and PR #320.
