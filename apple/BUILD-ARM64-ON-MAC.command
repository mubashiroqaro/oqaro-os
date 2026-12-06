#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [[ "$(uname -s)" != "Darwin" ]]; then echo "Run this on macOS." >&2; exit 1; fi
if ! command -v docker >/dev/null || ! docker info >/dev/null 2>&1; then
  echo "Install and start Docker Desktop for Mac, then rerun this file." >&2; exit 1
fi
for required in scripts/build-with-docker.sh scripts/install-build-deps-debian.sh scripts/build-iso.sh scripts/preflight-build.sh scripts/verify-iso.sh; do
  [[ -s "$ROOT/$required" ]] || { echo "OQARO package is incomplete: missing $required. Download and extract the complete Apple Silicon test kit again." >&2; exit 1; }
done
chmod +x "$ROOT"/scripts/*.sh
"$ROOT/scripts/build-with-docker.sh" arm64
ISO="$ROOT/build/OQARO-OS-$(tr -d '[:space:]' < "$ROOT/VERSION")-arm64.iso"
[[ -s "$ISO" ]] || { echo "Build did not produce the expected ISO: $ISO" >&2; exit 1; }
mkdir -p "$HOME/Desktop/OQARO-OS-Apple-Test"
cp "$ISO" "$HOME/Desktop/OQARO-OS-Apple-Test/"
cp "$ISO.sha256" "$HOME/Desktop/OQARO-OS-Apple-Test/"
cp "$ROOT/apple/UTM-SETUP.md" "$HOME/Desktop/OQARO-OS-Apple-Test/"
echo "Ready: $HOME/Desktop/OQARO-OS-Apple-Test"
open "$HOME/Desktop/OQARO-OS-Apple-Test"
