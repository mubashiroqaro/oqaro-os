from pathlib import Path
import ast, unittest
ROOT=Path(__file__).resolve().parents[1]
class SystemIntegrationTests(unittest.TestCase):
 def test_notification_service_exports_freedesktop_methods(self):
  src=(ROOT/'apps/oqaro-notifications/daemon.py').read_text()
  for token in ['org.freedesktop.Notifications','GetCapabilities','GetServerInformation','Notify','CloseNotification','NotificationClosed']:
   self.assertIn(token,src)
 def test_do_not_disturb_persists_and_suppresses_history(self):
  src=(ROOT/'apps/oqaro-notifications/daemon.py').read_text()
  self.assertIn("get('do_not_disturb', False)",src)
  self.assertIn('if not self.focus_enabled()',src)
 def test_store_uses_curated_packages_and_privilege_prompt(self):
  src=(ROOT/'apps/oqaro-store/main.py').read_text()
  ast.parse(src)
  self.assertIn('CATALOG=',src); self.assertIn("['pkexec','apt-get','install','-y',pkg]",src)
  self.assertIn('dialog.choose.begin',src)
 def test_dbus_activation_and_desktop_entries_exist(self):
  self.assertTrue((ROOT/'config/includes.chroot/usr/share/dbus-1/services/com.oqaro.NotificationService.service').is_file())
  self.assertTrue((ROOT/'config/includes.chroot/usr/share/applications/oqaro-store.desktop').is_file())
 def test_release_version(self):
  self.assertIn('1.3.0-cloud-preview', (ROOT/'oqaro-os.toml').read_text())
if __name__=='__main__': unittest.main()
