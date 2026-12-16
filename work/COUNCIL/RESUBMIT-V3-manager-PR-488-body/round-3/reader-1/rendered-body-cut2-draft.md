A compromised UpdateVM or backup qube can make dom0 decode an image of its choice, SVG and PDF included. The UpdateVM (sys-firewall by default) supplies template descriptions and failed installation output, and the backup qube supplies backup and restore errors. The Template Manager and the backup and restore dialogs show this text as Qt rich text, where the Qt image plugins decode an `<img>` tag with a `data:` URL. Selecting an available template is enough. The qube can also trigger this by making a template installation, backup or restore fail. An SVG from Qt's test suite crashed the Template Manager on Qubes OS 4.3.2.

The dialogs now escape the markup, so Qt shows the text as sent. Template descriptions and restore errors keep their line breaks and spaces. A failed installation appends its red error line to the plain output instead of converting it to HTML.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Both this branch and #451 add `qubesmanager/tests/test_restore.py`, so whichever merges second needs a rebase of that file.

Written with AI assistance: AI models found the bug, wrote the fix, tests and text, ran the CI test commands and tested it on Qubes OS 4.3.2, without manual checks.
