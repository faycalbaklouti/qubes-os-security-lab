# Plan: QubesOS/qubes-core-admin-client#544, revision of the tests and the commit message

Author of this plan and of the revision: Claude Opus 5.5 (the writer gate's choice while Fable 5.2 and 5.1 are
unavailable). The posted commit 9b36a8a3 (on 9bd168a) was written by Claude Opus 5.5 too. This plan answers the shape
round of the posted tree (round-1: GPT 6.3 Astra and Gemini 4 Neon "shrink", Gemini 4 Carbon "ship"; the Claude Fable
5.2 critic returned nothing), with the answers in round-1/RESPONSES.md.

## Problem

In a qube that runs only the audiovm service (sys-audio), qvm-start-daemon asks for the GUI feature of every qube that
starts. The sys-audio policy denies that call, so each qube start logs a denied admin.vm.feature.CheckWithTemplate+gui
call in dom0, which 4.3 also shows as a notification (QubesOS/qubes-issues#10534, reported by a user; the fix in
`on_domain_spawn()` was suggested there). The two changed lines stay: no critic found a hunk to remove there. What
ships with them has two defects: test_044 leaves a coroutine that is never awaited (RuntimeWarning), and the commit
message says that on_domain_stopped() checks the service, which it doesn't.

## Owner note (C1.2)

1. Owner: `DAEMONLauncher.on_domain_spawn()` decides whether a domain-spawn event starts a stubdomain GUI daemon;
   `self.enabled_services`, filled in main(), says which services this daemon runs.
2. Reused: the inline service check of the siblings; no helper exists (all three critics searched for one).
3. Siblings: on_domain_start() checks `"guivm" in self.enabled_services` before its GUI branch, and so do
   on_connection_established() and on_property_preload_set(); on_domain_stopped() only cleans up.
4. Places this revision changes: the two tests in TC_00_qvm_start_gui and the commit message; the two production lines
   are byte-identical to the posted commit. C3.7 count, "service checks in on_domain_spawn()": 1 on main, 1 on head.

## Options

A. Keep the posted commit, no push. The warning and the false sentence would ship.
B. One new commit on current main e0746d6 with the same two production lines. test_043 loses what it never reaches:
   the `asyncio.ensure_future` patch, the `start_gui_for_stubdomain` patch with its assert, and the unused sys-audio
   entry of admin.vm.List. The expected_calls fixture already fails on any GUI lookup: on main the test fails on the
   unexpected CheckWithTemplate "gui" call. test_044 uses `self.launcher` from setUp (guivm and audiovm, as dom0 runs
   it) and patches `start_gui_for_stubdomain` with a plain `unittest.mock.Mock()`, as test_039 patches `start_gui`.
   The commit message drops on_domain_stopped(), says what on_domain_start() really does, and ends with a bare
   `QubesOS/qubes-issues#10534` line, because the issue also lists denials this change doesn't touch
   (admin.vm.property.GetAll, admin.vm.device.block.Available, admin.vm.property.Get+klass).
C. Amend only the message on the old parent. The warning would still ship.

## Trade-offs

B changes no production line, so the posted live run (stock 4.3.36 against the same two lines on release4.3) still
covers the shipped code, and the tests get shorter. Rebasing costs nothing: qvm_start_daemon.py and its test are the
same on main and 9bd168a, and main carries the pylint fix 38dc70d under the pushed commit. The force-push replaces a
commit nobody has reviewed (the only maintainer action is a PipelineRetry on 15 Dec; that pipeline passed
checks:pylint and checks:tests).

## What the maintainers would prefer, with evidence

- test_039 in the same class patches a GUI coroutine method with a plain Mock under a patched ensure_future: the
  file's own idiom (qubesadmin/tests/tools/qvm_start_daemon.py lines 700-704 on main).
- A review fix is squashed into its commit and force-pushed (marmarek on #499: "can you squash the commits
  together?").
- Issue lines: `Fixes QubesOS/qubes-issues#N` for a fix, a bare `QubesOS/qubes-issues#N` line for related work (guide,
  section 5).
- Subject: `qvm-start-daemon:` is the prefix people use for this file (5f8b100 fepitre, fa79045 Rohit Yadav); kept.

## Must keep working (C1.5)

A daemon with the guivm service (dom0, a GUI qube, a combined GUI and audio qube) still starts the stubdomain GUI of
an HVM on domain-spawn (test_044; the posted live run); an audio-only daemon still starts audio for qubes (live run:
pacat-simple-vchan started in both arms); unwatched qubes and preloaded disposables are still skipped first.

## Base, tests, proof

CI's commands in the CI image (run-ci.sh): pylint; TC_00_qvm_start_gui on main with the new tests (test_043 fails,
test_044 passes), on the commit (both pass, no RuntimeWarning), and with the tool hunk reverted (test_043 fails); the
full suite on main and on the commit. Live: no new run, because the production lines are unchanged; the facts list
says the live run tested the same two lines as a 4.3 backport.

## Choice

B.
