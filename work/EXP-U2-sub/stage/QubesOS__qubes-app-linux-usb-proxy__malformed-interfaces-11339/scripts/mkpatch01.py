#!/usr/bin/env python3
"""Apply the EXP-U2-ver minimal fix for finding 01 to a qubes-app-linux-usb-proxy checkout (cwd)."""
import sys
p = "qubesusbproxy/core3ext.py"
s = open(p).read()
old_re = 'usb_device_hw_ident_re = re.compile(r"^[0-9a-f]{4}:[0-9a-f]{4} ")\n'
assert old_re in s
s = s.replace(old_re, old_re + '# bInterfaceClass, bInterfaceSubClass, bInterfaceProtocol\nusb_interface_re = re.compile(rb"[0-9a-f]{6}")\n')
old = '''        self._interfaces = result = [
            DeviceInterface(
                self._sanitize(ifc, safe_chars=string.hexdigits), devclass="usb"
            )
            for ifc in untrusted_interfaces.split(b":")
            if ifc
        ]
'''
new = '''        self._interfaces = result = [
            (
                DeviceInterface(untrusted_ifc.decode("ascii"), devclass="usb")
                if usb_interface_re.fullmatch(untrusted_ifc)
                else DeviceInterface.unknown()
            )
            for untrusted_ifc in untrusted_interfaces.split(b":")
            if untrusted_ifc
        ]
'''
assert old in s
s = s.replace(old, new)
open(p, "w").write(s)
if len(sys.argv) > 1 and sys.argv[1] == "tests":
    p = "qubesusbproxy/tests.py"
    s = open(p).read()
    anchor = "    def test_100_device_id_plus(self):\n"
    assert anchor in s
    test = '''    def test_090_invalid_interfaces(self):
        for interfaces in (b":zz0101:", b":E00101:", b":03010100:", b":0301:"):
            with self.subTest(interfaces=interfaces):
                dev = self.usb_device_with_desc(
                    b"1234:5678 m n s", interfaces=interfaces
                )
                self.assertEqual(
                    dev.interfaces,
                    [qubes.device_protocol.DeviceInterface.unknown()],
                )
                self.assertEqual(dev.device_id, "1234:5678:s:?******")
        dev = self.usb_device_with_desc(
            b"1234:5678 m n s", interfaces=b":030101:zz0101:"
        )
        self.assertEqual(dev.device_id, "1234:5678:s:u030101?******")

'''
    s = s.replace(anchor, test + anchor)
    open(p, "w").write(s)
