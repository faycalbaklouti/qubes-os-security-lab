# DECISION: QubesOS/qubes-video-companion#48 (webcam: exit non-zero on unsupported port IDs [bug:low])

Decision: keep the code, replace the commit message. The tree stays `2f7bda2e7a32117742133ad3cc64d8d6f6336ce4`; the new commit is `1dd8d145d2fe098f6880bbbb0be2a3c37261ee15` (same author and author date, new message).

State read on 15 Dec: PR head `63d4b5b8`, base `main` `b9a06e94` (current), one commit, no review, no comment. QubesOS/qubes-issues#11380 has labels only (`P: minor`, `needs diagnosis`, `pr submitted`), with no maintainer comment. No reply is owed.

## Why the code stays

- Owner: `Webcam.__init__` in `sender/webcam.py` parses the service argument. Its three other invalid-argument branches print a message and call `sys.exit(1)` (lines 46-64). The PR adds the same `sys.exit(1)` to the fourth branch, the port check marmarek added in `4dcf565`, whose message says the sender should "refuse others" (ports other than `dev-video0`).
- There is no second place doing the same job. The shell wrapper `qubes-rpc/services/qvc.Webcam` passes the argument through. The detach service checks its own argument (`exit 2`), which is a different entry point.
- One changed non-test line. Nothing in it is issue-shaped (no comment, no new name).
- `style-check --kind shape` on the tree: 0 failures, 0 warnings.

## Why the commit message changes

The old message claimed "Tested with unit tests (`4` fail on `main`, `5/5` pass with fix). Not tested live on a webcam." Those tests aren't in the repository, and the live test had been done on 12 Dec, so signed history would carry two wrong statements. It also had three body lines over 72 columns and code identifiers in every sentence (`style-check --kind commit-msg`: 6 warnings). The new message is two sentences and the issue line (1 warning, the `webcam:` prefix, which is in this file's history: `69a1bcb`, `ce725b8`).

## Size

`git diff --shortstat origin/main`: PR head `1 file changed, 1 insertion(+)`; revision the same, with the same tree.

## Not done, and why

- No integration test in `tests/qvctests/integ.py`. Those are `qubes.tests.SystemTestCase` classes that start their own qubesd and need QVC in the template (openQA runs them). Every commit under `tests/` is marmarek's, and the webcam tests there use the default port, which this line doesn't touch.
- Kind and priority stay `[bug:low]`. No security claim: the caller still has to be allowed by qrexec policy (default `ask`), and the stream is the same camera as with `dev-video0`.

Written by Claude Opus 5.5 (the writer gate's choice while Fable 5.2 is constrained).
