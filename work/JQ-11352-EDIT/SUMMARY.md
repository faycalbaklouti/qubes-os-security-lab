# JQ-11352-EDIT: summary

Done. Our comment on QubesOS/qubes-issues#11352 (https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7695607994, to ryrona2) was edited in place at 2026-12-14T11:39:46Z and verified by fetching it back. Nothing new was posted on GitHub or Matrix, and no subagent was started.

The posted text's run counts lived only in a lane log while its link went to the README of an unsubmitted fix with other tables, and "everything passes" read like passing tests. The new text says what was measured, gives the three results with their run counts, says how the failure was caused, keeps the #2248 and "no connected qube can cause it" points, and links only a new counts page:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fbb956ee0e376111928daf8846df87b2138a1038/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md

Verification (all by API or logged-out HTTP, 11:39-11:41 UTC):

- Comment fetched back: identical to the new text, 80 words by the D6 counter (old 113), 656 characters (old 819).
- Its one link answers HTTP 200 logged out; every number in the comment (10, 2, 6, #2248) is on that page.
- Thread: 10 comments, our 6 the same set as before the edit, so no new comment of ours. Hold check before the edit: nobody had quoted or answered the comment.
- Counts page: tracker commit fbb956ee (one file), tables generated from the published `logs/shutdown-and-boot-phases.txt` and `all-runs.md` at c890846c and matched against `EXP-U27-ver/logs/startup-shutdown-counts.txt`.
- Logged with log_action.sh (ACTIONS.md, 11:37 UTC workstation clock).

Record: `JUDGE-QUEUE/done/EXP-U27-11352-link.md`, section "Edited in place" (old text, new text, why, permalink of the counts).

Files here: `old-comment.md`, `new-comment.md`, `startup-shutdown-counts.md` (as published), `edited-in-place-section.md` (the appended section).

Lab host boot_id when the sources were read: 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725.
