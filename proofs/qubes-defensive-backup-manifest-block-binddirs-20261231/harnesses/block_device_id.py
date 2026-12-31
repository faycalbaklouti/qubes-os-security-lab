#!/usr/bin/env python3
"""Match an auto-attach assignment for any port against a foreign disk.

Usage: block_device_id.py TREE

TREE holds qubes-core-admin and qubes-core-qrexec. A partition whose disk is
not in the device list gets a device identity that starts with the unknown
value placeholder. The real DeviceAssignment then looks for devices for an
assignment of any port with that identity. Exit code 1 means a partition of
an unrelated disk matched, 0 means nothing matched.
"""
import logging
import os
import sys
import types

tree = os.path.abspath(sys.argv[1])
sys.path.insert(0, os.path.join(tree, "qubes-core-admin"))
sys.path.insert(0, os.path.join(tree, "qubes-core-qrexec"))

try:
    import libvirt  # noqa: F401
except ImportError:
    libvirt_stub = types.ModuleType("libvirt")
    libvirt_stub.libvirtError = type("libvirtError", (Exception,), {})
    sys.modules["libvirt"] = libvirt_stub

import qubes.device_protocol as protocol  # noqa: E402
import qubes.ext.block as block  # noqa: E402


class FakeQDB:
    def __init__(self, entries):
        self.entries = entries

    def read(self, key):
        return self.entries.get(key)

    def list(self, prefix):
        return sorted(key for key in self.entries if key.startswith(prefix))


class FakeBlockCollection:
    def __init__(self, vm):
        self.vm = vm

    def __getitem__(self, port_id):
        device = block.BlockDeviceExtension.device_get(self.vm, port_id)
        if device is not None:
            return device
        return protocol.UnknownDevice(protocol.Port(self.vm, port_id, "block"))

    def __iter__(self):
        yield from block.BlockDeviceExtension().on_device_list_block(
            self.vm, "device-list:block"
        )


class FakeVM:
    name = "sys-usb"
    log = logging.getLogger(name)

    def __init__(self, entries):
        self.untrusted_qdb = FakeQDB(entries)
        self.devices = {"block": FakeBlockCollection(self), "usb": {}}
        self.app = types.SimpleNamespace(
            domains=[self], vmm=types.SimpleNamespace(offline_mode=False)
        )

    def is_running(self):
        return True

    def __str__(self):
        return self.name

    def __eq__(self, other):
        return isinstance(other, FakeVM)

    def __hash__(self):
        return hash(self.name)


entries = {}
for port, parent in (("sdc2", "sdc"), ("sdd2", "sdd")):
    entries["/qubes-block-devices/%s" % port] = b""
    entries["/qubes-block-devices/%s/desc" % port] = b"Disk"
    entries["/qubes-block-devices/%s/size" % port] = b"1000"
    entries["/qubes-block-devices/%s/mode" % port] = b"w"
    entries["/qubes-block-devices/%s/parent" % port] = parent.encode()
backend = FakeVM(entries)

trusted = backend.devices["block"]["sdc2"]
print("device id of the trusted partition:", trusted.device_id)
assignment = protocol.DeviceAssignment(
    protocol.VirtualDevice(
        protocol.Port(backend, "*", "block"), device_id=trusted.device_id
    ),
    mode="auto-attach",
)
matched = sorted(device.port_id for device in assignment.devices)
print("devices matched by the assignment:", matched)
if "sdd2" in matched:
    print("FAIL: the partition of an unrelated disk matched")
    sys.exit(1)
print("OK: no device matched")
