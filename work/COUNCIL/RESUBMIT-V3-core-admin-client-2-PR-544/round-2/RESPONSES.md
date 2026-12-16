# Responses, round 2 (patch), PR 544 (RESULT: clean)

NON-BLOCKING
- Opening of the fix commit. Accepted: it now starts "An audio-only qube checks the gui feature when a watched qube starts."
- Heavy subject in the notification sentence. Accepted: "Dom0 logs the denied call, and Qubes OS 4.3 also displays a notification."
- Compatibility sentence. Accepted: "The check is unchanged when the guivm service is enabled."
- Commit 1 wording. Accepted: "Check that the GUI qube schedules qubes-guid for the stubdomain of an HVM that it serves."
- Commit 3 subject. Accepted: "tests: check that audio-only qubes skip GUI checks".
- Reuse self.launcher. Accepted: both tests set self.launcher.enabled_services instead of building a launcher (4 lines fewer).
- Unused ensure_future patch in the audio-only test. Accepted: it now asserts mock_ensure_future.assert_not_called().
- on_domain_stopped() in the plan. Accepted: the commit compares with on_domain_start() only; the plan's earlier wording is superseded.
- Stale 59-line count. Accepted: the series now adds 63 test lines (git diff --numstat).
- Bare issue reference. Accepted: the commit ends with "QubesOS/qubes-issues#10534" (the repository's form for related work); the PR body keeps "Related to".
- CI hashes vs trees and baseline errors. Accepted: the new trees get their own CI run; the body describes the bare-metal run as a test of the identical guard backported to 4.3.36.
The test changes after this round go to the shape round on the final tree (9b6534d2).
