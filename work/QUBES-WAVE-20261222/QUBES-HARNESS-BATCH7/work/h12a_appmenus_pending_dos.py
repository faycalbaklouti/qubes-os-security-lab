import asyncio, inspect, logging, sys, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.ext.admin
import qubes.vm.adminvm
import qubes.vm.qubesvm
import qubesappmenusext

print(f"Loaded qubesappmenusext from: {qubesappmenusext.__file__}")
prohibited = getattr(qubes.ext.admin, "PROHIBITED_FEATURES", [])
print(f"1. PROHIBITED_FEATURES={prohibited} ('menu-update-pending-for' in list: {'menu-update-pending-for' in prohibited})")
assert "menu-update-pending-for" not in prohibited

class FakeFeatures(dict):
    def check_with_template(self, k, default=None):
        return self.get(k, default)

class FakeVM:
    def __init__(self, app, name, guivm=None, running=True):
        self.app = app
        self.name = name
        self.klass = "AppVM"
        self.guivm = guivm
        self._running = running
        self.features = FakeFeatures()
        self.log = logging.getLogger(name)
        self.rpc_calls = []
    def is_running(self):
        return self._running
    async def run_service_for_stdio(self, service, **kw):
        self.rpc_calls.append(service)
        return (b"", b"")

async def main():
    app = types.SimpleNamespace(domains={})
    dom0 = qubes.vm.adminvm.AdminVM.__new__(qubes.vm.adminvm.AdminVM)
    dom0.app = app
    dom0.log = logging.getLogger("dom0")
    dom0.rpc_calls = []
    dom0.is_running = lambda: True
    async def dom0_rpc(service, **kw):
        dom0.rpc_calls.append(service)
        return (b"", b"")
    dom0.run_service_for_stdio = dom0_rpc

    sys_gui_a = FakeVM(app, "sys-gui-a", guivm=dom0, running=True)
    sys_gui_b = FakeVM(app, "sys-gui-b", guivm=dom0, running=False)
    vault = FakeVM(app, "vault", guivm=dom0, running=True)
    secret_b = FakeVM(app, "secret-b", guivm=sys_gui_b, running=False)
    victim = FakeVM(app, "victim-vm", guivm=sys_gui_a, running=True)
    for v in (dom0, sys_gui_a, sys_gui_b, vault, secret_b, victim):
        app.domains[v.name] = v

    ext = qubesappmenusext.AppmenusExtension()

    victim.features["menu-update-pending-for"] = "dom0"
    try:
        await ext.on_domain_start(victim, "domain-start")
        raise AssertionError("Expected AttributeError")
    except AttributeError as exc:
        print(f"2. on_domain_start with menu-update-pending-for='dom0' raised AttributeError: {exc}")
        print(f"3. Feature persisted after crash (persistent boot-kill DoS): {victim.features.get('menu-update-pending-for')!r}")
        assert victim.features.get("menu-update-pending-for") == "dom0"

    start_src = inspect.getsource(qubes.vm.qubesvm.QubesVM.start)
    has_kill = "domain-start-failed" in start_src and ("self.kill(" in start_src or "self.force_shutdown(" in start_src)
    print(f"4. QubesVM.start catches domain-start exceptions and kills VM: {has_kill}")
    assert has_kill

    sys_gui_a.features["menu-update-pending-for"] = "vault secret-b"
    await ext.on_domain_start(sys_gui_a, "domain-start")
    print(f"5. Cross-GuiVM trigger CONFIRMED: dom0 rpc_calls={dom0.rpc_calls}, stopped sys-gui-b menu-update-pending-for={sys_gui_b.features.get('menu-update-pending-for')!r}")
    assert dom0.rpc_calls == ["qubes.UpdateAppMenusFor+vault"]
    assert sys_gui_b.features.get("menu-update-pending-for") == "secret-b"

asyncio.run(main())
print(f"PASS [{rel}]: Q44-G-0163-03 REPRODUCED")
