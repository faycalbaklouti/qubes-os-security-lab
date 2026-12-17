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
