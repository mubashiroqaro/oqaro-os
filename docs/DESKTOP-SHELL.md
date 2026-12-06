# OQARO Desktop Shell

`apps/oqaro-shell/main.py` is the GTK4 shell prototype. It starts as a fullscreen desktop surface inside the KDE Plasma session. Plasma continues to provide the compositor/window manager, input, display configuration, accessibility, and session management while OQARO replaces the user-facing desktop surface incrementally.

## Run in a graphical session

```bash
python3 apps/oqaro-shell/main.py
```

The live image installs the app as `/usr/local/bin/oqaro-shell` and enables it through the default user's KDE autostart directory.

## Design direction

- Dark navy foundation with electric blue accents.
- Minimal top bar with system actions.
- Central OQARO identity and quick shortcuts.
- Floating application dock and searchable launcher surface.
- Mature Linux components retained underneath for reliability.

## Next engineering steps

1. Implement live application filtering and launcher categories.
2. Replace the fullscreen prototype with a compositor-aware shell/panel architecture.
3. Add notification centre, workspace switcher, and window overview.
4. Integrate actual system status indicators and permission-aware controls.
5. Add automated GUI tests under a virtual display.
