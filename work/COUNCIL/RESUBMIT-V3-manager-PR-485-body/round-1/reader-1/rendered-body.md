Qube Manager can show the same error twice and crash when you start or restart several qubes at once and one fails. If another thread finishes during the error dialog's nested event loop, `clear_threads()` shows the first error again and tries to remove the first thread twice.

Remove the finished thread from the list before showing its message, in both Qube Manager and Qube Settings.

[collapsed: Testing and verification]

[collapsed: Before: Qube Manager aborts after two failed starts]

[collapsed: After: same steps, each error shown once, no crash]

[collapsed: Regression checks: one failed start, normal start and shutdown, Qube Settings rename]

[collapsed: Unit tests: failure without the fix, then each commit's full suite]

Fixes QubesOS/qubes-issues#10996

Written with AI assistance: a user reported the bug, and an AI model wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.

