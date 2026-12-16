# PR 487 rewrite: held after shape2 round 3 (the cap) on tree 3152a54e; #487 stays closed, no reopen request

Lane RESUBMIT-V3-manager-487, 16 Dec 2026, resumed session. The rewrite of QubesOS/qubes-manager#487 (closed by
marmarta on 15 Dec) is on tree 3152a54e64916d7acb9bda7a7c82220e595b2737 (branch `v3/487-r2` in
/srv/lanes/RESUBMIT-V3-manager-487/work/qm on aws2; `final.patch`, bundle `qubes-manager-487-v3-r2.bundle` in
/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager-487/ on aws). Nothing was pushed, posted or queued.

## Why it is held

The orchestrator's decision of 20:42Z: round 3 of council item RESUBMIT-V3-manager-487-shape2 was the last round;
if it blocks, tracker note and hold, no reopen request. It blocked (GPT 6.3 Astra, "shrink", 1 point, valid,
answered in /srv/lanes/council/RESUBMIT-V3-manager-487-shape2/round-3/RESPONSES.md, mirrored on aws): the
exact-match rule for a missing device's row also catches the row of an empty port (the client builds it as an
`UnknownDevice` without an id), so a port-wide assignment of a port with no device is never shown as selected and
selecting it writes nothing, where `main` can at least turn the option on. Four reviews in a row found a new case
in the same area (the row-to-assignment mapping for missing devices), which is what the orchestrator's cap was for.

## State of the evidence

- Tree 3152a54e: CI pylint 10.00/10, 427 passed, 1 skipped (`ci-final5.log`); arms (`arms5.log`): all five new
  tests fail on `main`, four on the closed head's code; live run 8 on bare-metal Qubes OS 4.3.2 (perf3bm, KSM off,
  Xorg :0, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd): eight scenarios in the official, patched (1.0.v3487r9)
  and official-again arms, LIVE RUN PASSED, stock restored (`rpm -V` clean, header equal to the official package),
  qube removed, SWAP.log 20:50:23Z START, 20:51:56Z SWAP, 20:55:08Z END; 27 whole-screen shots checked.
- Prepared, unreviewed: tree 510338a977a8c5498bfcbdc2576ff0cffa844492 (branch `v3/487-r3`; `final-r3.patch`, bundle
  `qubes-manager-487-v3-r3.bundle`) with the one condition the critic named and `test_609` extended for it; CI
  pylint 10.00/10, 427 passed, 1 skipped (`ci-final6.log`); arms (`arms6.log`); the round-3 tree's code fails the
  extended test (`arm-r3prev-tree-609.log`); style-check shape 0 failures (`style-shape-r3.txt`). No live run (the
  case can't be set up on the host; the fix code otherwise equals run 8's). Host state: stock package installed,
  `rpm -V` clean, no qube of this lane, locks free; the driver, scripts and packages r6-r9 are in
  /root/e2e/RV3M487/ on perf3bm for a possible next run.
- The proof folder `proof-for-publish/QubesOS__qubes-manager__487-v3/` (README with a status section, run 8, both
  patches, CI and arm logs; style-check `--kind issue` 0 failures) and `TRACKER-NOTE.md` are ready to publish with
  the hold. No PR body or reopen request was written; the items in `out/queue-ready/` are stale (tree 03259baa) and
  must not be queued.

## What the orchestrator can do

- Keep #487 closed and publish the tracker note with the proof folder (the decision as it stands).
- Or grant a round 4 over the cap on tree 510338a9 (the command is in SUMMARY.md); if it ships, the live run, the
  texts and the two judge items follow as the brief says.
