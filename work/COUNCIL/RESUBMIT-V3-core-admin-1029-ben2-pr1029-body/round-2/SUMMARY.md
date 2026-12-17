# Council RESUBMIT-V3-core-admin-1029-ben2-pr1029-body, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 21 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-pr1029-body/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", for example Windows without Qubes Windows Tools"
- DELETE " or a VPN qube"
- REPLACE "After switching the running HVM, each test deletes the address from the old net qube so only the new one can answer the next ping." WITH "After the switch, each test deletes the address from the old net qube so only the new one can answer the next ping."
- REPLACE "A Windows qube with the Qubes Windows Tools network driver also lost its address after a switch until `network-setup.exe` ran again, which I asked about in the review thread." WITH "A Windows qube with the Qubes Windows Tools network driver lost its address after a switch until `network-setup.exe` ran again (asked about in the review thread)."
- REPLACE "With the xen-libs and stubdomain builds of the two fix PRs both tests pass, and on stock packages again test_116 fails the same way." WITH "Both tests pass with the two PRs' xen-libs and stubdomain builds. Restoring stock packages reproduces the test_116 failure."

### Reader

1. This adds regression tests for switching the net qube of a running HVM. The actual fixes are in libxl and the Linux stubdomain, and both need to land before these tests.

2. Users running an HVM with an emulated network card can switch it to another net qube or disconnect it and still have traffic leave through the old net qube. That can bypass an intended switch to sys-whonix, for example.

3. It adds two networking tests covering the case where Linux unplugs the emulated card at boot and the case where the guest keeps using it. The IPv6 class inherits both tests.

4. Removing the address from the old net qube makes a successful ping evidence that traffic reached the new one. Testing both configurations checks that the stubdomain has a network interface only when the guest needs it.

5. I'd check that both dependencies have landed, that the tests pass for IPv4 and IPv6, and that `test_116` really uses the emulated card throughout. Does either test cover switching to no net qube? Is the Windows address loss a separate issue?

6. I skimmed these sentences:

   > These regression tests check the fix.

   > Untrusted software in an HVM that uses its emulated network card (no Xen PV network driver) controls that qube's traffic.

   > Reproduced on Qubes OS 4.3.2: with stock packages, the emulated-card test fails at the last ping after the switch.

   > Written with AI assistance: Claude Opus 5.5 wrote the tests and this text, GPT 6.3 Astra reviewed the tests and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.

7. Yes. I'd want to see which tests failed on stock packages, whether both network configurations passed with the fixes, and whether reverting to stock reproduced the failure.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-pr1029-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This adds a test for changing a running HVM's NetVM. The title labels it a medium-priority security issue.

2. Not stated.

3. It adds a test that changes the NetVM while an HVM is running. What the test checks is not stated.

4. Not stated.

5. What security failure does the test catch? Does it fail on the affected version and pass with the fix? Does it check that the old NetVM loses access and the new one works?

6. None.

7. Yes. I'd want to see what the test demonstrates and why it warrants the security label. No “Testing and verification” section is visible in the supplied text.
