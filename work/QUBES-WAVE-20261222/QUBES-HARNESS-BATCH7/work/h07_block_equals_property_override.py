import sys, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.ext.block
import qubes.device_protocol as dp
import qubesusbproxy.core3ext as core3ext

print(f"Loaded block.py from: {qubes.ext.block.__file__}")

class FakeDomains(dict):
    def __iter__(self):
        return iter(self.values())

class FakeQDB:
    def __init__(self, data):
        self.data = data
    def read(self, p):
        return self.data.get(p)
    def list(self, prefix):
        return [k for k in sorted(self.data) if k.startswith(prefix)]

class FakeVM:
    def __init__(self, name, qdb_data):
        self.name = name
        self.untrusted_qdb = FakeQDB(qdb_data)
        self.app = types.SimpleNamespace(domains=FakeDomains())
    def is_running(self):
        return True
    def __str__(self):
        return self.name

vm1 = FakeVM("untrusted-back", {"/qubes-block-devices/xvdi/desc": b"devclass= (my_label)"})
vm1.app.domains["untrusted-back"] = vm1
dev1 = qubes.ext.block.BlockDevice(dp.Port(vm1, "xvdi", "block"))
ser1 = dev1.serialize()
props1, opts1 = dp.DeviceSerializer.unpack_properties(ser1)
deser1 = dp.DeviceInfo.deserialize(ser1, expected_backend_domain=vm1, expected_devclass="block")
print(f"1. BlockDevice serial='devclass=' -> serialized={ser1!r}")
print(f"2. unpack_properties -> serial={props1.get('serial')!r}, devclass={props1.get('devclass')!r} (OVERRIDDEN to empty!)")
print(f"3. DeviceInfo.deserialize -> {type(deser1).__name__} (device_id={deser1.device_id!r})")
assert dev1.serial == "devclass="
assert props1["serial"] == "" and props1["devclass"] == ""
assert isinstance(deser1, dp.UnknownDevice)

vm2 = FakeVM("untrusted-back", {"/qubes-block-devices/xvdj/desc": b"NormalModel (attachment=)"})
vm2.app.domains["untrusted-back"] = vm2
dev2 = qubes.ext.block.BlockDevice(dp.Port(vm2, "xvdj", "block"))
ser2 = dev2.serialize()
props2, opts2 = dp.DeviceSerializer.unpack_properties(ser2)
print(f"4. BlockDevice name='attachment=' -> unpack_properties: name={props2.get('name')!r}, attachment={props2.get('attachment')!r} (INJECTED!)")
assert dev2.name == "attachment="
assert props2["name"] == "" and props2.get("attachment") == ""

vm3 = FakeVM("untrusted-back", {"/qubes-block-devices/xvdk/desc": b"device_id= (my_label)"})
vm3.app.domains["untrusted-back"] = vm3
dev3 = qubes.ext.block.BlockDevice(dp.Port(vm3, "xvdk", "block"))
ser3 = dev3.serialize()
deser3 = dp.DeviceInfo.deserialize(ser3, expected_backend_domain=vm3, expected_devclass="block")
print(f"5. BlockDevice desc='device_id=' -> serial={dev3.serial!r} ('_'->space) -> deserialize={type(deser3).__name__}")
assert isinstance(deser3, dp.UnknownDevice)

vm_usb = FakeVM("sys-usb", {"/qubes-usb-devices/1-1/desc": b"1234:5678 Foo device_id= 123"})
vm_usb.app.domains["sys-usb"] = vm_usb
usb_dev = core3ext.USBDevice(dp.Port(vm_usb, "1-1", "usb"))
ser_usb = usb_dev.serialize()
props_usb, _ = dp.DeviceSerializer.unpack_properties(ser_usb)
deser_usb = dp.DeviceInfo.deserialize(ser_usb, expected_backend_domain=vm_usb, expected_devclass="usb")
print(f"6. Sibling USBDevice name='device_id=' -> unpack_properties: name={props_usb.get('name')!r}, device_id={props_usb.get('device_id')!r}, deserialize={type(deser_usb).__name__}")
assert props_usb["name"] == "" and props_usb["device_id"] == ""
assert isinstance(deser_usb, dp.UnknownDevice)

print(f"PASS [{rel}]: Q43-D-0058-03 REPRODUCED")
