# Building OQARO OS

## Host requirements

- Debian 13 (trixie) recommended; Ubuntu 24.04+ may work with compatible live-build packages.
- 4+ CPU cores, 8 GB RAM minimum (16 GB recommended), 40 GB free disk.
- Internet access to Debian repositories and root privileges for live-build.

## Build

```bash
cd oqaro-os
sudo ./scripts/install-build-deps-debian.sh
sudo ./scripts/build-iso.sh amd64
```

For standard ARM64 UEFI hardware, build on native ARM64 or a configured cross-build host:

```bash
sudo ./scripts/build-iso.sh arm64
```

The script stages a clean config copy under `build/work-<arch>`, configures Debian live-build and copies the generated ISO to `build/OQARO-OS-<version>-<arch>.iso`. A SHA-256 file is generated beside it.

## Build from macOS

Install Docker Desktop, open it, then run from the project directory:

```bash
chmod +x scripts/*.sh
./scripts/build-with-docker.sh amd64
# On Apple Silicon, also build the native ARM64 image:
./scripts/build-with-docker.sh arm64
```

The script uses a privileged Debian 13 container and writes artifacts into the project's `build/` directory. Cross-building amd64 under ARM emulation can be slow. The generic ARM64 image remains for standard ARM64 UEFI machines, not Apple Silicon Macs.

## Test before installing

1. Verify the checksum with `sha256sum -c OQARO-OS-<version>-amd64.iso.sha256`.
2. Boot the ISO in a disposable UEFI virtual machine first.
3. Test live desktop, display scaling, networking, audio, suspend/resume, USB, Bluetooth, printer discovery and installer partitioning.
4. Test installation on a spare disk. Never use a production machine or valuable disk for first-run testing.
5. Capture boot logs, hardware inventory and installer logs for each machine model.

## Apple Silicon

Do not write the generic `arm64` ISO to a Mac and expect it to boot. Apple Silicon requires Asahi Linux's supported installation path. The Mac port needs an Asahi-derived kernel/firmware/boot chain and model-by-model validation. Do not erase macOS or repartition a Mac based on this developer-preview repository.


## ISO structural verification

Every image is checked before it is published into `build/`. The verifier confirms
that the ISO can be read, contains the live SquashFS payload, kernel and initrd,
and has an El Torito boot record. You can rerun it manually:

```bash
scripts/verify-iso.sh build/OQARO-OS-<version>-amd64.iso
```

This is a structural check only. It does not prove that firmware can boot the
image, that the desktop starts, or that Calamares can safely install the system.
Those require UEFI/BIOS virtual-machine and physical-hardware tests.
