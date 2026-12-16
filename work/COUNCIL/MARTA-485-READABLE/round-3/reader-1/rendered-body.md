When you start or restart several qubes at once and one fails, Qube Manager can show the same error twice and crash. The error dialog runs a nested event loop. If another thread finishes while it's open, `clear_threads()` shows the first thread's message again and tries to remove that thread twice.

Remove the finished thread from the list before showing its message, in both Qube Manager and Qube Settings, as the issue proposes.

[collapsed: Testing and verification]

[collapsed: Before: stock qubes-manager 4.3.25-1, two qubes fail to start, Qube Manager aborts]

[collapsed: After: qubes-manager 4.3.25 with the fix, same steps, each error shown once, no crash]

[collapsed: Regression with the fix: one failing start, normal start and shutdown, rename from Qube Settings]

[collapsed: Unit tests: main + only the new tests (fail), then the full suite with the change]

Fixes QubesOS/qubes-issues#10996

Models used: patch, verification and text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
