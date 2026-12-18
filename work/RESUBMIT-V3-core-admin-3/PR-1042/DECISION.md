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


## 18 Dec 2026: the #1044 rule (ben-grande, #1044 comment 7821201640)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), after the orchestrator's decision of 18 Dec 00:20 UTC on plan round 3 (ORCHESTRATOR-DECISIONS.md).

Decision: **rewrite** (kind `pr-revision`), on top of the 17 Dec revision c99659fd, which was never pushed. The posted head is still 8cde6933.

The question: can the drop-all write in property-set:netvm raise for one qube and stop a default_netvm change for the other qubes, the failure ben-grande pointed out for `detach_network` on #1044? Only through `libvirt.libvirtError` from the shared-address check: `other.is_running()` asks libvirt when qubesd has no cached state for that qube (after a failed kill) and raises when the connection can't be reopened. QubesDB errors were already caught (the table is in PR-1042/r1044/HELD-r1044.md).

What changed against c99659fd:
- `block_in_netvm()` also catches `libvirt.libvirtError` and logs it with the existing warning, as `on_domain_started_net()` does for per-qube network errors. The docstring says so.
- The pre-set snapshot skips a netvm loop (`self.netvm not in self.app.domains.get_vms_connected_to(self)`, the load check's own predicate). Patch round 1 found that breaking a loop on load hung qubesd when the old net qube runs: the snapshot read `self.ip6` through the loop.
- A module-level `_address(vm, addr_family)` returns None for an address that can't be computed. Patch round 2 found that a disposable with dispid 0 has no IPv4 address (`get_new_unused_dispid()` draws 0 to 9999, `vmid_to_ipv4()` rejects 0), so the new reads raised `ValueError` during another qube's shutdown or the disposable's own netvm removal. Main's own reads of that address are left alone (tracker note 4).
- The shared-address check compares only the matching family (`other.ip6 if addr_family == 6 else other.ip`), the file's own idiom.
- Tests: new test_213 in `qubes/tests/app.py` (the default_netvm loop with the real app, and the dispid-0 disposable); test_148 moved into test_147's patched block, so the loop check runs with the net qubes counted as running; test_181's shared-address sub-test covers both families.

Plan round 3's point (the pre-set probe adds one libvirt lookup for a halted client) was rejected by the orchestrator as mock-only (C3.8 (d)); the reasoning and the code path are in that round's RESPONSES.md.

Firewall safety of a failed write: a failed update can leave the earlier rules active, as on main. If the write fails after the old entries were removed, the address has no `policy` entry, and qubes-firewall reports a parse error and blocks the address when it next reads it (qubesagent/firewall.py:122-123, 313-318). A failed shared-address check writes nothing for that address, so the other running qube keeps its rules.

Commits on main fb2b66d8 (branch rev-g-1042): a864a366 `Block a qube's address in the netvm it leaves` (`qubes/vm/mix/net.py` +72 -5), 9bcf46d5 `tests: check the rules left in a qube's old netvm` (`qubes/tests/vm/mix/net.py` +130, `qubes/tests/app.py` +51). Tree cf760e768b256e5bb14eeb5b5e765e9f974e42ba. `git diff --shortstat` against main: c99659fd 2 files changed, 200 insertions(+), 5 deletions(-); now 3 files changed, 253 insertions(+), 5 deletions(-). The growth answers ben's #1044 point and the two failure paths the patch rounds reproduced, not size or duplication. All code in this revision was written by Claude Opus 5.5 in this lane, on top of the earlier revision's code (Claude Fable 5.2 and Claude Opus 5.5).

Councils (critic GPT 6.3 Astra each round): plan RESUBMIT-V3-core-admin-3-PR-1042-rule1044-plan rounds 1-3 (round 3's point rejected by the orchestrator as mock-only, C3.8 (d)); patch RESUBMIT-V3-core-admin-3-PR-1042-rule1044-patch rounds 1-2 blocked (netvm loop on load, dispid 0), round 3 clean; shape RESUBMIT-V3-core-admin-3-PR-1042-rule1044-shape round 1 ship on tree cf760e76.

Live run on bare-metal Qubes OS 4.3.2 (dom0 without KSM, boot_id 7824a2b8), two jobs under /root/e2e/LOCK with SWAP.log START and END lines: stock 4.3.53-1, the previous version 4.3.53-2.setb, this version 4.3.53-2.r1044g (v4.3.53 plus a864a366, sha256 030c2a5a...), then stock again.
- N1 and N2 (default_netvm change with two running qubes, one of them paused): stock leaves both accept rules in the old net qube. Both PR versions leave only the drop policy, which nftables applies.
- F1 (libvirt stopped after a failed kill of the sharing qube): fails in qubesd's own pre-set check of the first qube on every package. 4.3.53 doesn't cache the running state; main does since bec21370. So on 4.3 an outage can't reach this code.
- F1v (the sharing qube's libvirt domain removed outside qubesd, so checking whether it runs raises `libvirtError: Domain not found`): stock completes and writes no drop rules. The previous version stops at qube1 with a traceback through `reload_firewall_for_vm()` into `is_running()`, and the change isn't saved. This version logs "Cannot block traffic in netvm: Domain not found ..." on qube1, blocks qube2's address, and saves the change.
- L1 (qubesd starts with a netvm loop of two running net qubes in qubes.xml): stock 0.6 s, this version 0.7 s, both with "netvm loop detected". The previous version wasn't run live, because it would hang qubesd on a shared host (unit arm).
- Both jobs ended with the stock package, `rpm -V` the same as before, default_netvm unset, default-dvm's netvm back to the default, no test qube left and the lock released.

Proof folder: proof-for-publish/QubesOS__qubes-core-admin__1042-rule1044 (the 17 Dec packet test is in its previous-version-20261217/).
