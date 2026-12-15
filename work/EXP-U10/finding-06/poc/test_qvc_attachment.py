import asyncio, os, sys, types, unittest
from unittest import mock

# Minimal qubes.* stubs matching tests/unit/test_core3ext.py so core3ext/qvc/__init__.py runs verbatim
qubes_mod = types.ModuleType("qubes")
dp_mod = types.ModuleType("qubes.device_protocol")
ext_mod = types.ModuleType("qubes.ext")
exc_mod = types.ModuleType("qubes.exc")
utils_mod = types.ModuleType("qubes.utils")

class QubesException(Exception): pass
class QubesValueError(QubesException): pass
class DeviceAlreadyAttached(QubesException): pass
exc_mod.QubesException = QubesException
exc_mod.QubesValueError = QubesValueError
exc_mod.DeviceAlreadyAttached = DeviceAlreadyAttached

class Port:
    def __init__(self, backend_domain, port_id, devclass="webcam"):
        self.backend_domain = backend_domain
        self.port_id = port_id
        self.devclass = devclass
    def __eq__(self, other):
        return isinstance(other, Port) and (self.backend_domain, self.port_id, self.devclass) == (other.backend_domain, other.port_id, other.devclass)
    def __repr__(self):
        return f"{self.backend_domain.name}:{self.port_id}"

class DeviceInterface:
    def __init__(self, code): self.code = code

class DeviceInfo:
    def __init__(self, port):
        self.port = port
        self.backend_domain = port.backend_domain
        self.port_id = port.port_id
        self.devclass = port.devclass
        self._parent = None
        self.data = {}
    @property
    def device_id(self): return f"{self.backend_domain.name}:{self.port_id}"

class UnknownDevice(DeviceInfo): pass

dp_mod.Port = Port
dp_mod.DeviceInterface = DeviceInterface
dp_mod.DeviceInfo = DeviceInfo
dp_mod.UnknownDevice = UnknownDevice

class Extension:
    def __init__(self):
        self.devices_cache = {}
def handler(*events, **kwargs):
    def dec(fn): return fn
    return dec
class ExtUtils:
    @staticmethod
    def device_list_change(ext, current, vm, path, cls): pass
    @staticmethod
    async def confirm_device_attachment(dev, assigns): return ""

ext_mod.Extension = Extension
ext_mod.handler = handler
ext_mod.utils = ExtUtils
utils_mod.sanitize_stderr_for_log = lambda b: (b.decode("ascii", "replace") if isinstance(b, bytes) else str(b))

qubes_mod.device_protocol = dp_mod
qubes_mod.ext = ext_mod
qubes_mod.exc = exc_mod
qubes_mod.utils = utils_mod
sys.modules["qubes"] = qubes_mod
sys.modules["qubes.device_protocol"] = dp_mod
sys.modules["qubes.ext"] = ext_mod
sys.modules["qubes.exc"] = exc_mod
sys.modules["qubes.utils"] = utils_mod

sys.path.insert(0, sys.argv[1])
import qvc

class FakeQDB:
    def __init__(self, d=None): self.d = dict(d or {})
    def read(self, k): return self.d.get(k)
    def write(self, k, v): self.d[k] = v.encode("ascii") if isinstance(v, str) else v
    def rm(self, k):
        if k.endswith("/"):
            for kk in [x for x in self.d if x.startswith(k)]: del self.d[kk]
        else:
            self.d.pop(k, None)
    def list(self, p): return [k for k in self.d if k.startswith(p)]
    def multiread(self, p): return {k: v for k, v in self.d.items() if k.startswith(p)}

class FakeFeatures(dict):
    def check_with_template(self, k, default=None): return self.get(k, default)

class FakeVM:
    def __init__(self, app, name, qid, qdb=None):
        self.app = app
        self.name = name
        self.qid = qid
        self.uuid = f"00000000-0000-0000-0000-{qid:012d}"
        self.untrusted_qdb = FakeQDB(qdb)
        self.qdb = FakeQDB()
        self.features = FakeFeatures({"supported-rpc.qvc.WebcamAttach": True})
        self.log = mock.Mock()
        self.service_calls = []
        self.devices = {"webcam": [], "usb": {}}
    def is_running(self): return True
    def watch_qdb_path(self, p): pass
    async def run_service_for_stdio(self, svc, user="root", input=b""):
        self.service_calls.append((svc, user, input))
        return (b"", b"")

class FakeDomains(dict):
    def __iter__(self): return iter(self.values())

class FakeApp:
    def __init__(self):
        self.vmm = types.SimpleNamespace(offline_mode=False)
        self.domains = FakeDomains()

async def run_tests():
    app = FakeApp()
    dom0 = FakeVM(app, "dom0", 0)
    sys_usb = FakeVM(app, "sys-usb", 1, {
        "/webcam-devices/dev-video0/connected-to": b"",
        "/webcam-devices/dev-video0/formats/0": b"1280x720x30",
    })
    work = FakeVM(app, "work", 2)
    vault = FakeVM(app, "vault", 3)
    untrusted = FakeVM(app, "untrusted", 4)
    for v in (dom0, sys_usb, work, vault, untrusted):
        app.domains[v.name] = v

    ext = qvc.WebcamDeviceExtension()
    for v in app.domains:
        ext.on_domain_init_load(v, "domain-load")
    sys_usb.devices["webcam"] = list(ext.on_device_list_webcam(sys_usb, None))

    # Scenario 1: Compromised ordinary AppVM "untrusted" writes fake webcam connected-to "vault" in its own QubesDB!
    untrusted.untrusted_qdb.d["/webcam-devices/dev-video0/connected-to"] = b"vault"
    untrusted.devices["webcam"] = list(ext.on_device_list_webcam(untrusted, None))
    spoofed_on_vault = list(ext.on_device_list_attached(vault, "device-list-attached:webcam"))
    print(f"[F06-SPOOF] untrusted forged connected-to=vault -> dom0 reports attached to vault: {len(spoofed_on_vault)}")

    # Scenario 2: User legitimately attaches sys-usb:dev-video0 to work in dom0;
    # compromised sys-usb clears its own /connected-to="" to hide the active stream and block detach!
    dev = sys_usb.devices["webcam"][0]
    with mock.patch.object(qvc, "allow_qrexec_call", side_effect=lambda *a: mock.MagicMock(__enter__=lambda s: None, __exit__=lambda *x: None)):
        await ext.on_device_pre_attach_webcam(work, "device-pre-attach:webcam", dev, {})
    # Compromised sys-usb lies in QubesDB: claims connected-to is empty!
    sys_usb.untrusted_qdb.d["/webcam-devices/dev-video0/connected-to"] = b""
    visible_on_work = list(ext.on_device_list_attached(work, "device-list-attached:webcam"))
    print(f"[F06-HIDE] after sys-usb clears QubesDB connected-to, dom0 sees attached on work: {len(visible_on_work)}")
    try:
        await ext.on_device_detach_webcam(work, "device-pre-detach:webcam", dev.port)
        detach_ok = True
    except Exception as e:
        detach_ok = False
        print(f"[F06-DETACH] detach failed with: {e}")
    # Regression: re-attach then verify domain-shutdown clears dom0 record
    with mock.patch.object(qvc, "allow_qrexec_call", side_effect=lambda *a: mock.MagicMock(__enter__=lambda s: None, __exit__=lambda *x: None)):
        await ext.on_device_pre_attach_webcam(work, "device-pre-attach:webcam", dev, {})
    work.fire_event = lambda *a, **kw: None
    await ext.on_domain_shutdown(work, "domain-shutdown")
    after_shutdown = list(ext.on_device_list_attached(work, "device-list-attached:webcam"))
    print(f"[F06-SHUTDOWN-REG] attached_after_work_shutdown={len(after_shutdown)}")
    print(f"[F06-SUMMARY] spoofed_on_vault={len(spoofed_on_vault)} visible_on_work={len(visible_on_work)} detach_ok={detach_ok} work_calls={work.service_calls}")

asyncio.run(run_tests())
