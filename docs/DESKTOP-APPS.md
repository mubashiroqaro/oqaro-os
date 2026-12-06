# OQARO desktop applications (0.4.0)

## OQARO Explorer
A first-party GTK4 file manager with home/location shortcuts, folder navigation,
search within the current directory, hidden-file visibility, folder creation,
file opening through xdg-open, and basic size reporting. It intentionally uses
user-level file permissions and does not elevate privileges for file operations.

## OQARO Notification Centre
A first-party notification-history viewer and focus-mode entry point. The UI
reads the OQARO notification-history JSON store under `$XDG_STATE_HOME/oqaro`.
This release does not yet subscribe to the desktop notification D-Bus interface;
that integration is a subsequent milestone. Focus currently changes the app's
local presentation only and is not a system-wide Do Not Disturb switch.

## Install paths
Applications are installed into `/usr/local/lib/oqaro` with launchers in
`/usr/local/bin` and desktop entries in `/usr/share/applications`.
