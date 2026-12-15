import collections
import collections.abc
import sys
import types
import unittest.mock as mock

if not hasattr(collections, "Mapping"):
    collections.Mapping = collections.abc.Mapping

sys.path.insert(0, "/srv/qubes-lab/runs/completion-20261212/EXP-U17/src/qubes-mgmt-salt-base/_utils")
sys.path.insert(0, "/srv/qubes-lab/runs/completion-20261212/EXP-U17/src/qubes-mgmt-salt-base/_modules")
sys.path.insert(0, "/srv/qubes-lab/runs/completion-20261212/EXP-U17/src/qubes-mgmt-salt-dom0-qvm/_modules")

for m in ("salt", "salt.utils", "salt.exceptions", "qubesadmin", "qubesadmin.exc", "qubesadmin.device_protocol", "qubesadmin.firewall", "qubesadmin.vm"):
    if m not in sys.modules:
        sys.modules[m] = types.ModuleType(m)
sys.modules["salt"].utils = sys.modules["salt.utils"]
sys.modules["salt"].exceptions = sys.modules["salt.exceptions"]

class SaltInvocationError(Exception):
    def __init__(self, message=""):
        super().__init__(message)
        self.message = message
class CommandExecutionError(Exception):
    pass
sys.modules["salt.exceptions"].SaltInvocationError = SaltInvocationError
sys.modules["salt.exceptions"].CommandExecutionError = CommandExecutionError

class QubesException(Exception):
    pass
class DeviceAlreadyAssigned(QubesException):
    pass
sys.modules["qubesadmin"].exc = sys.modules["qubesadmin.exc"]
sys.modules["qubesadmin"].device_protocol = sys.modules["qubesadmin.device_protocol"]
sys.modules["qubesadmin"].firewall = sys.modules["qubesadmin.firewall"]
sys.modules["qubesadmin"].vm = sys.modules["qubesadmin.vm"]
sys.modules["qubesadmin.exc"].QubesException = QubesException
sys.modules["qubesadmin.exc"].DeviceAlreadyAssigned = DeviceAlreadyAssigned
sys.modules["qubesadmin.vm"].POWER_STATES = ["Running", "Halted", "Paused", "Transient"]

class FakeAssignment:
    def __init__(self, backend_domain, port_id, devclass="pci", mode="required", options=None):
        self.backend_domain = backend_domain if hasattr(backend_domain, "name") else types.SimpleNamespace(name=str(backend_domain))
        self.port_id = port_id
        self.devclass = devclass
        self.mode = mode
        self.options = dict(options or {})
    @classmethod
    def new(cls, backend_domain, port_id, devclass, mode="required", options=None):
        return cls(backend_domain, port_id, devclass=devclass, mode=mode, options=options)

sys.modules["qubesadmin.device_protocol"].DeviceAssignment = FakeAssignment

class FakeDeviceCollection:
    def __init__(self, initial=None):
        self.assigned = list(initial or [])
    def get_assigned_devices(self, required_only=False):
        return list(self.assigned)
    def assign(self, a):
        self.assigned.append(a)
    def unassign(self, a):
        self.assigned = [x for x in self.assigned if not (x.port_id == a.port_id and x.backend_domain.name == a.backend_domain.name)]

class FakeVM:
    def __init__(self, name):
        self.name = name
        self.default_dispvm = "whonix-ws-dvm"
        self.netvm = "sys-firewall"
        self._defaults = set()
        self.devices = {"pci": FakeDeviceCollection()}
        self.app = None
    def property_is_default(self, prop):
        return prop in self._defaults

import ext_module_qvm

def _setup_env(test_mode: bool):
    dom0 = FakeVM("dom0")
    qube = FakeVM("my-new-qube")
    app = types.SimpleNamespace(domains={"dom0": dom0, "my-new-qube": qube})
    dom0.app = app
    qube.app = app
    sys.modules["qubesadmin"].Qubes = lambda: app
    ext_module_qvm.__opts__ = {"test": test_mode}
    ext_module_qvm.__salt__ = {}
    if hasattr(ext_module_qvm.module_utils, "__opts__"):
        ext_module_qvm.module_utils.__opts__ = ext_module_qvm.__opts__
    return qube

def test_prefs_does_not_mutate_vm_in_test_mode():
    fake_grp = types.SimpleNamespace(gr_mem=["user"])
    with mock.patch("grp.getgrnam", return_value=fake_grp):
        qube = _setup_env(test_mode=True)
        st = ext_module_qvm.prefs("my-new-qube", default_dispvm="", netvm="sys-whonix")
        assert qube.default_dispvm == "whonix-ws-dvm", f"prefs() mutated default_dispvm in test mode: {qube.default_dispvm!r}"
        assert qube.netvm == "sys-firewall", f"prefs() mutated netvm in test mode: {qube.netvm!r}"
        assert st.result is None
        assert "default_dispvm" in st.changes["qvm.create"]

        qube_live = _setup_env(test_mode=False)
        st_live = ext_module_qvm.prefs("my-new-qube", default_dispvm="")
        assert qube_live.default_dispvm is None
        assert st_live.result is True

def test_devices_does_not_mutate_assignments_in_test_mode():
    fake_grp = types.SimpleNamespace(gr_mem=["user"])
    with mock.patch("grp.getgrnam", return_value=fake_grp):
        qube = _setup_env(test_mode=True)
        st = ext_module_qvm.devices("my-new-qube", attach=[{"pci:dom0:00_02.0": [{"permissive": True}]}])
        assert qube.devices["pci"].assigned == [], f"devices() attached PCI device in test mode: {qube.devices['pci'].assigned}"
        assert st.result is None
        assert "pci:dom0:00_02.0" in st.changes["qvm.devices"]

        qube_live = _setup_env(test_mode=False)
        st_live = ext_module_qvm.devices("my-new-qube", attach=[{"pci:dom0:00_02.0": [{"permissive": True}]}])
        assert len(qube_live.devices["pci"].assigned) == 1
        assert st_live.result is True
