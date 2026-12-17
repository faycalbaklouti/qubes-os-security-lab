# Facts for the new body of QubesOS/qubes-core-admin#1029 (pr-revision, force-push of branch fix/hvm-stubdom-netvm-change)

Input for prose_writer.py, not a text to post. Written 17 Dec 2026 by Claude Opus 5.5 from `main` fb2b66d8 and the branch fix/hvm-stubdom-netvm-change (one commit d03c14f3, tree a5de6b3f).

## Title, exactly

tests: change netvm of a running HVM [sec:mid]

## Lead (visible, first sentence)

A running HVM that uses its emulated network card keeps sending traffic through its old net qube after a switch (QubesOS/qubes-issues#6829). QubesOS/qubes-vmm-xen#231 (libxl) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (the Linux stubdomain) fix it; this PR adds the regression tests.

## Security grounds (visible, first paragraph, in the project's form)

Untrusted software in an HVM that uses its emulated network card (no Xen PV network driver) controls that qube's traffic. When the user switches such a running qube to another net qube, for example sys-whonix or a VPN qube, or to none, the traffic keeps leaving through the old net qube, so the user's choice of net qube is bypassed. Precondition: the HVM runs on its emulated card and its net qube changes while it runs. Shown on Qubes OS 4.3.2: on stock packages the new emulated-card test fails at its last ping, after the switch (in both the IPv4 and the IPv6 test class).

## What the commit adds (visible)

- Two integration tests in `VmNetworkingMixin` (qubes/tests/integ/network.py, next to the dynamic attach tests), also inherited by the IPv6 class. Each starts an HVM, pings a test address, switches the HVM to the second test net qube, deletes the test address in the old one, and pings again with the existing deadline loop, so only the new net qube can answer.
- `test_115`: a normal Linux HVM. Linux unplugs the emulated card at boot and uses the Xen PV network driver, so the traffic uses the HVM's own vif; the test checks that the stubdomain has no vif.
- `test_116`: the same HVM with `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`, so it keeps and uses the emulated card and its traffic goes through the stubdomain's vif; the test checks that the stubdomain has a vif.
- `test_116` fails without QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 (`Requires:` lines), so it should merge after them.

## Limitation (visible, one sentence)

No Windows test: the suite skips Windows templates when it finds templates by itself, and a Windows qube with the Qubes Windows Tools network driver lost its address after a switch until `network-setup.exe` ran again (asked in the review thread).

## Testing and verification (fold)

- Bare-metal Qubes OS 4.3.2, xen 4.19.6-7, Linux stubdomain 4.3.4-1, qubes-core-dom0 4.3.53; the tests ran from a 4.3.53 tree plus this commit on PYTHONPATH with qubesd stopped, template fedora-44-xfce, in both `VmNetworking` and `VmIPv6Networking`.
- Stock packages: test_115 passes, test_116 fails at the last ping after the switch. With the xen-libs and stubdomain builds of the two fix PRs: both pass. Stock again: test_116 fails the same way. The inherited `VmIPv6Networking` runs are the same IPv4 checks with IPv6 enabled in the qubes, and gave the same results.
- Two lab-only adaptations of this host, not part of the PR, are on the proof page (a GUI daemon for the test qubes, and a guard in the framework's cleanup for a dom0 without a default net qube).
- Not run: other templates (Debian, minimal), the MiniOS stubdomain, Windows.
- Proof page: PROOF_URL

## Trace folds (plain, below the Testing spoiler)

Exactly these three folds, verbatim:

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

## Trailer, exactly (last lines)

QubesOS/qubes-issues#6829

Requires: https://github.com/QubesOS/qubes-vmm-xen/pull/231
Requires: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78

Written with AI assistance: Claude Opus 5.5 wrote the tests, WRITER_MODEL wrote this text, GPT 6.3 Astra reviewed the tests and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.

## Leave out

The refusal this PR had before (the reply covers it), packet counts, libxl and stubdomain internals, the handler move (its own PR), KSM, process or lane names, and any model name outside the last line.


## Constraints for this cut round (round 2)

- This text is round 1's cut text with two author edits: the lead names the libxl and stubdomain changes without parentheticals, and the security grounds say "Reproduced on Qubes OS 4.3.2: ..." again. Round 1's cut had removed the verb, and the mechanical security-grounds check then failed ("missing: what was shown"): it needs one of shown, showed, demonstrated, reproduced, observed, verified, tested or confirmed in the first two paragraphs. Keep that verb in the second paragraph.
- Keep the attacker ("Untrusted software"), what it controls ("controls that qube's traffic"), the boundary (the net qube) and the precondition (an HVM on its emulated card switched while it runs).
