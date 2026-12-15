import sys
root = sys.argv[1]
p = root + "/qubes/api/admin.py"
s = open(p).read()
for name in ("admin.vm.firewall.Set", "admin.vm.notes.Set"):
    old = '        "%s",\n        wants_arg=False,\n        wants_payload=True,\n' % name
    assert s.count(old) == 1, name
    s = s.replace(old, old.replace("wants_payload=True", "wants_payload=None"))
open(p, "w").write(s)

p = root + "/qubes/tests/api_admin.py"
s = open(p).read()
anchor = "    def test_581_firewall_set_multi(self):\n"
new = '''    def test_580a_firewall_set_empty(self):
        self.vm.firewall.save = unittest.mock.Mock()
        self.vm.firewall.rules = [qubes.firewall.Rule(action="accept")]
        value = self.call_mgmt_func(
            b"admin.vm.firewall.Set", b"test-vm1", b"", b""
        )
        self.assertEqual(self.vm.firewall.rules, [])
        self.assertTrue(self.vm.firewall.save.called)
        self.assertFalse(self.app.save.called)

'''
assert s.count(anchor) == 1
s = s.replace(anchor, new + anchor, 1)
anchor2 = "        # Note with new-line & tab characters\n"
new2 = '''        # Empty note (qvm-notes --delete)
        payload = b""
        self.call_mgmt_func(
            b"admin.vm.notes.Set",
            b"test-vm1",
            payload=payload,
        )
        self.app.domains["test-vm1"].set_notes.assert_called_with("")

'''
assert s.count(anchor2) == 1
s = s.replace(anchor2, new2 + anchor2, 1)
open(p, "w").write(s)
