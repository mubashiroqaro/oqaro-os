from pathlib import Path
import ast

ROOT = Path(__file__).resolve().parents[1]

def test_new_apps_parse():
    for app in ("oqaro-workspaces", "oqaro-diagnostics"):
        ast.parse((ROOT / "apps" / app / "main.py").read_text())

def test_workspaces_are_bounded_and_use_kwin():
    source = (ROOT / "apps/oqaro-workspaces/main.py").read_text()
    assert "max(1, min(16" in source
    assert "org.kde.KWin" in source
    assert "setCurrentDesktop" in source
    assert "setNumberOfDesktops" in source

def test_diagnostics_are_read_only():
    source = (ROOT / "apps/oqaro-diagnostics/main.py").read_text()
    assert "System Diagnostics" in source
    assert "free -h" in source and "df -h /" in source
    assert "pkexec" not in source

def test_launchers_and_staging_exist():
    for name in ("oqaro-workspaces", "oqaro-diagnostics"):
        assert (ROOT / f"config/includes.chroot/usr/local/bin/{name}").is_file()
        assert (ROOT / f"config/includes.chroot/usr/share/applications/{name}.desktop").is_file()
    staging = (ROOT / "scripts/install-oqaro-apps.sh").read_text()
    assert "oqaro-workspaces/main.py" in staging
    assert "oqaro-diagnostics/main.py" in staging

def test_shell_exposes_new_apps():
    source = (ROOT / "apps/oqaro-shell/main.py").read_text()
    assert '"System Diagnostics"' in source
    assert '"Workspaces"' in source
