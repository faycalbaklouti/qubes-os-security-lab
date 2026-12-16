A compromised UpdateVM (sys-firewall in a default install) or a compromised qube that holds a backup can put text on dom0's screen. That text is the template description, the output of a failed template installation, or the error output of a failed backup or restore. The Template Manager and the backup and restore dialogs show that text as Qt rich text. An `<img>` tag with a `data:` URL in it makes dom0 decode an image of the qube's choice with the Qt image plugins, SVG and PDF included, so the qube can attack those decoders. It only takes the user selecting a template in the Template Manager, or an installation, a backup or a restore failing, which the qube can cause.

Shown on Qubes OS 4.3.2 with qubes-manager 4.3.25-1: dom0 drew an SVG image from the qube in every place this change touches, and a PDF image in a template description. An SVG file from Qt SVG's own tests crashed the Template Manager (SIGSEGV in libQt6Gui.so.6.8.3). I did not try to run code in dom0.

The dialogs now show that text as plain text. The new `utils.escape_for_rich_text()` escapes it and wraps it in a span with `white-space: pre-wrap`, which keeps Qt in rich-text mode and keeps line breaks and spaces. When a template installation fails, the dialog appends its red "ERROR PERFORMING OPERATION" line to the plain-text output instead of converting the output to HTML. The visible side effect is that template descriptions and restore errors keep line breaks and spaces they used to lose. Real template descriptions are one line, so they look as before.

The second commit adds tests, including `qubesmanager/tests/test_restore.py`, which #451 also adds. Whichever is merged second needs a rebase of that file.

<details><summary><strong>Testing and verification</strong></summary>

I ran the same steps on Qubes OS 4.3.2 (Qt 6.8.3) three times, with the official 4.3.25-1, with 4.3.25 rebuilt with the fix commit, and with the official package again, while the UpdateVM and the backup qube ran stand-in services that send text with `<img src="data:...">`. The official package drew the image in all six places and the SVG from Qt's tests killed the Template Manager; with the commit every place shows the text as sent and the Template Manager keeps running; the official package again drew the images and crashed. In normal use (the template list, an installed template, two templates from the real qubes-templates-itl repository, a backup, a verify-only restore, ordinary errors) the screens are the same with both packages, except for a description with "<", "&" and a second line, which the commit shows as sent and the official package showed with the angles missing and the lines joined. Unit tests pass as CI runs them, pylint gives 10.00/10, and the four new tests that use markup fail with the fix commit reverted. I did not test the package built from main on a live system (it needs 4.4 packages), the three Template Manager places in unit tests (qvm_template_gui imports qui, which CI doesn't install), or running code in dom0.

Full record with all screenshots and logs: PROOF_URL

Template description from the UpdateVM, official above, with the commit below:

![Template description from the UpdateVM, official above, patched below](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/pairs/template-4-svg-in-description.png)

</details>

<details><summary>Decisive lines</summary>

Live results, official / with the commit / official again:

```
Template description, SVG image       image (14166)    text (0)             image (14166)
"Backup error" box                    image (14166)    text (0)             image (14166)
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

</details>

Written with AI assistance: AI models found the bug, wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.
