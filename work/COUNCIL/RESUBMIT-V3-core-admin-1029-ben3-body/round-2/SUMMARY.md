# Council RESUBMIT-V3-core-admin-1029-ben3-body, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title-r2.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 20 s |
| reader title-r2.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut body-r2.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 36 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title-r2.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben3-body/round-2/cut-title-r2.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how Qubes handles a change of NetVM. The old network connection is detached in the `property-set:netvm` event handler.

2. Not stated.

3. It detaches the old net qube in `property-set:netvm`.

4. Not stated.

5. Why does detachment need to happen after the property changes? What happens if detachment fails, or if the new NetVM is `None`?

6. None.

7. Yes. I’d want to see the failure before the change and confirm that switching NetVMs and disconnecting a running qube both work afterward. No testing section was visible in the supplied text.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben3-body/round-2/cut-body-r2.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When applying a new `default_netvm`, the first commit catches libvirt errors per qube, logs them on that qube and continues, as `on_domain_started_net()` does for attach errors when a net qube starts." WITH "The first commit catches and logs libvirt errors per qube when applying `default_netvm`, then continues, as `on_domain_started_net()` does for attach errors at startup."
- REPLACE "Without it, the qubes after the failing one keep their old interface (or none, on main), and the Admin API call fails before qubes.xml is saved." WITH "Without it, later qubes keep their old interface (or none, on main), and the Admin API call fails before qubes.xml is saved."
- REPLACE "The qube whose detach failed can keep its old vif, even on a change to none, and reapplying the default doesn't retry the detach." WITH "This can happen even on a change to none. Reapplying the default doesn't retry the detach."
- REPLACE "Both net-a and net-b were running. Three running qubes followed the default, net-a." WITH "net-a and net-b were running, with three running qubes following the default, net-a."
- REPLACE "To trigger the libvirt detach failure, I removed qube-2's vif with `xl network-detach` first." WITH "I forced the libvirt detach failure by removing qube-2's vif with `xl network-detach`."
- REPLACE "Stock installed again behaved like stock." WITH "Reinstalling stock reproduced the failure."
- REPLACE "Reapplying the same default on stock removed the vifs of all three running qubes. Neither patched build lost any vifs." WITH "Reapplying the default removed all three vifs on stock and none on either patched build."
- REPLACE "A change to a halted net qube was refused and nothing changed." WITH "Switching to a halted net qube was refused without changes."
- REPLACE "I didn't test a live detach failure with the vif still attached. I removed qube-2's vif first, and restarting it connects it to net-b." WITH "I didn't test a live detach failure with the vif still attached. Restarting qube-2 connects it to net-b."
- REPLACE "Changing `default_netvm` makes one extra `detach_network()` call for a running template using the default. That call finds no interface and returns, and the host's running template had none in its libvirt XML before each switch." WITH "Changing `default_netvm` makes one extra `detach_network()` call for a running template using the default, which returns without detaching anything because the template had no interface in its libvirt XML before each switch."

### Reader

1. This fixes a disconnect when users reapply the default net qube. It also moves network changes out of validation and makes a libvirt failure on one qube stop affecting the rest.

2. Running qubes that inherit `default_netvm` lose their network connection when the same default is reapplied. A refusal after the first detach would also leave earlier qubes disconnected and paused qubes with a pending change, though current handlers only refuse before the first detach.

3. Pre-set handlers only validate the new value. The set handler detaches the existing interface, identified through libvirt, and attaches the new one or defers the change for a paused qube. Changing the default logs libvirt errors per qube and continues. Direct `netvm` changes still report errors to the caller.

4. Validation should finish before any qube loses its connection. Handling errors per qube lets the remaining qubes switch networks and the Admin API save the new default, following the existing startup behavior.

5. Can a qube still send traffic through its old net qube after setting `netvm` to none? I'd want that resolved before merging, along with a way to retry a failed detach and a clear indication to the caller that the requested change didn't fully take effect.

6. I skimmed these sentences:
   - “ben-grande raised the later case in #1029.”
   - “Deferred removals also fire `property-set:netvm`.”
   - “Once either merges, I'll rebase the other.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the changes, their tests and this text, GPT 6.3 Astra reviewed the changes and trimmed the text, and scripts ran the tests with no check by hand.”

7. Yes. I'd look for the result of reapplying an unchanged default, how the tests triggered a refusal after the first detach, and whether they checked actual traffic after a failed detach. The visible trace summaries don't answer those questions.
