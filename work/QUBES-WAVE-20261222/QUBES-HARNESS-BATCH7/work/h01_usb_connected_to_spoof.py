import asyncio, logging, sys, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.exc
import qubes.utils
import qubes.devices
import qubes.device_protocol
import qubes.ext.utils
import qubesusbproxy.core3ext as core3ext

qubes.utils.get_entry_point_one = lambda group, name: core3ext.USBDevice
print(f"Loaded core3ext from: {core3ext.__file__}")

class FakeQDB:
    def __init__(self, data=None):
        self.data = dict(data or {})
    def read(self, path):
        return self.data.get(path)
    def list(self, prefix):
        return [k for k in sorted(self.data) if k.startswith(prefix)]

class FakeVM:
    def __init__(self, app, name, qid, klass="AppVM", running=True, qdb=None):
        self.app = app
        self.name = name
        self.qid = qid
        self.klass = klass
        self._running = running
        self.untrusted_qdb = FakeQDB(qdb)
        self.log = logging.getLogger(f"vm.{name}")
        self.watched = []
        self.events = []
        self.devices = {}
    def is_running(self):
        return self._running
    def watch_qdb_path(self, path):
        self.watched.append(path)
    def fire_event(self, event, **kwargs):
        self.events.append((event, kwargs))
        if event == "device-list:usb":
            return list(ext.on_device_list_usb(self, event))
        if event == "device-get:usb":
            return list(ext.on_device_get_usb(self, event, **kwargs))
        if event == "device-list-attached:usb":
            return list(ext.on_device_list_attached(self, event, **kwargs))
        return []
    async def fire_event_async(self, event, **kwargs):
        self.events.append((f"async:{event}", kwargs))
        return []

class FakeDomains(dict):
    def __iter__(self):
        return iter(self.values())

class FakeApp:
    def __init__(self):
        self.domains = FakeDomains()
        self.vmm = types.SimpleNamespace(offline_mode=False)

app = FakeApp()
ext = core3ext.USBDeviceExtension()

dom0 = FakeVM(app, "dom0", 0, klass="AdminVM")
vault = FakeVM(app, "vault", 2, klass="AppVM")
sys_usb = FakeVM(app, "sys-usb", 3, klass="AppVM")
untrusted = FakeVM(app, "untrusted", 4, klass="AppVM")
for v in (dom0, vault, sys_usb, untrusted):
    app.domains[v.name] = v
    v.devices["usb"] = qubes.devices.DeviceCollection(v, "usb")

ext.on_domain_init_load(untrusted, "domain-init")
print("1. untrusted watched paths:", untrusted.watched)
assert "/qubes-usb-devices" in untrusted.watched

untrusted.untrusted_qdb.data.update({
    "/qubes-usb-devices/1-1/desc": b"1234:5678 Fake_Key 001",
    "/qubes-usb-devices/1-1/connected-to": b"vault",
    "/qubes-usb-devices/1-2/desc": b"1234:5678 Fake_Dom0 002",
    "/qubes-usb-devices/1-2/connected-to": b"dom0",
})

dev_vault = core3ext.USBDevice(qubes.device_protocol.Port(untrusted, "1-1", "usb"))
dev_dom0 = core3ext.USBDevice(qubes.device_protocol.Port(untrusted, "1-2", "usb"))
print(f"2. dev_vault.attachment={dev_vault.attachment.name!r}, dev_dom0.attachment={dev_dom0.attachment.name!r}")
assert dev_vault.attachment is vault
assert dev_dom0.attachment is dom0

vault_attached = list(ext.on_device_list_attached(vault, "device-list-attached:usb"))
dom0_attached = list(ext.on_device_list_attached(dom0, "device-list-attached:usb"))
print("3. vault on_device_list_attached:", [(str(d), opts) for d, opts in vault_attached])
print("   dom0  on_device_list_attached:", [(str(d), opts) for d, opts in dom0_attached])
assert any(d.backend_domain is untrusted and d.port_id == "1-1" for d, _ in vault_attached)
assert any(d.backend_domain is untrusted and d.port_id == "1-2" for d, _ in dom0_attached)

async def run_qdb_change():
    ext.on_qdb_change(untrusted, "domain-qdb-change:/qubes-usb-devices", "/qubes-usb-devices")
    await asyncio.sleep(0.05)

asyncio.run(run_qdb_change())
vault_attach_ev = [e for e in vault.events if "device-attach:usb" in e[0]]
dom0_attach_ev = [e for e in dom0.events if "device-attach:usb" in e[0]]
print("4. Fake events fired on vault:", [e[0] for e in vault_attach_ev])
print("   Fake events fired on dom0: ", [e[0] for e in dom0_attach_ev])
assert len(vault_attach_ev) >= 1 and len(dom0_attach_ev) >= 1

untrusted.untrusted_qdb.data["/qubes-usb-devices/1-1/interfaces"] = b"X"
try:
    list(vault.devices["usb"].get_attached_devices())
    sys.exit(1)
except qubes.exc.ProtocolError as exc:
    print(f"5. Cross-qube attach/detach bricking CONFIRMED: vault.get_attached_devices() raised ProtocolError: {exc}")

m = core3ext.usb_connected_to_re.match(b"vault\n")
print(f"6. usb_connected_to_re.match(b'vault\\n') -> {bool(m)} (matched={m.group(0)!r})")
assert m is not None
print(f"PASS [{rel}]: Q43-D-0034-02 REPRODUCED")
