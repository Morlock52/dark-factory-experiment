#!/usr/bin/env bash
# Refresh the xAI OAuth bearer into Archon's env, then run Archon.
# Archon 0.8.0's bundled Pi adapter does not read ~/.pi/agent/auth.json OAuth
# for xai; it wants XAI_API_KEY. Pi can mint a short-lived bearer from the
# existing subscription login.
set -euo pipefail

ARCHON_ENV="${ARCHON_HOME:-$HOME/.archon}/.env"
mkdir -p "$(dirname "$ARCHON_ENV")"

if ! command -v pi >/dev/null 2>&1; then
  echo "pi is not on PATH" >&2
  exit 1
fi
if ! command -v archon >/dev/null 2>&1; then
  echo "archon is not on PATH (expected ~/.local/bin/archon)" >&2
  exit 1
fi

TOKEN="$(pi auth print-bearer-token --provider xai --model grok-4.6)"
if [ -z "$TOKEN" ]; then
  echo "Failed to mint xAI bearer. Run: pi  then /login xai" >&2
  exit 1
fi

python3 - "$ARCHON_ENV" "$TOKEN" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
token = sys.argv[2]
existing = path.read_text() if path.exists() else ""
lines = [ln for ln in existing.splitlines() if not ln.startswith("XAI_API_KEY=")]
keep = {
    "DEFAULT_AI_ASSISTANT=pi",
    "CLAUDE_BIN_PATH=/Users/morlock/.local/bin/claude",
}
for item in keep:
    key = item.split("=", 1)[0]
    if not any(ln.startswith(key + "=") for ln in lines):
        lines.append(item)
lines.append(f"XAI_API_KEY={token}")
path.write_text("\n".join(lines) + "\n")
path.chmod(0o600)
PY

exec archon "$@"
