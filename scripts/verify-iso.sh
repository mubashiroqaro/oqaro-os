#!/usr/bin/env bash
# Strict structural verification for an OQARO Debian Live ISO.
set -Eeuo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <image.iso>" >&2
  exit 2
fi
IMAGE="$1"
[[ -s "$IMAGE" ]] || { echo "ERROR: ISO missing or empty: $IMAGE" >&2; exit 1; }

for cmd in xorriso sha256sum grep; do
  command -v "$cmd" >/dev/null 2>&1 || {
    echo "ERROR: Required verifier tool missing: $cmd" >&2; exit 1;
  }
done

echo "OQARO ISO structural verification"
echo "Image: $IMAGE"
ls -lh "$IMAGE"

listing="$(xorriso -indev "$IMAGE" -find / -type f -print 2>&1)" || {
  echo "ERROR: xorriso cannot read ISO filesystem." >&2
  echo "$listing" >&2
  exit 1
}
for required in /live/filesystem.squashfs /live/vmlinuz /live/initrd.img; do
  grep -Fqx "$required" <<<"$listing" || {
    echo "ERROR: Required live component missing: $required" >&2; exit 1;
  }
  echo "FOUND: $required"
done

report="$(xorriso -indev "$IMAGE" -report_el_torito plain 2>&1)" || {
  echo "ERROR: Could not read El Torito boot records." >&2
  echo "$report" >&2
  exit 1
}
grep -Eqi 'El Torito|Boot record' <<<"$report" || {
  echo "ERROR: No El Torito boot record reported." >&2
  echo "$report" >&2
  exit 1
}
echo "$report"
echo "SHA-256:"
sha256sum "$IMAGE"
echo "ISO STRUCTURAL VERIFICATION PASSED"
echo "Boot testing is still required: this check does not prove that the ISO boots."