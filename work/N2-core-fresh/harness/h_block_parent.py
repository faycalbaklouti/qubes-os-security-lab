#!/usr/bin/env python3
"""N2 harness: device_id that qubes/ext/block.py builds from the untrusted
QubesDB key /qubes-block-devices/<dev>/parent, on pre (e27c86b6) and post
(d6f47cb4) trees. Uses the repo's own test doubles (qubes.tests.devices_block).
"""
import json
import sys

import qubes.ext.block
import qubes.tests.devices_block as tb
from qubes.device_protocol import DeviceInfo, Port, VirtualDevice

HAS_CHECK = hasattr(VirtualDevice, "check_device_id_for_qarg")

PARENTS = [
    b"1-1.1:1.0",
    b"1-1.1:+1.0+",
    b"1-1.1:1.0*",
    b"1-1.1:?******",
    b"1-1.1:a b/c",
    b"1-1.1:_______",
    b"1-1.1:x:y:z",
    b"1-1.1:\xd0\xb0bc",
    b"1-1.1:'\"$(id)",
    b"1-1.1:+++++++",
]


def device_id_for(parent):
    vm = tb.TestVM(
        {
            "/qubes-block-devices/sda": b"",
            "/qubes-block-devices/sda/desc": b"Test_ (device)",
            "/qubes-block-devices/sda/size": b"1024000",
            "/qubes-block-devices/sda/mode": b"w",
            "/qubes-block-devices/sda/parent": parent,
        }
    )
    usb = DeviceInfo(Port(vm, "1-1.1", devclass="usb"), device_id="0000:0000::?******")
    vm.devices["usb"] = tb.TestDeviceCollection(backend_vm=vm, devclass="usb")
    vm.devices["usb"]._exposed.append(usb)
    vm.is_running = lambda: True
    ext = qubes.ext.block.BlockDeviceExtension()
    dev = ext.device_get(vm, "sda")
    device_id = dev.device_id
    res = {"parent": repr(parent), "device_id": device_id}
    v = VirtualDevice(Port(vm, "sda", "block"), device_id)
    try:
        qarg = v.repr_for_qarg
        back = VirtualDevice.from_qarg(qarg, "block", {vm.name: vm})
        res["qarg"] = qarg
        res["roundtrip_ok"] = back.device_id == device_id
        res["parsed_back"] = back.device_id
    except Exception as exc:  # pylint: disable=broad-except
        res["qarg"] = None
        res["rejected"] = f"{type(exc).__name__}: {exc}"
    return res


json.dump(
    {"has_check": HAS_CHECK, "cases": [device_id_for(p) for p in PARENTS]},
    sys.stdout,
    indent=1,
)
print()
