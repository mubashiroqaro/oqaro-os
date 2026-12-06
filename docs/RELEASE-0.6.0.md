# OQARO OS 0.6.0 — Update & Maintenance Preview

This release adds OQARO Update, a GTK4 first-party interface for refreshing APT
package metadata and installing Debian system upgrades. The application asks
for confirmation before installation and delegates privileged operations to
`pkexec`; no automatic background upgrades are initiated by the GUI.

The application is installed into the live image, registered in the desktop
application menu, exposed on the OQARO dock/launcher and available as
`oqaro-update`. It relies on Debian APT and the system PolicyKit agent.

## Validation

Run `python3 -m pytest -q` and `./scripts/validate-source.sh`. These checks
validate source syntax, packaging paths and update-command safety. They do not
replace testing in a running GTK session or a booted ISO.

## Known limitations

- Update progress is currently reported after the APT process exits; streaming
  progress and reboot-required detection are planned.
- The live image still uses KDE/SDDM for mature display-manager and compositor
  support. OQARO is not yet a fully independent login manager or window manager.
- A bootable ISO and hardware compatibility have not been validated by this
  source-only release.
