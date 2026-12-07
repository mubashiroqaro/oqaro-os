
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${1:-amd64}"
BUILD_DIR="$ROOT/build"
WORK="$BUILD_DIR/work-$ARCH"
LOG="$BUILD_DIR/build-$ARCH.log"
DEBIAN_MIRROR="https://deb.debian.org/debian"
DEBIAN_SECURITY="https://security.debian.org/debian-security"

case "$ARCH" in
  amd64) KERNEL_PACKAGE="linux-image-amd64"; BOOTLOADERS="grub-efi,syslinux" ;;
  arm64) KERNEL_PACKAGE="linux-image-arm64"; BOOTLOADERS="grub-efi" ;;
  *) echo "ERROR: Unsupported architecture '$ARCH' (use amd64 or arm64)." >&2; exit 2 ;;
esac

[[ "$EUID" -eq 0 ]] || { echo "ERROR: Run with sudo/root." >&2; exit 1; }

for rel in VERSION scripts/preflight-build.sh scripts/install-oqaro-apps.sh \
 scripts/patch-live-build-contents.sh scripts/verify-iso.sh \
 config/package-lists/oqaro-desktop.list.chroot; do
  [[ -s "$ROOT/$rel" ]] || { echo "ERROR: Required file missing/empty: $rel" >&2; exit 1; }
done
for cmd in lb debootstrap xorriso sha256sum unsquashfs; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "ERROR: Required tool '$cmd' is missing." >&2; exit 1; }
done

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.-]+)?$ ]] || {
  echo "ERROR: Invalid VERSION: $VERSION" >&2; exit 1;
}
VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION_TAG//-/_}"
TARGET="$BUILD_DIR/OQARO-OS-${VERSION}-${ARCH}.iso"
TMP_TARGET="$TARGET.partial"
TMP_CHECKSUM="$TARGET.sha256.partial"
FINAL_CHECKSUM="$TARGET.sha256"

cleanup() { rm -f "$TMP_TARGET" "$TMP_CHECKSUM"; }
trap cleanup EXIT

echo "=================================================="
echo "OQARO OS $VERSION | Debian Trixie | $ARCH"
echo "KDE Plasma | systemd | $BOOTLOADERS"
echo "=================================================="

echo "[1/9] Host resources"
df -h "$ROOT"; df -i "$ROOT"; free -h

echo "[2/9] Source preflight"
OQARO_PREFLIGHT_HOST=1 bash "$ROOT/scripts/preflight-build.sh" "$ARCH"

echo "[3/9] Prepare isolated workspace"
mkdir -p "$BUILD_DIR"
rm -rf "$WORK"
mkdir -p "$WORK"
cp -a "$ROOT/config" "$WORK/config"
CONFIG="$WORK/config"
BEFORE_PACKAGES="$CONFIG/includes.chroot_before_packages"
INCLUDES_CHROOT="$CONFIG/includes.chroot"
HOOK="$CONFIG/hooks/live/9999-remove-build-policy.hook.chroot"

mkdir -p "$BEFORE_PACKAGES/usr/sbin" "$BEFORE_PACKAGES/etc/apt/sources.list.d" \
 "$INCLUDES_CHROOT" "$CONFIG/hooks/live" "$CONFIG/package-lists"

cat > "$BEFORE_PACKAGES/usr/sbin/policy-rc.d" <<'POLICY_EOF'
#!/bin/sh
# Prevent services starting inside the image build chroot.
exit 101
POLICY_EOF
chmod 0755 "$BEFORE_PACKAGES/usr/sbin/policy-rc.d"

cat > "$BEFORE_PACKAGES/etc/apt/sources.list.d/oqaro-security.sources" <<EOF
Types: deb
URIs: $DEBIAN_SECURITY
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF

echo "[4/9] Stage applications and kernel"
bash "$ROOT/scripts/install-oqaro-apps.sh" "$INCLUDES_CHROOT"
printf '%s\n' "$KERNEL_PACKAGE" > "$CONFIG/package-lists/oqaro-kernel.list.chroot"

if grep -R -nE '^[[:space:]]*live-config-sysvinit([[:space:]]|$)' "$CONFIG/package-lists"; then
  echo "ERROR: SysVinit package found; OQARO requires systemd." >&2; exit 1
fi
if ! grep -R -qE '^[[:space:]]*live-config-systemd([[:space:]]|$)' "$CONFIG/package-lists"; then
  printf '%s\n' live-config-systemd >> "$CONFIG/package-lists/oqaro-kernel.list.chroot"
fi

cat > "$HOOK" <<'HOOK_EOF'
#!/bin/sh
set -eu
rm -f /usr/sbin/policy-rc.d
if [ -e /usr/sbin/policy-rc.d ]; then
  echo "ERROR: temporary policy-rc.d remains in final image" >&2
  exit 1
fi
HOOK_EOF
chmod 0755 "$HOOK"

echo "[5/9] Validate Debian Live Build compatibility"
rm -f "$CONFIG/binary" "$CONFIG/bootstrap" "$CONFIG/chroot" "$CONFIG/common" "$CONFIG/source"
bash "$ROOT/scripts/patch-live-build-contents.sh"

echo "[6/9] Configure Debian Live Build"
cd "$WORK"
lb config \
 --ignore-system-defaults \
 --mode debian \
 --distribution trixie \
 --initsystem systemd \
 --architectures "$ARCH" \
 --archive-areas "main contrib non-free non-free-firmware" \
 --mirror-bootstrap "$DEBIAN_MIRROR" \
 --mirror-chroot "$DEBIAN_MIRROR" \
 --mirror-binary "$DEBIAN_MIRROR" \
 --security false \
 --keyring-packages debian-archive-keyring \
 --binary-images iso-hybrid \
 --bootloaders "$BOOTLOADERS" \
 --debian-installer live \
 --debian-installer-gui true \
 --apt-recommends true \
 --iso-application "OQARO OS" \
 --iso-publisher "OQARO" \
 --iso-volume "OQARO_OS_${VERSION_TAG}"

COMMON_CONFIG="$CONFIG/common"
BINARY_CONFIG="$CONFIG/binary"
[[ -s "$COMMON_CONFIG" ]] || { echo "ERROR: Live Build common config missing." >&2; exit 1; }
[[ -s "$BINARY_CONFIG" ]] || { echo "ERROR: Live Build binary config missing." >&2; exit 1; }
grep -Eq '^LB_INITSYSTEM="systemd"$' "$COMMON_CONFIG" || {
  echo "ERROR: systemd setting not saved in config/common." >&2
  grep -n 'LB_INITSYSTEM' "$COMMON_CONFIG" || true
  exit 1
}
SAVED_BOOTLOADERS="$(sed -n 's/^LB_BOOTLOADERS="\([^"]*\)".*/\1/p' "$BINARY_CONFIG" | head -n 1)"
[[ -n "$SAVED_BOOTLOADERS" ]] || {
  echo "ERROR: LB_BOOTLOADERS missing from config/binary." >&2
  grep -n BOOTLOADERS "$BINARY_CONFIG" || true
  exit 1
}
NORMALIZED_BOOTLOADERS="${SAVED_BOOTLOADERS//,/ }"
for item in ${BOOTLOADERS//,/ }; do
  [[ " $NORMALIZED_BOOTLOADERS " == *" $item "* ]] || {
    echo "ERROR: Bootloader '$item' missing; saved value: '$SAVED_BOOTLOADERS'." >&2; exit 1;
  }
done
if grep -R -nE 'trixie/updates|archive\.ubuntu\.com/ubuntu|debian//' "$CONFIG"; then
  echo "ERROR: Invalid repository entry found in staged config." >&2; exit 1
fi
[[ -x "$BEFORE_PACKAGES/usr/sbin/policy-rc.d" ]] || { echo "ERROR: pre-package policy hook missing." >&2; exit 1; }
[[ -x "$HOOK" ]] || { echo "ERROR: final cleanup hook missing." >&2; exit 1; }
echo "Live Build configuration passed."

echo "[7/9] Build ISO"
export SYSTEMD_OFFLINE=1 DEBIAN_FRONTEND=noninteractive DEBCONF_NONINTERACTIVE_SEEN=true
set +e
lb build 2>&1 | tee "$LOG"
BUILD_STATUS=${PIPESTATUS[0]}
set -e
if [[ "$BUILD_STATUS" -ne 0 ]]; then
  echo "ERROR: live-build failed with exit code $BUILD_STATUS." >&2
  tail -n 250 "$LOG" || true
  df -h "$ROOT" || true
  free -h || true
  exit "$BUILD_STATUS"
fi

echo "[8/9] Verify temporary ISO before publication"
shopt -s nullglob
IMAGES=("$WORK"/*.iso)
shopt -u nullglob
[[ "${#IMAGES[@]}" -eq 1 ]] || {
  echo "ERROR: Expected exactly one generated ISO; found ${#IMAGES[@]}." >&2
  printf '%s\n' "${IMAGES[@]}"; exit 1;
}
SOURCE_ISO="${IMAGES[0]}"
rm -f "$TMP_TARGET"
cp -- "$SOURCE_ISO" "$TMP_TARGET"
[[ -s "$TMP_TARGET" ]] || { echo "ERROR: temporary ISO is empty." >&2; exit 1; }

# Extraction and inspection are mandatory. A failed check must block publication.
rm -f "$WORK/filesystem-check.squashfs"
xorriso -osirrox on -indev "$TMP_TARGET" \
 -extract /live/filesystem.squashfs "$WORK/filesystem-check.squashfs" \
 >"$WORK/squashfs-extract.log" 2>&1 || {
  cat "$WORK/squashfs-extract.log" >&2
  echo "ERROR: Could not extract filesystem.squashfs from ISO." >&2
  exit 1
}
[[ -s "$WORK/filesystem-check.squashfs" ]] || {
  echo "ERROR: extracted SquashFS is missing or empty." >&2; exit 1;
}
SQUASHFS_LISTING="$(unsquashfs -ll "$WORK/filesystem-check.squashfs" 2>&1)" || {
  echo "$SQUASHFS_LISTING" >&2
  echo "ERROR: Could not inspect extracted SquashFS filesystem." >&2
  exit 1
}
if grep -q 'usr/sbin/policy-rc.d' <<<"$SQUASHFS_LISTING"; then
  echo "ERROR: temporary policy-rc.d is present in final filesystem." >&2
  exit 1
fi
rm -f "$WORK/filesystem-check.squashfs"
bash "$ROOT/scripts/verify-iso.sh" "$TMP_TARGET" "$ARCH"
xorriso -indev "$TMP_TARGET" -report_el_torito plain

echo "[9/9] Publish verified ISO and checksum"
HASH="$(sha256sum "$TMP_TARGET" | awk '{print $1}')"
printf '%s  %s\n' "$HASH" "$(basename "$TARGET")" > "$TMP_CHECKSUM"
[[ -s "$TMP_CHECKSUM" ]] || { echo "ERROR: checksum staging failed." >&2; exit 1; }
mv -f -- "$TMP_TARGET" "$TARGET"
mv -f -- "$TMP_CHECKSUM" "$FINAL_CHECKSUM"
trap - EXIT

echo "=================================================="
echo "OQARO OS BUILD COMPLETE"
echo "Version: $VERSION"
echo "Architecture: $ARCH"
echo "ISO: $TARGET"
echo "SHA-256: $FINAL_CHECKSUM"
echo "=================================================="
ls -lh "$TARGET" "$FINAL_CHECKSUM"
echo "Structural verification passed. UEFI/BIOS VM boot and installer tests remain required."
