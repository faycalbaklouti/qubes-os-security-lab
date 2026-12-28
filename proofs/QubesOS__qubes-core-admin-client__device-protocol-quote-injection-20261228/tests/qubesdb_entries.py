import types

import qubes.device_protocol as server
import qubesadmin.device_protocol as client
from qubes.ext.block import BlockDevice
from qubesusbproxy.core3ext import USBDevice

ENTRIES = {
    "/qubes-usb-devices/1-1/desc": b"0781:5581 SanDisk Ultra SN1001",
    "/qubes-usb-devices/1-1/interfaces": b":030101:",
    "/qubes-usb-devices/1-2/desc": rb"0781:5581 x\x27\x20_interfaces= Ultra SN1002",
    "/qubes-usb-devices/1-2/interfaces": b":030101:",
    "/qubes-block-devices/xvdz/desc": b"FlashDisk (self=)",
}


class FakeQubesDB:
    def read(self, key):
        return ENTRIES.get(key)


class FakeVM:
    name = "test-vm"
    app = types.SimpleNamespace(domains=[])
    untrusted_qdb = FakeQubesDB()
    log = types.SimpleNamespace(warning=print)

    def is_running(self):
        return True

    def __str__(self):
        return self.name


vm = FakeVM()
for devclass, cls, port_ids in (
    ("usb", USBDevice, ["1-1", "1-2"]),
    ("block", BlockDevice, ["xvdz"]),
):
    for port_id in port_ids:
        device = cls(server.Port(vm, port_id, devclass))
        wire = f"{device.port_id}:{device.device_id} ".encode() + device.serialize()
        got = client.DeviceInfo.deserialize(wire, vm)
        print(f"{vm.name}:{port_id}  {got.description}  [{type(got).__name__}]")
