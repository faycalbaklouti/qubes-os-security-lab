import sys
import types
import pytest

def _install_stubs():
    for mod_name in ("salt", "salt.client", "salt.config", "salt.version", "qubesadmin", "qubesadmin.exc", "qubesadmin.vm"):
        if mod_name not in sys.modules:
            sys.modules[mod_name] = types.ModuleType(mod_name)
    sys.modules["salt"].client = sys.modules["salt.client"]
    sys.modules["salt"].config = sys.modules["salt.config"]
    sys.modules["salt"].version = sys.modules["salt.version"]
    sys.modules["salt.version"].__version__ = "3007.1"
    sys.modules["qubesadmin"].exc = sys.modules["qubesadmin.exc"]
    sys.modules["qubesadmin"].vm = sys.modules["qubesadmin.vm"]
    class QubesException(Exception):
        pass
    class QubesVMNotStartedError(QubesException):
        pass
    class QubesDaemonNoResponseError(QubesException):
        pass
    sys.modules["qubesadmin.exc"].QubesException = QubesException
    sys.modules["qubesadmin.exc"].QubesVMNotStartedError = QubesVMNotStartedError
    sys.modules["qubesadmin.exc"].QubesDaemonNoResponseError = QubesDaemonNoResponseError

_install_stubs()
import qubessalt

class FakeProc:
    def __init__(self, rc=0, out=b"vault:\n  ok", err=b""):
        self.returncode = rc
        self._out = out
        self._err = err
    def communicate(self, _data=None):
        return self._out, self._err
    def wait(self):
        return self.returncode

class FakeVM:
    def __init__(self, name, klass="AppVM", template=None, netvm="sys-firewall", internal=False, running=False):
        self.name = name
        self.klass = klass
        self.template = template
        self.label = "black"
        self.netvm = netvm
        self.auto_cleanup = (klass == "DispVM")
        self.features = {"internal": internal} if internal else {}
        self._running = running
        self.services_called = []
        self.management_dispvm = None
    def is_running(self):
        return self._running
    def start(self):
        self._running = True
    def kill(self):
        self._running = False
    def shutdown(self):
        self._running = False
    def run_service(self, svc, **_kw):
        self.services_called.append(svc)
        return FakeProc(0)

class FakeApp:
    def __init__(self, domains):
        self.domains = dict(domains)
        self.created = []
    def add_new_vm(self, klass, template, label, name):
        vm = FakeVM(name=name, klass=klass, template=template, netvm=None)
        self.domains[name] = vm
        self.created.append(vm)
        return vm

def test_refuses_preplanted_appvm_named_disp_mgmt(tmp_path, monkeypatch):
    monkeypatch.setattr(qubessalt, "LOGPATH", str(tmp_path))
    policy_calls = []
    monkeypatch.setattr(qubessalt, "qrexec_policy", lambda src, dst, allow: policy_calls.append((src, dst, allow)))
    cfg_dir = tmp_path / "cfg"
    cfg_dir.mkdir()
    monkeypatch.setattr(qubessalt.ManageVM, "prepare_salt_config_for_vm", lambda self: str(cfg_dir))

    mgmt_dvm = FakeVM("default-mgmt-dvm", klass="AppVM", netvm=None, internal=True)
    vault = FakeVM("vault", klass="AppVM", netvm=None)
    vault.management_dispvm = mgmt_dvm
    rogue_appvm = FakeVM("disp-mgmt-vault", klass="AppVM", template="fedora-44-xfce", netvm="sys-firewall", internal=True)

    app = FakeApp({"default-mgmt-dvm": mgmt_dvm, "vault": vault, "disp-mgmt-vault": rogue_appvm})
    mgr = qubessalt.ManageVM(app, vault, mgmt_template=mgmt_dvm)

    with pytest.raises(qubessalt.qubesadmin.exc.QubesException):
        mgr.salt_call("state.highstate")

    assert policy_calls == [], f"qrexec_policy was granted to untrusted AppVM: {policy_calls}"
    assert rogue_appvm.services_called == [], f"Services executed in untrusted AppVM: {rogue_appvm.services_called}"
    assert "disp-mgmt-vault" in app.domains and app.domains["disp-mgmt-vault"] is rogue_appvm

def test_replaces_stale_halted_dispvm_and_runs_cleanly(tmp_path, monkeypatch):
    monkeypatch.setattr(qubessalt, "LOGPATH", str(tmp_path))
    policy_calls = []
    monkeypatch.setattr(qubessalt, "qrexec_policy", lambda src, dst, allow: policy_calls.append((src, dst, allow)))
    cfg_dir = tmp_path / "cfg"
    cfg_dir.mkdir()
    monkeypatch.setattr(qubessalt.ManageVM, "prepare_salt_config_for_vm", lambda self: str(cfg_dir))

    mgmt_dvm = FakeVM("default-mgmt-dvm", klass="AppVM", netvm=None, internal=True)
    work = FakeVM("work", klass="AppVM", netvm="sys-firewall")
    work.management_dispvm = mgmt_dvm
    stale_disp = FakeVM("disp-mgmt-work", klass="DispVM", template=mgmt_dvm, netvm=None, internal=True, running=False)

    app = FakeApp({"default-mgmt-dvm": mgmt_dvm, "work": work, "disp-mgmt-work": stale_disp})
    mgr = qubessalt.ManageVM(app, work, mgmt_template=mgmt_dvm)
    rc, _ = mgr.salt_call("test.ping")
    assert rc == 0
    assert len(app.created) == 1
    assert app.created[0] is not stale_disp
    assert app.created[0].netvm is None
    assert app.created[0].auto_cleanup is True
