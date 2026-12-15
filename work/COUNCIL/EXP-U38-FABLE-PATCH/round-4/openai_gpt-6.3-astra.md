BLOCKING: none

NON-BLOCKING:
- Smallest fix | Escape qube text once where it enters rich text and leave existing plain-text output alone. The diff does that, including the refresh warning, which currently relies on a newline in a translated string.
- State ownership | `qubesmanager/utils.py:501-509` owns the conversion. Its six callers are `qvm_template_gui.py:214,804`, `backup.py:457` and `restore.py:80,207,291`. `qvm_template_gui.py:620-624` keeps the existing plain text and appends only the error label. No duplicate conversion, filtering or scheduling.
- Existing helpers and fixtures | Searched for `html.escape`, `setTextFormat`, `convertFromPlainText`, `setPlainText`, `pre-wrap` and wizard fixtures. `log_dialog.py:87` uses plain text, but no existing helper handles mixed content. Keep the reuse of `test_qubes_app` (`tests/conftest.py:27`) and `backup_dlg` (`tests/test_backup.py:33`).
- Deletions | None. All four tests check rendered text. The ordinary inputs catch displayed HTML entities. `tests/test_restore.py:79-82` distinguishes normal records from errors; the supplied all-red mutation fails both cases. No test exercises only a guard. Both package lists need the new test module.
- Changes beyond the bug | Multiline descriptions and restore errors retain their spacing. A failed operation with no output loses its initial blank line (`place2-append.log`). The refresh warning already displayed literal text in the measured cases. No changes to operators, defaults, severity selection or existing test assertions.

CHOICE: n/a
VERDICT: ship
