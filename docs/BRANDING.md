# OQARO Orion identity

OQARO Orion uses a consistent product identity across the live environment,
login manager, installer and desktop.

## Live session identity

The live account is created at boot by Debian live-config, not by the image
build. The file
`config/includes.chroot/etc/live/config.conf.d/10-oqaro-branding.conf`
sets the live account's display name to **OQARO Orion** and the machine
hostname to **oqaro-orion**. This is the supported live-config mechanism for
setting `LIVE_USER_FULLNAME` and `LIVE_HOSTNAME`.

The live account's login name remains the distribution's configured default;
only its visible full name and system hostname are branded here.

## Other branded components

- `/etc/os-release` and `/etc/issue` identify OQARO OS.
- SDDM uses the OQARO theme in
  `/usr/share/sddm/themes/oqaro`.
- Calamares uses the OQARO Orion branding package.
- The OQARO shell and wallpaper provide the desktop identity.

The UTM virtual-machine display name is stored in the host's UTM configuration
and is not controlled by the guest ISO. Name the VM **OQARO Orion** in UTM.

## Validation boundary

Source tests confirm that the branding configuration is included in the image.
A successful ISO build does not prove that every screen is visually correct.
The rebuilt ISO must still be booted and checked in UTM for live-session,
lock-screen, login and installer presentation.
