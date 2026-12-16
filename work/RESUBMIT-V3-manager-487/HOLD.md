# PR 487 rewrite: held for a granted shape round 4 (council cap)

Lane RESUBMIT-V3-manager-487, 16 Dec 2026. The rewrite of QubesOS/qubes-manager#487 (closed by marmarta on 15 Dec)
is complete and proven on tree 03259baa8a04fe0b58290c3e47a224298d271055 (branch `v3/487` in
/srv/lanes/RESUBMIT-V3-manager-487/work/qm; bundle `qubes-manager-487-v3.bundle` and `final.patch` in
/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager-487/ on aws). Nothing was pushed, posted or queued.

## Why it is held

The council runs three rounds on its own. Round 1 (plan) and round 2 (patch) each blocked on real points that
were fixed (RESPONSES-round-1.md, RESPONSES-round-2.md). Round 3 (shape, on tree 1d667fb1) said shrink with two
real points, both reproduced and fixed in the owner (RESPONSES-round-3.md):

1. a port-wide assignment matched the row of a missing device at the same port, so that assignment survived the
   removal of its device: now one rule in one place (`assignment_has_row()`: a present device stands for every
   assignment that matches it, a missing device's row for its own assignment only), used by the reader, the
   toggle and the removal loop;
2. a device-only assignment with two rows was unassigned and reassigned twice when both rows changed: now the
   rewritten assignments are recorded within one Apply.

Both have a test and a mutant that fails it (`arms.log`). The shape review must say ship on the exact tree that
ships, so the new tree needs a shape review, which is round 4.

## What the orchestrator can do

- Grant it: `touch /srv/lanes/council/RESUBMIT-V3-manager-487/GRANT-ROUND-4` on this host (aws2), then run
  `cd /srv/lanes/RESUBMIT-V3-manager-487/out && python3 /srv/lanes/council.py --item RESUBMIT-V3-manager-487
  --round 4 --kind shape --repo QubesOS/qubes-manager --author anthropic/claude-fable-5-1 --context
  SHAPE-CONTEXT.md --context RESPONSES-round-3.md --context TREE.txt --context style-shape.txt --context
  ci-final.log --context arms.log final.patch`. If it says ship on tree 03259baa, the rest is ready: FACTS.md,
  REPLY-FACTS.md, the proof folder (`proof-for-publish/QubesOS__qubes-manager__487-v3/`, README with the per-step
  model table), the live logs and screenshots. The body and the reopen request are then written by
  `prose_writer.py`, cut-only reviewed and style-checked, and the two judge items queued (the lane or a fresh
  writer lane can do it from these files).
- Or leave #487 closed (marmarta's request stands); the rewrite stays in the proof folder.

## Evidence on tree 03259baa

- CI in the Fedora 41 image as `.gitlab-ci.yml`: pylint 10.00/10, 426 passed, 1 skipped (`main`: 422), screenshots
  job passed (`ci-final.log`, `ci-main.log`). Arms (`arms.log`): `test_605`, `608`, `609` fail on `main` and with
  the fix reverted; `607`, `608`, `609` fail with the closed head's per-port code; `609` fails with a truthiness
  read, with the lost row built from `ass.device`, and with the plain `matches()` removal rule; `608` fails
  without the rewrite record.
- style-check shape: 0 failures (84 changed non-test lines, 119 test lines, one `same-stmt` warning on a loop the
  file already writes twice). Commit messages: 0 failures, 0 warnings.
- Live, bare-metal Qubes OS 4.3.2 (perf3bm, KSM off, Xorg :0, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd):
  run 5 (18:38-18:42 UTC, tree 03259baa, package 1.0.v3487r3, exit 0) with the six scenarios in the official,
  patched and official-again arms, whole-screen shots visually checked (the dialog shows the device selected with
  the commits and unselected with the official package); stock restored with `rpm -V` clean and the throwaway qube
  removed (SWAP.log). The proof folder holds that run; its README passes style-check (0 failures).
- Texts: body.md and reply.txt are written from the final diff by prose_writer.py (Claude Fable 5.1), cut-only
  reviewed by GPT 6.3 Astra (both rounds clean) and style-checked (0 failures). The two judge items are ready in
  `queue-ready/` here (RESUBMIT-V3-manager-487-body.json, RESUBMIT-V3-manager-487-reopen-ask.json): after a round 4
  that says ship on tree 03259baa, move them to JUDGE-QUEUE/items/. If round 4 shrinks the tree, the texts are
  written again from the new diff.
