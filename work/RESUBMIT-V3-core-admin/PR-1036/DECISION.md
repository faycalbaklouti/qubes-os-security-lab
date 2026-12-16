# QubesOS/qubes-core-admin#1036: rewrite (fold the save into the resume loop), held for its live run

Decision by the code author of this round, Claude Opus 5.5, 16 Dec 2026. Opus writes because Fable access is constrained (writer gate, `family.note`). The first form of the hook and the commit message are Claude Fable 5.2's (lane EXP-U27-ver); this round moved the hook into the resume loop, added the fixture commit and changed the test.

## The PR today

Open, head d3b98311, one commit on e4f81ba1, +42 lines (15 in `qubes/api/internal.py`, 27 in `qubes/tests/api_internal.py`). It is the head the earlier rework read on 14 Dec. No review and no comment by a person, only the codecov bot. No issue: the PR carries the explanation.

## How the decision changed during this round

1. I first kept the code (the earlier rework's commit e5cb6ef3, split into fix and tests). Shape round 1 (GPT 6.3 Astra) said shrink: the new step walks `self.app.domains` with the same `AdminVM`/`LocalVM` filters as the resume loop just below it, and the resume tasks run only at the `await` after that loop, so the save can move into it.
2. Back to step 2 of the brief: PLAN.md weighed A (keep the separate step, proven live), B (fold the save into the resume loop) and C (a shared iterator, rejected). The plan round (item RESUBMIT-V3-core-admin-PR-1036-rework, round 1) blocked on three points, all accepted: C3.7 and marmarek's #999 review favour one traversal; the test must check the order across qubes; a missing lab is no reason to keep A.
3. This lane's CI found that the fix commit alone fails `test_001_suspend_post`: the mock qubes are `Mock(spec=LocalVM)` without `firewall` or `log`. The fixture line passes on the base, so it is a first `tests:` commit.

## The owner note (C1.2)

1. Owner: `qubes.firewall.Firewall` holds the rules and their timer; `internal.SuspendPost` is where dom0 learns that the system slept.
2. Reused: `Firewall.save()` drops expired rules, fires `firewall-changed` (for a running qube with a net qube that updates the net qube's QubesDB) and schedules the timer for the nearest remaining end. The hook adds no expiry logic.
3. Siblings: the resume loop of `suspend_post()` already selects every local qube other than dom0; the save sits after its two filters and before the `previously_paused` check, so halted and previously paused qubes are covered too. Nothing in the repository sets an eager task factory, so every save runs before any resume task starts.
4. Places changed: the resume loop (9 lines); the mock-qube fixture (1 line); one test in `TC_00_API_Misc`.

The broad `except` keeps the form `suspend_pre()` uses: one broken `firewall.xml` must not stop the resume of the other qubes.

## What ships, branch v3c/1036 on e4f81ba1

1. 9a518573 `tests: give the mock qubes a firewall without rules`: the fixture line (passes on the base).
2. 534bc99e `Drop expired firewall rules on resume`: the earlier message, with "updates the net qube's QubesDB for a running qube" (patch round 2: the update is conditional).
3. 2a29fa62 `tests: drop expired firewall rules on resume`: a paused qube without temporary rules first, a paused qube with one second; the first qube's resume records whether the second's firewall was already saved; the saved qube is resumed too.

Tree 4207ceb7078d32d28ce309b858093929ac2214e8. `git diff --shortstat` against e4f81ba1: 42 insertions (9 non-test), the same total as the PR head and the earlier rework (15 non-test there).

## Checks

- CI's commands on each commit: the fixture commit and the fix commit give `main`'s results (1072 passed, the same failing ids, which are storage and pool tests the container can't run); the final commit 1073; pylint, mypy, black clean on all three.
- Unit arms on the final tree (whole module): the new test fails on the base with the test files added, all 5 pass on the head, the new test fails with the fix reverted. Extra arms: with each resume awaited inside the loop the test fails (`[False] != [True]`); with the earlier separate-loop form it passes.
- Shape round 3 on tree 4207ceb7: clean (ship).

## Held: what is missing

The published live proof (`proofs/QubesOS__qubes-core-admin__expire-on-resume`, tracker a66993cb) ran with the separate-loop form (blob 2035df8d); this tree's `qubes/api/internal.py` is blob 90848045. Patch round 2's blocking point 1 stands: the PR waits for a patched S3 run of this tree on an isolated nested lab (suspending a shared lab freezes other lanes' qubes), with the QubesDB removal and the firewall qube's enforcement recorded separately and the normal-use checks repeated. During this lane aws3 and aws4 didn't answer ssh and e2e1 reported `CAPACITY WAIT` at every 10-minute check. The harness of the earlier run is complete in the tracker (`tools/` of that proof); HOLD.md lists the steps. No queue item is written for this PR until that run exists; FACTS.md and the text follow from its numbers.

## Not part of this PR

`test_001_suspend_post` fails when run alone on `main`, because it reads the file `test_000_suspend_pre` writes (`/tmp/qubes-previously-paused.tmp`). That order dependency is on `main`: its own tracker note.
