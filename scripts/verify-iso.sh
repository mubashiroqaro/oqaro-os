
#!/usr/bin/env bash
# OQARO OS ISO structural verification
set -Eeuo pipefail

# --------------------------------------------------
# Validate arguments
# --------------------------------------------------

if [[ $# -lt 1 || $# -gt 2 ]]; then
    echo "Usage: $0 <image.iso> [amd64|arm64]" >&2
    exit 2
fi

IMAGE="$1"
ARCH="${2:-}"
if [[ -n "$ARCH" && "$ARCH" != "amd64" && "$ARCH" != "arm64" ]]; then
    echo "ERROR: Architecture must be amd64 or arm64." >&2
    exit 2
fi

if [[ ! -s "$IMAGE" ]]; then
    echo "ERROR: ISO missing or empty: $IMAGE" >&2
    exit 1
fi

# --------------------------------------------------
# Check required tools
# --------------------------------------------------

for cmd in xorriso sha256sum grep; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: Required tool missing: $cmd" >&2
        exit 1
    fi
done

echo "=================================================="
echo "       OQARO OS ISO STRUCTURAL VERIFICATION"
echo "=================================================="

echo "Image: $IMAGE"
ls -lh "$IMAGE"

# --------------------------------------------------
# Inspect ISO filesystem
# --------------------------------------------------

echo
echo "[1/4] Inspecting ISO filesystem..."

# Use xorriso's supported directory-listing command.
# Do not use GNU find's -print option with xorriso.

if ! listing="$(xorriso -indev "$IMAGE" -lsl /live 2>&1)"; then
    echo "ERROR: xorriso cannot list the ISO /live directory." >&2
    echo "$listing" >&2
    exit 1
fi

echo "$listing"

# --------------------------------------------------
# Check required live components
# --------------------------------------------------

echo
echo "[2/4] Checking required live components..."

for required in \
    filesystem.squashfs \
    vmlinuz \
    initrd.img
do
    if ! grep -Fq "$required" <<< "$listing"; then
        echo "ERROR: Required live component missing:"
        echo "/live/$required"
        exit 1
    fi

    echo "FOUND: /live/$required"
done

# --------------------------------------------------
# Check boot records
# --------------------------------------------------

echo
echo "[3/4] Checking El Torito boot records..."

if ! report="$(xorriso -indev "$IMAGE" -report_el_torito plain 2>&1)"; then
    echo "ERROR: Could not read El Torito boot records." >&2
    echo "$report" >&2
    exit 1
fi

if ! grep -Eqi 'El Torito|Boot record' <<< "$report"; then
    echo "ERROR: No El Torito boot record reported." >&2
    echo "$report" >&2
    exit 1
fi

echo "$report"


# --------------------------------------------------
# Check architecture-specific UEFI loader when requested
# --------------------------------------------------

if [[ "$ARCH" == "arm64" ]]; then
    echo
    echo "Checking ARM64 UEFI bootloader..."
    efi_listing="$(xorriso -indev "$IMAGE" -lsl /EFI/BOOT 2>&1)" || {
        echo "ERROR: ISO does not contain an EFI/BOOT directory." >&2
        echo "$efi_listing" >&2
        exit 1
    }
    if ! grep -Fqi "BOOTAA64.EFI" <<< "$efi_listing"; then
        echo "ERROR: ARM64 UEFI loader BOOTAA64.EFI is missing." >&2
        echo "$efi_listing" >&2
        exit 1
    fi
    echo "$efi_listing"
    echo "FOUND: /EFI/BOOT/BOOTAA64.EFI"
elif [[ "$ARCH" == "amd64" ]]; then
    echo
    echo "Checking AMD64 UEFI bootloader..."
    efi_listing="$(xorriso -indev "$IMAGE" -lsl /EFI/BOOT 2>&1)" || {
        echo "ERROR: ISO does not contain an EFI/BOOT directory." >&2
        echo "$efi_listing" >&2
        exit 1
    }
    if ! grep -Fqi "BOOTX64.EFI" <<< "$efi_listing"; then
        echo "ERROR: AMD64 UEFI loader BOOTX64.EFI is missing." >&2
        echo "$efi_listing" >&2
        exit 1
    fi
    echo "$efi_listing"
    echo "FOUND: /EFI/BOOT/BOOTX64.EFI"
fi

# --------------------------------------------------
# Calculate SHA-256
# --------------------------------------------------

echo
echo "[4/4] Calculating SHA-256..."

sha256sum "$IMAGE"

# --------------------------------------------------
# Complete
# --------------------------------------------------

echo
echo "=================================================="
echo "  OQARO ISO STRUCTURAL VERIFICATION PASSED"
echo "=================================================="

echo
echo "The ISO filesystem and required live components"
echo "have passed structural verification."

echo
echo "IMPORTANT:"
echo "This check does not prove that the operating system"
echo "boots successfully."

echo "Boot testing is still required."
echo "UEFI/BIOS virtual machine boot and installer testing"
echo "must be completed separately."
