# qubes-manager rich-text fix: maintainer-view notes

Base: `QubesOS/qubes-manager` `main` at `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` (cloned 14 Dec 2026).
Fix: `f0808070d18cef6d120f7eaa37c4485c6793fd12`, tree `d9ac6b060d33fa877824d5f762662afb4c1da910`.
Cherry-pick on `v4.3.25-1`: `94f365d75ef9424da426ca5c5de09ce0a6ea52f6`, tree
`51125d1959a992e936a12929f7e8f8ea643162cd` (the source of the package tested live, not a submission).

## What the change does, in one sentence

Text that another qube controls is now shown as text in the seven places where qubes-manager put it into
Qt rich text, through one helper, so an `<img>` in it no longer makes dom0 decode an image.

## The three-line note (owner, existing helper, siblings)

1. Owner: `qubesmanager` itself. The strings are fine as data (qvm-template and the backup code pass them
   on as text); the mistake is at the point where the GUI hands them to a widget that takes HTML. The fix
   belongs at those points, in dom0, not in the qubes that send the text and not in core-admin-client.
2. Existing helper: none in the repository (`git log -S'html.escape'` and `-S'setTextFormat'` find
   nothing). The repository's earlier answer to the same problem was the plain-text setter
   (`log_dialog.py`, commit `04c0f44` "force it plain text", and `setPlainText(status_text)` in the
   template progress dialog). The failed-operation hunk follows it: the output stays the plain text
   already shown. The other six places mix the text with the tool's own markup or go through
   `QMessageBox`, which guesses the format, so they need escaping. Shared helpers of the GUI tools live in
   `qubesmanager/utils.py`, next to `get_path_from_vm()`, which already uses the `untrusted_` prefix. The
   sibling project escapes the same way (`html.escape()` next to markup in
   qubes-desktop-linux-manager's `policy_editor.py`).
3. Siblings: every other place that shows text in these tools was read (107 candidate calls,
   `council/plan-evidence/sinks-on-main.txt`; table below). They show text made in dom0, text checked
   against an allow-list, or use a plain-text widget.

## Why each hunk is needed

| Hunk | Reason |
|---|---|
| `utils.py`: `import html`, `escape_for_rich_text()` | The one way to turn such text into rich text. The span is needed because message boxes and `QTextEdit.append()` guess the format from the first line: escaped text without a tag is taken for plain text and shown with its entities (`R&amp;D`). `pre-wrap` keeps line breaks and spaces, which plain-text error boxes had before. |
| `qvm_template_gui.py`, `Template.description` (place 1) | The description comes from the UpdateVM unchecked (qvm-template checks the other fields with regexes) and is appended to HTML. |
| `qvm_template_gui.py`, failed operation (place 2) | The output of `qvm-template` quotes the UpdateVM's stderr and was passed to `setHtml()`. The dialog now appends its red line to the plain text it already shows. |
| `qvm_template_gui.py`, "Failed to fetch template list" box (place 7) | The box shows the UpdateVM's stderr. It is plain text today only because Qt guesses the format from the first line, which is dom0's. |
| `backup.py`, "Backup error" box (place 3) | qubesd appends the target qube's stderr to the error text. |
| `restore.py`, `RestoreThread.run()` (place 4) | Errors of the data phase quote the source qube's stderr and file names from its stream; they are joined for the final box and the log. Escaping at the join covers both `except` branches. |
| `restore.py`, "Restore error!" box (place 5) | Errors while reading the backup header quote the source qube's stderr. |
| `restore.py`, `update_log()` (place 6) | Log records of the restore (errors in red, others as they are) go to `QTextEdit.append()`; error records quote file names from the stream. |
| `tests/conftest.py`, `tests/test_backup.py`, `tests/test_restore.py` | One test per place the repository's CI can import (3 to 6), each with a text with markup and an ordinary text, through two shared fixtures. They fail without the fix. |
| `rpm_spec/qmgr.spec.in`, `debian/install` | The new test file is listed like the other test files; the RPM build fails on unpackaged files otherwise. |

Changed Python lines outside tests: 24 added, 13 removed (37), plus one line in each package list. The
mechanical shape check counts 38 and warns above 30; seven places in three modules take one to three lines
each and the helper is 12 lines, 6 of them its docstring. Test code: 60 lines for 19 lines of code.

## Places read and left alone

| Place | Why it is not changed |
|---|---|
| `backup.py`, "Error cancelling backup!" box | Text from `admin.backup.Cancel`: "Backup operation not running" or a permission error. |
| `utils.handle_exception()` | No path found on which an uncaught exception carries another qube's text. It does cut messages at `<`; that is a display bug (tracker note). |
| `log_dialog.py` | Guest console logs, shown with `setPlainText()`. |
| `backup.py` and `restore.py` summary pages | Made from dom0's own qube list, or from the backup's `qubes.xml`, which is decrypted and authenticated with the passphrase first. |
| `appmenu_select.py` tooltips | Application comments pass the allow-list in `qubesappmenus/receive.py` (`[/a-zA-Z0-9.,:&()_ +-]`), no `<`. |
| `settings.py`, `backup_utils.py`, `bootfromdevice.py`, `qube_manager.py` error boxes | `str()` of `CalledProcessError` or of qubesd exceptions; neither includes a qube's output. |
| Template name, version, repository, licence in the description | Checked by regexes in `qvm_template.qrexec_repoquery()` for repository entries; taken from dom0's own features for installed templates. |

## Must keep working (checked with both packages on Qubes OS 4.3.2, see the proof folder)

1. Template Manager: list, help text, bold field labels, the description of an installed template.
2. Templates listed by the real `qubes-templates-itl` repository look the same.
3. A description with `<`, `&`, quotes and a line break is readable.
4. A failed template operation still ends with the red "ERROR PERFORMING OPERATION" line.
5. A normal backup to another qube finishes ("Backup finished.", 100%).
6. A normal restore (verify only) finishes with the green "Finished successfully!" and its log.
7. Ordinary error texts of backup and restore look as before (a missing directory, a missing backup
   file with the real service's multi-line message).
8. Restore errors are still red in the log, other records are not; "Finished with errors!" is still
   bold red.

## Self-check against the code skill's final table

| # | Check | Answer |
|---|---|---|
| 1 | One sentence on what and why | above |
| 2 | Allowed to send | Demonstrated security issue; no earlier PR or issue covers it (searches of 14 Dec: our four open qubes-manager PRs are #484 to #487, none on this; none of the other open PRs covers it; tracker `submissions.md` has no entry). QubesOS requires AI disclosure, which the judge adds. |
| 3 | Reproduced on current `main`, SHA recorded | Yes: unit arms on `55a87fe7`, and on the shipped 4.3.25-1 package on Qubes OS 4.3.2 |
| 4 | Owner, helper, siblings named and used | above |
| 5 | Changed non-test lines counted | 37 (the checker: 38) |
| 6 | Every hunk needed | table above |
| 7 | No behaviour change beyond the bug | One visible change: text from other qubes keeps its line breaks and spaces where it was collapsed before (template descriptions with several lines, restore errors in the final box and log). Real template descriptions are one line and look the same. |
| 8 | CI lint and tests | pylint 10.00/10 on `main` and on the fix; `run-tests.sh`: 422 passed, 1 skipped on `main`, 430 passed, 1 skipped with the fix (Fedora 44 as CI uses, and Fedora 41 as dom0 has); the screenshots job passes. Package lists updated for the new test file. |
| 9 | Three arms in the repository's framework | 4 tests fail on `main`, 8 pass with the fix, 4 fail again with the fix reverted. Mutations: helper without its span 8 of 8 fail, span without `pre-wrap` 5, every log record red 2. |
| 10 | Built as shipped, run on Qubes OS 4.3.2 | RPM from `v4.3.25-1` plus the cherry-pick, three arms |
| 11 | Commit message in the repository's style | Subject 40 characters, no prefix (the repository mostly uses plain sentences), no tag, no trailer; mechanical check: no failure, no warning |
| 12 | Author identity | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned; the judge signs |
| 13 | Reads like its neighbours, no audit IDs | Yes |
| 14, 15 | Review revision, mailing list | Not applicable |
| 16 | Description passed the description filter | For the judge |
