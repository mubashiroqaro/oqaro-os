#!/usr/bin/env bash
# Patch live-build's Debian Contents URL for Debian 13 Trixie.
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run with sudo: sudo $0" >&2
  exit 1
fi

needle='/dists/${LB_PARENT_DISTRIBUTION}/Contents-'
replacement='/dists/${LB_PARENT_DISTRIBUTION}/main/Contents-'
patched=0
checked=0

for root in /usr/lib/live/build /usr/share/live/build; do
  [[ -d "$root" ]] || continue
  while IFS= read -r -d '' file; do
    if grep -Fq "$needle" "$file" 2>/dev/null; then
      sed -i "s|$needle|$replacement|g" "$file"
      ((patched += 1))
    fi
    if grep -Fq "$replacement" "$file" 2>/dev/null; then
      ((checked += 1))
    fi
  done < <(find "$root" -type f -print0)
done

if (( checked == 0 && patched == 0 )); then
  echo "ERROR: Live Build Contents-index helper not found." >&2
  exit 1
fi

echo "Live Build Debian Contents-index compatibility: OK (${patched} helper(s) patched)"
