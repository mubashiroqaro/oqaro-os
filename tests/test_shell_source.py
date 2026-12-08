from pathlib import Path
import ast

ROOT = Path(__file__).resolve().parents[1]
SHELL = ROOT / "apps/oqaro-shell/main.py"
SHELL_WRAPPER = ROOT / "config/includes.chroot/usr/local/bin/oqaro-shell"
SHELL_LIBRARY = ROOT / "config/includes.chroot/usr/local/lib/oqaro/shell.py"
SHELL_AUTOSTART = ROOT / "config/includes.chroot/etc/skel/.config/autostart/oqaro-shell.desktop"

def test_shell_parses():
    ast.parse(SHELL.read_text(encoding="utf-8"))

def test_orion_desktop_surfaces_exist():
    source = SHELL.read_text(encoding="utf-8")
    for feature in ("OQARO Orion Desktop", "ORION DESKTOP", "desktop_shortcut", "system_widgets",
                    "launcher_panel", "Quick Settings", "refresh_metrics", "Control Centre",
                    "oqaro-wallpaper.svg", "power_menu", "app_grid", "set_category", "install_keyboard_shortcuts", "on_key_pressed", "launch_app"):
        assert feature in source

def test_shell_wrapper_is_installed():
    assert SHELL_WRAPPER.is_file()
    assert "/usr/local/lib/oqaro/shell.py" in SHELL_WRAPPER.read_text(encoding="utf-8")

def test_shell_library_is_installed():
    assert SHELL_LIBRARY.is_file()

def test_shell_autostarts():
    assert SHELL_AUTOSTART.is_file()
    content = SHELL_AUTOSTART.read_text(encoding="utf-8")
    assert "[Desktop Entry]" in content
    assert "Exec=/usr/local/bin/oqaro-shell" in content
    assert "Name=OQARO Shell" in content

def test_live_image_shell_matches_development_source():
    packaged = ROOT / "config/includes.chroot/usr/local/lib/oqaro/shell.py"
    assert packaged.read_text(encoding="utf-8") == SHELL.read_text(encoding="utf-8")


def test_shell_keyboard_shortcuts_are_defined():
    source = SHELL.read_text(encoding="utf-8")
    assert "Gdk.KEY_space" in source
    assert "Gdk.KEY_Escape" in source
    assert 'run(["konsole"])' in source


def test_launcher_search_covers_app_metadata():
    source = SHELL.read_text(encoding="utf-8")
    assert "_oqaro_command" in source
    assert "searchable = " in source
