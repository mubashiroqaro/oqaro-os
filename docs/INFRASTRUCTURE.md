# OQARO infrastructure foundation

This increment introduces executable command-line foundations, not a claim that every cloud service or desktop application is complete.

## Package management — OPM 0.1
- `opm search <term>`, `opm info <package>`, `opm refresh`, `opm install <package>`, `opm remove <package>`, `opm upgrade`.
- Uses Debian APT and its configured signed repositories as the trusted backend. PolicyKit prompts for privileged operations.
- This is an OPM front-end prototype. OQARO-native repository metadata, package signing keys, dependency solver, sandbox policy, rollback and publisher portal remain future work.

## Virtualisation — OQARO VM 0.1
- `oqaro-vm list`, `start`, `shutdown`, `reboot`, `force-stop`, `details`, `console`.
- Uses libvirt/QEMU through virsh. No VM is created or deleted implicitly; image creation, network/storage pools and GUI workflows remain to be implemented and tested.
- Requires the libvirt daemon, QEMU system emulator and suitable host virtualisation support. ARM64 guests require matching host/guest architecture support.

## Platform health
- `oqaro-health` emits read-only JSON checks for NetworkManager, libvirt, AppArmor, UFW and simulated APT upgrade availability.
- A probe reports command availability and return status; it is not a security certification or hardware diagnostic.

## Service integration contracts
- Browser, Mail, Cloud Sync and AI Assistant must be separate applications/services with explicit account consent, scoped tokens, TLS, revocation and offline-safe behaviour.
- No credentials, API keys, endpoints or pretend cloud backends are bundled. Network services must not be enabled until their real service endpoints and privacy/security model exist.

## Validation boundary
Source-level tests can validate command construction and syntax. Live tests are still required for package transactions, libvirt lifecycle, desktop integration, service permissions, installer behaviour and ISO boot on each supported architecture.
