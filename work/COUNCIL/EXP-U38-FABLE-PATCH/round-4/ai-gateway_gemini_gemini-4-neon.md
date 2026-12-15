1. Escape untrusted UpdateVM and backup-qube text with one shared HTML-escaping `pre-wrap` span helper at the six rich-text/auto-text sinks and append the red failure line to the existing plain-text document in `TemplateInstallProgressDialog.install()` instead of calling `setHtml()`. The diff (tree `d9ac6b060d33fa877824d5f762662afb4c1da910`, commit `f0808070d18cef6d120f7eaa37c4485c6793fd12` on `origin/main` `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b`) does only that, plus wrapping one sibling UpdateVM `stderr` warning (`qubesmanager/qvm_template_gui.py:804-805`) that currently stays plain text in English only because `Qt.mightBeRichText()` inspects the first line and the translatable prefix ends with a newline, along with unit tests and both packaging file lists for the new test module.

2. `utils.escape_for_rich_text()` (`qubesmanager/utils.py:501-509`) owns the untrusted-text-to-rich-text conversion (the only place calling `html.escape()` or building the `pre-wrap` span). Every site in the diff that converts or avoids rich-text parsing of untrusted qube text:
- `qubesmanager/utils.py:501-509`: defines `escape_for_rich_text()`.
- `qubesmanager/backup.py:457-458`: calls `utils.escape_for_rich_text()` for the backup error warning box.
- `qubesmanager/qvm_template_gui.py:214`: calls `utils.escape_for_rich_text()` for `Template._description`.
- `qubesmanager/qvm_template_gui.py:623-624`: leaves `status_text` in the plain-text document populated at `:620` (`setPlainText`) and calls `self.textEdit.append()` only for the constant red error line.
- `qubesmanager/qvm_template_gui.py:804-805`: calls `utils.escape_for_rich_text()` for the failed template-list refresh warning box.
- `qubesmanager/restore.py:80`: calls `utils.escape_for_rich_text()` once on `'\n'.join(err_msg)` in `RestoreThread.run()`.
- `qubesmanager/restore.py:207`: calls `utils.escape_for_rich_text()` for the header-phase restore error warning box.
- `qubesmanager/restore.py:291-293`: calls `utils.escape_for_rich_text()` once on `log_record.getMessage()` before the conditional `<font color="red">` wrap in `RestoreVMsWindow.update_log()`.
No second function or call site duplicates escaping, span wrapping, or test rendering (`untrusted_text` and `shown_text` are defined once in `qubesmanager/tests/conftest.py:38-55`).

3. Searched `qubesmanager/` and `ui/` via `git grep` for `escape|rich|plain|setTextFormat|convertFromPlainText|mightBeRichText|setHtml|append|QMessageBox|pre-wrap|white-space` and `import html|cgi|saxutils|TextFormat|setPlainText|QTextEdit`, inspected all top-level definitions in `qubesmanager/utils.py`, `qubesmanager/backup_utils.py`, and `qubesmanager/tests/conftest.py`, listed every `@pytest.fixture` across `qubesmanager/tests/*.py`, read `qubesmanager/log_dialog.py` and the `.ui` files for the touched dialogs, and checked `git log` for `plain|html|rich|escape|xss|inject`.
- No HTML/rich-text escaping helper or constant exists in the repository; existing plain-text handling uses `setPlainText()` directly (`qubesmanager/log_dialog.py:87`, `qubesmanager/qvm_template_gui.py:620`, `qubesmanager/settings.py:1874,1876`), which this diff preserves at `qvm_template_gui.py:620-624`.
- `PyQt6.QtCore.Qt.convertFromPlainText()` exists in Qt, but wraps output in `<p>` (breaking prefixes onto separate lines and increasing heights) and either turns spaces into non-breaking spaces or collapses indentation (`qt-facts.log`).
- Existing test fixtures reused by the diff: `test_qubes_app` (`qubesmanager/tests/conftest.py:27`), `qapp` (`pytest-qt`), and `backup_dlg` (`qubesmanager/tests/test_backup.py:33`). No restore test file or auto-text rendering fixture existed on `main`.

4. None. Every production hunk either fixes a reproduced rich-text sink (six sites, net -1 line outside `qubesmanager/utils.py`) or removes reliance on Qt's first-line heuristic and a translatable newline at a sibling UpdateVM `stderr` sink (`qubesmanager/qvm_template_gui.py:804-805`, +2/-1 lines, consistent with sibling-site handling in `https://github.com/QubesOS/qubes-core-admin-linux/pull/254`). Both `debian/install:68` and `rpm_spec/qmgr.spec.in:129` are required by explicit package manifests (`https://github.com/QubesOS/qubes-manager/pull/400`) when adding `qubesmanager/tests/test_restore.py`. None of the four new tests exercise a guard or private helper: each drives a public dialog flow (`backup_finished()`, `next()`, `RestoreThread.run()` + `thread_finished()`, `update_log()`) and checks rendered Qt plain text (and error vs. info foreground color in `test_02`); the `markup` parameter fails all four tests on `main`, and the `no-markup` parameter catches entity corruption if the `<span>` wrapper is removed.

5. No operators, defaults, or existing tests change. Changes beyond stopping rich-text interpretation of untrusted markup:
- Public API: adds `qubesmanager.utils.escape_for_rich_text(untrusted_text: str) -> str` (`qubesmanager/utils.py:501`).
- Multi-line formatting: `white-space: pre-wrap` preserves line breaks and leading/repeated spaces in multi-line template descriptions (`qubesmanager/qvm_template_gui.py:214`) and restore errors (`qubesmanager/restore.py:80,291`), where Qt previously collapsed them; `TemplateInstallProgressDialog.install()` (`qubesmanager/qvm_template_gui.py:623-624`) preserves spacing on failure and omits the leading blank line when failed output is empty (`place2-append.log`).
- Preventive escaping: `QvmTemplateWindow.refresh()` (`qubesmanager/qvm_template_gui.py:804-805`) switches the template-list fetch failure dialog from heuristic plain text to escaped `pre-wrap` rich text (same text and height in `qt-revision.log`).
- Packaging: adds `qubesmanager/tests/test_restore.py` to `debian/install:68` and `rpm_spec/qmgr.spec.in:129`.
- `style_check.py --kind shape` reports 0 failures and 1 size warning (38 changed non-test code lines against 30, accounted for by the 12-line helper including its 6-line docstring, 24 changed lines across 7 sinks in 3 modules, and 2 manifest entries); `style_check.py --kind commit-msg` reports 0 failures and 0 warnings.

BLOCKING: none
NON-BLOCKING: none
CHOICE: n/a
VERDICT: ship
