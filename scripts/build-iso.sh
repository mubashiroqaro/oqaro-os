
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${1:-amd64}"

BUILD_DIR="$ROOT/build"
WORK="$BUILD_DIR/work-$ARCH"
LOG="$BUILD_DIR/build-$ARCH.log"

# Do not add trailing slashes to these mirror URLs.
DEBIAN_MIRROR="https://deb.debian.org/debian"
DEBIAN_SECURITY="https://security.debian.org/debian-security"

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

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Root privileges are required."
    echo "Run: sudo bash scripts/build-iso.sh $ARCH"
    exit 1
fi

echo "=================================================="
echo "             OQARO OS BUILD SYSTEM"
echo "=================================================="
echo "Architecture : $ARCH"
echo "Source       : $ROOT"
echo "Distribution : Debian 13 Trixie"
echo "=================================================="

if [[ ! -s "$ROOT/VERSION" ]]; then
    echo "ERROR: VERSION file is missing or empty."
    exit 1
fi

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION_TAG//-/_}"

echo "Version      : $VERSION"

for tool in lb debootstrap xorriso sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required build tool is missing: $tool"
        exit 1
    fi
done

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

echo
echo "[1/10] Validating OQARO source..."

OQARO_PREFLIGHT_HOST=1 \
    bash "$ROOT/scripts/preflight-build.sh" "$ARCH"

echo
echo "[2/10] Preparing clean build workspace..."

mkdir -p "$BUILD_DIR"
rm -rf "$WORK"
mkdir -p "$WORK"

cp -a "$ROOT/config" "$WORK/config"

echo
echo "[3/10] Installing OQARO applications..."

mkdir -p "$WORK/config/includes.chroot"

bash "$ROOT/scripts/install-oqaro-apps.sh" \
    "$WORK/config/includes.chroot"

echo
echo "[4/10] Configuring Debian Trixie security updates..."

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

echo
echo "[5/10] Applying Debian Live Build compatibility fix..."

LIVE_BUILD_HELPER=""

for directory in /usr/lib/live/build /usr/share/live/build; do
    if [[ -d "$directory" ]]; then
        LIVE_BUILD_HELPER="$(
            find "$directory" -type f \
                -name "lb_chroot_linux-image" -print -quit
        )"

        if [[ -n "$LIVE_BUILD_HELPER" ]]; then
            break
        fi
    fi
done

if [[ -z "$LIVE_BUILD_HELPER" || ! -f "$LIVE_BUILD_HELPER" ]]; then
    echo "ERROR: Could not locate lb_chroot_linux-image."
    echo "Check that the live-build package is installed."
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
    echo "ERROR: Could not apply Debian Contents index compatibility fix."
    echo "Helper: $LIVE_BUILD_HELPER"
    exit 1
fi

echo "Patched helper: $LIVE_BUILD_HELPER"
echo "Debian Contents index will use the main component."

echo
echo "Cleaning previous Live Build configuration..."

rm -f \
    "$WORK/config/binary" \
    "$WORK/config/bootstrap" \
    "$WORK/config/chroot" \
    "$WORK/config/common" \
    "$WORK/config/source"

echo
echo "[6/10] Configuring Debian 13 Live Build..."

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
    --keyring-packages debian-archive-keyring \
    --binary-images iso-hybrid \
    --debian-installer live \
    --debian-installer-gui true \
    --apt-recommends true \
    --iso-application "OQARO OS" \
    --iso-publisher "OQARO" \
    --iso-volume "OQARO_OS_${VERSION_TAG}"

echo "Live Build configuration completed."

echo
echo "Checking repository configuration..."

if grep -R -nE 'trixie/updates|archive.ubuntu.com/ubuntu|debian//' \
    "$WORK/config" 2>/dev/null; then
    echo "ERROR: An outdated or incorrect repository was detected."
    exit 1
fi

if [[ ! -s "$SECURITY_DIR/oqaro-security.sources" ]]; then
    echo "ERROR: OQARO security repository configuration is missing."
    exit 1
fi

echo "Debian repository configuration passed."

echo
echo "[7/10] Building OQARO OS..."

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

echo
echo "[8/10] Locating generated ISO..."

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

echo
echo "[9/10] Verifying OQARO ISO..."

bash "$ROOT/scripts/verify-iso.sh" "$TEMP_TARGET"

if ! xorriso -indev "$TEMP_TARGET" -report_el_torito plain; then
    echo "ERROR: ISO boot catalogue verification failed."
    exit 1
fi

echo
echo "[10/10] Publishing build artifact..."

mv "$TEMP_TARGET" "$TARGET"

sha256sum "$TARGET" > "$TARGET.sha256"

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
