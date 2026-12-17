# QubesOS/qubes-core-admin#1042: decision

Decision: **keep the code, split the commit into two** (kind `pr-revision`: the commits change, the tree doesn't). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 16 Dec 2026.

## The PR today

"Block a qube's address in the netvm it leaves [sec:low]", opened 15 Dec 22:46 UTC, head 167f7fd1 on main fb2b66d8, one commit, +153 -5 (`qubes/vm/mix/net.py` +41 -5, `qubes/tests/vm/mix/net.py` +112). No review or comment by a person (only the coverage bot). Its body (62,651 characters, eight folds of full logs, a `Models used:` line) predates the writer-card and "decisive lines only" rules.

## Why the code stays

- `NetVMMixin` owns the qube's network lifecycle and `reload_firewall_for_vm()` owns the QubesDB writes for both address families; the fix adds `block_in_netvm()`, called on shutdown and on a netvm change, and a drop-all mode of the existing writer. No second writer, no copied filter.
- The code went through 16 council rounds in lane EXP-11352-F2-FABLE (shape round 15 clean on this tree), and this lane's shape round (COUNCIL/RESUBMIT-V3-core-admin-3-PR-1042-shape, round 1, GPT 6.3 Astra: ship, tree 4477a14e) found nothing to remove. Both checks `if newvalue != self.netvm:` stay: one is in the early-return branch for a paused qube, the other runs after `detach_network()`, which can still raise.
- It was written by Claude models: the patch by Claude Fable 5.2 (attempt 6 of that lane, from main) with the docstring, the test fixture, the paused sub-test and the commit message by Claude Opus 5.5 (attempts 7 to 14). No Gemini or GPT model edited the two files (checked in the transcripts on aws2, /srv/lanes/EXP-11352-F2-FABLE/attempt-*/out.jsonl).
- The live test of 15 Dec tested exactly this code: the package was v4.3.53 plus the commit, and applying this branch's fix commit to v4.3.53 gives the `qubes/vm/mix/net.py` sha256 the proof records (e2c678b9..., checked in this lane).

## What changes: the commits

| Commit | What |
|---|---|
| d70f1eb0 `Block a qube's address in the netvm it leaves` | `qubes/vm/mix/net.py`, with the PR commit's message unchanged |
| b2fcac11 `tests: check the rules left in a qube's old netvm` | the two tests (`test_147_netvm_change_firewall`, `test_181_shutdown_firewall`), which need the fix |

Final tree 4477a14e58ac02753aea19fa88c1c6c8ccb3b155, the tree of 167f7fd1. `git diff --shortstat` against the base: 2 files changed, 153 insertions(+), 5 deletions(-), before and after.

## Checks

- CI's commands on main fb2b66d8 and on each commit, one at a time, in the Fedora 41 test container (a first parallel run hit the host's inotify limit, EMFILE, and was repeated serially): see the proof folder.
- Unit arms in `qubes/tests/vm/mix/net.py`: 2 failed with main's code, 15 passed on the final tree, 2 failed with the fix commit reverted (the two new tests).
- style-check: commit messages 0 failures, 0 warnings; shape 0 failures, WARN `size` (46 changed non-test lines; answered in NOTES.md).

## Title, reply

The title stays (the fix commit's subject plus `[sec:low]`; the critic's "net qube" wording was not taken for the subject, since `qubes/vm/mix/net.py` has 20 subjects with "netvm" in its own history). No reply: nobody asked for anything.


## 17 Dec 2026: revision for ben-grande's request on #1029

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), after the orchestrator's decision of 17 Dec 20:06 UTC.

Decision: **rewrite** (kind `pr-revision`). The drop-all write moves out of `property-pre-set:netvm`. The qube's old addresses are saved in the pre-event and the rules are written in `property-set:netvm`.

Why the write can't simply move: the qube's default addresses depend on its netvm (`_default_ip()`, `_default_ip6()`). Read in the set handler, they are `None` without a net qube and `ip6` is `None` behind a net qube without IPv6. A naive move (scratch fix commit 5320dc27) left `/0000 = action=accept` in the old net qube for those cases (unit fixture, PR-1042/set-move-check/). Keeping the write in the pre-event (option A of the plan) leaves a running qube's traffic dropped when a later pre-set handler refuses the change, which is the case ben named (https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). Recomputing the old addresses from the old net qube (option C) would copy `_default_ip()`/`_default_ip6()` and get manually set IPs wrong.

What changed against the PR head (8cde6933, tree 4477a14e):
- `on_property_pre_set_netvm()` keeps `(old netvm, (ip, ip6))` in `self._netvm_left` when the netvm changes away from a running net qube. `on_property_set_netvm()` consumes it and calls `block_in_netvm()`. The two `block_in_netvm()` calls in the pre-event are gone.
- `block_in_netvm(netvm, addresses)` and `reload_firewall_for_vm(vm, blocked_addresses=None)`: the drop-all mode takes the addresses and serializes an empty `Firewall(vm, load=False)` instead of the literal `{"policy": "drop"}`. It is still the one writer.
- The councils found two cases that the PR head missed and the revision handles: a netvm change while the qube is stopping (`_is_running` already cleared, `domain-shutdown` not yet fired), and no address lookup through a netvm loop that is being repaired on load (an unbounded loop in `_recursive_check()` otherwise).
- Tests (own commit): sub-tests for a refusing pre-set handler, a removed netvm and a stopped qube's netvm change, plus `test_148_netvm_load_loop`. The pre-set-only sub-test is gone, and so is the `block_in_netvm` mock in the deferred sub-test.

Commits on main fb2b66d8: 370d5942 `Block a qube's address in the netvm it leaves` (`qubes/vm/mix/net.py` +58 -5), fe27dd89 `tests: check the rules left in a qube's old netvm`. Tree c99659fdfbbbe644b0310bbbd680854e79c9cfce. `git diff --shortstat` against main: before 2 files changed, 153 insertions(+), 5 deletions(-); after 2 files changed, 200 insertions(+), 5 deletions(-). The growth answers ben's request and the two cases the patch rounds found, not size or duplication. All code was written in this session by Claude Opus 5.5 on top of the PR's commits (Claude Fable 5.2 and Claude Opus 5.5, lane EXP-11352-F2-FABLE).

Councils (critic GPT 6.3 Astra each round):
- plan RESUBMIT-V3-core-admin-3-PR-1042-setmove-plan: rounds 1-2 blocked, round 3 clean.
- patch RESUBMIT-V3-core-admin-3-PR-1042-setmove-patch: rounds 1-2 blocked (load loop, stopping window), round 3 clean.
- shape RESUBMIT-V3-core-admin-3-PR-1042-setmove-shape: rounds 1-2 shrink (literal drop policy and test mock, then eager lookups), all removed; round 3 ship on tree c99659fd.

The move PR "Detach the old net qube in property-set:netvm" (RESUBMIT-V3-core-admin-1029-ben2-move-pr, head 8bea6f57) still conflicts with this tree in `qubes/vm/mix/net.py` (git merge-tree). The body names it and offers to rebase whichever PR is merged second. On the combined tree, the write goes right after the moved `detach_network()`.
