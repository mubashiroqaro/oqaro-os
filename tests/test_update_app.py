from pathlib import Path
import ast
ROOT = Path(__file__).resolve().parents[1]

def test_update_app_syntax_and_safety():
    source = (ROOT / 'apps/oqaro-update/main.py').read_text()
    ast.parse(source)
    assert "['pkexec', '/usr/bin/apt-get', 'update']" in source
    assert "['pkexec', '/usr/bin/apt-get', 'upgrade', '-y']" in source
    assert 'confirm_install' in source
    assert 'Administrator authentication is required' in source

def test_update_app_installed_in_image():
    assert (ROOT / 'config/includes.chroot/usr/local/bin/oqaro-update').is_file()
    assert (ROOT / 'config/includes.chroot/usr/local/lib/oqaro/update.py').is_file()
    assert (ROOT / 'config/includes.chroot/usr/share/applications/oqaro-update.desktop').is_file()
    shell = (ROOT / 'apps/oqaro-shell/main.py').read_text()
    assert 'Software Update' in shell
