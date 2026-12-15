# Responses, council RESUBMIT-CODE-video-companion-w2-48 round 1 (plan)

Author: Claude Opus 5.5 (writer gate; Fable 5.2 unavailable at lane start). The round is `incomplete`: GPT 6.3 Astra answered, and both Gemini critics (4 Neon, 4 Carbon) timed out at 900 s with empty answers, which counts as not done. Round 2 runs again with both other families. `git diff --shortstat` against `main`: before the round `1 file changed, 1 insertion(+)` (PR head `63d4b5b`); after it the same, because the tree `2f7bda2e` is unchanged and only the commit message is new (`1dd8d145`).

## GPT 6.3 Astra

BLOCKING
1. "The stock arm doubles as the reverted arm". Accepted. The live run is repeated with three separate arms: the sender built from `main` `b9a06e9`, from commit `1dd8d145`, and from `1dd8d145` plus `git revert`. Each is installed in a throwaway backend qube with `vivid` on Qubes OS 4.3.2 (perf3bm), followed by `qrexec-client-vm <backend> qvc.Webcam+dev-video1` from a second throwaway qube. PLAN.md, Verification.
2. Integration and lint checks missing. Lint accepted: CI's two commands (`shellcheck -x -e SC1117 ...`, `PYTHONPATH=ci/test-packages pylint-3 $(find sender receiver scripts -type f -name '*.py')`, with CI's packages) run on base and head in a Fedora container. The integration suite is rejected for this lane, with the reason: `tests/qvctests/integ.py` subclasses `qubes.tests.extra.ExtraTestCase`, a `qubes.tests.SystemTestCase`, which starts its own qubesd servers (qubes-core-admin `qubes/tests/__init__.py:918`). It also needs QVC installed in the template (`setUp` skips otherwise). Neither is allowed on the shared bare-metal hosts, and openQA runs these tests. Their webcam tests use the default port (`qvc.Webcam` without an argument, `qvm-device` with `dev-video0`), which the one-line change doesn't touch, and the live regression covers the same `vivid` source.

NON-BLOCKING
3. Keep the check in `Webcam.__init__`, exit 1. Agreed, no change.
4. Present tense, name the sender. Fixed in the message: "The sender prints an error for a port other than dev-video0 but still streams the default camera, although 4dcf565 meant to refuse such ports."
5. Delete "Exit like the other argument checks do." Fixed (deleted).
6. Keep the `webcam:` subject, the PR title and `Fixes QubesOS/qubes-issues#11380`. Agreed, no change.
7. Remove the obsolete test report and the QubesDB claim from the commit. Fixed: neither is in the new message.
8. PLAN wording "runs to 191 characters". Fixed: PLAN.md gives the outdated test report as the reason.

CHOICE A: adopted.
