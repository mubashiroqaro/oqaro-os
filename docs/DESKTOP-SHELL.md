# OQARO Orion Desktop

The OQARO Orion Desktop is the user-facing desktop layer running within the KDE Plasma session. KDE continues to provide the compositor, window manager, input, display configuration, accessibility and session services. Orion provides the OQARO-branded desktop surface, launcher, dock, quick settings entry points, shortcuts and at-a-glance system metrics.

## User-facing surfaces

- Geometric Orion wallpaper and translucent desktop panels.
- Desktop shortcuts for Home, Trash and Documents.
- Bottom application dock with OQARO launcher and pinned tools.
- Searchable application launcher with categories and matching against app names, categories and launch commands.
- Keyboard controls: `Ctrl+Space` opens the launcher, `Ctrl+T` opens Konsole, and `Escape` dismisses an open shell panel.
- Launching an application closes the launcher and quick-settings overlays.
- Quick Settings panel linking to OQARO Control Centre, notifications, display settings, system monitor and updates.
- Right-side live CPU, memory and root-volume indicators.
- Branded SDDM login and Calamares welcome screen.

## Runtime and reliability

- Applications are launched as separate processes through installed desktop commands.
- System metrics are read from procfs/statvfs and gracefully show unavailable values.
- KDE remains responsible for window composition and desktop session lifecycle.
- The shell must be tested under the live KDE session on both target architectures; source tests do not replace visual or hardware acceptance tests.

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| `Ctrl+Space` | Toggle the OQARO application launcher |
| `Ctrl+T` | Open the terminal |
| `Escape` | Close the currently open launcher or quick-settings panel |

These are shell-window shortcuts; KDE global shortcuts remain owned by the Plasma session.

## Development

Run in an installed graphical session:

```bash
python3 apps/oqaro-shell/main.py
```
