# OQARO OS 0.2.0 Developer Preview

## Desktop foundation update

This release adds the first OQARO Control Centre application to the live image. It provides service-backed quick controls for Wi-Fi, Bluetooth and UFW, plus sound volume and power-profile controls when the corresponding Linux utilities are installed. It reports missing services rather than simulating successful changes.

The desktop remains KDE Plasma. This release does not yet replace Plasma's panel, window manager or shell with an independent OQARO compositor. The next major engineering milestone is a persistent OQARO desktop shell integrated with KWin/Plasma, followed by the OQARO app catalogue and native OQARO Studio runtime integration.

## Validation

Run `./scripts/validate-source.sh` before building. Build ISO images on a supported Debian/Ubuntu host using `./scripts/build-iso.sh amd64` or `arm64`. A successful source validation is not a substitute for boot testing the resulting image on physical hardware or a VM.
