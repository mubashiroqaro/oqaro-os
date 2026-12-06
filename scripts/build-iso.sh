
#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# OQARO OS - COMPLETE ISO BUILD SYSTEM
# Release: 1.3.0 Cloud Preview
# Base: Debian GNU/Linux 13 Trixie
# Target: AMD64 / x86_64
# ============================================================

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${1:-amd64}"

BUILD_DIR="$ROOT/build"
WORK="$BUILD_DIR/work-$ARCH"
LOG="$BUILD_DIR/build-$ARCH.log"

DEBIAN_MIRROR="https://deb.debian.org/debian/"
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
# Root permissions
# ------------------------------------------------------------

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Root privileges are required."
    echo "Run: sudo bash scripts/build-iso.sh $ARCH"
    exit 1
fi

# ------------------------------------------------------------
# Header
# ------------------------------------------------------------

echo "=================================================="
echo "             OQARO OS BUILD SYSTEM"
echo "=================================================="
echo "Architecture : $ARCH"
echo "Source       : $ROOT"
echo "Distribution : Debian 13 Trixie"
echo "=================================================="

# ------------------------------------------------------------
# Version
# ------------------------------------------------------------

if [[ ! -s "$ROOT/VERSION" ]]; then
    echo "ERROR: VERSION file is missing or empty."
    exit 1
fi

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"

VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION_TAG//-/_}"

echo "Version      : $VERSION"

# ------------------------------------------------------------
# Required commands
# ------------------------------------------------------------

for tool in lb debootstrap xorriso sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required build tool is missing: $tool"
        exit 1
    fi
done

# ------------------------------------------------------------
# Required source files
# ------------------------------------------------------------

REQUIRED_FILES=(
    "scripts/preflight-build.sh"
    "scripts/install-oqaro-apps.sh"
    "scripts/verify-iso.sh"
    "config/package-lists"
)

for item in "${REQUIRED_FILES[@]}"; do
    if [[ ! -e "$ROOT/$item" ]]; then
        echo "ERROR: Missing required source: $item"
        exit 1
    fi
done

# ------------------------------------------------------------
# Source preflight
# ------------------------------------------------------------

echo
echo "[1/9] Validating OQARO source..."

OQARO_PREFLIGHT_HOST=1 \
    bash "$ROOT/scripts/preflight-build.sh" "$ARCH"

# ------------------------------------------------------------
# Prepare workspace
# ------------------------------------------------------------

echo
echo "[2/9] Preparing clean build workspace..."

mkdir -p "$BUILD_DIR"

rm -rf "$WORK"
mkdir -p "$WORK"

cp -a "$ROOT/config" "$WORK/config"

# ------------------------------------------------------------
# Install OQARO applications
# ------------------------------------------------------------

echo
echo "[3/9] Installing OQARO applications..."

mkdir -p "$WORK/config/includes.chroot"

bash "$ROOT/scripts/install-oqaro-apps.sh" \
    "$WORK/config/includes.chroot"

# ------------------------------------------------------------
# Configure Debian security repository
# ------------------------------------------------------------

echo
echo "[4/9] Configuring Debian Trixie security updates..."

SECURITY_DIR="$WORK/config/includes.chroot/etc/apt/sources.list.d"

mkdir -p "$SECURITY_DIR"

cat > "$SECURITY_DIR/oqaro-security.sources" <<EOF
Types: deb
URIs: $DEBIAN_SECURITY
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF

# ------------------------------------------------------------
# Configure kernel package
# ------------------------------------------------------------

mkdir -p "$WORK/config/package-lists"

printf '%s\n' "$KERNEL_PACKAGE" \
    > "$WORK/config/package-lists/oqaro-kernel.list.chroot"

# ------------------------------------------------------------
# Remove old generated configuration
# ------------------------------------------------------------

echo
echo "Cleaning previous Live Build configuration..."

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
echo "[5/9] Configuring Debian 13 Live Build..."

cd "$WORK"

lb config \
    --ignore-system-defaults \
    --mode debian \
    --distribution trixie \
    --architectures "$ARCH" \
    --archive-areas "main contrib non-free non-free-firmware" \
    --mirror-bootstrap "$DEBIAN_MIRROR" \
    --mirror-chroot "$DEBIAN_MIRROR" \
    --mirror-binary "$DEBIAN_MIRROR" \
    --security false \
    --updates true \
    --keyring-packages debian-archive-keyring \
    --binary-images iso-hybrid \
    --debian-installer live \
    --debian-installer-gui true \
    --apt-recommends true \
    --iso-application "OQARO OS" \
    --iso-publisher "OQARO" \
    --iso-volume "OQARO_OS_${VERSION_TAG}"

echo "Live Build configuration completed."

# ------------------------------------------------------------
# Validate generated configuration
# ------------------------------------------------------------

echo
echo "Checking repository configuration..."

if grep -R -nE 'trixie/updates|archive.ubuntu.com/ubuntu' \
    "$WORK/config" 2>/dev/null; then
    echo "ERROR: An outdated or incorrect repository was detected."
    exit 1
fi

if [[ ! -s "$SECURITY_DIR/oqaro-security.sources" ]]; then
    echo "ERROR: OQARO security repository configuration is missing."
    exit 1
fi

echo "Debian repository configuration passed."

# ------------------------------------------------------------
# Build ISO
# ------------------------------------------------------------

echo
echo "[6/9] Building OQARO OS..."
echo "This stage may take several minutes."

cd "$WORK"

set +e
lb build 2>&1 | tee "$LOG"
BUILD_STATUS=${PIPESTATUS[0]}
set -e

if [[ "$BUILD_STATUS" -ne 0 ]]; then
    echo
    echo "=================================================="
    echo "                 BUILD FAILED"
    echo "=================================================="
    echo "Exit code : $BUILD_STATUS"
    echo "Build log : $LOG"
    exit "$BUILD_STATUS"
fi

# ------------------------------------------------------------
# Locate generated ISO
# ------------------------------------------------------------

echo
echo "[7/9] Locating generated ISO..."

shopt -s nullglob
IMAGES=("$WORK"/*.iso)
shopt -u nullglob

if [[ "${#IMAGES[@]}" -eq 0 ]]; then
    echo "ERROR: Live Build completed but no ISO was found."
    exit 1
fi

if [[ "${#IMAGES[@]}" -gt 1 ]]; then
    echo "ERROR: Multiple ISO files found. Refusing to select one."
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

# ------------------------------------------------------------
# Verify ISO
# ------------------------------------------------------------

echo
echo "[8/9] Verifying OQARO ISO..."

bash "$ROOT/scripts/verify-iso.sh" "$TEMP_TARGET"

if ! xorriso -indev "$TEMP_TARGET" -report_el_torito plain; then
    echo "ERROR: ISO boot catalogue verification failed."
    exit 1
fi

# ------------------------------------------------------------
# Publish ISO
# ------------------------------------------------------------

echo
echo "[9/9] Publishing build artifact..."

mv "$TEMP_TARGET" "$TARGET"

sha256sum "$TARGET" > "$TARGET.sha256"

# ------------------------------------------------------------
# Final report
# ------------------------------------------------------------

echo
echo "=================================================="
echo "             OQARO OS BUILD COMPLETE"
echo "=================================================="
echo
echo "Release      : $VERSION"
echo "Architecture : $ARCH"
echo "Base         : Debian 13 Trixie"
echo "ISO          : $TARGET"
echo "Checksum     : $TARGET.sha256"
echo "Build log    : $LOG"
echo

ls -lh "$TARGET" "$TARGET.sha256"

echo
echo "ISO build and verification stages completed."
echo "=================================================="
