#!/usr/bin/env python3
"""Unit tests for revised EXP-U17-01 qubessalt/__init__.py."""
import importlib.util
import pathlib
import sys
import types
import unittest.mock as mock

# Minimal qubesadmin / salt / yaml stubs matching real qubesadmin.exc hierarchy
qexc = types.ModuleType("qubesadmin.exc")
class QubesException(Exception):
    pass
class QubesValueError(QubesException, ValueError):
    pass
class QubesVMError(QubesException):
    pass
class QubesVMNotStartedError(QubesVMError):
    pass
class QubesVMNotFoundError(QubesException, KeyError):
    pass
class QubesDaemonCommunicationError(QubesException):
    pass
class QubesDaemonAccessError(QubesDaemonCommunicationError):
    pass
QubesDaemonNoResponseError = QubesDaemonAccessError

for cls_name, cls_obj in [
    ("QubesException", QubesException),
    ("QubesValueError", QubesValueError),
    ("QubesVMError", QubesVMError),
    ("QubesVMNotStartedError", QubesVMNotStartedError),
    ("QubesVMNotFoundError", QubesVMNotFoundError),
    ("QubesDaemonCommunicationError", QubesDaemonCommunicationError),
    ("QubesDaemonAccessError", QubesDaemonAccessError),
    ("QubesDaemonNoResponseError", QubesDaemonNoResponseError),
]:
    setattr(qexc, cls_name, cls_obj)

qadmin = types.ModuleType("qubesadmin")
qadmin.exc = qexc
qvm = types.ModuleType("qubesadmin.vm")
sys.modules["qubesadmin"] = qadmin
sys.modules["qubesadmin.exc"] = qexc
sys.modules["qubesadmin.vm"] = qvm

for mod in ["salt", "salt.client", "salt.config", "salt.version", "yaml"]:
    if mod not in sys.modules:
        sys.modules[mod] = types.ModuleType(mod)
sys.modules["salt.version"].__version__ = "3007.1"

repo = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/work/qubes-mgmt-salt")
spec = importlib.util.spec_from_file_location("qubessalt", repo / "qubessalt" / "__init__.py")
qubessalt = importlib.util.module_from_spec(spec)
import tempfile
spec.loader.exec_module(qubessalt)
qubessalt.LOGPATH = tempfile.mkdtemp(prefix='u17-f01-log-')


class FakeDomains(dict):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.clear_cache_calls = 0

    def clear_cache(self):
        self.clear_cache_calls += 1


class FakeDispVM:
    def __init__(self, name, fail_on_feature=False, fail_on_start=False):
        self.name = name
        self._fail_on_feature = fail_on_feature
        self._fail_on_start = fail_on_start
        self.started = False
        self.killed = False
        self.netvm = "sys-firewall"
        self.auto_cleanup = False
        self.features = self._Features(self)

    class _Features(dict):
        def __init__(self, vm):
            super().__init__()
            self._vm = vm

        def __setitem__(self, k, v):
            if self._vm._fail_on_feature and k == "gui":
                raise QubesException("simulated failure setting feature gui")
            super().__setitem__(k, v)

    def is_running(self):
        return self.started

    def start(self):
        if self._fail_on_start:
            raise QubesException("simulated OOM on start")
        self.started = True

    def kill(self):
        if not self.started:
            raise QubesVMNotStartedError(f"Domain is powered off: {self.name}")
        self.killed = True
        self.started = False

    def run_service(self, service, user=None, localcmd=None):
        proc = mock.MagicMock()
        proc.returncode = 0
        proc.communicate.return_value = (b"target:\n  True\n", b"")
        proc.wait.return_value = 0
        return proc


class FakeVM:
    def __init__(self, name, klass="AppVM"):
        self.name = name
        self.klass = klass
        self.label = "black"
        self.management_dispvm = None

    def is_running(self):
        return True


class FakeApp:
    def __init__(self, existing=None, add_hook=None):
        self.domains = FakeDomains(existing or {})
        self.add_hook = add_hook
        self.add_calls = []

    def add_new_vm(self, klass, template=None, label=None, name=None):
        self.add_calls.append(name)
        if self.add_hook:
            return self.add_hook(self, klass, template, label, name)
        vm = FakeDispVM(name)
        self.domains[name] = vm
        return vm


def run_salt(app, target_name):
    target = FakeVM(target_name)
    tpl = FakeVM("default-mgmt-dvm")
    target.management_dispvm = tpl
    mgr = qubessalt.ManageVM(app, target)
    with mock.patch.object(qubessalt, "qrexec_policy"), \
         mock.patch.object(mgr, "prepare_salt_config_for_vm", return_value="/tmp/fake_salt_cfg"), \
         mock.patch.object(qubessalt.shutil, "rmtree"):
        return mgr.salt_call("test.ping", return_output=True)


# Test 1: Pre-planted rogue AppVM at disp-mgmt-vault is NEVER reused
rogue = FakeVM("disp-mgmt-vault", klass="AppVM")
app1 = FakeApp(existing={"disp-mgmt-vault": rogue})
rc1, _ = run_salt(app1, "vault")
assert rc1 == 0
assert len(app1.add_calls) == 1
created1 = app1.add_calls[0]
assert created1 != "disp-mgmt-vault" and created1.startswith("disp-mgmt-vault-") and len(created1) <= 31
print(f"PASS 1 (rogue AppVM bypassed): {created1}")

# Test 2: Shared 21-char prefix gets distinct unique names <= 31 chars
app2 = FakeApp()
run_salt(app2, "whonix-workstation-18")
run_salt(app2, "whonix-workstation-18-dvm")
n2a, n2b = app2.add_calls
assert n2a != n2b and len(n2a) <= 31 and len(n2b) <= 31
print(f"PASS 2 (shared 21-char prefix distinct): {n2a} vs {n2b}")

# Test 3: R4.3.2 name collision (QubesValueError + name in domains) retries and succeeds
tokens3 = iter(["aaaaaaaa", "bbbbbbbb"])
def hook_r43_collision(app, klass, tpl, label, name):
    if name.endswith("aaaaaaaa"):
        app.domains[name] = FakeVM(name)
        raise QubesValueError(f"VM {name} already exists")
    vm = FakeDispVM(name)
    app.domains[name] = vm
    return vm
app3 = FakeApp(add_hook=hook_r43_collision)
with mock.patch.object(qubessalt.secrets, "token_hex", side_effect=lambda _: next(tokens3)):
    rc3, _ = run_salt(app3, "vault")
assert rc3 == 0 and len(app3.add_calls) == 2 and app3.domains.clear_cache_calls == 1
assert app3.add_calls[1].endswith("bbbbbbbb")
print(f"PASS 3 (R4.3.2 QubesValueError collision retried): {app3.add_calls}")

# Test 4: R4.4 main name collision (QubesException from QubesVMAlreadyExistsError + name in domains) retries and succeeds
tokens4 = iter(["11111111", "22222222"])
def hook_r44_collision(app, klass, tpl, label, name):
    if name.endswith("11111111"):
        app.domains[name] = FakeVM(name)
        raise QubesException(f"Qube already exists: {name}")
    vm = FakeDispVM(name)
    app.domains[name] = vm
    return vm
app4 = FakeApp(add_hook=hook_r44_collision)
with mock.patch.object(qubessalt.secrets, "token_hex", side_effect=lambda _: next(tokens4)):
    rc4, _ = run_salt(app4, "vault")
assert rc4 == 0 and len(app4.add_calls) == 2 and app4.domains.clear_cache_calls == 1
assert app4.add_calls[1].endswith("22222222")
print(f"PASS 4 (R4.4 QubesException collision retried): {app4.add_calls}")

# Test 5: Misconfigured management template (QubesValueError, name NOT in domains) propagates immediately on attempt 1
def hook_bad_tpl(app, klass, tpl, label, name):
    raise QubesValueError("template for disposable (fedora-44-xfce) needs to be an AppVM with template_for_dispvms=True")
app5 = FakeApp(add_hook=hook_bad_tpl)
try:
    run_salt(app5, "vault")
    raise AssertionError("expected QubesValueError")
except QubesValueError as e:
    assert "template_for_dispvms=True" in str(e)
assert len(app5.add_calls) == 1 and app5.domains.clear_cache_calls == 1
print("PASS 5 (misconfigured template QubesValueError propagated without retry)")

# Test 6: QubesDaemonNoResponseError propagates immediately without retry or clear_cache
def hook_daemon_err(app, klass, tpl, label, name):
    raise QubesDaemonNoResponseError("Got empty response from qubesd")
app6 = FakeApp(add_hook=hook_daemon_err)
try:
    run_salt(app6, "vault")
    raise AssertionError("expected QubesDaemonNoResponseError")
except QubesDaemonNoResponseError:
    pass
assert len(app6.add_calls) == 1 and app6.domains.clear_cache_calls == 0
print("PASS 6 (QubesDaemonNoResponseError propagated without retry)")

# Test 7: Failure while setting dispvm.features['gui'] cleans up unstarted DispVM (no leak)
def hook_fail_feature(app, klass, tpl, label, name):
    vm = FakeDispVM(name, fail_on_feature=True)
    app.domains[name] = vm
    return vm
app7 = FakeApp(add_hook=hook_fail_feature)
try:
    run_salt(app7, "vault")
    raise AssertionError("expected QubesException")
except QubesException as e:
    assert "feature gui" in str(e)
assert app7.add_calls[0] not in app7.domains
print(f"PASS 7 (pre-start feature failure cleaned up unstarted DispVM {app7.add_calls[0]})")

# Test 8: Failure during dispvm.start() cleans up unstarted DispVM (no leak)
def hook_fail_start(app, klass, tpl, label, name):
    vm = FakeDispVM(name, fail_on_start=True)
    app.domains[name] = vm
    return vm
app8 = FakeApp(add_hook=hook_fail_start)
try:
    run_salt(app8, "vault")
    raise AssertionError("expected QubesException")
except QubesException as e:
    assert "OOM on start" in str(e)
assert app8.add_calls[0] not in app8.domains
print(f"PASS 8 (dispvm.start() failure cleaned up unstarted DispVM {app8.add_calls[0]})")

print("F01_UNIT_ALL_8_PASS")
