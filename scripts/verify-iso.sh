#!/usr/bin/env bash
# OQARO OS ISO structural verification
set -Eeuo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
    echo "Usage: $0 <image.iso> [amd64|arm64]" >&2
    exit 2
fi

IMAGE="$1"
ARCH="${2:-}"
case "$ARCH" in
    ""|amd64|arm64) ;;
    *) echo "ERROR: Architecture must be amd64 or arm64." >&2; exit 2 ;;
esac

if [[ ! -s "$IMAGE" ]]; then
    echo "ERROR: ISO missing or empty: $IMAGE" >&2
    exit 1
fi

# mdir inspects the FAT EFI System Partition embedded by Debian Live Build.
for cmd in xorriso sha256sum grep mdir mcopy mktemp; do
    command -v "$cmd" >/dev/null 2>&1 || {
        echo "ERROR: Required tool '$cmd' is missing." >&2
        exit 1
    }
done

echo "=================================================="
echo "       OQARO OS ISO STRUCTURAL VERIFICATION"
echo "=================================================="
echo "Image: $IMAGE"
ls -lh "$IMAGE"

echo
echo "[1/4] Inspecting ISO filesystem..."
listing="$(xorriso -indev "$IMAGE" -lsl /live 2>&1)" || {
    echo "ERROR: xorriso cannot list the ISO /live directory." >&2
    echo "$listing" >&2
    exit 1
}
echo "$listing"

echo
echo "[2/4] Checking required live components..."
for required in filesystem.squashfs vmlinuz initrd.img; do
    if ! grep -Fq "$required" <<< "$listing"; then
        echo "ERROR: Required live component missing: /live/$required" >&2
        exit 1
    fi
    echo "FOUND: /live/$required"
done

echo
echo "[3/4] Checking El Torito boot records..."
report="$(xorriso -indev "$IMAGE" -report_el_torito plain 2>&1)" || {
    echo "ERROR: Could not read El Torito boot records." >&2
    echo "$report" >&2
    exit 1
}
if ! grep -Eqi 'El Torito|Boot record' <<< "$report"; then
    echo "ERROR: No El Torito boot record reported." >&2
    echo "$report" >&2
    exit 1
fi
echo "$report"

if [[ -n "$ARCH" ]]; then
    case "$ARCH" in
        amd64) EFI_LOADER="BOOTX64.EFI" ;;
        arm64) EFI_LOADER="BOOTAA64.EFI" ;;
    esac

    echo
    echo "Checking $ARCH UEFI bootloader ($EFI_LOADER)..."

    # Debian Live Build stores its UEFI System Partition as an El Torito
    # FAT image at /boot/grub/efi.img. It is NOT a directory at the ISO root.
    EFI_TMP="$(mktemp -d)"
    trap 'rm -rf "$EFI_TMP"' EXIT
    EFI_IMAGE="$EFI_TMP/efi.img"

    xorriso -osirrox on -indev "$IMAGE" \
        -extract /boot/grub/efi.img "$EFI_IMAGE" \
        >"$EFI_TMP/extract.log" 2>&1 || {
        echo "ERROR: Could not extract /boot/grub/efi.img from the ISO." >&2
        cat "$EFI_TMP/extract.log" >&2
        exit 1
    }

    if [[ ! -s "$EFI_IMAGE" ]]; then
        echo "ERROR: Embedded EFI System Partition is missing or empty." >&2
        exit 1
    fi

    EFI_LISTING="$(mdir -i "$EFI_IMAGE" ::/EFI/BOOT 2>&1)" || {
        echo "ERROR: Embedded EFI image has no readable /EFI/BOOT directory." >&2
        echo "$EFI_LISTING" >&2
        exit 1
    }
    echo "$EFI_LISTING"

    # mdir formats FAT 8.3 filenames as separate name/extension columns
    # (for example "bootx64  efi"), so text matching its display output is
    # incorrect. Ask mtools to extract the exact case-insensitive FAT path.
    EFI_LOADER_COPY="$EFI_TMP/$EFI_LOADER"
    if ! mcopy -i "$EFI_IMAGE" "::/EFI/BOOT/$EFI_LOADER" "$EFI_LOADER_COPY" \
        >"$EFI_TMP/loader-copy.log" 2>&1; then
        echo "ERROR: $ARCH UEFI loader $EFI_LOADER is missing from embedded EFI image." >&2
        cat "$EFI_TMP/loader-copy.log" >&2
        exit 1
    fi
    if [[ ! -s "$EFI_LOADER_COPY" ]]; then
        echo "ERROR: Extracted $ARCH UEFI loader is empty." >&2
        exit 1
    fi
    echo "FOUND: /EFI/BOOT/$EFI_LOADER (extracted from /boot/grub/efi.img)"
fi

echo
echo "[4/4] Calculating SHA-256..."
sha256sum "$IMAGE"

echo
echo "=================================================="
echo "  OQARO ISO STRUCTURAL VERIFICATION PASSED"
echo "=================================================="
echo
echo "The ISO filesystem, El Torito boot records and requested"
echo "architecture-specific UEFI loader passed structural checks."
echo
echo "IMPORTANT: Structural verification does not prove that"
echo "Boot testing is still required."
echo "This check does not confirm that OQARO boots successfully."
echo "The operating system has not yet been proven to boot successfully."
echo "A virtual machine boot test and installer testing remain required."
echo "VM boot and installer acceptance testing remain required."
