#!/usr/bin/env bash
# Optional import of a rendered report feed. Never fetch from a retired Pages origin.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${CROSS_REPO_LATEST_URL:?Set the URL of a rendered report feed}"
OUT="$ROOT/_data/github_trending_latest.json"
TMP="$(mktemp)"

mkdir -p "$ROOT/_data"

if curl -fsSL --max-time 20 "$SRC" -o "$TMP" 2>/dev/null &&
   python3 - "$TMP" "$OUT" <<'PY' 2>/dev/null
import json, sys
raw = json.load(open(sys.argv[1]))
src = raw.get("source") or "github-trending"
items = []
for it in raw["items"]:
    title, path, date = it["title"], it["path"], it["published_at"]
    if not (title and path and date):
        raise ValueError("条目缺字段")
    items.append({"title": title, "url": path, "published_at": date, "source": src})
json.dump({"source": src, "items": items}, open(sys.argv[2], "w"), ensure_ascii=False, indent=1)
print(len(items))
PY
then
  rm -f "$TMP"
  echo "[cross-repo-latest] ok: $(python3 -c "import json;print(len(json.load(open('$OUT'))['items']))") entries from $SRC"
else
  rm -f "$TMP"
  echo '{"source":"github-trending","items":[]}' > "$OUT"
  echo "[cross-repo-latest] WARN unreachable or malformed, degrading to empty: $SRC" >&2
fi
