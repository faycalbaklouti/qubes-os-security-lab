# Facts: QubesOS/qubes-core-admin-client#544 (qvm-start-daemon: skip GUI checks in audio-only qubes [bug:low])

## Symptom
With a separate audio qube (sys-audio set up by the qvm.sys-audio Salt formula), starting a watched HVM qube that uses it makes dom0 log a denied admin.vm.feature.CheckWithTemplate+gui call from the audio qube, and Qubes OS 4.3 shows a "Denied: admin.vm.feature.CheckWithTemplate+gui" notification each time. Reported by a user in QubesOS/qubes-issues#10534; marmarek agreed with the diagnosis there ("Yes, I think you are correct"), while the GetAll denial in the same issue is expected and is not changed here.

## Who and when
Users with a separate audio qube that runs qvm-start-daemon with only the audiovm service; each start of a watched qube that uses that audio qube.

## Cause
on_domain_spawn() returns early only when the guivm service is enabled and the qube's guivm is another qube. In a qube that runs only the audiovm service that check is false, so the handler falls through to the gui feature check, which the sys-audio policy denies (it allows CheckWithTemplate only for +audio and +audio-model).

## The change
on_domain_spawn() returns early when the guivm service is not enabled, the same service on_domain_start() requires before it starts a GUI daemon. With the guivm service enabled (dom0, a GUI qube, a combined GUI and audio qube) nothing changes. Two changed lines. Commits: a test for the GUI-qube path (passes before and after), the fix, a test for the audio-only path.

## Why this design
It prevents the request itself; a policy rule with notify=no would hide the notification and keep the useless call.

## Verification
- Live (12 Dec, earlier run; the code change is identical): bare-metal Qubes OS 4.3.2 (KSM off), an audio qube set up like qvm.sys-audio (Fedora 44, audiovm service only, the formula's 16 policy rules), an HVM qube using it. Stock python3-qubesadmin 4.3.36 in the audio qube: dom0 logged `admin.vm.feature.CheckWithTemplate+gui: e2e-l2-saud -> e2e-l2-hvm: denied` once per start and showed the notification (full-screen screenshot). With the fix (cherry-picked onto release4.3 = v4.3.36, the code hunk applied unchanged, Fedora 44 RPM installed in the audio qube): no such call and no notification. In both runs CheckWithTemplate+audio and +audio-model were allowed and the audio qube started pacat-simple-vchan for the HVM, "Connected to device qubes-sink".
- Unit tests (this revision, CI image from GitLab's qubesos-ci): test_043 (audio-only) fails on main e0746d6, passes on the branch, fails with the fix reverted; test_044 (GUI qube schedules the stubdomain qubes-guid) passes in all three.
- CI jobs (pylint, full run-tests with ENABLE_SLOW_TESTS=1) on main and each commit: pylint 10.00/10; run-tests errors only where main has them (test_300_r4_no_space twice, which needs a tmpfs mount the container doesn't allow; intermittent Xlib connection resets under xvfb in other qvm_start_daemon tests).
- Not covered: a real sys-audio with a PCI sound card; a combined GUI and audio qube was not run live (code path unchanged). Package freshness against current-testing not checked in the live run.
- Proof: PROOF_URL (the 12 Dec bare-metal run with screenshots and the screen recording is linked from it)

## References
Related to QubesOS/qubes-issues#10534
