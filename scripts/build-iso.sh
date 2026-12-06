#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCH="${1:-amd64}"
case "$ARCH" in amd64|arm64) ;; *) echo "Usage: sudo $0 [amd64|arm64]" >&2; exit 2 ;; esac
if [[ $EUID -ne 0 ]]; then echo "Run with sudo: sudo $0 $ARCH" >&2; exit 1; fi
OQARO_PREFLIGHT_HOST=1 "$ROOT/scripts/preflight-build.sh" "$ARCH"
command -v lb >/dev/null || { echo "live-build is missing. Run scripts/install-build-deps-debian.sh first." >&2; exit 1; }
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION_TAG//-/_}"
WORK="$ROOT/build/work-$ARCH"
OUT="$ROOT/build"
mkdir -p "$OUT"
rm -rf "$WORK"
mkdir -p "$WORK"
cp -a "$ROOT/config" "$WORK/"
"$ROOT/scripts/install-oqaro-apps.sh" "$WORK/config/includes.chroot"
printf 'linux-image-%s\n' "$ARCH" > "$WORK/config/package-lists/oqaro-kernel.list.chroot"
cd "$WORK"
if [[ "$ARCH" == "amd64" ]]; then
  BOOTLOADERS="grub-efi,syslinux"
else
  BOOTLOADERS="grub-efi"
fi
lb config \
  --distribution trixie \
  --architectures "$ARCH" \
  --archive-areas "main contrib non-free non-free-firmware" \
  --binary-images iso-hybrid \
  --bootloaders "$BOOTLOADERS" \
  --debian-installer live \
  --debian-installer-gui true \
  --apt-recommends true \
  --iso-application "OQARO OS" \
  --iso-publisher "OQARO" \
  --iso-volume "OQARO_OS_${VERSION_TAG}"
lb build
shopt -s nullglob
images=( "$WORK"/*.iso )
if (( ${#images[@]} == 0 )); then echo "Build completed but no ISO was found; inspect live-build logs in $WORK." >&2; exit 1; fi
if (( ${#images[@]} > 1 )); then echo "More than one ISO was produced; refusing to guess which image to publish." >&2; printf '  %s\n' "${images[@]}" >&2; exit 1; fi
target="$OUT/OQARO-OS-${VERSION}-${ARCH}.iso"
tmp_target="$target.partial"
trap 'rm -f "$tmp_target"' EXIT
cp "${images[0]}" "$tmp_target"
"$ROOT/scripts/verify-iso.sh" "$tmp_target"
mv "$tmp_target" "$target"
sha256sum "$target" > "$target.sha256"
trap - EXIT
printf 'Created: %s\nChecksum: %s\n' "$target" "$target.sha256"
