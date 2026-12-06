from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def test_release_versions_are_synchronised():
    version = (ROOT / "VERSION").read_text().strip()
    assert version == "1.3.0-cloud-preview"
    assert f'version = "{version}"' in (ROOT / "oqaro-os.toml").read_text()
    assert f'VERSION="{version}"' in (ROOT / "config/includes.chroot/etc/os-release").read_text()


def test_preflight_accepts_supported_targets():
    for arch in ("amd64", "arm64"):
        result = subprocess.run([str(ROOT / "scripts/preflight-build.sh"), arch], capture_output=True, text=True)
        assert result.returncode == 0, result.stderr
        assert "source preflight passed" in result.stdout


def test_preflight_rejects_unsupported_architecture():
    result = subprocess.run([str(ROOT / "scripts/preflight-build.sh"), "riscv64"], capture_output=True, text=True)
    assert result.returncode == 2
    assert "Unsupported architecture" in result.stderr


def test_build_script_uses_comma_separated_bootloaders_and_versioned_output():
    script = (ROOT / "scripts/build-iso.sh").read_text()
    assert 'BOOTLOADERS="grub-efi,syslinux"' in script
    assert 'BOOTLOADERS="grub-efi"' in script
    assert 'OQARO-OS-${VERSION}-${ARCH}.iso' in script
    assert 'OQARO_PREFLIGHT_HOST=1' in script


def test_package_list_has_no_duplicate_package_names():
    seen = set()
    for line in (ROOT / "config/package-lists/oqaro-desktop.list.chroot").read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        for package in line.split():
            assert package not in seen, package
            seen.add(package)
