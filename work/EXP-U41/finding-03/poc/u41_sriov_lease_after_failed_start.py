import os
import tempfile
import unittest
from unittest import mock

import qubes.device_protocol
import qubes.exc
import qubes.ext.sriov
import qubes.tests.vm.dispvm
import qubes.vm.adminvm
import qubes.vm.dispvm
import qubes.vm.qubesvm

VF_DEVICE_ID = "0x8086:0x7d55::p030000"


class TC_U41_LeaseAfterFailedStart(qubes.tests.vm.dispvm.TC_00_DispVM):
    def setUp(self):
        super().setUp()
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        patcher = mock.patch("qubes.utils.SYSFS_BASE", tmp.name)
        patcher.start()
        self.addCleanup(patcher.stop)
        os.makedirs(os.path.join(tmp.name, "devices", "pci0000:00"))
        for function in (1, 2):
            path = os.path.join(
                tmp.name, "bus", "pci", "devices", f"0000:00:02.{function}"
            )
            os.makedirs(path)
            for name, value in (
                ("vendor", "0x8086\n"),
                ("device", "0x7d55\n"),
                ("physfn", ""),
            ):
                with open(
                    os.path.join(path, name), "w", encoding="ascii"
                ) as f_out:
                    f_out.write(value)

        self.app.domains[0] = self.adminvm
        self.adminvm.events_enabled = True
        qubes.ext.sriov.SRIOVPoolExtension()

        def device_get(vm, event, port_id):
            yield qubes.device_protocol.DeviceInfo(
                qubes.device_protocol.Port(vm, port_id, "pci"),
                device_id=VF_DEVICE_ID,
            )

        handlers = qubes.vm.adminvm.AdminVM.__handlers__["device-get:pci"]
        handlers.add(device_get)
        self.addCleanup(handlers.discard, device_get)

        self.appvm.template_for_dispvms = True
        self.appvm.features["sriov-pool"] = "8086:7d55"

    def new_disposable(self):
        if hasattr(self.app.domains, "get_new_unused_dispid"):
            return self.loop.run_until_complete(
                qubes.vm.dispvm.DispVM.from_appvm(self.appvm)
            )
        dispvm = self._from_appvm()
        self.app.domains[dispvm.name] = dispvm
        self.app.domains[dispvm] = dispvm
        return dispvm

    def leased(self, port_id):
        return qubes.ext.sriov.is_in_use(self.app, port_id, "8086", "7d55")

    @mock.patch("os.symlink")
    @mock.patch("os.makedirs")
    @mock.patch("qubes.storage.Storage")
    def test_u41_vf_is_free_after_failed_start(
        self, mock_storage, _mock_makedirs, _mock_symlink
    ):
        mock_storage.return_value.create.side_effect = self.mock_coro
        mock_storage.return_value.remove.side_effect = self.mock_coro
        dispvm = self.new_disposable()
        self.assertEqual(
            [a.port_id for a in dispvm.devices["pci"].get_assigned_devices()],
            ["00_02.1"],
        )
        self.assertTrue(self.leased("00_02.1"))
        self.assertFalse(self.leased("00_02.2"))

        with mock.patch.object(
            qubes.vm.qubesvm.QubesVM,
            "start",
            side_effect=qubes.exc.QubesMemoryError(dispvm),
        ), mock.patch.object(
            dispvm,
            "kill",
            side_effect=qubes.exc.QubesVMNotStartedError(dispvm),
        ), mock.patch.object(
            dispvm, "remove_from_disk", side_effect=self.mock_coro
        ):
            with self.assertRaises(qubes.exc.QubesMemoryError):
                self.loop.run_until_complete(dispvm.start())

        self.assertNotIn(
            dispvm,
            self.app.domains,
            "the disposable whose start failed is still in qubes.xml",
        )
        self.assertFalse(
            self.leased("00_02.1"),
            "the VF of the disposable whose start failed is still leased",
        )


def load_tests(loader, tests, pattern):
    suite = unittest.TestSuite()
    suite.addTest(
        TC_U41_LeaseAfterFailedStart("test_u41_vf_is_free_after_failed_start")
    )
    return suite
