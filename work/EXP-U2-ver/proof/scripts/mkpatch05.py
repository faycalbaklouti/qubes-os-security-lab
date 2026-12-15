#!/usr/bin/env python3
"""Add the regression test for finding 05 to a qubes-core-admin-client checkout (cwd), main branch."""
p = "qubesadmin/tests/storage.py"
s = open(p).read()
anchor = "    def test_020_volumes(self):\n"
assert anchor in s
test = '''    def test_013_ephemeral_volatile(self):
        self.app.expected_calls[('dom0', 'admin.pool.List', None, None)] = \\
            b'0\\x00file\\nlvm\\n'
        self.app.expected_calls[('dom0', 'admin.pool.Info', 'file', None)] = \\
            b'0\\x00driver=file\\n' \\
            b'ephemeral_volatile=False\\n'
        self.app.expected_calls[('dom0', 'admin.pool.Info', 'lvm', None)] = \\
            b'0\\x00driver=lvm_thin\\n' \\
            b'ephemeral_volatile=True\\n'
        self.assertIs(self.app.pools['file'].ephemeral_volatile, False)
        self.assertIs(self.app.pools['lvm'].ephemeral_volatile, True)
        self.assertAllCalled()

'''
s = s.replace(anchor, test + anchor, 1)
open(p, "w").write(s)
