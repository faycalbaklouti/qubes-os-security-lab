A compromised UpdateVM or backup qube can make dom0 decode an image of its choice, SVG and PDF included. The UpdateVM (sys-firewall by default) supplies template descriptions and failed installation output, and the backup qube supplies backup and restore errors. The Template Manager and the backup and restore dialogs show this text as Qt rich text, where the Qt image plugins decode an `<img>` tag with a `data:` URL. The user only has to select an available template, or a template installation, backup or restore has to fail, which the qube can cause. I reproduced a crash of the Template Manager on Qubes OS 4.3.2 with an SVG from the Qt test suite.

The dialogs now escape the markup, so Qt shows the text as sent. Template descriptions and restore errors now keep their line breaks and spaces. A failed installation appends its red error line to the plain output instead of converting that output to HTML.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2 (Qt 6.8.3), stand-in services in the UpdateVM and the backup qube sent text with `<img src="data:...">` to the official 4.3.25-1, to 4.3.25 rebuilt with the fix, and to the official package again. The official package drew the image in all six places and Qt's test SVG crashed the Template Manager; with the fix, all six showed the text as sent and the Template Manager kept running. The live build also escaped the template-list error box, which this branch no longer touches; that box showed plain text in all three runs. Normal use (the template list, an installed template, two templates from the real qubes-templates-itl repository, a backup, a verify-only restore, ordinary errors) looked the same with both packages, except the backup size in the restore summary and a description with "<", "&" and a second line, which only the fix shows as sent. The CI test commands pass (pylint 10.00/10) and the four new markup tests fail with the fix reverted; untested are the Template Manager in unit tests (CI lacks `qui`), the package built from main on a live system (it needs 4.4 packages), and running code in dom0.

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

Both this branch and #451 add `qubesmanager/tests/test_restore.py`, so whichever merges second needs a rebase of that file.

Written with AI assistance: AI models found the bug, wrote the fix, tests and text, ran the CI test commands and tested it on Qubes OS 4.3.2, without manual checks.
