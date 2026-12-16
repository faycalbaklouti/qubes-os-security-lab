# PR 544 (QubesOS/qubes-core-admin-client): plan for the revision

Writer: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2), 16 Dec 2026.

## Problem

qvm-start-daemon in a qube that runs only the audiovm service (sys-audio) handles every domain-spawn event as if it were the GUI qube: it calls admin.vm.feature.CheckWithTemplate "gui", which sys-audio's policy denies, so each qube start logs a denied call in dom0 (a notification on 4.3), and for an HVM it may try to start a stubdomain qubes-guid in the audio qube. The PR (head 9b36a8a3, one commit, 61+/2-) returns early from on_domain_spawn() when the guivm service is not enabled, as on_domain_start() and on_domain_stopped() already do. Related to QubesOS/qubes-issues#10534.

## Code: keep

Owner: DAEMONLauncher.on_domain_spawn(); the fix makes its guard match its two siblings in the same class (two changed lines). No new helper.

## Commits (tests in their own commits)

1. tests: test_044 (GUI qube starts the stubdomain qubes-guid for a spawned HVM). It passes on main and pins the path the fix must keep.
2. The fix, message as posted (it has no trailer).
3. tests: test_043 (audio-only qube doesn't check the gui feature or start a stubdomain GUI). Fails on main.
Rebased on main e0746d6. 59 test lines for a 2-line fix: under the 60-line threshold; test_044 is the must-keep-working check for the normal GUI-qube path, so it stays unless the shape round says otherwise.

## Maintainer comment

marmarek's only comment is "PipelineRetry" (2026-12-15T03:05:04Z), a CI retrigger: no reply is owed.

## Text

Title unchanged: `qvm-start-daemon: skip stubdom GUI on audio-only spawn [bug:low]`. Visible: what the user sees (a denied-call notification in dom0 on every qube start when sys-audio runs), why (the spawn handler's guard), what changes. Testing fold: the live run the existing proof records, unit arms, CI per commit, untested scope, proof link. Trailers: `Related to QubesOS/qubes-issues#10534`, disclosure sentence.
## Decision after round 1 (council: GPT 6.3 Astra)

Options: (a) the guard in on_domain_spawn() (posted); (b) a policy rule `deny notify=no` for CheckWithTemplate+gui from the audio qube. marmarek in QubesOS/qubes-issues#10534 (2026-06-16): "Yes, I think you are correct" about this guard, and he proposed a policy rule only for the expected GetAll denial. So (a): it prevents the request itself. Code kept byte-identical. Tests: test_044 now asserts that ensure_future got the stubdomain coroutine (plain Mock, as test_039), test_043 uses the same Mock. New subject: "qvm-start-daemon: skip GUI checks in audio-only qubes". Commits: test_044, fix, test_043. No new live run (code unchanged; the bare-metal run of the identical 4.3.36 backport stays).
