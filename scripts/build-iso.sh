
#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# OQARO OS 1.3.0 BUILD SYSTEM
# Debian 13 Trixie | AMD64 / ARM64 | KDE PLASMA | SYSTEMD
# ============================================================

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${1:-amd64}"

BUILD_DIR="$ROOT/build"
WORK="$BUILD_DIR/work-$ARCH"
LOG="$BUILD_DIR/build-$ARCH.log"

DEBIAN_MIRROR="https://deb.debian.org/debian"
DEBIAN_SECURITY="https://security.debian.org/debian-security"

# ------------------------------------------------------------
# ARCHITECTURE
# ------------------------------------------------------------

case "$ARCH" in
    amd64)
        KERNEL_PACKAGE="linux-image-amd64"
        BOOTLOADERS="grub-efi,syslinux"
        ;;
    arm64)
        KERNEL_PACKAGE="linux-image-arm64"
        BOOTLOADERS="grub-efi"
        ;;
    *)
        echo "ERROR: Unsupported architecture: $ARCH" >&2
        echo "Usage: sudo bash scripts/build-iso.sh [amd64|arm64]" >&2
        exit 2
        ;;
esac

# ------------------------------------------------------------
# ROOT AND VERSION
# ------------------------------------------------------------

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Run this script with sudo." >&2
    exit 1
fi

if [[ ! -s "$ROOT/VERSION" ]]; then
    echo "ERROR: VERSION file missing or empty." >&2
    exit 1
fi

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION_TAG//-/_}"

echo "=================================================="
echo "              OQARO OS BUILD SYSTEM"
echo "=================================================="
echo "Version      : $VERSION"
echo "Architecture : $ARCH"
echo "Distribution : Debian 13 Trixie"
echo "Desktop      : KDE Plasma"
echo "Init system  : systemd"
echo "Bootloaders  : $BOOTLOADERS"
echo "=================================================="

# ------------------------------------------------------------
# REQUIRED FILES
# ------------------------------------------------------------

REQUIRED_FILES=(
    "$ROOT/VERSION"
    "$ROOT/scripts/preflight-build.sh"
    "$ROOT/scripts/install-oqaro-apps.sh"
    "$ROOT/scripts/patch-live-build-contents.sh"
    "$ROOT/scripts/verify-iso.sh"
    "$ROOT/config/package-lists/oqaro-desktop.list.chroot"
)

for item in "${REQUIRED_FILES[@]}"; do
    if [[ ! -e "$item" ]]; then
        echo "ERROR: Required source missing: $item" >&2
        exit 1
    fi
done

# ------------------------------------------------------------
# BUILD TOOLS
# ------------------------------------------------------------

for tool in lb debootstrap xorriso sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Missing build tool: $tool" >&2
        exit 1
    fi
done

# ------------------------------------------------------------
# INITIAL DIAGNOSTICS
# ------------------------------------------------------------

echo
echo "========== RUNNER RESOURCES =========="
df -h
df -i
free -h
echo "======================================"

# ------------------------------------------------------------
# STEP 1: PREFLIGHT
# ------------------------------------------------------------

echo
echo "[1/10] Validating OQARO source..."

OQARO_PREFLIGHT_HOST=1 \
    bash "$ROOT/scripts/preflight-build.sh" "$ARCH"

# ------------------------------------------------------------
# STEP 2: CLEAN WORKSPACE
# ------------------------------------------------------------

echo
echo "[2/10] Preparing clean build workspace..."

mkdir -p "$BUILD_DIR"
rm -rf "$WORK"
mkdir -p "$WORK"

cp -a "$ROOT/config" "$WORK/config"

CONFIG="$WORK/config"
BEFORE_PACKAGES="$CONFIG/includes.chroot_before_packages"
INCLUDES_CHROOT="$CONFIG/includes.chroot"

# ------------------------------------------------------------
# STEP 3: PRE-PACKAGE CHROOT CONFIGURATION
# ------------------------------------------------------------

echo
echo "[3/10] Preparing package installation environment..."

mkdir -p "$BEFORE_PACKAGES/usr/sbin"
mkdir -p "$BEFORE_PACKAGES/etc/apt/sources.list.d"
mkdir -p "$INCLUDES_CHROOT"
mkdir -p "$CONFIG/hooks/live"

# Prevent package scripts from starting services in the build chroot.
cat > "$BEFORE_PACKAGES/usr/sbin/policy-rc.d" <<'POLICY_EOF'
#!/bin/sh
# Temporary OQARO build policy.
exit 101
POLICY_EOF

chmod 755 "$BEFORE_PACKAGES/usr/sbin/policy-rc.d"

# Debian security repository.
cat > "$BEFORE_PACKAGES/etc/apt/sources.list.d/oqaro-security.sources" <<EOF
Types: deb
URIs: $DEBIAN_SECURITY
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF

# Install OQARO applications into the target filesystem.
echo "Installing OQARO applications..."

bash "$ROOT/scripts/install-oqaro-apps.sh" "$INCLUDES_CHROOT"

# ------------------------------------------------------------
# STEP 4: KERNEL AND SYSTEMD
# ------------------------------------------------------------

echo
echo "[4/10] Configuring kernel and systemd..."

mkdir -p "$CONFIG/package-lists"

printf '%s\n' "$KERNEL_PACKAGE" \
    > "$CONFIG/package-lists/oqaro-kernel.list.chroot"

if grep -R -nE '^[[:space:]]*live-config-sysvinit([[:space:]]|$)' \
    "$CONFIG/package-lists" 2>/dev/null; then
    echo "ERROR: SysVinit backend detected." >&2
    exit 1
fi

if ! grep -R -qE '^[[:space:]]*live-config-systemd([[:space:]]|$)' \
    "$CONFIG/package-lists"; then
    printf '%s\n' live-config-systemd \
        >> "$CONFIG/package-lists/oqaro-kernel.list.chroot"
fi

echo "Systemd configuration passed."

# ------------------------------------------------------------
# STEP 5: FINAL IMAGE CLEANUP HOOK
# ------------------------------------------------------------

echo
echo "[5/10] Configuring final image cleanup hook..."

HOOK="$CONFIG/hooks/live/9999-remove-build-policy.hook.chroot"

cat > "$HOOK" <<'HOOK_EOF'
#!/bin/sh
set -e

echo "OQARO: Removing temporary build service policy..."

rm -f /usr/sbin/policy-rc.d

if [ -e /usr/sbin/policy-rc.d ]; then
    echo "ERROR: Temporary policy file still exists."
    exit 1
fi

echo "OQARO: Build service policy removed."
HOOK_EOF

chmod 755 "$HOOK"

# ------------------------------------------------------------
# STEP 6: LIVE BUILD PREPARATION
# ------------------------------------------------------------

echo
echo "[6/10] Preparing Debian Live Build..."

rm -f \
    "$CONFIG/binary" \
    "$CONFIG/bootstrap" \
    "$CONFIG/chroot" \
    "$CONFIG/common" \
    "$CONFIG/source"

echo "Checking Debian Trixie firmware helper..."

bash "$ROOT/scripts/patch-live-build-contents.sh"

# ------------------------------------------------------------
# STEP 7: LIVE BUILD CONFIGURATION
# ------------------------------------------------------------

echo
echo "[7/10] Configuring Debian 13 Live Build..."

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

echo
echo "Checking Live Build configuration..."

if ! grep -Fxq 'LB_INITSYSTEM="systemd"' "$CONFIG/common"; then
    echo "ERROR: Live Build systemd configuration was not saved." >&2
    grep -n 'LB_INITSYSTEM' "$CONFIG/common" || true
    exit 1
fi

if ! grep -Fq "LB_BOOTLOADERS=" "$CONFIG/common"; then
    echo "ERROR: Bootloader configuration was not saved." >&2
    exit 1
fi

echo "Confirmed: systemd and bootloader configuration."

if grep -R -nE 'trixie/updates|archive.ubuntu.com/ubuntu|debian//' \
    "$CONFIG" 2>/dev/null; then
    echo "ERROR: Incorrect repository configuration detected." >&2
    exit 1
fi

if [[ ! -x "$BEFORE_PACKAGES/usr/sbin/policy-rc.d" ]]; then
    echo "ERROR: Pre-package service policy is missing." >&2
    exit 1
fi

if [[ ! -x "$HOOK" ]]; then
    echo "ERROR: Final cleanup hook is missing." >&2
    exit 1
fi

echo "Repository and hook configuration passed."

# ------------------------------------------------------------
# STEP 8: BUILD OQARO OS
# ------------------------------------------------------------

echo
echo "[8/10] Building OQARO OS..."
echo "This stage may take several minutes."

cd "$WORK"
mkdir -p "$BUILD_DIR"

export SYSTEMD_OFFLINE=1
export DEBIAN_FRONTEND=noninteractive
export DEBCONF_NONINTERACTIVE_SEEN=true

echo "SYSTEMD_OFFLINE=$SYSTEMD_OFFLINE"
echo "DEBIAN_FRONTEND=$DEBIAN_FRONTEND"

set +e
lb build 2>&1 | tee "$LOG"
BUILD_STATUS=${PIPESTATUS[0]}
set -e

# ------------------------------------------------------------
# BUILD FAILURE DIAGNOSTICS
# ------------------------------------------------------------

if [[ "$BUILD_STATUS" -ne 0 ]]; then
    echo
    echo "=================================================="
    echo "                OQARO BUILD FAILED"
    echo "=================================================="

    echo "Exit code: $BUILD_STATUS"
    echo "Log file : $LOG"

    echo
    echo "========== LAST 300 BUILD LOG LINES =========="
    tail -n 300 "$LOG" || true

    echo
    echo "========== SYSTEMD / DBUS CONTEXT =========="
    grep -ni -B 20 -A 30 \
        -E 'system scope bus|system_bus_socket|Failed to open connection|systemctl.*failed' \
        "$LOG" | tail -n 200 || true

    echo
    echo "========== DPKG ERRORS =========="
    grep -ni -B 15 -A 25 \
        -E 'dpkg: error|E: Sub-process|returned error|dependency problems|unmet dependencies|post-installation script returned error|error processing package' \
        "$LOG" | tail -n 200 || true

    echo
    echo "========== DISK SPACE =========="
    df -h
    df -i

    echo
    echo "========== MEMORY =========="
    free -h

    echo
    echo "========== BUILD DIRECTORY SIZE =========="
    du -sh "$WORK" "$BUILD_DIR" 2>/dev/null || true

    echo
    echo "=================================================="
    echo "OQARO BUILD FAILED - SEE DIAGNOSTICS ABOVE"
    echo "=================================================="

    exit "$BUILD_STATUS"
fi

# ------------------------------------------------------------
# STEP 9: LOCATE AND VERIFY ISO
# ------------------------------------------------------------

echo
echo "[9/10] Locating and verifying generated ISO..."

shopt -s nullglob
IMAGES=("$WORK"/*.iso)
shopt -u nullglob

if [[ "${#IMAGES[@]}" -ne 1 ]]; then
    echo "ERROR: Expected exactly one ISO." >&2
    echo "Found: ${#IMAGES[@]}" >&2
    printf '%s\n' "${IMAGES[@]}"
    exit 1
fi

SOURCE_ISO="${IMAGES[0]}"

target="$BUILD_DIR/OQARO-OS-${VERSION}-${ARCH}.iso"
tmp_target="$target.partial"

rm -f "$tmp_target"
cp "$SOURCE_ISO" "$tmp_target"

if [[ ! -s "$tmp_target" ]]; then
    echo "ERROR: Generated ISO is empty." >&2
    exit 1
fi

# Ensure the temporary policy was not included in the final filesystem.
if xorriso -osirrox on -indev "$tmp_target" \
    -extract /live/filesystem.squashfs "$WORK/filesystem-check.squashfs" \
    >/dev/null 2>&1; then

    if command -v unsquashfs >/dev/null 2>&1; then
        if unsquashfs -ll "$WORK/filesystem-check.squashfs" 2>/dev/null \
            | grep -q 'usr/sbin/policy-rc.d'; then

            echo "ERROR: Temporary policy-rc.d is present in final filesystem." >&2
            rm -f "$tmp_target" "$WORK/filesystem-check.squashfs"
            exit 1
        fi
    fi

    rm -f "$WORK/filesystem-check.squashfs"
fi

bash "$ROOT/scripts/verify-iso.sh" "$tmp_target"

xorriso -indev "$tmp_target" -report_el_torito plain

# ------------------------------------------------------------
# STEP 10: PUBLISH ISO
# ------------------------------------------------------------

echo
echo "[10/10] Publishing ISO and checksum..."

mv "$tmp_target" "$target"
sha256sum "$target" > "$target.sha256"

echo
echo "=================================================="
echo "             OQARO OS BUILD COMPLETE"
echo "=================================================="

echo "Version      : $VERSION"
echo "Architecture : $ARCH"
echo "Distribution : Debian 13 Trixie"
echo "Init system  : systemd"
echo "ISO          : $target"
echo "Checksum     : $target.sha256"
echo "Build log    : $LOG"

echo
ls -lh "$target" "$target.sha256"

echo
echo "OQARO OS ISO structural build verification completed."
echo "A real UEFI/BIOS VM boot test is still required."

echo "=================================================="
