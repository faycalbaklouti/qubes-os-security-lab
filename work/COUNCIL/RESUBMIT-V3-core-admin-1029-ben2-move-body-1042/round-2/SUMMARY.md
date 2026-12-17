# Council RESUBMIT-V3-core-admin-1029-ben2-move-body-1042, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 50 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title-r2.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title-r2.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-2/cut-body-r2.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Setting the default net qube to its current value disconnects the running qubes that follow it." WITH "Reapplying the default net qube disconnects running qubes that inherit it."
- REPLACE "No handler refuses at that point today, but ben-grande raised the possibility in #1029." WITH "No handler does this today. ben-grande raised it in #1029."
- REPLACE "A deferred change to no net qube fires `property-set:netvm` too." WITH "Deferred removals also fire `property-set:netvm`."
- REPLACE "This is a draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached." WITH "Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached."
- REPLACE "#1042 conflicts with this change in `property-pre-set:netvm` in `qubes/vm/mix/net.py`." WITH "#1042 conflicts here in `property-pre-set:netvm` (`qubes/vm/mix/net.py`)."
- REPLACE "A patched system also let a running qube switch from the inherited net qube to an explicit one and to none." WITH "With the fix, a running qube switched from the inherited net qube to an explicit one and to none."
- REPLACE "I tested detach failure only in a unit experiment with mocked calls." WITH "I tested detach failure only with mocked unit calls."
- REPLACE "During a `default_netvm` change, running templates whose netvm is at its default get one extra `detach_network()` call, which returns without detaching." WITH "Changing `default_netvm` gives running templates that inherit it one extra `detach_network()` call, which returns without detaching."

### Reader

1. Reapplying the default net qube can disconnect running qubes even though their network configuration hasn't changed. This PR moves network changes out of the pre-set handler, but leaves open how to handle a failed detach.

2. Running qubes that inherit the default net qube lose connectivity when someone sets it to its current value. A rejected change could also leave running qubes disconnected and paused qubes with a pending change, although no handler currently rejects it.

3. The pre-set handler only validates the new value. The set handler detaches the old interface and attaches the new one, or defers the change for paused qubes. Deferred removals go through the same handler. Detachment uses the interface recorded in libvirt.

4. A pre-set handler can detach an interface before Qubes knows whether the change will take effect. Waiting until the set event avoids that premature detach. Looking up the interface in libvirt lets the handler find the old connection after `netvm` has changed.

5. I'd want to resolve the failed-detach behavior before merging. Can a qube keep using its old network after the user removes network access? How does the user discover and recover from that state if repeating the operation does nothing? I'd also check paused qubes on resume and review the overlap with #1042.

6. I would have skimmed these sentences:

   > ben-grande raised it in #1029.

   > Once either merges, I'll rebase the other.

   > Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.

7. Yes. I'd look for evidence that reapplying the default preserves connectivity, that actual switches and removals still work, and that the failed-detach cases were tested against libvirt.

## title-r2.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-2/cut-title-r2.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how a qube disconnects from its old net qube when its `netvm` property changes. The title identifies the event handler where that should happen.

2. Not stated.

3. It detaches the old net qube in `property-set:netvm`.

4. Not stated.

5. Why does the detach need to happen in `property-set`? What happens if the property change fails, or if the new value is `None`? I'd check that switching between two running net qubes still works.

6. None. There's only a title.

7. Yes. I'd want to see the failure before the fix and the result afterward. No testing section is visible in the supplied text.
