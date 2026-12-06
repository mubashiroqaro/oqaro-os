#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCH="${1:-amd64}"
case "$ARCH" in amd64) PLATFORM=linux/amd64 ;; arm64) PLATFORM=linux/arm64 ;; *) echo "Usage: $0 [amd64|arm64]" >&2; exit 2 ;; esac
command -v docker >/dev/null || { echo "Docker Desktop or Docker Engine is required." >&2; exit 1; }
[[ -s "$ROOT/scripts/install-build-deps-debian.sh" ]] || { echo "Missing required build script: $ROOT/scripts/install-build-deps-debian.sh. Re-extract the complete OQARO source package." >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker is installed but its engine is unavailable. Start Docker Desktop and wait for Engine running." >&2; exit 1; }
mem_bytes="$(docker info --format '{{.MemTotal}}' 2>/dev/null || echo 0)"
if [[ "$mem_bytes" =~ ^[0-9]+$ ]] && (( mem_bytes < 6442450944 )); then
  echo "WARNING: Docker has less than 6 GiB RAM allocated. OQARO's desktop ISO build may run out of memory." >&2
  echo "If the build fails, increase Docker Desktop memory to 8 GiB or more (if your Mac has enough RAM)." >&2
fi
echo "Building OQARO OS for $ARCH in a privileged Debian 13 container."
echo "The first build downloads Debian packages and may take a while."
docker run --rm --privileged --platform "$PLATFORM" \
  -v "$ROOT:/workspace" -w /workspace debian:trixie \
  bash -lc 'chmod +x scripts/*.sh && ./scripts/install-build-deps-debian.sh && ./scripts/build-iso.sh "$1"' \
  oqaro-build "$ARCH"
echo "Build output: $ROOT/build/"
