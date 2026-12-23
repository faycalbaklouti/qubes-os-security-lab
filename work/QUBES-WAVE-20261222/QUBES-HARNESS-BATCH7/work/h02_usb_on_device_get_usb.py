import logging, os, pathlib, shutil, sys, tempfile, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.device_protocol
import qubesusbproxy.core3ext as core3ext
import qrexec.policy.parser as qparser

print(f"Loaded core3ext from: {core3ext.__file__}")

class FakeQDB:
    def __init__(self, data=None):
        self.data = dict(data or {})
    def read(self, path):
        return self.data.get(path)
    def list(self, prefix):
        return [k for k in sorted(self.data) if k.startswith(prefix)]

class FakeVM:
    def __init__(self, name, qid=3, running=True, qdb=None, has_qdb=True):
        self.name = name
        self.qid = qid
        self._running = running
        if has_qdb:
            self.untrusted_qdb = FakeQDB(qdb) if qdb is not None else None
        self.log = logging.getLogger(name)
    def is_running(self):
        return self._running

ext = core3ext.USBDeviceExtension()

sys_usb = FakeVM("sys-usb", qdb={"/qubes-usb-devices/1-10/desc": b"1234:5678 Real_1_10"})
for probe in ["1-1", "1", ""]:
    res = list(ext.on_device_get_usb(sys_usb, "device-get:usb", probe))
    print(f"1. prefix probe port_id={probe!r} against 1-10 -> {[(type(d).__name__, d.port_id, d.device_id) for d in res]}")
    assert len(res) == 1 and res[0].port_id == probe

sys_gui = FakeVM("sys-gui", qdb={"/qubes-usb-devices/A/desc": b"0000:0000 Evil"})
res_A = list(ext.on_device_get_usb(sys_gui, "device-get:usb", "A"))
print(f"2. uppercase port_id='A' -> {[(type(d).__name__, d.port_id) for d in res_A]} (usb_device_re.match('A')={bool(core3ext.usb_device_re.match('A'))})")
assert len(res_A) == 1 and res_A[0].port_id == "A"
assert core3ext.usb_device_re.match("A") is None

domains = {"sys-gui": sys_gui}
vdev = qubes.device_protocol.VirtualDevice.from_qarg("sys-gui+A+_", "usb", domains)
print(f"3. VirtualDevice.from_qarg('sys-gui+A+_', 'usb', domains) -> backend={vdev.backend_domain.name!r}, port_id={vdev.port_id!r}")
assert vdev.port_id == "A"

if hasattr(core3ext, "allow_usb_service"):
    tmp = tempfile.mkdtemp(prefix="h02_r44_pol_", dir="<lanes>/QUBES-HARNESS-BATCH7/work")
    try:
        orig_dir = core3ext.RUNTIME_POLICY_DIR
        core3ext.RUNTIME_POLICY_DIR = tmp
        with open(os.path.join(tmp, "90-default.policy"), "w") as f:
            f.write("qubes.NormalService * work dom0 allow\n")
        pol_ok = qparser.FilePolicy(policy_path=pathlib.Path(tmp))
        print(f"4a. r44 baseline FilePolicy loaded cleanly: {len(pol_ok.rules)} rule(s)")
        with core3ext.allow_usb_service("A", "target-vm", "sys-gui"):
            created = sorted(os.listdir(tmp))
            print(f"4b. r44 allow_usb_service('A', ...) created: {created}")
            try:
                qparser.FilePolicy(policy_path=pathlib.Path(tmp))
                sys.exit(1)
            except qparser.AccessDenied as exc:
                print(f"4c. r44 system-wide qrexec deny-all CONFIRMED: FilePolicy raised AccessDenied: {exc}")
    finally:
        core3ext.RUNTIME_POLICY_DIR = orig_dir
        shutil.rmtree(tmp, ignore_errors=True)
else:
    print("4. r43 uses modify_qrexec_policy -> unvalidated filename '/etc/qubes-rpc/policy/qubes.USB+A'")

dom0_no_attr = FakeVM("dom0", qid=0, has_qdb=False)
try:
    list(ext.on_device_get_usb(dom0_no_attr, "device-get:usb", "1-1"))
    print("5. dom0 without untrusted_qdb attr did not raise")
except AttributeError as exc:
    print(f"5. dom0 without untrusted_qdb attr raised AttributeError: {exc}")

dom0_none = FakeVM("dom0", qid=0, qdb=None, has_qdb=True)
try:
    res_none = list(ext.on_device_get_usb(dom0_none, "device-get:usb", "1-1"))
    print(f"6. vm with untrusted_qdb=None returned {res_none} (guarded in {rel})")
except AttributeError as exc:
    print(f"6. vm with untrusted_qdb=None raised AttributeError in {rel}: {exc}")

print(f"PASS [{rel}]: Q43-D-0034-04 REPRODUCED")
