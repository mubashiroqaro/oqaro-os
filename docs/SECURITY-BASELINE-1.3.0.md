# OQARO OS 1.3.0 Cloud Preview — security baseline

This preview strengthens the Debian live image defaults. It is not a security certification and must not be described as production-hardened until the generated image has passed boot, installer, update, and penetration testing.

## Included configuration

- AppArmor enabled through the kernel command line; AppArmor userspace packages remain in the image.
- UFW configured to deny unsolicited inbound traffic and allow outbound traffic; activation must be confirmed in the booted image.
- APT unattended security updates enabled, with unauthenticated and insecure repository access disabled.
- Kernel and network sysctl hardening for pointer disclosure, dmesg, ptrace, SUID dumps, source routing, redirects, reverse-path filtering, and SYN cookies.
- Conservative OpenSSH server drop-in defaults for deployments that deliberately install and enable SSH later. SSH server is not enabled by this image.
- Existing Debian signed-package trust chain retained; no third-party binary repositories are added.

## Not yet certified / not claimed

Secure Boot signing, measured boot, full-disk encryption defaults, TPM-backed keys, verified rollback, a complete AppArmor policy set for every OQARO app, vulnerability scanning of the built image, and penetration testing are not yet release-certified. The live session is not a substitute for an installed encrypted system.

## Build remotely

The GitHub Actions workflow `.github/workflows/build-amd64-iso.yml` builds the AMD64 live ISO on an Ubuntu 24.04 hosted runner and uploads the ISO plus SHA-256 checksum as a workflow artifact. Run it with **Actions → Build OQARO OS AMD64 live ISO → Run workflow**. Download the artifact after the workflow succeeds. The workflow does not claim that the ISO boots until it is tested in a VM.
