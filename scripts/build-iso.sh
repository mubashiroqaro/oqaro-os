
#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# OQARO OS 1.3.0 - Debian 13 Live ISO Builder
# Architectures: AMD64 / ARM64
# ============================================================

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${1:-amd64}"

case "$ARCH" in
    amd64)
        KERNEL_PACKAGE="linux-image-amd64"
        ;;
    arm64)
        KERNEL_PACKAGE="linux-image-arm64"
        ;;
    *)
        echo "Usage: sudo bash $0 [amd64|arm64]" >&2
        exit 2
        ;;
esac

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Run with sudo: sudo bash $0 $ARCH" >&2
    exit 1
fi

echo "=========================================="
echo "       OQARO OS ISO BUILD SYSTEM"
echo "=========================================="

echo "Architecture: $ARCH"
echo "Source: $ROOT"

# ------------------------------------------------------------
# Check required source files
# ------------------------------------------------------------

for SCRIPT in \
    preflight-build.sh \
    install-oqaro-apps.sh \
    verify-iso.sh
do
    if [[ ! -f "$ROOT/scripts/$SCRIPT" ]]; then
        echo "ERROR: Missing scripts/$SCRIPT" >&2
        exit 1
    fi
done

for FILE in VERSION config/package-lists/oqaro-desktop.list.chroot; do
    if [[ ! -f "$ROOT/$FILE" ]]; then
        echo "ERROR: Missing required file: $FILE" >&2
        exit 1
    fi
done

# ------------------------------------------------------------
# Check build dependencies
# ------------------------------------------------------------

for COMMAND in lb sha256sum cp find; do
    if ! command -v "$COMMAND" >/dev/null 2>&1; then
        echo "ERROR: Required command missing: $COMMAND" >&2
        exit 1
    fi
done

# ------------------------------------------------------------
# Version information
# ------------------------------------------------------------

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"

if [[ -z "$VERSION" ]]; then
    echo "ERROR: VERSION file is empty." >&2
    exit 1
fi

VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION_TAG//-/_}"

WORK="$ROOT/build/work-$ARCH"
OUT="$ROOT/build"
TARGET="$OUT/OQARO-OS-${VERSION}-${ARCH}.iso"
TEMP="${TARGET}.partial"

mkdir -p "$OUT"

echo "Version: $VERSION"
echo "Kernel: $KERNEL_PACKAGE"
echo "Working directory: $WORK"

# ------------------------------------------------------------
# Preflight
# ------------------------------------------------------------

echo "Running build preflight..."

OQARO_PREFLIGHT_HOST=1 \
    bash "$ROOT/scripts/preflight-build.sh" "$ARCH"

# ------------------------------------------------------------
# Prepare clean build environment
# ------------------------------------------------------------

rm -rf "$WORK"
mkdir -p "$WORK"

cp -a "$ROOT/config" "$WORK/"

mkdir -p "$WORK/config/package-lists"

# ------------------------------------------------------------
# Install OQARO applications
# ------------------------------------------------------------

echo "Installing OQARO application configuration..."

bash "$ROOT/scripts/install-oqaro-apps.sh" \
    "$WORK/config/includes.chroot"

# ------------------------------------------------------------
# Configure kernel
# ------------------------------------------------------------

printf '%s\n' "$KERNEL_PACKAGE" \
    > "$WORK/config/package-lists/oqaro-kernel.list.chroot"

# ------------------------------------------------------------
# Configure Debian Live Build
# ------------------------------------------------------------

cd "$WORK"

echo "Configuring Debian 13 Live Build..."

lb config \
    --distribution trixie \
    --architectures "$ARCH" \
    --archive-areas "main contrib non-free non-free-firmware" \
    --binary-images iso-hybrid \
    --debian-installer live \
    --debian-installer-gui true \
    --apt-recommends true \
    --iso-application "OQARO OS" \
    --iso-publisher "OQARO" \
    --iso-volume "OQARO_OS_${VERSION_TAG}"

echo "Live Build configuration completed."

# ------------------------------------------------------------
# Build ISO
# ------------------------------------------------------------

echo "=========================================="
echo "          BUILDING OQARO OS"
echo "=========================================="

BUILD_LOG="$OUT/build-${ARCH}.log"

if ! lb build 2>&1 | tee "$BUILD_LOG"; then
    echo "ERROR: Debian Live Build failed." >&2
    echo "Build log: $BUILD_LOG" >&2
    exit 1
fi

# ------------------------------------------------------------
# Locate newly generated ISO
# ------------------------------------------------------------

shopt -s nullglob

IMAGES=( "$WORK"/*.iso )

if (( ${#IMAGES[@]} != 1 )); then
    echo "ERROR: Expected exactly one ISO image." >&2
    printf 'Found %s ISO files.\n' "${#IMAGES[@]}" >&2
    printf '%s\n' "${IMAGES[@]}" >&2
    exit 1
fi

# ------------------------------------------------------------
# Stage output
# ------------------------------------------------------------

echo "Copying generated ISO..."

rm -f "$TEMP"

cp "${IMAGES[0]}" "$TEMP"

if [[ ! -s "$TEMP" ]]; then
    echo "ERROR: Generated ISO is empty." >&2
    exit 1
fi

# ------------------------------------------------------------
# Verify ISO
# ------------------------------------------------------------

echo "Verifying ISO..."

bash "$ROOT/scripts/verify-iso.sh" "$TEMP"

# ------------------------------------------------------------
# Publish ISO
# ------------------------------------------------------------

mv "$TEMP" "$TARGET"

sha256sum "$TARGET" > "$TARGET.sha256"

# ------------------------------------------------------------
# Final report
# ------------------------------------------------------------

echo
echo "=========================================="
echo "       OQARO OS BUILD COMPLETED"
echo "=========================================="

echo "Version:      $VERSION"
echo "Architecture: $ARCH"
echo "ISO:          $TARGET"
echo "Checksum:     $TARGET.sha256"
echo "Build log:    $BUILD_LOG"

ls -lh "$TARGET" "$TARGET.sha256"

echo
echo "OQARO OS ISO generation and verification completed."
