#!/usr/bin/env python3
"""EXP-U27-ver: apply the reviewed finding-01 change to a qubes-core-admin tree (run in the repo root)."""
import sys

HUNK = '''
        # Timers that end temporary (expire=) firewall rules count only the
        # time the system was awake. Before any qube runs again, drop the
        # rules that expired meanwhile; saving also re-arms the timer for
        # those still valid.
        for vm in self.app.domains:
            if isinstance(vm, qubes.vm.adminvm.AdminVM):
                continue
            if not isinstance(vm, qubes.vm.LocalVM):
                continue
            try:
                if any(rule.expire for rule in vm.firewall.rules):
                    vm.firewall.save()
            except Exception as e:  # pylint: disable=broad-except
                vm.log.warning("Failed to expire firewall rules: %s", str(e))
'''

TEST = '''
    def test_002_suspend_post_expire_firewall_rules(self):
        expiring_vm = self.create_mockvm(features={"qrexec": True})
        expiring_vm.is_running.return_value = True
        expiring_vm.get_power_state.return_value = "Paused"
        expiring_vm.firewall.rules = [mock.Mock(expire=None), mock.Mock()]

        plain_vm = self.create_mockvm(features={"qrexec": True})
        plain_vm.is_running.return_value = True
        plain_vm.get_power_state.return_value = "Paused"
        plain_vm.firewall.rules = [mock.Mock(expire=None)]

        self.domains.update({"expiring": expiring_vm, "plain": plain_vm})

        with mock.patch.object(
            qubes.api.internal,
            "PREVIOUSLY_PAUSED",
            "/tmp/qubes-previously-paused.tmp",
        ):
            ret = self.call_mgmt_func(b"internal.SuspendPost")
        self.assertIsNone(ret)
        expiring_vm.firewall.save.assert_called_once_with()
        plain_vm.firewall.save.assert_not_called()
        # expired rules must be gone before any qube runs again
        calls = [c[0] for c in expiring_vm.mock_calls]
        self.assertLess(calls.index("firewall.save"), calls.index("resume"))
'''

mode = sys.argv[1] if len(sys.argv) > 1 else "all"
if mode in ("all", "code"):
    p = "qubes/api/internal.py"
    s = open(p).read()
    anchor = '''        except OSError:
            previously_paused = []

        coros = []
        # first resume/unpause VMs
'''
    assert s.count(anchor) == 1, "anchor in internal.py"
    s = s.replace(anchor, anchor.replace("\n        coros = []", HUNK + "\n        coros = []", 1))
    open(p, "w").write(s)
if mode in ("all", "test"):
    p = "qubes/tests/api_internal.py"
    s = open(p).read()
    anchor = "\n    def test_010_get_system_info(self):\n"
    assert s.count(anchor) == 1, "anchor in tests"
    s = s.replace(anchor, TEST + anchor, 1)
    anchor = "            remove_preload_excess=mock.Mock(),\n        )\n"
    assert s.count(anchor) == 1, "anchor in create_mockvm"
    s = s.replace(anchor, "            remove_preload_excess=mock.Mock(),\n            firewall=mock.Mock(rules=[]),\n        )\n", 1)
    open(p, "w").write(s)
print("applied", mode)
