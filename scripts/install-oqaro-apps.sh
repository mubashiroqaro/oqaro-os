#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="${1:-/}"
install -d "$DEST/usr/lib/oqaro/session" "$DEST/usr/lib/oqaro/recovery" "$DEST/usr/lib/oqaro/workspaces" "$DEST/usr/lib/oqaro/diagnostics"
install -m 0755 "$ROOT/apps/oqaro-session/lock.py" "$DEST/usr/lib/oqaro/session/lock.py"
install -m 0755 "$ROOT/apps/oqaro-session/desktops.py" "$DEST/usr/lib/oqaro/session/desktops.py"
install -m 0755 "$ROOT/apps/oqaro-recovery/main.py" "$DEST/usr/lib/oqaro/recovery/main.py"

install -m 0755 "$ROOT/apps/oqaro-workspaces/main.py" "$DEST/usr/lib/oqaro/workspaces/main.py"
install -m 0755 "$ROOT/apps/oqaro-diagnostics/main.py" "$DEST/usr/lib/oqaro/diagnostics/main.py"
