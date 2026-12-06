#!/usr/bin/env bash
# Validate OQARO's source tree and build host before live-build modifies anything.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCH="${1:-amd64}"
case "$ARCH" in amd64|arm64) ;; *) echo "Unsupported architecture: $ARCH (use amd64 or arm64)." >&2; exit 2 ;; esac

required=(VERSION oqaro-os.toml config/package-lists/oqaro-desktop.list.chroot config/includes.chroot/etc/os-release config/includes.chroot/etc/sddm.conf.d/10-oqaro-theme.conf config/includes.chroot/usr/share/sddm/themes/oqaro/Main.qml config/includes.chroot/usr/share/sddm/themes/oqaro/background.svg config/includes.chroot/usr/share/sddm/themes/oqaro/theme.conf scripts/install-oqaro-apps.sh scripts/install-build-deps-debian.sh scripts/build-with-docker.sh scripts/build-iso.sh scripts/verify-iso.sh)
for rel in "${required[@]}"; do
  [[ -s "$ROOT/$rel" ]] || { echo "Required project file is missing or empty: $rel" >&2; exit 1; }
done
version="$(tr -d '[:space:]' < "$ROOT/VERSION")"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.-]+)?$ ]] || { echo "Invalid VERSION value: $version" >&2; exit 1; }
grep -Fq "version = \"$version\"" "$ROOT/oqaro-os.toml" || { echo "oqaro-os.toml version does not match VERSION ($version)." >&2; exit 1; }

# Catch duplicate package declarations; they obscure maintenance and can mask list drift.
awk '
  /^[[:space:]]*#/ || NF == 0 { next }
  { for (i=1; i<=NF; i++) if ($i in seen) { print "Duplicate package: " $i > "/dev/stderr"; bad=1 } else seen[$i]=1 }
  END { exit bad }
' "$ROOT/config/package-lists/oqaro-desktop.list.chroot"

if [[ "${OQARO_PREFLIGHT_HOST:-0}" == 1 ]]; then
  command -v lb >/dev/null || { echo "live-build is not installed. Run scripts/install-build-deps-debian.sh." >&2; exit 1; }
  command -v xorriso >/dev/null || { echo "xorriso is not installed. Run scripts/install-build-deps-debian.sh." >&2; exit 1; }
  command -v debootstrap >/dev/null || { echo "debootstrap is not installed. Run scripts/install-build-deps-debian.sh." >&2; exit 1; }
  [[ "$(dpkg --print-architecture)" == "$ARCH" ]] || { echo "Host architecture $(dpkg --print-architecture) does not match requested $ARCH. Use the Docker builder for cross-architecture builds." >&2; exit 1; }
  free_kb="$(df -Pk "$ROOT" | awk 'NR==2 {print $4}')"
  if (( free_kb < 12000000 )); then echo "At least 12 GB of free disk space is recommended; found $((free_kb/1024)) MB." >&2; exit 1; fi
fi
printf 'OQARO source preflight passed: version=%s architecture=%s\n' "$version" "$ARCH"
