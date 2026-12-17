Title: tests: change netvm of a running HVM [sec:mid]

A running HVM that uses its emulated network card keeps sending traffic through its old net qube after a switch (QubesOS/qubes-issues#6829). QubesOS/qubes-vmm-xen#231 (libxl) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (the Linux stubdomain) fix it; this PR adds the regression tests.

Untrusted software in an HVM that uses its emulated network card (no Xen PV network driver) controls that qube's traffic. The user may switch such a running qube to another net qube, for example sys-whonix or a VPN qube, or to none. The traffic still leaves through the old net qube, so the user's choice of net qube is bypassed. Precondition: the HVM uses its emulated card and its net qube changes while it runs. I showed it on Qubes OS 4.3.2. On stock packages the new emulated-card test fails at its last ping after the switch, in both the IPv4 and the IPv6 test class.

The commit adds two tests to `VmNetworkingMixin`, next to the dynamic attach tests, so the IPv6 class inherits them. Each test starts an HVM and pings the test address. Then it switches the HVM to the second test net qube, deletes the test address in the old one and pings again, so only the new net qube can answer. test_115 uses a normal Linux HVM. Linux unplugs the emulated card at boot, so the traffic uses the HVM's own vif, and the test checks that the stubdomain has no vif. test_116 boots the same HVM with `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`, so Linux keeps and uses the emulated card. Its traffic goes through the stubdomain's vif, and the test checks that this vif exists. test_116 fails without the two fix PRs, so this PR should merge after them.

There is no Windows test: the suite skips Windows templates when it finds templates by itself, and a Windows qube with the Qubes Windows Tools network driver lost its address after a switch until `network-setup.exe` ran again (I asked about this in the review thread).

<details><summary><strong>Testing and verification</strong></summary>

I ran the tests on bare-metal Qubes OS 4.3.2 with xen 4.19.6-7, Linux stubdomain 4.3.4-1 and qubes-core-dom0 4.3.53. They ran from a 4.3.53 tree plus this commit, with qubesd stopped, on the fedora-44-xfce template. On stock packages test_115 passes and test_116 fails at the last ping after the switch. With the xen-libs and stubdomain builds of the two fix PRs both tests pass, and on stock packages again test_116 fails the same way. The inherited `VmIPv6Networking` class runs the same IPv4 checks with IPv6 enabled in the qubes, and it gave the same results. The host needed two lab-only adaptations that are not part of this PR, and they are on the proof page. I didn't run other templates (Debian, minimal), the MiniOS stubdomain or Windows.

Proof: PROOF_URL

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

Written with AI assistance: Claude Opus 5.5 wrote the tests, WRITER_MODEL wrote this text, GPT 6.3 Astra reviewed the tests and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.
