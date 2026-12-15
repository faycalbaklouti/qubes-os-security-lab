#!/usr/bin/env python3
"""
Defensive invariant verification suite for EXP-U2-03:
AssignmentMode.REQUIRED block device assignments must enforce backend read-only
mode (device.mode == "r"), prevent simultaneous attachment to two running VMs
(DeviceAlreadyAttached), validate options on device-pre-assign:block, and record
devices_cache entries.
"""
import os
import pathlib
import unittest
from unittest import mock

import jinja2
import lxml.etree

import qubes.device_protocol
import qubes.exc
import qubes.ext.block
from qubes.device_protocol import DeviceAssignment, Port, VirtualDevice

REPO_DIR = pathlib.Path(
    os.environ.get(
        "QUBES_CORE_ADMIN_DIR",
        "/srv/qubes-lab/repos/qubes-core-admin",
    )
)


class DummyQDB:
    def __init__(self, data):
        self._data = dict(data)

    def read(self, path):
        return self._data.get(path)

    def list(self, prefix):
        return [k for k in self._data if k.startswith(prefix)]


class TestExpU2Finding03(unittest.TestCase):
    def _make_env_and_vms(self, mode=b"r", already_attached_to_vm1=False):
        env = jinja2.Environment(
            loader=jinja2.FileSystemLoader([str(REPO_DIR / "templates")]),
            undefined=jinja2.StrictUndefined,
            autoescape=True,
        )
        app = mock.Mock()
        app.env = env
        dom0 = mock.Mock()
        dom0.name = "dom0"
        dom0.is_running.return_value = True
        dom0.libvirt_domain.XMLDesc.return_value = "<domain><devices/></domain>"

        back = mock.Mock()
        back.app = app
        back.name = "sys-usb"
        back.is_running.return_value = True
        back.libvirt_domain.XMLDesc.return_value = "<domain><devices/></domain>"
        back.untrusted_qdb = DummyQDB(
            {
                "/qubes-block-devices/sda/desc": b"Flash_Drive (RO_MEDIA)",
                "/qubes-block-devices/sda/size": b"1048576",
                "/qubes-block-devices/sda/mode": mode,
            }
        )
        back.features.check_with_template.return_value = "4.3"

        vm1 = mock.Mock()
        vm1.app = app
        vm1.name = "vm1"
        vm1.is_running.return_value = already_attached_to_vm1
        if already_attached_to_vm1:
            vm1.libvirt_domain.XMLDesc.return_value = """
            <domain type="xen"><devices>
              <disk type="block" device="disk">
                <driver name="phy"/>
                <source dev="/dev/sda"/>
                <target dev="xvdi"/>
                <backenddomain name="sys-usb"/>
              </disk>
            </devices></domain>
            """
        else:
            vm1.libvirt_domain.XMLDesc.return_value = "<domain><devices/></domain>"

        vm2 = mock.Mock()
        vm2.app = app
        vm2.name = "vm2"
        vm2.kernel = "6.18"
        vm2.is_running.return_value = False
        vm2.libvirt_domain.XMLDesc.return_value = "<domain><devices/></domain>"

        class DomainsDict(dict):
            def __iter__(self):
                return iter([dom0, back, vm1, vm2])

        app.domains = DomainsDict(
            {0: dom0, "dom0": dom0, "sys-usb": back, "vm1": vm1, "vm2": vm2}
        )

        dev = qubes.ext.block.BlockDevice(Port(back, "sda", "block"))
        back.devices = {"block": {"sda": dev}}
        return env, app, back, vm1, vm2, dev

    def test_1_required_readonly_block_device_renders_readonly_in_block_xml(self):
        env, _app, _back, _vm1, vm2, dev = self._make_env_and_vms(mode=b"r")
        xml_str = env.get_template("libvirt/devices/block.xml").render(
            device=dev,
            vm=vm2,
            options={},
            dd=["e", "f", "g", "h", "i"],
            counter={"i": 4},
        )
        parsed = lxml.etree.fromstring(xml_str)
        self.assertIsNotNone(
            parsed.find("readonly"),
            f"Read-only block device rendered without <readonly/>:\n{xml_str}",
        )

    def test_2_assign_rejects_invalid_options_and_rw_on_ro_device(self):
        _env, _app, _back, _vm1, vm2, dev = self._make_env_and_vms(mode=b"r")
        ext = qubes.ext.block.BlockDeviceExtension()
        self.assertTrue(
            hasattr(ext, "on_device_pre_assign_block"),
            "BlockDeviceExtension lacks device-pre-assign:block handler",
        )
        with self.assertRaises(qubes.exc.QubesValueError):
            ext.on_device_pre_assign_block(
                vm2,
                "device-pre-assign:block",
                device=dev,
                options={"frontend-dev": "../../etc/passwd"},
            )
        with self.assertRaises(qubes.exc.QubesValueError):
            ext.on_device_pre_assign_block(
                vm2,
                "device-pre-assign:block",
                device=dev,
                options={"read-only": "no"},
            )

    def test_3_required_block_device_already_attached_to_another_vm_rejected_pre_spawn(self):
        _env, _app, _back, _vm1, vm2, dev = self._make_env_and_vms(
            mode=b"w", already_attached_to_vm1=True
        )
        assign = DeviceAssignment(
            VirtualDevice(dev.port, dev.device_id),
            frontend_domain=vm2,
            mode="required",
        )
        vm2.devices = {
            "block": mock.Mock(
                get_assigned_devices=lambda required_only=False: [assign]
            )
        }
        ext = qubes.ext.block.BlockDeviceExtension()
        ext.devices_cache = {"sys-usb": {}}
        self.assertTrue(
            hasattr(ext, "on_domain_pre_spawn"),
            "BlockDeviceExtension lacks domain-pre-spawn check for required block devices",
        )
        with self.assertRaises(qubes.exc.DeviceAlreadyAttached):
            ext.on_domain_pre_spawn(vm2, "domain-pre-spawn")


if __name__ == "__main__":
    unittest.main(verbosity=2)
