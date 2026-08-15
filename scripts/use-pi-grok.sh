#!/usr/bin/env bash
# Remap this checkout's production Dark Factory workflows onto Pi + grok-4.6.
# Idempotent. Upstream files stay otherwise unchanged. Restore with:
#   git checkout -- .archon/workflows/dark-factory-*.yaml
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WF="$ROOT/.archon/workflows"
REASONING="xai/grok-4.6"
CHEAP="xai/grok-4.6"

python3 - "$WF" "$REASONING" "$CHEAP" <<'PY'
import pathlib
import re
import sys

wf_dir = pathlib.Path(sys.argv[1])
reasoning = sys.argv[2]
cheap = sys.argv[3]
files = [
    "dark-factory-triage.yaml",
    "dark-factory-fix-github-issue.yaml",
    "dark-factory-validate-pr.yaml",
    "dark-factory-comprehensive-test.yaml",
]

for name in files:
    path = wf_dir / name
    text = path.read_text()
    original = text
    text = re.sub(r"^provider:\s*claude\s*$", "provider: pi", text, count=1, flags=re.M)
    text = re.sub(r"^model:\s*sonnet\s*$", f"model: {reasoning}", text, count=1, flags=re.M)
    text = re.sub(r"^(\s+)model:\s*haiku\s*$", rf"\1provider: pi\n\1model: {cheap}", text, flags=re.M)
    text = re.sub(r"^(\s+)model:\s*sonnet\s*$", rf"\1provider: pi\n\1model: {reasoning}", text, flags=re.M)
    text = text.replace('OWNER="coleam00"', 'OWNER="Morlock52"')
    if text == original:
        print(f"unchanged: {name}")
    else:
        path.write_text(text)
        print(f"remapped:  {name}")
PY
