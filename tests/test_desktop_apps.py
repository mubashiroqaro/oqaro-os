from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
def test_explorer_features_and_safe_user_operations():
    src=(ROOT/'apps/oqaro-explorer/main.py').read_text()
    for feature in ('Search this folder','toggle_hidden','new_folder','xdg-open','self.current.parent'):
        assert feature in src
    assert 'pkexec' not in src and 'sudo' not in src

def test_notification_scope_is_accurately_documented():
    src=(ROOT/'apps/oqaro-notifications/main.py').read_text()
    docs=(ROOT/'docs/DESKTOP-APPS.md').read_text()
    assert 'notifications.json' in src
    assert 'does not yet subscribe to the desktop notification D-Bus interface' in docs

def test_desktop_entries_and_packaged_apps_exist():
    for name in ('oqaro-explorer','oqaro-notifications'):
        assert (ROOT/f'config/includes.chroot/usr/local/bin/{name}').is_file()
        assert (ROOT/f'config/includes.chroot/usr/share/applications/{name}.desktop').is_file()
        assert (ROOT/f'config/includes.chroot/usr/local/lib/oqaro/{name.split("oqaro-")[1]}.py').is_file()
