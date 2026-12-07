from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
INCLUDES = ROOT / "config/includes.chroot"

def test_live_build_does_not_launch_debian_installer():
    script = (ROOT / "scripts/build-iso.sh").read_text()
    assert "--debian-installer false" in script

def test_calamares_installer_is_branded_oqaro_orion():
    settings = INCLUDES / "etc/calamares/settings.conf"
    branding = INCLUDES / "etc/calamares/branding/oqaro/branding.desc"
    welcome = INCLUDES / "etc/calamares/branding/oqaro/show.qml"
    assert settings.is_file() and branding.is_file() and welcome.is_file()
    assert "branding: oqaro" in settings.read_text()
    desc = branding.read_text()
    assert "componentName: OQARO OS" in desc
    assert "OQARO OS 1.3.0 Orion Edition" in desc
    assert "ORION EDITION" in welcome.read_text()

def test_sddm_login_is_oqaro_branded():
    qml = (INCLUDES / "usr/share/sddm/themes/oqaro/Main.qml").read_text()
    assert "ORION EDITION" in qml
    assert "Welcome back" in qml
    assert "sddm.login" in qml

def test_installer_launcher_uses_oqaro_branding():
    launcher = INCLUDES / "usr/share/applications/oqaro-install.desktop"
    icon = INCLUDES / "usr/share/icons/hicolor/scalable/apps/oqaro-installer.svg"
    assert "Exec=pkexec calamares" in launcher.read_text()
    assert "Icon=oqaro-installer" in launcher.read_text()
    assert icon.is_file()
