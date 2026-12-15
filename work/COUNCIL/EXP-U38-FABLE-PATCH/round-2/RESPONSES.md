# Responses to council round 2 (patch), EXP-U38-FABLE-PATCH

Author: anthropic/claude-fable-5-2. Round 2 judged commit `952689cf` (tree `e8b98aa0`), "Escape text from other qubes shown as rich text". The revision is commit `43c7d41b`, tree `9a348e75`, "Show text from other qubes as plain text". Round 2 ran side by side with round 1, so several points are the same; `round-1/RESPONSES.md` has the plan side.

Outcomes use the four kinds of the council rule: (a) fixed in the code that owns the state, (b) fixed with a new branch after reproducing, (c) out of scope with its own tracker item, (d) rejected with the reason. No point needed (b) or (c).

`git diff --shortstat origin/main`, before: 8 files changed, 115 insertions(+), 9 deletions(-). After: 9 files changed, 139 insertions(+), 13 deletions(-). Outside tests the diff went from 20 added and 9 removed lines to 24 and 13. The reasons are in `round-1/RESPONSES.md`: the blocking points account for four of the added lines, and the failed-operation hunk removes more than it adds. `style_check.py --kind shape` warns about the size (39 changed lines outside tests against a mark of 30). Seven places in three modules need one to three lines each, and the helper is 12 lines, 6 of them its docstring.

## ai-gateway/gemini/gemini-4-neon

Blocking 1, `qvm_template_gui.py:802` passes UpdateVM stderr to a box that guesses the format. (a) Fixed: the whole message, prefix and stderr together, goes through the helper. `plan-evidence/qt-revision.log`: same text and height as today, and the form with the helper around stderr alone shows the span tags. The live run checks this box in all three arms.

Non-blocking 1, `backup.py:457` should pass the whole formatted message. (a) Fixed.

Non-blocking 2, parametrize `test_25` with a multi-line text with markup and an ordinary text. (a) Fixed: the two texts come from one fixture in `conftest.py`, and all four tests use it. Without the span 8 of 8 fail, without `pre-wrap` 5 of 8.

Non-blocking 3, the restore fixture needs a teardown. (a) Fixed in the fixture: it restores the logger's handlers and level and closes the window. It doesn't close the queue. `test_02` replaces it with a `queue.Queue`, which has no `close()`, and the window's own queue goes away with the window once the logger no longer holds its handler.

Non-blocking 4 and 5, the first two sentences of the commit body. (a) Rewritten: the qube is the subject, present tense, "can" for what was shown.

Non-blocking 6, "these places", "also wraps", "the entities". (a) Rewritten: the second paragraph says that the helper escapes the text and what its span is for. No issue exists, so there is no `Fixes` line.

## openai/gpt-6.3-astra

1. The restore fixture leaves a handler behind; use `qtbot.addWidget()`. (a) for the handler and the level, see above. (d) for `qtbot.addWidget()`: the fixture closes the window itself after the test, which is what `addWidget()` would do, and the neighbouring wizard fixture `backup_dlg` in `test_backup.py` uses neither.
2. `test_backup.py` and `test_restore.py` repeat the comment and the rendering. (a) Fixed: one `shown_text` fixture in `conftest.py`.
3. The copied comment on `show()`. (a) Replaced: "the wizard has no current page until it is shown".
4. Failed template operation: append the red line. (a) Done; the output never reaches the HTML parser. `plan-evidence/place2-append.log` has the cases with and without a final line break and without output.
5. The helper: keep it, shorten the docstring sentence. (a) Rewritten, together with the first-line rule the other critic asked for.
6. Keep the other hunks; leave the refresh warning alone. (a) for the hunks, with one change: the restore errors are joined with a line break inside one span (same text and height in `qt-revision.log`, one changed line where there were two). (d) for leaving the refresh warning: the critics disagree on it, so the maintainers' preference decides. That box takes the same qube's text as the failed-operation dialog 180 lines above, and it is plain text only through a guess that Qt describes as having "no guarantee". The code guide asks to fix sibling call sites together (https://github.com/QubesOS/qubes-core-admin-linux/pull/254). The commit message says that the box is plain text today, and why.
7. Keep the test cases. (a) Kept; four tests, each with both texts.
8. Keep both package manifests. No change.
9. Subject: "shown" hangs on "qubes". (a) New subject: "Show text from other qubes as plain text". The suggested "Escape qube output in rich text dialogs" would leave out template descriptions, which aren't output.
10. Lead the body with what the qube can do. (a) Done.
11. "Add utils.escape_rich_text() and use it in these places" narrates the diff; "would otherwise show the entities" overstates. (a) Rewritten.

## anthropic/claude-opus-5-5

1. Commit body, sentence 1. (a) Rewritten.
2. Commit body, sentence 2, and the crash with Qt's test file for CVE-2026-6210. (a) Rewritten. The crash stays out of the commit message because it depends on the Qt version in dom0; it is in the proof and in the facts for the PR text.
3. "The text keeps its own line breaks and spaces" hides a visible change. (a) Now: "keeps the line breaks and spaces that descriptions and restore errors used to lose".
4. No issue reference. Searched qubes-issues and qubes-manager, open and closed: none. The PR carries the explanation.
5. `test_restore.py` has no copyright line. (d) Kept on purpose, in the form of `test_firewall.py`, the newest test file from an outside contributor (October 2026). The lane doesn't add a copyright claim for machine-written code under a pseudonymous account; the commit author identifies the contributor.
6. The helper's docstring. (a) Rewritten.
7. The helper's name. (a) Renamed to `escape_for_rich_text`.
8. For the PR text: the overlap with #451 and the unchanged success path of openQA's `qubesmanager_backuprestore`. Both are in the facts the PR text must state.
