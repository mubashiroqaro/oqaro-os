# OQARO OS 0.7.0 — Session & Recovery

## New source implementations
- Session lock helper using `loginctl lock-session` with Freedesktop ScreenSaver D-Bus fallback.
- KDE Plasma virtual desktop CLI using KWin D-Bus methods: inspect desktop count/current desktop, set desktop count (1–16), and switch desktops.
- OQARO Recovery GTK application that detects Timeshift/Btrfs capability, lists Timeshift snapshots and requests an authenticated snapshot creation. It intentionally does not automate restore.
- Launcher entries and packaging helper for the new applications.

## Safety and limitations
- Locking requires a supported running session manager.
- Virtual desktop management currently targets KDE Plasma/KWin and requires a working `qdbus` session connection.
- Recovery requires Timeshift configured with a destination; Btrfs presence alone is not treated as proof that snapshots are configured.
- Privileged operations use `pkexec` and require user authentication.
- These source changes have static and unit-level checks only. They are not proof of live-session, hardware, installer, or ISO validation.

## OQARO OS 0.8.0 — Desktop Integration Preview

OQARO Workspaces is now a graphical GTK4 frontend for KDE KWin virtual desktop
controls. It can query the current workspace, add/remove workspaces within the
1–16 range, and switch to a selected workspace. It requires an active Plasma
session and qdbus6/qdbus; it does not implement a separate compositor.

OQARO System Diagnostics provides a read-only overview of OS release, kernel,
architecture, CPU, memory, root storage, graphics and network interfaces. It
runs local system information commands and does not upload diagnostic data.

Both applications are available in the launcher and are staged into the live
image by `scripts/install-oqaro-apps.sh`. Login remains managed by SDDM and
screen locking by the session's supported screen locker; OQARO does not collect
or store user passwords.
