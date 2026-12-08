from pathlib import Path
import ast, unittest
ROOT=Path(__file__).resolve().parents[1]
class InfrastructureTests(unittest.TestCase):
 def test_infrastructure_sources_parse(self):
  for p in (ROOT/'apps/oqaro-infrastructure').glob('*.py'):
   ast.parse(p.read_text(), filename=str(p))
 def test_opm_uses_apt_trusted_backend_without_shell(self):
  s=(ROOT/'apps/oqaro-infrastructure/opm.py').read_text()
  self.assertIn('apt-get',s); self.assertIn('pkexec',s)
  self.assertNotIn('shell=True',s)
 def test_vm_manager_uses_libvirt_and_explicit_lifecycle(self):
  s=(ROOT/'apps/oqaro-infrastructure/vm.py').read_text()
  for token in ('virsh','qemu:///system','start','shutdown','destroy','dominfo'):
   self.assertIn(token,s)
 def test_health_probe_is_read_only(self):
  s=(ROOT/'apps/oqaro-infrastructure/health.py').read_text()
  self.assertIn('aa-status',s); self.assertIn('ufw',s)
  self.assertNotIn('subprocess.run(command, shell=True',s)
if __name__=='__main__': unittest.main()
