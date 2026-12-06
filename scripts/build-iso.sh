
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
# Architecture configuration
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
# Root check
# ------------------------------------------------------------

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Run this script with sudo."
    exit 1
fi

# ------------------------------------------------------------
# Version information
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
# Required source validation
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
# Build dependencies
# ------------------------------------------------------------

for tool in lb debootstrap xorriso sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Missing build tool: $tool"
        exit 1
    fi
done

# ------------------------------------------------------------
# Initial diagnostics
# ------------------------------------------------------------

echo
echo "========== RUNNER RESOURCES =========="
df -h
free -h
echo "======================================"

# ------------------------------------------------------------
# STEP 1: Source validation
# ------------------------------------------------------------

echo
echo "[1/10] Validating OQARO source..."

OQARO_PREFLIGHT_HOST=1 \
    bash "$ROOT/scripts/preflight-build.sh" "$ARCH"

# ------------------------------------------------------------
# STEP 2: Workspace preparation
# ------------------------------------------------------------

echo
echo "[2/10] Preparing clean build workspace..."

mkdir -p "$BUILD_DIR"
rm -rf "$WORK"
mkdir -p "$WORK"

cp -a "$ROOT/config" "$WORK/config"

# ------------------------------------------------------------
# STEP 3: OQARO applications
# ------------------------------------------------------------

echo
echo "[3/10] Installing OQARO applications..."

mkdir -p "$WORK/config/includes.chroot"

bash "$ROOT/scripts/install-oqaro-apps.sh" \
    "$WORK/config/includes.chroot"

# ------------------------------------------------------------
# STEP 4: Debian security repository
# ------------------------------------------------------------

echo
echo "[4/10] Configuring Debian security repository..."

SECURITY_DIR="$WORK/config/includes.chroot/etc/apt/sources.list.d"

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
# STEP 5: systemd configuration
# ------------------------------------------------------------

echo
echo "[5/10] Checking init-system package configuration..."

if grep -R -nE '^[[:space:]]*live-config-sysvinit([[:space:]]|$)' \
    "$WORK/config/package-lists" 2>/dev/null; then

    echo "ERROR: SysVinit backend found in package lists."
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
# STEP 6: Live Build preparation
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
# Debian Contents index compatibility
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
    exit 1
fi

echo "Live Build helper checked."

# ------------------------------------------------------------
# STEP 7: Live Build configuration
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

# ------------------------------------------------------------
# STEP 8: Build OQARO OS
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
# Enhanced build failure diagnostics
# ------------------------------------------------------------

if [[ "$BUILD_STATUS" -ne 0 ]]; then

    echo
    echo "=================================================="
    echo "                 BUILD FAILED"
    echo "=================================================="

    echo "Exit code : $BUILD_STATUS"
    echo "Build log : $LOG"

    echo
    echo "========== LAST 150 BUILD LOG LINES =========="

    if [[ -f "$LOG" ]]; then
        tail -n 150 "$LOG"
    else
        echo "Build log was not created."
    fi

    echo
    echo "========== RUNNER DISK SPACE =========="

    df -h

    echo
    echo "========== RUNNER MEMORY =========="

    free -h

    echo
    echo "========== BUILD DIRECTORY SIZE =========="

    du -sh "$WORK" 2>/dev/null || true
    du -sh "$BUILD_DIR" 2>/dev/null || true

    echo
    echo "========== RELEVANT ERROR MESSAGES =========="

    if [[ -f "$LOG" ]]; then

        grep -niE \
            'error:|fatal:|failed|no space left|out of memory|cannot allocate|unable to locate|404 not found|dependency problems' \
            "$LOG" | tail -n 60 || true

    fi

    echo
    echo "========== END BUILD DIAGNOSTICS =========="

    exit "$BUILD_STATUS"
fi

# ------------------------------------------------------------
# STEP 9: Locate and verify ISO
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
# STEP 10: Publish ISO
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
