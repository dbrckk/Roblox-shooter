#!/usr/bin/env bash
# Read-only IRON YARD / Hermes / Blender MCP bootstrap diagnostics.
set -Eeuo pipefail
export LC_ALL=C
printf 'IRON_YARD_BOOTSTRAP_V1\n'
printf 'utc=%s\n' "$(date -u +%FT%TZ)"
printf 'host=%s\n' "$(hostname | cut -c1-32)"
printf 'user=%s\n' "$(id -un)"
printf 'kernel=%s\n' "$(uname -sr)"
printf 'disk_workspace='; df -h / | awk 'NR==2 {print $4 " free"}'
printf 'memory='; free -m | awk '/^Mem:/ {print $7 " MB available"}'
printf 'blender='; if command -v blender >/dev/null 2>&1; then timeout 12 blender -b --factory-startup --version 2>/dev/null | head -n 1; else echo 'missing'; fi
printf '\nSERVICES (names and status only)\n'
systemctl list-units --all --type=service --no-pager --no-legend 2>/dev/null | awk 'tolower($1) ~ /(hermes|iron.yard|blender|mcp)/ {print $1, $3, $4}' | head -n 30 || true
printf '\nPROCESSES (names only; no arguments)\n'
ps -eo comm= 2>/dev/null | grep -Ei '^(blender|hermes|python|node)$' | sort | uniq -c || true
printf '\nGIT REPOSITORIES (status only)\n'
for dir in "$HOME/Roblox-shooter" "$HOME/iron-yard" /opt/iron-yard /srv/iron-yard; do
  if git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    printf 'repo=%s branch=%s dirty_files=%s\n' "$dir" "$(git -C "$dir" branch --show-current)" "$(git -C "$dir" status --porcelain | wc -l)"
  fi
done
printf '\nREPORT FILES (metadata only, no contents)\n'
for dir in "$HOME/iron-yard-worker" "$HOME/.hermes" /opt/iron-yard /srv/iron-yard; do
  if [ -d "$dir" ]; then
    find "$dir" -maxdepth 4 -type f \( -iname '*321*' -o -iname '*322*' \) -printf '%TY-%Tm-%Td %TH:%TM %s bytes %f\n' 2>/dev/null | head -n 25 || true
  fi
done
printf '\nRESULT=read_only_diagnostic_complete\n'
