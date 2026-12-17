# Council RESUBMIT-V3-core-admin-1029-ben2-pr1029-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 42 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-pr1029-body/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The libxl change in QubesOS/qubes-vmm-xen#231 and the stubdomain change in QubesOS/qubes-vmm-xen-stubdom-linux#78 fix it." WITH "QubesOS/qubes-vmm-xen#231 (libxl) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (stubdomain) fix it."
- REPLACE "These regression tests fail without both and pass with them." WITH "This PR adds regression tests."
- REPLACE "The user may switch such a running qube to another net qube, for example sys-whonix or a VPN qube, or to none. Its traffic still leaves through the old net qube, so the user's choice of net qube is bypassed. Precondition: the HVM uses its emulated card and its net qube changes while it runs." WITH "If the user switches the running HVM to another net qube (for example sys-whonix or a VPN qube) or to none, traffic still leaves through the old net qube, bypassing the user's choice."
- REPLACE "Shown on Qubes OS 4.3.2: with stock packages, the new emulated-card test fails at its last ping after the switch." WITH "On stock Qubes OS 4.3.2, the emulated-card test fails at the last ping after the switch."
- REPLACE "Both tests sit in `VmNetworkingMixin` next to the dynamic attach tests, so the IPv6 class inherits them." WITH "The IPv6 class inherits both tests from `VmNetworkingMixin`."
- REPLACE "Each switches a running HVM to the second test net qube, deletes the test address in the old one and pings again, so only the new net qube can answer." WITH "After switching the running HVM, each test deletes the address from the old net qube so only the new one can answer the next ping."
- REPLACE "test_115 uses a normal HVM: Linux unplugs the emulated card at boot, and the test checks that the stubdomain has no vif." WITH "test_115 checks that the stubdomain has no vif after Linux unplugs the emulated card at boot."
- REPLACE "test_116 boots it with `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`, so Linux keeps the emulated card and the traffic goes through the stubdomain's vif." WITH "test_116 keeps the emulated card in use, routing traffic through the stubdomain's vif."
- REPLACE "test_116 fails without the two fix PRs, so this PR should merge after them." WITH "Merge after both fixes, or test_116 will fail."
- REPLACE "There is no Windows test: the suite skips Windows templates when it finds templates by itself." WITH "No Windows test: automatic template discovery skips Windows."
- REPLACE "The inherited `VmIPv6Networking` class runs the same IPv4 checks with IPv6 enabled in the qubes, and it gave the same results." WITH "`VmIPv6Networking` gave the same results for the IPv4 checks with IPv6 enabled in the qubes."
- REPLACE "The host needed two lab-only adaptations that are not part of this PR, and they are on the proof page." WITH "The proof page documents two host adaptations outside this PR."

### Reader

1. This PR adds regression tests for switching a running HVM to a different net qube. The actual fixes are in libxl and the Linux stubdomain, and both need to land first.

2. Users running an HVM with an emulated network card, such as Windows without Qubes Windows Tools, can still send traffic through the old net qube after switching to a VPN, sys-whonix or no net qube at all.

3. It adds two tests. One checks that the stubdomain has no vif when Linux has unplugged the emulated card. The other keeps the emulated card active. Both switch net qubes and check connectivity to an address that only the new net qube can answer. The IPv6 class inherits both tests.

4. Removing the address from the old net qube prevents a successful ping over the old path from passing the test. The two cases cover both ways an HVM can use its network hardware.

5. I'd check that the emulated-card test actually uses the stubdomain's vif, that both tests pass for IPv4 and IPv6 with the fixes installed, and whether switching to no net qube is covered elsewhere. I'd also check whether the Windows driver issue needs separate tracking.

6. I skimmed these sentences:

   > Untrusted software in an HVM that uses its emulated network card (no Xen PV network driver, for example Windows without Qubes Windows Tools) controls that qube's traffic.

   > A Windows qube with the Qubes Windows Tools network driver also lost its address after a switch until `network-setup.exe` ran again, which I asked about in the review thread.

   > Written with AI assistance: Claude Opus 5.5 wrote the tests and this text, GPT 6.3 Astra reviewed the tests and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.

7. Yes. I'd want to see that test_116 fails for the expected reason on stock packages, passes with both fixes installed and fails again when the stock packages are restored.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-pr1029-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This PR appears to test changing the NetVM of a running HVM. The title marks it as a security issue of medium priority.

2. Not stated.

3. It adds or changes a test for switching a running HVM's NetVM. The expected behavior is not stated.

4. Not stated.

5. What security issue does the test cover? What does it assert, and does it fail before the fix and pass afterward?

6. None. Only the title was visible.

7. Yes. I'd want to see what happens when the NetVM changes and why it matters for security. No testing section was visible.
