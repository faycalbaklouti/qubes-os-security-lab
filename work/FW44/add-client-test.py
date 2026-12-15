import sys
p = sys.argv[1] + "/qubesadmin/tests/tools/qvm_firewall.py"
s = open(p).read()
anchor = "    def test_030_reset(self):\n"
new = '''    def test_022_del_last_rule(self):
        self.app.expected_calls[('test-vm', 'admin.vm.firewall.Get',
                None, None)] = \\
            b'0\\0action=accept\\n'
        self.app.expected_calls[('test-vm', 'admin.vm.firewall.Set', None,
            b'')] = b'0\\0'
        qubesadmin.tools.qvm_firewall.main(
            ['test-vm', 'del', '--rule-no', '0'],
            app=self.app
        )
        self.assertAllCalled()

'''
assert s.count(anchor) == 1 and "test_022" not in s
open(p, "w").write(s.replace(anchor, new + anchor, 1))
