#!/usr/bin/env python3
import traceback
import qubes.ext.block as ext_block
import qubes.api.admin as api_admin
import qubes.api
import qubes.events
import qubes.device_protocol as dp

print("=== Q44-G-0104-01: Self-parent BlockDevice QubesDB cycle -> RecursionError ===")
print("Modules:", ext_block.__file__, api_admin.__file__)

class FakeQDB:
    def __init__(self, data):
        self.data = dict(data)
    def read(self, path):
        return self.data.get(path)
    def list(self, prefix):
        return [k for k in self.data if k.startswith(prefix)]

class FakeDeviceColl:
    def __init__(self, vm, devclass):
        self.vm = vm
        self.devclass = devclass
    def __getitem__(self, port_id):
        return ext_block.BlockDevice(dp.Port(self.vm, port_id, "block"))

class FakeVM(qubes.events.Emitter):
    def __init__(self, name, qdb_data):
        super().__init__()
        self.name = name
        self.untrusted_qdb = FakeQDB(qdb_data)
        self.devices = {"block": FakeDeviceColl(self, "block")}
        self.events_enabled = True
    def is_running(self):
        return True
    def __str__(self):
        return self.name

vm = FakeVM("attacker-vm", {
    "/qubes-block-devices/loop0/desc": b"fake disk",
    "/qubes-block-devices/loop0/size": b"1024",
    "/qubes-block-devices/loop0/mode": b"w",
    "/qubes-block-devices/loop0/parent": b"loop0",
})

sent = []
class DummyTransport:
    def write(self, data):
        sent.append(data)

proto = object.__new__(qubes.api.QubesDaemonProtocol)
proto.transport = DummyTransport()
proto.app = type("App", (), {"domains": [vm]})()
proto.event_sent = False

dispatcher = api_admin.QubesMgmtEventsDispatcher([], proto.send_event)
vm.add_handler("*", dispatcher.vm_handler)

dev = ext_block.BlockDevice(dp.Port(vm, "loop0", "block"))
try:
    vm.fire_event("device-added:block", device=dev)
    raise AssertionError("Expected RecursionError")
except RecursionError as e:
    tb = traceback.extract_tb(e.__traceback__)
    print(f"CONFIRMED: RecursionError raised through real QubesMgmtEventsDispatcher.vm_handler -> QubesDaemonProtocol.send_event! depth={len(tb)}")
    print("Top frames:")
    for f in tb[:7]:
        print(f"  {f.filename}:{f.lineno} in {f.name}: {f.line}")
    print("Tail frames:")
    for f in tb[-4:]:
        print(f"  {f.filename}:{f.lineno} in {f.name}: {f.line}")

vm2 = FakeVM("attacker-vm2", {
    "/qubes-block-devices/loop0/parent": b"loop1",
    "/qubes-block-devices/loop1/parent": b"loop0",
})
dev2 = ext_block.BlockDevice(dp.Port(vm2, "loop0", "block"))
try:
    _ = str(dev2)
    raise AssertionError("Expected RecursionError on 2-node cycle")
except RecursionError:
    print("CONFIRMED: 2-node cycle (loop0 <-> loop1) also raises RecursionError in BlockDevice.device_id")
