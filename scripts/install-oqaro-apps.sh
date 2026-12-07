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

# OQARO infrastructure command-line tools
install -d "$DEST/usr/lib/oqaro/infrastructure" "$DEST/usr/local/bin"
install -m 0755 "$ROOT/apps/oqaro-infrastructure/opm.py" "$DEST/usr/lib/oqaro/infrastructure/opm.py"
install -m 0755 "$ROOT/apps/oqaro-infrastructure/vm.py" "$DEST/usr/lib/oqaro/infrastructure/vm.py"
install -m 0755 "$ROOT/apps/oqaro-infrastructure/health.py" "$DEST/usr/lib/oqaro/infrastructure/health.py"
cat > "$DEST/usr/local/bin/opm" <<'EOF'
#!/bin/sh
exec /usr/bin/python3 /usr/lib/oqaro/infrastructure/opm.py "$@"
EOF
cat > "$DEST/usr/local/bin/oqaro-vm" <<'EOF'
#!/bin/sh
exec /usr/bin/python3 /usr/lib/oqaro/infrastructure/vm.py "$@"
EOF
cat > "$DEST/usr/local/bin/oqaro-health" <<'EOF'
#!/bin/sh
exec /usr/bin/python3 /usr/lib/oqaro/infrastructure/health.py "$@"
EOF
chmod 0755 "$DEST/usr/local/bin/opm" "$DEST/usr/local/bin/oqaro-vm" "$DEST/usr/local/bin/oqaro-health"
