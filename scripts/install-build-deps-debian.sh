#!/usr/bin/env bash
set -euo pipefail
if [[ $EUID -ne 0 ]]; then echo "Run with sudo: sudo $0" >&2; exit 1; fi
apt-get update
ARCH="$(dpkg --print-architecture)"
BOOT_PACKAGES="grub-efi-amd64-bin grub-pc-bin syslinux-common syslinux-utils isolinux"
if [[ "$ARCH" == "arm64" ]]; then BOOT_PACKAGES="grub-efi-arm64-bin"; fi
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  live-build debootstrap squashfs-tools xorriso $BOOT_PACKAGES \
  dosfstools mtools qemu-user-static binfmt-support ca-certificates git python3
printf '\nBuild dependencies installed.\n'
