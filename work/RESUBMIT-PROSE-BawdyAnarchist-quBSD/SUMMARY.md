# RESUBMIT-PROSE-BawdyAnarchist-quBSD: summary (interim, 2026-12-15T16:56:50Z)

Work in progress. The body is written and passes the style checker. Council prose round 1 hasn't started a critic yet: it has waited for slots since 15:31Z (restarted at 16:15Z in a background session without a watcher deadline). STATUS is written only when the council is clean and the queue item is updated.

| PR | state | body |
|---|---|---|
| [BawdyAnarchist/quBSD#14](https://github.com/BawdyAnarchist/quBSD/pull/14) | body written (code kept by RESUBMIT-CODE, tag unchanged `[sec:low]`, no title.txt); style-check 0 FAIL, 0 WARN; council round 1 waiting for critic slots | `PR-14/body.md`, sha256 `8ee52de458178562b7b3ae675df7b4c4a4af761951faca17d0e194b5e70ec5d2` |

Why it waits: council.py lets items whose ID starts with RESUBMIT or TIGHTEN start a critic only while fewer than 42 of the host's 48 critic slots are busy. At 16:56Z, 47 critics were running, mostly for non-bulk documentation items, and 117 council runs were on the host, about 90 of them RESUBMIT items (the oldest waiting since 13:56Z). A free bulk slot goes to whichever waiting critic polls first. I haven't overridden the reserve (`COUNCIL_BULK_RESERVE`), because it keeps capacity for security writers and owed replies. If this item should go ahead of the bulk queue, raising its priority is the orchestrator's call.

Lane notes: NOTES.md. Plan: PR-14/PLAN.md.
