
#!/usr/bin/env bash
# OQARO OS - Debian 13 Trixie Live Build compatibility
set -Eeuo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    echo "ERROR: Run with sudo." >&2
    exit 1
fi

HELPER_NAME="chroot_firmware"
PATCHED=0
FOUND=0

OLD='${LB_PARENT_DISTRIBUTION}/Contents-'
NEW='${LB_PARENT_DISTRIBUTION}/main/Contents-'

for root in /usr/lib/live/build /usr/share/live/build; do
    [[ -d "$root" ]] || continue

    while IFS= read -r -d '' helper; do
        FOUND=1

        if grep -Fq "$OLD" "$helper"; then
            sed -i "s|$OLD|$NEW|g" "$helper"
            PATCHED=1
        fi

        if grep -Fq "$NEW" "$helper"; then
            echo "Verified Trixie Contents path: $helper"
            continue
        fi

        if grep -Fq "$OLD" "$helper"; then
            echo "ERROR: Failed to patch $helper" >&2
            exit 1
        fi

        echo "WARNING: Expected URL pattern not found in $helper"
    done < <(
        find "$root" -type f -name "$HELPER_NAME" -print0
    )
done

if [[ "$FOUND" -eq 0 ]]; then
    echo "ERROR: Cannot locate Live Build helper: $HELPER_NAME" >&2
    echo "Check the installed Debian live-build package." >&2
    exit 1
fi

echo "OQARO: Debian Trixie compatibility check completed."
echo "Helpers patched: $PATCHED"
