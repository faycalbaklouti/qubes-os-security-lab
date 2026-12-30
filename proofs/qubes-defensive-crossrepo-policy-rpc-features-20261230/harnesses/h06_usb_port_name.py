#!/usr/bin/env python3
"""A USB qube publishes a device with an uppercase port name.

Composes qubes-app-linux-usb-proxy (device-get and the runtime policy
file), qubes-core-admin (the Admin API that asks for the device) and
qubes-core-qrexec (which refuses a policy directory with a bad file name).
"""

import shutil
import tempfile
import types
from pathlib import Path
from unittest.mock import MagicMock

from _common import checkout, expect, finish

checkout("CORE_ADMIN")
checkout("CORE_QREXEC")
checkout("USB_PROXY")

import qubesusbproxy.core3ext as core3ext
from qrexec.exc import AccessDenied
from qrexec.policy.parser import FilePolicy

QDB = [
    "/qubes-usb-devices/1-1_2/desc",
    "/qubes-usb-devices/1-A/desc",
]


def main():
    vm = types.SimpleNamespace(
        name="sys-usb",
        is_running=lambda: True,
        untrusted_qdb=MagicMock(),
        log=MagicMock(),
    )
    vm.untrusted_qdb.list.side_effect = lambda prefix: [
        key for key in QDB if key.startswith(prefix)
    ]
    ext = core3ext.USBDeviceExtension()
    tmp = Path(tempfile.mkdtemp(prefix="policy-"))
    core3ext.RUNTIME_POLICY_DIR = str(tmp)
    results = []
    try:
        shutil.copy(
            checkout("CORE_ADMIN") + "/qubes-rpc-policy/90-default.policy", tmp
        )
        listed = [d.port_id for d in ext.on_device_list_usb(vm, None)]
        results.append(
            expect(
                listed == ["1-1.2"],
                "the listing shows only the valid device",
                f"the listing shows {listed}",
            )
        )
        for port_id in ("1", "1-A"):
            found = list(ext.on_device_get_usb(vm, None, port_id))
            results.append(
                expect(
                    not found,
                    f"asking for the port {port_id!r} finds nothing",
                    f"asking for the port {port_id!r} finds a device",
                )
            )
        port_id = "1-A"
        refused = False
        for device in ext.on_device_get_usb(vm, None, port_id):
            with core3ext.allow_usb_service(device.port_id, "work", "sys-usb"):
                try:
                    FilePolicy(policy_path=tmp)
                except AccessDenied:
                    refused = True
        results.append(
            expect(
                not refused,
                "qrexec still loads its policy directory",
                "qrexec refuses every call: the policy file name is invalid",
            )
        )
        found = list(ext.on_device_get_usb(vm, None, "1-1.2"))
        results.append(
            expect(
                [d.port_id for d in found] == ["1-1.2"],
                "a listed device is still found",
                "a listed device is not found",
            )
        )
    finally:
        shutil.rmtree(tmp)
    finish(results)


main()
