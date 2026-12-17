# QubesOS/qubes-core-admin#1042: can the drop-all write move to property-set:netvm?

Plan by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), 17 Dec 2026. Trigger: our new draft PR "Detach the old net qube in property-set:netvm" (queue item RESUBMIT-V3-core-admin-1029-ben2-move-pr, head 8bea6f57) conflicts with #1042 (head 8cde6933, tree 4477a14e) in `qubes/vm/mix/net.py`. ben-grande asked on #1029 (https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519, 17 Dec 09:03 UTC): "there might be a some rejection/exception raised on `property-pre-set:netvm`, and `pre_event` handlers should really avoid writing things". #1042 calls `block_in_netvm()`, a QubesDB write into the old net qube, in `on_property_pre_set_netvm()` after `detach_network()`. #1042 has no review by a person (codecov only; GitHub snapshot of 17 Dec 20:11 UTC).

## Question

Can that write move to `property-set:netvm` without a window in which the old or the new net qube passes traffic it should block?

## Evidence

1. Timing: `property.__set__()` (qubes/__init__.py:230-281) fires the pre-set handlers, stores the value and fires the set handlers in one synchronous call. No other qubesd task runs in between, so no other qube can attach to the old net qube between the two events. Timing doesn't stop the move.
2. Addresses: `reload_firewall_for_vm()` keys the entries by `vm.ip` and `vm.ip6`. Both are dynamic defaults that depend on the current netvm (`_default_ip()`, `_default_ip6()`, qubes/vm/mix/net.py:49-66 on main fb2b66d8): `None` once the qube has no netvm, and `ip6` is `None` when the new net qube has no IPv6. In `property-set:netvm` the new value is already stored.
3. A Claude-written moved variant (lane scratch branch `rev-set-1042`, tree 1e2b322b): `block_in_netvm(netvm)` takes the net qube, the two calls in `on_property_pre_set_netvm()` go, and `if oldvalue != newvalue and self.is_running(): self.block_in_netvm(oldvalue)` opens `on_property_set_netvm()`. The repository's own test container (`run-tests qubes/tests/vm/mix/net.py`):
   - with the PR's own tests: `test_147_netvm_change_firewall` fails. Moving from a net qube with IPv6 to one without leaves `'/qubes-firewall/fd09:24ef:4179::a89:1/0000': 'action=accept'` in the old net qube.
   - with a scratch sub-test `vm.netvm = None`: the PR head (b2fcac11, same tree as 8cde6933) passes, with drop-all rules for both addresses in the old net qube. The moved variant fails, and both `/0000 = action=accept` entries stay there.
   So the move reopens the leak #1042 closes for a qube whose netvm is set to none, or that moves behind a net qube without IPv6. Logs: PR-1042/set-move-check/ in the lane dir on the lab host.

## Options

- A. Keep the write in `property-pre-set:netvm` (no code change). Add to the body that the move PR moves the detach, why this write stays before the change, and an offer to rebase whichever PR is merged second. Recommended.
- B. Read the addresses in pre-set and write in set. This needs state carried from one handler to the next (an attribute or feature on the qube), so a second place owns the change. The only gain is the case ben names: a later pre-set handler refuses the change after the write. That case is fail-closed: the qube keeps its net qube but its traffic there is dropped until its rules are written again. Rejected as more code for a closed failure. If ben prefers it, we can do it in review.
- C. Compute the old addresses in set from `oldvalue` (`oldvalue.get_ip_for_vm(self)` and so on). This copies the logic of `_default_ip()` and `_default_ip6()` and gets a manually set IP wrong unless it copies that too. Rejected as duplication.

Maintainers' preference: Marek and ben ask for the smallest change in the function that owns the state and no duplicated logic, and ben asks pre-event handlers to avoid writes. A keeps the first two and explains why this write is the exception. B and C break the second.

## Text change (option A)

One short paragraph in the existing posted body (sha256 92148fed), after "The old rules still apply ... 4.3 is affected.", and nothing else changed, apart from the disclosure sentence:

> MOVE_PR_URL moves the detach to `property-set:netvm`, as [requested on #1029](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). The drop-all write has to stay before the change: after it, the qube's [addresses follow the new net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66), so with no net qube, or one without IPv6, qubesd no longer has the address to block in the old one. I'll rebase whichever of the two PRs is merged second.

These are three sentences rather than one, because the communication rules allow one idea per sentence. MOVE_PR_URL is the queue's link placeholder, filled from the move PR's item (`fill_links`, `after`). The disclosure sentence gains the model names from the published per-step table (README rule of 16 Dec), and stays the last line:

> Written with AI assistance: Claude Opus 5.5 and Gemini 4 Neon found the bug, Claude Fable 5.2 and Claude Opus 5.5 wrote the patch, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed them, and AI models ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with no check by hand.

Then one cut-only prose round on the full body (`council.py --kind prose`). The title doesn't change. Queue: the item RESUBMIT-V3-core-admin-3-PR-1042 becomes `pr-body-edit` (head 8cde6933 and tree 4477a14e unchanged, nothing pushed), `after` the move PR's item. The move PR's own body names #1042 in its lane (RESUBMIT-V3-core-admin-1029), not here.

## Not done, and why

No new end-to-end run. The code doesn't change, and the live run of 15 Dec tested this code (sha256 of net.py recorded). The "can't move" result is a unit-level observation in the repository's own fixture, not a live run. It follows from the property defaults, which are plain Python and need no live system.
