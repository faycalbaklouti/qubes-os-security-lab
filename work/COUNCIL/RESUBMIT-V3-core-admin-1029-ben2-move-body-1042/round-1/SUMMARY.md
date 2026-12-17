# Council RESUBMIT-V3-core-admin-1029-ben2-move-body-1042, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 47 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 30 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`property-pre-set:netvm` detaches each of them, and `property-reset:netvm` then skips the reattachment because the old and new values match." WITH "`property-pre-set:netvm` detaches them, but `property-reset:netvm` skips reattachment because the values match."
- REPLACE "If a qube refuses a `default_netvm` change in its pre-set handler, the qubes handled before it stay disconnected, and a paused one keeps a deferred change." WITH "If a pre-set handler refuses a `default_netvm` change, earlier running qubes stay disconnected and paused ones keep a deferred change."
- REPLACE "No handler refuses at that point today, but ben-grande noted in #1029 that one might." WITH "No handler does this today, but ben-grande raised the possibility in #1029."
- REPLACE "`property-set:netvm` detaches the old vif just before attaching the new net qube or records the deferred change for a paused qube." WITH "`property-set:netvm` detaches the old vif just before attaching the new net qube, or defers the change for a paused qube."
- REPLACE "`detach_network()` takes the interface from the libvirt domain, so it no longer needs the `netvm` property." WITH "`detach_network()` now gets the interface from the libvirt domain instead of `netvm`."
- REPLACE "This is a draft because a libvirt detach error now occurs after `netvm` changes, leaving the qube on its old vif." WITH "This is a draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached."
- REPLACE "Should a failed detach in `property-set:netvm` be reported as an error, as a failed attach is today, or should it fail closed and disconnect the qube?" WITH "Should `property-set:netvm` report a failed detach as it does a failed attach today, or fail closed and disconnect the qube?"
- REPLACE "#1042 also changes the `property-pre-set:netvm` handler in `qubes/vm/mix/net.py`, so the two conflict. Once either is merged, I'll rebase the other." WITH "#1042 conflicts with this change in `property-pre-set:netvm` in `qubes/vm/mix/net.py`. Once either merges, I'll rebase the other."
- REPLACE "A running qube followed the default net qube, and `qubes-prefs default_netvm` was set to its current value." WITH "With a running qube following the default, I set `qubes-prefs default_netvm` to its current value."
- REPLACE "With the change, a running qube also moved from the inherited net qube to an explicit one and to none." WITH "A patched system also let a running qube switch from the inherited net qube to an explicit one and to none."
- REPLACE "The full unit suite has the same failures as main, none in the touched modules, and black, pylint and mypy report the same as on main." WITH "The full unit suite has the same failures as main, none in the changed modules. Black, pylint and mypy also match main."
- REPLACE "A failing detach was tested only in a unit-level experiment with mocked calls." WITH "I tested detach failure only in a unit experiment with mocked calls."

### Reader

1. This moves network detachment out of the `netvm` pre-set handler so that setting the default net qube to its current value no longer disconnects running qubes. The draft leaves open what to do if libvirt fails to detach the old interface after the property changes.

2. Users who set the default net qube to its current value lose connectivity in running qubes that inherit that default. A rejected change could also leave some qubes disconnected or queue an unwanted change for paused qubes, but no handler currently rejects it.

3. The pre-set handler only validates the new value. The set handler detaches the old interface before attaching the new one, or defers the change for a paused qube. Deferred removals also trigger the set handler. Detachment looks up the actual interface in libvirt.

4. Detaching during validation changes the running network before we know whether the property change will take effect. Moving detachment later avoids that, and looking up the interface in libvirt works even after `netvm` has changed.

5. I'd want the detach failure resolved before merging. Can a qube retain traffic through its old net qube after the user removes or resets `netvm`? How does the user recover when repeating the operation doesn't retry the detach? I'd also check that resuming a paused qube applies only the last requested network change.

6. I skimmed these sentences:
   - “No handler does this today, but ben-grande raised the possibility in #1029.”
   - “Once either merges, I'll rebase the other.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.”

7. Yes. I'd look for evidence that the original reproducer preserves connectivity, that switching and removing net qubes still work for running and paused qubes, and whether the failed-detach behavior was exercised on a live system.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how a qube switches network providers. It moves detachment of the previous net qube into the `property-set:netvm` handler.

2. Not stated.

3. It detaches the old net qube when the `netvm` property has been set.

4. Not stated.

5. I'd check when detachment happens relative to attachment of the new net qube, what happens if the property change fails, and whether setting `netvm` to `None` still works.

6. None. I read the whole title.

7. Yes, if available. I'd want to see the failure before the fix and a successful NetVM switch afterward. No such section is visible here.
