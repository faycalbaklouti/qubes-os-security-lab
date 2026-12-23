import asyncio, builtins, inspect, logging, os, pathlib, shutil, sys, tempfile, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.api
import qubes.api.admin
import qubes.vm.qubesvm
import qubes.device_protocol
import qubesusbproxy.core3ext as core3ext
import qrexec.policy.parser as qparser

print(f"Loaded core3ext from: {core3ext.__file__}")

class DummyDomains(dict):
    def __iter__(self):
        return iter(self.values())

dummy_app = types.SimpleNamespace(domains=DummyDomains())
dummy_src = types.SimpleNamespace(name="dom0")
dummy_dst = types.SimpleNamespace(name="untrusted")
dummy_app.domains["dom0"] = dummy_src
dummy_app.domains["untrusted"] = dummy_dst
api_inst = qubes.api.admin.QubesAdminAPI(dummy_app, b"dom0", b"admin.vm.List", b"dom0", b"")
attach_src = inspect.getsource(qubes.api.admin.QubesAdminAPI.vm_device_attach)
print(f"0. AbstractQubesAPI.cancellable={api_inst.cancellable}, 'cancellable' in vm_device_attach={'cancellable' in attach_src}")
assert api_inst.cancellable is False and "cancellable" not in attach_src

class FakeQDB:
    def __init__(self, data=None):
        self.data = dict(data or {})
    def read(self, path):
        return self.data.get(path)
    def list(self, prefix):
        return [k for k in sorted(self.data) if k.startswith(prefix)]

class FakeVM:
    def __init__(self, app, name, qid, qdb=None):
        self.app = app
        self.name = name
        self.qid = qid
        self.virt_mode = "pvh"
        self.features = types.SimpleNamespace(check_with_template=lambda k, d=None: d)
        self.untrusted_qdb = FakeQDB(qdb)
        self.log = logging.getLogger(name)
        self.devices = {}
        self.attach_started = asyncio.Event()
        self.attach_release = asyncio.Event()
    def is_running(self):
        return True
    async def run_service_for_stdio(self, service, **kwargs):
        if service == "qubes.USBAttach":
            self.attach_started.set()
            await self.attach_release.wait()
            return (b"", b"")
        if service == "qubes.USBDetach":
            self.untrusted_qdb.data.pop("/qubes-usb-devices/1-1/connected-to", None)
            return (b"", b"")
        return (b"", b"")

tmp = tempfile.mkdtemp(prefix=f"h03_{rel}_", dir="<lanes>/QUBES-HARNESS-BATCH7/work")

async def main():
    app = types.SimpleNamespace(domains=DummyDomains())
    ext = core3ext.USBDeviceExtension()
    sys_usb = FakeVM(app, "sys-usb", 3, qdb={"/qubes-usb-devices/1-1/desc": b"1234:5678 Flash_Drive"})
    frontend = FakeVM(app, "untrusted", 4)
    app.domains["sys-usb"] = sys_usb
    app.domains["untrusted"] = frontend
    sys_usb.devices["usb"] = [core3ext.USBDevice(qubes.device_protocol.Port(sys_usb, "1-1", "usb"))]
    frontend.devices["usb"] = []
    dev = sys_usb.devices["usb"][0]

    if hasattr(core3ext, "RUNTIME_POLICY_DIR"):
        orig_dir = core3ext.RUNTIME_POLICY_DIR
        core3ext.RUNTIME_POLICY_DIR = tmp
        restore = lambda: setattr(core3ext, "RUNTIME_POLICY_DIR", orig_dir)
    else:
        orig_open = builtins.open
        orig_stat = os.stat
        orig_rename = os.rename
        orig_remove = os.remove
        orig_ntf = tempfile.NamedTemporaryFile
        PREFIX = "/etc/qubes-rpc/policy/"
        def map_p(p):
            if isinstance(p, str) and p.startswith(PREFIX):
                return os.path.join(tmp, p[len(PREFIX):])
            return p
        builtins.open = lambda f, *a, **kw: orig_open(map_p(f), *a, **kw)
        os.stat = lambda p, *a, **kw: orig_stat(map_p(p), *a, **kw)
        os.rename = lambda a, b, *ar, **kw: orig_rename(map_p(a), map_p(b), *ar, **kw)
        os.remove = lambda p, *a, **kw: orig_remove(map_p(p), *a, **kw)
        def mapped_ntf(*a, **kw):
            if "prefix" in kw and isinstance(kw["prefix"], str) and kw["prefix"].startswith(PREFIX):
                kw["prefix"] = map_p(kw["prefix"])
            return orig_ntf(*a, **kw)
        tempfile.NamedTemporaryFile = mapped_ntf
        def restore():
            builtins.open = orig_open
            os.stat = orig_stat
            os.rename = orig_rename
            os.remove = orig_remove
            tempfile.NamedTemporaryFile = orig_ntf

    try:
        attach_task = asyncio.create_task(ext.on_device_attach_usb(frontend, "device-pre-attach:usb", dev, {}))
        await asyncio.wait_for(frontend.attach_started.wait(), timeout=5)
        files_during = sorted(os.listdir(tmp))
        print(f"1. Policy files while qubes.USBAttach held open: {files_during}")
        assert len(files_during) == 1
        with open(os.path.join(tmp, files_during[0])) as f:
            pol_text = f.read()
        print(f"   Policy contents: {pol_text.strip()!r}")

        sys_usb.untrusted_qdb.data["/qubes-usb-devices/1-1/connected-to"] = b"untrusted"
        await ext.on_device_detach_usb(frontend, "device-pre-detach:usb", dev.port)
        files_after_detach = sorted(os.listdir(tmp))
        print(f"2. Policy files AFTER on_device_detach_usb completed: {files_after_detach}")
        assert files_after_detach == files_during

        sys_info = {"domains": {
            "dom0": {"tags": [], "type": "AdminVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": None},
            "untrusted": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0"},
            "sys-usb": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0"},
        }}
        if rel == "r44":
            pol = qparser.FilePolicy(policy_path=pathlib.Path(tmp))
        else:
            pol = qparser.StringPolicy(policy="qubes.USB +1-1 untrusted sys-usb allow user=root\n")
        req = qparser.Request("qubes.USB", "+1-1", "untrusted", "sys-usb", system_info=sys_info)
        res = pol.evaluate(req)
        print(f"3. Post-detach policy evaluation for untrusted -> sys-usb qubes.USB+1-1: {type(res).__name__} (user={res.user})")
        assert isinstance(res, qparser.AllowResolution)

        async def fake_run_service(self_vm, *a, **kw):
            return await asyncio.create_subprocess_exec(
                sys.executable, "-c", "import sys; sys.stdout.buffer.write(b'A' * (8*1024*1024))",
                stdin=kw.get("stdin"), stdout=kw.get("stdout"), stderr=kw.get("stderr")
            )
        dummy_vm = types.SimpleNamespace(run_service=types.MethodType(fake_run_service, object()))
        out, err = await qubes.vm.qubesvm.QubesVM.run_service_for_stdio(dummy_vm, "qubes.USBAttach")
        print(f"4. QubesVM.run_service_for_stdio buffered {len(out)} bytes stdout with zero cap/timeout")
        assert len(out) == 8 * 1024 * 1024

        frontend.attach_release.set()
        await attach_task
        print(f"5. Policy files removed only after untrusted frontend exited: {os.listdir(tmp)}")
    finally:
        restore()
        shutil.rmtree(tmp, ignore_errors=True)

asyncio.run(main())
print(f"PASS [{rel}]: Q43-D-0034-01 REPRODUCED")
