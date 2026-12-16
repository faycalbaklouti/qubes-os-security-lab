# RESUBMIT-V3-manager-487: held after shape2 round 3 (the cap) on tree 3152a54e; no reopen request

16 Dec 2026, lane RESUBMIT-V3-manager-487 (Claude Fable 5.1, resumed session). Nothing was pushed, posted or queued.
The orchestrator's decisions of 20:13Z and 20:42Z apply: round 3 was the last round, and a block means a tracker
note and a hold without a reopen request. The stale judge items in `out/queue-ready/` must not be queued.

## What this session did

1. Shrink (the 20:13Z decision): the change is now only the device identity across the reader, the dialog and
   Apply, the option parser (the values qubesd reads as on; qubes-core-admin release4.3 commit 11420da, version
   4.3.54), the removal of the option when cleared, the rewrite of each differing assignment, and the read-back
   after Apply. Row creation for missing devices and the removal pass are `main`'s again. Fix commit: 2 files,
   +46/-30 (was +76/-33 on tree 50328dfe); tests: five, all fail on `main`, the closed head's code fails four. CI
   (Fedora 41 image, as `.gitlab-ci.yml`): pylint 10.00/10, 427 passed, 1 skipped, screenshots passed. Live run 7
   on perf3bm (official, package r6 from the tree, official again; seven scenarios; stock restored, `rpm -V`
   clean) passed, `out/run7/`. The live driver fails closed now (a failed or short setup, or a driver error, fails
   the run; `added-back` dropped since the change no longer touches re-adding).
2. Shape2 round 2 (GPT 6.3 Astra, tree fdaffcde): one valid point, a port-wide assignment at a port with lost
   device rows got rewritten when a lost row was selected (the official package does the same, worse). The
   orchestrator allowed one final round (20:42Z). Fix: one module function `strict_reset_assignments()` (a
   present device: every matching assignment; a missing device's row: its own assignment only), used by the
   reader and Apply's rewrite loop; `test_609` extended through save, Apply and read-back; the live driver got the
   `lost-at-port` scenario. Tree 3152a54e64916d7acb9bda7a7c82220e595b2737 (fix b9ded03 +57/-30, tests 32ab22d;
   `final.patch`, bundle `qubes-manager-487-v3-r2.bundle`, sha256 49e7ddf7...). CI: pylint 10.00/10, 427 passed,
   1 skipped (`ci-final5.log`); arms (`arms5.log`): all five tests fail on `main`, four on the closed head, and
   the round-2 tree's code fails the extended `test_609` (`arm-prev-tree-609.log`). style-check shape: 0 failures,
   3 warnings (size 87 non-test lines, test ratio 120/35 at the limit, the file's own `selected_list` loop idiom).
   Live run 8 on perf3bm (boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, KSM off, Xorg :0, 20:50-20:55 UTC, package
   1.0.v3487r9 = tag v4.3.25-1 plus the two commits, same added and removed lines as on `main`): eight scenarios
   in all three arms, LIVE RUN PASSED, stock restored with `rpm -V` clean and the header equal to the official
   package, qube removed, SWAP.log entries 20:50:23Z START, 20:51:56Z SWAP, 20:55:08Z END. The `lost-at-port` case:
   the official package writes the option to the present device's port-wide assignment and then shows both rows
   selected; with the commits the missing device's own assignment gets it and only that row shows selected.
   Whole-screen shots checked (`out/run8/shots/`, 27 files).
3. Shape2 round 3 (GPT 6.3 Astra, tree 3152a54e): one valid point, verdict shrink: the exact-match rule for
   missing devices also catches the row of an empty port (an `UnknownDevice` without an id), so a port-wide
   assignment of a port with no device is never shown as selected and selecting it writes nothing, while `main`
   can at least turn the option on there. Answered in council RESUBMIT-V3-manager-487-shape2/round-3/RESPONSES.md
   (also `out/RESPONSES-shape2-round-3.md`). The cap is reached, so the lane holds.
4. Prepared, unreviewed, for the orchestrator's decision: branch `v3/487-r3`, tree
   510338a977a8c5498bfcbdc2576ff0cffa844492 (`final-r3.patch`, bundle `qubes-manager-487-v3-r3.bundle`, sha256
   f0a74c4b...): the one condition the critic named (`isinstance(dev, UnknownDevice) and dev.is_device_id_set`) and
   `test_609` extended with a port-wide assignment of an empty port (row 4 expected selected before and after the
   Apply). CI: pylint 10.00/10, 427 passed, 1 skipped (`ci-final6.log`); arms (`arms6.log`): `main` fails all
   five, the closed head four; tree 3152a54e's code fails the extended `test_609` (`arm-r3prev-tree-609.log`).
   style-check shape 0 failures, 3 warnings (`style-shape-r3.txt`). Not run live (the case can't be set up on the
   host: qubesd refuses an assignment at a port with no device; the eight live scenarios of run 8 cover the same
   fix code except that one condition).

## Proof folder and tracker note

`out/proof-for-publish/QubesOS__qubes-manager__487-v3/`: README (status section says the rewrite is held and why,
with `final-r3.patch` as the prepared fix; style-check `--kind issue` 0 failures, 52 warnings: semicolons and long
sentences in the scenario table and the trace captions, and parentheticals naming files; a proof page carries
them), run 8 logs and 27 shots, `final.patch` (tree 3152a54e), `final-r3.patch` (tree 510338a9), CI, arms and the
previous-tree arm logs. `out/TRACKER-NOTE.md` is the short note for the tracker (ACTIONS or the held list) that the
orchestrator or a judge can publish with the folder. The texts for the PR body and the reopen request were not
written (no ship).

## What the orchestrator can do

- Leave #487 closed (the decision as it stands): publish the proof folder and the tracker note; the stale items in
  `out/queue-ready/` are deleted or ignored.
- Or grant a round 4 over the cap on tree 510338a9: `cd /srv/lanes/RESUBMIT-V3-manager-487/out && python3
  /srv/lanes/council.py --item RESUBMIT-V3-manager-487-shape2 --round 4 --kind shape --repo QubesOS/qubes-manager
  --author anthropic/claude-fable-5-1 --context SHAPE-CONTEXT.md --context RESPONSES-shape2-round-3.md --context
  TREE-r3.txt --context style-shape-r3.txt --context ci-final6.log --context arms6.log --context
  arm-r3prev-tree-609.log --context run8/logs/2-with-the-commits.log --context PLAN.md final-r3.patch` (SHAPE-CONTEXT.md
  describes tree 3152a54e; the diff to 510338a9 is one condition and the test); if it ships, a live run with
  package r10 from that tree (the driver and host setup are in place: `flock -n /root/e2e/LOCK flock -n
  /root/e2e/LOCK.display bash /root/e2e/RV3M487/live.sh` after copying the package and setting TEST in live.sh),
  then FACTS.md and REPLY-FACTS.md (updated for the one-function rule) feed `prose_writer.py` for the body and the
  reopen request, the cut-only rounds, style-check, the proof page and the two judge items.
