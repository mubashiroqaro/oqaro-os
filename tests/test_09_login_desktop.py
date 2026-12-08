from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
THEME = ROOT / "config/includes.chroot/usr/share/sddm/themes/oqaro"


def test_sddm_theme_has_required_files():
    assert (THEME / "Main.qml").is_file()
    assert (THEME / "theme.conf").is_file()
    assert (THEME / "background.svg").is_file()


def test_sddm_theme_config_selects_oqaro():
    cfg = ROOT / "config/includes.chroot/etc/sddm.conf.d/10-oqaro-theme.conf"
    assert "Current=oqaro" in cfg.read_text()


def test_greeter_supports_user_password_and_session():
    qml = (THEME / "Main.qml").read_text()
    for token in ("userModel", "TextInput.Password", "sessionModel", "sddm.login"):
        assert token in qml


def test_theme_assets_are_branded():
    svg = (THEME / "background.svg").read_text()
    assert "#071326" in svg and "#321b52" in svg


def test_live_session_identity_is_oqaro_orion():
    live_config = ROOT / "config/includes.chroot/etc/live/config.conf.d/10-oqaro-branding.conf"
    assert live_config.is_file()
    content = live_config.read_text()
    assert 'LIVE_USER_FULLNAME="OQARO Orion"' in content
    assert 'LIVE_HOSTNAME="oqaro-orion"' in content
    assert "Debian Live user" not in content
