"""Checks for the qvm Salt module (ext_module_qvm.py).

TREE: checkout of qubes-mgmt-salt-dom0-qvm to test
ADMIN_CLIENT: checkout of qubes-core-admin-client (provides qubesadmin)
SALT_BASE: checkout of qubes-mgmt-salt-base (provides module_utils, nulltype)
"""
import importlib.util
import os
import sys
import unittest
from unittest import mock

sys.path[:0] = [
    os.environ['ADMIN_CLIENT'],
    os.path.join(os.environ['SALT_BASE'], '_modules'),
    os.path.join(os.environ['SALT_BASE'], '_utils'),
]

import qubesadmin  # noqa: E402
import module_utils  # noqa: E402

spec = importlib.util.spec_from_file_location(
    'ext_module_qvm',
    os.path.join(os.environ['TREE'], '_modules', 'ext_module_qvm.py'))
qvm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(qvm)


class CountingFeatures(dict):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.writes = []

    def __setitem__(self, key, value):
        self.writes.append((key, value))
        super().__setitem__(key, value)


class QvmModuleTest(unittest.TestCase):
    def setUp(self):
        self.opts = {'test': False}
        for mod in (qvm, module_utils):
            mod.__opts__ = self.opts
            mod.__salt__ = {}
        self.vm = mock.MagicMock()
        self.vm.name = 'test-vm'
        self.vm.features = CountingFeatures()
        self.backend = mock.MagicMock()
        self.backend.name = 'sys-usb'
        self.app = mock.MagicMock()
        self.app.domains = {'test-vm': self.vm, 'sys-usb': self.backend}
        self.vm.app = self.app
        for patcher in (
                mock.patch.object(qubesadmin, 'Qubes',
                                  return_value=self.app),
                mock.patch.object(module_utils.grp, 'getgrnam',
                                  return_value=mock.Mock(gr_mem=['user']))):
            patcher.start()
            self.addCleanup(patcher.stop)

    def test_detach_unassigns_device(self):
        result = qvm.devices('test-vm', detach=[{'usb:sys-usb:1-1': []}])
        collection = self.vm.devices['usb']
        collection.unassign.assert_called_once()
        assignment = collection.unassign.call_args.args[0]
        self.assertEqual(assignment.port_id, '1-1')
        self.assertEqual(assignment.devclass, 'usb')
        self.assertTrue(result.passed())

    def test_enable_duplicate_service_written_once(self):
        qvm.service('test-vm', enable=['a', 'a', 'a'])
        self.assertEqual(self.vm.features.writes, [('service.a', '1')])


if __name__ == '__main__':
    unittest.main()
