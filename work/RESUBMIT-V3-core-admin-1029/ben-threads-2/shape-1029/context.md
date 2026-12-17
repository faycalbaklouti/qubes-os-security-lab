# Shape review context: QubesOS/qubes-core-admin#1029 revised to `tests: change netvm of a running HVM`

Exact tree to ship: a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc (head d03c14f3cebcf6997166ff2d5fd82547b13e16d6, one commit on `main` fb2b66d8; the PR's current head 5d9c809f is replaced by a force-push).
Writer: Claude Opus 5.5. Patch rounds by GPT 6.3 Astra: round 1 blocking (wording; no live results yet), round 2 clean ("ready after the non-blocking changes"; the one wording change is applied as a message-only amend).

What ben-grande asked (review comments r4947973959 and r4959710479 on #1029): "please write integration tests for normal HVM and for Windows HVM"; "Even if both PRs on vmm-xen amd vmm-xen-stubdom-linux are merged, it is worth it to have regression tests."

The commit adds two tests next to the dynamic netvm tests in `VmNetworkingMixin` (inherited by the IPv6 class), sharing one helper for the switch and one for reading the stubdomain's vif list from XenStore. The emulated-card variant differs only by its kernel options and by asserting that the stubdomain has a vif. The switch helper deletes the test address in the old net qube so only the new one can answer (`ip link set test0 down` doesn't do that: Linux keeps the local route of an address on a downed interface).

Mechanical shape check:
```
INFO tree: a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc (record this hash with the shape review; push only this tree)
INFO size: 0 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 27 test code lines for 0 non-test lines
INFO review-gap: 9.2 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 0 warnings

```
Commit message check:
```
INFO subject: 36 characters; QubesOS/qubes-core-admin subjects: median 44, p90 61
result: 0 failures, 0 warnings

```
Lint (CI container): black and pylint clean (10.00/10) on qubes/tests/integ/network.py and network_ipv6.py.

## Live results (4.3.53 tree + this commit + a lab-only guard, bare metal)

### stock (xen 4.19.6-7, stubdomain 4.3.4-1)
VmNetworking_fedora-44-xfce test_115 test_116 (stock3-v4):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 118.806s
FAILED (failures=1)
```
VmIPv6Networking_fedora-44-xfce test_115 test_116 (stock3-v6):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 121.975s
FAILED (failures=1)
```

### builds of #231 and #78 (xen-libs 4.19.6-7.fix, stubdomain 4.3.4-1.fix)
VmNetworking_fedora-44-xfce test_115 test_116 (fix3-v4):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... ok
Ran 2 tests in 92.997s
OK
```
VmIPv6Networking_fedora-44-xfce test_115 test_116 (fix3-v6):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... ok
Ran 2 tests in 97.396s
OK
```

### stock again
VmNetworking_fedora-44-xfce test_115 test_116 (reverted3-v4):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 117.554s
FAILED (failures=1)
```
VmIPv6Networking_fedora-44-xfce test_115 test_116 (reverted3-v6):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 125.151s
FAILED (failures=1)
```

Superseded runs (earlier versions of the commit, logs kept): the first version failed on every package set while configuring the card (`Error: ipv4: Address already assigned.`); the second passed on stock (`ip link set test0 down` left the old net qube answering).
