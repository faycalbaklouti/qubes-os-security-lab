# QubesOS/qubes-core-admin#1042: move the drop-all write to property-set:netvm (plan, round 3)

Plan by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), 17 Dec 2026. Round 1 and 2 answers are in round-1/RESPONSES.md and round-2/RESPONSES.md.

## Why

Our new draft PR "Detach the old net qube in property-set:netvm" (queue item RESUBMIT-V3-core-admin-1029-ben2-move-pr, head 8bea6f57) conflicts with #1042 (head 8cde6933, tree 4477a14e) in `qubes/vm/mix/net.py`. ben-grande on #1029 (https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519): "there might be a some rejection/exception raised on `property-pre-set:netvm`, and `pre_event` handlers should really avoid writing things". #1042 writes drop-all rules into the old net qube's QubesDB from `on_property_pre_set_netvm()`. A change refused after that write would leave the qube's own traffic dropped in the net qube it keeps. #1042 has no review by a person (codecov only, GitHub snapshot of 17 Dec 20:11 UTC).

## Evidence that decides the shape

- The property setter doesn't yield between the two events (`property.__set__`, qubes/__init__.py:230-281), so moving the write later in the same call opens no scheduling gap.
- `reload_firewall_for_vm()` keys the entries by `vm.ip` and `vm.ip6`. The default addresses depend on the current net qube (`_default_ip()`/`_default_ip6()`, qubes/vm/mix/net.py:49-66 on main): `None` without a netvm, and `ip6` is `None` behind a net qube without IPv6.
- A naive move that reads the addresses in the set handler (fix commit 5320dc27) leaves the old `action=accept` entries in the old net qube's QubesDB, for IPv6 when the new net qube has no IPv6, and for both addresses when the netvm is removed (repository test fixture; logs in PR-1042/set-move-check/).

So the addresses must be read before the change, and the write can come after it.

## Options

- A. Keep the write in the pre-event. Rejected in round 1: a refused change leaves the qube's traffic dropped, which is the case ben names.
- B. Read in the pre-event, write in the set handler. **Chosen** (my judgement, following ben's request). The cost is one transient attribute.
- C. Recompute the old addresses in the set handler from `oldvalue`. Rejected: it copies `_default_ip()`/`_default_ip6()` and gets a manually set IP wrong.

## The change (tree 72e2e6d0, two commits on main fb2b66d8; the fix 81f59f8b, the tests 8c4c48de)

- `NetVMMixin.__init__`: `self._netvm_left = None`.
- `on_property_pre_set_netvm()`, after the sanity checks, with a comment that a refused change leaves the snapshot until the next change replaces it: `self._netvm_left = None`, then `if newvalue != self.netvm: self._netvm_left = (self.netvm, (self.ip, self.ip6))`. That is one place instead of #1042's two `block_in_netvm()` calls. The condition is the one those calls had, and `self.netvm` is already the new netvm when a deferred change is applied, so that path keeps no snapshot, as before.
- `on_property_set_netvm()`, first: `left, self._netvm_left = self._netvm_left, None` and `if left is not None and self.is_running(): self.block_in_netvm(*left)`. The `is_running()` check keeps #1042's behaviour for a halted qube (its shutdown already wrote the rules). A running qube whose old net qube is halted gets nothing written, because `reload_firewall_for_vm()` returns early, as before.
- `block_in_netvm(netvm, addresses)` and `reload_firewall_for_vm(vm, blocked=None)`: the drop-all mode takes the addresses instead of `attached=False`. The shutdown path passes `(self.ip, self.ip6)`. There is still one writer of a qube's rules, and the shared-address check and error logging are unchanged.
- Lifetime: every `property-set:netvm` is fired after a `property-pre-set:netvm` in the same synchronous call (`__set__`, the reset pair, `apply_deferred_netvm()`, `Qubes.on_property_set_default_netvm()` after its pre-set loop). Each pre-set assigns the snapshot again, and the set handler clears it before writing. A refused change leaves a snapshot that the next pre-set replaces before any set reads it.
- On the tree with the move PR: the read stays in the pre-event, and the write goes right after the moved `detach_network()`, so a failed detach leaves the rules. Whichever PR is merged second gets rebased and shape-reviewed again.

`git diff --shortstat` against main: PR head +153 -5, this tree +174 -7 (fix commit `qubes/vm/mix/net.py` +41 -5 -> +52 -7; tests +112 -> +122).

## Tests (own commit, the existing `test_147`/`test_181`)

- The pre-set-only sub-test "default netvm set again while paused" goes: the pre-event writes nothing now. A new sub-test, "removing netvm", checks drop-all rules for both addresses after `vm.netvm = None`.
- New sub-test "a later pre-set handler refuses the change": a refusing `property-pre-set:netvm` handler patched into `qubes.vm.LocalVM.__handlers__` (after `NetVMMixin` in the MRO, so it runs after #1042's handler) raises, and both net qubes' entries stay as they were. The next sub-test, "changing netvm", makes a successful change, which the abandoned snapshot doesn't affect.
- Kept: "detach fails, rules stay", "changing netvm" (IPv6 lost), "changing netvm while paused" with `apply_deferred_netvm()` (helper not called, and netvm2's drop-all rules checked after the apply), and `test_181` (shutdown, shared address, QubesDB errors).
- Results in `run-tests qubes/tests/vm/mix/net.py` (CI container): this tree 15 passed. The PR head's code (d70f1eb0) with these tests: 1 failed, the refusal sub-test of `test_147`. main's code: 2 failed. The naive move (5320dc27): 1 failed (`test_147`). The repository's full CI commands (tests, pylint, mypy, black) run on each commit and are compared with main's.

## Then

Patch round, then a removal-only shape round on the exact tree (another family). Then the end-to-end run on bare-metal Qubes OS 4.3.2 (perf2bm, KSM off, /root/e2e/LOCK), with the same scripts as on 15 Dec, stock, patched and stock again: the F2 cases, IPv6 and the regression checks. prose_writer.py writes the body from a new FACTS.md and the final diff. It names the move PR (MOVE_PR_URL, filled from the move PR's item) in one sentence with the rebase offer. One cut-only prose round follows. The disclosure sentence says what the AI did and who checked what, and leaves the environment to the testing fold. Queue: `pr-revision` with the bundle, `after` the move PR's item.
