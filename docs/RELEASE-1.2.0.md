# OQARO OS 1.2.0 Developer Preview

This release adds the first Apple Silicon virtual-machine test workflow and closes gaps in the SDDM login theme packaging.

## Apple Silicon testing

- Added an ARM64 build launcher for macOS with Docker Desktop.
- Added a UTM setup guide with safe virtual-disk-only installation instructions.
- Clarified that generic ARM64 under UTM is not a native Asahi-based Mac installation.
- Added a test checklist for boot, desktop, networking and installation.

## Reliability

- Added the missing SDDM QML greeter and SVG background assets required by source preflight.
- Strengthened preflight checks to require all login theme assets.
- Added regression tests for the Apple build launcher and UTM instructions.

## Validation boundary

Source tests and shell syntax checks run on the Linux development host. The ARM64 ISO has not been built or boot-tested here; run the macOS launcher on an Apple Silicon Mac with Docker Desktop. This is not a native Apple Silicon port.
