# Plan: new body and title for QubesOS/qubes-issues#11396

Author: anthropic/claude-opus-5-5. Facts and placement: FACTS.md. Current body: current-body.md (397 visible words, tag `[bug:mid]`, no grounds, says "This doesn't let a qube reach an agent the policy denies").

## Problem

The cross-family kind check confirmed `[sec:mid]`, but its retitle was held because the proof page linked from both the issue and PR #3 says "Not a qube-isolation break". The issue needs its grounds first, the new tag, a pointer to the open PR, and a proof page that no longer contradicts it. The issue and PR #3 must change tag together.

## Decisions and options

D1, grounds. a (proposed): attacker as subject by role ("A compromised client qube that the policy lets use a split-ssh agent"), the boundary named ("keys held in another qube, the vault"), the precondition with how rare it is (opt-in package, Fedora vaults, option files), and what was shown (47 s for a 30 s key, all three restricted keys signed). b: keep the current lead and add a "Security grounds:" line under it. Trade-off: D4.1 puts the grounds before any code name; b leaves the service name in sentence 1.

D2, the proof-page conflict. a (proposed): this lane prepares the corrected README paragraph as a tracker fix (DIFF.txt in proof-for-publish/tracker-fix, wording from SEC-KIND-XFAM REWORK.md) and the body links PROOF_URL; the queue item says it is applied together with the held PR retitle, after the README fix is published. b: link only the PR. Trade-off: b still leaves the contradicting page one click away (PR #3 links it).

D3, how much stays. a (proposed): grounds, one mechanism sentence, the six steps, Expected, Actual with the AVC line, the Debian note, PR and proof links, one fold (client view). b: as now, with two folds and the SELinux context paragraph. Trade-off: the PR has the SELinux detail and both traces.

D4, the mechanism sentence. Name the fail-open handling ("then loads the key without its options instead of stopping"), which is also what DemiMarie's comment points at. No claim about how PR #3 will end up handling it (her PR comment is for the PR lane).

## Maintainers' preference (evidence)

- SECURITY-WRITING.md s. 2 and D4.1: attacker by role, what they control, the effect across the boundary, the precondition, what was shown.
- SECURITY-WRITING.md s. 4: limits as precise as the impact ("The client is already allowed to use the key" stays as a limit, not as a denial).
- held/SEC-KIND-XFAM-QubesOS-qubes-issues-11396.md: the judge's unblock condition (README fix first, both texts together).

Choice: D1a, D2a, D3a, D4.

## Decision after round 1

D1a in the QSB 'with access to' form; D2a with the README fix prepared and a joint application with PR #3; D3a; D4. Title tag [bug:mid] -> [sec:mid]. Every critic point is answered in RESPONSES-round-1.md.

## Decision after round 2

Revised as answered in RESPONSES-round-2.md.
