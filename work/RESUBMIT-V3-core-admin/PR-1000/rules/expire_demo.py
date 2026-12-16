
import os, sys, time, unittest.mock as mock
sys.path.insert(0, '.')
import qubes.firewall
from qubes.tests.firewall import TestVM
SKIP = sys.argv[1] == 'skip'
if SKIP:
    orig = qubes.firewall.Firewall.save
    def save(self):
        if self.rules == qubes.firewall.Firewall(self.vm).rules:
            return
        orig(self)
    qubes.firewall.Firewall.save = save
vm = TestVM(); vm.app.vmm.offline_mode = True
path = os.path.join(vm.dir_path, vm.firewall_conf)
if os.path.exists(path): os.unlink(path)
fw = qubes.firewall.Firewall(vm)
fw.rules = [qubes.firewall.Rule(None, action="accept", proto="tcp", expire=int(time.time()) + 2),
            qubes.firewall.Rule(None, action="drop")]
fw.save()
time.sleep(3)
vm.fire_event = mock.Mock()
fw._expire_rules()
xml = open(path).read()
print(('skip-in-save' if SKIP else 'stock'), 'expired rule still in firewall.xml:', 'expire' in xml,
      '| firewall-changed fired:', vm.fire_event.called)
os.unlink(path)
