# PLAN: QubesOS/qubes-video-companion#48, rework to the 15 Dec standard

## Problem

When the webcam service is called with a port other than `dev-video0`, the sender prints "Unsupported webcam port" and then streams the default camera anyway, recording the caller under the other port's QubesDB path, where dom0's device list never reads it. The PR (one commit, one line) adds the missing `sys.exit(1)`. The code was right, but a Gemini model wrote it, its commit message makes false test claims, and its body (about 525 visible words with lab names) doesn't meet the 15 Dec standard.

## Code: options

A. Keep the PR's commit and change only the body. Rejected: the brief requires code a Gemini model wrote to be written again, and the old commit message would put two wrong statements into signed history ("Tested with unit tests", "Not tested live").
B. Write the same one-line fix again from `main` with a new commit message (chosen). The tree comes out identical (`2f7bda2e`), so the 12 Dec end-to-end proof on that tree still holds. One commit. There's no test commit because the repository has no unit tests, and its openQA integration tests (`tests/qvctests/integ.py`) need a full Qubes system.
C. B plus a new integration test in `tests/qvctests/integ.py` that calls `qvc.Webcam+dev-video1` and expects a failure. Rejected for now: every commit under `tests/` is marmarek's, each test there needs openQA with QVC in the template, and a new system test for a one-line argument check is more than the fix needs (code C4.3). If a maintainer asks for it, it goes in its own commit.
D. Validate the port in the shell wrapper or in dom0's extension. Rejected: `Webcam.__init__` owns the argument parsing and already exits on the three other bad arguments.

Maintainer evidence: marmarek's `4dcf565` message says the sender supports only `dev-video0` "and refuse others". The three sibling checks in the same function print and `sys.exit(1)`. Commit subjects in this repository use the `webcam:` prefix (`69a1bcb`, `ce725b8`, marmarek).

## Text: options

The body is written by prose_writer.py from FACTS.md, the final diff, and three of marmarek's merged PR bodies (#45, #35, #28: two to four plain sentences, no headings).
1. Visible: two or three sentences, matching the commit body: what the sender does wrong, that `4dcf565` meant to refuse such ports, and what the change does. Then the bold "Testing and verification" spoiler: three to five sentences on where it ran (bare-metal Qubes OS 4.3.2, sender RPM built from `release4.3` with and without this commit, virtual `vivid` webcam), before and after, the normal-share regression, the untested physical webcam, and the proof link. Then one plain fold with the decisive lines: the command and the exit code and byte count before and after, with qubes named by role. Then `Fixes QubesOS/qubes-issues#11380` and the disclosure sentence (chosen).
2. Keep the current table and the screenshot visible. Rejected: testing info must not be bare visible text (marmarek, 15 Dec), and the screenshot only shows that a normal share still works, which one sentence in the fold says.
3. No folds, only a proof link. Rejected: the standard keeps the decisive lines in a fold.

Title stays `webcam: exit non-zero on unsupported port IDs [bug:low]`: the commit subject plus the tag.

## Choice after round 1 (GPT 6.3 Astra; RESPONSES.md in COUNCIL/RESUBMIT-V3-video-companion-PR-48/round-1)

Code B: one commit, `31f03e71`, tree `2f7bda2e`. The commit message leads with the observable failure and drops the QubesDB claim, which was wrong: dom0's extension does read `/webcam-devices/<port>`. No integration test commit, because C4.3 says no test that only reaches a guard (reasons in RESPONSES.md, point 4). Text option 1, with one plain fold per run (stock, with this change, normal share, CI lint), and the 12 Dec result scoped to `release4.3` plus this commit.

## Kind

`[bug:low]`, unchanged. No security claim: qrexec policy (default `ask`) still has to allow the call, and the stream is the camera `dev-video0` would give.
