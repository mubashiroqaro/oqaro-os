from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_sddm_theme_has_required_assets():
    theme = ROOT / "config/includes.chroot/usr/share/sddm/themes/oqaro"
    for name in ("Main.qml", "theme.conf", "background.svg"):
        assert (theme / name).is_file()
        assert (theme / name).stat().st_size > 0


def test_apple_arm64_vm_kit_has_build_and_setup_guides():
    build = ROOT / "apple/BUILD-ARM64-ON-MAC.command"
    guide = ROOT / "apple/UTM-SETUP.md"
    assert build.is_file() and "build-with-docker.sh\" arm64" in build.read_text()
    assert guide.is_file() and "64 GB" in guide.read_text() and "UTM" in guide.read_text()


def test_apple_build_script_refuses_non_macos_host():
    script = (ROOT / "apple/BUILD-ARM64-ON-MAC.command").read_text()
    assert '[[ "$(uname -s)" != "Darwin" ]]' in script
    assert "docker info" in script
