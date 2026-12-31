#!/usr/bin/env bash
# Verify archive inputs without running a site build or modifying the checkout.
set -euo pipefail
cd "$(dirname "$0")/.."
ruby scripts/validate-site.rb
"${TD_PIPELINE_PYTHON:-python3}" - <<'PY'
import json
from pathlib import Path

packages = sorted(Path("sources").glob("*/posts/**/*.metadata.json"))
if not packages:
    raise SystemExit("No article metadata found")
for meta in packages:
    data = json.loads(meta.read_text(encoding="utf-8"))
    if not data.get("content_file"):
        raise SystemExit(f"{meta}: missing content_file")
    for field, value in data.items():
        if not field.endswith("_file") or value is None:
            continue
        target = (meta.parent / value).resolve()
        if meta.parent.resolve() not in target.parents or not target.is_file():
            raise SystemExit(f"{meta}: invalid {field} reference")
print(f"Verified files referenced by {len(packages)} article packages")
PY
