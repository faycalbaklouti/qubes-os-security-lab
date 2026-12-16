# DECISION: QubesOS/qubes-video-companion#48 (webcam: exit non-zero on unsupported port IDs [bug:low])

Decision: rewrite in this lane with the same behaviour, the same single-commit layout and a new commit message. The line comes out byte-identical to the PR's, so the tree is unchanged: `2f7bda2e7a32117742133ad3cc64d8d6f6336ce4`. New commit `99a1b4d6e5a131339305c95bb5e016ea84ca311b` replaces `63d4b5b8c828781664a6569f5b32491637d5bdb3`. Queue kind `pr-revision`, because the commit changes even though the tree doesn't.

State read on 16 Dec 04:50 UTC: PR head `63d4b5b8`, base `main` `b9a06e94` (current), one commit, no review and no comment. QubesOS/qubes-issues#11380 has labels only (`P: minor`, `needs diagnosis`, `pr submitted`, `affects-4.3`, `C: Qubes Video Companion`) and no maintainer comment. No reply is owed.

## Why rewrite and not keep

The code was right, but RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB) records that Gemini 4 Neon wrote the PR's commit. The brief says code a Gemini model wrote is written again in this lane. So I (Claude Opus 5.5) wrote the line on a fresh branch from `main`. The earlier rework, RESUBMIT-CODE-video-companion-w2 (Claude Opus 5.5, 15 Dec), reached the same conclusion about the code but kept Gemini's commit and queued nothing. Nothing from it is reused except its analysis, which I checked again here.

## Why this code

- Owner: `Webcam.__init__` in `sender/webcam.py` parses the service argument. Its three other invalid-argument branches print a message and call `sys.exit(1)`. The port check marmarek added in `4dcf565` prints the message but doesn't exit, although the commit message says the sender should "refuse others" (ports other than `dev-video0`). The fix adds the missing `sys.exit(1)` to that branch.
- There's no second place doing this job. The shell wrapper `qubes-rpc/services/qvc.Webcam` passes the argument through, and `qvc.WebcamDetach` is a different entry point with its own check.
- One changed line. No comment, no new name, nothing issue-shaped. `style-check --kind shape`: 0 failures, 0 warnings.

## Why the commit message changes

The old message said "Tested with unit tests (`4` fail on `main`, `5/5` pass with fix). Not tested live on a webcam." There are no unit tests in the repository, and the live test ran on 12 Dec, so signed history would carry two wrong statements. The new message says what the sender does wrong and why it should exit, then gives the issue line. An earlier draft in this lane also said the caller is recorded under a QubesDB path "where nothing reads it". That was wrong: dom0's `on_device_list_webcam` lists any port id under `/webcam-devices/` that has attributes. The plan round caught it, and the claim was dropped, since the device list wasn't observed.

## Tests and commit layout

No test commit. The repository has no unit tests. Its only tests are the openQA integration tests in `tests/qvctests/integ.py`, which need a full Qubes system with QVC in the template. The webcam tests there use the default port, which this line doesn't touch. The existing `TC_00_QVCTest` fixture could host a test calling `qvc.Webcam+dev-video1`, in about 15 lines. But C4.3 says no test that only reaches a guard, and the three sibling guards in the same function have no tests either. Each test in that file needs an openQA run with QVC in the template. If a maintainer asks for the test, it goes in its own commit (council round 1, point 4). The behaviour was checked end to end instead: bare-metal Qubes OS 4.3.2, 12 Dec, on `release4.3` with the same change to `sender/webcam.py`. In this repository's history, none of the 37 commits that touch `sender/`, `core3ext/` or `qubes-rpc/` adds a test, marmarek's `46c51db` and `4dcf565` in this function included (council round 2, point 1).

## End-to-end proof

The tree hasn't changed, so the 12 Dec proof still holds for the changed file. It ran `release4.3` with the same change to `sender/webcam.py`: proofs/QubesOS__qubes-video-companion__48 at tracker commit `1c4ca704`, built from `release4.3` plus the PR commit, with a stock and a patched sender and a normal-share regression check. The brief says not to redo a proof that still holds. The release4.3 base is noted in FACTS.md. `sender/webcam.py` is the same on `release4.3` and `main`, which the w2 lane checked and I checked again here (`git diff origin/release4.3 origin/main -- sender/webcam.py` is empty). The only other sender difference is the qube-name regex in `Service.validate_qube_names` (`{1,30}` with `^$` on release4.3, `{0,30}` with `\A\Z` on main), which doesn't touch this path. The body scopes the result to `release4.3` plus this commit.

## Kind

`[bug:low]` stays. There's no security claim: the caller still has to be allowed by qrexec policy (the default is `ask`), and the stream is the same camera that `dev-video0` would give.

Written by Claude Opus 5.5 (the writer gate's choice while Fable 5.2 is constrained).
