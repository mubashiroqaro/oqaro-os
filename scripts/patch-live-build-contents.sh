#!/usr/bin/env bash

# ============================================================
# OQARO OS
# Debian 13 Trixie Live Build Compatibility Validator
#
# This script validates the Debian Live Build firmware helper.
#
# IMPORTANT:
# Debian Trixie uses Firmware_List_From_Contents().
# It does not necessarily contain the legacy Contents URL
# strings used by older Live Build implementations.
#
# This script does not modify Debian system files.
#
# Usage:
#   sudo bash scripts/patch-live-build-contents.sh
# ============================================================

set -Eeuo pipefail

SCRIPT_NAME="OQARO Live Build Compatibility Validator"
HELPER="/usr/lib/live/build/chroot_firmware"

# ------------------------------------------------------------
# ERROR HANDLER
# ------------------------------------------------------------

error() {
    echo
    echo "ERROR: $1" >&2
    exit 1
}

# ------------------------------------------------------------
# START
# ------------------------------------------------------------

echo "============================================================"
echo " $SCRIPT_NAME"
echo "============================================================"

# ------------------------------------------------------------
# ROOT CHECK
# ------------------------------------------------------------

if [[ "${EUID}" -ne 0 ]]; then
    error "Run this script as root using sudo."
fi

# ------------------------------------------------------------
# OPERATING SYSTEM CHECK
# ------------------------------------------------------------

if [[ ! -f /etc/os-release ]]; then
    error "Cannot identify the build operating system."
fi

# shellcheck disable=SC1091
source /etc/os-release

echo "Operating system: ${PRETTY_NAME:-Unknown}"

if [[ "${ID:-}" != "debian" ]]; then
    error "This compatibility validator requires Debian."
fi

if [[ "${VERSION_CODENAME:-}" != "trixie" ]]; then
    echo "WARNING: This build environment is not Debian Trixie."
    echo "Detected codename: ${VERSION_CODENAME:-unknown}"
fi

# ------------------------------------------------------------
# LIVE BUILD INSTALLATION CHECK
# ------------------------------------------------------------

if ! command -v lb >/dev/null 2>&1; then
    error "The live-build executable is not installed."
fi

if ! dpkg-query -W -f='${Status}' live-build 2>/dev/null \
    | grep -q 'install ok installed'; then
    error "The Debian live-build package is not installed correctly."
fi

LIVE_BUILD_VERSION="$(lb --version 2>&1)"

echo "Live Build version: $LIVE_BUILD_VERSION"

# ------------------------------------------------------------
# FIRMWARE HELPER CHECK
# ------------------------------------------------------------

if [[ ! -e "$HELPER" ]]; then
    error "Debian firmware helper is missing: $HELPER"
fi

if [[ ! -f "$HELPER" ]]; then
    error "Firmware helper is not a regular file: $HELPER"
fi

if [[ ! -r "$HELPER" ]]; then
    error "Firmware helper cannot be read: $HELPER"
fi

if [[ ! -x "$HELPER" ]]; then
    error "Firmware helper is not executable: $HELPER"
fi

echo
echo "Firmware helper:"
ls -l "$HELPER"

# ------------------------------------------------------------
# PACKAGE OWNERSHIP CHECK
# ------------------------------------------------------------

if ! dpkg-query -S "$HELPER" >/dev/null 2>&1; then
    error "Firmware helper is not registered as an installed package file."
fi

echo
echo "Package ownership:"
dpkg-query -S "$HELPER"

# ------------------------------------------------------------
# SHELL SYNTAX CHECK
# ------------------------------------------------------------

echo
echo "Checking firmware helper shell syntax..."

if ! bash -n "$HELPER"; then
    error "Firmware helper contains invalid shell syntax."
fi

echo "Firmware helper shell syntax: PASSED"

# ------------------------------------------------------------
# Trixie / LEGACY COMPATIBILITY CHECK
# ------------------------------------------------------------

echo
echo "Checking firmware Contents implementation..."

if grep -Fq 'Firmware_List_From_Contents' "$HELPER"; then

    echo "Detected Debian Live Build function-based implementation."
    echo "Firmware_List_From_Contents: FOUND"

elif grep -Fq 'Contents-' "$HELPER"; then

    echo "Detected legacy Contents URL implementation."
    echo "Legacy Contents implementation: FOUND"

else

    error "Firmware helper does not contain a recognised Contents implementation."

fi

# ------------------------------------------------------------
# SUPPORTING LIVE BUILD FUNCTION CHECK
# ------------------------------------------------------------

echo
echo "Checking installed Live Build support files..."

LIVE_BUILD_ROOTS=(
    "/usr/lib/live/build"
    "/usr/share/live/build"
)

SUPPORT_FOUND=0

for root in "${LIVE_BUILD_ROOTS[@]}"; do

    if [[ ! -d "$root" ]]; then
        continue
    fi

    while IFS= read -r -d '' file; do

        if grep -q 'Firmware_List_From_Contents' "$file" 2>/dev/null; then
            echo "Supporting implementation reference: $file"
            SUPPORT_FOUND=1
        fi

    done < <(
        find "$root" -type f -print0
    )

done

if [[ "$SUPPORT_FOUND" -eq 0 ]]; then

    echo "NOTICE: The function definition was not independently located."
    echo "The installed firmware helper contains the expected function call."
    echo "The Live Build build process will perform the functional check."

else

    echo "Live Build supporting implementation: FOUND"

fi

# ------------------------------------------------------------
# LIVE BUILD COMMAND CHECK
# ------------------------------------------------------------

echo
echo "Checking Live Build command..."

if ! lb --help >/dev/null 2>&1; then
    error "The Live Build command failed its basic execution check."
fi

echo "Live Build command: PASSED"

# ------------------------------------------------------------
# FINAL VALIDATION
# ------------------------------------------------------------

echo
echo "============================================================"
echo " OQARO LIVE BUILD COMPATIBILITY CHECK PASSED"
echo "============================================================"

echo "Operating system : ${PRETTY_NAME:-Unknown}"
echo "Distribution     : ${VERSION_CODENAME:-Unknown}"
echo "Live Build       : $LIVE_BUILD_VERSION"
echo "Firmware helper  : $HELPER"
echo "Helper syntax    : PASSED"
echo "Helper ownership : PASSED"
echo "Contents support : PASSED"
echo "Live Build CLI   : PASSED"

echo
echo "No Debian system files were modified."
echo "Ready to continue with the OQARO ISO build."
echo "============================================================"

exit 0