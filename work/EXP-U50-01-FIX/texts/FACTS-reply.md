# Facts for the reply on QubesOS/qubes-issues#6768

Answers marmarek's comment 7802721912 (17 Dec 10:18 UTC): "If anything, this probably would be a better approach, as it kinda belongs to the protection the timer is already supposed to enforce (to ensure confirmation was intended to that prompt, not something else the user have just seen on the screen)." He was replying to our option "qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt".

- The decision: we implemented that option, in PR_URL (QubesOS/qubes-core-qrexec; placeholder filled once the PR is open).
- What it does, in one sentence: OK and Enter stay disabled while a qube window outside a window manager frame, such as a popup, covers any part of the prompt, and the one-second wait starts again once it's gone.
- One difference a reader of the thread would ask about: Cancel and Escape keep only the focus wait, so a covered prompt can still be refused.
- Nothing else: the PR carries the tests and the proof.
- The comment ends with this disclosure line, word for word: Written with AI assistance (change, tests and test runs by Claude Opus 5.5, this comment by WRITER_MODEL, reviews by GPT 6.3 Astra).
- Keep the placeholder PR_URL exactly where the link to the PR goes; it is filled in once the PR is open.
