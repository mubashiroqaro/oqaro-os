#!/usr/bin/env bash

# ============================================================
# OQARO OS
# Debian 13 Trixie Live Build Compatibility
#
# Purpose:
#   Verify and patch the Debian Live Build firmware helper
#   so it uses the Debian Trixie repository Contents path.
#
# Usage:
#   sudo bash scripts/patch-live-build-contents.sh
# ============================================================

set -Eeuo pipefail

HELPER_NAME="chroot_firmware"

OLD_PATTERN='${LB_PARENT_DISTRIBUTION}/Contents-'
NEW_PATTERN='${LB_PARENT_DISTRIBUTION}/main/Contents-'

SEARCH_ROOTS=(
    "/usr/lib/live/build"
    "/usr/share/live/build"
)

FOUND=0
PATCHED=0
VERIFIED=0

# ------------------------------------------------------------
# ROOT CHECK
# ------------------------------------------------------------

if [[ "${EUID}" -ne 0 ]]; then
    echo "ERROR: This script must run as root." >&2
    echo "Run: sudo bash scripts/patch-live-build-contents.sh" >&2
    exit 1
fi

# ------------------------------------------------------------
# LIVE BUILD PACKAGE CHECK
# ------------------------------------------------------------

if ! command -v lb >/dev/null 2>&1; then
    echo "ERROR: Debian Live Build is not installed." >&2
    echo "Install it with: apt-get install live-build" >&2
    exit 1
fi

echo "OQARO: Checking Debian Live Build installation..."
lb --version

# ------------------------------------------------------------
# LOCATE FIRMWARE HELPER
# ------------------------------------------------------------

HELPERS=()

for root in "${SEARCH_ROOTS[@]}"; do
    if [[ ! -d "$root" ]]; then
        continue
    fi

    while IFS= read -r -d '' helper; do
        HELPERS+=("$helper")
    done < <(
        find "$root" -type f -name "$HELPER_NAME" -print0
    )
done

if [[ "${#HELPERS[@]}" -eq 0 ]]; then
    echo "ERROR: Cannot locate Live Build helper: $HELPER_NAME" >&2
    echo >&2
    echo "Installed live-build package files containing the helper name:" >&2

    dpkg -L live-build 2>/dev/null \
        | grep -E 'chroot_firmware$' >&2 || true

    echo >&2
    echo "Debian Live Build installation does not match the expected layout." >&2
    exit 1
fi

# ------------------------------------------------------------
# PATCH AND VERIFY
# ------------------------------------------------------------

for helper in "${HELPERS[@]}"; do
    FOUND=$((FOUND + 1))

    echo
    echo "Checking: $helper"

    if [[ ! -f "$helper" ]]; then
        echo "ERROR: Helper is not a regular file: $helper" >&2
        exit 1
    fi

    if grep -Fq "$NEW_PATTERN" "$helper"; then
        echo "Already contains the Trixie Contents path."
        VERIFIED=$((VERIFIED + 1))
        continue
    fi

    if grep -Fq "$OLD_PATTERN" "$helper"; then
        echo "Applying Debian Trixie Contents path correction..."

        sed -i "s|$OLD_PATTERN|$NEW_PATTERN|g" "$helper"

        if grep -Fq "$NEW_PATTERN" "$helper"; then
            echo "Patch applied successfully."
            PATCHED=$((PATCHED + 1))
            VERIFIED=$((VERIFIED + 1))
        else
            echo "ERROR: Patch verification failed: $helper" >&2
            exit 1
        fi

        continue
    fi

    echo "WARNING: Neither expected Contents path was found."
    echo "The helper may already use a different repository URL format."

    echo "Relevant helper lines:"
    grep -n -E 'Contents|LB_PARENT_DISTRIBUTION' "$helper" || true
done

# ------------------------------------------------------------
# FINAL VALIDATION
# ------------------------------------------------------------

if [[ "$FOUND" -eq 0 ]]; then
    echo "ERROR: No firmware helper was checked." >&2
    exit 1
fi

if [[ "$VERIFIED" -ne "$FOUND" ]]; then
    echo "ERROR: Not all firmware helpers passed verification." >&2
    exit 1
fi

# ------------------------------------------------------------
# SUMMARY
# ------------------------------------------------------------

echo
echo "============================================================"
echo " OQARO LIVE BUILD COMPATIBILITY CHECK COMPLETE"
echo "============================================================"
echo "Helpers found     : $FOUND"
echo "Helpers patched   : $PATCHED"
echo "Helpers verified  : $VERIFIED"
echo "Live Build version: $(lb --version)"
echo "============================================================"

exit 0