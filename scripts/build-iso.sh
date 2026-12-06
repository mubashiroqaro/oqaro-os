
#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# OQARO OS 1.3.0 BUILD SYSTEM
# Debian 13 Trixie | AMD64 / ARM64 | SYSTEMD
# ============================================================

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${1:-amd64}"

BUILD_DIR="$ROOT/build"
WORK="$BUILD_DIR/work-$ARCH"
LOG="$BUILD_DIR/build-$ARCH.log"

DEBIAN_MIRROR="https://deb.debian.org/debian"
DEBIAN_SECURITY="https://security.debian.org/debian-security"

# ------------------------------------------------------------
# ARCHITECTURE CONFIGURATION
# ------------------------------------------------------------

case "$ARCH" in
    amd64)
        KERNEL_PACKAGE="linux-image-amd64"
        ;;
    arm64)
        KERNEL_PACKAGE="linux-image-arm64"
        ;;
    *)
        echo "ERROR: Unsupported architecture: $ARCH"
        echo "Usage: sudo bash scripts/build-iso.sh [amd64|arm64]"
        exit 2
        ;;
esac

# ------------------------------------------------------------
# ROOT CHECK
# ------------------------------------------------------------

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Run this script with sudo."
    exit 1
fi

# ------------------------------------------------------------
# VERSION INFORMATION
# ------------------------------------------------------------

if [[ ! -s "$ROOT/VERSION" ]]; then
    echo "ERROR: VERSION file missing or empty."
    exit 1
fi

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION_TAG//-/_}"

echo "=================================================="
echo "             OQARO OS BUILD SYSTEM"
echo "=================================================="
echo "Version      : $VERSION"
echo "Architecture : $ARCH"
echo "Distribution : Debian 13 Trixie"
echo "Init system  : systemd"
echo "=================================================="

# ------------------------------------------------------------
# REQUIRED SOURCE VALIDATION
# ------------------------------------------------------------

REQUIRED_FILES=(
    "$ROOT/VERSION"
    "$ROOT/scripts/preflight-build.sh"
    "$ROOT/scripts/install-oqaro-apps.sh"
    "$ROOT/scripts/verify-iso.sh"
    "$ROOT/config/package-lists/oqaro-desktop.list.chroot"
)

for item in "${REQUIRED_FILES[@]}"; do
    if [[ ! -e "$item" ]]; then
        echo "ERROR: Required source missing: $item"
        exit 1
    fi
done

# ------------------------------------------------------------
# BUILD DEPENDENCIES
# ------------------------------------------------------------

for tool in lb debootstrap xorriso sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Missing build tool: $tool"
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
# STEP 1: SOURCE VALIDATION
# ------------------------------------------------------------

echo
echo "[1/10] Validating OQARO source..."

OQARO_PREFLIGHT_HOST=1 \
    bash "$ROOT/scripts/preflight-build.sh" "$ARCH"

# ------------------------------------------------------------
# STEP 2: WORKSPACE PREPARATION
# ------------------------------------------------------------

echo
echo "[2/10] Preparing clean build workspace..."

mkdir -p "$BUILD_DIR"
rm -rf "$WORK"
mkdir -p "$WORK"

cp -a "$ROOT/config" "$WORK/config"

# ------------------------------------------------------------
# STEP 3: OQARO APPLICATIONS AND CHROOT POLICY
# ------------------------------------------------------------

echo
echo "[3/10] Installing OQARO applications..."

INCLUDES_CHROOT="$WORK/config/includes.chroot"

mkdir -p "$INCLUDES_CHROOT"

bash "$ROOT/scripts/install-oqaro-apps.sh" \
    "$INCLUDES_CHROOT"

# Prevent normal service-start requests during image configuration.
# Services will start normally when the installed OS boots.

mkdir -p "$INCLUDES_CHROOT/usr/sbin"

cat > "$INCLUDES_CHROOT/usr/sbin/policy-rc.d" <<'POLICY_EOF'
#!/bin/sh

# OQARO OS image build:
# Do not start services inside the build chroot.
# Services start normally after OQARO OS boots.

exit 101
POLICY_EOF

chmod 755 "$INCLUDES_CHROOT/usr/sbin/policy-rc.d"

# ------------------------------------------------------------
# STEP 4: DEBIAN SECURITY REPOSITORY
# ------------------------------------------------------------

echo
echo "[4/10] Configuring Debian security repository..."

SECURITY_DIR="$INCLUDES_CHROOT/etc/apt/sources.list.d"

mkdir -p "$SECURITY_DIR"

cat > "$SECURITY_DIR/oqaro-security.sources" <<EOF
Types: deb
URIs: $DEBIAN_SECURITY
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF

mkdir -p "$WORK/config/package-lists"

printf '%s\n' "$KERNEL_PACKAGE" \
    > "$WORK/config/package-lists/oqaro-kernel.list.chroot"

# ------------------------------------------------------------
# STEP 5: SYSTEMD CONFIGURATION
# ------------------------------------------------------------

echo
echo "[5/10] Checking init-system configuration..."

if grep -R -nE '^[[:space:]]*live-config-sysvinit([[:space:]]|$)' \
    "$WORK/config/package-lists" 2>/dev/null; then

    echo "ERROR: SysVinit backend found."
    echo "Remove live-config-sysvinit."
    exit 1
fi

if ! grep -R -qE '^[[:space:]]*live-config-systemd([[:space:]]|$)' \
    "$WORK/config/package-lists"; then

    echo "Adding Debian systemd Live backend..."

    printf '%s\n' live-config-systemd \
        >> "$WORK/config/package-lists/oqaro-kernel.list.chroot"
fi

echo "Systemd backend configuration passed."

# ------------------------------------------------------------
# STEP 6: LIVE BUILD PREPARATION
# ------------------------------------------------------------

echo
echo "[6/10] Preparing Live Build..."

rm -f \
    "$WORK/config/binary" \
    "$WORK/config/bootstrap" \
    "$WORK/config/chroot" \
    "$WORK/config/common" \
    "$WORK/config/source"

# ------------------------------------------------------------
# DEBIAN CONTENTS INDEX COMPATIBILITY
# ------------------------------------------------------------

LIVE_BUILD_HELPER=""

for directory in /usr/lib/live/build /usr/share/live/build; do

    if [[ -d "$directory" ]]; then

        LIVE_BUILD_HELPER="$(
            find "$directory" \
                -type f \
                -name "lb_chroot_linux-image" \
                -print -quit
        )"

        [[ -n "$LIVE_BUILD_HELPER" ]] && break
    fi

done

if [[ -z "$LIVE_BUILD_HELPER" ]]; then
    echo "ERROR: Cannot locate lb_chroot_linux-image."
    exit 1
fi

if grep -Fq '/dists/${LB_PARENT_DISTRIBUTION}/Contents-' \
    "$LIVE_BUILD_HELPER"; then

    sed -i \
        's|/dists/${LB_PARENT_DISTRIBUTION}/Contents-|/dists/${LB_PARENT_DISTRIBUTION}/main/Contents-|g' \
        "$LIVE_BUILD_HELPER"
fi

if ! grep -Fq '/dists/${LB_PARENT_DISTRIBUTION}/main/Contents-' \
    "$LIVE_BUILD_HELPER"; then

    echo "ERROR: Debian Contents index compatibility check failed."
    echo "Helper: $LIVE_BUILD_HELPER"
    exit 1
fi

echo "Live Build helper checked."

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
    --debian-installer live \
    --debian-installer-gui true \
    --apt-recommends true \
    --iso-application "OQARO OS" \
    --iso-publisher "OQARO" \
    --iso-volume "OQARO_OS_${VERSION_TAG}"

echo
echo "Verifying generated Live Build configuration..."

if ! grep -Fxq 'LB_INITSYSTEM="systemd"' "$WORK/config/common"; then

    echo "ERROR: Live Build did not save systemd configuration."

    grep -n 'LB_INITSYSTEM' "$WORK/config/common" || true

    exit 1
fi

echo "Confirmed: LB_INITSYSTEM=systemd"

if grep -R -nE 'trixie/updates|archive.ubuntu.com/ubuntu|debian//' \
    "$WORK/config" 2>/dev/null; then

    echo "ERROR: Incorrect repository configuration detected."
    exit 1
fi

echo "Repository configuration passed."

if [[ ! -x "$INCLUDES_CHROOT/usr/sbin/policy-rc.d" ]]; then
    echo "ERROR: policy-rc.d missing from includes.chroot."
    exit 1
fi

# ------------------------------------------------------------
# STEP 8: BUILD OQARO OS
# ------------------------------------------------------------

echo
echo "[8/10] Building OQARO OS..."
echo "This stage may take several minutes."

cd "$WORK"

mkdir -p "$BUILD_DIR"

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
    echo "                 BUILD FAILED"
    echo "=================================================="

    echo "Exit code : $BUILD_STATUS"
    echo "Build log : $LOG"

    echo
    echo "========== LAST 250 BUILD LOG LINES =========="

    if [[ -f "$LOG" ]]; then
        tail -n 250 "$LOG"
    else
        echo "Build log was not created."
    fi

    echo
    echo "========== DBUS / SYSTEMD ERROR CONTEXT =========="

    if [[ -f "$LOG" ]]; then

        grep -ni -B 15 -A 25 \
            -E 'Failed to connect to system scope bus|Failed to open connection to "system" message bus|system_bus_socket|systemctl.*failed' \
            "$LOG" | tail -n 180 || true

    fi

    echo
    echo "========== RELEVANT ERROR MESSAGES =========="

    if [[ -f "$LOG" ]]; then

        grep -niE \
            'error:|fatal:|failed|no space left|out of memory|cannot allocate|unable to locate|404 not found|dependency problems|returned error|sub-process .* returned' \
            "$LOG" | tail -n 100 || true

    fi

    echo
    echo "========== RUNNER DISK SPACE =========="

    df -h
    df -i

    echo
    echo "========== RUNNER MEMORY =========="

    free -h

    echo
    echo "========== BUILD DIRECTORY SIZE =========="

    du -sh "$WORK" 2>/dev/null || true
    du -sh "$BUILD_DIR" 2>/dev/null || true

    echo
    echo "========== END BUILD DIAGNOSTICS =========="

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

    echo "ERROR: Expected exactly one ISO."
    echo "Found: ${#IMAGES[@]}"

    printf '%s\n' "${IMAGES[@]}"

    exit 1
fi

SOURCE_ISO="${IMAGES[0]}"

TARGET="$BUILD_DIR/OQARO-OS-${VERSION}-${ARCH}.iso"
TEMP_TARGET="${TARGET}.partial"

rm -f "$TEMP_TARGET"

cp "$SOURCE_ISO" "$TEMP_TARGET"

if [[ ! -s "$TEMP_TARGET" ]]; then
    echo "ERROR: Generated ISO is empty."
    exit 1
fi

bash "$ROOT/scripts/verify-iso.sh" "$TEMP_TARGET"

xorriso -indev "$TEMP_TARGET" -report_el_torito plain

# ------------------------------------------------------------
# STEP 10: PUBLISH ISO
# ------------------------------------------------------------

echo
echo "[10/10] Publishing ISO and checksum..."

mv "$TEMP_TARGET" "$TARGET"

sha256sum "$TARGET" > "$TARGET.sha256"

echo
echo "=================================================="
echo "             OQARO OS BUILD COMPLETE"
echo "=================================================="

echo "Version      : $VERSION"
echo "Architecture : $ARCH"
echo "Distribution : Debian 13 Trixie"
echo "Init system  : systemd"
echo "ISO          : $TARGET"
echo "Checksum     : $TARGET.sha256"
echo "Build log    : $LOG"

echo
ls -lh "$TARGET" "$TARGET.sha256"

echo
echo "OQARO OS ISO build and verification completed."

echo "=================================================="
