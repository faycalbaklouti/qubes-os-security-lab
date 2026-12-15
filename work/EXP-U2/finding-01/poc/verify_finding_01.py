#!/usr/bin/env python3
"""
Defensive invariant verification suite for EXP-U2-01:
Untrusted QubesDB USB interfaces validation, DeviceInterface length enforcement,
and hex case-insensitivity across qubesusbproxy + qubes.device_protocol.
"""
import asyncio
import unittest
from unittest import mock

import qubes.device_protocol
import qubes.exc
import qubes.ext.admin
import qubes.ext.utils
from qubes.device_protocol import (
    DeviceAssignment,
    DeviceCategory,
    DeviceInfo,
    DeviceInterface,
    Port,
    UnknownDevice,
    VirtualDevice,
)
import qubesusbproxy.core3ext


class DummyQDB:
    def __init__(self, data):
        self._data = dict(data)

    def read(self, path):
        return self._data.get(path)

    def list(self, prefix):
        return [k for k in self._data if k.startswith(prefix)]


class DummyDomains(dict):
    def __iter__(self):
        return iter(self.values())


class DummyApp:
    def __init__(self):
        self.domains = DummyDomains()
        self.vmm = mock.Mock(offline_mode=False)


class DummyVM:
    def __init__(self, app, name, qdb_data=None, devices_denied=""):
        self.app = app
        self.name = name
        self.qid = 1 if name != "dom0" else 0
        self.klass = "AdminVM" if name == "dom0" else "AppVM"
        self.uuid = name + "-uuid"
        self.log = mock.Mock()
        self.untrusted_qdb = DummyQDB(qdb_data or {})
        self.devices_denied = devices_denied
        self._assigned = []
        self.devices = {
            "usb": mock.Mock(
                get_assigned_devices=lambda: list(self._assigned),
                __iter__=lambda s: iter(self.fire_event("device-list:usb")),
                __getitem__=lambda s, k: (
                    self.fire_event("device-get:usb", port_id=k)
                    or [UnknownDevice(Port(self, k, "usb"))]
                )[0],
            )
        }
        self.events_enabled = True
        app.domains[name] = self

    def is_running(self):
        return True

    def is_halted(self):
        return False

    def fire_event(self, event, **kwargs):
        if event == "device-list:usb":
            return list(qubesusbproxy.core3ext.USBDeviceExtension.on_device_list_usb(self._usb_ext, self, event))
        if event == "device-get:usb":
            return list(qubesusbproxy.core3ext.USBDeviceExtension.on_device_get_usb(self._usb_ext, self, event, kwargs["port_id"]))
        if event.startswith("device-added:"):
            # Simulate QubesMgmtEventsDispatcher serializing str(device)
            _ = str(kwargs["device"])
        return []

    async def fire_event_async(self, event, **kwargs):
        return self.fire_event(event, **kwargs)

    def __str__(self):
        return self.name

    def __eq__(self, other):
        return isinstance(other, DummyVM) and self.name == other.name

    def __hash__(self):
        return hash(self.name)


class TestExpU2Finding01(unittest.TestCase):
    def test_1_non_hex_qdb_interfaces_does_not_crash_qubesd_or_autoattach(self):
        """Non-hex bytes in untrusted /qubes-usb-devices/<port>/interfaces must
        degrade safely to unknown interface instead of raising ProtocolError
        during on_qdb_change or victim VM on_domain_start auto-attach."""
        app = DummyApp()
        DummyVM(app, "dom0")
        sys_usb = DummyVM(
            app,
            "sys-usb",
            qdb_data={
                "/qubes-usb-devices/1-1/desc": b"1050:0407 Yubico YubiKey 123456",
                "/qubes-usb-devices/1-1/interfaces": b":030101:",
                "/qubes-usb-devices/9-9/desc": b"dead:beef Untrusted Gadget 0001",
                "/qubes-usb-devices/9-9/interfaces": b":GGGGGG:",
            },
        )
        victim = DummyVM(app, "work")
        assign = DeviceAssignment(
            VirtualDevice(
                Port(sys_usb, "*", "usb"), "1050:0407:123456:u030101"
            ),
            frontend_domain=victim,
            mode="auto-attach",
        )
        victim._assigned.append(assign)

        ext = qubesusbproxy.core3ext.USBDeviceExtension()
        for d in app.domains.values():
            d._usb_ext = ext
        ext.attach_and_notify = mock.AsyncMock()

        async def _run():
            ext.on_qdb_change(
                sys_usb,
                "domain-qdb-change:/qubes-usb-devices",
                "/qubes-usb-devices",
            )
            await asyncio.sleep(0)
            self.assertIn("1-1", ext.devices_cache["sys-usb"])
            await ext.on_domain_start(victim, "domain-start")

        asyncio.run(_run())
        self.assertGreaterEqual(ext.attach_and_notify.call_count, 1)

    def test_2_uppercase_hex_interfaces_preserve_category_and_devices_denied(self):
        """Uppercase hex digits in QubesDB interfaces (e.g. E00101 wireless/network
        or 0E0100 camera) must normalize to lowercase so DeviceCategory and
        devices_denied checks cannot be bypassed."""
        loop = asyncio.new_event_loop()
        asyncio.set_event_loop(loop)
        self.addCleanup(loop.close)

        app = DummyApp()
        DummyVM(app, "dom0")
        sys_usb = DummyVM(
            app,
            "sys-usb",
            qdb_data={
                "/qubes-usb-devices/1-2/desc": b"0bda:8153 Realtek Wireless 0001",
                "/qubes-usb-devices/1-2/interfaces": b":E00101:",
            },
        )
        work = DummyVM(app, "work", devices_denied="ue0****")
        dev = qubesusbproxy.core3ext.USBDevice(Port(sys_usb, "1-2", "usb"))

        self.assertEqual(repr(dev.interfaces[0]), "ue00101")
        self.assertNotEqual(dev.interfaces[0].category, DeviceCategory.Other)

        with mock.patch("qrexec.policy.utils.PolicyCache.initialize_watcher"):
            admin_ext = qubes.ext.admin.AdminExtension()
        with self.assertRaises(qubes.exc.PermissionDenied):
            admin_ext.on_device_attach(
                work,
                "admin-permission:admin.vm.device.usb.Attach",
                dest=work,
                arg="sys-usb+1-2",
                device=dev,
                mode="manual",
            )

    def test_3_overlong_interface_token_rejected_and_does_not_bypass_denied(self):
        """Overlong >6-char interface tokens must be rejected by DeviceInterface
        and sanitized to unknown (?******) by USBDevice so 9-char encodings
        cannot bypass devices_denied or break client from_str_bulk()."""
        with self.assertRaises(qubes.exc.ProtocolError):
            DeviceInterface("03010100", devclass="usb")

        app = DummyApp()
        DummyVM(app, "dom0")
        sys_usb = DummyVM(
            app,
            "sys-usb",
            qdb_data={
                "/qubes-usb-devices/1-3/desc": b"1234:5678 BadDev Bad 0001",
                "/qubes-usb-devices/1-3/interfaces": b":03010100:",
            },
        )
        dev = qubesusbproxy.core3ext.USBDevice(Port(sys_usb, "1-3", "usb"))
        serialized = b"1-3:" + dev.device_id.encode() + b" " + dev.serialize()
        deserialized = DeviceInfo.deserialize(serialized, sys_usb, "usb")
        self.assertNotIsInstance(deserialized, UnknownDevice)
        self.assertEqual(len(repr(dev.interfaces[0])), 7)


if __name__ == "__main__":
    unittest.main(verbosity=2)
