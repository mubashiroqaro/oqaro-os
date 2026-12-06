# OQARO OS 1.0.0 Developer Preview

This milestone focuses on release engineering and reproducibility. It does **not** represent a production-ready operating system or a verified bootable image.

## Changes

- Centralised the release version in `VERSION`; the OS metadata and build output now derive from it.
- Added a source/build-host preflight that checks required theme and configuration assets, version synchronisation, supported architectures, duplicate package declarations, build dependencies, host architecture and free disk space.
- Corrected live-build's bootloader list to use its comma-separated format for amd64 (`grub-efi,syslinux`); arm64 uses `grub-efi`.
- Made the ISO output version-aware and fail safely if live-build returns zero or multiple ISO files.
- Removed duplicate package declarations from the desktop package list.
- Added automated release-engineering tests.

## Validation

The source preflight and automated tests can be run without building an ISO:

```bash
./scripts/preflight-build.sh amd64
./scripts/preflight-build.sh arm64
python3 -m pytest -q
bash -n scripts/*.sh
```

A real image build additionally requires a matching Debian build host, root privileges, `live-build`, `debootstrap`, `xorriso`, network access and substantial free disk space. The ISO must then be boot-tested on physical or virtual hardware. Neither image creation nor boot validation is implied by this source release.

## Known limitations

- KDE Plasma remains the compositor/window-manager foundation; OQARO Shell is an evolving desktop layer.
- The SDDM theme has source-level tests but still requires runtime testing in the built image.
- Calamares is included in the package selection, but a complete, hardware-validated installation workflow is not yet certified.
- Apple Silicon remains a separate Asahi-based porting track; the generic arm64 image is not an Apple Silicon installer.
