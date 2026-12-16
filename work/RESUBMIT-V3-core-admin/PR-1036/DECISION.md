# QubesOS/qubes-core-admin#1036: rewrite (fold the save into the resume loop), live-tested on this tree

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


## Live run of this tree (16 Dec, second session)

The run HOLD.md asked for ran on a private nested lab on the lab host (4 vCPUs, 12 GiB, KSM on in the host, off in dom0), with `qubes-core-dom0-4.3.53-4.rv3ca`: tag v4.3.53 plus the three commits cherry-picked, fix hunk identical to the one on `main`. Three arms, each from a fresh dom0 boot, each with a no-suspend run and an S3 run (rule A 300 s, rule B 405 s, wake-up 45 s after A's end, 300 s observed after it):

| Arm | asleep | rule A had left at sleep | A left the firewall qube's QubesDB | A left its nftables | packets only A allowed, after A's end | B left QubesDB |
|---|---|---|---|---|---|---|
| signed 4.3.53-1 as installed | 205.5 s | 159.3 s | wake-up +157.8 s | wake-up +171.2 s | 655 UDP, 132 SYN | its end +101.7 s |
| this tree | 192.0 s | 146.5 s | wake-up +1.1 s | wake-up +29.1 s | 26 UDP, 5 SYN | its end +0.1 s |
| signed 4.3.53-1 again (`rpm -K` signatures OK, `rpm -V` clean) | 177.8 s | 131.3 s | wake-up +131.0 s | wake-up +155.1 s | 238 UDP, 51 SYN | its end +74.0 s |

Must keep working, with this tree: rule B kept working after the wake-up (66 packets) and left QubesDB 0.1 s after its end; 826 packets of the permanent allowed flow after the wake-up and 0 forbidden packets in the last 237 s; the three test qubes `Running` after the wake-up; the halted qube with a truncated `firewall.xml` logged `Failed to expire firewall rules: Premature end of data ...` and the resume went on, the file untouched; without a suspend, rules of 40 s and 70 s left QubesDB 0.0 s and 0.1 s after their ends. Each run's tcpdump capture and dom0's decoded log agree (`pcap-check.txt`).

The first attempt of the patched arm stopped at the disk passphrase prompt after its reboot (typed before the prompt was drawn). The unlock script now types again until the system switches to its real root, and the patched and stock-again arms ran again from a fresh reboot. The stock arm is from the first attempt's chain; nothing of the patched arm ran before the stop.

Also checked: the branch merges with the open head of QubesOS/qubes-core-admin#999 (31f22512) without conflict, and `qubes/tests/api_internal.py` and `qubes/tests/firewall.py` pass on the merged tree (61 passed, 2 xfailed); the commits cherry-pick onto `release4.3` d092db8b.

Proof folder: `proof-for-publish/QubesOS__qubes-core-admin__1036-r3/`. The lab and its qubes were removed at 04:37Z. The item is no longer held: FACTS.md, the body and the queue item follow.
