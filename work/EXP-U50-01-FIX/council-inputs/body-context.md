# Context for the PR text (EXP-U50-01-FIX-body)

New PR on QubesOS/qubes-core-qrexec against main af105736: two commits, the fix (e03df8f) and its tests (a9b0d8e), tree 7e7af6c7a0b40073c296b864dd6ac28127184c67. The diff is in final.diff next to this file.

Why the PR exists: on QubesOS/qubes-issues#6768 our comment 7793523233 (17 Dec 03:04 UTC) reported that a qube's override-redirect popup can cover the dom0 qrexec confirmation prompt while the prompt keeps the focus, and named two designs. marmarek answered (comment 7802721912, 17 Dec 10:18 UTC), quoting "Instead, qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt.": "If anything, this probably would be a better approach, as it kinda belongs to the protection the timer is already supposed to enforce (to ensure confirmation was intended to that prompt, not something else the user have just seen on the screen)."

The title tag `[sec:mid]` is the kind and priority judged for the finding itself; an issue's fix carries the same tag. The security grounds lead the text, as the tag requires.

The reader is the package maintainer (marmarek), who knows the agent and the thread. The testing summary belongs in the bold "Testing and verification" fold, the decisive trace lines in the plain folds below it, and the full logs and whole-screen captures on the proof page (PROOF_URL, filled when it is published).

The fact sheet FACTS-pr.md lists every fact the text may use; every number in the text comes from the final bare-metal run (e2e/summary.txt on the proof page) or the unit-test logs.
