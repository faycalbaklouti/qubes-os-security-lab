# Responses to council round 3 (patch), EXP-U38-FABLE-PATCH

Author: anthropic/claude-fable-5-2. Round 3 judged commit `43c7d41b` (tree `9a348e75`) and ended `RESULT: clean`: three valid critiques, no blocking point, all three chose option B and said "ready after the non-blocking changes". The commit after this round is `f0808070`, tree `d9ac6b06`, same subject. Only the commit message and one test changed; no line outside `qubesmanager/tests/` differs from the tree round 3 judged.

Outcomes use the four kinds of the council rule: (a) fixed in the code that owns the state, (b) fixed with a new branch after reproducing, (c) out of scope with its own tracker item, (d) rejected with the reason. No point needed (b) or (c).

`git diff --shortstat origin/main`, before: 9 files changed, 139 insertions(+), 13 deletions(-). After: 9 files changed, 141 insertions(+), 13 deletions(-). The two added lines are in `test_restore.py` (GPT's point 3). `style_check.py --kind shape` on tree `d9ac6b06`: 0 failures, 1 warning (size: 38 changed lines outside tests against a mark of 30; seven places in three modules take one to three lines each, and the helper is 12 lines, 6 of them its docstring), test ratio 60 to 19 without a warning. `--kind commit-msg`: 0 failures, 0 warnings.

## openai/gpt-6.3-astra

1. Commit body: "shows template descriptions and qvm-template output as Qt rich text" doesn't match the code, which shows running output as plain text. (a) Rewritten: "The Template Manager reads the selected template's description as Qt rich text, and the output of a failed template operation as well."
2. "Escape that text with the new utils.escape_for_rich_text(). Its span makes Qt read ..." repeats the diff and doesn't say why escaping alone fails. (a) Rewritten: "Where Qt guesses the format, escaped text alone can pass for plain text and show "&amp;" as typed. So the helper wraps it in a pre-wrap span: Qt reads that as rich text, and descriptions and restore errors keep the line breaks and spaces they used to lose." `plan-evidence/qt-facts.log` line 15 has the measurement. The helper's name stays in the paragraph: it is the one new name in the diff.
3. `test_02` would pass if every log record turned red. (a) Fixed in the test: the first record must not be red and the last must be. A tree in which every record is red now fails 2 of 8 on both Fedora images (`logs/unit-arms/*-fix-all-records-red.log`). Two more test lines.
4. Keep the six uses of the helper, the refresh warning included, and the first-line sentence. No change.
5. Keep `append()` for the failed operation. No change.
6. Keep the four tests, both fixtures and both package manifests. No change. The overlap of the restore fixture with qubes-manager#451 is in the facts for the PR text.
7. Keep the limits of the live run explicit in the PR, add no fake dependency for the template tests, send no separate backport. All three are in the facts for the PR text: the live package is the 4.3.25 cherry-pick, the UpdateVM and the backup qube ran stand-in services, the three Template Manager places have live coverage only, and the cherry-pick is in the lane dir only as the source of the tested package.
8. Keep the commit structure and the claim; leave the Qt-version crash, logs, screenshots and model line to the PR. No change.

## ai-gateway/gemini/gemini-4-neon

1. "that qube's stderr" points across a clause at one of two qubes. (a) Now "errors that quote the backup qube's stderr".
2. "An <img> tag with a data: URL in that text is enough." has a ten-word subject. (a) Now "That text only needs one <img> tag with a data: URL."
3. "Its span" names a span the message hasn't introduced. (a) The helper "wraps it in a pre-wrap span" before the span is used; see GPT's point 2.

## anthropic/claude-opus-5-5

1. The first sentence reads as normal behaviour of the UpdateVM and doesn't say what decodes. (a) Now "A compromised UpdateVM can make dom0 decode an image of its choice with Qt's image plugins, SVG and PDF included, and so can a compromised qube that holds a backup."
2. "Its span makes Qt read the result ...". (a) See GPT's point 2.
3. "A failed template operation appends its error line ... instead." (a) Now "When a template operation fails, the dialog now appends its red error line to the plain-text output instead of converting that output to HTML."
4. "its first line, which is fixed" can read as "repaired". (a) Now "which is a constant string".
5. Descriptions with several lines now show their own line breaks, a visible change in a dialog openQA screenshots; the PR should say whether a real template's description renders unchanged. Recorded in the facts for the PR text, with the evidence: template packages get a one-line description from the builder's spec (`%description` is `%{summary}.`, https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/template/template.spec#L31-L32), an installed template's description gives identical pixels with both packages, and the live run now also selects two templates listed by the real `qubes-templates-itl` repository with each package. A description with several lines does change: its lines stay apart. No code change.
6. Rename the parameter `untrusted_text` to `text`, because most call sites pass dom0's prefix together with the qube's text. (d) Kept. The code skill's C2.3 keeps the `untrusted_` marker on a value from a less trusted domain "until validated", and a string that contains a qube's text is as unvalidated as that text, with or without a dom0 prefix in front. The helper is where it stops being untrusted, like `untrusted_path` in `get_path_from_vm()` a few lines above it.
7. `test_01` uses `.startswith(expected)` and never checks dom0's own "Partially restored files" line. (d) Kept. `expected` ends with a line break, so the test already fails when dom0's line no longer starts on a new line after the qube's text: the tree without `pre-wrap` fails `test_01` with both texts (`logs/unit-arms/*-fix-without-pre-wrap.log`). Asserting the full text would copy a translated sentence into the test, and this change doesn't touch that sentence.
8. `test_restore.py` has no copyright line; say why in one line of the PR text. In the facts for the PR text (the reason is in the round-2 responses, point 5).
9. The shape check says 38 changed lines outside tests on the round-3 tree, the lane note said 39. (a) 39 was measured one line before that tree. The record now carries the checker's output on the shipped tree: 38.

The "decisions I would keep" and the trade-offs in this critique need no answer beyond: kept.
