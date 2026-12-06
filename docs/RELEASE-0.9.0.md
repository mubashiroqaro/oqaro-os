# OQARO OS 0.9.0 — Login & Desktop Foundation

This developer-preview release adds an original SDDM greeter theme, branded login
background, account selection, password entry, session selection, and initial KWin
user defaults. The greeter delegates authentication to SDDM; it does not store or
validate passwords itself.

## Validation boundary

Source-level tests verify the theme files and required QML integration points.
The QML theme still requires runtime validation against the SDDM/Qt version shipped
by the target Debian image. A successful source test is not proof of a bootable ISO.

## Next

Complete window-management UX, installer branding, image build, QEMU boot testing,
and hardware-specific validation. Apple Silicon remains an Asahi-based porting track.
