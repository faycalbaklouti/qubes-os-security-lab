import asyncio, sys, types, pathlib, grp, logging, unittest.mock as mock

for rel in ["r44", "r43"]:
    print(f"=== [{rel}] Testing unmodified CoreFeatures + AppmenusExtension.on_template_postinstall ===")
    for k in list(sys.modules):
        if k == "qubes" or k.startswith("qubes.") or k == "qubesappmenusext" or k.startswith("qubesappmenusext."):
            del sys.modules[k]
    sys.path.insert(0, f"<lanes>/qubeswave/trees/{rel}/qubes-desktop-linux-common")
    sys.path.insert(0, f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin")
    fake_qubes = types.ModuleType("qubes")
    fake_qubes.__path__ = [f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin/qubes"]
    fake_qubes.ext = types.ModuleType("qubes.ext")
    fake_qubes.ext.__path__ = [f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin/qubes/ext"]
    class BaseExt:
        def __init__(self):
            self.log = logging.getLogger("test")
    def handler(*events, **kw):
        def dec(fn):
            fn._events = events
            return fn
        return dec
    fake_qubes.ext.Extension = BaseExt
    fake_qubes.ext.handler = handler
    fake_qubes.utils = types.ModuleType("qubes.utils")
    fake_qubes.utils.sanitize_stderr_for_log = lambda b: repr(b)
    fake_qubes.vm = types.ModuleType("qubes.vm")
    fake_qubes.vm.qubesvm = types.ModuleType("qubes.vm.qubesvm")
    fake_qubes.vm.qubesvm.QubesVM = type("QubesVM", (), {})
    fake_qubes.vm.templatevm = types.ModuleType("qubes.vm.templatevm")
    fake_qubes.vm.templatevm.TemplateVM = type("TemplateVM", (), {})
    fake_qubes.vm.standalonevm = types.ModuleType("qubes.vm.standalonevm")
    fake_qubes.vm.standalonevm.StandaloneVM = type("StandaloneVM", (), {})
    fake_qubes.vm.dispvm = types.ModuleType("qubes.vm.dispvm")
    fake_qubes.vm.dispvm.DispVM = type("DispVM", (), {})
    fake_qubes.exc = types.ModuleType("qubes.exc")
    fake_qubes.exc.QubesValueError = ValueError
    fake_qubes.exc.QubesVMNotFoundError = KeyError
    for n, m in [
        ("qubes", fake_qubes), ("qubes.ext", fake_qubes.ext), ("qubes.utils", fake_qubes.utils),
        ("qubes.vm", fake_qubes.vm), ("qubes.vm.qubesvm", fake_qubes.vm.qubesvm),
        ("qubes.vm.templatevm", fake_qubes.vm.templatevm),
        ("qubes.vm.standalonevm", fake_qubes.vm.standalonevm),
        ("qubes.vm.dispvm", fake_qubes.vm.dispvm), ("qubes.exc", fake_qubes.exc),
    ]:
        sys.modules[n] = m

    import qubesappmenusext
    import qubes.ext.core_features as core_features
    appmenus_ext = qubesappmenusext.AppmenusExtension()
    cf_ext = core_features.CoreFeatures()

    for guivm_label, guivm_obj in [("None (headless)", None), ("sys-gui (isolated GuiVM)", types.SimpleNamespace(name="sys-gui", klass="AppVM"))]:
        events_fired = []
        subproc_calls = []
        class FakeVM:
            def __init__(self, name, guivm):
                self.name = name
                self.guivm = guivm
                self.features = {}
                self.log = logging.getLogger("vm")
                self.app = types.SimpleNamespace(vmm=types.SimpleNamespace(offline_mode=False))
            async def fire_event_async(self, event, **kw):
                events_fired.append(event)
                if event == "template-postinstall":
                    await appmenus_ext.on_template_postinstall(self, event)
        vm = FakeVM("untrusted-standalone", guivm_obj)
        class FakeProc:
            returncode = 0
            async def wait(self):
                return 0
        async def fake_exec(*args, **kwargs):
            subproc_calls.append((args, kwargs))
            return FakeProc()
        fake_grp = types.SimpleNamespace(gr_mem=["dom0user"])
        with mock.patch("grp.getgrnam", return_value=fake_grp), mock.patch("asyncio.create_subprocess_exec", side_effect=fake_exec):
            asyncio.run(cf_ext.qubes_features_request(vm, "features-request", untrusted_features={"qrexec": "1"}))
        print(f"  guivm={guivm_label}: events_fired={events_fired} dom0_subproc_calls={subproc_calls}")
    sys.path.pop(0); sys.path.pop(0)
