from pathlib import Path
import ast

ROOT = Path(__file__).resolve().parents[1]
SHELL = ROOT / "apps/oqaro-shell/main.py"

def test_shell_parses():
    ast.parse(SHELL.read_text(encoding="utf-8"))

def test_shell_has_core_surfaces():
    source = SHELL.read_text(encoding="utf-8")
    for feature in ("OQARO OS", "Control Centre", "Applications", "dock", "power_menu", "update_clock"):
        assert feature in source

def test_shell_is_installed_and_autostarts():
    assert (ROOT / "config/includes.chroot/usr/local/bin/oqaro-shell").is_file()
    assert (ROOT / "config/includes.chroot/etc/skel/.config/autostart/oqaro-shell.desktop").is_file()
    assert (ROOT / "config/includes.chroot/usr/local/lib/oqaro/shell.py").is_file()
