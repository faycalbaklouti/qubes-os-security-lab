import asyncio
import os
import tempfile
import unittest
from unittest import mock

import qubes.api.admin
import qubes.device_protocol
import qubes.devices
import qubes.exc
import qubes.ext
import qubes.ext.pci
import qubes.ext.sriov
import qubes.tests
import qubes.tests.vm.appvm
import qubes.tests.vm.dispvm
import qubes.utils
import qubes.vm.adminvm
import qubes.vm.appvm
import qubes.vm.dispvm
import qubes.vm.templatevm

VF_IGPU_ID = "0x8086:0x7d55::p030000"
VF_IGB_ID = "0x8086:0x10ca::p020000"
PF_IGB_ID = "0x8086:0x10c9::p020000"


def _write(path, content):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="ascii") as f:
        f.write(content)


class FakeLibvirtDomain:
    def __init__(self, xml):
        self._xml = xml

    def XMLDesc(self):
        return self._xml


class TC_U41_PR1013_Defects(qubes.tests.QubesTestCase):
    def setUp(self):
        super().setUp()
        qubes.ext.pci._cache_get.cache_clear()
        self.addCleanup(qubes.ext.pci._cache_get.cache_clear)

        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.sysfs = tmp.name
        patcher = mock.patch("qubes.utils.SYSFS_BASE", self.sysfs)
        patcher.start()
        self.addCleanup(patcher.stop)

        os.makedirs(os.path.join(self.sysfs, "devices", "pci0000:00"))
        self._add_root_dev("0000:00:02.0", "8086", "7d55")
        self._add_root_dev("0000:00:02.1", "8086", "7d55", physfn="0000:00:02.0")
        self._add_root_dev("0000:00:02.2", "8086", "7d55", physfn="0000:00:02.0")
        self._add_bridge("0000:00:03.0", secondary_bus=1)
        self._add_bridge_dev("0000:00:03.0", "0000:01:00.0", "8086", "10c9")
        self._add_bridge_dev(
            "0000:00:03.0", "0000:01:10.0", "8086", "10ca", physfn="0000:01:00.0"
        )
        self._add_bridge_dev(
            "0000:00:03.0", "0000:01:10.2", "8086", "10ca", physfn="0000:01:00.0"
        )

        self.app = qubes.tests.vm.dispvm.TestApp()
        self.app.save = mock.Mock()
        self.app.pools["default"] = qubes.tests.vm.appvm.TestPool(name="default")
        self.app.pools["linux-kernel"] = qubes.tests.vm.appvm.TestPool(
            name="linux-kernel"
        )
        self.app.vmm.offline_mode = True
        self.app.default_dispvm = None
        self.adminvm = self.app.add_new_vm(qubes.vm.adminvm.AdminVM)
        self.app.domains[0] = self.adminvm
        self.adminvm.events_enabled = True

        self.template = self.app.add_new_vm(
            qubes.vm.templatevm.TemplateVM, name="test-template", label="red"
        )
        self.appvm = self.app.add_new_vm(
            qubes.vm.appvm.AppVM, name="gpu-dvm", template=self.template, label="red"
        )
        self.appvm.template_for_dispvms = True
        self.mgmt = self.app.add_new_vm(
            qubes.vm.appvm.AppVM,
            name="backup-restore-mgmt",
            template=self.template,
            label="red",
        )
        self.other = self.app.add_new_vm(
            qubes.vm.appvm.AppVM, name="other-vm", template=self.template, label="red"
        )
        self.addCleanup(self._cleanup_app)

        # Ensure extensions are registered exactly once (same as qubesd)
        exts = qubes.ext.get_extensions()
        for e in exts:
            if hasattr(e, 'policy_cache'):
                self.addCleanup(e.on_qubes_close, self.app, 'qubes-close')
        self.sriov_ext = next(e for e in exts if isinstance(e, qubes.ext.sriov.SRIOVPoolExtension))
        self.pci_ext = next(e for e in exts if isinstance(e, qubes.ext.pci.PCIDeviceExtension))

        def device_get(vm, event, port_id):
            if "02." in port_id:
                dev_id = VF_IGPU_ID
            elif "00.0" in port_id:
                dev_id = PF_IGB_ID
            else:
                dev_id = VF_IGB_ID
            yield qubes.device_protocol.DeviceInfo(
                qubes.device_protocol.Port(vm, port_id, "pci"),
                device_id=dev_id,
            )

        self._orig_devget = set(
            qubes.vm.LocalVM.__handlers__["device-get:pci"]
        )
        qubes.vm.LocalVM.__handlers__["device-get:pci"].clear()
        qubes.vm.LocalVM.__handlers__["device-get:pci"].add(device_get)

        def restore_devget():
            qubes.vm.LocalVM.__handlers__["device-get:pci"].clear()
            qubes.vm.LocalVM.__handlers__["device-get:pci"].update(
                self._orig_devget
            )

        self.addCleanup(restore_devget)

    def _cleanup_app(self):
        for vm in (self.template, self.appvm, self.mgmt, self.other):
            vm.close()
        self.app.close()
        self.app.domains.clear()
        self.app.pools.clear()
        del self.template, self.appvm, self.mgmt, self.other, self.adminvm, self.app

    async def mock_coro(self, *args, **kwargs):
        pass

    def _add_root_dev(self, sbdf, vendor, device, physfn=None):
        real = os.path.join(self.sysfs, "devices", "pci0000:00", sbdf)
        _write(os.path.join(real, "vendor"), f"0x{vendor}\n")
        _write(os.path.join(real, "device"), f"0x{device}\n")
        link = os.path.join(self.sysfs, "bus", "pci", "devices", sbdf)
        os.makedirs(os.path.dirname(link), exist_ok=True)
        os.symlink(os.path.relpath(real, os.path.dirname(link)), link)
        if physfn:
            os.symlink(f"../{physfn}", os.path.join(real, "physfn"))

    def _add_bridge(self, sbdf, secondary_bus):
        real = os.path.join(self.sysfs, "devices", "pci0000:00", sbdf)
        _write(os.path.join(real, "secondary_bus_number"), f"{secondary_bus}\n")
        link = os.path.join(self.sysfs, "bus", "pci", "devices", sbdf)
        os.makedirs(os.path.dirname(link), exist_ok=True)
        os.symlink(os.path.relpath(real, os.path.dirname(link)), link)

    def _add_bridge_dev(self, bridge_sbdf, sbdf, vendor, device, physfn=None):
        real = os.path.join(
            self.sysfs, "devices", "pci0000:00", bridge_sbdf, sbdf
        )
        _write(os.path.join(real, "vendor"), f"0x{vendor}\n")
        _write(os.path.join(real, "device"), f"0x{device}\n")
        link = os.path.join(self.sysfs, "bus", "pci", "devices", sbdf)
        os.makedirs(os.path.dirname(link), exist_ok=True)
        os.symlink(os.path.relpath(real, os.path.dirname(link)), link)
        if physfn:
            os.symlink(f"../{physfn}", os.path.join(real, "physfn"))

    def _new_dispvm(self, dispid=42):
        orig_domains = self.app.domains
        orig_getitem = orig_domains.__getitem__
        with mock.patch.object(
            self.app, "domains", wraps=orig_domains
        ) as mock_domains:
            mock_domains.configure_mock(
                **{
                    "get_new_unused_dispid": mock.Mock(return_value=dispid),
                    "__getitem__.side_effect": orig_getitem,
                    "__iter__.side_effect": lambda: iter(orig_domains),
                }
            )
            return self.loop.run_until_complete(
                qubes.vm.dispvm.DispVM.from_appvm(self.appvm)
            )

    def test_01_non_dom0_feature_set_sriov_pool_blocked(self):
        api = qubes.api.admin.QubesAdminAPI(
            self.app,
            src=b"backup-restore-mgmt",
            method_name=b"admin.vm.feature.Set",
            dest=b"gpu-dvm",
            arg=b"sriov-pool",
        )
        with self.assertRaises(qubes.exc.PermissionDenied):
            self.loop.run_until_complete(api.vm_feature_set(b"8086:7d55"))

    @mock.patch("os.symlink")
    @mock.patch("os.makedirs")
    @mock.patch("qubes.storage.Storage")
    def test_02_vf_skipped_when_physfn_assigned_to_qube(
        self, mock_storage, _m1, _m2
    ):
        mock_storage.return_value.create.side_effect = self.mock_coro
        mock_storage.return_value.remove.side_effect = self.mock_coro
        self.appvm.features["sriov-pool"] = "8086:7d55"
        pf_dev = qubes.device_protocol.VirtualDevice(
            qubes.device_protocol.Port(self.adminvm, "00_02.0", "pci"),
            VF_IGPU_ID,
        )
        self.loop.run_until_complete(
            self.other.devices["pci"].assign(
                qubes.device_protocol.DeviceAssignment(pf_dev, mode="required")
            )
        )
        with self.assertRaises(qubes.exc.QubesException):
            self._new_dispvm()

    def test_03_holds_wildcard_device_id_star(self):
        ass = qubes.device_protocol.DeviceAssignment(
            qubes.device_protocol.VirtualDevice(
                qubes.device_protocol.Port(self.adminvm, "*", "pci"), "*"
            ),
            mode="required",
        )
        self.loop.run_until_complete(self.other.devices["pci"].assign(ass))
        self.assertTrue(
            qubes.ext.sriov.is_in_use(self.app, "00_02.1", "8086", "7d55")
        )

    def test_04_holds_legacy_sbdf_vs_bridge_path(self):
        pci_dev = qubes.ext.pci.PCIDevice(
            qubes.device_protocol.Port(self.adminvm, "01_10.0", "pci")
        )
        self.assertEqual(pci_dev.libvirt_name, "pci_0000_01_10_0")
        ass = qubes.device_protocol.DeviceAssignment(
            qubes.device_protocol.VirtualDevice(
                qubes.device_protocol.Port(self.adminvm, "01_10.0", "pci"),
                VF_IGB_ID,
            ),
            mode="required",
        )
        self.loop.run_until_complete(self.other.devices["pci"].assign(ass))
        self.assertEqual(
            qubes.ext.sriov.find_virtual_functions("8086", "10ca"),
            ["00_03.0-00_10.0", "00_03.0-00_10.2"],
        )
        self.assertTrue(
            qubes.ext.sriov.is_in_use(
                self.app, "00_03.0-00_10.0", "8086", "10ca"
            )
        )

    def test_05_disappeared_bridge_vf_does_not_crash_is_in_use(self):
        xml = (
            "<domain><devices>"
            "<hostdev type='pci'>"
            "<source><address domain='0x0000' bus='0x01' slot='0x10' function='0x0'/></source>"
            "</hostdev></devices></domain>"
        )
        os.unlink(
            os.path.join(self.sysfs, "bus", "pci", "devices", "0000:01:10.0")
        )
        with mock.patch.object(
            self.other, "is_running", return_value=True
        ), mock.patch.object(
            type(self.other),
            "libvirt_domain",
            new_callable=mock.PropertyMock,
            return_value=FakeLibvirtDomain(xml),
        ):
            res = qubes.ext.sriov.is_in_use(
                self.app, "00_03.0-00_10.2", "8086", "10ca"
            )
            self.assertFalse(res)

    def test_06_cache_get_does_not_permanently_poison_new_vf(self):
        sec_bus = os.path.join(
            self.sysfs,
            "devices",
            "pci0000:00",
            "0000:00:03.0",
            "secondary_bus_number",
        )
        os.unlink(sec_bus)
        qubes.vm.LocalVM.__handlers__["device-get:pci"].clear()
        qubes.vm.LocalVM.__handlers__["device-get:pci"].update(self._orig_devget)
        self.app.vmm.offline_mode = False
        first = self.adminvm.devices["pci"]["00_03.0-00_10.0"]
        self.assertIsInstance(first, qubes.device_protocol.UnknownDevice)

        _write(sec_bus, "1\n")
        second = self.adminvm.devices["pci"]["00_03.0-00_10.0"]
        self.assertNotIsInstance(second, qubes.device_protocol.UnknownDevice)

    def test_07a_pre_start_blocks_pf_while_vf_running(self):
        vf_ass = qubes.device_protocol.DeviceAssignment(
            qubes.device_protocol.VirtualDevice(
                qubes.device_protocol.Port(self.adminvm, "00_02.1", "pci"),
                VF_IGPU_ID,
            ),
            mode="required",
        )
        pf_ass = qubes.device_protocol.DeviceAssignment(
            qubes.device_protocol.VirtualDevice(
                qubes.device_protocol.Port(self.adminvm, "00_02.0", "pci"),
                VF_IGPU_ID,
            ),
            mode="required",
        )
        self.loop.run_until_complete(self.appvm.devices["pci"].assign(vf_ass))
        self.loop.run_until_complete(self.other.devices["pci"].assign(pf_ass))

        with mock.patch.object(
            self.appvm, "is_running", return_value=True
        ), mock.patch.object(
            self.appvm.devices["pci"], "get_attached_devices", return_value=[]
        ), mock.patch.object(
            qubes.ext.pci.PCIDeviceExtension, "bind_pci_to_pciback"
        ) as bind_mock:
            with self.assertRaises(qubes.exc.QubesException):
                self.loop.run_until_complete(
                    self.other.fire_event_async("domain-pre-start")
                )
            bind_mock.assert_not_called()

    def test_07b_pre_start_blocks_vf_while_pf_running(self):
        pf_ass = qubes.device_protocol.DeviceAssignment(
            qubes.device_protocol.VirtualDevice(
                qubes.device_protocol.Port(self.adminvm, "00_02.0", "pci"),
                VF_IGPU_ID,
            ),
            mode="required",
        )
        vf_ass = qubes.device_protocol.DeviceAssignment(
            qubes.device_protocol.VirtualDevice(
                qubes.device_protocol.Port(self.adminvm, "00_02.1", "pci"),
                VF_IGPU_ID,
            ),
            mode="required",
        )
        self.loop.run_until_complete(self.appvm.devices["pci"].assign(pf_ass))
        self.loop.run_until_complete(self.other.devices["pci"].assign(vf_ass))

        with mock.patch.object(
            self.appvm, "is_running", return_value=True
        ), mock.patch.object(
            self.appvm.devices["pci"], "get_attached_devices", return_value=[]
        ), mock.patch.object(
            qubes.ext.pci.PCIDeviceExtension, "bind_pci_to_pciback"
        ) as bind_mock:
            with self.assertRaises(qubes.exc.QubesException):
                self.loop.run_until_complete(
                    self.other.fire_event_async("domain-pre-start")
                )
            bind_mock.assert_not_called()

    def test_08_preload_refused_with_sriov_pool(self):
        self.appvm.features["sriov-pool"] = "8086:7d55"
        dispvm = qubes.vm.dispvm.DispVM(
            self.app, None, qid=10, dispid=43, template=self.appvm, auto_cleanup=True
        )
        with self.assertRaises(qubes.exc.QubesException):
            self.loop.run_until_complete(
                self.sriov_ext.on_domain_dispvm_created(
                    dispvm, "domain-dispvm-created", preload=True
                )
            )
        self.assertEqual(
            list(dispvm.devices["pci"].get_assigned_devices()), []
        )

    def test_09_dom0_feature_set_sriov_pool_allowed(self):
        api = qubes.api.admin.QubesAdminAPI(
            self.app,
            src=b"dom0",
            method_name=b"admin.vm.feature.Set",
            dest=b"gpu-dvm",
            arg=b"sriov-pool",
        )
        self.loop.run_until_complete(api.vm_feature_set(b"8086:7d55"))
        self.assertEqual(self.appvm.features["sriov-pool"], "8086:7d55")

    def test_10_non_dom0_feature_remove_sriov_pool_blocked(self):
        self.appvm.features["sriov-pool"] = "8086:7d55"
        api = qubes.api.admin.QubesAdminAPI(
            self.app,
            src=b"backup-restore-mgmt",
            method_name=b"admin.vm.feature.Remove",
            dest=b"gpu-dvm",
            arg=b"sriov-pool",
        )
        with self.assertRaises(qubes.exc.PermissionDenied):
            self.loop.run_until_complete(api.vm_feature_remove(b""))
