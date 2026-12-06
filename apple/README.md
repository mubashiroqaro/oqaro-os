# OQARO OS Apple Silicon test kit

This folder contains the macOS launcher and UTM instructions. The launcher expects the **complete OQARO OS source tree**, including all files under `scripts/` and `config/`.

Run `BUILD-ARM64-ON-MAC.command` on an Apple Silicon Mac with Docker Desktop running. The build uses a Debian 13 ARM64 container and produces an ARM64 installer ISO for UTM testing. This is a virtual-machine test path, not a native macOS dual-boot installer.
