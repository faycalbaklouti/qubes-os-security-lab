#!/usr/bin/env python3
"""Attach a disk and one of its partitions to two different qubes.

Usage: block_overlap.py TREE

TREE holds qubes-core-admin and qubes-core-qrexec. The real block extension
and the real libvirt device template run with stand-ins for the qubes. Exit
code 1 means both attachments were accepted, 0 means the second one was
refused.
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

import jinja2  # noqa: E402
import qubes.device_protocol  # noqa: E402
import qubes.exc  # noqa: E402
import qubes.ext.block as block  # noqa: E402


class FakeQDB:
    def __init__(self, entries):
        self.entries = entries

    def read(self, key):
        return self.entries.get(key)

    def list(self, prefix):
        return sorted(key for key in self.entries if key.startswith(prefix))


class FakeLibvirtDomain:
    def __init__(self, name):
        self.name = name
        self.disks = []

    def attachDevice(self, xml):
        self.disks.append(xml)

    def XMLDesc(self):
        return "<domain><name>%s</name><devices>%s</devices></domain>" % (
            self.name,
            "".join(self.disks),
        )


class FakeBlockCollection:
    def __init__(self, vm, devclass="block"):
        self.vm = vm
        self.devclass = devclass

    def __getitem__(self, port_id):
        if self.devclass == "block":
            device = block.BlockDeviceExtension.device_get(self.vm, port_id)
            if device is not None:
                return device
        return qubes.device_protocol.UnknownDevice(
            qubes.device_protocol.Port(self.vm, port_id, self.devclass)
        )

    def __iter__(self):
        yield from block.BlockDeviceExtension().on_device_list_block(
            self.vm, "device-list:block"
        )


class FakeVM:
    def __init__(self, app, name, qdb=None):
        self.app = app
        self.name = name
        self.klass = "AppVM"
        self.log = logging.getLogger(name)
        self.untrusted_qdb = FakeQDB(qdb or {})
        self.libvirt_domain = FakeLibvirtDomain(name)
        self.devices = {
            "block": FakeBlockCollection(self),
            "usb": FakeBlockCollection(self, "usb"),
        }
        self.features = types.SimpleNamespace(
            check_with_template=lambda key, default=None: "4.3"
        )

    def is_running(self):
        return True

    def __str__(self):
        return self.name

    def __eq__(self, other):
        return isinstance(other, FakeVM) and self.name == other.name

    def __hash__(self):
        return hash(self.name)


class Domains(dict):
    def __iter__(self):
        return iter(self.values())


class FakeApp:
    def __init__(self):
        self.vmm = types.SimpleNamespace(offline_mode=False)
        self.domains = Domains()
        self.env = jinja2.Environment(
            loader=jinja2.FileSystemLoader(
                os.path.join(tree, "qubes-core-admin", "templates")
            ),
            autoescape=True,
        )


app = FakeApp()
qdb = {}
for port, parent, size in (
    ("sda", "1-2:1.0", b"16000"),
    ("sda1", "sda", b"15000"),
):
    qdb["/qubes-block-devices/%s" % port] = b""
    qdb["/qubes-block-devices/%s/desc" % port] = b"Stick"
    qdb["/qubes-block-devices/%s/size" % port] = size
    qdb["/qubes-block-devices/%s/mode" % port] = b"w"
    qdb["/qubes-block-devices/%s/parent" % port] = parent.encode()
dom0 = FakeVM(app, "dom0")
backend = FakeVM(app, "sys-usb", qdb)
first = FakeVM(app, "work")
second = FakeVM(app, "untrusted")
app.domains[0] = dom0
for vm in (dom0, backend, first, second):
    app.domains[vm.name] = vm

extension = block.BlockDeviceExtension()
extension.devices_cache = {vm.name: {} for vm in app.domains.values()}
disk = backend.devices["block"]["sda"]
partition = backend.devices["block"]["sda1"]

extension.on_device_pre_attached_block(first, "device-pre-attach:block", disk, {})
try:
    extension.on_device_pre_attached_block(
        second, "device-pre-attach:block", partition, {}
    )
except qubes.exc.DeviceAlreadyAttached as err:
    print("OK: second attachment refused:", err)
    sys.exit(0)
print("FAIL: sda is attached to work and sda1 to untrusted, both read-write")
sys.exit(1)
