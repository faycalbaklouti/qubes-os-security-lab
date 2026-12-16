# RESUBMIT-V3-manager-487: held after shape2 round 1 (new tree 50328dfe, 2 blocking points)

16 Dec 2026, lane RESUBMIT-V3-manager-487 (Claude Fable 5.1, resumed session). Nothing was pushed, posted or queued;
the judge items stay in `out/queue-ready/` (their texts still describe tree 03259baa and are stale).

## What this session did (the orchestrator's steps 1-3)

- Fixed both round-4 regressions in the owner (`qubesmanager/settings.py`): the toggle branch rewrites every
  assignment a row stands for whose stored option differs from the new choice (one read rule `no_strict_reset()`
  shared with the reader; the `rewritten` list went away because an assignment shared by two rows is written once
  through its in-place options), and the removal pass iterates over the pre-Apply snapshot `old_devs`.
- Tests in their own commit: `test_605` now also carries a port-wide assignment without the option next to the
  device-specific one (clearing the row rewrites only the one with the option); new `test_610` removes and re-adds
  a missing device's row and checks that the same Apply keeps what it created; `test_608` feeds the mock the state
  before and after each Apply. Tree 50328dfe375887401acb708d9e81d9994bb2f337 (fix ba3f8d4, tests 242218e, branch
  `v3/487` in `work/qm`; `final.patch`, bundle `qubes-manager-487-v3.bundle`, sha256 2364490b...).
- CI in the Fedora 41 image as `.gitlab-ci.yml`: pylint 10.00/10, 427 passed, 1 skipped, screenshots job passed
  (`ci-final.log`). Arms (`arms.log`): the round-4 tree with the new tests fails `605`, `608`, `610`; `main` and
  the fix reverted fail `605`, `608`, `609`; the closed head's code fails `605`, `607`, `608`, `609`; each of seven
  one-line mutants fails at least one test. style-check shape: 0 failures, 2 warnings (size 109 non-test lines;
  one `same-stmt` on a loop the file already writes twice); commit messages 0 failures.
- Live run 6 on bare-metal Qubes OS 4.3.2 (perf3bm, KSM off, Xorg :0, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd,
  19:46-19:50 UTC, package 1.0.v3487r5 = tag v4.3.25-1 plus the two commits, exit 0, stock restored with `rpm -V`
  clean, qube removed, SWAP.log): seven of eight scenarios ran in all three arms; the round-4 case
  `two-assignments` shows the row selected with the commits and, after unselecting and Apply, the option removed
  from the device-specific assignment and the port-wide one untouched (official: row unselected, nothing changes).
  Whole-screen shots checked (`out/run6/shots/`). The `added-back` scenario did not run: qubesd refuses an
  assignment at a port that does not exist on the host (libvirt `virNodeDeviceLookupByName() failed`), so the
  corrected scenario (a lost device at the SMBus controller's port) is prepared in `work/live/` and deployed; the
  queued run 7 on this tree was cancelled before it started (no swap, no lock).

## Shape2 round 1 (GPT 6.3 Astra, on tree 50328dfe): shrink, 2 blocking points, both valid

1. Re-adding a missing device's row creates a port-wide assignment that the row (exact identity) never matches
   again: a third save tries to assign it again (qubesd rejects duplicates), and an option chosen for the re-added
   row is not read back. Fix in words (RESPONSES.md of the round): the creation branch gives a missing device's
   row its own assignment back (`device_id=dev.device_id`; present devices keep the port-wide assignment as on
   `main`); with that, nothing an Apply creates lacks a row, so the removal pass can go back to `main`'s fresh
   read (the `old_devs` snapshot is dropped, smaller diff). `test_610` is rewritten to the case the live host
   allows (a lost device at a port where another device sits): remove, Apply, add back with the option chosen,
   Apply (own identity assigned with the option, row read back as selected), Apply again (no calls).
2. The live claim for the added-back case was wrong for run 6 (setup refused by qubesd, see above). Withdrawn
   from SHAPE-CONTEXT.md; the corrected scenario runs with the next tree and will also do the third Apply.

Non-blocking: two surplus blank lines before `_set_assigned` in the test file (next tree); nothing else asked.

## What the orchestrator can do

- Grant the next round: a Claude implementation round for point 1 (one conditional in the creation branch, the
  removal loop back to `main`'s read, `test_610` rewritten, blank lines), CI, arms, package r6, live run on perf3bm
  or perf2bm (same hardware; both locks were held by other lanes at 19:52-20:10 UTC), then
  `council.py --item RESUBMIT-V3-manager-487-shape2 --round 2 --kind shape` on the new tree. If it ships: FACTS.md
  and REPLY-FACTS.md (already updated for the new design in `out/`) feed `prose_writer.py` for the body and the
  reopen request, cut-only rounds, style-check, proof page, bundle, and the two judge items with the new tree.
- Or leave #487 closed; the rewrite and its proof stay in the lane and the tracker.
