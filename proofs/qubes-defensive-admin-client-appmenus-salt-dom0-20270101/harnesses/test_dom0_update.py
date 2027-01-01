"""Checks for the dom0 pkg Salt module (qubes_dom0_update.py).

TREE: checkout of qubes-mgmt-salt-dom0-update to test
"""
import importlib.util
import os
import unittest
from unittest import mock

from salt.exceptions import CommandExecutionError

spec = importlib.util.spec_from_file_location(
    'qubes_dom0_update',
    os.path.join(os.environ['TREE'], '_modules', 'qubes_dom0_update.py'))
pkg = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pkg)

UPDATES = (
    'xen-hypervisor.x86_64 4.19.6-10.fc41 qubes-dom0-cached\n'
    'kernel.x86_64 6.12.4-1.fc41 qubes-dom0-cached\n'
)


class Dom0UpdateModuleTest(unittest.TestCase):
    def setUp(self):
        pkg.__opts__ = {'test': False}
        pkg.__grains__ = {'osarch': 'x86_64'}
        pkg.__context__ = {}
        pkg.__salt__ = {}

    def test_trailing_reset_sequence_is_removed(self):
        output = pkg._sanitize_output('\033[0;34m' + UPDATES + '\033[0m\n')
        self.assertEqual(output, UPDATES + '\n')

    def test_failed_latest_version_raises_command_error(self):
        failed = {'retcode': 1, 'stdout': '', 'stderr': 'no route to UpdateVM'}
        with mock.patch.object(pkg, 'list_pkgs', return_value={}), \
                mock.patch.object(pkg, '_call_yum', return_value=failed), \
                mock.patch.object(pkg.salt.utils.pkg, 'check_refresh',
                                  return_value=False):
            with self.assertRaises(CommandExecutionError) as exc:
                pkg.latest_version('xen-hypervisor')
        self.assertIn('no route to UpdateVM', str(exc.exception))


if __name__ == '__main__':
    unittest.main()
