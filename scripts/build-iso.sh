
#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# OQARO OS 1.3.0 - Debian 13 Live ISO Builder
# Supports: AMD64 and ARM64
# ============================================================

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${1:-amd64}"

case "$ARCH" in
    amd64|arm64) ;;
    *)
        echo "Usage: sudo $0 [amd64|arm64]" >&2
        exit 2
        ;;
esac

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Run with sudo: sudo $0 $ARCH" >&2
    exit 1
fi

echo "=========================================="
echo "       OQARO OS ISO BUILD SYSTEM"
echo "=========================================="
echo "Architecture: $ARCH"
echo "Source: $ROOT"

# ------------------------------------------------------------
# Preflight checks
# ------------------------------------------------------------

if [[ ! -x "$ROOT/scripts/preflight-build.sh" ]]; then
    echo "ERROR: Preflight script missing or not executable." >&2
    exit 1
fi

OQARO_PREFLIGHT_HOST=1 \
    "$ROOT/scripts/preflight-build.sh" "$ARCH"

command -v lb >/dev/null 2>&1 || {
    echo "ERROR: Debian live-build is not installed." >&2
    exit 1
}

command -v sha256sum >/dev/null 2>&1 || {
    echo "ERROR: sha256sum is missing." >&2
    exit 1
}

# ------------------------------------------------------------
# Version and directories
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

mkdir -p "$OUT"

echo "Version: $VERSION"
echo "Working directory: $WORK"

# ------------------------------------------------------------
# Prepare clean build environment
# ------------------------------------------------------------

rm -rf "$WORK"
mkdir -p "$WORK"

if [[ ! -d "$ROOT/config" ]]; then
    echo "ERROR: OQARO config directory is missing." >&2
    exit 1
fi

cp -a "$ROOT/config" "$WORK/"

mkdir -p "$WORK/config/package-lists"

# ------------------------------------------------------------
# Install OQARO desktop applications
# ------------------------------------------------------------

echo "Installing OQARO application configuration..."

"$ROOT/scripts/install-oqaro-apps.sh" \
    "$WORK/config/includes.chroot"

# ------------------------------------------------------------
# Configure Linux kernel
# ------------------------------------------------------------

case "$ARCH" in
    amd64)
        KERNEL_PACKAGE="linux-image-amd64"
        ;;
    arm64)
        KERNEL_PACKAGE="linux-image-arm64"
        ;;
esac

printf '%s\n' "$KERNEL_PACKAGE" \
    > "$WORK/config/package-lists/oqaro-kernel.list.chroot"

# ------------------------------------------------------------
# Configure Debian Live Build
# ------------------------------------------------------------

cd "$WORK"

echo "Configuring Debian 13 Live Build..."

# IMPORTANT:
# Do not pass --bootloaders.
# It is unsupported by the installed live-build version.
# Let live-build select its supported default boot configuration.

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

echo "Debian Live Build configuration completed."

# ------------------------------------------------------------
# Build ISO
# ------------------------------------------------------------

echo "=========================================="
echo "          BUILDING OQARO OS"
echo "=========================================="

lb build

# ------------------------------------------------------------
# Find generated ISO
# ------------------------------------------------------------

shopt -s nullglob

images=( "$WORK"/*.iso )

if (( ${#images[@]} == 0 )); then
    echo "ERROR: No ISO image was generated." >&2
    echo "Inspect build logs in: $WORK" >&2
    exit 1
fi

if (( ${#images[@]} > 1 )); then
    echo "ERROR: Multiple ISO files were generated." >&2
    printf '  %s\n' "${images[@]}" >&2
    exit 1
fi

# ------------------------------------------------------------
# Publish and verify ISO
# ------------------------------------------------------------

TARGET="$OUT/OQARO-OS-${VERSION}-${ARCH}.iso"
TMP_TARGET="${TARGET}.partial"

cleanup() {
    rm -f "$TMP_TARGET"
}

trap cleanup EXIT

echo "Copying ISO to output directory..."

cp "${images[0]}" "$TMP_TARGET"

if [[ ! -s "$TMP_TARGET" ]]; then
    echo "ERROR: Generated ISO is empty." >&2
    exit 1
fi

echo "Verifying ISO..."

"$ROOT/scripts/verify-iso.sh" "$TMP_TARGET"

echo "Generating SHA-256 checksum..."

mv "$TMP_TARGET" "$TARGET"

sha256sum "$TARGET" > "$TARGET.sha256"

trap - EXIT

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
echo
ls -lh "$TARGET" "$TARGET.sha256"
echo
echo "OQARO OS ISO generation and verification completed."
