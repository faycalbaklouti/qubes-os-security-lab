# Council RESUBMIT-V3-core-admin-1029-ben2-move-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 78 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 48 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-move-body/round-1/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- DELETE "A refused change has a similar problem."
- REPLACE "No handler refuses that way today, but as ben-grande said in #1029, one might in the future." WITH "No handler does this today, but ben-grande noted in #1029 that one might."
- REPLACE "Move the detachment and the deferred change to `property-set:netvm`, so the pre-set handler only checks the new value. The old vif is now detached right before the new net qube is attached, and a paused qube records its deferred change at the same point." WITH "The pre-set handler now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new net qube or records the deferred change for a paused qube."
- REPLACE "This is a draft because of one side effect. A libvirt error while detaching now comes after the new value is stored, so the qube keeps its old vif while netvm shows the new one." WITH "This is a draft because a libvirt detach error now occurs after netvm changes, leaving the qube on its old vif."
- REPLACE "With the signed package the qube lost its vif and its ping failed. With the change the vif stayed and the ping worked. With the signed package again it failed the same way." WITH "The qube lost its vif and ping failed both times with the signed package. With the change, the vif stayed and ping worked."
- REPLACE "The network integration tests 000, 001 (paused qubes) and 110 to 114 pass with the change, run from a 4.3.53 tree with the change on `PYTHONPATH` and qubesd stopped." WITH "Network integration tests 000, 001 (paused qubes) and 110 to 114 pass with the patched 4.3.53 tree on `PYTHONPATH` and qubesd stopped."

### Reader

1. Setting the default net qube to the value it already has disconnects running qubes that use it. This PR moves network changes out of validation, but leaves open how to handle a failed detach once the new setting has taken effect.

2. Users who reapply their current default net qube lose connectivity in running qubes that inherit it. A future handler that rejects a change could also leave earlier qubes disconnected or paused qubes with a pending change. No handler rejects it today.

3. The pre-set handler only validates the new value. The set handler detaches the old interface and attaches the new one, or defers the change for a paused qube. Deferred removal also triggers the set handler. Detachment uses the interface recorded by libvirt.

4. Detaching during validation changes the live network before we know whether the setting will change. Moving it to the set handler avoids that, and libvirt can identify the old interface even after the property changes.

5. How do we prevent a qube from continuing to use its old network when its configuration says it has none? I'd want to see what happens after a failed detach for each of the retry cases listed, and when a paused qube resumes after a deferred removal.

6. I would have skimmed these two sentences:

   > No handler does this today, but ben-grande noted in #1029 that one might.

   > Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.

7. Yes. I'd look for evidence that reapplying the default preserves connectivity, that a real switch still works, and whether the tests exercised a libvirt detach failure. The last case would inform my answer to the draft's open question.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-move-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how a qube disconnects from its previous network provider when its `netvm` property changes. The detachment happens in the `property-set:netvm` event handler.

2. Not stated.

3. It moves detachment of the old net qube into `property-set:netvm`.

4. Not stated.

5. What breaks with the current event ordering? Does the old connection stay intact if setting the new NetVM fails? Does switching a running qube to another NetVM or to `None` still work?

6. None. I read the whole title.

7. Yes. I'd look for a reproduction of the bug and evidence that changing or removing a running qube's NetVM still works.
