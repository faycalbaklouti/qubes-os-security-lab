#!/usr/bin/env python3
import sys
import types

sys.path.insert(0, "<lanes>/QUBES-HARNESS-BATCH2/work")
import r44_env

r44_env.setup_r44_paths(include_usb=True)

import qubes.exc
from qubes.device_protocol import Port
from qubes.vm.qubesvm import _setter_denied_list
from qubes.ext.admin import AdminExtension
from qubesusbproxy.core3ext import USBDevice


class FakeQDB:
    def __init__(self, data):
        self._data = data

    def read(self, path):
        return self._data.get(path)


class FakeBackendVM:
    def __init__(self, name, qdb_data):
        self.name = name
        self.untrusted_qdb = FakeQDB(qdb_data)

    def is_running(self):
        return True

    def __str__(self):
        return self.name


def main():
    print("=== Q44-G-0134-01: _setter_denied_list + USBDevice + AdminExtension.on_device_attach ===")
    for val in ["u******", "u0e****", "*******", "?******", "u0E****"]:
        try:
            res = _setter_denied_list(None, "devices_denied", val)
            print(f"[SETTER] {val!r} -> ACCEPTED ({res!r})")
        except qubes.exc.QubesPropertyValueError as exc:
            print(f"[SETTER] {val!r} -> REJECTED ({type(exc).__name__}: {exc})")

    ext = AdminExtension()
    cases = [
        ("control-lowercase-webcam-vs-u0e", b":0e0100:", "u0e****", False),
        ("control-lowercase-webcam-vs-u*", b":0e0100:", "u******", False),
        ("bypass1-empty-qdb-vs-u*", b"", "u******", True),
        ("bypass1-missing-qdb-vs-u*", None, "u******", True),
        ("bypass2-uppercase-hex-vs-u0e", b":0E0100:", "u0e****", True),
        ("bypass3-7hex-len8-vs-u*", b":0301010:", "u******", True),
        ("bypass3-7hex-len8-vs-all*", b":0301010:", "*******", True),
        ("bypass4-colon-only-empty-list-vs-u*", b":", "u******", True),
        ("bypass4-colon-only-empty-list-vs-all*", b":", "*******", True),
    ]

    all_ok = True
    for name, raw_ifcs, denied_str, expect_bypass in cases:
        qdb = {}
        if raw_ifcs is not None:
            qdb["/qubes-usb-devices/1-1/interfaces"] = raw_ifcs
        backend = FakeBackendVM("sys-usb", qdb)
        dev = USBDevice(Port(backend, "1-1", "usb"))
        ifcs = dev.interfaces
        dest = types.SimpleNamespace(devices_denied=denied_str)
        try:
            ext.on_device_attach(
                vm=None,
                event="admin-permission:admin.vm.device.usb.Attach",
                dest=dest,
                arg="sys-usb+1-1+_",
                device=dev,
                mode="manual",
            )
            outcome = "ALLOWED (BYPASS)"
            bypassed = True
        except qubes.exc.PermissionDenied as exc:
            outcome = f"DENIED ({exc})"
            bypassed = False

        print(
            f"[CASE] {name}: raw={raw_ifcs!r} parsed={[repr(i) for i in ifcs]} "
            f"denied={denied_str!r} -> {outcome}"
        )
        if bypassed != expect_bypass:
            all_ok = False
            print(f"  UNEXPECTED: expected bypassed={expect_bypass}, got {bypassed}")

    print(f"RESULT: {'REPRODUCED' if all_ok else 'MISMATCH'}")
    return 0 if all_ok else 1


if __name__ == "__main__":
    sys.exit(main())
