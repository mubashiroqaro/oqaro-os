# OQARO OS on an Apple Silicon Mac (UTM)

This is a virtual-machine test route. It does **not** install OQARO natively on Apple Silicon and does not modify macOS.

## 1. Build the ARM64 installer ISO

1. Install Docker Desktop for Apple Silicon and start it.
2. Open this project folder in Finder.
3. Control-click `apple/BUILD-ARM64-ON-MAC.command`, choose **Open**, and confirm if macOS asks.
4. Wait for the Debian 13 ARM64 live-build to finish. The first build downloads packages and can take a while.
5. The verified ISO and checksum are copied to `~/Desktop/OQARO-OS-Apple-Test/`.

## 2. Create the UTM virtual machine

1. Install UTM from https://utm.app/ (or the Mac App Store).
2. Open UTM and choose **Create a New Virtual Machine** → **Virtualize** → **Linux**.
3. Select the ARM64 ISO from `~/Desktop/OQARO-OS-Apple-Test/`.
4. Allocate **4 CPU cores**, **8 GB RAM** (6 GB minimum), and a **64 GB** virtual drive.
5. Enable UEFI boot if offered, save the VM as **OQARO OS ARM64 Test**, then start it.
6. Choose the live-session option first. Test the desktop before attempting installation.
7. If the installer is available and you want to test it, install only to the VM's virtual disk. Do not select any physical Mac disk.

## 3. Test checklist

- [ ] UEFI boot reaches the live session
- [ ] OQARO login / desktop starts
- [ ] Display resolution and scaling work
- [ ] Network works
- [ ] Audio works (if exposed by the VM)
- [ ] OQARO shell, Settings, Explorer and Control Centre open
- [ ] Installer detects only the VM virtual disk
- [ ] Installed VM reboots successfully

## Limitations

- This is generic ARM64 Linux under UTM virtualization, not an Asahi-native Apple Silicon installation.
- UTM virtual hardware differs from Mac hardware; this does not validate Wi-Fi, GPU acceleration, sleep, battery, camera, or other native Mac drivers.
- Do not erase macOS, change partitions, or use this preview on a production machine.
- If the installer is absent or fails, stop and report the screen/error; do not improvise partition changes.
