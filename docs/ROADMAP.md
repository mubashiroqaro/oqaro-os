# OQARO OS roadmap

## Foundation in this repository
- [x] Debian live-build distribution skeleton
- [x] amd64 and generic arm64 build targets
- [x] KDE Plasma desktop foundation and OQARO branding
- [x] Welcome and Settings first-party utilities
- [x] Core networking, peripherals, firmware and security package selection
- [x] ISO build and checksum scripts
- [ ] Build and boot-test actual ISO images
- [ ] Validate Calamares install flow and partition/encryption choices

## Delivered in 0.6.0
- [x] OQARO Update GUI with explicit confirmation and PolicyKit authentication
- [x] Update utility registered in image, desktop menu and OQARO launcher

## Next engineering milestones
- [ ] Dedicated OQARO shell/panel and unified design system
- [ ] OQARO Explorer file manager integration and system search
- [ ] OQARO Control Centre with working settings adapters
- [x] OPM command-line front-end prototype using Debian signed APT repositories (native OPM repository/signing/solver/rollback remain open)
- [ ] OQARO Store with signed package catalogue and sandboxed app permissions
- [ ] OQARO Update GUI, staged updates and recovery snapshots
- [x] OQARO VM command-line lifecycle prototype using libvirt/QEMU (VM creation GUI, storage/network pools and live validation remain open)
- [ ] OQARO Studio and OQARO language toolchain packaging
- [ ] AI assistant with explicit permission boundaries and offline-safe mode
- [ ] Secure Boot signing, LUKS encryption defaults, recovery and reproducible release pipeline
- [ ] Asahi-based Apple Silicon port, beginning with a named supported Mac model

A checked box means source/configuration exists; it does not imply hardware QA or release certification unless explicitly stated.


## 0.7.0 — Session & Recovery
- Lock-session integration via logind/Freedesktop screensaver.
- KDE virtual desktop management over KWin D-Bus.
- Recovery capability detection and authenticated Timeshift snapshot creation.
- Next: runtime validation in a live Plasma session, installer integration, QEMU boot test, then AMD64 ISO release.
