#!/usr/bin/env python3
import io, contextlib, sys
import qubes.device_protocol as dp
import qubes.ext.admin as ext_admin
import qubes.vm.qubesvm as qubesvm
import qubes.exc

print("=== Q44-G-0094-01: DeviceInterface.__init__ vs devices_denied ===")
print("Module:", dp.__file__)

vm_dummy = type("DummyVM", (), {"name": "victim"})()
for valid in ["u******", "*******", "u080650", "u030101"]:
    res = qubesvm._setter_denied_list(vm_dummy, "devices_denied", valid)
    print(f"_setter_denied_list({valid!r}) -> {res!r}")
for invalid in ["U******", "u0806500", "u08065A"]:
    try:
        qubesvm._setter_denied_list(vm_dummy, "devices_denied", invalid)
        print(f"UNEXPECTED PASS for {invalid!r}")
    except qubes.exc.QubesValueError:
        print(f"_setter_denied_list({invalid!r}) -> QubesValueError (strict 7-char lowercase enforced)")

cases = [
    ("baseline lowercase 6-hex", "080650", "u080650"),
    ("overlong 7-hex vs u******", "0806500", "u******"),
    ("overlong 7-hex vs *******", "0806500", "*******"),
    ("uppercase hex vs u08065a", "08065A", "u08065a"),
    ("uppercase hex vs u******", "08065A", "u******"),
]

ext = object.__new__(ext_admin.AdminExtension)

class MockUSBDeviceInfo(dp.DeviceInfo):
    def __init__(self, ifcs):
        self._ifcs = ifcs
    @property
    def interfaces(self):
        return self._ifcs

for label, raw_ifc, denied_str in cases:
    buf = io.StringIO()
    with contextlib.redirect_stderr(buf):
        devint = dp.DeviceInterface(raw_ifc, devclass="usb")
    patterns = dp.DeviceInterface.from_str_bulk(denied_str)
    matched = any(p.matches(devint) for p in patterns)

    dest = type("DestVM", (), {"devices_denied": denied_str})()
    dev_obj = MockUSBDeviceInfo([devint])
    try:
        ext.on_device_attach(None, "admin-permission:admin.vm.device.usb.Attach", dest=dest, arg="", device=dev_obj, mode="manual")
        attach_verdict = "ALLOWED (BYPASSED devices_denied)"
    except qubes.exc.PermissionDenied as e:
        attach_verdict = f"DENIED ({e})"

    stderr_note = buf.getvalue().strip()
    print(f"CASE [{label}]: raw={raw_ifc!r} -> repr={devint!r} (len={len(repr(devint))}) vs denied={denied_str!r} -> matches={matched} | on_device_attach={attach_verdict}")
    if stderr_note:
        print(f"  stderr: {stderr_note}")

print("\n--- devclass=None edge cases ---")
for raw in ["u08065A", "u0806500", "uZZZZZZ"]:
    buf = io.StringIO()
    with contextlib.redirect_stderr(buf):
        di = dp.DeviceInterface(raw)
    print(f"DeviceInterface({raw!r}) -> repr={di!r}, devclass={di.devclass!r}, stderr={buf.getvalue().strip()!r}")
try:
    dp.DeviceInterface("")
except IndexError as e:
    print(f"DeviceInterface('') -> IndexError: {e!r}")
