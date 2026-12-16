A compromised UpdateVM (sys-firewall by default) controls template descriptions and failed installation output. A compromised backup qube controls error output from failed backups and restores. In dom0, the Template Manager and backup and restore dialogs render this as Qt rich text. An `<img>` tag with a `data:` URL makes dom0 decode an image of the qube's choice, exposing Qt's image decoders, including SVG and PDF, to attack. The user need only select a template, or the qube can trigger an installation, backup or restore failure.

Shown on Qubes OS 4.3.2 with qubes-manager 4.3.25-1: dom0 drew the qube's SVG in all six places and a PDF in a template description. An SVG file from Qt SVG's own tests crashed the Template Manager (SIGSEGV in libQt6Gui.so.6.8.3). I did not try to run code in dom0.

Escaping the text inside a `white-space: pre-wrap` span lets Qt display it literally in rich-text mode, preserving line breaks and spaces. When a template installation fails, the dialog appends its red "ERROR PERFORMING OPERATION" line to the plain-text output instead of converting the output to HTML. Template descriptions and restore errors now retain previously lost line breaks and spaces. Real template descriptions fit on one line.

Both the second commit and #451 add `qubesmanager/tests/test_restore.py`. Whichever merges second needs to rebase that file.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the bug, wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.
