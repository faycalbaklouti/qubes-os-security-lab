# PR 487 rewrite: held after shape2 round 1 on tree 50328dfe (two valid points, fix described)

Lane RESUBMIT-V3-manager-487, 16 Dec 2026, resumed session. The rewrite of QubesOS/qubes-manager#487 (closed by
marmarta on 15 Dec) is on tree 50328dfe375887401acb708d9e81d9994bb2f337 (branch `v3/487` in
/srv/lanes/RESUBMIT-V3-manager-487/work/qm on aws2; `final.patch`, `final.diff`, bundle `qubes-manager-487-v3.bundle`
in /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager-487/ on aws). Nothing was pushed, posted or queued.

## Why it is held

The orchestrator's instruction for this round: one fresh shape review (council item RESUBMIT-V3-manager-487-shape2,
round 1) on the new tree; if it blocks, record and stop. It blocked (GPT 6.3 Astra, "shrink", 2 points, both valid,
answered in /srv/lanes/council/RESUBMIT-V3-manager-487-shape2/round-1/RESPONSES.md, mirrored on aws):

1. the creation branch gives a re-added missing device's row a port-wide assignment the row can never match again
   (a third save would assign it twice; an option chosen on re-add is not read back);
2. the live claim for the added-back case (run 6's setup was refused by qubesd for a port that does not exist).

SUMMARY.md has the fix in words and the rewritten test for point 1 and the corrected live scenario for point 2.

## State of the evidence on tree 50328dfe

- CI (`ci-final.log`): pylint 10.00/10, 427 passed, 1 skipped, screenshots job passed. Arms (`arms.log`): twelve
  arms, every reference arm and mutant fails at least one of the five tests, the fix passes all ten strict-reset
  tests. style-check shape 0 failures (`style-shape.txt`); commit messages 0 failures.
- Live run 6 (`run6/logs/`, `run6/shots/`; perf3bm, KSM off, Xorg :0, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd):
  seven of eight scenarios in the official, patched (1.0.v3487r5) and official-again arms, whole-screen shots
  checked; stock restored (`rpm -V` clean, header equal to the official package), qube removed, SWAP.log entries
  19:46:11Z START, 19:47:34Z SWAP, 19:50:19Z END. The `added-back` scenario did not run (qubesd refused the
  setup); the corrected scenario is deployed in /root/e2e/RV3M487/ on perf3bm (`run-sc.sh`, `t02.py`) and waits
  for the next package.
- The proof folder `proof-for-publish/QubesOS__qubes-manager__487-v3/` still holds run 5 and the README for tree
  03259baa; it is rewritten only from the final tree.
- Texts: `FACTS.md` and `REPLY-FACTS.md` in `out/` describe the new design (to be adjusted for point 1's identity
  rule); `body.md` and `reply.txt` are the old tree's texts and must be written again by `prose_writer.py` from the
  final diff. The two judge items in `queue-ready/` are stale (tree 03259baa) and must not be queued.

## What the orchestrator can do

- Grant the next round (implementation on Claude, CI, arms, package r6, live run with the corrected scenarios on
  perf3bm or perf2bm, then `cd /srv/lanes/RESUBMIT-V3-manager-487/out && python3 /srv/lanes/council.py --item
  RESUBMIT-V3-manager-487-shape2 --round 2 --kind shape --repo QubesOS/qubes-manager --author
  anthropic/claude-fable-5-1 --context SHAPE-CONTEXT.md --context RESPONSES-shape2-round-1.md --context TREE.txt
  --context style-shape.txt --context ci-final.log --context arms.log --context PLAN.md final.patch` on the new
  tree). If it ships, the prose and queue steps follow as the original brief says.
- Or leave #487 closed (marmarta's request stands); the rewrite stays in the lane and the tracker.
