
from pathlib import Path
import ast

ROOT = Path(__file__).resolve().parents[1]
SHELL = ROOT / "apps/oqaro-shell/main.py"

SHELL_WRAPPER = (
    ROOT / "config/includes.chroot/usr/local/bin/oqaro-shell"
)

SHELL_LIBRARY = (
    ROOT / "config/includes.chroot/usr/local/lib/oqaro/shell.py"
)

SHELL_AUTOSTART = (
    ROOT
    / "config/includes.chroot/etc/skel/.config/autostart/oqaro-shell.desktop"
)


def test_shell_parses():
    ast.parse(SHELL.read_text(encoding="utf-8"))


def test_shell_has_core_surfaces():
    source = SHELL.read_text(encoding="utf-8")

    for feature in (
        "OQARO OS",
        "OQARO  /  ORION",
        "ORION EDITION",
        "oqaro-wallpaper.svg",
        "Control Centre",
        "Applications",
        "dock",
        "power_menu",
        "update_clock",
    ):
        assert feature in source


def test_shell_wrapper_is_installed():
    assert SHELL_WRAPPER.is_file()

    wrapper = SHELL_WRAPPER.read_text(encoding="utf-8")

    assert "/usr/local/lib/oqaro/shell.py" in wrapper


def test_shell_library_is_installed():
    assert SHELL_LIBRARY.is_file()


def test_shell_is_installed_and_autostarts():
    assert SHELL_WRAPPER.is_file()
    assert SHELL_LIBRARY.is_file()
    assert SHELL_AUTOSTART.is_file()


def test_shell_autostart_entry_is_valid():
    assert SHELL_AUTOSTART.is_file()

    content = SHELL_AUTOSTART.read_text(encoding="utf-8")

    assert "[Desktop Entry]" in content
    assert "Type=Application" in content
    assert "Exec=/usr/local/bin/oqaro-shell" in content
    assert "Name=OQARO Shell" in content
    assert "Terminal=false" in content
