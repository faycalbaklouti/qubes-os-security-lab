import sys
p = sys.argv[1] + "/qubes/tests/api_admin.py"
s = open(p).read()
anchor = "    def test_581_firewall_set_multi(self):\n"
new = """    def test_580a_firewall_set_empty(self):
        # Deleting the last rule (qvm-firewall del) sends an empty rule list.
        self.vm.firewall.save = unittest.mock.Mock()
        self.vm.firewall.rules = [qubes.firewall.Rule(action="accept")]
        value = self.call_mgmt_func(
            b"admin.vm.firewall.Set", b"test-vm1", b"", b""
        )
        self.assertEqual(self.vm.firewall.rules, [])
        self.assertTrue(self.vm.firewall.save.called)
        self.assertFalse(self.app.save.called)

"""
assert anchor in s and "test_580a" not in s
open(p, "w").write(s.replace(anchor, new + anchor, 1))
