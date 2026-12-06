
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
    amd64) KERNEL_PACKAGE="linux-image-amd64" ;;
    arm64) KERNEL_PACKAGE="linux-image-arm64" ;;
    *)
        echo "ERROR: Unsupported architecture: $ARCH"
        exit 2
        ;;
esac

if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Run this script with sudo."
    exit 1
fi

echo "=================================================="
echo "             OQARO OS BUILD SYSTEM"
echo "=================================================="
echo "Version      : $(tr -d '[:space:]' < "$ROOT/VERSION")"
echo "Architecture : $ARCH"
echo "Distribution : Debian 13 Trixie"
echo "Init system  : systemd"
echo "=================================================="

for item in \
    "$ROOT/VERSION" \
    "$ROOT/scripts/preflight-build.sh" \
    "$ROOT/scripts/install-oqaro-apps.sh" \
    "$ROOT/scripts/verify-iso.sh" \
    "$ROOT/config/package-lists/oqaro-desktop.list.chroot"; do
    if [[ ! -e "$item" ]]; then
        echo "ERROR: Required source missing: $item"
        exit 1
    fi
done

VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
VERSION_TAG="${VERSION//./_}"
VERSION_TAG="${VERSION//-/_}"

for tool in lb debootstrap xorriso sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || {
        echo "ERROR: Missing build tool: $tool"
        exit 1
    }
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

echo
echo "[5/10] Checking init-system package configuration..."

if grep -R -nE '^[[:space:]]*live-config-sysvinit([[:space:]]|$)' \
    "$WORK/config/package-lists" 2>/dev/null; then
    echo "ERROR: SysVinit Live backend explicitly appears in package lists."
    echo "Remove live-config-sysvinit from the package lists."
    exit 1
fi

if ! grep -R -qE '^[[:space:]]*live-config-systemd([[:space:]]|$)' \
    "$WORK/config/package-lists"; then
    echo "Adding the Debian systemd Live backend..."
    printf '%s\n' live-config-systemd \
        >> "$WORK/config/package-lists/oqaro-kernel.list.chroot"
fi

echo "Systemd backend package configuration passed."

echo
echo "[6/10] Preparing Live Build..."

# Remove previous generated configuration so that all settings
# are regenerated consistently.
rm -f \
    "$WORK/config/binary" \
    "$WORK/config/bootstrap" \
    "$WORK/config/chroot" \
    "$WORK/config/common" \
    "$WORK/config/source"

# Locate the Debian Live Build kernel helper.
LIVE_BUILD_HELPER=""

for directory in /usr/lib/live/build /usr/share/live/build; do
    if [[ -d "$directory" ]]; then
        LIVE_BUILD_HELPER="$(
            find "$directory" -type f \
                -name "lb_chroot_linux-image" -print -quit
        )"
        [[ -n "$LIVE_BUILD_HELPER" ]] && break
    fi
done

if [[ -z "$LIVE_BUILD_HELPER" ]]; then
    echo "ERROR: Cannot locate lb_chroot_linux-image."
    exit 1
fi

# Correct the Debian Contents index path if this version of
# Live Build requests it outside the archive component.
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
    echo "ERROR: Live Build did not save systemd as the init system."
    echo "Generated configuration:"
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

echo
echo "[8/10] Building OQARO OS..."

cd "$WORK"
mkdir -p "$BUILD_DIR"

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
echo "[9/10] Locating and verifying generated ISO..."

shopt -s nullglob
IMAGES=("$WORK"/*.iso)
shopt -u nullglob

if [[ "${#IMAGES[@]}" -ne 1 ]]; then
    echo "ERROR: Expected exactly one ISO; found ${#IMAGES[@]}."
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
echo "Init system  : systemd"
echo "ISO          : $TARGET"
echo "Checksum     : $TARGET.sha256"
echo "Build log    : $LOG"
echo "=================================================="

ls -lh "$TARGET" "$TARGET.sha256"
