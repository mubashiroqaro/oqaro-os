# OQARO OS

**OQARO OS** is a Linux-based desktop operating system project with an original OQARO identity and desktop layer. This repository contains the initial reproducible distribution source, desktop utilities, system integration, installer configuration, and image build tooling.

> Project status: **1.3.0 cloud preview / bring-up baseline**. The source tree is real; a bootable ISO must be built on a Debian/Ubuntu build host and tested on target hardware. It is not yet a production release.

## Targets

- `amd64`: Intel/AMD 64-bit PCs with UEFI (and legacy BIOS where enabled by the image builder).
- `arm64`: standard ARM64 UEFI devices.
- Apple Silicon: a separate Asahi Linux integration path is documented. A generic ARM64 ISO does **not** boot Apple Silicon Macs; installation requires the Asahi boot chain and device-specific support. Treat this target as experimental until validated on each Mac generation.

## Desktop stack

The desktop foundation is KDE Plasma with the first OQARO Shell prototype: a branded desktop surface, top bar, application dock, launcher grid, Control Centre entry point and power menu. Plasma remains the underlying compositor and window manager while the custom shell matures. This deliberately uses mature Linux components for window management, accessibility, display handling, file management, networking, and settings while the OQARO desktop layer evolves.

## Build a live image (Debian 13 / trixie)

Run on a clean Debian 13 or Ubuntu 24.04+ build machine. Building requires root privileges, network access, and several GB of free disk space.

```bash
sudo ./scripts/install-build-deps-debian.sh
sudo ./scripts/build-iso.sh amd64
# or
sudo ./scripts/build-iso.sh arm64
```

The output is placed in `build/`. The script uses Debian `live-build`; it does not silently download or execute an unverified installer. Review `config/` before building.

On macOS with Docker Desktop, run `./scripts/build-with-docker.sh amd64` or `./scripts/build-with-docker.sh arm64`. The container needs privileged access for live-build. See `docs/BUILDING.md`.

## Run the desktop utilities from source

```bash
sudo apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1
python3 apps/oqaro-welcome/main.py
python3 apps/oqaro-settings/main.py
python3 apps/oqaro-control-centre/main.py
python3 apps/oqaro-shell/main.py
```

## Install

The live image includes Calamares and a launcher where available. The installer flow, disk layout, encryption, bootloader and hardware support must be validated before production deployment. Back up data before installing any operating system.

## Desktop shell

See [docs/DESKTOP-SHELL.md](docs/DESKTOP-SHELL.md) for the shell prototype, launch instructions and next engineering steps.

## Repository layout

- `config/`: live-build configuration, packages, bootloader assets, and live hooks.
- `apps/`: OQARO Welcome, Settings and Control Centre utilities.
- `desktop/`: desktop launchers and branding metadata.
- `branding/`: wallpaper and theme assets.
- `scripts/`: build and validation helpers.
- `docs/`: architecture, build, hardware and release notes.

## Licence

Project source is provided under the MIT licence unless a file states otherwise. Third-party packages and assets retain their own licences.


## OQARO OS 0.4.0 — Desktop Applications Preview

This release adds first-party OQARO Explorer and OQARO Notification Centre
applications. Explorer provides local folder navigation, search, hidden-file
visibility, new-folder creation and opening files with the system default app.
Notification Centre provides a history viewer for OQARO's JSON notification
store. System-wide notification D-Bus capture and Do Not Disturb integration
remain future work. See `docs/DESKTOP-APPS.md` and `docs/RELEASE-0.4.0.md`.


## OQARO OS 0.5.0 — System Integration Preview

This release adds a freedesktop-compatible D-Bus notification service, persistent
notification history, a functional Do Not Disturb preference, and OQARO Store
with a curated Debian application catalogue. Store installations are explicit
user actions and invoke `pkexec apt-get`; administrator authentication is required.
The catalogue is intentionally limited to reviewed Debian package names.

Run the new applications with `python3 apps/oqaro-store/main.py` and
`python3 apps/oqaro-notifications/main.py
python3 apps/oqaro-store/main.py
python3 apps/oqaro-notifications/daemon.py`. The notification service can be
started with `python3 apps/oqaro-notifications/daemon.py` in a graphical session.

## OQARO OS 0.7.0 — Update & Maintenance Preview

OQARO Update provides an explicit check/install workflow using Debian APT and
PolicyKit authentication. It is available as `oqaro-update` and from the OQARO
application launcher. See `docs/RELEASE-0.7.0.md`.


## OQARO 0.7.0 additions

See `docs/RELEASE-0.7.0.md` for session locking, KDE virtual desktop controls and the recovery/snapshot application. Run `scripts/install-oqaro-apps.sh <staging-root>` to stage the new Python applications into a filesystem image.

## OQARO OS 0.8.0 — Desktop Integration Preview

The 0.8.0 preview adds a graphical Workspaces manager for KDE KWin and a
read-only System Diagnostics application. See `docs/RELEASE-0.8.0.md`.

## OQARO OS 0.9.0 — Login & Desktop Foundation

OQARO 0.9.0 adds a branded SDDM login greeter with user selection, password entry,
session selection, and initial KWin defaults. SDDM remains responsible for
authentication; OQARO does not handle or persist user passwords. See
[docs/RELEASE-0.9.0.md](docs/RELEASE-0.9.0.md). The theme must still be runtime-tested
against the exact SDDM/Qt packages in a built image.

## OQARO OS 1.0.0 — Release Engineering Preview

The 1.0.0 developer preview adds version-synchronised release metadata, a build
preflight for amd64/arm64, duplicate package detection, safer ISO output handling,
and release-engineering tests. Run `./scripts/preflight-build.sh amd64` or
`./scripts/preflight-build.sh arm64` before building. See
[docs/RELEASE-1.0.0.md](docs/RELEASE-1.0.0.md). This is still source code: no
bootable image is claimed until a build succeeds and the image is boot-tested.


## OQARO OS 1.1.0 — ISO Verification Preview

The 1.1.0 developer preview adds a structural ISO verifier. The build pipeline
now verifies the staged image before atomically publishing it, checking the live
SquashFS, kernel, initrd and El Torito boot record. Run
`scripts/verify-iso.sh <image.iso>` to repeat the check. This is not a substitute
for booting the image in UEFI/BIOS virtual machines and testing installation.

## Apple Silicon virtual-machine testing

See [`apple/UTM-SETUP.md`](apple/UTM-SETUP.md). On an Apple Silicon Mac with Docker Desktop, run `apple/BUILD-ARM64-ON-MAC.command` to build the ARM64 ISO, then create a UTM Linux virtual machine. This is virtualized ARM64 Linux, not a native Asahi-based Mac installation.


## OQARO OS 1.3.0 Cloud Preview

This preview adds a hardened configuration baseline and a GitHub Actions workflow for building an AMD64 live ISO remotely. This avoids using the local Mac's disk and RAM for the build. See `docs/SECURITY-BASELINE-1.3.0.md`. The workflow artifact is produced only after a successful build and structural verification; a separate VM boot test is still required.

To build remotely, push this source tree to a GitHub repository, then open **Actions → Build OQARO OS AMD64 live ISO → Run workflow**. Download `oqaro-os-amd64-live-iso` from the completed run's Artifacts section.
