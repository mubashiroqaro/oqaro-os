#!/usr/bin/env bash
# Structural verification for a completed OQARO live ISO (not a substitute for boot testing).
set -euo pipefail
if [[ $# -ne 1 ]]; then echo "Usage: $0 <image.iso>" >&2; exit 2; fi
IMAGE="$1"
[[ -s "$IMAGE" ]] || { echo "ISO is missing or empty: $IMAGE" >&2; exit 1; }
for tool in xorriso sha256sum; do
  command -v "$tool" >/dev/null || { echo "Required verifier is missing: $tool" >&2; exit 1; }
done
listing="$(xorriso -indev "$IMAGE" -find / -type f -print 2>/dev/null)" || { echo "xorriso could not read the ISO filesystem." >&2; exit 1; }
for path in /live/filesystem.squashfs /live/vmlinuz /live/initrd.img; do
  grep -Fqx "$path" <<<"$listing" || { echo "Required live-image component is missing: $path" >&2; exit 1; }
done
report="$(xorriso -indev "$IMAGE" -report_el_torito plain 2>&1)" || { echo "Could not inspect El Torito boot records." >&2; exit 1; }
grep -Eqi 'El Torito|Boot record' <<<"$report" || { echo "No El Torito boot record was reported." >&2; exit 1; }
sha256sum "$IMAGE"
printf 'ISO structural verification passed. Boot testing is still required.\n'
