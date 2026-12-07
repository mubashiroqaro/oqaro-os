
#!/usr/bin/env bash
# OQARO OS ISO structural verification.
# This does not replace a real VM boot and installation test.

set -Eeuo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <image.iso>" >&2
    exit 2
fi

IMAGE="$1"

if [[ ! -s "$IMAGE" ]]; then
    echo "ERROR: ISO is missing or empty: $IMAGE" >&2
    exit 1
fi

for tool in xorriso sha256sum grep du; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required verification tool missing: $tool" >&2
        exit 1
    fi
done

echo "=============================================="
echo "       OQARO OS ISO VERIFICATION"
echo "=============================================="

echo "Image: $IMAGE"
echo "Size:"
du -h "$IMAGE"

echo
echo "[1/5] Checking ISO filesystem..."

if ! listing="$(
    xorriso -indev "$IMAGE" -find / -type f -print 2>&1
)"; then
    echo "ERROR: xorriso could not read the ISO filesystem." >&2
    echo "$listing" >&2
    exit 1
fi

required_files=(
    "/live/filesystem.squashfs"
    "/live/vmlinuz"
    "/live/initrd.img"
)

for path in "${required_files[@]}"; do
    if ! grep -Fqx "$path" <<<"$listing"; then
        echo "ERROR: Required live component missing: $path" >&2
        exit 1
    fi

    echo "FOUND: $path"
done

echo
echo "[2/5] Checking filesystem image size..."

if ! squashfs_size="$(
    xorriso -indev "$IMAGE" \
        -find /live/filesystem.squashfs -type f -exec lsdl 2>&1
)"; then
    echo "ERROR: Could not inspect filesystem.squashfs." >&2
    echo "$squashfs_size" >&2
    exit 1
fi

echo "$squashfs_size"

echo
echo "[3/5] Checking El Torito boot records..."

if ! report="$(
    xorriso -indev "$IMAGE" -report_el_torito plain 2>&1
)"; then
    echo "ERROR: Could not inspect El Torito boot records." >&2
    echo "$report" >&2
    exit 1
fi

if ! grep -Eqi 'El Torito|Boot record' <<<"$report"; then
    echo "ERROR: No El Torito boot record was reported." >&2
    echo "$report" >&2
    exit 1
fi

echo "$report"

echo
echo "[4/5] Checking ISO image format..."

if command -v file >/dev/null 2>&1; then
    file "$IMAGE"
fi

echo
echo "[5/5] Calculating SHA-256..."

sha256sum "$IMAGE"

echo
echo "=============================================="
echo "ISO STRUCTURAL VERIFICATION PASSED"
echo "=============================================="
echo "Required live files: present"
echo "El Torito report: present"
echo "SHA-256: generated"
echo
echo "Boot testing is still required."
echo "This check does not prove that the ISO boots."
echo "Test BIOS/UEFI boot, installation and first login in a VM."
