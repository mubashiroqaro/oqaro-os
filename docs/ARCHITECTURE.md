# OQARO OS architecture (0.3.0 developer preview)

## Layer model

1. **Hardware and firmware** — UEFI PCs and supported ARM64 devices. Apple Silicon requires the Asahi boot chain and per-model device support.
2. **Linux kernel** — Debian's maintained kernel packages (`linux-image-amd64` / `linux-image-arm64`) with standard Linux drivers and firmware packages. OQARO does not claim to have a new kernel in this release.
3. **System layer** — systemd, NetworkManager, udisks2, BlueZ, CUPS, AppArmor, UFW, fwupd and unattended upgrades.
4. **Desktop layer** — KDE Plasma is the initial window manager, compositor, panel and accessibility foundation. OQARO Shell now provides a branded desktop surface, launcher, dock, top bar and power menu while Plasma remains the underlying compositor and window manager.
5. **OQARO apps** — Welcome, Settings, Control Centre and Shell prototypes in this preview. OQARO Studio, OQARO language toolchain, OPM, app store, VM manager and AI assistant are integration targets, not falsely represented as shipped components.
6. **Installer and image** — Debian live-build produces a live ISO; Calamares is included as an optional graphical installer entry point; its end-to-end install flow still requires validation.

## Security posture

- AppArmor is included and the kernel command line enables the LSM.
- UFW is configured with incoming traffic denied and outgoing traffic allowed. Final firewall activation must be verified during image QA.
- Unattended security upgrades are configured.
- Secure Boot signing, measured boot, disk encryption defaults, recovery and rollback are not yet release-certified.

## Apple Silicon reality

Apple Silicon Macs do not behave like generic ARM64 UEFI PCs. A standard Debian ARM64 ISO is not a valid universal Mac installer. Boot depends on Asahi Linux's device-specific bootloader/firmware integration and support for the exact SoC, GPU, Wi-Fi, audio and peripherals. The ARM64 build target here is for standard ARM64 UEFI systems; Apple Silicon support is a separate experimental porting track and must not be advertised as working until tested on each model.
