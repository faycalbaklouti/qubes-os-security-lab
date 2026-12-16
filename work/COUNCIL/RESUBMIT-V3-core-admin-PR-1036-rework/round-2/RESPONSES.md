# Responses, council RESUBMIT-V3-core-admin-PR-1036-rework round 2 (patch)

Written by Claude Opus 5.5, 2026-12-16. Result: blocking, one valid critique (GPT 6.3 Astra, 2 blocking points, CHOICE B). `git diff --shortstat` against e4f81ba1: 41 insertions on the judged branch v3b/1036, 42 on the revised branch v3c/1036 (the one assertion below); the branch the first shape round judged had 42, so the revision doesn't grow.

Triage (C3.8): (a) the test assertion and three message fixes, below; (b) none; (c) the order dependency of the existing test pair, below; (d) none.

- BLOCKING 1, the live proof covers the separate-loop form, not this tree: accepted, and it stays open. The PR is held until a patched S3 run on an isolated nested lab has its before, after and normal-use results, with the QubesDB removal and the firewall qube's enforcement recorded separately. No private lab has room now (aws3 and aws4 don't answer; e2e1 reports CAPACITY WAIT); a monitor re-checks every 10 minutes.
- BLOCKING 2, the full CI results were of another tree: accepted. CI's commands ran on every commit of the revised branch: the fixture commit and the fix commit (ci/1036-fixture-v3b, ci/1036-fix-v3b: their trees are byte-identical in v3c) and the final tree 4207ceb7 (ci/1036-tests-v3c). Each is compared with `main` e4f81ba1's failing ids.
- NON-BLOCKING, keep the placement, `save()`, the broad `except` with its scope and the malformed-file check: accepted.
- NON-BLOCKING, the test would pass if the saved qube were never resumed: accepted; `expiring_vm.resume.assert_awaited_once_with()` added.
- NON-BLOCKING, give the new test its own `PREVIOUSLY_PAUSED` path: rejected. The module's tests all patch the same path; the new test passes whatever that file holds, because its qubes aren't named in it. The existing pair's dependency (`test_001_suspend_post` fails when run alone on `main`, because it reads the file `test_000_suspend_pre` writes; arms/1036-base-test001-alone) is a defect on `main`: its own tracker note, not folded in (C3.8 c).
- NON-BLOCKING, the fixture message: accepted ("use LocalVM as their spec, and LocalVM has no firewall attribute").
- NON-BLOCKING, the fix message's lead: rejected. The first paragraph gives the cause and then the effect, and its bound matches the QubesDB measurements of the proof; the firewall qube's delay is a limit in the PR text.
- NON-BLOCKING, the QubesDB update is conditional (`on_firewall_changed` reloads only for a running qube with a net qube): accepted. The fix message now says "updates the net qube's QubesDB for a running qube".
