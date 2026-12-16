# FACTS: QubesOS/qubes-manager#488 (for the PR description)

Title (unchanged): Show text from other qubes as plain text [sec:mid]
Kind: sec, mid priority. The description must open with the security grounds.

## Security grounds (first lines of the description)
- Attacker: a compromised UpdateVM (sys-firewall in a default install), or a compromised qube that holds a backup.
- What it controls: the UpdateVM supplies template descriptions and the output of a failed template installation; the
  backup qube supplies the error output of a failed backup or restore.
- Boundary: that text reaches the dom0 user session. The Template Manager and the backup and restore dialogs show it as
  Qt rich text, so an <img> tag with a data: URL in it makes dom0 decode an image of the qube's choice with Qt's image
  plugins, SVG and PDF included. The qube can then attempt to exploit bugs in those decoders.
- Precondition: default install; the user selects an available template in the Template Manager, or a template
  installation, a backup or a restore fails, which the qube can cause.
- Shown on Qubes OS 4.3.2 with the official qubes-manager-4.3.25-1: dom0 drew an SVG image from the qube in every place
  this change touches, and a PDF image in a template description; an SVG file from Qt SVG's own tests crashed the
  Template Manager (SIGSEGV in libQt6Gui.so.6.8.3). Running code in dom0 was not attempted and is not claimed.

## The change
- The new helper utils.escape_for_rich_text() escapes the text and wraps it in a span with white-space: pre-wrap. The
  span keeps Qt in rich-text mode, so the escaped text shows as typed, and it keeps line breaks and spaces.
- It is used for the template description, the "Backup error" box, and the restore error box, result box and log.
- When a template installation fails, the dialog appends its red "ERROR PERFORMING OPERATION" line to the plain-text
  output instead of converting that output to HTML.
- Visible side effect: template descriptions and restore errors now keep line breaks and spaces they used to lose. Real
  template descriptions are one line (the template package summary), so they look as before.

## Commits
- "Show text from other qubes as plain text" (the fix, 4 files)
- "tests: show text from other qubes as plain text" (tests; the new test_restore.py in both package lists)

## Testing and verification (testing fold)
- Live, Qubes OS 4.3.2 in a virtual machine: Xen 4.19.6, dom0 kernel 6.18.64, Qt 6.8.3. Three runs of the same steps:
  official 4.3.25-1, 4.3.25 rebuilt with the commit, official again. The UpdateVM and the backup qube ran stand-in
  services that send text with <img src="data:..."> (a magenta test image). Tools driven with mouse and keyboard input on
  dom0's desktop; whole-screen captures.
- Result: official package: the image was drawn in all six places, and the SVG from Qt's tests killed the Template
  Manager. With the commit: all places show the text as sent, and the Template Manager keeps running. Official again:
  images and crash return.
- Normal use, both packages: template list, an installed template, two templates from the real qubes-templates-itl
  repository, a normal backup and a verify-only restore, ordinary errors: the screens are identical below the top panel,
  apart from the size figure in the restore summary and a description with "<", "&" and a second line, which the commit
  shows as sent and which the official package showed with "<angles>" missing and the lines joined.
- The live package also escaped the "Failed to fetch template list" box; that hunk was removed later because Qt already
  shows that box as plain text (its first line is a constant string). The live record shows that box as text in all
  three runs, so no live result depends on it.
- Unit tests, run as .gitlab-ci.yml runs them: fix commit 422 passed, 1 skipped; tests commit 430 passed, 1 skipped;
  pylint 10.00/10. With the fix commit reverted, the four tests that use text with markup fail.
- Not tested: the package of main on a live system (it needs Qubes OS 4.4 packages; the live run used the same change on
  4.3.25); unit tests for the three Template Manager places (qvm_template_gui imports qui, which CI doesn't install; the
  live run covers them); running code in dom0.
- Proof page: PROOF_URL (links the live record with all screenshots and logs).

Screenshot pair (one image, official above, patched below; embed it in the testing fold):
- Template description from the UpdateVM: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/pairs/template-4-svg-in-description.png

## Decisive lines (trace folds)
Live result table (from the live record), official / with the commit / official again:
```
Template description, SVG image       image (14166)   text (0)              image (14166)
"Backup error" box                    image (14166)   text (0)              image (14166)
Template description, line-as-marker  killed (SIGSEGV) text, keeps running  killed (SIGSEGV)
```
Unit tests with the fix commit reverted:
```
FAILED qubesmanager/tests/test_backup.py::test_25_error_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_restore.py::test_00_unreadable_backup_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_restore.py::test_01_restore_error_shown_as_plain_text[markup]
FAILED qubesmanager/tests/test_restore.py::test_02_log_shown_as_plain_text[markup]
4 failed, 21 passed
```

## Related
- Open QubesOS/qubes-manager#451 (not ours) also adds qubesmanager/tests/test_restore.py; whichever is merged second needs
  a rebase of that file.
- No issue exists for this, so no Fixes line.
