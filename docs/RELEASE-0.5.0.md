# OQARO OS 0.5.0 — System Integration Preview

## Delivered

- D-Bus implementation of `org.freedesktop.Notifications` with capabilities,
  server information, Notify, CloseNotification and NotificationClosed.
- Persistent notification history in `$XDG_STATE_HOME/oqaro`.
- Do Not Disturb preference persisted in `preferences.json`; incoming notifications
  are acknowledged but not added to history while DND is enabled.
- Notification Centre UI with a working DND switch and clear-history action.
- OQARO Store with a curated application catalogue, search, explicit confirmation,
  and privileged installation through `pkexec apt-get`.
- D-Bus activation metadata, systemd user unit, desktop launchers and package list.

## Validation

Run `./scripts/validate-source.sh` and `python3 -m unittest discover -s tests -v`.
GTK/D-Bus runtime integration requires a graphical Linux session and is not
certified by source-level tests. No bootable ISO or hardware compatibility is
claimed by this source-only release.

## Safety notes

The Store uses fixed package identifiers from the source catalogue; it does not
accept arbitrary package names from user input. Installation changes the system
and requires administrator approval. Review the package list before deployment.
