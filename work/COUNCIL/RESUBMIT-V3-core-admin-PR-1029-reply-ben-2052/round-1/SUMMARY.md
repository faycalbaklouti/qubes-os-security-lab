# Council RESUBMIT-V3-core-admin-PR-1029-reply-ben-2052, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-2052-round1.txt: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 26 s |
| reader reply-2052-round1.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-2052-round1.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1029-reply-ben-2052/round-1/cut-reply-2052-round1.txt` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The second loop fires `property-pre-set:netvm` qube by qube, and that handler ends with `detach_network()`, so a refusal from inside the handler for one qube would come after the qubes before it were already detached." WITH "The second loop fires `property-pre-set:netvm` per qube. Since the handler ends with `detach_network()`, a later qube could refuse after earlier ones had already detached."
- REPLACE "That refusal aborts the whole `default_netvm` change, so `on_property_set_default_netvm()` never runs to re-attach them, and they stay without network while `default_netvm` is unchanged." WITH "The refusal leaves `default_netvm` unchanged, so `on_property_set_default_netvm()` never runs and those qubes stay disconnected."
- REPLACE "The first loop checks every qube before any is detached; with those three lines removed," WITH "The first loop checks all qubes before detaching any. Without those three lines,"
- REPLACE "The call in the `pre-set` handler still covers a direct `netvm` change, and running it a second time here changes nothing." WITH "The `pre-set` check covers direct `netvm` changes and has no side effects when repeated."

### Reader

1. The reply explains why changing `default_netvm` needs two loops. The first checks that every affected qube accepts the change before the second starts detaching networks.

2. If a later qube refuses the change, earlier qubes can lose network connectivity even though `default_netvm` remains unchanged. Anyone using those qubes is affected.

3. The change checks all affected qubes before detaching any. It keeps the `pre-set` check for direct `netvm` changes.

4. The existing handler combines validation with detachment. A separate first pass prevents partial detachment, and repeating the validation has no side effects.

5. I’d check that the first pass catches every refusal that could occur in the second pass, and that a successful change still reconnects all affected qubes.

6. “Without those three lines, `test_210_default_netvm_change_emulated_nic` fails with `Expected 'detach_network' to not have been called. Called 2 times.`” I’d skim the exact assertion because the preceding sentences already explain the failure.

7. There’s no “Testing and verification” section in this reply. I’d open it in the PR description to check the successful change and the refusal case on a running system.
