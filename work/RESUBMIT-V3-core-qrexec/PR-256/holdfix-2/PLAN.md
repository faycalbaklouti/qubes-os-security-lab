# PR QubesOS/qubes-core-qrexec#256: text plan for pre-judge hold 2

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-core-qrexec). Code and commits are unchanged (tree 561e65a3, shape round 3 ship); only the title and body change.

## Problem

The pre-judge held the body for two reasons. Sentence 1 names the daemon's array `policy_pending` ("...its policy_pending slot stays in use"), which D2.1 step 1 and D6 row 3 forbid: sentence 1 states the user-visible problem without a file, function or variable. The two `Fixes` lines sit above the folds, but D2.1 step 6 and D2.6 put the trailer lines below all folds, just before the disclosure sentence. The judge also asked for a look at the title, `daemon: fix policy_pending bounds and signal cleanup [bug:low]`, which names the same array and doesn't match either commit subject (D6 row 11).

## Options for sentence 1

A. Drop the slot clause from sentence 1: "If a signal kills the policy handler before it answers, the calling qube waits until it gives up." The slot that stays in use moves to the cause sentence that follows, where code names are allowed.
B. Keep the clause in words: "... and the daemon keeps the call's pending slot in use." No identifier, but two effects in one sentence; the second matters only to a maintainer and is clearer next to the cause.
C. Regenerate the whole body from FACTS.md. This risks new wording in parts the pre-judge already passed (the ASan sentence, the fold) and needs a full new cut round for no gain.

Preferred: A, written by the writer (prose_writer.py, a targeted revision of the current body). The rest of the body stays byte for byte, apart from moving the `Fixes` lines. Evidence: merged maintainer bodies in this repository open with the symptom and leave the mechanism to the next sentence (qrexec #242: "If there is prefix data to send ... do not wait for other trigger"; #220 opens with the behaviour, then the reason).

## Options for the title

A. `daemon: refuse a call whose policy handler was killed, log the right ident [bug:low]`: the two commit subjects joined, in the repository's `component: imperative` form.
B. `daemon: handle a killed policy handler and an unmatched service connection [bug:low]`: shorter in the second half, but it says "handle" instead of what the daemon now does.
C. Keep the current title. It names `policy_pending` and describes the old head's "bounds" change, which this branch no longer has (the fix removes a read, it adds no bounds check).

Preferred: A, or the writer's shorter wording of A that keeps both behaviours. The PR has two fixes, so no single commit subject fits. D6 row 11 asks that the title be the commit subject, and the closest form is both subjects joined. Recent qrexec titles are imperative and plain (#242 "Avoid ppoll timeout if there is prefix data already ready to send").

## Placement

- Visible: sentence 1 (option A), the cause and fix sentences of each bug, the dom0 precondition sentence: unchanged.
- Bold Testing and verification fold and the "Decisive lines" fold: unchanged (the round 1 pre-judge hold answered the ASan claim with per-commit logs on the proof page at 0f1c6ba9).
- Below the last fold: `Fixes QubesOS/qubes-issues#11399`, `Fixes QubesOS/qubes-issues#11331`, then the disclosure sentence, unchanged.
- Proof link: the checked permalink at 0f1c6ba9 stays (see Decision).

## Process

1. This plan: council `--kind plan`, item RESUBMIT-V3-core-qrexec-PR-256-body-plan, round 1.
2. The writer (prose_writer.py, Claude Fable 5.1) makes the revision from FACTS-r2.md (FACTS.md plus the current body and these two changes) and writes the title.
3. Body round 2 of RESUBMIT-V3-core-qrexec-PR-256-body, `--kind prose` with title.txt as the second file: cut-only plus reader. Take the cut text and restore only a required fact.
4. style-check on the body and title; update the item in place with title_file, the new council dirs and the models record.

## Decision

Plan round 1 (GPT 6.3 Astra): 4 blocking points, answered in its RESPONSES.md. Chosen: sentence-1 option A with the bug-1 paragraph rewritten so the cause sentence carries the slot left in use (the critic's blocking 1); title in the critic's wording, `daemon: free slots for killed policy handlers and log unmatched idents [bug:low]`, or the writer's equivalent; backticks on the two identifiers of paragraph 2; Fixes lines below the folds; folds unchanged; the proof link stays the checked permalink at 0f1c6ba9 instead of PROOF_URL.
