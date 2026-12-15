# Plan: new body for QubesOS/qubes-core-admin#1016 [bug:mid]

Author of the text: Claude Opus 5.5 (writer gate; Fable unavailable). Inputs: code lane FACTS.md, DECISION.md, the final
commit 074da490 (tree 8e99ab47), the proof folder for publication.

## Problem

If the clock qube accepts a time request and never answers, dom0 waits for it forever: each request from a qube leaves
a qrexec-client in dom0, qvm-sync-clock never ends, and after about 30 held requests other qubes stop getting the time.
The body of 12 Dec describes the lock version (a lock, a dom0-clockvm workaround, a 60-caller run); the revision is a
20-second time limit in both scripts only.

## What the reader needs first

The symptom and its scale (held clients, other qubes without time), the cause (no time limit in either script), the
change (kill after 20 s, exit 1; qvm-sync-clock waits before it reads and keeps the clock on a timeout), why 20 s
(qrexec-client's own 10 s connection timeout), the behaviour changes, the one limitation, and the verification.

## Options

A. Commit body plus verification: two paragraphs, one verification sentence, folds. About 100 visible words.
B. As A plus one three-row table from the live runs (one call, qvm-sync-clock, 24 calls after 36 stalled ones:
   stock vs commit) and two short sentences for the behaviour changes (answers slower than 20 s fail; a clock qube that
   sends more than a pipe buffer after its date now hits the limit) and the limitation (no cap on simultaneous calls;
   core-admin-linux#253). About 190 visible words.
C. All cases (11 cases, stall sets, recovery sets, bare-metal bursts) in the visible text. Over 400 words.

## Trade-offs

- A hides the scale of the problem (29 clients kept, 0 of 24 later calls served) that makes this worth merging.
- B shows it once, in a table, and states what changes for users; it is longer than the repository's norm but each
  sentence carries a D2.3 fact.
- C duplicates the proof README.

## Maintainers' preference (evidence)

- Guide section 6 (short plain paragraphs), #905 and #1006 (no verbose AI text).
- D2.3: a user-visible behaviour change beyond the fix is visible; D2.5: no numbers from other runs (so no 60-caller
  figure of the lock version) and no history of the PR ("the earlier version had a lock").
- D4.2: denial of service only is not a security issue in Qubes' terms; the text makes no security claim.

Preferred: B. The reason for dropping the lock is given as a design reason only if needed ("no lock: requests are not
serialised"), never as PR history. #11373 stays a bare reference ("Related to"), because the grant-page limit is
core-admin-linux#253.

## Folds

12 runs exist (traces.md). I keep every trace but group repeated arms of the same case: set-up; runs 1, 2, 3 (one
fold each); the stall cases away from minute 0 (three arms in one fold); the recovery case (three arms in one fold);
bare-metal bursts with the policy-daemon lines (one fold); unit tests and CI (raw/unit-arms.txt, raw/ci.txt). Link:
PROOF_URL.

## Trailer

`Related to QubesOS/qubes-issues#11373`, the model line, `Written with AI assistance.`

## Decision (after round 1)

Option B: lead with what qubes see, the 20 s kill and its consequences in behaviour terms, the limit pointing to
core-admin-linux#253, one three-row table, the 20 of 24 context, the suspend and resume limit, 4.3 status. Folds: runs
1 to 3, the recovery case one fold per run, bare-metal bursts, unit and CI; the repeated 7/7a/7b runs only in the
record. Answers: council/round-1-RESPONSES.md.
