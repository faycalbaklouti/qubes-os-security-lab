# PLAN: correct our comment 7690500383 on QubesOS/qubes-issues#11369

Item: EXP-U57-comment-7690500383-edit. Writer: Claude Opus 5.5 (lane EXP-U57; Claude Fable 5.2 was down when
the lane started, so its refusal-fallback chain runs without it). Base text: TIGHTEN-COMMENTS r01 (sha256
9ed207ea...), written by Claude Opus 5.5 with sentences from Claude Fable 5.2's reviews, clean in council round 6,
never applied (its queue item is held). The live comment (sha256 02f83b18..., written by Gemini 4 Neon) stays
unchanged until this edit.

## Problem
Our comment says, from one receiver design, that `xenpm set-cpufreq-cppc performance` and a fixed `desired`
value both remove the cross-core frequency signal on the Rocket Lake Xeon. A re-run on the same machine shows that
holds only for a receiver that averages 150 ms windows: a receiver that wakes for about 0.1 ms every 1 to 4 ms
still decodes 64 of 64 bits at 5 bits/s under `performance`; only `desired:35` brought it to chance.

## Facts this edit adds (all on the re-run record, PROOF_URL)
- Same Xeon, stock R4.3.2 packages, KSM off: finder's receiver rebuilt from its published source, stock 63/64 and
  62/64, `performance` 34/64, `desired:35` 28/64; duty-cycled receiver, stock 64/64 x3, `performance` 64/64,
  64/64, 59/64 (gap 350 to 940 MHz), `desired:35` 29 to 32 of 64, stock again 64/64, 64/64, 63/64.
- `hdc=no` with the duty-cycled receiver: (fill in from boot b2).
- Eager FPU forced off: 64/64 at 20 bits/s, 20/20 passive AVX2 and SHA-512, with PKU on; eager on: 0 hits in
  3.36e9 reads. Lock hardening: (fill in from boot b3).
- Xen 4.22.0, which qubes-vmm-xen `main` builds since 15 Oct (735109b), has no lazy FPU mode: upstream commit
  70a6abd2cd ("x86: Always use eager-fpu"). The issue body lists `main 9b0525d` for this item.

## Options
A. Edit in place, starting from r01: change the opening sentence and the frequency paragraph, add one sentence
   on Xen 4.22 to the eager-FPU paragraph, a second link (the re-run record) and one fold with the re-run's
   commands and decisive output; update the closing disclosure. Everything else in r01 stays byte for byte.
B. Edit in place with the smallest change to the live text (replace the `performance` conclusion only).
C. Leave the comment and post a new comment with the correction.

## Trade-offs
- A: one edit, current-state text, no Gemini-written sentences left (the user's rule of 14 Dec for submitted
  prose); r01 already fixed the live text's unsupported E-core and clock-dip reasoning. Cost: the visible text
  changes from about 1,100 words to about 400, so the edit is larger than the correction alone.
- B: smallest diff, but keeps Gemini-written prose, the 1,100-word body and the claims r01 removed.
- C: makes the change visible to anyone who read the old text and notifies subscribers, but leaves a wrong
  statement standing above it and adds a second long post to a feature request (AGENTS rule 7: edit in place
  instead of follow-ups; description skill D2.9: regenerate, don't append).

## Maintainers' preference (evidence)
- The project's own replies are short and edited in place: description skill D5 (median approved reply 13 words),
  D2.9 and the EXP-11352-ORDER precedent, where all council critics chose an in-place edit of our comment.
- Nobody replied to or quoted the comment: GitHub snapshot of 2026-12-15T01:32Z, one comment (ours), empty
  timeline; the judge re-reads the live thread before the edit and holds it if that changed.

## Choice
A, with the judge's live checks: the live body sha256 equals 02f83b18..., no reply or quote after the comment.
The held item TIGHTEN-POSTS-20261214-r01-QubesOS-qubes-issues-11369-c7690500383 must not be applied after this
one (its text is this edit's base and would bring back the old frequency sentence).
The issue body's lazy-FPU line about `main` is left to the issue-body rework (RESUBMIT-ISSUES-qi-3, not
queued); this lane's SUMMARY.md gives the orchestrator the corrected facts.

## Decision after round 1 (all three critics chose A; RESPONSES.md in round-1)
A, regenerated: one fact list from all six boots, r01 as the starting point only, not frozen. The frequency
correction comes first and says only what the runs show (`performance` didn't close the channel on this Xeon;
`desired:35` left both receivers near chance in these runs, one run of six at 42 of 64). Lock hardening as the
fastest runs with the spread. No shared-L3 result. Behaviour names for the two receivers. One fold per measurement
set, each naming the receiver. A tracker fix corrects the first record (README summary row and attribution
paragraph, proofs index row) and is applied before the comment edit. The issue body goes to the issue rework as its
own item (issue-body-handoff.md). Writer: Claude Opus 5.5 because Fable 5.2 was down at lane start.

Final record (after round 10, 15 Dec 07:10 UTC). The text went through ten council rounds: round 1 on this plan, rounds 2 to 10 on the text; rounds 4 to 10 were clean, and the last round's input is the queued comment.md byte for byte (sha256 dbf22e306b1b0135526d13c7933a658032df9dba7393134592f4b158c5cbfc18). One decision changed after round 8: lock hardening is now stated against both stock boots, with why they differ (s0 up 21 hours with another test's idle qube, the other boots fresh), instead of "within boot variation", because the fresh stock boot reproduces the first record's 1.2% and the older one hides it. The proof README, the tracker fix and the issue-body handoff say the same.
