1. The smallest fix is to escape another qube's text wherever a widget reads it as rich text. The span is needed because Qt guesses the format, and the failed-operation dialog should append its red line instead of re-reading the plain-text output as HTML. The diff does only that, at the six places where a qube's text reaches rich text, plus place 7, the "Failed to fetch template list" box (`qvm_template_gui.py:803-806`). That box takes the same UpdateVM stderr and stays plain only because Qt guesses from its fixed first line. It is a 2+/1- sibling fix kept on the strength of core-admin-linux#254 ("I would prefer another solution", cited in PLAN.md) and the guide's rule to fix sibling call sites together. Visible change beyond the bug: multi-line descriptions and restore errors now keep their line breaks (68 to 85 px for a three-line error). Real template descriptions are one line and render with identical pixels in the live run.

2. The conversion is owned by `utils.escape_for_rich_text()` at `utils.py:501-509`. These places call it and add nothing of their own: `qvm_template_gui.py:214`, `backup.py:457-458`, `restore.py:80`, `restore.py:206-207`, `restore.py:291` and `qvm_template_gui.py:804-805`. The colour wrappers stay in the callers: `restore.py:82-83`, `restore.py:293` and `qvm_template_gui.py:623-624`. The failed-operation hunk at `qvm_template_gui.py:623-624` converts nothing. The text is not escaped in two places and computed in a third.

3. I searched with `git grep -nE 'html\.escape|escape_for_rich_text|convertFromPlainText|setTextFormat|mightBeRichText|PlainText|xml\.sax\.saxutils|escape\('` on the tree. It finds only the new helper and the `setPlainText` calls in `log_dialog.py:87`, `qvm_template_gui.py:620` and `settings.py:1874`. Those are the plain-text setter, which a static `QMessageBox.warning()` can't use. `utils.py` has no escaping helper, and `tests/conftest.py` had only `test_qubes_app`. The merged desktop-linux-manager `html.escape()` line linked in PLAN.md is the same mechanism as the helper. Qt's `convertFromPlainText()` was measured and rejected in the plan as option E, for its `<p>` gap and non-breaking spaces.

4. I would delete nothing.
   - `test_25`, `test_00`, `test_01` and `test_02` each compare what a format-guessing widget shows against the qube's text, so they test behaviour, not a guard.
   - The `no-markup` case fails when the span or `pre-wrap` is lost. The colour asserts in `test_02` catch the restructured `update_log()` turning every record red.
   - The fixture teardown (`test_restore.py:36-40`) undoes the logger handler and level that the window installs, so it is needed.
   - The two package-list lines are required by #400.

5. No operator or default changes, and no existing test was edited.
   - The suite grows from 422 to 430 passed.
   - Visible changes: the multi-line layout from point 1, an operation without output no longer starts with an empty line, and the template-list box sits 9 px lower.
   - Outside the diff and not part of this change: `restore.py:271` chooses the box by `"successful" in self.thread.msg`, so a qube error containing that word opens an information box instead of a warning. That's cosmetic and belongs in the tracker.

BLOCKING: none

NON-BLOCKING:
- Commit body, about 190 words, against the repository's median body of 2 lines (guide §5 and §8: "Bodies that explain the diff at length") | Optionally shorten the third paragraph to one sentence, for example "The template-list error box gets the same treatment; it is plain text today only because its first line is constant." The rest of the body explains why the span exists, which a maintainer needs.
- The helper's type hints at `utils.py:501` (typing in the repository is sparse, about 10%) | Keep them: they are correct, and #457 only asks that hints be right.
- `restore.py:271`, the `"successful" in self.thread.msg` check, outside the diff | Record it as a tracker follow-up, not in this PR.

CHOICE: n/a

VERDICT: ship
