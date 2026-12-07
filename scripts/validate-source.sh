#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

python3 - "$ROOT" <<'PY'
from pathlib import Path
import ast
import subprocess
import sys

root = Path(sys.argv[1])
python_files = sorted((root / "apps").rglob("*.py"))
for path in python_files:
    ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
print(f"Python syntax: OK ({len(python_files)} files)")

shell_files = sorted((root / "scripts").glob("*.sh"))
for path in shell_files:
    subprocess.run(["bash", "-n", str(path)], check=True)
print(f"Shell syntax: OK ({len(shell_files)} scripts)")

required = [
    "README.md", "VERSION", "oqaro-os.toml",
    "config/package-lists/oqaro-desktop.list.chroot",
    "config/includes.chroot/etc/os-release",
    "scripts/build-iso.sh", "scripts/build-with-docker.sh",
    "scripts/install-build-deps-debian.sh", "scripts/install-oqaro-apps.sh",
    "scripts/patch-live-build-contents.sh", "scripts/preflight-build.sh",
    "scripts/verify-iso.sh",
]
missing = [item for item in required if not (root / item).is_file()]
if missing:
    raise SystemExit("Missing required files: " + ", ".join(missing))

version = (root / "VERSION").read_text(encoding="utf-8").strip()
manifest = (root / "oqaro-os.toml").read_text(encoding="utf-8")
os_release = (root / "config/includes.chroot/etc/os-release").read_text(encoding="utf-8")
if f'version = "{version}"' not in manifest:
    raise SystemExit("Version mismatch: oqaro-os.toml")
if f'VERSION="{version}"' not in os_release:
    raise SystemExit("Version mismatch: staged os-release")

package_file = root / "config/package-lists/oqaro-desktop.list.chroot"
seen = set()
for raw in package_file.read_text(encoding="utf-8").splitlines():
    line = raw.strip()
    if not line or line.startswith("#"):
        continue
    for package in line.split():
        if package in seen:
            raise SystemExit(f"Duplicate package declaration: {package}")
        seen.add(package)

print("Required project structure: OK")
print("Release metadata: OK")
print(f"Package manifest: OK ({len(seen)} entries)")
PY

echo "OQARO source validation passed."