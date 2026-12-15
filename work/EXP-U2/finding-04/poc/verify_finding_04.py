#!/usr/bin/env python3
"""
Defensive invariant verification for EXP-U2-04:
qubes.storage.Storage._is_already_attached() and Storage.detach() on main
must match the real volume.vid (not the literal string "$vid") and pass the
enclosing <disk> element (not <source/>) to libvirt_domain.detachDevice().
"""
import unittest
from unittest import mock

import lxml.etree
import qubes.storage


class TestExpU2Finding04(unittest.TestCase):
    def _make_storage_and_vol(self):
        vm = mock.Mock(volume_config={})
        vm.is_running.return_value = True
        vm.libvirt_domain.XMLDesc.return_value = """
        <domain type="xen">
          <devices>
            <disk type="block" device="disk">
              <driver name="phy"/>
              <source dev="/dev/qubes_dom0/vm-work-extra"/>
              <target dev="xvdi"/>
            </disk>
          </devices>
        </domain>
        """
        vol = mock.Mock()
        vol.vid = "qubes_dom0/vm-work-extra"
        vol.domain = None
        return qubes.storage.Storage(vm), vm, vol

    def test_1_is_already_attached_detects_attached_volume(self):
        storage, vm, vol = self._make_storage_and_vol()
        self.assertTrue(
            storage._is_already_attached(vol),
            "_is_already_attached() returned False for an already-attached volume!",
        )
        storage.attach(vol)
        vm.libvirt_domain.attachDevice.assert_not_called()

    def test_2_detach_locates_volume_and_passes_disk_element_to_libvirt(self):
        storage, vm, vol = self._make_storage_and_vol()
        storage.detach(vol)
        vm.libvirt_domain.detachDevice.assert_called_once()
        detached_xml = vm.libvirt_domain.detachDevice.call_args[0][0]
        elem = lxml.etree.fromstring(detached_xml)
        self.assertEqual(
            elem.tag,
            "disk",
            f"detachDevice() received <{elem.tag}> instead of <disk>: {detached_xml!r}",
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
