Qube names may contain dots, but the Clone qube dialog and the Qube Manager search box refuse them. A dot in the source name prevents editing the suggested clone name. The validator accepts only letters, digits, "_" and "-", so the suggested name is already invalid and QLineEdit undoes every edit that keeps the dot. Replacing the preselected name works. The search box ignores dots, so you can't search for those qubes by their full names.

This adds "." to both validators. Qube Settings uses the same pattern, but its name field is always disabled and the rename dialog has no validator. 

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#10433

Written with AI assistance: a user reported the bug, and an AI model wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.
