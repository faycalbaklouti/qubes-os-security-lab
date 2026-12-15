# PLAN: QubesOS/qubes-video-companion#48, revision by its code author

## Problem

When another qube calls `qvc.Webcam+<port>` with a port other than `dev-video0`, the sender prints "Unsupported webcam port ..." and carries on: it streams `/dev/video0` anyway. marmarek's `4dcf565` says the opposite: "Currently support only one value: "dev-video0" and refuse others."

## Owner note (qubes-code-quality C1.2)

1. Owner: `Webcam.__init__` in `sender/webcam.py`, which parses the service argument.
2. Existing idiom: every other invalid argument in that function prints its message and calls `sys.exit(1)` (three places, lines 46-64).
3. Sibling: `qubes-rpc/services/qvc.WebcamDetach` refuses any port other than `dev-video0` (`exit 2`). The sender keeps its own exit status 1, consistent within the sender.
4. Places this patch changes: one line, `sys.exit(1)` after the existing message.

## Options

A. Keep the code (one added `sys.exit(1)`, tree `2f7bda2e`) and replace only the commit message. The current body carries a test report for tests that aren't in the repository ("4 fail on main, 5/5 pass with fix") and says "Not tested live on a webcam", which stopped being true on 12 Dec.
B. Keep code and message as they are, with no force-push. The outdated test report stays in signed history.
C. Check the port in the shell wrapper `qubes-rpc/services/qvc.Webcam`, as `qvc.WebcamDetach` does. That is a second place doing the job the Python argument parser already owns.

## Maintainers' preference, with evidence

- The fix completes marmarek's own stated intent (`4dcf565`) with the idiom his function already uses three times.
- Commit bodies here give the reason in one or two sentences (guide section 5, `e65cb72`) and carry no test reports. `webcam:` is an existing prefix (`69a1bcb`, `ce725b8`), so the subject and the PR title stay.

## Verification

The code doesn't change. The live run will still be repeated with all three arms, because the proof of 12 Dec had only stock and PR:
- the sender package built from `main` (`b9a06e9`), from this commit, and from this commit plus `git revert`;
- each installed in turn in a throwaway backend qube on Qubes OS 4.3.2 (perf3bm, KSM off) with the `vivid` virtual webcam;
- `qrexec-client-vm <backend> qvc.Webcam+dev-video1` from a second throwaway qube, recording the exit status, bytes received and the sender's message.

The normal-use regression: `qvc.Webcam` with no argument and with `dev-video0` still streams. Then CI's shellcheck and pylint run on base and head.

The integration tests (`tests/qvctests/integ.py`) aren't run. They are `qubes.tests.SystemTestCase` classes that start their own qubesd (core-admin `qubes/tests/__init__.py:918`) and need QVC installed in the template, which the shared hosts don't allow. openQA runs them. Their webcam tests use the default port, which this change doesn't touch.

## Choice

A, after round 1 (GPT 6.3 Astra: A). Commit `1dd8d145`, tree `2f7bda2e` (unchanged), message:

    webcam: exit non-zero on unsupported port IDs

    The sender prints an error for a port other than dev-video0 but still
    streams the default camera, although 4dcf565 meant to refuse such ports.

    Fixes QubesOS/qubes-issues#11380
