# Round 2 (patch) responses, RESUBMIT-V3-desktop-linux-manager-366-notify (author Claude Fable 5.1)

Record correction (21:3x UTC): council.py ran with `--author anthropic/claude-opus-5-5`, but the patch, the commit messages and these answers were written by Claude Fable 5.1 (the session's transcript has `claude-fable-5-1` on every assistant message from 20:03 to 21:26 UTC). The critic, GPT 6.3 Astra, is of another family than the actual author as well.

Critic: GPT 6.3 Astra, 0 blocking points, 4 non-blocking points, verdict "ready after the non-blocking changes". Its choice (A, fix and test as two appended commits, escape once in `emit_notification`) is what the series does.

1. Module docstring of `qui/tests/test_device_widget.py` enumerates. Fixed in the test commit: `"""Devices widget tests for its notifications."""` (the attach-mic tests in the file are the buttons of that notification).
2. Test name, docstring and the test commit message describe rendering, which the unit test doesn't observe. Fixed in the test commit: `test_emit_notification_escapes_body`, docstring "The widget escapes tags and ampersands in the notification body.", commit body "Check that the widget escapes tags and ampersands in the notification body." The fixture, the literal expected string and the send assertion stay.
3. The fix commit's first sentence. Fixed in the fix commit's message: it opens with "The notification daemon in dom0 interprets tags in a device description as markup, and the qube that provides the device controls that text." The production line is unchanged (tree of the fix commit 0b45a9d2 before and after).
4. No results in the plan. Accepted: the three arms, the CI checks (tests, pylint, mypy, black, the screenshot job) and the installed-package notifications (markup, ampersand and ordinary descriptions, the attach error) are run and recorded in the proof folder, and the body places them in the bold Testing and verification fold above the trace folds (D2.6).

Shortstat against the PR head before and after this round: 2 files changed, 18 insertions(+), 2 deletions(-) before; 2 files changed, 17 insertions(+), 2 deletions(-) after (the shorter docstring). Production lines: 1 changed, both before and after.

Next: round 3, `--kind shape`, on the final tree (head 7a4ef87, tree 69378b22b2677a3d8e212208f8fa2f89110cbd95).
