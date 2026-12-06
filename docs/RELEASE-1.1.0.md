# OQARO OS 1.1.0 — ISO Verification Preview

## Release focus

This release improves the reliability of producing and publishing ISO artifacts.

## Changes

- Added `scripts/verify-iso.sh` to inspect ISO readability, live SquashFS payload,
  kernel, initrd and El Torito boot records.
- The ISO build now stages output as a temporary file, verifies it, and only then
  renames it to the release filename. A failed verification cannot publish a
  partial or structurally invalid image under the final name.
- Added tests for verifier requirements and build publication ordering.
- Synchronised release metadata to `1.1.0-dev`.

## Validation boundary

Source tests and shell syntax checks validate the scripts, not a built OS. No ISO
is included in this source archive. The verifier itself has not been exercised
against a newly built OQARO ISO in this environment because `live-build` and
`xorriso` are unavailable. Even a passing structural check does not establish
successful UEFI/BIOS boot, desktop operation, driver support or safe installation.
