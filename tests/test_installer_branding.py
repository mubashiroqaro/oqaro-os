from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
INCLUDES = ROOT / "config/includes.chroot"


def test_live_build_does_not_launch_debian_installer():
    script = (ROOT / "scripts/build-iso.sh").read_text()
    assert "--debian-installer false" in script
    assert "--debian-installer live" not in script


def test_calamares_installer_is_configured_for_oqaro():
    settings = INCLUDES / "etc/calamares/settings.conf"
    branding = INCLUDES / "etc/calamares/branding/oqaro/branding.desc"
    assert settings.is_file()
    assert branding.is_file()
    assert "branding: oqaro" in settings.read_text()
    desc = branding.read_text()
    assert "componentName: OQARO OS" in desc
    assert "productName: OQARO OS" in desc
    assert "versionedName: OQARO OS 1.3.0" in desc


def test_installer_launcher_uses_oqaro_branding():
    launcher = INCLUDES / "usr/share/applications/oqaro-install.desktop"
    icon = INCLUDES / "usr/share/icons/hicolor/scalable/apps/oqaro-installer.svg"
    assert "Exec=pkexec calamares" in launcher.read_text()
    assert "Icon=oqaro-installer" in launcher.read_text()
    assert icon.is_file()
    assert "#071326" in icon.read_text()


def test_installer_package_is_included():
    packages = (ROOT / "config/package-lists/oqaro-desktop.list.chroot").read_text()
    assert "\ncalamares\n" in packages
