# OQARO OS 0.8.0 — Desktop Integration Preview

## New applications

- **OQARO Workspaces:** graphical KDE KWin workspace manager with status,
  workspace selection, add and remove actions. Requires an active Plasma
  session and qdbus6/qdbus. Workspace count is limited to 1–16.
- **OQARO System Diagnostics:** read-only system inventory for OS, kernel,
  architecture, CPU, memory, root filesystem, graphics and network.

## Security and compatibility

- Login is delegated to SDDM; session locking is delegated to logind or the
  Freedesktop screen-saver interface. OQARO never handles login passwords.
- Diagnostics are local and read-only.
- Workspaces uses KWin's D-Bus API; other desktop environments are not yet
  supported by the graphical workspace manager.
- The live image remains a developer preview until an ISO is built and booted
  in QEMU and tested on representative physical hardware.

## Validation

Run `./scripts/validate-source.sh` and `python3 -m pytest -q tests`.
