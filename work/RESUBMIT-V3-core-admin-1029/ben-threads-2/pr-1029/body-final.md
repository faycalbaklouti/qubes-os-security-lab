A running HVM that uses its emulated network card keeps sending traffic through its old net qube after a switch (QubesOS/qubes-issues#6829). The libxl change in QubesOS/qubes-vmm-xen#231 and the stubdomain change in QubesOS/qubes-vmm-xen-stubdom-linux#78 fix it. These regression tests check the fix.

Untrusted software in an HVM that uses its emulated network card (no Xen PV network driver) controls that qube's traffic. If the user switches the running HVM to another net qube (for example sys-whonix) or to none, traffic still leaves through the old net qube, bypassing the user's choice. Reproduced on Qubes OS 4.3.2: with stock packages, the emulated-card test fails at the last ping after the switch.

The IPv6 class inherits both tests from `VmNetworkingMixin`. After the switch, each test deletes the address from the old net qube so only the new one can answer the next ping. test_115 checks that the stubdomain has no vif after Linux unplugs the emulated card at boot. test_116 keeps the emulated card in use, routing traffic through the stubdomain's vif. Merge after both fixes, or test_116 will fail.

No Windows test: automatic template discovery skips Windows. A Windows qube with the Qubes Windows Tools network driver lost its address after a switch until `network-setup.exe` ran again (asked about in the review thread).

<details><summary><strong>Testing and verification</strong></summary>

I ran the tests on bare-metal Qubes OS 4.3.2 with xen 4.19.6-7, Linux stubdomain 4.3.4-1 and qubes-core-dom0 4.3.53. They ran from a 4.3.53 tree plus this commit, with qubesd stopped, on the fedora-44-xfce template. On stock packages test_115 passes and test_116 fails at the last ping after the switch. Both tests pass with the two PRs' xen-libs and stubdomain builds. Restoring stock packages reproduces the test_116 failure. `VmIPv6Networking` gave the same results for the IPv4 checks with IPv6 enabled in the qubes. The proof page documents two host adaptations outside this PR. I didn't run other templates (Debian, minimal), the MiniOS stubdomain or Windows.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9d61353dce759448870c1d1c5ecf0464b07a6f76/proofs/QubesOS__qubes-core-admin__netvm-change-tests/README.md

</details>

<details><summary>Stock packages (xen 4.19.6-7, Linux stubdomain 4.3.4-1)</summary>

```
$ python3 -m qubes.tests.run -v qubes.tests.integ.network/VmNetworking_fedora-44-xfce/test_115 …/test_116
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 118.806s
FAILED (failures=1)
```

`VmIPv6Networking_fedora-44-xfce`: the same failure, 2 tests in 121.975s, FAILED (failures=1).

</details>

<details><summary>With the builds of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78</summary>

```
$ python3 -m qubes.tests.run -v qubes.tests.integ.network/VmNetworking_fedora-44-xfce/test_115 …/test_116
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... ok
Ran 2 tests in 92.997s
OK
```

`VmIPv6Networking_fedora-44-xfce`: 2 tests in 97.396s, OK.

</details>

<details><summary>Stock packages again</summary>

```
$ python3 -m qubes.tests.run -v qubes.tests.integ.network/VmNetworking_fedora-44-xfce/test_115 …/test_116
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 117.554s
FAILED (failures=1)
```

`VmIPv6Networking_fedora-44-xfce`: the same failure, 2 tests in 125.151s, FAILED (failures=1).

</details>

QubesOS/qubes-issues#6829

Requires: https://github.com/QubesOS/qubes-vmm-xen/pull/231
Requires: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78

Written with AI assistance: Claude Opus 5.5 wrote the tests and this text, GPT 6.3 Astra reviewed the tests and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.
