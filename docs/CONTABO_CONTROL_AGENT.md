# IRON YARD — GitHub control bridge (phase 1)

The bridge in `tools/contabo/control-agent.py` is a **read-only, allowlisted** agent. It polls owner-authored issues in `dbrckk/Roblox-shooter` carrying the `iron-yard-control` label. An issue body must contain **exactly one** of:

```text
CONTROL_ACTION=health
CONTROL_ACTION=blender-version
CONTROL_ACTION=service-status
CONTROL_ACTION=disk-memory
```

It posts a bounded result comment to the same issue. It does **not** execute user-provided shell commands or publish to Roblox. Treat issue labels and authorship as a first gate, not a substitute for protecting the GitHub token. The owner login is set through `IRON_YARD_CONTROL_OWNER`.

## One-time deployment on Contabo (administrator)

Review code first. Use a fine-grained GitHub token scoped to this repository with **Issues read/write**; store it only on VPS, never in the repo or issue.

```bash
sudo useradd --system --home-dir /var/lib/iron-yard-control --shell /usr/sbin/nologin iron-yard 2>/dev/null || true
sudo install -d -o iron-yard -g iron-yard -m 0700 /var/lib/iron-yard-control
sudo install -d -m 0755 /opt/iron-yard /etc/iron-yard
sudo install -m 0755 tools/contabo/control-agent.py /opt/iron-yard/control-agent.py
sudo install -m 0644 tools/contabo/iron-yard-control.service /etc/systemd/system/iron-yard-control.service
sudo sh -c 'umask 077; printf "IRON_YARD_GITHUB_TOKEN=REPLACE_WITH_TOKEN\\nIRON_YARD_CONTROL_OWNER=dbrckk\\n" > /etc/iron-yard/control.env'
sudo chmod 0600 /etc/iron-yard/control.env
# Edit /etc/iron-yard/control.env to replace placeholder locally, without pasting secrets into chat.
sudo systemctl daemon-reload
sudo systemctl enable --now iron-yard-control.service
sudo systemctl status iron-yard-control.service --no-pager
```

Install files from the checked-out PR branch, not from an unreviewed web response. Create the `iron-yard-control` label in GitHub and then create a new issue authored by the owner with that label and `CONTROL_ACTION=health`. Wait up to 90 seconds for a structured result comment.

**Limitations:** no direct ChatGPT-to-VPS SSH; no write actions yet. The initial proof is a health result from the actual Contabo host. A later phase can add scoped Blender jobs, artifact delivery, and Open Cloud release gates after verification.

**Recovery:** `sudo journalctl -u iron-yard-control -n 50 --no-pager` (inspect and redact before sharing). Revoke the token to immediately stop authenticated GitHub access. `sudo systemctl disable --now iron-yard-control` to stop the bridge.
