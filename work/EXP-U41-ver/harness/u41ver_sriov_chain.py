# EXP-U41-ver: does a qube that may only set features and properties of another qube
# (the paranoid backup restore qube under 85-admin-backup-restore.policy) end up
# deciding a PCI assignment once PR #1013 is applied? Runs real qubesd code paths:
# QubesAdminAPI.vm_feature_set / vm_property_set from a non-dom0 source, then
# DispVM.from_appvm() on the qube it configured.
import os
import tempfile
from unittest import mock

import qubes.api.admin
import qubes.device_protocol
import qubes.exc
import qubes.ext
import qubes.ext.pci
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


class TC_U41VER_SRIOV_Chain(qubes.tests.QubesTestCase):
    def setUp(self):
        super().setUp()
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        sysfs = tmp.name
        patcher = mock.patch("qubes.utils.SYSFS_BASE", sysfs)
        patcher.start()
        self.addCleanup(patcher.stop)
        os.makedirs(os.path.join(sysfs, "devices", "pci0000:00"))
        for sbdf, device, vf in (("0000:00:03.0", "10c9", False),
                                 ("0000:00:03.1", "10ca", True)):
            path = os.path.join(sysfs, "bus", "pci", "devices", sbdf)
            write(os.path.join(path, "vendor"), "0x8086\n")
            write(os.path.join(path, "device"), "0x%s\n" % device)
            if vf:
                write(os.path.join(path, "physfn"), "")
        self.app = qubes.tests.vm.dispvm.TestApp()
        self.app.save = mock.Mock()
        self.app.pools["default"] = qubes.tests.vm.appvm.TestPool(name="default")
        self.app.pools["linux-kernel"] = qubes.tests.vm.appvm.TestPool(name="linux-kernel")
        self.app.vmm.offline_mode = True
        self.app.default_dispvm = None
        self.dom0 = self.app.add_new_vm(qubes.vm.adminvm.AdminVM)
        self.app.domains[0] = self.dom0
        self.dom0.events_enabled = True
        self.dom0.add_handler("device-get:pci", self.dom0_vf_info)
        self.addCleanup(self.dom0.remove_handler, "device-get:pci", self.dom0_vf_info)
        template = self.app.add_new_vm(
            qubes.vm.templatevm.TemplateVM, name="test-template", label="red")
        self.restored = self.app.add_new_vm(
            qubes.vm.appvm.AppVM, name="restored-qube", template=template, label="red")
        self.app.add_new_vm(
            qubes.vm.appvm.AppVM, name="restore-mgmt", template=template, label="red")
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
            qubes.device_protocol.Port(subject, port_id, "pci"), device_id=VF_ID)

    def api(self, src, method, arg, payload):
        call = qubes.api.admin.QubesAdminAPI(
            self.app, src=src, method_name=method, dest=b"restored-qube", arg=arg)
        handler = {b"admin.vm.feature.Set": call.vm_feature_set,
                   b"admin.vm.property.Set": call.vm_property_set}[method]
        try:
            self.loop.run_until_complete(handler(payload))
            return "allowed"
        except qubes.exc.PermissionDenied as err:
            return "PermissionDenied (%s)" % err

    @mock.patch("os.symlink")
    @mock.patch("os.makedirs")
    @mock.patch("qubes.storage.Storage")
    def test_000_restore_qube_decides_pci_assignment(self, storage, _mkdirs, _symlink):
        storage.return_value.create.side_effect = self.mock_coro
        storage.return_value.remove.side_effect = self.mock_coro
        res_feature = self.api(b"restore-mgmt", b"admin.vm.feature.Set",
                               b"sriov-pool", b"8086:10ca")
        res_prop = self.api(b"restore-mgmt", b"admin.vm.property.Set",
                            b"template_for_dispvms", b"True")
        print("U41VER restore-mgmt admin.vm.feature.Set+sriov-pool: %s" % res_feature)
        print("U41VER restore-mgmt admin.vm.property.Set+template_for_dispvms: %s" % res_prop)
        print("U41VER restored-qube features: %s template_for_dispvms=%s" % (
            dict(self.restored.features), self.restored.template_for_dispvms))
        if not self.restored.template_for_dispvms:
            self.fail("restore-mgmt could not make the qube a disposable template")
        orig_getitem = self.app.domains.__getitem__
        with mock.patch.object(self.app, "domains", wraps=self.app.domains) as domains:
            domains.configure_mock(**{
                "get_new_unused_dispid": mock.Mock(return_value=42),
                "__getitem__.side_effect": orig_getitem,
            })
            disp = self.loop.run_until_complete(
                qubes.vm.dispvm.DispVM.from_appvm(self.restored))
        assigned = ["%s mode=%s" % (a.port, a.mode.value)
                    for a in disp.devices["pci"].get_assigned_devices()]
        print("U41VER disposable %s PCI assignments: %s" % (
            disp.name, assigned or "none"))

    def test_001_dom0_can_set_sriov_pool(self):
        print("U41VER dom0 admin.vm.feature.Set+sriov-pool: %s" % self.api(
            b"dom0", b"admin.vm.feature.Set", b"sriov-pool", b"8086:10ca"))
