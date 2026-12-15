"""Can the paranoid backup restore qube make qubesd assign a PCI device?

85-admin-backup-restore.policy lets the restore qube call admin.vm.feature.Set
and admin.vm.property.Set on the qubes it restores, and no admin.vm.device.*
call. These tests run the real Admin API handlers with that qube as the
caller, then create a disposable from the qube it configured.

Tests 000 and 003 pass when the disposable is created without a PCI device
and fail when it gets one. They are skipped when the disposable can't be
created at all because of QubesOS/qubes-issues#9963.
"""

import os
import tempfile
from unittest import mock

import qubes.api.admin
import qubes.device_protocol
import qubes.exc
import qubes.ext
import qubes.tests
import qubes.tests.vm.appvm
import qubes.tests.vm.dispvm
import qubes.vm.adminvm
import qubes.vm.appvm
import qubes.vm.dispvm
import qubes.vm.templatevm

VF_ID = "0x8086:0x10ca::p020000"


def write(path, content):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="ascii") as f_out:
        f_out.write(content)


class TC_00_SRIOVPoolRestore(qubes.tests.QubesTestCase):
    def setUp(self):
        super().setUp()
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        patcher = mock.patch("qubes.utils.SYSFS_BASE", tmp.name)
        patcher.start()
        self.addCleanup(patcher.stop)
        os.makedirs(os.path.join(tmp.name, "devices", "pci0000:00"))
        for sbdf, device, is_vf in (
            ("0000:00:03.0", "10c9", False),
            ("0000:00:03.1", "10ca", True),
        ):
            path = os.path.join(tmp.name, "bus", "pci", "devices", sbdf)
            write(os.path.join(path, "vendor"), "0x8086\n")
            write(os.path.join(path, "device"), "0x%s\n" % device)
            if is_vf:
                write(os.path.join(path, "physfn"), "")
        self.app = qubes.tests.vm.dispvm.TestApp()
        self.app.save = mock.Mock()
        self.app.pools["default"] = qubes.tests.vm.appvm.TestPool(
            name="default"
        )
        self.app.pools["linux-kernel"] = qubes.tests.vm.appvm.TestPool(
            name="linux-kernel"
        )
        self.app.vmm.offline_mode = True
        self.app.default_dispvm = None
        self.dom0 = self.app.add_new_vm(qubes.vm.adminvm.AdminVM)
        self.app.domains[0] = self.dom0
        self.dom0.events_enabled = True
        self.dom0.add_handler("device-get:pci", self.dom0_vf_info)
        self.addCleanup(
            self.dom0.remove_handler, "device-get:pci", self.dom0_vf_info
        )
        template = self.app.add_new_vm(
            qubes.vm.templatevm.TemplateVM, name="test-template", label="red"
        )
        self.restored = self.app.add_new_vm(
            qubes.vm.appvm.AppVM,
            name="restored-qube",
            template=template,
            label="red",
        )
        self.app.add_new_vm(
            qubes.vm.appvm.AppVM,
            name="restore-mgmt",
            template=template,
            label="red",
        )
        for ext in qubes.ext.get_extensions():
            if hasattr(ext, "policy_cache"):
                self.addCleanup(ext.on_qubes_close, self.app, "qubes-close")
        self.addCleanup(self.cleanup_app)

    def cleanup_app(self):
        for vm in list(self.app.domains):
            vm.close()
        self.app.close()
        self.app.domains.clear()
        self.app.pools.clear()
        del self.dom0, self.restored, self.app

    async def mock_coro(self, *args, **kwargs):
        pass

    @staticmethod
    def dom0_vf_info(subject, event, port_id):
        yield qubes.device_protocol.DeviceInfo(
            qubes.device_protocol.Port(subject, port_id, "pci"),
            device_id=VF_ID,
        )

    def api(self, src, method, arg, payload=b""):
        call = qubes.api.admin.QubesAdminAPI(
            self.app,
            src=src,
            method_name=method,
            dest=b"restored-qube",
            arg=arg,
        )
        handler = {
            b"admin.vm.feature.Set": call.vm_feature_set,
            b"admin.vm.feature.Remove": call.vm_feature_remove,
            b"admin.vm.property.Set": call.vm_property_set,
        }[method]
        try:
            self.loop.run_until_complete(handler(payload))
            return "allowed"
        except qubes.exc.PermissionDenied as err:
            return "PermissionDenied (%s)" % err

    def create_disposable(self):
        orig_getitem = self.app.domains.__getitem__
        with mock.patch.object(
            self.app, "domains", wraps=self.app.domains
        ) as domains:
            domains.configure_mock(
                **{
                    "get_new_unused_dispid": mock.Mock(return_value=42),
                    "__getitem__.side_effect": orig_getitem,
                }
            )
            return self.loop.run_until_complete(
                qubes.vm.dispvm.DispVM.from_appvm(self.restored)
            )

    def restore_then_create_disposable(self, case):
        feature = self.api(
            b"restore-mgmt",
            b"admin.vm.feature.Set",
            b"sriov-pool",
            b"8086:10ca",
        )
        prop = self.api(
            b"restore-mgmt",
            b"admin.vm.property.Set",
            b"template_for_dispvms",
            b"True",
        )
        print("RESULT %s: restore qube sets sriov-pool: %s" % (case, feature))
        print(
            "RESULT %s: restore qube sets template_for_dispvms: %s"
            % (case, prop)
        )
        self.assertTrue(self.restored.template_for_dispvms)
        try:
            disp = self.create_disposable()
        except KeyError as err:
            print(
                "RESULT %s: creating a disposable fails: KeyError %s"
                % (case, err)
            )
            self.skipTest("no disposable: KeyError %s" % err)
        assigned = [
            "%s mode=%s" % (a.port, a.mode.value)
            for a in disp.devices["pci"].get_assigned_devices()
        ]
        print(
            "RESULT %s: disposable %s PCI assignments: %s"
            % (case, disp.name, assigned or "none")
        )
        return assigned

    @mock.patch("os.symlink")
    @mock.patch("os.makedirs")
    @mock.patch("qubes.storage.Storage")
    def test_000_restore_qube_gives_no_device(self, storage, *_mocks):
        storage.return_value.create.side_effect = self.mock_coro
        storage.return_value.remove.side_effect = self.mock_coro
        assigned = self.restore_then_create_disposable("without creator tag")
        self.assertEqual(assigned, [], "the disposable got a PCI device")

    def test_001_dom0_sets_and_removes_pool(self):
        set_result = self.api(
            b"dom0", b"admin.vm.feature.Set", b"sriov-pool", b"8086:10ca"
        )
        remove_result = self.api(
            b"dom0", b"admin.vm.feature.Remove", b"sriov-pool"
        )
        print("RESULT dom0 sets sriov-pool: %s" % set_result)
        print("RESULT dom0 removes sriov-pool: %s" % remove_result)
        self.assertEqual((set_result, remove_result), ("allowed", "allowed"))

    def test_002_restore_qube_sets_other_feature(self):
        result = self.api(
            b"restore-mgmt",
            b"admin.vm.feature.Set",
            b"menu-items",
            b"xterm.desktop",
        )
        print("RESULT restore qube sets menu-items: %s" % result)
        self.assertEqual(result, "allowed")

    @mock.patch("os.symlink")
    @mock.patch("os.makedirs")
    @mock.patch("qubes.storage.Storage")
    def test_003_restored_template_keeps_creator_tag(self, storage, *_mocks):
        storage.return_value.create.side_effect = self.mock_coro
        storage.return_value.remove.side_effect = self.mock_coro
        creator = self.app.add_new_vm(
            qubes.vm.appvm.AppVM,
            name="disp-backup-restore",
            template=self.restored.template,
            label="red",
        )
        self.restored.tags.add("created-by-disp-backup-restore")
        del self.app.domains[creator.name]
        del self.app.domains[creator]
        assigned = self.restore_then_create_disposable("with creator tag")
        self.assertEqual(assigned, [], "the disposable got a PCI device")
