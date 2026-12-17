# Council RESUBMIT-V3-core-admin-1029-ben3-body, round 3 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title-r3.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 29 s |
| reader title-r3.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut body-r3.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 39 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title-r3.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben3-body/round-3/cut-title-r3.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This concerns how a qube switches network providers. The title says the old network provider should be detached in the `property-set:netvm` handler.

2. Not stated.

3. It detaches the old net qube in `property-set:netvm`.

4. Not stated.

5. Why does detachment belong in the post-set handler? What happens if the property change fails, the new NetVM is `None`, or the qube is running?

6. None. Only the title was visible.

7. Yes. I'd want to see the original failure and confirm that switching NetVMs still works. No “Testing and verification” section was visible.

## body-r3.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben3-body/round-3/cut-body-r3.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The first commit catches and logs libvirt errors per qube when applying `default_netvm`, then continues, as `on_domain_started_net()` does for attach errors when a net qube starts." WITH "The first commit catches and logs libvirt errors per qube and continues applying `default_netvm`, as `on_domain_started_net()` does for attach errors."
- REPLACE "The old vif can stay even on a change to none, and reapplying the default doesn't retry the detach." WITH "This can happen even when switching to none. Reapplying the default doesn't retry the detach."
- REPLACE "Whether a failed detach should also block that qube's traffic through the old net qube is still open." WITH "Whether a failed detach should block traffic through the old net qube remains open."
- REPLACE "net-a and net-b were running, with three running qubes following the default, net-a." WITH "Both net qubes were running. Three running qubes inherited net-a."
- REPLACE "On stock, the change was refused (exit 1) and the default stayed net-a. qube-1 was left without a vif." WITH "Stock refused the change (exit 1), kept net-a as the default and left qube-1 without a vif."
- REPLACE "An ordinary switch moved all three qubes to net-b, and setting the same default again left every vif in place." WITH "An ordinary switch moved all three qubes to net-b. Reapplying it left all vifs in place."
- REPLACE "The full unit suite has the same 51 failures and errors as main, in the storage, initial-pool and extra-test classes." WITH "The full suite matches main: 51 failures and errors in the storage, initial-pool and extra-test classes."
- REPLACE "Changing `default_netvm` makes one extra `detach_network()` call for a running template using the default, which returns without detaching anything because the template had no interface in its libvirt XML before each switch." WITH "Each `default_netvm` switch made one extra `detach_network()` call for a running template inheriting the default. It detached nothing because the template's libvirt XML had no interface."

### Reader

1. This fixes a network disconnect when the default net qube is reapplied. It also changes when qubes switch networks and how failures affect the other qubes that inherit the default. The draft leaves open whether a qube can safely keep using its old network after a failed detach.

2. Running qubes that inherit the default lose connectivity when someone reapplies the same default. The text also describes a later refusal leaving earlier qubes disconnected or with pending changes, but says that refusal can't happen with today's handlers.

3. Pre-set handlers only validate the change. The set handler detaches the old interface and attaches the new one, or defers the change for a paused qube. Detachment uses libvirt's actual interface. A default change logs individual libvirt errors and continues, while a direct `netvm` change still reports the error to its caller.

4. Moving detachment after validation avoids disconnecting qubes when the value hasn't changed or a handler refuses the change. Looking up the actual interface lets the handler detach it after `netvm` has changed. Continuing after individual errors lets the remaining qubes switch and the new default be saved.

5. I'd want the failed-detach behavior settled before merging. Can a qube still send traffic through its old net qube after the Admin API successfully sets the default to none? How can the administrator detect and recover from that mismatch? I'd also ask what caused the refusal in the stock 4.3.53 trace, given the statement that today's handlers can refuse only before the first detach.

6. I'd have skimmed these sentences:
   - “ben-grande raised the later case in #1029.”
   - “Once either merges, I'll rebase the other.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the changes, their tests and this text, GPT 6.3 Astra reviewed the changes and trimmed the text, and scripts ran the tests with no check by hand.”

7. Yes. I'd look for a test of actual connectivity after a failed detach, especially when switching to none. The trace summaries tell me the loop finishes and the default is saved, but neither establishes which network the qube can still use.
