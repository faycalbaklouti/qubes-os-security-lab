#!/usr/bin/env python3
import asyncio, os, pathlib, tempfile
import qubesusbproxy.core3ext as usb_ext
import qubes.device_protocol as dp
import qubes.exc
import qrexec.policy.parser as qparser
import qrexec.exc as qexc

print("=== Lead 11: Q44-G-0076-01, Q44-G-0076-02, Q44-G-0076-03 ===")
print("Module:", usb_ext.__file__)
print("Policy parser:", qparser.__file__)

class FakeDomains:
    def __init__(self, vms):
        self._by_name = {v.name: v for v in vms}
    def __iter__(self):
        return iter(self._by_name.values())
    def __getitem__(self, key):
        return self._by_name[key]

class FakeQDB:
    def __init__(self, data):
        self.data = dict(data)
    def read(self, path):
        return self.data.get(path)
    def list(self, prefix):
        return [k for k in self.data if k.startswith(prefix)]

class FakeLog:
    def warning(self, *a, **k): pass
    def info(self, *a, **k): pass

class FakeVM:
    def __init__(self, name, qid, qdb_data=None):
        self.name = name
        self.qid = qid
        self.virt_mode = "pvh"
        self.untrusted_qdb = FakeQDB(qdb_data or {})
        self.log = FakeLog()
        self.features = type("F", (), {"check_with_template": lambda s, k, d=None: d})()
        self._attach_gate = asyncio.Event()
        self._attach_started = asyncio.Event()
        self.detach_calls = []
    def is_running(self):
        return True
    async def run_service_for_stdio(self, service, user=None, input=None, **kw):
        if service == "qubes.USBAttach":
            self._attach_started.set()
            await self._attach_gate.wait()
            return (b"", b"")
        if service == "qubes.USBDetach":
            self.detach_calls.append(input)
            return (b"", b"")
        return (b"", b"")

async def test_0076_01_held_policy():
    print("\n--- Q44-G-0076-01: Held qubes.USBAttach retains runtime policy file after detach ---")
    with tempfile.TemporaryDirectory(prefix="usbpol01_") as tmpdir:
        orig_dir = usb_ext.RUNTIME_POLICY_DIR
        usb_ext.RUNTIME_POLICY_DIR = tmpdir
        try:
            ext = usb_ext.USBDeviceExtension()
            sys_usb = FakeVM("sys-usb", 2, {
                "/qubes-usb-devices/1-1/desc": b"TestDev",
                "/qubes-usb-devices/1-1/interfaces": b":080650:",
                "/qubes-usb-devices/1-1/connected-to": b"",
            })
            attacker = FakeVM("attacker-vm", 3)
            app = type("App", (), {"domains": FakeDomains([sys_usb, attacker])})()
            sys_usb.app = app
            attacker.app = app
            sys_usb.devices = {"usb": [usb_ext.USBDevice(dp.Port(sys_usb, "1-1", "usb"))]}
            attacker.devices = {"usb": []}
            dev = usb_ext.USBDevice(dp.Port(sys_usb, "1-1", "usb"))

            attach_task = asyncio.create_task(
                ext.on_device_attach_usb(attacker, "device-pre-attach:usb", dev, {})
            )
            await attacker._attach_started.wait()

            pol_files_during = sorted(os.listdir(tmpdir))
            print("Policy files while qubes.USBAttach is held open:", pol_files_during)
            assert len(pol_files_during) == 1
            pol_content = (pathlib.Path(tmpdir) / pol_files_during[0]).read_text().strip()
            print("Policy line:", pol_content)

            sys_usb.untrusted_qdb.data["/qubes-usb-devices/1-1/connected-to"] = b"attacker-vm"
            sys_usb.devices["usb"] = [usb_ext.USBDevice(dp.Port(sys_usb, "1-1", "usb"))]
            await ext.on_device_detach_usb(attacker, "device-pre-detach:usb", dp.Port(sys_usb, "1-1", "usb"))
            print("on_device_detach_usb completed! sys-usb detach calls:", sys_usb.detach_calls)

            pol_files_after_detach = sorted(os.listdir(tmpdir))
            print("Policy files AFTER detach:", pol_files_after_detach)
            assert pol_files_after_detach == pol_files_during

            fp = qparser.FilePolicy(policy_path=pathlib.Path(tmpdir))
            req = qparser.Request("qubes.USB", "+1-1", "attacker-vm", "sys-usb", system_info={
                "domains": {
                    "attacker-vm": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": None},
                    "sys-usb": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": None},
                }
            })
            res = fp.evaluate(req)
            print("Real qrexec FilePolicy.evaluate('qubes.USB', '+1-1', 'attacker-vm', 'sys-usb') ->", type(res).__name__, getattr(res, "target", None), getattr(res, "user", None))
            assert isinstance(res, qparser.AllowResolution)

            attacker._attach_gate.set()
            await attach_task
            print("CONFIRMED Q44-G-0076-01: held qubes.USBAttach keeps runtime AllowResolution policy live after detach.")
        finally:
            usb_ext.RUNTIME_POLICY_DIR = orig_dir

def test_0076_02_port_id_policy_dos():
    print("\n--- Q44-G-0076-02: Unvalidated port_id -> uppercase policy filename -> host-wide AccessDenied ---")
    with tempfile.TemporaryDirectory(prefix="usbpol02_") as tmpdir:
        orig_dir = usb_ext.RUNTIME_POLICY_DIR
        usb_ext.RUNTIME_POLICY_DIR = tmpdir
        try:
            (pathlib.Path(tmpdir) / "90-default.policy").write_text("qubes.NormalService * work vault allow\n")
            fp_before = qparser.FilePolicy(policy_path=pathlib.Path(tmpdir))
            print("Before uppercase port_id: FilePolicy loaded cleanly, rules=", len(fp_before.rules))

            ext = usb_ext.USBDeviceExtension()
            vm = FakeVM("managed-vm", 5, {"/qubes-usb-devices/A/desc": b"x"})
            devs = list(ext.on_device_get_usb(vm, "device-get:usb", "A"))
            print("on_device_get_usb(port_id='A') yielded:", devs)
            assert len(devs) == 1 and devs[0].port_id == "A"

            with usb_ext.allow_usb_service(devs[0].port_id, "managed-vm", "managed-vm"):
                created = sorted(os.listdir(tmpdir))
                print("Files in policy dir during allow_usb_service('A'):", created)
                try:
                    qparser.FilePolicy(policy_path=pathlib.Path(tmpdir))
                    raise AssertionError("Expected AccessDenied from uppercase policy filename")
                except qexc.AccessDenied as e:
                    print(f"Real qrexec FilePolicy raised AccessDenied: {e}")
            print("CONFIRMED Q44-G-0076-02: on_device_get_usb accepts uppercase port_id='A' -> allow_usb_service creates invalid filename -> FilePolicy raises AccessDenied for ALL qrexec calls.")
        finally:
            usb_ext.RUNTIME_POLICY_DIR = orig_dir

def test_0076_03_malformed_interfaces():
    print("\n--- Q44-G-0076-03: Malformed /interfaces crashes API and b':::' yields empty interfaces ---")
    vm = FakeVM("attacker-vm", 6, {"/qubes-usb-devices/1-1/interfaces": b":zz0101:"})
    dev_bad = usb_ext.USBDevice(dp.Port(vm, "1-1", "usb"))
    try:
        _ = dev_bad.interfaces
        raise AssertionError("Expected ProtocolError for :zz0101:")
    except qubes.exc.ProtocolError as e:
        print(f"Case 1 (/interfaces=b':zz0101:'): raises ProtocolError -> {e}")

    vm2 = FakeVM("attacker-vm", 6, {"/qubes-usb-devices/1-2/interfaces": b":::"})
    dev_empty = usb_ext.USBDevice(dp.Port(vm2, "1-2", "usb"))
    ifcs = dev_empty.interfaces
    print(f"Case 2 (/interfaces=b':::'): returns {ifcs!r} (empty list instead of [DeviceInterface.unknown()])")
    assert ifcs == []

    vm3 = FakeVM("attacker-vm", 6, {"/qubes-usb-devices/1-3/interfaces": b":0806500:030101:"})
    dev_shift = usb_ext.USBDevice(dp.Port(vm3, "1-3", "usb"))
    s = "".join(repr(i) for i in dev_shift.interfaces)
    print(f"Case 3 (/interfaces=b':0806500:030101:'): joined repr={s!r} (len={len(s)}, mod7={len(s)%7})")
    vm4 = FakeVM("attacker-vm", 6, {"/qubes-usb-devices/1-4/interfaces": b":080650b123456:"})
    dev_spoof = usb_ext.USBDevice(dp.Port(vm4, "1-4", "usb"))
    s4 = "".join(repr(i) for i in dev_spoof.interfaces)
    parsed4 = dp.DeviceInterface.from_str_bulk(s4)
    print(f"Case 4 (/interfaces=b':080650b123456:'): joined={s4!r} -> from_str_bulk={[(repr(x), x.devclass) for x in parsed4]}")
    assert any(x.devclass == "block" for x in parsed4)
    print("CONFIRMED Q44-G-0076-03: malformed /interfaces raises ProtocolError; b':::' yields []; 13-hex splits across 7-char boundary into spoofed devclass='block'.")

asyncio.run(test_0076_01_held_policy())
test_0076_02_port_id_policy_dos()
test_0076_03_malformed_interfaces()
