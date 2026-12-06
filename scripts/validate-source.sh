#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
python3 - "$ROOT" <<'PY'
from pathlib import Path
import ast, sys
root = Path(sys.argv[1])
for p in (root / 'apps').rglob('*.py'):
    ast.parse(p.read_text(encoding='utf-8'), filename=str(p))
print('Python syntax: OK')
for p in (root / 'scripts').glob('*.sh'):
    import subprocess
    subprocess.run(['bash', '-n', str(p)], check=True)
print('Shell syntax: OK')
required = [
    root/'README.md', root/'config/package-lists/oqaro-desktop.list.chroot',
    root/'apps/oqaro-welcome/main.py', root/'apps/oqaro-settings/main.py', root/'apps/oqaro-control-centre/main.py', root/'apps/oqaro-shell/main.py', root/'apps/oqaro-explorer/main.py', root/'apps/oqaro-notifications/main.py', root/'apps/oqaro-notifications/daemon.py', root/'apps/oqaro-store/main.py',
    root/'docs/ARCHITECTURE.md', root/'docs/DESKTOP-APPS.md', root/'docs/RELEASE-0.4.0.md', root/'docs/RELEASE-0.5.0.md', root/'docs/BUILDING.md', root/'scripts/build-iso.sh', root/'docs/RELEASE-0.7.0.md', root/'apps/oqaro-recovery/main.py', root/'apps/oqaro-session/lock.py', root/'apps/oqaro-session/desktops.py', root/'apps/oqaro-workspaces/main.py', root/'apps/oqaro-diagnostics/main.py', root/'docs/RELEASE-0.8.0.md'
]
missing = [str(p.relative_to(root)) for p in required if not p.is_file()]
if missing: raise SystemExit('Missing files: ' + ', '.join(missing))
print('Project structure: OK')
PY
