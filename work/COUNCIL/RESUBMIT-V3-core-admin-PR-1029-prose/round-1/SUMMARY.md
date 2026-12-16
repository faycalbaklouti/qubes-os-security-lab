# Council RESUBMIT-V3-core-admin-PR-1029-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 32 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1029-prose/round-1/cut-body-round1.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Untrusted software in an HVM whose guest has no Xen PV network driver" WITH "Untrusted software in an HVM without a Xen PV network driver"
- REPLACE "keeps sending its traffic through the old net qube after the user changes the qube's netvm while it runs." WITH "keeps sending traffic through the old net qube after the user changes netvm while the HVM runs."
- REPLACE "On Qubes OS 4.3.2 I showed this with the Linux reproducer from the issue." WITH "The issue's Linux reproducer showed this on Qubes OS 4.3.2."
- REPLACE "The stubdomain backs the emulated network card with a network interface of its own, and a netvm change moves only the guest's interface." WITH "The stubdomain backs the emulated card with its own network interface, but a netvm change moves only the guest's interface."
- REPLACE "The interface is what tells the affected qubes apart from the others." WITH "The interface identifies affected qubes."
- DELETE "Two behaviour changes are worth knowing about."
- REPLACE "A `default_netvm` change now checks every qube that uses the default before it detaches any of them." WITH "A `default_netvm` change checks all qubes using the default before detaching any."
- REPLACE "So a change or reset is refused as long as one affected HVM runs on the default net qube, and the error names that qube." WITH "A change or reset is refused if any affected HVM runs on the default net qube, and the error names that qube."
- REPLACE "Also, a paused HVM on its emulated card is now refused at once, where before the change waited until it resumed. I read this from the code and didn't run it." WITH "For a paused HVM using its emulated card, qubesd now refuses the change immediately instead of waiting for resume (code review only, untested)."
- REPLACE "The first commit is the fix. The second adds its tests, one in each existing test class." WITH "The first commit fixes the bug; the second adds one test per existing test class."
- REPLACE "I ran this on a nested Qubes OS 4.3.2 test system with the Linux stubdomain, not on real hardware, and used the issue's Linux reproducer as the HVM." WITH "I ran the issue's Linux HVM reproducer on nested Qubes OS 4.3.2 with the Linux stubdomain, not on real hardware."
- REPLACE "With the signed `qubes-core-dom0` 4.3.55-1, which I tested both before and after the patched package, both commands (to another net qube and to none) exited 0, and the HVM's packets kept arriving in the old net qube." WITH "On signed `qubes-core-dom0` 4.3.55-1, tested before and after the patched package, both commands (to another net qube and to none) exited 0 and the HVM's packets kept arriving in the old net qube."
- REPLACE "With a package built from `release4.3` plus this change, both were refused with exit 1, and netvm stayed as it was." WITH "With the patched `release4.3` package, both were refused with exit 1 and netvm stayed unchanged."

### Reader

1. This prevents a running HVM from appearing to switch networks or disconnect while its emulated network card still uses the old net qube. It’s a temporary restriction until the toolstack can move that interface too.

2. Users of HVMs without a Xen PV network driver, including some Windows installations, can unknowingly leave a qube connected to its old network. The management tools report the requested change as successful even when traffic bypasses the intended VPN or Tor route, or continues after disconnection.

3. qubesd refuses the change if the stubdomain still has a network interface and tells the user to shut down the qube first. It checks all affected qubes before changing or resetting `default_netvm`. HVMs whose PV drivers have unplugged the emulated card can still switch networks while running.

4. The stubdomain’s interface identifies which qubes still use emulated networking. Checking `virt_mode` alone would unnecessarily block HVMs that can already switch safely. Refusing the change avoids reporting a network configuration the toolstack cannot enforce.

5. I’d check that a refused change leaves both the stored preference and the actual network connections untouched, especially when several qubes inherit `default_netvm`. I’d also check what happens if the stubdomain interface disappears during the check, and ask for a live test of the paused HVM case.

6. I would have skimmed or skipped these sentences:

   > The issue's Linux reproducer showed this on Qubes OS 4.3.2.

   > After `qvm-prefs <hvm> netvm <other>` exited 0, 19 of its packets in 20 s still arrived in the old net qube and none in the new one.

   > This is the stopgap andrewdavidwong suggested in https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171.

   > The check looks at the stubdomain's interface and not at `virt_mode`, because "checking for HVM virt_mode is not enough reason" (ben-grande, https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181).

   > The interface identifies affected qubes.

   > The first commit fixes the bug; the second adds one test per existing test class.

7. Yes. The visible text establishes the original failure. I’d open the fold to see whether the patched system actually refuses the change without disturbing existing connections, and whether live switching still works with PV drivers.
