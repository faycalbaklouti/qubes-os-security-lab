# PLAN: QubesOS/qubes-core-admin-linux#250 under the 14 Dec rules

Author of this plan and of any commit change: Claude Opus 5.5 (writer gate fell back from Fable 5.2 and 5.1 on
provider errors; allowed by the 15 Dec amendment). #250 is ours, `[perf:low]`, open, no review or maintainer comment;
head c8d3742 (two signed commits) on a2ff2c3.

## Problem

Both commits carry a `Co-authored-by: sisyphus-dev-ai` trailer, which the 14 Dec rules forbid (C5.3; the user: "its
useless"), and the second commit's message has two sentences over 35 words and a semicolon (D0 S6 warnings).
Upstream main moved by f2120f6 and ben's 2532b67 ("Use admin utils wrappers for vm actions"), which changes three of
the files #250 touches; the orchestrator asked to rebase on current main and rerun the vmupdate tests.

## Owner note (C1.2), for the code that stays

1. Owner: `QubeConnection._collect_stderr()` owns turning a qube's untrusted stderr into progress (commit 1 adds
   `_parse_progress()` there); `SimpleTerminalBar` owns printing its own line (commit 2 drops `TerminalMultiBar`,
   which printed every bar on any change).
2. Reused: `FormatedLine`/`StatusInfo` and the status queue, `MultipleUpdateMultipleProgressBar`, conftest
   fixtures (`test_manager`, `test_pool`).
3. Ben's wrappers (`qubesadmin.utils.shutdown/start`) cover qube actions; #250 adds none (no shutdown, start or
   run), so nothing moves onto them. 2532b67 edits `QubeConnection.__exit__()` and the shutdown tests; #250 edits
   progress parsing and printing. `git merge` of c8d3742 into 2532b67 is clean.
4. Places changed: qube_connection.py, update_manager.py, the two test files; same as today.

## Options

A. Rebase both commits onto 2532b67 with no code change; reword: drop the trailers, split the two long sentences
   and the semicolon in commit 2. Keep two commits (two changes; the second relies on the first). CI lint and
   tests on the rebased tree; three arms of the new tests on the new base.
B. Reword on the old base a2ff2c3: tree e7092f18 stays (the proof's tree), GitHub still reports mergeable, but CI
   would not test #250 together with ben's change, and the orchestrator asked for the rebase.
C. Squash to one commit: no, they are separate changes and land as written (C5.2).
D. No revision: leaves two FAILs in commits that would land in signed history.

## Maintainers' preference (evidence)

A. Amend and force-push for fixes (gui-agent-linux #259); no merge commits from main in a PR (#71), so rebasing is
the accepted way to follow main; separate commits for separate changes are merged as written (guide section 5).

## Open point for the judge

Non-security: the user stopped new non-security submissions on 14 Dec. This is a revision of an existing PR that
only applies the 14 Dec commit rules and the requested rebase; the queue item says so and the judge decides.

## Checks before queueing

`style-check --kind commit-msg` clean on both messages, the same diff against the new base (177+/54-, 4 files),
CI lint and `run-tests.sh` with core-admin-client main, the new tests red on 2532b67 without the code and green
with it, shape round on the final tree by another model family.

## Decision after round 1 (RESPONSES.md)

A, with the one-caller helper `_parse_progress()` inlined into `_collect_stderr()` (C3.2): diff 162+/53-, down
from 177+/54-. Both messages reworded for D0 with the bare issue line. Checks: `git range-diff`, CI lint and
tests on main, the head and its first commit, the three arms, `style-check --kind shape` with one sentence per
WARN, a new live run on bare metal with RPMs from main 2532b67 and the head (core-admin-client main on
`PYTHONPATH` for 2532b67's `qubesadmin.utils` import), then the shape round on the final tree, FACTS.md for the
prose step, and a queue item that leaves publishing to the judge under the 14 Dec stop.

## Decision after round 2 (round-2/RESPONSES.md)

Scope cut: the second commit leaves #250 (its cited issue, QubesOS/qubes-issues#10473, is an OOM in the GUI's
details view, fixed in qubes-desktop-linux-manager 571655e and c2981c3) and becomes a tracker note. #250 is one
commit a6a034e (tree 997702d4) on main 2532b67, the first commit with its message written again from a new live run
(main, the commit, main again on bare-metal Qubes OS 4.3.2). Shortstat 162+/53- (4 files) to 49+/9- (2 files).
Title for the judge: `vmupdate: accept only progress values from 0 to 100 [bug:low]`. Then round 3 (patch) and the
shape round.
