from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
def test_session_tools_exist():
    assert (ROOT/"apps/oqaro-session/lock.py").is_file()
    assert (ROOT/"apps/oqaro-session/desktops.py").is_file()
def test_recovery_is_not_unattended():
    s=(ROOT/"apps/oqaro-recovery/main.py").read_text()
    assert "pkexec" in s and "--create" in s
    assert "restore" in s.lower()
def test_desktop_launchers_registered():
    s=(ROOT/"apps/oqaro-shell/main.py").read_text()
    for name in ("Recovery","Virtual Desktops","Lock Screen","System Diagnostics","Workspaces"): assert name in s
def test_package_dependencies():
    s=(ROOT/"config/package-lists/oqaro-desktop.list.chroot").read_text()
    assert "timeshift" in s and "qdbus-qt6" in s
