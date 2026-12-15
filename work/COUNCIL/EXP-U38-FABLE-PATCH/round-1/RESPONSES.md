# Responses to council round 1 (plan), EXP-U38-FABLE-PATCH

Author: anthropic/claude-fable-5-2. Round 1 judged `PLAN.md` with the patch for option B as context (commit `952689cf`, tree `e8b98aa0`). The revised plan is `PLAN.md` in the lane's `council/` folder; the revised patch is commit `43c7d41b`, tree `9a348e75`.

Order of work, for the record: the lane's brief predates the council rule, so the first patch existed before the plan. Rounds 1 and 2 ran side by side on the same artifacts.

Choice: B. All three critics chose it.

`git diff --shortstat origin/main`, before: 8 files changed, 115 insertions(+), 9 deletions(-) (outside tests 20 added, 9 removed). After: 9 files changed, 139 insertions(+), 13 deletions(-) (outside tests 24 added, 13 removed). The diff grew for these reasons: the seventh place (+2 -1, blocking point 1), the whole message at the backup box (+1 -1, blocking point 2), the first-line rule in the docstring (+1, blocking point 2), and the failed-operation hunk, which now removes three lines and adds two where it changed one. The restore errors need one line less. Tests grew by 20 lines: two shared fixtures in `conftest.py` so that every tested place gets both texts, and a teardown for the restore fixture.

## ai-gateway/gemini/gemini-4-neon

Blocking 1, the "Failed to fetch template list" box at `qvm_template_gui.py:802` is missing. Accepted, fixed in the owner. It is place 7 now: the whole message, prefix included, goes through the helper. `plan-evidence/qt-revision.log` shows the same text and the same height as today for an ordinary error, and that the helper around `stderr` alone would show the span tags as text. The live run keeps this box in all three arms.

Blocking 2, the docstring overstates what the span does where Qt guesses, and `backup.py:457` depends on the prefix. Accepted, fixed in the owner. The docstring now says that Qt looks at the first line only and that the text has to start with the span or another tag. The backup box passes the whole formatted message. `qt-revision.log` has the case of a translation with a line break before the error: the old form showed the span tags, the new one shows the text.

Non-blocking 1, the plan doesn't record test placement and packaging. Accepted: the plan's test section names `tests/test_restore.py`, `debian/install` and `rpm_spec/qmgr.spec.in`.

Non-blocking 2, `test_25` and `test_02` miss the mutations. Accepted. One fixture in `conftest.py` gives every test a text with markup and two lines, and an ordinary text without `<`. Results on Fedora 44 and 41: helper without the span, 8 of 8 fail; span without `pre-wrap`, 5 of 8 fail. That places 1, 2 and 7 are covered only by the live run goes into the facts for the PR text.

Non-blocking 3, the commit message and the plan's problem sentence. Accepted: both rewritten with the compromised qube as the subject, present tense, short subjects. No issue exists (searched qubes-issues and qubes-manager, open and closed), so there is no `Fixes` line.

Non-blocking 4, links for the maintainers' norms. Accepted: the plan links core-admin#999, manager#412, #467, #443, desktop-linux-manager#362, core-admin-linux#254 and the merged `html.escape()` line. The size sentence for C3.1 is in the plan's trade-offs.

## anthropic/claude-opus-5-5

1. Place 7. Accepted, as blocking 1 above.
2. The rest of the table is complete. No change.
3. Linked precedent for `html.escape()` next to markup. Accepted: checked the link (`msg = html.escape(msg, quote=True)` before `"<b>Line "`), cited in the plan; the Matrix remark is context only and stays out of public text.
4. "B keeps every dialog's layout" overstates. Accepted: the plan now says that multi-line descriptions and restore errors take one line per line of text (68 to 85 px for a three-line error).
5. The live proof ran on the 4.3.25 cherry-pick, and places 1 and 2 have no CI test. Accepted: both are in the facts the PR text must state.
6. `test_restore.py` and open PR #451. No change; whichever lands second rebases and merges the fixtures. In the facts list.
7. Commit body, first sentence (S2, S3). Accepted: rewritten.
8. Commit body, "in them" (W7). Accepted: rewritten.
9. No issue line. None exists; the PR carries the explanation. Recorded in the plan.

## openai/gpt-6.3-astra

1. Keep the conversion in the GUI, one shared function, labels and colours outside it. Agreed, no change.
2. Failed template operation: append the red line instead of converting the output. Accepted. `plan-evidence/place2-append.log`: the same text for output with and without a final line break; an operation without output no longer starts with an empty line.
3. Six formatting locations, not six widget calls; the inventory is a review of candidates. Accepted: the plan says so, and row 4 names the message box called through a variable.
4. "three more places changed that carry no qube text" contradicts `:802`. Accepted: that box is place 7 now, and the plan names the two remaining places (the cancel warning, `handle_exception()`).
5. "so no layout moves". Accepted, as Opus 4.
6. Test isolation. Accepted in part. The fixture now restores the logger's handlers and level and closes the window. Rejected: using the window's own queue in `test_02`. It is a `multiprocessing.Queue`, whose `put()` hands the record to a feeder thread, so `get_nowait()` right after it can raise `Empty` (Python's documentation: "there may be an infinitesimal delay before the queue's `empty()` method returns `False` and `get_nowait()` can return without raising `queue.Empty`"). The test would pass by timing. A comment in the test gives the reason.
7. Test placement and packaging. Agreed, no change.
8. Verification wording. Accepted: the plan says which cases fail without the fix and which pass throughout, that the live package is the 4.3.25 cherry-pick, that the qubes ran stand-in services, and that places 1, 2 and 7 have live coverage only.
9. Lead with the security grounds; don't imply code execution. Accepted: the plan and the commit message start with what the qube can do; the facts list says code execution was not attempted.
10. One commit on `main`, backport left to the maintainers, the order-of-work note in the internal record. Accepted: the note moved here. The final tree gets its own shape round.
11. "which rules out C and speaks against two mechanisms" overstates. Accepted: the plan now says how I read the remark, with #467 and #443 as the evidence for a simpler design.
