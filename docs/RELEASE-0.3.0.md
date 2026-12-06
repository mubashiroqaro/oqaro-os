# OQARO OS 0.3.0 Developer Preview

## Focus: OQARO desktop experience

This release adds the first OQARO-branded desktop shell prototype:

- Full-screen desktop surface with OQARO identity and live clock.
- Top menu bar with Control Centre and power actions.
- Dock with launchers for the core desktop applications.
- Application launcher with search field and application grid.
- Quick desktop shortcuts for the core applications.
- KDE Plasma remains the underlying session/window manager and hardware integration layer.

## Known limitations

- This is an early shell prototype, not a complete replacement for Plasma's window manager or compositor.
- App launcher search is visual scaffolding; application filtering is not yet implemented.
- The OQARO Store and OQARO Studio launch only when those applications are installed.
- Power actions depend on polkit and the active desktop session.
- Generic ARM64 UEFI remains distinct from Apple Silicon; Apple Silicon requires the Asahi boot chain.
- A bootable ISO must be built and tested on target hardware before it can be called validated.
