# What changed from the verifier's patch

Both patches stop dom0 from decoding an image at the same places. They differ in how they do it, and in
what ordinary text looks like afterwards.

| | Verifier's patch (`8fec450b`) | This patch (`f0808070`, tree `d9ac6b06`) |
|---|---|---|
| Ways of escaping | three: `html.escape()` inline, `utils.escape_for_rich_text()`, `utils.plain_text_as_rich_text()`, plus a `<span>` wrapper written out in `update_log()` | one: `utils.escape_for_rich_text()`, called at six places |
| Failed template operation | the output is escaped and set as HTML | the output stays the plain text the dialog already shows; only the red error line is appended |
| Upstream CI (`checks:tests`) | fails: `test_backup.py` imports `qvm_template_gui`, which needs `qui` from qubes-desktop-linux-manager, and CI doesn't install it (`ModuleNotFoundError: No module named 'qui'`, 0 tests run) | passes: 430 passed, 1 skipped (`main`: 422 passed, 1 skipped) |
| Changed lines outside tests and package lists (added plus removed) | 41 | 37 |
| Added test lines | 166, in `test_backup.py` and `test_utils.py` | 115, in `conftest.py`, `test_backup.py` and a new `test_restore.py` |
| Spaces in the shown text | runs of spaces and indentation collapse | kept, as in plain text |
| Line breaks in a template description | collapse | kept |
| Message boxes | the whole message in a `<p>` paragraph | the whole message in the helper's inline `<span>` |

## Places the verifier changed and this patch leaves alone

1. The "Error cancelling backup!" box in `backup.py`. Its text comes from `admin.backup.Cancel`, which can
   only answer "Backup operation not running" or a permission error (`qubes/api/admin.py`). No other
   qube's text reaches it.
2. `utils.handle_exception()`. I found no uncaught exception whose message carries text from another qube:
   the backup header parser only accepts `[A-Za-z0-9-]` values and raises `QubesException`, which the
   restore dialog catches. The hook does show Python messages such as `<class 'x'>` wrongly, but that is a
   display bug with no input from another qube (`tracker-notes/qubes-manager-crash-dialog-drops-text.md`).

The "Failed to fetch template list" box is changed by both patches. With the official package it is plain
text already, because Qt guesses the format from the first line and that line is fixed text (seen on the
live screen, capture `template-8-failed-refresh` of the first arm). The patch passes the whole message
through the helper so that the box no longer depends on that guess.

## Behaviour that differs for ordinary text

The helper wraps the escaped text in `<span style="white-space: pre-wrap">`. Without the span, message boxes
and `QTextEdit.append()` take escaped text without a `<` for plain text and show the entities
(`-&gt; Done.`, `can&#x27;t read`). With `pre-wrap`, the text is laid out as plain text is: its line
breaks and spaces stay. So a multi-line template description now keeps its line breaks, and multi-line
errors in the restore log and in the "Restore qubes" box are no longer run together. The official package
also drops anything that looks like a tag from such text (`'R&D <notes>'` is shown as `'R&D '`); now it is
shown. Single-line text, which is what the shipped templates have ("Qubes OS template for
debian-13-xfce."), looks the same as before.

A failed template operation shows its output exactly as it did while the operation ran, with the red
"ERROR PERFORMING OPERATION" line under it. The official package re-reads that output as HTML at this
point, which collapses its spaces. An operation that fails without any output no longer starts with an
empty line.
