
#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# OQARO OS - COMPLETE ISO BUILD SYSTEM
# Version: 1.3.0 Cloud Preview
# Target: Debian 13 Trixie / AMD64
# ============================================================

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${1:-amd64}"

BUILD_DIR="$ROOT/build"
WORK="$BUILD_DIR/work-$ARCH"
LOG="$BUILD_DIR/build-$ARCH.log"

# ------------------------------------------------------------
# Architecture validation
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
# Root validation
# ------------------------------------------------------------

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: This build must run as root."
    echo "Run: sudo bash scripts/build-iso.sh $ARCH"
    exit 1
fi

# ------------------------------------------------------------
# Source validation
# ------------------------------------------------------------

echo "=========================================="
echo "       OQARO OS ISO BUILD SYSTEM"
echo "=========================================="
echo "Architecture: $ARCH"
echo "Source: $ROOT"

if [[ ! -f "$ROOT/VERSION" ]]; then
    echo "ERROR: VERSION file is missing."
    exit 1
fi

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"

if [[ -z "$VERSION" ]]; then
    echo "ERROR: VERSION file is empty."
    exit 1
fi

VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION_TAG//-/_}"

echo "Version: $VERSION"

# ------------------------------------------------------------
# Required tools
# ------------------------------------------------------------

for tool in lb debootstrap xorriso sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required tool missing: $tool"
        exit 1
    fi
done

# ------------------------------------------------------------
# Required source directories
# ------------------------------------------------------------

for directory in \
    "$ROOT/config" \
    "$ROOT/config/package-lists" \
    "$ROOT/scripts"
do
    if [[ ! -d "$directory" ]]; then
        echo "ERROR: Required directory missing: $directory"
        exit 1
    fi
done

if [[ ! -f "$ROOT/scripts/preflight-build.sh" ]]; then
    echo "ERROR: preflight-build.sh is missing."
    exit 1
fi

if [[ ! -f "$ROOT/scripts/install-oqaro-apps.sh" ]]; then
    echo "ERROR: install-oqaro-apps.sh is missing."
    exit 1
fi

if [[ ! -f "$ROOT/scripts/verify-iso.sh" ]]; then
    echo "ERROR: verify-iso.sh is missing."
    exit 1
fi

# ------------------------------------------------------------
# Preflight
# ------------------------------------------------------------

echo
echo "Running OQARO source preflight..."

OQARO_PREFLIGHT_HOST=1 \
    bash "$ROOT/scripts/preflight-build.sh" "$ARCH"

# ------------------------------------------------------------
# Prepare build workspace
# ------------------------------------------------------------

mkdir -p "$BUILD_DIR"

echo
echo "Preparing clean build workspace..."

rm -rf "$WORK"
mkdir -p "$WORK"

cp -a "$ROOT/config" "$WORK/config"

# ------------------------------------------------------------
# Install OQARO applications
# ------------------------------------------------------------

echo
echo "Installing OQARO application configuration..."

mkdir -p "$WORK/config/includes.chroot"

bash "$ROOT/scripts/install-oqaro-apps.sh" \
    "$WORK/config/includes.chroot"

# ------------------------------------------------------------
# Configure kernel
# ------------------------------------------------------------

mkdir -p "$WORK/config/package-lists"

printf '%s\n' "$KERNEL_PACKAGE" \
    > "$WORK/config/package-lists/oqaro-kernel.list.chroot"

# ------------------------------------------------------------
# Remove stale generated Live Build configuration
# Preserve package lists, hooks and includes.
# ------------------------------------------------------------

rm -f \
    "$WORK/config/binary" \
    "$WORK/config/bootstrap" \
    "$WORK/config/chroot" \
    "$WORK/config/common" \
    "$WORK/config/source"

# ------------------------------------------------------------
# Configure Debian Live Build
# ------------------------------------------------------------

echo
echo "Configuring Debian 13 Trixie Live Build..."

cd "$WORK"

lb config \
    --ignore-system-defaults \
    --mode debian \
    --distribution trixie \
    --architectures "$ARCH" \
    --archive-areas "main contrib non-free non-free-firmware" \
    --mirror-bootstrap "https://deb.debian.org/debian/" \
    --mirror-chroot "https://deb.debian.org/debian/" \
    --mirror-binary "https://deb.debian.org/debian/" \
    --mirror-chroot-security "https://security.debian.org/debian-security/" \
    --mirror-binary-security "https://security.debian.org/debian-security/" \
    --keyring-packages "debian-archive-keyring" \
    --binary-images iso-hybrid \
    --debian-installer live \
    --debian-installer-gui true \
    --apt-recommends true \
    --iso-application "OQARO OS" \
    --iso-publisher "OQARO" \
    --iso-volume "OQARO_OS_${VERSION_TAG}"

echo
echo "Debian Live Build configuration completed."

# ------------------------------------------------------------
# Confirm correct Debian mirror configuration
# ------------------------------------------------------------

echo
echo "Checking configured Debian mirrors..."

if grep -R -n "archive.ubuntu.com/ubuntu" \
    "$WORK/config" 2>/dev/null; then

    echo "ERROR: Ubuntu mirror detected in generated configuration."
    exit 1
fi

echo "Debian mirror configuration check passed."

# ------------------------------------------------------------
# Build ISO
# ------------------------------------------------------------

echo
echo "=========================================="
echo "          BUILDING OQARO OS"
echo "=========================================="

cd "$WORK"

set +e
lb build 2>&1 | tee "$LOG"
BUILD_STATUS=${PIPESTATUS[0]}
set -e

if [[ "$BUILD_STATUS" -ne 0 ]]; then
    echo
    echo "ERROR: OQARO ISO build failed."
    echo "Build log: $LOG"
    exit "$BUILD_STATUS"
fi

# ------------------------------------------------------------
# Find generated ISO
# ------------------------------------------------------------

echo
echo "Searching for generated ISO..."

shopt -s nullglob
IMAGES=( "$WORK"/*.iso )
shopt -u nullglob

if [[ "${#IMAGES[@]}" -eq 0 ]]; then
    echo "ERROR: No ISO image was generated."
    echo "Inspect: $LOG"
    exit 1
fi

if [[ "${#IMAGES[@]}" -gt 1 ]]; then
    echo "ERROR: Multiple ISO images found."
    printf '%s\n' "${IMAGES[@]}"
    exit 1
fi

# ------------------------------------------------------------
# Stage ISO
# ------------------------------------------------------------

TARGET="$BUILD_DIR/OQARO-OS-${VERSION}-${ARCH}.iso"
TEMP_TARGET="${TARGET}.partial"

rm -f "$TEMP_TARGET"

cp "${IMAGES[0]}" "$TEMP_TARGET"

if [[ ! -s "$TEMP_TARGET" ]]; then
    echo "ERROR: Generated ISO is empty."
    exit 1
fi

# ------------------------------------------------------------
# Verify ISO
# ------------------------------------------------------------

echo
echo "=========================================="
echo "          VERIFYING OQARO OS"
echo "=========================================="

bash "$ROOT/scripts/verify-iso.sh" "$TEMP_TARGET"

# ------------------------------------------------------------
# Publish build artifact
# ------------------------------------------------------------

mv "$TEMP_TARGET" "$TARGET"

sha256sum "$TARGET" > "$TARGET.sha256"

# ------------------------------------------------------------
# Final build information
# ------------------------------------------------------------

echo
echo "=========================================="
echo "       OQARO OS BUILD COMPLETED"
echo "=========================================="

echo "Version: $VERSION"
echo "Architecture: $ARCH"
echo "ISO: $TARGET"
echo "Checksum: $TARGET.sha256"

ls -lh "$TARGET" "$TARGET.sha256"

echo
echo "OQARO OS ISO build and verification completed."
