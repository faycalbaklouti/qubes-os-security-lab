# PLAN: mirage/shared-memory-ring#45 (issue-edit, [bug:mid])

## Problem
A peer domain that writes a producer index more than one ring ahead of the consumer makes `Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` walk slots that don't exist until the unikernel runs out of memory; in qubes-mirage-firewall one client qube or the net qube can crash the firewall that way and cut off every other client. Separately, at the 2^32 wrap of an honest ring the backend on main keeps consuming past the queued requests.

## Thread state (read first)
palainp, 15 Dec 11:30, quoted one sentence of the body and asked whether a wrap that never happens in practice matters; at 13:17 he answered himself that the peer controls the value, so it triggers sooner. Our reply (15 Dec 16:27) agreed, gave request counts for an honest wrap, and corrected two of our own claims: the `Int32`/2^31 claim was wrong (OCaml ints hold the full 32-bit range), and the unit tests did not cover the wrap. It added an in-process test that pushes just over 2^32 requests: main fails at the wrap, #46 passes. The finding is not disputed; palainp now agrees there is an issue. Our PR #46 ("Fixes #45") is open.

Sentence palainp quoted, kept word for word:
"The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them."

## What is wrong in the current body and title
Title says "signed Int32 wraparound" and the body says `Int32` comparisons break at 2^31: our own reply retracted that. The body has an editing note ("corrected 12 Dec from 'freezing'"), a non-permalink patch link, and a headed "Verification & reference patch" section.

## Options
A. Minimal edit: drop the false `Int32`/2^31 sentence and the editing note, keep everything else. Least churn on a thread palainp is reading, but the title stays wrong and the body still carries the patch section #46 now covers.
B. Short pointer to #46 (maintainers' steer: when our PR carries the fix, the issue stays short): what breaks and for whom, the cause in one sentence with one permalink (ring.ml `ack_requests`/`ack_responses` at `8278e6e`), the live result in one fold of decisive lines, the quoted sentence kept as it is followed by one sentence that points to the wrap test in our comment and its result, "#46 fixes both". Title changed to the symptom.
C. Rewrite including the wrap test program. Duplicates our comment; no.

## Quoted sentence vs current state
The quoted sentence says only the unit tests cover the wrap, which our reply corrected. The rule is to keep quoted text word for word, so B keeps it and adds the current fact right after it in a plain sentence (no "EDIT:"), linking the comment that holds the test. The judge note records this.

## Maintainers' preference (evidence)
Human issues here are two to five plain sentences with a log block (#6 ARM build failure, #32 compile failure, #18 one sentence). palainp writes plain prose. So B.

## Decision (to confirm after round 1)
B. New title: "Ring.Rpc runs out of memory when the peer writes an impossible producer index [bug:mid]" (tag kept). Proof: tracker `proofs/mirage__shared-memory-ring__46/README.md`.

## Decision after round 1
B, revised as in round-1/RESPONSES.md (/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45/round-1/RESPONSES.md).
Precedent, not a stated rule: https://github.com/mirage/shared-memory-ring/issues/6 (leads with output), https://github.com/mirage/shared-memory-ring/issues/32 (leads with the symptom), https://github.com/mirage/shared-memory-ring/issues/18 (one sentence).
