# Council RESUBMIT-V3-core-admin-1029-ben2-move-body-1042, round 3 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title-r3.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title-r3.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-3/cut-body-r3.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Today a refusal can only come before any qube is detached." WITH "Today, handlers can refuse only before the first detach."
- REPLACE "The pre-set handler now only checks the new value." WITH "Pre-set now only checks the new value."
- REPLACE "Should `property-set:netvm` report a failed detach as it does a failed attach today, or fail closed and disconnect the qube?" WITH "Should `property-set:netvm` report detach failures like attach failures, or fail closed and disconnect the qube?"
- REPLACE "#1042 conflicts here in `property-pre-set:netvm` (`qubes/vm/mix/net.py`)." WITH "#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`)."
- REPLACE "With a running qube following the default, I set `qubes-prefs default_netvm` to its current value." WITH "With a running qube inheriting the default, I reapplied `default_netvm`."
- REPLACE "The qube lost its vif and ping failed both times with the signed package. With the change, the vif stayed and ping worked." WITH "Both signed-package runs lost the vif and failed ping. With the fix, the vif stayed and ping worked."
- REPLACE "Restoring only the early deferred write makes test_211 fail alone." WITH "Restoring the early deferred write alone breaks only test_211."
- REPLACE "I tested detach failure only with mocked unit calls." WITH "I tested detach failure only with mocks."

### Reader

1. Reapplying the default net qube disconnects running qubes that inherit it. The change moves network detachment until after the property change is accepted, but leaves an open question about what to do if libvirt fails to detach the old interface.

2. Running qubes that inherit the default net qube lose connectivity when someone sets the default to its current value. A later refusal could also leave earlier qubes disconnected or paused qubes with a pending change, although the text says no current handler can refuse that late.

3. Pre-set handlers only validate the new value. The set handler detaches the old interface before attaching the new one, or defers the change for paused qubes. Deferred removals also trigger the set handler. Detachment looks up the interface in libvirt.

4. Detaching during validation changes the network before the property change is certain to take effect. Moving detachment lets equal-value resets leave the interface alone and prevents rejected changes from affecting other qubes. Looking up the interface in libvirt makes sense because `netvm` already holds the new value by then.

5. I'd want to settle the detach failure behavior before merging. Can a qube still send traffic through its old net qube after the user removes or changes it? How can the user reliably recover when repeating the operation does nothing? I'd also check deferred removals on resume and the interaction with #1042.

6. I'd have skimmed or skipped these sentences:
   - “ben-grande raised the later case in #1029.”
   - “Once either merges, I'll rebase the other.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.”

7. Yes. I'd want to see whether the tests check actual connectivity and the attached interface, especially after a failed detach, rather than just the value of `netvm`.

## title-r3.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-3/cut-title-r3.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about detaching a qube from its previous network provider when its `netvm` property changes. The title identifies the event handler where the detachment should happen.

2. Not stated.

3. It detaches the old net qube in `property-set:netvm`.

4. Not stated.

5. What currently goes wrong when switching net qubes? I'd check that switching providers and setting `netvm` to `None` both remove the old connection without disrupting the new one.

6. None. I read the entire title.

7. Yes. I'd want to see the failure before the fix and the resulting network connections afterward. No “Testing and verification” section is visible in the supplied text.
