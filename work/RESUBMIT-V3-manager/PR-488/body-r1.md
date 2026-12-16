A compromised UpdateVM (sys-firewall by default) controls template descriptions and failed installation output. A compromised backup qube controls error output from failed backups and restores. In dom0, the Template Manager and backup and restore dialogs render this as Qt rich text. An `<img>` tag with a `data:` URL makes dom0 decode an image of the qube's choice, exposing the Qt image decoders, including SVG and PDF, to attack. The user need only select a template, or the qube can trigger an installation, backup or restore failure.

Shown on Qubes OS 4.3.2 with qubes-manager 4.3.25-1: dom0 drew the qube's SVG in all six places and a PDF in a template description. An SVG file from Qt SVG's own tests crashed the Template Manager (SIGSEGV in libQt6Gui.so.6.8.3). I did not try to run code in dom0.

Escaping the text inside a `white-space: pre-wrap` span lets Qt display it literally in rich-text mode, preserving line breaks and spaces. When a template installation fails, the dialog appends its red "ERROR PERFORMING OPERATION" line to the plain-text output instead of converting the output to HTML. Template descriptions and restore errors now retain previously lost line breaks and spaces. Real template descriptions fit on one line.

Both the second commit and #451 add `qubesmanager/tests/test_restore.py`. Whichever merges second needs to rebase that file.

<details><summary><strong>Testing and verification</strong></summary>

I repeated the same steps on Qubes OS 4.3.2 (Qt 6.8.3) with official 4.3.25-1, rebuilt 4.3.25 with the fix, then official 4.3.25-1 again, while the UpdateVM and the backup qube ran stand-in services that send text with `<img src="data:...">`. In both official runs, all six places drew the image and Qt's test SVG crashed the Template Manager. With the fix, all six showed the text as sent and the Template Manager kept running. In normal use (the template list, an installed template, two templates from the real qubes-templates-itl repository, a backup, a verify-only restore, ordinary errors) the screens are the same with both packages, apart from the backup size the restore shows and a description with "<", "&" and a second line, which the commit shows as sent and the official package showed with the angles missing and the lines joined. Unit tests pass under CI settings and pylint scores 10.00/10. Reverting the fix breaks all four new markup tests. I did not test the package built from main on a live system (it needs 4.4 packages), the three Template Manager places in unit tests (qvm_template_gui imports qui, which CI doesn't install), or running code in dom0.

All screenshots and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-manager__488-v3/README.md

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
