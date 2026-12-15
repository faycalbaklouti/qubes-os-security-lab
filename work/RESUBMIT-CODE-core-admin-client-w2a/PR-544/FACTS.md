# Facts for QubesOS/qubes-core-admin-client#544

Input for the prose step, not a text to post. Written 15 Dec 2026 by Claude Opus 5.5 from the final diff (commit 80ef264b, tree e9e9d570) and the proof folder of the posted commit, whose production lines are unchanged. Placement marks: V visible, F fold, P proof folder only, X drop.

## The item

- PR https://github.com/QubesOS/qubes-core-admin-client/pull/544, branch `faycalbaklouti:fix/qvm-start-daemon-audio-only-spawn`, base `main`. One commit replaces the PR's one commit.
- Title: unchanged, `qvm-start-daemon: skip stubdom GUI on audio-only spawn [bug:low]` (the commit subject is unchanged).
- Issue: QubesOS/qubes-issues#10534 (open, a user's report, "Audio VM causes many failed qrexec policy notifications"; the fix in `on_domain_spawn()` was suggested in the issue's comments). The commit and the PR text reference it with a bare `QubesOS/qubes-issues#10534` line, not `Fixes`, because the issue also lists denied calls this change doesn't touch.
- No review and no comment by a person on the PR: only marmarek's PipelineRetry of 15 Dec 03:05 UTC, after which checks:pylint and checks:tests passed. So no reply goes with the revision.

## Facts

- [V] Symptom: with a separate audio qube (sys-audio), every qube start logs a denied `admin.vm.feature.CheckWithTemplate+gui` call from the audio qube in dom0, and Qubes OS 4.3 shows it as a "Denied" notification.
- [V] Cause: qvm-start-daemon in the audio qube runs only the audiovm service. Its domain-spawn handler returned early only when the guivm service was enabled and the starting qube's GUI qube was another qube. With the guivm service off that check was false, so the handler asked for the qube's `gui` feature, which the sys-audio policy doesn't allow, and for an HVM it could try to start a stubdomain GUI daemon in the audio qube.
- [V] Change: the handler returns early when the guivm service isn't enabled. `on_domain_start()` checks the same service before it starts a GUI daemon. Qubes that run both services (dom0, a combined GUI and audio qube) behave as before.
- [V] Verification: live on bare-metal Qubes OS 4.3.2, with an audio qube set up as `qvm.sys-audio` does, stock python3-qubesadmin 4.3.36 against the same two lines on `release4.3`. Starting an HVM qube logged 1 denied CheckWithTemplate+gui call and showed the notification with the stock package, and 0 and none with the change. Audio (pacat-simple-vchan) started in both.
- [V] Proof link: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e392257d67b81fdb0526be7d68ebc96d0f5c3e0b/proofs/QubesOS__qubes-core-admin-client__544/README.md (the production lines are the ones that run tested).
- [V or F, the judge decides] Screenshots in that folder, checked by eye on 15 Dec: `544-stock-denied-notification.png` (1024x768, the whole dom0 screen) shows the "Denied: admin.vm.feature.CheckWithTemplate+gui" notification from the audio qube as the HVM qube starts, and `544-pr-no-notification.png` shows the same start without it. Both also show lab qube names in notifications and window titles of other tests on the shared display. The folder's GIF and MP4 are not formats to embed (no animated images; video only as WebM VP9), and the screenshot pair shows the result on its own.
- [V, one clause] Limit: the other denied calls listed in #10534 (`admin.vm.property.GetAll`, `admin.vm.device.block.Available`, `admin.vm.property.Get+klass`) are not addressed.
- [F] Unit tests in `TC_00_qvm_start_gui`: test_043_domain_spawn_audiovm_only fails on main (the handler makes the unexpected CheckWithTemplate "gui" call), passes with the change, and fails with the tool hunk reverted. test_044_domain_spawn_guivm checks that a daemon with the guivm service still starts the stubdomain GUI of an HVM; no test called `on_domain_spawn()` before. CI's commands in the CI image GitLab uses: the class passes (30 tests, 2 skipped as on main), pylint 10.00/10, the full suite 895 tests with the same 2 errors as main (test_300_r4_no_space, a `sudo mount` in the container).
- [F] Release 4.3 is affected (the live run used `release4.3`), and the change applies there.
- [X] Lab qube names, lane names, KSM and host details beyond the release.

## What changed in this revision

- `qubesadmin/tools/qvm_start_daemon.py`: nothing; the two lines are the posted ones.
- Tests: test_043 drops patches that no run reaches and an unused qube; test_044 uses the class's launcher and a plain `Mock()`, because the posted version left a coroutine that was never awaited (RuntimeWarning).
- Commit message: no longer says that `on_domain_stopped()` checks the service (it doesn't); says what `on_domain_start()` checks; a bare issue line instead of "Related to".
- Base: current `main` e0746d6 instead of 9bd168a.
- `git diff --shortstat` against the base: 61 insertions and 2 deletions before, 50 insertions and 2 deletions after.

## Models, for the disclosure line (from RESUBMIT-ATTRIB/attribution.json and this lane's records)

- Finding: no model finding is on record; the bug and the fix come from the users in QubesOS/qubes-issues#10534.
- Verification: Claude Opus 5.5 (the live run of 12 Dec, lane L2; unit arms and CI of this revision, this lane).
- Patch: Claude Opus 5.5 (the two lines of the posted commit; the tests and the commit message of this revision).
- Review: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (this revision's council rounds).
- Text: to be written by the prose step. Part of the posted body was written by Gemini 4 Neon (attribution record); the new body replaces it.
