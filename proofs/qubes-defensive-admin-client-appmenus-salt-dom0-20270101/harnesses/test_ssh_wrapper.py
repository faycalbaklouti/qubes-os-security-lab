"""Checks for the salt-ssh wrapper script (ssh-wrapper).

TREE: checkout of qubes-mgmt-salt to test
"""
import importlib.machinery
import importlib.util
import os
import unittest
from unittest import mock

path = os.path.join(os.environ['TREE'], 'ssh-wrapper')
loader = importlib.machinery.SourceFileLoader('ssh_wrapper', path)
spec = importlib.util.spec_from_loader('ssh_wrapper', loader)
wrapper = importlib.util.module_from_spec(spec)
loader.exec_module(wrapper)


class SshWrapperTest(unittest.TestCase):
    def run_heredoc(self, script):
        sent = []
        proc = mock.Mock(returncode=0)
        proc.communicate.side_effect = sent.append
        heredoc = "/bin/sh  << 'EOF'\n" + script + "\nEOF"
        with mock.patch.object(wrapper.subprocess, 'Popen',
                               return_value=proc) as popen:
            self.assertEqual(wrapper.ssh(['test-vm', heredoc]), 0)
        self.assertEqual(popen.call_args.args[0][:2],
                         ['qrexec-client-vm', 'test-vm'])
        return sent[0]

    def test_ascii_heredoc(self):
        sent = self.run_heredoc('echo ok')
        self.assertTrue(sent.endswith(b'echo ok\n'))

    def test_non_ascii_heredoc(self):
        sent = self.run_heredoc('echo \u00e9')
        self.assertTrue(sent.endswith('echo \u00e9\n'.encode('utf-8')))


if __name__ == '__main__':
    unittest.main()
