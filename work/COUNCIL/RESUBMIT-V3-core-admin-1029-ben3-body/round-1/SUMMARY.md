# Council RESUBMIT-V3-core-admin-1029-ben3-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 19 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben3-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about changing a qube's NetVM. The proposed fix moves detachment of the previous NetVM into the `property-set:netvm` handler.

2. Not stated.

3. It detaches the old network provider when the `netvm` property is set.

4. Not stated.

5. What goes wrong with the current event ordering? I'd check that changing or clearing the NetVM of a running qube removes the old connection and that a failed property change leaves the existing connection intact.

6. None.

7. Yes. I'd want to see the failure before the fix and how the connection behaves afterward. No "Testing and verification" section is visible in the supplied text.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben3-body/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A libvirt error for one qube no longer ends the loop that applies a new `default_netvm`. A new first commit catches it for each qube, logs it on the qube's log and goes on with the others, as `on_domain_started_net()` does for attach errors when a net qube starts." WITH "When applying a new `default_netvm`, the first commit catches libvirt errors per qube, logs them on that qube and continues, as `on_domain_started_net()` does for attach errors when a net qube starts."
- REPLACE "The qube whose detach failed can keep its old interface, also on a change to none, and reapplying the default doesn't retry the detach." WITH "This can happen even when changing to none. Reapplying the default doesn't retry the detach."
- REPLACE "One point is still open: whether a failed detach should also block that qube's traffic through the old net qube." WITH "It's still open whether a failed detach should block that qube's traffic through the old net qube."
- REPLACE "I ran this on bare-metal Qubes OS 4.3.2. I installed four builds of qubes-core-dom0 4.3.53 in turn: the signed stock package, a rebuild from the repository's spec with the two posted commits, a rebuild with all three commits, and the stock package again." WITH "On bare-metal Qubes OS 4.3.2, I installed qubes-core-dom0 4.3.53 in turn: signed stock, rebuilds from the repository's spec with the two posted commits and then all three, and stock again."
- REPLACE "Two net qubes, net-a and net-b, were running. Three running qubes followed the default net qube net-a." WITH "Both net-a and net-b were running. Three running qubes followed the default, net-a."
- REPLACE "To make the libvirt detach of qube-2 fail, I first removed its vif with `xl network-detach`." WITH "To trigger the libvirt detach failure, I removed qube-2's vif with `xl network-detach` first."
- REPLACE "On the posted commits and with all three commits, none of them lost its vif." WITH "Neither patched build lost any vifs."
- REPLACE "With all three commits, I also checked these cases, each from a reset state." WITH "With all three commits, I reset the state before each check."
- REPLACE "I didn't test live a detach that fails while the interface is still attached, because the injected failure removed the interface first. In this run qube-2 had no vif, and restarting it connects it to net-b." WITH "I didn't test a live detach failure with the vif still attached. I removed qube-2's vif first, and restarting it connects it to net-b."
- REPLACE "A running template whose netvm is at its default gets one extra `detach_network()` call during a `default_netvm` change. It finds no interface and returns: the host's running template had none in its libvirt XML before each switch." WITH "Changing `default_netvm` makes one extra `detach_network()` call for a running template using the default; it returned immediately because the template's libvirt XML had no interface before each switch."

### Reader

1. Reapplying the default net qube can disconnect running qubes that inherit it. This PR moves network changes out of validation and lets a default change proceed for other qubes when libvirt fails on one. It leaves open what to do when the old interface can't be detached.

2. Users who reapply the same default net qube lose connectivity in running qubes that inherit it. A later refusal could also leave earlier qubes disconnected or paused qubes with pending changes, though the text says current handlers can't refuse that late.

3. Pre-set handlers only validate. The set handler detaches the existing interface and attaches the new one, or defers the change for a paused qube. It finds the interface through libvirt. Default changes log errors per qube and continue; direct changes still report errors to the caller.

4. Detaching during validation leaves no guarantee that anything will reattach the interface. Handling errors per qube lets the remaining qubes switch networks and the new default be saved, following the existing behavior when a net qube starts.

5. I'd want the failed-detach behavior settled before merging. If I set `netvm` to `None`, can the qube still send traffic through its old net qube while the Admin API reports success? How can I detect and recover from that mismatch? I'd also check that paused qubes apply only the final accepted change on resume.

6. I would have skimmed these sentences:

   > ben-grande raised the later case in #1029.

   > #1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`).

   > Once either merges, I'll rebase the other.

   > Written with AI assistance: Claude Opus 5.5 wrote the changes, their tests and this text, GPT 6.3 Astra reviewed the changes and trimmed the text, and scripts ran the tests with no check by hand.

7. Yes. The trace headings tell me the loop continues and the default is saved. I'd open the testing section to see whether the tests also checked actual connectivity, especially through the old interface after a failed detach, and whether the refusal case required a synthetic handler.
