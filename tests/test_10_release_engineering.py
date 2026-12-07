
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def read(relative_path):
    return (ROOT / relative_path).read_text(encoding="utf-8")


def test_release_versions_are_synchronised():
    version = read("VERSION").strip()

    assert version == "1.3.0-cloud-preview"
    assert f'version = "{version}"' in read("oqaro-os.toml")
    assert f'VERSION="{version}"' in read(
        "config/includes.chroot/etc/os-release"
    )


def test_preflight_accepts_supported_targets():
    for arch in ("amd64", "arm64"):
        result = subprocess.run(
            ["bash", str(ROOT / "scripts/preflight-build.sh"), arch],
            capture_output=True,
            text=True,
        )

        assert result.returncode == 0, result.stderr
        assert "source preflight passed" in result.stdout


def test_preflight_rejects_unsupported_architecture():
    result = subprocess.run(
        [
            "bash",
            str(ROOT / "scripts/preflight-build.sh"),
            "riscv64",
        ],
        capture_output=True,
        text=True,
    )

    assert result.returncode == 2
    assert "Unsupported architecture" in result.stderr


def test_build_script_has_architecture_specific_bootloaders():
    script = read("scripts/build-iso.sh")

    assert 'BOOTLOADERS="grub-efi,syslinux"' in script
    assert 'BOOTLOADERS="grub-efi"' in script
    assert '--bootloaders "$BOOTLOADERS"' in script


def test_build_script_uses_versioned_output():
    script = read("scripts/build-iso.sh")

    assert 'OQARO-OS-${VERSION}-${ARCH}.iso' in script
    assert 'OQARO_PREFLIGHT_HOST=1' in script


def test_build_script_calls_contents_compatibility_helper():
    script = read("scripts/build-iso.sh")

    assert 'scripts/patch-live-build-contents.sh' in script


def test_build_script_checks_systemd_configuration():
    script = read("scripts/build-iso.sh")

    assert '--initsystem systemd' in script
    assert 'LB_INITSYSTEM="systemd"' in script


def test_package_list_has_no_duplicate_package_names():
    seen = set()

    for line in read(
        "config/package-lists/oqaro-desktop.list.chroot"
    ).splitlines():

        line = line.strip()

        if not line or line.startswith("#"):
            continue

        for package in line.split():
            assert package not in seen, package
            seen.add(package)
