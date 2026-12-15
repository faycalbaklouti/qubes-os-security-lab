# Plan: qubes-manager, show text from other qubes as plain text

Target: QubesOS/qubes-manager `main` at `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b`. One commit, one PR. Kind and priority as the verification lane judged them: `[sec:mid]`. This is the plan as revised after council rounds 1 and 2; the answers to every point are in `round-1/RESPONSES.md` and `round-2/RESPONSES.md`.

## Problem

A compromised UpdateVM, or a compromised qube that holds a backup, can make dom0 decode an image of its choice when the user opens the Template Manager or when a backup or restore to that qube fails. The dialogs put that qube's text into Qt rich text, so an `<img src="data:...">` in it reaches Qt's image plugins, SVG and PDF included (shown on Qubes OS 4.3.2 with the shipped package 4.3.25; no issue exists for it, so the PR carries the explanation).

## What the code says (`main`)

| # | Place | Call that renders it | The qube's text sits next to |
|---|---|---|---|
| 1 | `qvm_template_gui.py:214` `Template.description` | `QLabel.setText()` at :725, format guessed | the tool's `<b>` field labels |
| 2 | `qvm_template_gui.py:623` failed operation | `QTextEdit.setHtml()` over the output it already shows as plain text | the red "ERROR PERFORMING OPERATION" line |
| 3 | `backup.py:455` "Backup error" | `QMessageBox.warning()`, format guessed | `ERROR: ` |
| 4 | `restore.py:80` `RestoreThread.run()` | the result message box (called through a variable at :272) and `QTextEdit.append()` | the bold red "Finished with errors!" |
| 5 | `restore.py:205` "Restore error!" | `QMessageBox.warning()`, format guessed | nothing |
| 6 | `restore.py:290-294` `update_log()` | `QTextEdit.append()`, format guessed | `<font color="red">` around errors |
| 7 | `qvm_template_gui.py:802` "Failed to fetch template list" | `QMessageBox.warning()`, format guessed | a fixed first line ending in a line break |

- Owner: the lines in `qubesmanager` that hand the text to a widget that reads HTML. The text is fine as data; `qvm_template.qrexec_repoquery()` checks name, version, repository, date and licence with regexes and passes the description on unchecked.
- No helper in the repository: `git grep -iE 'html\.escape|setTextFormat|convertFromPlainText'` on `main` finds nothing. Its earlier answer to guest text is the plain-text setter: `log_dialog.py` ("force it plain text", 04c0f44, 2014) and `setPlainText(status_text)` while a template operation runs (:620). The desktop family escapes untrusted text next to markup with `html.escape()`: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/04cf4265c06179fb556664e6de8827d6b4421ef0/qubes_config/policy_editor/policy_editor.py#L576
- Format guessing (`Qt.mightBeRichText`) reads the first line only: rich if it starts a known tag or contains `&lt;`. Qt's own description: "a fast and therefore simple heuristic" that checks "before the first line break", with "no guarantee" (the function's documentation comment in https://github.com/qt/qtbase/blob/6.8/src/gui/text/qtextdocument.cpp). Escaped text without `<` (`-&gt; Done.`, `can&#x27;t`) is shown as plain text with its entities unless a tag on the first line makes it rich (`plan-evidence/qt-facts.log`). Place 7 is plain text today only because of this rule and its fixed first line.
- The static `QMessageBox.warning()` takes no format; a plain-text box needs an instance and `setTextFormat()`.
- Siblings: the 107 calls on `main` that can render rich text with a non-literal argument were read as candidates (`plan-evidence/sinks-on-main.txt`; a search of call names, so not a proof that nothing else exists). The others show text made in dom0, or text behind an allow-list (application comments; feature values a qube requests, `[A-Za-z0-9-.,_= ]`), or text from an authenticated backup.

## Options

A. Plain text where the widget shows only the qube's text, escaping elsewhere. Places 3, 5 and 7 need a message-box instance with `setTextFormat(PlainText)`, so a second helper and a change to how the tests mock `QMessageBox.warning`; places 1, 4 and 6 still need escaping.

B. One helper `utils.escape_for_rich_text(untrusted_text)`: `html.escape()` inside `<span style="white-space: pre-wrap">`, used at places 1 and 3 to 7. Message boxes pass their whole text, so the span starts the first line and the guess can't go wrong (`plan-evidence/qt-revision.log`: same text and height as today for ordinary errors, also for a translation that breaks the line before the error). Place 2 converts nothing: it appends its red line to the plain text it already shows (`plan-evidence/place2-append.log`: same text; an operation without output no longer starts with an empty line).

C. The verification lane's patch `8fec450b`: two helpers (`escape_for_rich_text()`, `plain_text_as_rich_text()`) next to bare `html.escape()` calls and an inline `<span>`, 41 lines outside tests; it also changes the cancel warning and `utils.handle_exception()`, which carry no qube text; indentation in errors collapses; and its test imports `qvm_template_gui`, which CI can't import (`ModuleNotFoundError: No module named 'qui'`, the test job stops at collection).

D. Clean the text where it is produced (`qrexec_repoquery()` in core-admin-client, the backup code in core-admin and core-admin-client): three producers in two other repositories, a description may hold `<` or `&` legitimately, and the GUI would still read text as HTML.

E. Qt's own `QtCore.Qt.convertFromPlainText()`, no helper of ours. It returns a `<p>` paragraph, so `ERROR: ` ends up alone on the first line and places 1 and 4 get paragraph gaps (label heights at 420 px, today/B/E: place 3 17/17/46, place 1 51/51/80, place 4 68/85/172; `plan-evidence/qt-layout.log`). Its default mode turns every space into a non-breaking space, so a long error no longer wraps; `WhiteSpaceNormal` drops indentation.

## Trade-offs

- B or E: E reuses the framework's function and adds no helper. B keeps the prefix on the same line and the text's own spacing, at the cost of a 12-line helper; multi-line descriptions and restore errors now take one line per line of text, where they were joined into one paragraph (place 4: 68 to 85 px for a three-line error).
- B or A: A is closest to the repository's 2014 fix but needs a second helper and other test mocks for three places.
- Place 7 in or out: today it isn't exploitable, and one critic would leave it. It takes the same text from the same qube as place 2, and only a documented heuristic and a line break in a translatable string keep it plain. In: three lines.
- Size: 24 added and 13 removed lines outside tests, above the 30-line mark of the code guide. Seven places in three modules need one to three lines each, and the helper is 12 lines, 6 of them its docstring.

## Choice

B, as described above. All three critics chose B in both rounds. Evidence for the maintainers' preference: the merged `html.escape()` precedent linked above; "complexity opens space for bugs and edge cases" on https://github.com/QubesOS/qubes-manager/pull/467 and reuse of what exists on https://github.com/QubesOS/qubes-manager/pull/443, for one shared conversion; "this literally has a one-line fix" (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362) for one to three lines per place; Marek's remark on https://github.com/QubesOS/qubes-core-admin/pull/999 about "the amount of duplication" (status room, 14 Dec 2026, context only), which I read as a preference for one shared conversion over C's three forms; "I would prefer another solution" for sibling call sites on https://github.com/QubesOS/qubes-core-admin-linux/pull/254, for place 7; and layout changes needing new openQA reference screenshots (https://github.com/QubesOS/qubes-manager/pull/412), against E.

## Left out

The cancel warning and `utils.handle_exception()` (no qube text; the latter cuts messages at `<`, a display bug with its own tracker note), format guessing for dom0's own texts, and a backport PR (maintainers do backports; the 4.3.25 cherry-pick is the test vehicle).

## Tests and proof on the final tree

- Unit: one test per place that CI can run (3, 4, 5 and 6), each with a text with markup and an ordinary text, from one fixture in `conftest.py`. `test_25` sits with the backup tests; the restore tests get `tests/test_restore.py`, listed in `debian/install` and `rpm_spec/qmgr.spec.in`. The markup cases fail on `main` and with the fix reverted; the ordinary cases pass throughout and fail when the helper loses its span.
- Places 1, 2 and 7 have no unit test: CI can't import `qvm_template_gui`. They are covered by the live run.
- The full suite and pylint as `.gitlab-ci.yml` runs them, on Fedora 44 and 41.
- Live: the 4.3.25 package rebuilt with the change on Qubes OS 4.3.2, three arms (official, patched, official again), all seven places and the must-keep-working list (CONTEXT.md). The qubes run stand-in services that answer with fixed text.
